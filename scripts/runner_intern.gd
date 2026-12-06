extends Node3D

enum State { TO_SRC, WAIT_SRC, TO_DST, WAIT_DST }

var intern_id: String = ""
var source_station: Node3D = null
var target_station: Node3D = null

var _state: int = State.TO_SRC
var _carried: Dictionary = {}
var _anim_time: float = 0.0
var _wait_timer: float = 0.0

var _body_pivot: Node3D = null
var _shirt: MeshInstance3D = null
var _left_arm: MeshInstance3D = null
var _right_arm: MeshInstance3D = null
var _held_mesh: MeshInstance3D = null
var _label: Label3D = null


func setup(p_intern_id: String, p_src: Node3D, p_dst: Node3D) -> void:
	intern_id = p_intern_id
	source_station = p_src
	target_station = p_dst


func _ready() -> void:
	_build_visual()
	if source_station != null and is_instance_valid(source_station):
		var start_p := _get_stop_pos(source_station, target_station)
		global_position = Vector3(start_p.x, 0.0, start_p.z)
	refresh_visual()


func _build_visual() -> void:
	_body_pivot = Node3D.new()
	add_child(_body_pivot)

	var leg_mat := StandardMaterial3D.new()
	leg_mat.albedo_color = Color(0.16, 0.19, 0.25)
	var legs := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.24, 0.34, 0.16)
	legs.mesh = lm
	legs.position = Vector3(0.0, 0.17, 0.0)
	legs.set_surface_override_material(0, leg_mat)
	_body_pivot.add_child(legs)

	var shirt_mat := StandardMaterial3D.new()
	shirt_mat.albedo_color = Color(0.35, 0.72, 0.98)
	_shirt = MeshInstance3D.new()
	_shirt.name = "Shirt"
	var sm := BoxMesh.new()
	sm.size = Vector3(0.28, 0.34, 0.18)
	_shirt.mesh = sm
	_shirt.position = Vector3(0.0, 0.51, 0.0)
	_shirt.set_surface_override_material(0, shirt_mat)
	_body_pivot.add_child(_shirt)

	var skin_mat := StandardMaterial3D.new()
	skin_mat.albedo_color = Color(0.92, 0.77, 0.65)
	var head := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(0.20, 0.20, 0.20)
	head.mesh = hm
	head.position = Vector3(0.0, 0.78, 0.0)
	head.set_surface_override_material(0, skin_mat)
	_body_pivot.add_child(head)

	var cap := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.22, 0.07, 0.23)
	cap.mesh = cm
	cap.position = Vector3(0.0, 0.90, -0.01)
	cap.set_surface_override_material(0, shirt_mat)
	_body_pivot.add_child(cap)

	_left_arm = MeshInstance3D.new()
	var arm_m := BoxMesh.new()
	arm_m.size = Vector3(0.08, 0.26, 0.08)
	_left_arm.mesh = arm_m
	_left_arm.position = Vector3(-0.19, 0.54, -0.04)
	_left_arm.set_surface_override_material(0, shirt_mat)
	_body_pivot.add_child(_left_arm)

	_right_arm = MeshInstance3D.new()
	_right_arm.mesh = arm_m
	_right_arm.position = Vector3(0.19, 0.54, -0.04)
	_right_arm.set_surface_override_material(0, shirt_mat)
	_body_pivot.add_child(_right_arm)

	_held_mesh = MeshInstance3D.new()
	_held_mesh.position = Vector3(0.0, 0.54, -0.24)
	_held_mesh.visible = false
	_body_pivot.add_child(_held_mesh)

	_label = Label3D.new()
	_label.position = Vector3(0.0, 1.24, 0.0)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 24
	_label.outline_size = 6
	_label.pixel_size = 0.0045
	add_child(_label)


func refresh_visual() -> void:
	var data := GameState.get_intern(intern_id)
	if data.is_empty():
		return
	var col := GameState.get_intern_rarity_color(str(data.get("rarity", "Azubi")))
	if _shirt != null:
		var mat := _shirt.get_surface_override_material(0) as StandardMaterial3D
		if mat != null:
			mat.albedo_color = col
	if _label != null:
		var s_name := str(source_station.station_name) if source_station and "station_name" in source_station else "?"
		var d_name := str(target_station.station_name) if target_station and "station_name" in target_station else "?"
		_label.text = "%s (Läufer)\n%s -> %s" % [str(data.get("name", "Praktikant")), s_name, d_name]
		_label.modulate = col.lightened(0.25)


func _update_held_visual() -> void:
	if _held_mesh == null:
		return
	if _carried.is_empty():
		_held_mesh.visible = false
		return
	var t := int(_carried.get("item_type", GameState.ItemType.RAW_SHEET))
	var cid := int(_carried.get("card_id", GameState.active_card_id))
	var cids: Array = _carried.get("card_ids", [])
	var box := BoxMesh.new()
	box.size = GameState.get_item_size(t)
	_held_mesh.mesh = box
	var tex: Texture2D
	if t == GameState.ItemType.UNCUT_SHEET and not cids.is_empty():
		tex = GameState.get_multi_sheet_texture(cids)
	elif t == GameState.ItemType.CARD_STRIP and not cids.is_empty():
		tex = GameState.get_multi_strip_texture(cids)
	else:
		tex = GameState.get_item_texture(t, cid, 0)
	GameState.apply_printed_top(_held_mesh, tex)
	_held_mesh.visible = true


func _get_stop_pos(at_st: Node3D, other_st: Node3D) -> Vector3:
	if at_st == null or not is_instance_valid(at_st):
		return global_position
	var p := Vector3(at_st.global_position.x, 0.0, at_st.global_position.z)
	if other_st != null and is_instance_valid(other_st):
		var op := Vector3(other_st.global_position.x, 0.0, other_st.global_position.z)
		var dir := op - p
		if dir.length() > 0.05:
			p += dir.normalized() * 0.92
	return p


func _process(delta: float) -> void:
	if source_station == null or target_station == null or not is_instance_valid(source_station) or not is_instance_valid(target_station) or not source_station.visible or not target_station.visible:
		GameState.unassign_intern(intern_id)
		return
	var data := GameState.get_intern(intern_id)
	if data.is_empty():
		queue_free()
		return

	var spd_mult := maxf(0.5, float(data.get("speed_mult", 1.0)))
	var walk_speed := 2.45 * spd_mult
	var moving := false

	match _state:
		State.TO_SRC:
			var goal := _get_stop_pos(source_station, target_station)
			moving = _move_toward(goal, walk_speed, delta)
			if not moving:
				_state = State.WAIT_SRC
				_wait_timer = 0.0
		State.WAIT_SRC:
			_wait_timer += delta
			if _wait_timer >= 0.22 / spd_mult:
				_wait_timer = 0.0
				if source_station.has_method("conveyor_try_take"):
					var res: Dictionary = source_station.conveyor_try_take()
					if res.get("ok", false):
						_carried = res.duplicate(true)
						_update_held_visual()
						_state = State.TO_DST
		State.TO_DST:
			var goal := _get_stop_pos(target_station, source_station)
			moving = _move_toward(goal, walk_speed, delta)
			if not moving:
				_state = State.WAIT_DST
				_wait_timer = 0.0
		State.WAIT_DST:
			_wait_timer += delta
			if _wait_timer >= 0.16 / spd_mult:
				_wait_timer = 0.0
				var can_accept := true
				if target_station.has_method("conveyor_can_accept_item"):
					can_accept = bool(target_station.conveyor_can_accept_item(_carried))
				elif target_station.has_method("conveyor_can_accept"):
					can_accept = bool(target_station.conveyor_can_accept())
				if "is_jammed" in target_station and target_station.is_jammed:
					can_accept = false
				if can_accept:
					if target_station.has_method("conveyor_receive_item"):
						target_station.conveyor_receive_item(_carried)
					elif target_station.has_method("conveyor_receive"):
						target_station.conveyor_receive(float(_carried.get("quality", 1.0)))
					_carried.clear()
					_update_held_visual()
					_state = State.TO_SRC

	_animate(moving, spd_mult, delta)


func _move_toward(goal: Vector3, speed: float, delta: float) -> bool:
	var cur := Vector3(global_position.x, 0.0, global_position.z)
	var diff := goal - cur
	var dist := diff.length()
	if dist <= 0.08:
		global_position = goal
		return false
	var step := minf(dist, speed * delta)
	var dir := diff / dist
	global_position = cur + dir * step
	var target_yaw := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, minf(1.0, delta * 10.0))
	return true


func _animate(moving: bool, spd_mult: float, delta: float) -> void:
	if moving:
		_anim_time += delta * 9.0 * spd_mult
		if _body_pivot != null:
			_body_pivot.position.y = absf(sin(_anim_time)) * 0.05
		if _left_arm != null:
			_left_arm.rotation.x = -0.75 if not _carried.is_empty() else sin(_anim_time) * 0.55
		if _right_arm != null:
			_right_arm.rotation.x = -0.75 if not _carried.is_empty() else -sin(_anim_time) * 0.55
	else:
		if _body_pivot != null:
			_body_pivot.position.y = lerpf(_body_pivot.position.y, 0.0, minf(1.0, delta * 8.0))
		if _left_arm != null:
			var target_x := -0.75 if not _carried.is_empty() else 0.0
			_left_arm.rotation.x = lerpf(_left_arm.rotation.x, target_x, minf(1.0, delta * 8.0))
		if _right_arm != null:
			var target_x := -0.75 if not _carried.is_empty() else 0.0
			_right_arm.rotation.x = lerpf(_right_arm.rotation.x, target_x, minf(1.0, delta * 8.0))
