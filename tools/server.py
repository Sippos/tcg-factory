#!/usr/bin/env python3
"""Combined static HTTP + RFC 6455 WebSocket room-relay server for TCG Factory Co-op."""

import base64
import hashlib
import json
import os
import random
import signal
import socket
import struct
import sys
import threading
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer

WEB_ROOT = "/home/sebastian-berger/tcg-factory/build/web"
PORT = int(os.environ.get("TCG_PORT", "8765"))
WS_GUID = "258EAFA5-E914-47DA-95CA-C5AB0DC85B11"

_rooms_lock = threading.Lock()
_rooms: dict[str, dict] = {}
# room_code -> {"host_id": int, "next_id": int, "peers": {peer_id: PeerConn}}


def _gen_room_code() -> str:
    alphabet = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
    for _ in range(32):
        code = "".join(random.choice(alphabet) for _ in range(4))
        if code not in _rooms:
            return code
    return "TCG1"


class PeerConn:
    def __init__(self, sock: socket.socket, addr):
        self.sock = sock
        self.addr = addr
        self.send_lock = threading.Lock()
        self.room_code: str = ""
        self.peer_id: int = 0
        self.name: str = "Spieler"
        self.color: list[float] = [0.3, 0.75, 1.0]
        self.closed = False

    def send_json(self, obj: dict) -> bool:
        if self.closed:
            return False
        payload = json.dumps(obj, separators=(",", ":")).encode("utf-8")
        frame = _encode_ws_frame(payload)
        try:
            with self.send_lock:
                self.sock.sendall(frame)
            return True
        except OSError:
            self.closed = True
            return False


def _encode_ws_frame(payload: bytes, opcode: int = 0x1) -> bytes:
    header = bytearray([0x80 | (opcode & 0x0F)])
    n = len(payload)
    if n < 126:
        header.append(n)
    elif n < 65536:
        header.append(126)
        header.extend(struct.pack("!H", n))
    else:
        header.append(127)
        header.extend(struct.pack("!Q", n))
    return bytes(header) + payload


def _recv_exact(sock: socket.socket, n: int) -> bytes | None:
    buf = bytearray()
    while len(buf) < n:
        try:
            chunk = sock.recv(n - len(buf))
        except OSError:
            return None
        if not chunk:
            return None
        buf.extend(chunk)
    return bytes(buf)


def _recv_ws_frame(sock: socket.socket) -> tuple[bool, int, bytes] | None:
    hdr = _recv_exact(sock, 2)
    if not hdr:
        return None
    b1, b2 = hdr[0], hdr[1]
    fin = (b1 & 0x80) != 0
    opcode = b1 & 0x0F
    masked = (b2 & 0x80) != 0
    length = b2 & 0x7F
    if length == 126:
        ext = _recv_exact(sock, 2)
        if not ext:
            return None
        length = struct.unpack("!H", ext)[0]
    elif length == 127:
        ext = _recv_exact(sock, 8)
        if not ext:
            return None
        length = struct.unpack("!Q", ext)[0]
    if length > 8 * 1024 * 1024:
        return None
    mask_key = _recv_exact(sock, 4) if masked else b""
    if masked and not mask_key:
        return None
    data = _recv_exact(sock, length) if length > 0 else b""
    if data is None:
        return None
    if masked and length > 0:
        data = bytes(b ^ mask_key[i & 3] for i, b in enumerate(data))
    return fin, opcode, data


def _broadcast_room(room_code: str, obj: dict, exclude_id: int = 0) -> None:
    with _rooms_lock:
        room = _rooms.get(room_code)
        if not room:
            return
        targets = [p for pid, p in room["peers"].items() if pid != exclude_id]
    for p in targets:
        p.send_json(obj)


def _send_to_peer(room_code: str, target_id: int, obj: dict) -> None:
    with _rooms_lock:
        room = _rooms.get(room_code)
        if not room:
            return
        peer = room["peers"].get(target_id)
    if peer:
        peer.send_json(obj)


def _remove_peer(peer: PeerConn, mark_closed: bool = True) -> None:
    if mark_closed:
        peer.closed = True
    code = peer.room_code
    pid = peer.peer_id
    if not code or pid == 0:
        return
    notify_targets: list[PeerConn] = []
    new_host_id = 0
    with _rooms_lock:
        room = _rooms.get(code)
        if not room:
            peer.room_code = ""
            peer.peer_id = 0
            return
        room["peers"].pop(pid, None)
        if not room["peers"]:
            _rooms.pop(code, None)
            peer.room_code = ""
            peer.peer_id = 0
            return
        if room["host_id"] == pid:
            new_host_id = min(room["peers"].keys())
            room["host_id"] = new_host_id
        notify_targets = list(room["peers"].values())
    for p in notify_targets:
        p.send_json({
            "type": "peer_left",
            "peer_id": pid,
            "host_id": new_host_id if new_host_id else 0,
        })
    peer.room_code = ""
    peer.peer_id = 0


def _handle_ws_message(peer: PeerConn, msg: dict) -> None:
    mtype = str(msg.get("type", ""))
    if mtype == "create_room":
        _remove_peer(peer, mark_closed=False)
        peer.name = str(msg.get("name", "Host"))[:20]
        peer.color = msg.get("color", [0.30, 0.78, 1.0])
        with _rooms_lock:
            code = _gen_room_code()
            peer.room_code = code
            peer.peer_id = 1
            _rooms[code] = {
                "host_id": 1,
                "next_id": 2,
                "peers": {1: peer},
            }
        peer.send_json({
            "type": "room_created",
            "room_code": code,
            "peer_id": 1,
            "host_id": 1,
            "peers": [{"peer_id": 1, "name": peer.name, "color": peer.color}],
        })
        return

    if mtype == "join_room":
        _remove_peer(peer, mark_closed=False)
        code = str(msg.get("room_code", "")).strip().upper()
        peer.name = str(msg.get("name", "Gast"))[:20]
        peer.color = msg.get("color", [0.95, 0.62, 0.25])
        with _rooms_lock:
            room = _rooms.get(code)
            if not room:
                peer.send_json({"type": "room_error", "error": "Raum '%s' nicht gefunden." % code})
                return
            pid = room["next_id"]
            room["next_id"] += 1
            peer.room_code = code
            peer.peer_id = pid
            room["peers"][pid] = peer
            host_id = room["host_id"]
            peer_list = [
                {"peer_id": k, "name": v.name, "color": v.color}
                for k, v in room["peers"].items()
            ]
        peer.send_json({
            "type": "room_joined",
            "room_code": code,
            "peer_id": pid,
            "host_id": host_id,
            "peers": peer_list,
        })
        _broadcast_room(
            code,
            {"type": "peer_joined", "peer_id": pid, "name": peer.name, "color": peer.color},
            exclude_id=pid,
        )
        return

    if mtype == "leave_room":
        _remove_peer(peer, mark_closed=False)
        return

    if not peer.room_code or peer.peer_id == 0:
        return

    msg["from_id"] = peer.peer_id
    target_id = int(msg.get("target_id") or 0)
    if target_id > 0:
        _send_to_peer(peer.room_code, target_id, msg)
    else:
        _broadcast_room(peer.room_code, msg, exclude_id=peer.peer_id)


class TCGHandler(SimpleHTTPRequestHandler):
    extensions_map = {
        **SimpleHTTPRequestHandler.extensions_map,
        ".wasm": "application/wasm",
        ".pck": "application/octet-stream",
        ".js": "application/javascript",
        ".svg": "image/svg+xml",
    }

    def log_message(self, format, *args):
        pass

    def do_GET(self):
        if self.path.split("?")[0] == "/ws" and "websocket" in self.headers.get("Upgrade", "").lower():
            self._handle_websocket()
            return
        super().do_GET()

    def _handle_websocket(self):
        ws_key = self.headers.get("Sec-WebSocket-Key", "")
        if not ws_key:
            self.send_error(400, "Missing Sec-WebSocket-Key")
            return
        accept = base64.b64encode(
            hashlib.sha1((ws_key.strip() + WS_GUID).encode("ascii")).digest()
        ).decode("ascii")
        self.send_response(101, "Switching Protocols")
        self.send_header("Upgrade", "websocket")
        self.send_header("Connection", "Upgrade")
        self.send_header("Sec-WebSocket-Accept", accept)
        self.end_headers()

        sock = self.connection
        sock.settimeout(None)
        peer = PeerConn(sock, self.client_address)
        frag_buf = bytearray()
        try:
            while True:
                frame = _recv_ws_frame(sock)
                if frame is None:
                    break
                fin, opcode, data = frame
                if opcode == 0x8:  # Close
                    try:
                        with peer.send_lock:
                            sock.sendall(_encode_ws_frame(b"", opcode=0x8))
                    except OSError:
                        pass
                    break
                if opcode == 0x9:  # Ping -> Pong
                    try:
                        with peer.send_lock:
                            sock.sendall(_encode_ws_frame(data, opcode=0xA))
                    except OSError:
                        break
                    continue
                if opcode == 0xA:  # Pong
                    continue
                if opcode in (0x1, 0x2, 0x0):
                    if opcode != 0x0:
                        frag_buf.clear()
                    frag_buf.extend(data)
                    if not fin:
                        continue
                    try:
                        text = frag_buf.decode("utf-8")
                        msg = json.loads(text)
                    except (UnicodeDecodeError, json.JSONDecodeError):
                        frag_buf.clear()
                        continue
                    frag_buf.clear()
                    if isinstance(msg, dict):
                        _handle_ws_message(peer, msg)
        finally:
            _remove_peer(peer)


class ReusableThreadingHTTPServer(ThreadingHTTPServer):
    allow_reuse_address = True
    daemon_threads = True


def main():
    os.chdir(WEB_ROOT)
    signal.signal(signal.SIGPIPE, signal.SIG_IGN)
    server = ReusableThreadingHTTPServer(("0.0.0.0", PORT), TCGHandler)
    print(f"TCG Factory HTTP+WS server listening on 0.0.0.0:{PORT}", flush=True)
    server.serve_forever()


if __name__ == "__main__":
    main()
