extends StaticBody3D

@export var station_name: String = "Station"
@onready var camera_anchor: Marker3D = get_node_or_null("CameraAnchor")

var _is_hovered: bool = false
var _is_guided: bool = false
var _player = null
var _highlight_mesh: MeshInstance3D = null
var _base_emission_enabled: bool = false
var _base_emission: Color = Color.BLACK
var _guide_beacon: MeshInstance3D = null
var _guide_time: float = 0.0
var _pulse_tween: Tween = null


func _ready() -> void:
	_highlight_mesh = get_node_or_null("TableTop")
	if _highlight_mesh != null:
		var mat := _highlight_mesh.get_surface_override_material(0) as StandardMaterial3D
		if mat != null:
			var dup := mat.duplicate() as StandardMaterial3D
			_highlight_mesh.set_surface_override_material(0, dup)
			_base_emission_enabled = dup.emission_enabled
			_base_emission = dup.emission
	_create_guide_beacon()


func configure_status_label(lbl: Label3D, hide_by_default: bool = true) -> void:
	if lbl == null:
		return
	lbl.font_size = 18
	lbl.pixel_size = 0.0024
	lbl.outline_size = 4
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	if hide_by_default:
		lbl.visible = false


func set_status_alert(lbl: Label3D, show_alert: bool, text: String = "", color: Color = Color(1.0, 0.32, 0.28)) -> void:
	if lbl == null:
		return
	lbl.visible = show_alert
	if show_alert:
		lbl.text = text
		lbl.modulate = color


func apply_glb_model(glb_path: String, y_offset: float = -0.425, hide_nodes: Array = ["TableTop"]) -> Node3D:
	if not ResourceLoader.exists(glb_path):
		return null
	var scene := load(glb_path) as PackedScene
	if scene == null:
		return null
	var root := scene.instantiate() as Node3D
	if root == null:
		return null

	for old_name in hide_nodes:
		var old_node := get_node_or_null(str(old_name)) as Node3D
		if old_node != null:
			old_node.visible = false

	root.name = "ModelRoot"
	root.position = Vector3(0.0, y_offset, 0.0)
	add_child(root)

	var main_mesh := root.get_node_or_null("MainMesh") as MeshInstance3D
	if main_mesh == null:
		main_mesh = _find_first_mesh(root)
	if main_mesh != null:
		_highlight_mesh = main_mesh
		if main_mesh.mesh != null and main_mesh.mesh.get_surface_count() > 0:
			var base_mat := main_mesh.mesh.surface_get_material(0)
			if base_mat is StandardMaterial3D:
				var dup := (base_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
				main_mesh.set_surface_override_material(0, dup)
				_base_emission_enabled = dup.emission_enabled
				_base_emission = dup.emission
	return root


func _find_first_mesh(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D:
		return node as MeshInstance3D
	for child in node.get_children():
		var found := _find_first_mesh(child)
		if found != null:
			return found
	return null


func attach_glb_part(model_root: Node3D, part_name: String, target_mesh: MeshInstance3D, keep_pivot_offset: bool = false) -> MeshInstance3D:
	if model_root == null or target_mesh == null:
		return null
	var part := model_root.get_node_or_null(part_name) as MeshInstance3D
	if part == null or part.mesh == null:
		return null
	target_mesh.set_surface_override_material(0, null)
	target_mesh.mesh = part.mesh
	target_mesh.scale = Vector3.ONE
	if keep_pivot_offset:
		target_mesh.position = model_root.position + part.position
	part.visible = false
	return part


func _create_guide_beacon() -> void:
	_guide_beacon = MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(0.28, 0.24, 0.28)
	_guide_beacon.mesh = prism
	_guide_beacon.rotation_degrees = Vector3(180, 0, 0)
	_guide_beacon.position = Vector3(0.0, 1.55, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.25, 0.95, 0.55)
	mat.emission_enabled = true
	mat.emission = Color(0.2, 0.95, 0.5)
	mat.emission_energy_multiplier = 1.6
	_guide_beacon.set_surface_override_material(0, mat)
	_guide_beacon.visible = false
	add_child(_guide_beacon)


func _process(delta: float) -> void:
	if _is_guided and _guide_beacon != null and _guide_beacon.visible:
		_guide_time += delta * 3.5
		_guide_beacon.position.y = 1.55 + sin(_guide_time) * 0.10
		_guide_beacon.rotation.y += delta * 2.2


func set_guided(guided: bool) -> void:
	_is_guided = guided
	if _guide_beacon != null:
		_guide_beacon.visible = guided
	_refresh_highlight()


func pulse_feedback(color: Color = Color(0.3, 1.0, 0.45)) -> void:
	if _highlight_mesh == null:
		return
	var mat := _highlight_mesh.get_surface_override_material(0) as StandardMaterial3D
	if mat == null:
		return
	if _pulse_tween != null and _pulse_tween.is_valid():
		_pulse_tween.kill()
	mat.emission_enabled = true
	mat.emission = color
	_pulse_tween = create_tween()
	_pulse_tween.tween_property(mat, "emission", _get_base_emission(), 0.38)
	_pulse_tween.tween_callback(_refresh_highlight)


func _get_base_emission() -> Color:
	if _is_hovered:
		return Color(0.32, 0.32, 0.16)
	if _is_guided:
		return Color(0.06, 0.18, 0.09)
	return _base_emission if _base_emission_enabled else Color.BLACK


func _refresh_highlight() -> void:
	if _highlight_mesh == null:
		return
	var mat := _highlight_mesh.get_surface_override_material(0) as StandardMaterial3D
	if mat == null:
		return
	var em := _get_base_emission()
	mat.emission_enabled = _base_emission_enabled or em != Color.BLACK
	mat.emission = em


func get_prompt() -> String:
	return "[E] %s" % station_name


func get_secondary_prompt() -> String:
	return ""


func interact(player) -> void:
	_player = player
	on_interact(player)


func interact_secondary(player) -> void:
	_player = player
	on_interact_secondary(player)


func on_interact_secondary(_player_ref) -> void:
	pass


func on_interact(_player_ref) -> void:
	pass


func on_exit_station() -> void:
	_player = null


func set_table_unlocked(unlocked: bool, animate: bool = false) -> void:
	visible = unlocked
	collision_layer = 1 if unlocked else 0
	collision_mask = 1 if unlocked else 0
	if unlocked and animate:
		scale = Vector3(0.2, 0.2, 0.2)
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		pulse_feedback(Color(0.3, 1.0, 0.5))


func set_hovered(hovered: bool) -> void:
	_is_hovered = hovered
	_refresh_highlight()


func check_output_overflow(buffer: Array, item_type: int, max_cap: int = 8) -> void:
	var cap := maxi(max_cap, 8 + (GameState.sheet_size_level - 1) * 4)
	while buffer.size() > cap:
		var spilled: Dictionary = buffer.pop_front()
		GameState.request_floor_spill(
			item_type,
			float(spilled.get("quality", 1.0)),
			int(spilled.get("card_id", GameState.active_card_id)),
			global_position,
			spilled.get("cut_info", {})
		)
