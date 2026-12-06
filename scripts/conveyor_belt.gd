extends Node3D

var source_station: Node3D = null
var target_station: Node3D = null
var item_type: int = GameState.ItemType.RAW_SHEET
var tile_count: int = 1
var build_cost: float = 25.0
var waypoints: Array[Vector3] = []

var _start_pos: Vector3 = Vector3.ZERO
var _end_pos: Vector3 = Vector3.ZERO
var _belt_len: float = 1.0
var _path_pts: Array[Vector3] = []
var _seg_lengths: Array[float] = []
var _frame_node: Node3D = null
var _belt_mat: StandardMaterial3D = null
var _stripes: Array[Dictionary] = []
var _packets: Array[Dictionary] = []
var _spawn_timer: float = 0.0
var _transfer_interval: float = 1.35
var _belt_speed: float = 1.25


func setup(src: Node3D, dst: Node3D, p_item_type: int, p_cost: float = -1.0, p_waypoints: Array[Vector3] = []) -> void:
	source_station = src
	target_station = dst
	item_type = p_item_type
	waypoints = p_waypoints.duplicate()
	if waypoints.is_empty():
		tile_count = GameState.get_conveyor_tiles_between(src, dst)
		build_cost = p_cost if p_cost >= 0.0 else GameState.get_conveyor_cost_between(src, dst)
	else:
		var pts: Array[Vector3] = [src.global_position]
		for wp in waypoints:
			pts.append(wp)
		pts.append(dst.global_position)
		tile_count = GameState.get_conveyor_tiles_for_path(pts)
		build_cost = p_cost if p_cost >= 0.0 else GameState.get_conveyor_cost_for_path(pts)


func _ready() -> void:
	if source_station == null or target_station == null:
		return
	_build_belt_mesh()


func get_belt_label() -> String:
	var s_name: String = str(source_station.station_name) if source_station and "station_name" in source_station else "Start"
	var d_name: String = str(target_station.station_name) if target_station and "station_name" in target_station else "Ziel"
	return "Fließband: %s -> %s (%d Felder)" % [s_name, d_name, tile_count]


func set_build_hovered(hovered: bool) -> void:
	if _belt_mat == null:
		return
	if hovered:
		_belt_mat.emission_enabled = true
		_belt_mat.emission = Color(0.35, 0.72, 1.0)
	else:
		_belt_mat.emission_enabled = false
		_belt_mat.emission = Color.BLACK


func rebuild_geometry() -> void:
	if _frame_node != null and is_instance_valid(_frame_node):
		_frame_node.queue_free()
		_frame_node = null
	_stripes.clear()
	_path_pts.clear()
	_seg_lengths.clear()
	if source_station != null and target_station != null:
		_build_belt_mesh()


func _build_belt_mesh() -> void:
	var first_target := waypoints[0] if not waypoints.is_empty() else target_station.global_position
	var last_source := waypoints[waypoints.size() - 1] if not waypoints.is_empty() else source_station.global_position
	var p0 := Vector3(source_station.global_position.x, 0.44, source_station.global_position.z)
	var p1 := Vector3(target_station.global_position.x, 0.44, target_station.global_position.z)
	var src_anchored := false
	if source_station.has_method("get_conveyor_anchor"):
		p0 = source_station.get_conveyor_anchor(first_target)
		p0.y = 0.44
		src_anchored = true
	var dst_anchored := false
	if target_station.has_method("get_conveyor_anchor"):
		p1 = target_station.get_conveyor_anchor(last_source)
		p1.y = 0.44
		dst_anchored = true

	var first_aim := Vector3(first_target.x, 0.44, first_target.z)
	var last_aim := Vector3(last_source.x, 0.44, last_source.z)
	var src_diff := first_aim - p0
	var src_len := maxf(0.4, src_diff.length())
	var src_dir := src_diff.normalized() if src_diff.length() > 0.01 else Vector3.FORWARD
	var trim_src := 0.14 if src_anchored else minf(0.58, src_len * 0.28)
	_start_pos = p0 + src_dir * trim_src

	var dst_diff := p1 - last_aim
	var dst_len := maxf(0.4, dst_diff.length())
	var dst_dir := dst_diff.normalized() if dst_diff.length() > 0.01 else Vector3.FORWARD
	var trim_dst := 0.14 if dst_anchored else minf(0.58, dst_len * 0.28)
	_end_pos = p1 - dst_dir * trim_dst

	_path_pts.clear()
	_path_pts.append(_start_pos)
	for wp in waypoints:
		_path_pts.append(Vector3(wp.x, 0.44, wp.z))
	_path_pts.append(_end_pos)

	_seg_lengths.clear()
	var total_len := 0.0
	for i in range(_path_pts.size() - 1):
		var sl := maxf(0.2, _path_pts[i].distance_to(_path_pts[i + 1]))
		_seg_lengths.append(sl)
		total_len += sl
	_belt_len = maxf(0.35, total_len)

	var root_frame := Node3D.new()
	add_child(root_frame)
	_frame_node = root_frame

	_belt_mat = StandardMaterial3D.new()
	_belt_mat.albedo_color = Color(0.14, 0.16, 0.19)

	var leg_mat := StandardMaterial3D.new()
	leg_mat.albedo_color = Color(0.32, 0.36, 0.42)

	var stripe_box := BoxMesh.new()
	stripe_box.size = Vector3(0.34, 0.008, 0.045)
	var stripe_mat := StandardMaterial3D.new()
	stripe_mat.albedo_color = Color(0.92, 0.72, 0.18)
	stripe_mat.emission_enabled = true
	stripe_mat.emission = Color(0.5, 0.38, 0.05)

	for s_idx in range(_path_pts.size() - 1):
		var a := _path_pts[s_idx]
		var b := _path_pts[s_idx + 1]
		var seg_vec := b - a
		var seg_len := maxf(0.2, seg_vec.length())
		var seg_dir := seg_vec.normalized() if seg_vec.length() > 0.001 else Vector3.FORWARD
		var mid := (a + b) * 0.5
		var yaw := atan2(seg_dir.x, seg_dir.z)

		var seg_node := Node3D.new()
		seg_node.position = mid
		seg_node.rotation.y = yaw
		root_frame.add_child(seg_node)

		var col_body := StaticBody3D.new()
		col_body.name = "BeltCollider_%d" % s_idx
		col_body.set_meta("conveyor_belt", self)
		var col_shape := CollisionShape3D.new()
		var cbox := BoxShape3D.new()
		cbox.size = Vector3(0.54, 0.46, seg_len)
		col_shape.shape = cbox
		col_shape.position = Vector3(0.0, -0.15, 0.0)
		col_body.add_child(col_shape)
		seg_node.add_child(col_body)

		var belt_mesh := MeshInstance3D.new()
		var belt_box := BoxMesh.new()
		belt_box.size = Vector3(0.46, 0.04, seg_len)
		belt_mesh.mesh = belt_box
		belt_mesh.set_surface_override_material(0, _belt_mat)
		seg_node.add_child(belt_mesh)

		for side_z in [-seg_len * 0.42, seg_len * 0.42]:
			var leg := MeshInstance3D.new()
			var leg_box := BoxMesh.new()
			leg_box.size = Vector3(0.42, 0.42, 0.06)
			leg.mesh = leg_box
			leg.position = Vector3(0.0, -0.22, side_z)
			leg.set_surface_override_material(0, leg_mat)
			seg_node.add_child(leg)

		for side_x in [-0.25, 0.25]:
			var rail := MeshInstance3D.new()
			var rail_box := BoxMesh.new()
			rail_box.size = Vector3(0.04, 0.08, seg_len)
			rail.mesh = rail_box
			rail.position = Vector3(side_x, 0.02, 0.0)
			rail.set_surface_override_material(0, leg_mat)
			seg_node.add_child(rail)

		var num_stripes := maxi(2, int(seg_len / 0.36))
		for i in range(num_stripes):
			var st := MeshInstance3D.new()
			st.mesh = stripe_box
			st.set_surface_override_material(0, stripe_mat)
			seg_node.add_child(st)
			_stripes.append({"mesh": st, "offset": float(i) / float(num_stripes), "seg_len": seg_len})

	# Corner hubs at intermediate waypoints
	for wp_i in range(1, _path_pts.size() - 1):
		var hub := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.26
		cyl.bottom_radius = 0.26
		cyl.height = 0.05
		hub.mesh = cyl
		hub.position = _path_pts[wp_i]
		hub.set_surface_override_material(0, _belt_mat)
		root_frame.add_child(hub)


func _sample_path(t: float) -> Vector3:
	if _path_pts.size() < 2:
		return _start_pos
	var target_dist := clampf(t, 0.0, 1.0) * _belt_len
	var accum := 0.0
	for i in range(_seg_lengths.size()):
		var sl := _seg_lengths[i]
		if accum + sl >= target_dist or i == _seg_lengths.size() - 1:
			var local_t := clampf((target_dist - accum) / maxf(0.001, sl), 0.0, 1.0)
			return _path_pts[i].lerp(_path_pts[i + 1], local_t)
		accum += sl
	return _end_pos


func _create_packet_mesh(p_item_type: int = -1, p_card_id: int = -1, p_card_ids: Array = []) -> MeshInstance3D:
	var t := p_item_type if p_item_type >= 0 else item_type
	var cid := p_card_id if p_card_id >= 0 else GameState.active_card_id
	var m := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = GameState.get_item_size(t)
	var tex: Texture2D
	if t == GameState.ItemType.UNCUT_SHEET and not p_card_ids.is_empty():
		tex = GameState.get_multi_sheet_texture(p_card_ids)
	elif t == GameState.ItemType.CARD_STRIP and not p_card_ids.is_empty():
		tex = GameState.get_multi_strip_texture(p_card_ids)
	else:
		tex = GameState.get_item_texture(t, cid, 0)
	m.mesh = box
	GameState.apply_printed_top(m, tex)
	add_child(m)
	return m


func _process(delta: float) -> void:
	if source_station == null or target_station == null:
		return

	var spd_mult := GameState.get_conveyor_speed_mult()

	# Animate belt stripes
	for s_info in _stripes:
		var sl: float = float(s_info["seg_len"])
		var stripe_step := ((_belt_speed * spd_mult) / maxf(0.35, sl)) * delta
		var off := fmod(float(s_info["offset"]) + stripe_step, 1.0)
		s_info["offset"] = off
		var st_mesh: MeshInstance3D = s_info["mesh"]
		st_mesh.position = Vector3(0.0, 0.024, lerpf(-sl * 0.46, sl * 0.46, off))

	# Pull items from source only when target can accept (backpressure, no floor spill)
	_spawn_timer += delta * spd_mult
	var can_accept: bool = (not target_station.has_method("conveyor_can_accept")) or bool(target_station.conveyor_can_accept())
	if "is_jammed" in target_station and target_station.is_jammed:
		can_accept = false
	if can_accept and _spawn_timer >= _transfer_interval and _packets.size() < 3:
		if source_station.has_method("conveyor_try_take"):
			var res: Dictionary = source_station.conveyor_try_take()
			if res.get("ok", false):
				_spawn_timer = 0.0
				var pkt_type := int(res.get("item_type", item_type))
				var pkt_cid := int(res.get("card_id", GameState.active_card_id))
				var pkt_cids: Array = res.get("card_ids", [])
				var pkt_mesh := _create_packet_mesh(pkt_type, pkt_cid, pkt_cids)
				pkt_mesh.global_position = _start_pos + Vector3(0.0, 0.035, 0.0)
				_packets.append({
					"mesh": pkt_mesh,
					"t": 0.0,
					"item_type": pkt_type,
					"quality": float(res.get("quality", 1.0)),
					"card_id": pkt_cid,
					"card_ids": pkt_cids,
					"booster_value": float(res.get("booster_value", 0.0)),
					"pack_cards": res.get("pack_cards", []),
					"cut_info": res.get("cut_info", {}),
				})

	# Advance moving packets
	var travel_step := ((_belt_speed * spd_mult) / maxf(0.35, _belt_len)) * delta
	var i := _packets.size() - 1
	while i >= 0:
		var pkt: Dictionary = _packets[i]
		pkt["t"] = float(pkt["t"]) + travel_step
		var m: MeshInstance3D = pkt["mesh"]
		if pkt["t"] >= 1.0:
			var pkt_type := int(pkt.get("item_type", item_type))
			var pkt_data := {
				"quality": float(pkt["quality"]),
				"card_id": int(pkt["card_id"]),
				"card_ids": pkt.get("card_ids", []),
				"booster_value": float(pkt["booster_value"]),
				"pack_cards": pkt.get("pack_cards", []),
				"item_type": pkt_type,
				"cut_info": pkt.get("cut_info", {}),
			}
			var target_ok: bool = true
			if target_station.has_method("conveyor_can_accept_item"):
				target_ok = bool(target_station.conveyor_can_accept_item(pkt_data))
			elif target_station.has_method("conveyor_can_accept"):
				target_ok = bool(target_station.conveyor_can_accept())
			if "is_jammed" in target_station and target_station.is_jammed:
				target_ok = false
			if not target_ok:
				pkt["t"] = 0.98
				m.global_position = _sample_path(0.98) + Vector3(0.0, 0.035, 0.0)
			else:
				if target_station.has_method("conveyor_receive_item"):
					target_station.conveyor_receive_item(pkt_data)
				elif target_station.has_method("conveyor_receive"):
					target_station.conveyor_receive(float(pkt["quality"]))
				m.queue_free()
				_packets.remove_at(i)
		else:
			m.global_position = _sample_path(float(pkt["t"])) + Vector3(0.0, 0.035, 0.0)
		i -= 1
