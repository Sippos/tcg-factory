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
var assigned_intern_id: String = ""
var _intern_node: Node3D = null
var _intern_body_pivot: Node3D = null
var _intern_left_arm: MeshInstance3D = null
var _intern_right_arm: MeshInstance3D = null
var _intern_label: Label3D = null
var _intern_anim_time: float = 0.0
var _intern_working: bool = false
var is_powered: bool = false
var _power_plug_node: Node3D = null
var _power_led_mat: StandardMaterial3D = null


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
	if _intern_node != null and _intern_node.visible:
		if _intern_working:
			_intern_anim_time += delta * 8.5 * get_intern_speed_mult()
			if _intern_body_pivot != null:
				_intern_body_pivot.position.y = absf(sin(_intern_anim_time)) * 0.045
			if _intern_left_arm != null:
				_intern_left_arm.rotation.x = -0.55 + sin(_intern_anim_time) * 0.35
			if _intern_right_arm != null:
				_intern_right_arm.rotation.x = -0.55 - sin(_intern_anim_time) * 0.35
		else:
			if _intern_body_pivot != null:
				_intern_body_pivot.position.y = lerpf(_intern_body_pivot.position.y, 0.0, minf(1.0, delta * 8.0))
			if _intern_left_arm != null:
				_intern_left_arm.rotation.x = lerpf(_intern_left_arm.rotation.x, 0.0, minf(1.0, delta * 8.0))
			if _intern_right_arm != null:
				_intern_right_arm.rotation.x = lerpf(_intern_right_arm.rotation.x, 0.0, minf(1.0, delta * 8.0))
	if _power_plug_node != null and _power_plug_node.visible and _power_led_mat != null:
		var c := Color(1.0, 0.25, 0.22) if GameState.is_power_overloaded() else Color(0.18, 0.90, 1.0)
		_power_led_mat.albedo_color = c
		_power_led_mat.emission = c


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
	if not unlocked and assigned_intern_id != "":
		set_assigned_intern("")
	if unlocked and animate:
		scale = Vector3(0.2, 0.2, 0.2)
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		pulse_feedback(Color(0.3, 1.0, 0.5))


func set_hovered(hovered: bool) -> void:
	_is_hovered = hovered
	_refresh_highlight()


func get_output_buffer_cap(max_cap: int = 8) -> int:
	return maxi(max_cap, 10 + (GameState.sheet_size_level - 1) * 4)


func check_output_overflow(_buffer: Array, _item_type: int, _max_cap: int = 8) -> void:
	# Backpressure: stations pause when their output buffer is full instead of spilling onto the floor.
	pass


func supports_intern() -> bool:
	return false


func supports_power() -> bool:
	return supports_intern()


func get_power_kw() -> int:
	var n := station_name.to_lower()
	if "offset" in n or "hydraulik" in n:
		return 4
	if "holo" in n or "booster" in n or "grading" in n:
		return 3
	return 2


func get_power_socket_pos() -> Vector3:
	return global_position + (global_transform.basis * Vector3(-0.56, 0.14, 0.0))


func set_powered(powered: bool) -> void:
	is_powered = powered
	_refresh_power_plug_visual()
	_refresh_intern_visual()
	if has_method("_sync_auto_visual"):
		call("_sync_auto_visual")


func is_power_active() -> bool:
	return is_powered and not GameState.is_power_overloaded()


func is_automated() -> bool:
	return has_intern() or is_power_active()


func get_automation_label() -> String:
	if has_intern() and is_power_active():
		return "%s ⚡" % str(get_intern_data().get("name", "Praktikant"))
	if has_intern():
		return str(get_intern_data().get("name", "Praktikant"))
	if is_power_active():
		return "STROM AN ⚡"
	if is_powered and GameState.is_power_overloaded():
		return "ÜBERLAST!"
	return "Manuell"


func get_automation_speed_mult() -> float:
	if has_intern() and is_power_active():
		return get_intern_speed_mult() * 1.45 * GameState.get_power_synergy_mult()
	if has_intern():
		return get_intern_speed_mult()
	if is_power_active():
		return 1.0 + float(GameState.power_efficiency_level) * 0.12
	return 1.0


func _refresh_power_plug_visual() -> void:
	if not is_powered:
		if _power_plug_node != null:
			_power_plug_node.visible = false
		return
	if _power_plug_node == null:
		_power_plug_node = Node3D.new()
		_power_plug_node.name = "PowerPlugBox"
		_power_plug_node.position = Vector3(-0.56, 0.12, 0.0)
		add_child(_power_plug_node)

		var box := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.12, 0.16, 0.16)
		box.mesh = bm
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Color(0.15, 0.19, 0.24)
		bmat.metallic = 0.6
		bmat.roughness = 0.4
		box.set_surface_override_material(0, bmat)
		_power_plug_node.add_child(box)

		var led := MeshInstance3D.new()
		var lm := SphereMesh.new()
		lm.radius = 0.032
		led.mesh = lm
		led.position = Vector3(-0.06, 0.04, 0.0)
		_power_led_mat = StandardMaterial3D.new()
		_power_led_mat.emission_enabled = true
		_power_led_mat.emission_energy_multiplier = 2.0
		led.set_surface_override_material(0, _power_led_mat)
		_power_plug_node.add_child(led)
	_power_plug_node.visible = true
	if _power_led_mat != null:
		var c := Color(1.0, 0.25, 0.22) if GameState.is_power_overloaded() else Color(0.18, 0.90, 1.0)
		_power_led_mat.albedo_color = c
		_power_led_mat.emission = c


func has_intern() -> bool:
	return assigned_intern_id != "" and not GameState.get_intern(assigned_intern_id).is_empty()


func get_intern_data() -> Dictionary:
	return GameState.get_intern(assigned_intern_id)


func get_intern_speed_mult() -> float:
	if not has_intern():
		return 1.0
	return float(get_intern_data().get("speed_mult", 1.0))


func get_intern_quality_bonus() -> float:
	if not has_intern():
		return 0.0
	return float(get_intern_data().get("quality_bonus", 0.0))


func get_intern_jam_resist() -> float:
	if not has_intern():
		return 0.0
	return clampf(float(get_intern_data().get("jam_resist", 0.0)), 0.0, 0.90)


func set_intern_working(working: bool) -> void:
	_intern_working = working


func set_assigned_intern(intern_id: String) -> void:
	assigned_intern_id = intern_id
	_refresh_intern_visual()
	if has_method("_sync_auto_visual"):
		call("_sync_auto_visual")


func _refresh_intern_visual() -> void:
	var data := get_intern_data()
	if data.is_empty():
		if _intern_node != null:
			_intern_node.visible = false
		return
	if _intern_node == null:
		_build_intern_visual()
	_intern_node.visible = true
	var col := GameState.get_intern_rarity_color(str(data.get("rarity", "Azubi")))
	var shirt := _intern_body_pivot.get_node_or_null("Shirt") as MeshInstance3D
	if shirt != null:
		var mat := shirt.get_surface_override_material(0) as StandardMaterial3D
		if mat != null:
			mat.albedo_color = col
	if _intern_label != null:
		var spd := get_automation_speed_mult() if is_power_active() else float(data.get("speed_mult", 1.0))
		var p_tag := " ⚡" if is_power_active() else ""
		_intern_label.text = "%s\n%.2fx%s" % [str(data.get("name", "Praktikant")), spd, p_tag]
		_intern_label.modulate = col.lightened(0.25)


func _build_intern_visual() -> void:
	_intern_node = Node3D.new()
	_intern_node.name = "InternWorker"
	_intern_node.position = Vector3(0.0, -0.42, 0.72)
	add_child(_intern_node)

	_intern_body_pivot = Node3D.new()
	_intern_node.add_child(_intern_body_pivot)

	var shirt_mat := StandardMaterial3D.new()
	shirt_mat.albedo_color = Color(0.28, 0.76, 1.0)
	shirt_mat.roughness = 0.55

	var skin_mat := StandardMaterial3D.new()
	skin_mat.albedo_color = Color(0.92, 0.76, 0.64)
	skin_mat.roughness = 0.65

	var cap_mat := StandardMaterial3D.new()
	cap_mat.albedo_color = Color(0.14, 0.16, 0.22)
	cap_mat.roughness = 0.45

	var pants_mat := StandardMaterial3D.new()
	pants_mat.albedo_color = Color(0.18, 0.21, 0.28)
	pants_mat.roughness = 0.7

	var legs := MeshInstance3D.new()
	var legs_m := BoxMesh.new()
	legs_m.size = Vector3(0.22, 0.36, 0.16)
	legs.mesh = legs_m
	legs.position = Vector3(0.0, 0.18, 0.0)
	legs.set_surface_override_material(0, pants_mat)
	_intern_body_pivot.add_child(legs)

	var shirt := MeshInstance3D.new()
	shirt.name = "Shirt"
	var shirt_m := BoxMesh.new()
	shirt_m.size = Vector3(0.28, 0.36, 0.20)
	shirt.mesh = shirt_m
	shirt.position = Vector3(0.0, 0.54, 0.0)
	shirt.set_surface_override_material(0, shirt_mat)
	_intern_body_pivot.add_child(shirt)

	var head := MeshInstance3D.new()
	var head_m := BoxMesh.new()
	head_m.size = Vector3(0.20, 0.20, 0.20)
	head.mesh = head_m
	head.position = Vector3(0.0, 0.84, 0.0)
	head.set_surface_override_material(0, skin_mat)
	_intern_body_pivot.add_child(head)

	var cap := MeshInstance3D.new()
	var cap_m := BoxMesh.new()
	cap_m.size = Vector3(0.22, 0.06, 0.24)
	cap.mesh = cap_m
	cap.position = Vector3(0.0, 0.95, -0.02)
	cap.set_surface_override_material(0, cap_mat)
	_intern_body_pivot.add_child(cap)

	_intern_left_arm = MeshInstance3D.new()
	var arm_m := BoxMesh.new()
	arm_m.size = Vector3(0.08, 0.28, 0.08)
	_intern_left_arm.mesh = arm_m
	_intern_left_arm.position = Vector3(-0.19, 0.54, -0.04)
	_intern_left_arm.set_surface_override_material(0, shirt_mat)
	_intern_body_pivot.add_child(_intern_left_arm)

	_intern_right_arm = MeshInstance3D.new()
	_intern_right_arm.mesh = arm_m
	_intern_right_arm.position = Vector3(0.19, 0.54, -0.04)
	_intern_right_arm.set_surface_override_material(0, shirt_mat)
	_intern_body_pivot.add_child(_intern_right_arm)

	_intern_label = Label3D.new()
	_intern_label.position = Vector3(0.0, 1.18, 0.0)
	_intern_label.font_size = 18
	_intern_label.pixel_size = 0.0024
	_intern_label.outline_size = 4
	_intern_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_intern_node.add_child(_intern_label)
