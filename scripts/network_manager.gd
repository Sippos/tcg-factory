extends Node

signal connection_changed(connected: bool)
signal room_updated()
signal room_error(message: String)
signal peer_pose_received(peer_id: int, data: Dictionary)
signal peer_removed(peer_id: int)
signal snapshot_received(state_dict: Dictionary, station_buffers: Dictionary)
signal remote_event_received(event_type: String, payload: Dictionary)

const PEER_COLORS := [
	Color(0.30, 0.78, 1.00),
	Color(0.96, 0.62, 0.25),
	Color(0.45, 0.92, 0.55),
	Color(0.92, 0.42, 0.78),
	Color(0.98, 0.85, 0.30),
]

var _ws: WebSocketPeer = null
var _pending_action: String = "" # "create" | "join"
var _pending_room_code: String = ""
var _ws_url: String = ""

var is_connected_mp: bool = false
var is_host: bool = false
var room_code: String = ""
var my_peer_id: int = 0
var host_id: int = 0
var player_name: String = "Drucker-1"
var my_color: Color = Color(0.30, 0.78, 1.00)
var peers: Dictionary = {} # peer_id -> {"name": String, "color": Color}

var _pose_timer: float = 0.0
var _host_sync_timer: float = 0.0
var _debounce_sync_timer: float = -1.0
var _suppress_outbound: bool = false


func _ready() -> void:
	_ws_url = get_default_ws_url()
	if OS.has_feature("web"):
		player_name = "iPad-Spieler"
	else:
		player_name = "Desktop-Host"
	GameState.upgrade_purchased.connect(func(_id): request_sync_soon())
	GameState.catalog_updated.connect(func(): request_sync_soon())
	GameState.hall_expanded.connect(func(_lvl): request_sync_soon())
	GameState.prestige_triggered.connect(func(): request_sync_soon())


func get_default_ws_url() -> String:
	if OS.has_feature("web") and Engine.has_singleton("JavaScriptBridge"):
		var url = JavaScriptBridge.eval("(location.protocol === 'https:' ? 'wss://' : 'ws://') + location.host + '/ws'")
		if typeof(url) == TYPE_STRING and not str(url).is_empty():
			return str(url)
	return "ws://127.0.0.1:8765/ws"


func get_ws_url() -> String:
	return _ws_url


func create_room(p_name: String, custom_url: String = "") -> void:
	player_name = p_name.strip_edges()
	if player_name.is_empty():
		player_name = "Host"
	_pending_action = "create"
	_pending_room_code = ""
	_connect_ws(custom_url)


func join_room(code: String, p_name: String, custom_url: String = "") -> void:
	player_name = p_name.strip_edges()
	if player_name.is_empty():
		player_name = "Mitspieler"
	_pending_action = "join"
	_pending_room_code = code.strip_edges().to_upper()
	if _pending_room_code.is_empty():
		room_error.emit("Bitte einen 4-stelligen Raum-Code eingeben.")
		return
	_connect_ws(custom_url)


func leave_room() -> void:
	if _ws != null and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_send_json({"type": "leave_room"})
		_ws.close()
	_reset_session()


func _connect_ws(custom_url: String) -> void:
	if not custom_url.strip_edges().is_empty():
		_ws_url = custom_url.strip_edges()
	else:
		_ws_url = get_default_ws_url()
	if _ws != null:
		_ws.close()
	_ws = WebSocketPeer.new()
	_ws.outbound_buffer_size = 512 * 1024
	_ws.inbound_buffer_size = 512 * 1024
	var err := _ws.connect_to_url(_ws_url)
	if err != OK:
		_ws = null
		room_error.emit("WebSocket-Verbindung fehlgeschlagen (%s)." % _ws_url)


func _reset_session() -> void:
	var old_peers := peers.keys()
	_ws = null
	_pending_action = ""
	_pending_room_code = ""
	is_connected_mp = false
	is_host = false
	room_code = ""
	my_peer_id = 0
	host_id = 0
	peers.clear()
	for pid in old_peers:
		peer_removed.emit(int(pid))
	connection_changed.emit(false)
	room_updated.emit()


func _process(delta: float) -> void:
	if _ws == null:
		return
	_ws.poll()
	var state := _ws.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN:
		if not _pending_action.is_empty():
			var act := _pending_action
			_pending_action = ""
			my_color = PEER_COLORS[randi() % PEER_COLORS.size()]
			var col_arr := [my_color.r, my_color.g, my_color.b]
			if act == "create":
				_send_json({"type": "create_room", "name": player_name, "color": col_arr})
			elif act == "join":
				_send_json({"type": "join_room", "room_code": _pending_room_code, "name": player_name, "color": col_arr})
		while _ws.get_available_packet_count() > 0:
			var pkt := _ws.get_packet()
			var txt := pkt.get_string_from_utf8()
			var parsed = JSON.parse_string(txt)
			if typeof(parsed) == TYPE_DICTIONARY:
				_handle_message(parsed as Dictionary)
	elif state == WebSocketPeer.STATE_CLOSED:
		var was_connected := is_connected_mp
		var had_pending := not _pending_action.is_empty()
		_reset_session()
		if had_pending:
			room_error.emit("Server nicht erreichbar: %s" % _ws_url)
		elif was_connected:
			GameState.action_feedback.emit("Co-op Verbindung getrennt.", Color(1.0, 0.55, 0.35), false)
		return

	if not is_connected_mp:
		return

	if is_host:
		_host_sync_timer += delta
		if _host_sync_timer >= 2.5:
			_host_sync_timer = 0.0
			broadcast_state_snapshot(0)
	if _debounce_sync_timer >= 0.0:
		_debounce_sync_timer -= delta
		if _debounce_sync_timer < 0.0:
			if is_host:
				broadcast_state_snapshot(0)
			elif host_id > 0:
				broadcast_state_snapshot(host_id)


func _send_json(obj: Dictionary) -> void:
	if _ws == null or _ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	_ws.send_text(JSON.stringify(obj))


func _handle_message(msg: Dictionary) -> void:
	var mtype := str(msg.get("type", ""))
	match mtype:
		"room_created":
			is_connected_mp = true
			room_code = str(msg.get("room_code", ""))
			my_peer_id = int(msg.get("peer_id", 1))
			host_id = int(msg.get("host_id", 1))
			is_host = (my_peer_id == host_id)
			_rebuild_peers(msg.get("peers", []))
			connection_changed.emit(true)
			room_updated.emit()
			GameState.action_feedback.emit("Co-op Raum %s erstellt!" % room_code, Color(0.32, 0.95, 0.58), true)
		"room_joined":
			is_connected_mp = true
			room_code = str(msg.get("room_code", ""))
			my_peer_id = int(msg.get("peer_id", 0))
			host_id = int(msg.get("host_id", 1))
			is_host = (my_peer_id == host_id)
			_rebuild_peers(msg.get("peers", []))
			connection_changed.emit(true)
			room_updated.emit()
			GameState.action_feedback.emit("Raum %s beigetreten!" % room_code, Color(0.32, 0.95, 0.58), true)
		"room_error":
			room_error.emit(str(msg.get("error", "Unbekannter Fehler.")))
		"peer_joined":
			var pid := int(msg.get("peer_id", 0))
			if pid > 0 and pid != my_peer_id:
				peers[pid] = {
					"name": str(msg.get("name", "Spieler %d" % pid)),
					"color": _arr_to_color(msg.get("color", [])),
				}
				room_updated.emit()
				GameState.action_feedback.emit("%s ist beigetreten!" % peers[pid]["name"], Color(0.45, 0.85, 1.0), false)
				if is_host:
					broadcast_state_snapshot(pid)
		"peer_left":
			var pid := int(msg.get("peer_id", 0))
			var left_name := str(peers.get(pid, {}).get("name", "Spieler"))
			peers.erase(pid)
			peer_removed.emit(pid)
			var new_host := int(msg.get("host_id", 0))
			if new_host > 0:
				host_id = new_host
				is_host = (my_peer_id == host_id)
			room_updated.emit()
			GameState.action_feedback.emit("%s hat den Raum verlassen." % left_name, Color(1.0, 0.72, 0.35), false)
		"player_pose":
			var pid := int(msg.get("from_id", 0))
			if pid > 0 and pid != my_peer_id:
				peer_pose_received.emit(pid, msg)
		"state_snapshot":
			if not is_host and _debounce_sync_timer >= 0.0:
				return
			var state_dict = msg.get("state", {})
			var station_bufs = msg.get("buffers", {})
			if typeof(state_dict) == TYPE_DICTIONARY:
				_suppress_outbound = true
				snapshot_received.emit(state_dict as Dictionary, station_bufs if typeof(station_bufs) == TYPE_DICTIONARY else {})
				_suppress_outbound = false
				if is_host and int(msg.get("from_id", 0)) != my_peer_id:
					_debounce_sync_timer = 0.05
		"coop_event":
			var etype := str(msg.get("event_type", ""))
			var payload = msg.get("payload", {})
			if typeof(payload) == TYPE_DICTIONARY:
				_suppress_outbound = true
				remote_event_received.emit(etype, payload as Dictionary)
				_suppress_outbound = false


func _rebuild_peers(arr: Variant) -> void:
	peers.clear()
	if typeof(arr) != TYPE_ARRAY:
		return
	for item in arr:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = item
		var pid := int(d.get("peer_id", 0))
		if pid > 0:
			peers[pid] = {
				"name": str(d.get("name", "Spieler %d" % pid)),
				"color": _arr_to_color(d.get("color", [])),
			}


func _arr_to_color(arr: Variant) -> Color:
	if typeof(arr) == TYPE_ARRAY and (arr as Array).size() >= 3:
		return Color(float(arr[0]), float(arr[1]), float(arr[2]))
	return Color(0.35, 0.78, 1.0)


func send_player_pose(pos: Vector3, rot_y: float, held_item: int, held_count: int, held_card_id: int) -> void:
	if not is_connected_mp:
		return
	_send_json({
		"type": "player_pose",
		"pos": [snappedf(pos.x, 0.01), snappedf(pos.y, 0.01), snappedf(pos.z, 0.01)],
		"rot_y": snappedf(rot_y, 0.01),
		"held_item": held_item,
		"held_count": held_count,
		"held_card_id": held_card_id,
	})


func broadcast_state_snapshot(target_id: int = 0) -> void:
	if not is_connected_mp or _suppress_outbound:
		return
	var state_dict := GameState.export_state_dict()
	var bufs := {}
	if GameState.world_node != null and is_instance_valid(GameState.world_node) and GameState.world_node.has_method("export_station_buffers"):
		bufs = GameState.world_node.export_station_buffers()
	var pkt := {
		"type": "state_snapshot",
		"state": state_dict,
		"buffers": bufs,
	}
	if target_id > 0:
		pkt["target_id"] = target_id
	_send_json(pkt)


func broadcast_event(event_type: String, payload: Dictionary = {}) -> void:
	if not is_connected_mp or _suppress_outbound:
		return
	_send_json({
		"type": "coop_event",
		"event_type": event_type,
		"payload": payload,
	})


func request_sync_soon() -> void:
	if not is_connected_mp or _suppress_outbound:
		return
	if is_host:
		_debounce_sync_timer = 0.12
	elif host_id > 0:
		_debounce_sync_timer = 0.08
