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
var _last_held_card_id: int = -1


func setup(p_id: int, p_name: String, p_color: Color) -> void:
	peer_id = p_id
	display_name = p_name
	accent_color = p_color
	if _name_label != null:
		_name_label.text = display_name
	if _body_mat != null:
		_body_mat.albedo_color = accent_color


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
	position = position.lerp(_target_pos, t)
	rotation.y = lerp_angle(rotation.y, _target_rot_y, t)
