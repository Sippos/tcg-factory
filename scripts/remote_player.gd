extends Node3D

var peer_id: int = 0
var display_name: String = "Spieler"
var accent_color: Color = Color(0.30, 0.78, 1.00)

var _target_pos: Vector3 = Vector3.ZERO
var _target_rot_y: float = 0.0
var _body_mat: StandardMaterial3D
var _name_label: Label3D
var _held_anchor: Node3D
var _held_mesh: MeshInstance3D
var _last_held_item: int = -1
var _last_held_count: int = 0
var _last_held_card_id: int = -1

var _left_hand: Dictionary = {}
var _right_hand: Dictionary = {}
var _anim_time: float = 0.0
var _walk_phase: float = 0.0
var _speed_est: float = 0.0
var _grab_pulse: float = 0.0


func setup(p_id: int, p_name: String, p_color: Color) -> void:
	peer_id = p_id
	display_name = p_name
	accent_color = p_color
	if _name_label != null:
		_name_label.text = display_name
	if _body_mat != null:
		_body_mat.albedo_color = accent_color
	for h in [_left_hand, _right_hand]:
		var cm := h.get("cuff_mat", null) as StandardMaterial3D
		if cm != null:
			cm.albedo_color = accent_color


func _ready() -> void:
	# Torso
	var torso := MeshInstance3D.new()
	var torso_mesh := CapsuleMesh.new()
	torso_mesh.radius = 0.24
	torso_mesh.height = 0.92
	torso.mesh = torso_mesh
	torso.position = Vector3(0.0, 0.76, 0.0)
	_body_mat = StandardMaterial3D.new()
	_body_mat.albedo_color = accent_color
	_body_mat.roughness = 0.55
	torso.set_surface_override_material(0, _body_mat)
	add_child(torso)

	# Head
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.21
	head_mesh.height = 0.42
	head.mesh = head_mesh
	head.position = Vector3(0.0, 1.44, 0.0)
	var head_mat := StandardMaterial3D.new()
	head_mat.albedo_color = Color(0.92, 0.84, 0.76)
	head_mat.roughness = 0.65
	head.set_surface_override_material(0, head_mat)
	add_child(head)

	# Visor (shows facing direction: -Z forward in Player space)
	var visor := MeshInstance3D.new()
	var visor_mesh := BoxMesh.new()
	visor_mesh.size = Vector3(0.26, 0.09, 0.12)
	visor.mesh = visor_mesh
	visor.position = Vector3(0.0, 1.46, -0.17)
	var visor_mat := StandardMaterial3D.new()
	visor_mat.albedo_color = Color(0.12, 0.18, 0.24)
	visor_mat.emission_enabled = true
	visor_mat.emission = accent_color
	visor_mat.emission_energy_multiplier = 0.9
	visor.set_surface_override_material(0, visor_mat)
	add_child(visor)

	# Floating Name Tag
	_name_label = Label3D.new()
	_name_label.text = display_name
	_name_label.font_size = 24
	_name_label.pixel_size = 0.003
	_name_label.outline_size = 5
	_name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name_label.position = Vector3(0.0, 1.84, 0.0)
	_name_label.modulate = accent_color.lightened(0.25)
	add_child(_name_label)

	# Held Item Anchor
	_held_anchor = Node3D.new()
	_held_anchor.position = Vector3(0.32, 0.98, -0.34)
	_held_anchor.rotation_degrees = Vector3(45, -15, 0)
	add_child(_held_anchor)

	_held_mesh = MeshInstance3D.new()
	_held_mesh.visible = false
	_held_anchor.add_child(_held_mesh)

	# Stylized floating hands
	_left_hand = HandBuilder.create_hand(true, Color(0.92, 0.84, 0.76), accent_color, 1.12)
	var lh_root := _left_hand["root"] as Node3D
	lh_root.position = Vector3(-0.34, 0.90, -0.14)
	lh_root.rotation_degrees = Vector3(-68.0, 0.0, 14.0)
	add_child(lh_root)

	_right_hand = HandBuilder.create_hand(false, Color(0.92, 0.84, 0.76), accent_color, 1.12)
	var rh_root := _right_hand["root"] as Node3D
	rh_root.position = Vector3(0.34, 0.90, -0.14)
	rh_root.rotation_degrees = Vector3(-68.0, 0.0, -14.0)
	add_child(rh_root)


func apply_pose(data: Dictionary) -> void:
	var p = data.get("pos", [])
	if typeof(p) == TYPE_ARRAY and (p as Array).size() == 3:
		_target_pos = Vector3(float(p[0]), float(p[1]), float(p[2]))
		if position.distance_to(_target_pos) > 4.0:
			position = _target_pos
	_target_rot_y = float(data.get("rot_y", _target_rot_y))

	var h_item := int(data.get("held_item", 0))
	var h_count := int(data.get("held_count", 0))
	var h_cid := int(data.get("held_card_id", 1))
	_update_held_visual(h_item, h_count, h_cid)


func _update_held_visual(h_item: int, h_count: int, h_cid: int) -> void:
	if _held_mesh == null:
		return
	if h_item != _last_held_item or h_count != _last_held_count:
		_grab_pulse = 1.0
	_last_held_count = h_count
	if h_item == GameState.ItemType.NONE or h_count <= 0:
		_held_mesh.visible = false
		_last_held_item = -1
		return
	_held_mesh.visible = true
	if h_item == _last_held_item and h_cid == _last_held_card_id:
		return
	_last_held_item = h_item
	_last_held_card_id = h_cid
	var sz: Vector3 = GameState.get_item_size(h_item)
	var box := BoxMesh.new()
	box.size = sz
	_held_mesh.mesh = box
	var tex: Texture2D = GameState.get_item_texture(h_item, h_cid)
	GameState.apply_printed_top(_held_mesh, tex, Color(0.95, 0.93, 0.88))


func _process(delta: float) -> void:
	var t := clampf(delta * 14.0, 0.0, 1.0)
	var prev_pos := position
	position = position.lerp(_target_pos, t)
	rotation.y = lerp_angle(rotation.y, _target_rot_y, t)

	_anim_time += delta
	_grab_pulse = maxf(0.0, _grab_pulse - delta * 4.5)
	var inst_speed := Vector2(position.x - prev_pos.x, position.z - prev_pos.z).length() / maxf(delta, 0.001)
	_speed_est = lerpf(_speed_est, clampf(inst_speed / 4.6, 0.0, 1.0), clampf(delta * 10.0, 0.0, 1.0))
	if _speed_est > 0.05:
		_walk_phase += delta * (6.5 + _speed_est * 4.5)

	_animate_hands(delta)


func _animate_hands(delta: float) -> void:
	if _left_hand.is_empty() or _right_hand.is_empty():
		return
	var lh := _left_hand["root"] as Node3D
	var rh := _right_hand["root"] as Node3D
	var idle_bob := sin(_anim_time * 2.3) * 0.016
	var swing := sin(_walk_phase) * 0.14 * _speed_est
	var swing_lift := absf(cos(_walk_phase)) * 0.025 * _speed_est
	var pulse_z := -sin(_grab_pulse * PI) * 0.10

	var holding := (_last_held_item != -1 and _last_held_count > 0)
	var two_handed := holding and (_last_held_item == GameState.ItemType.RAW_SHEET or _last_held_item == GameState.ItemType.UNCUT_SHEET)

	# Left hand
	var l_target_pos := Vector3(-0.34, 0.90 + idle_bob + swing_lift, -0.14 + swing)
	var l_target_rot := Vector3(-68.0 + swing * 95.0, 8.0, 14.0)
	var l_grip := 0.15
	if two_handed:
		l_target_pos = Vector3(0.14, 0.96 + idle_bob * 0.5, -0.35 + pulse_z * 0.5)
		l_target_rot = Vector3(-18.0, -24.0, -18.0)
		l_grip = 0.85

	# Right hand
	var r_target_pos := Vector3(0.34, 0.90 - idle_bob + swing_lift, -0.14 - swing + pulse_z)
	var r_target_rot := Vector3(-68.0 - swing * 95.0, -8.0, -14.0)
	var r_grip := 0.15 + _grab_pulse * 0.6
	if holding:
		r_target_pos = Vector3(0.35, 0.94 + idle_bob * 0.5, -0.32 + pulse_z)
		r_target_rot = Vector3(-14.0, 18.0, 22.0)
		r_grip = 0.88

	var ht := clampf(delta * 14.0, 0.0, 1.0)
	lh.position = lh.position.lerp(l_target_pos, ht)
	lh.rotation_degrees = lh.rotation_degrees.lerp(l_target_rot, ht)
	rh.position = rh.position.lerp(r_target_pos, ht)
	rh.rotation_degrees = rh.rotation_degrees.lerp(r_target_rot, ht)
	HandBuilder.set_grip(_left_hand, l_grip)
	HandBuilder.set_grip(_right_hand, r_grip)
