extends CharacterBody3D

const StationBase = preload("res://scripts/station_base.gd")
const Craft3DRigScript = preload("res://scripts/craft_3d_rig.gd")
const ThrownItemScript = preload("res://scripts/thrown_item.gd")

@export var move_speed: float = 4.6
@export var mouse_sensitivity: float = 0.0022

@onready var head: Node3D = $Head
@onready var camera_mount: Node3D = $Head/CameraMount
@onready var camera: Camera3D = $Head/CameraMount/Camera3D
@onready var raycast: RayCast3D = $Head/CameraMount/Camera3D/InteractRay
@onready var held_visual: Node3D = $Head/CameraMount/Camera3D/HeldVisual
@onready var held_mesh: MeshInstance3D = $Head/CameraMount/Camera3D/HeldVisual/MeshInstance3D

enum Mode {
	FPS,
	STATION,
	UI_MENU,
	PLACE_TABLE,
	PLACE_CONVEYOR,
	PLACE_POWER_LINE,
	BUILD_EDIT,
}

var mode: Mode = Mode.FPS
var active_station: StationBase = null
var hovered_station: Node = null
var hovered_belt: Node = null
var hovered_power_cable: Node = null
var _target_cam_transform: Transform3D
var _returning_to_head: bool = false
var _pitch: float = 0.0
var _hud: Node = null
var virtual_move_dir: Vector2 = Vector2.ZERO
var touch_look_sensitivity: float = 0.0045
var vacuum_equipped: bool = false
var touch_vacuum_held: bool = false
var _is_vacuuming: bool = false
var _vac_sfx_timer: float = 0.0
var _vacuum_root: Node3D = null
var _vacuum_nozzle_tip: Marker3D = null
var _vacuum_led_mat: StandardMaterial3D = null

var _placing_station: StationBase = null
var _placing_label: String = ""
var _is_moving_existing: bool = false
var _return_to_build_edit: bool = false
var build_demolish_mode: bool = false
var _orig_station_pos: Vector3 = Vector3.ZERO
var _orig_station_rot: Vector3 = Vector3.ZERO
var _instant_replace_pose: Dictionary = {}
var _ghost_root: Node3D = null
var _ghost_mesh: MeshInstance3D = null
var _ghost_mat: StandardMaterial3D = null
var _ghost_rot_deg: float = 0.0
var _ghost_valid: bool = false
var _ghost_pos: Vector3 = Vector3.ZERO

var _power_main: Node = null
var _power_source: Node3D = null
var _conveyor_main: Node = null
var _conveyor_source: StationBase = null
var _conveyor_waypoints: Array[Vector3] = []
var _conveyor_ghost_root: Node3D = null
var _conveyor_ghost_mat: StandardMaterial3D = null
var _conveyor_aim_pt: Vector3 = Vector3.ZERO
var _conveyor_ghost_valid: bool = false
var _conveyor_ghost_cost: float = 0.0
var _conveyor_ghost_tiles: int = 0
var _mp_pose_timer: float = 0.0


var _held_items: Array[MeshInstance3D] = []
var _held_mat_paper: StandardMaterial3D = null
var _held_mat_printed: StandardMaterial3D = null
var _hand_craft_rig: Node3D = null
var _fp_hands_root: Node3D = null
var _fp_left_hand: Dictionary = {}
var _fp_right_hand: Dictionary = {}
var _fp_hand_time: float = 0.0
var _fp_walk_phase: float = 0.0
var _fp_action_pulse: float = 0.0


func _ready() -> void:
	if not GameState.is_touch_controls():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if raycast != null:
		raycast.collision_mask = 9
		raycast.target_position = Vector3(0.0, 0.0, -3.6)
	_init_held_pool()
	_init_hand_craft_rig()
	_init_vacuum_tool()
	_init_fp_hands()
	_init_ghost_preview()
	GameState.state_changed.connect(_update_held_visual)
	GameState.motif_updated.connect(_update_held_visual)
	_update_held_visual()


func _init_ghost_preview() -> void:
	_ghost_root = Node3D.new()
	_ghost_root.visible = false
	_ghost_mesh = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.5, 0.85, 1.0)
	_ghost_mesh.mesh = box
	_ghost_mat = StandardMaterial3D.new()
	_ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_mat.albedo_color = Color(0.25, 0.95, 0.45, 0.48)
	_ghost_mat.emission_enabled = true
	_ghost_mat.emission = Color(0.15, 0.65, 0.3)
	_ghost_mesh.set_surface_override_material(0, _ghost_mat)
	_ghost_root.add_child(_ghost_mesh)

	# Front-side indicator bar (+Z is front of table)
	var front_bar := MeshInstance3D.new()
	var bar_box := BoxMesh.new()
	bar_box.size = Vector3(0.9, 0.06, 0.12)
	front_bar.mesh = bar_box
	front_bar.position = Vector3(0.0, 0.46, 0.46)
	front_bar.set_surface_override_material(0, _ghost_mat)
	_ghost_root.add_child(front_bar)
	get_tree().current_scene.call_deferred("add_child", _ghost_root)

	_conveyor_ghost_root = Node3D.new()
	_conveyor_ghost_root.visible = false
	_conveyor_ghost_mat = StandardMaterial3D.new()
	_conveyor_ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_conveyor_ghost_mat.albedo_color = Color(0.25, 0.95, 0.45, 0.50)
	_conveyor_ghost_mat.emission_enabled = true
	_conveyor_ghost_mat.emission = Color(0.15, 0.65, 0.3)
	get_tree().current_scene.call_deferred("add_child", _conveyor_ghost_root)


func _init_held_pool() -> void:
	if held_mesh != null:
		held_mesh.visible = false
	if held_visual != null:
		held_visual.position = Vector3(0.22, -0.17, -0.45)
		held_visual.rotation_degrees = Vector3(60.0, -18.0, 6.0)
	_held_mat_paper = StandardMaterial3D.new()
	_held_mat_paper.albedo_color = Color(0.94, 0.92, 0.86)
	_held_mat_printed = StandardMaterial3D.new()
	_held_mat_printed.albedo_color = Color.WHITE
	_held_mat_printed.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	for i in range(16):
		var m := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = GameState.SIZE_CARD
		m.mesh = box
		m.visible = false
		held_visual.add_child(m)
		_held_items.append(m)


func _init_hand_craft_rig() -> void:
	_hand_craft_rig = Craft3DRigScript.new()
	_hand_craft_rig.position = Vector3(0.0, -0.05, -0.54)
	_hand_craft_rig.rotation_degrees = Vector3(64.0, 0.0, 0.0)
	camera.add_child(_hand_craft_rig)


func _init_fp_hands() -> void:
	_fp_hands_root = Node3D.new()
	_fp_hands_root.name = "FirstPersonHands"
	camera.add_child(_fp_hands_root)

	var cuff_col := Color(0.85, 0.22, 0.16)
	if NetworkManager.is_connected_mp:
		var me: Dictionary = NetworkManager.peers.get(NetworkManager.my_id, {})
		var c: Variant = me.get("color", cuff_col)
		if c is Color:
			cuff_col = c

	_fp_left_hand = HandBuilder.create_hand(true, Color(0.92, 0.84, 0.76), cuff_col, 0.88)
	var lh := _fp_left_hand["root"] as Node3D
	lh.position = Vector3(-0.26, -0.22, -0.36)
	lh.rotation_degrees = Vector3(-16.0, 14.0, 10.0)
	_fp_hands_root.add_child(lh)

	_fp_right_hand = HandBuilder.create_hand(false, Color(0.92, 0.84, 0.76), cuff_col, 0.88)
	var rh := _fp_right_hand["root"] as Node3D
	rh.position = Vector3(0.26, -0.22, -0.36)
	rh.rotation_degrees = Vector3(-16.0, -14.0, -10.0)
	_fp_hands_root.add_child(rh)


func _init_vacuum_tool() -> void:
	_vacuum_root = Node3D.new()
	_vacuum_root.name = "VacuumTool"
	_vacuum_root.position = Vector3(0.25, -0.22, -0.44)
	_vacuum_root.rotation_degrees = Vector3(8.0, 12.0, -4.0)
	_vacuum_root.visible = false
	camera.add_child(_vacuum_root)

	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.88, 0.24, 0.18)
	body_mat.roughness = 0.4

	var dark_mat := StandardMaterial3D.new()
	dark_mat.albedo_color = Color(0.16, 0.18, 0.22)
	dark_mat.roughness = 0.55

	var chrome_mat := StandardMaterial3D.new()
	chrome_mat.albedo_color = Color(0.76, 0.79, 0.84)
	chrome_mat.metallic = 0.75
	chrome_mat.roughness = 0.28

	# Main motor housing
	var body := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.055
	bm.bottom_radius = 0.068
	bm.height = 0.24
	body.mesh = bm
	body.rotation_degrees = Vector3(90, 0, 0)
	body.set_surface_override_material(0, body_mat)
	_vacuum_root.add_child(body)

	# Handle
	var handle := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(0.036, 0.11, 0.045)
	handle.mesh = hm
	handle.position = Vector3(0.0, -0.075, 0.05)
	handle.rotation_degrees = Vector3(-18, 0, 0)
	handle.set_surface_override_material(0, dark_mat)
	_vacuum_root.add_child(handle)

	# Suction tube
	var tube := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.022
	tm.bottom_radius = 0.026
	tm.height = 0.24
	tube.mesh = tm
	tube.position = Vector3(0.0, -0.01, -0.22)
	tube.rotation_degrees = Vector3(90, 0, 0)
	tube.set_surface_override_material(0, chrome_mat)
	_vacuum_root.add_child(tube)

	# Wide flat nozzle
	var nozzle := MeshInstance3D.new()
	var nm := BoxMesh.new()
	nm.size = Vector3(0.11, 0.034, 0.055)
	nozzle.mesh = nm
	nozzle.position = Vector3(0.0, -0.015, -0.35)
	nozzle.set_surface_override_material(0, dark_mat)
	_vacuum_root.add_child(nozzle)

	# Power LED
	var led := MeshInstance3D.new()
	var lm := SphereMesh.new()
	lm.radius = 0.012
	lm.height = 0.024
	led.mesh = lm
	led.position = Vector3(0.0, 0.062, 0.02)
	_vacuum_led_mat = StandardMaterial3D.new()
	_vacuum_led_mat.albedo_color = Color(0.25, 0.85, 0.45)
	_vacuum_led_mat.emission_enabled = true
	_vacuum_led_mat.emission = Color(0.15, 0.55, 0.25)
	led.set_surface_override_material(0, _vacuum_led_mat)
	_vacuum_root.add_child(led)

	_vacuum_nozzle_tip = Marker3D.new()
	_vacuum_nozzle_tip.position = Vector3(0.0, -0.015, -0.38)
	_vacuum_root.add_child(_vacuum_nozzle_tip)


func toggle_vacuum_mode() -> void:
	if not GameState.vacuum_collector:
		return
	if mode != Mode.FPS:
		return
	vacuum_equipped = not vacuum_equipped
	_is_vacuuming = false
	touch_vacuum_held = false
	_update_held_visual()
	if _hud and _hud.has_method("on_vacuum_toggled"):
		_hud.on_vacuum_toggled(vacuum_equipped)
	if vacuum_equipped:
		GameState.play_pickup_sfx()
		GameState.toast_message.emit("Staubsauger ausgerüstet! [Linksklick / E / Saugen halten]")
	else:
		GameState.toast_message.emit("Staubsauger weggesteckt.")


func set_touch_vacuum_held(held: bool) -> void:
	touch_vacuum_held = held


func get_hand_craft_rig() -> Node3D:
	return _hand_craft_rig


func enter_hand_craft() -> void:
	active_station = null
	mode = Mode.STATION
	_returning_to_head = false
	_target_cam_transform = camera.global_transform
	if hovered_station != null:
		hovered_station.set_hovered(false)
		hovered_station = null
	if _hud and _hud.has_method("set_prompt"):
		_hud.set_prompt("")
	held_visual.visible = false
	if not GameState.is_touch_controls():
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _hud and _hud.has_method("on_player_mode_changed"):
		_hud.on_player_mode_changed(mode)
	NetworkManager.request_sync_soon()


func set_hud(hud_node: Node) -> void:
	_hud = hud_node


func apply_look_delta(delta_px: Vector2) -> void:
	if mode != Mode.FPS and mode != Mode.PLACE_TABLE and mode != Mode.PLACE_CONVEYOR and mode != Mode.PLACE_POWER_LINE and mode != Mode.BUILD_EDIT:
		return
	var sens: float = GameState.touch_sensitivity
	var y_sign: float = -1.0 if GameState.invert_y else 1.0
	rotate_y(-delta_px.x * sens)
	_pitch = clampf(_pitch - delta_px.y * sens * y_sign, deg_to_rad(-75.0), deg_to_rad(75.0))
	head.rotation.x = _pitch


func trigger_interact() -> void:
	if mode == Mode.FPS and hovered_station != null:
		_fp_action_pulse = 1.0
		hovered_station.interact(self)
		NetworkManager.request_sync_soon()
	elif mode == Mode.PLACE_TABLE or mode == Mode.PLACE_CONVEYOR or mode == Mode.PLACE_POWER_LINE:
		_fp_action_pulse = 1.0
		confirm_placement()
		NetworkManager.request_sync_soon()
	elif mode == Mode.BUILD_EDIT:
		_fp_action_pulse = 1.0
		if build_demolish_mode:
			if hovered_station != null or hovered_belt != null or hovered_power_cable != null:
				sell_hovered_object()
				NetworkManager.request_sync_soon()
		elif hovered_station != null:
			move_hovered_object()
		elif hovered_belt != null or hovered_power_cable != null:
			sell_hovered_object()
			NetworkManager.request_sync_soon()


func trigger_secondary_interact() -> void:
	if mode == Mode.FPS and hovered_station != null and not vacuum_equipped:
		if hovered_station.has_method("interact_secondary"):
			_fp_action_pulse = 1.0
			hovered_station.interact_secondary(self)
			NetworkManager.request_sync_soon()


func toggle_build_mode() -> void:
	if mode == Mode.FPS:
		mode = Mode.BUILD_EDIT
		build_demolish_mode = false
		_clear_build_hover()
		if not GameState.is_touch_controls():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if _hud and _hud.has_method("on_player_mode_changed"):
			_hud.on_player_mode_changed(mode)
		if _hud and _hud.has_method("set_build_demolish_mode"):
			_hud.set_build_demolish_mode(false)
		if _hud and _hud.has_method("set_build_cursor_unlocked"):
			_hud.set_build_cursor_unlocked(false)
		if _hud and _hud.has_method("set_build_edit_target"):
			_hud.set_build_edit_target("", "", false, 0.0, false)
		NetworkManager.request_sync_soon()
	elif mode == Mode.BUILD_EDIT:
		build_demolish_mode = false
		_clear_build_hover()
		mode = Mode.FPS
		if not GameState.is_touch_controls():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if _hud and _hud.has_method("set_build_demolish_mode"):
			_hud.set_build_demolish_mode(false)
		if _hud and _hud.has_method("set_build_cursor_unlocked"):
			_hud.set_build_cursor_unlocked(false)
		if _hud and _hud.has_method("set_build_edit_target"):
			_hud.set_build_edit_target("", "", false, 0.0, false)
		NetworkManager.request_sync_soon()
		if _hud and _hud.has_method("on_player_mode_changed"):
			_hud.on_player_mode_changed(mode)


func toggle_demolish_mode() -> void:
	if mode != Mode.BUILD_EDIT:
		return
	build_demolish_mode = not build_demolish_mode
	if _hud and _hud.has_method("set_build_demolish_mode"):
		_hud.set_build_demolish_mode(build_demolish_mode)


func toggle_build_cursor() -> void:
	if mode != Mode.BUILD_EDIT or GameState.is_touch_controls():
		return
	var unlocking := (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if unlocking else Input.MOUSE_MODE_CAPTURED
	if _hud and _hud.has_method("set_build_cursor_unlocked"):
		_hud.set_build_cursor_unlocked(unlocking)


func _clear_build_hover() -> void:
	if hovered_station != null:
		hovered_station.set_hovered(false)
		hovered_station = null
	if hovered_belt != null and is_instance_valid(hovered_belt) and hovered_belt.has_method("set_build_hovered"):
		hovered_belt.set_build_hovered(false)
	hovered_belt = null


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_B and (mode == Mode.FPS or mode == Mode.BUILD_EDIT):
		toggle_build_mode()
		return

	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_P and (mode == Mode.FPS or mode == Mode.UI_MENU):
		if _hud != null and _hud.has_method("toggle_intern_panel"):
			_hud.toggle_intern_panel()
		return

	if event is InputEventKey and event.pressed and event.keycode == KEY_V and mode == Mode.FPS and GameState.vacuum_collector:
		toggle_vacuum_mode()
		return

	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_O and mode == Mode.FPS:
		if GameState.held_type == GameState.ItemType.BOOSTER_PACK and GameState.held_count > 0:
			if _hud != null and _hud.has_method("open_held_booster_pack"):
				_hud.open_held_booster_pack()
		return

	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_G and mode == Mode.FPS:
		throw_held_item()
		return

	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		if mode == Mode.STATION and active_station != null:
			exit_station()
			return
		elif mode == Mode.BUILD_EDIT:
			toggle_build_mode()
			return
		elif mode == Mode.PLACE_CONVEYOR or mode == Mode.PLACE_TABLE or mode == Mode.PLACE_POWER_LINE:
			cancel_placement()
			return
		elif mode == Mode.UI_MENU:
			if _hud != null and _hud.has_method("close_all_menus"):
				_hud.close_all_menus()
			else:
				set_ui_menu_mode(false)
			return
		elif mode == Mode.FPS:
			if _hud != null and _hud.has_method("toggle_ingame_menu"):
				_hud.toggle_ingame_menu()
			elif Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			else:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			return

	if mode == Mode.FPS or mode == Mode.PLACE_TABLE or mode == Mode.PLACE_CONVEYOR or mode == Mode.BUILD_EDIT:
		if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			var sens: float = GameState.mouse_sensitivity
			var y_sign: float = -1.0 if GameState.invert_y else 1.0
			rotate_y(-event.relative.x * sens)
			_pitch = clampf(_pitch - event.relative.y * sens * y_sign, deg_to_rad(-75.0), deg_to_rad(75.0))
			head.rotation.x = _pitch
		elif mode == Mode.PLACE_TABLE and event is InputEventKey and event.pressed and event.keycode == KEY_R:
			rotate_placement()
		elif mode == Mode.BUILD_EDIT and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_X:
			sell_hovered_object()
			NetworkManager.request_sync_soon()
		elif mode == Mode.BUILD_EDIT and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F:
			toggle_power_hovered_object()
		elif mode == Mode.BUILD_EDIT and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Q:
			toggle_demolish_mode()
		elif mode == Mode.BUILD_EDIT and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_TAB:
			toggle_build_cursor()
		elif mode == Mode.BUILD_EDIT and event is InputEventKey and event.pressed and not event.echo and event.keycode >= KEY_1 and event.keycode <= KEY_9:
			if _hud != null and _hud.has_method("trigger_build_hotkey"):
				_hud.trigger_build_hotkey(event.keycode - KEY_1)
		elif mode == Mode.FPS and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Q:
			trigger_secondary_interact()
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT and (mode == Mode.PLACE_TABLE or mode == Mode.PLACE_CONVEYOR or mode == Mode.PLACE_POWER_LINE):
			cancel_placement()
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and event.device != -1:
			if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not GameState.is_touch_controls():
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				if mode == Mode.BUILD_EDIT and _hud and _hud.has_method("set_build_cursor_unlocked"):
					_hud.set_build_cursor_unlocked(false)
			elif mode == Mode.FPS and hovered_station != null and not vacuum_equipped:
				_fp_action_pulse = 1.0
				hovered_station.interact(self)
				NetworkManager.request_sync_soon()
			elif mode == Mode.PLACE_TABLE or mode == Mode.PLACE_CONVEYOR or mode == Mode.PLACE_POWER_LINE:
				_fp_action_pulse = 1.0
				confirm_placement()
			elif mode == Mode.BUILD_EDIT:
				trigger_interact()
		elif event.is_action_pressed("interact"):
			if mode == Mode.FPS and hovered_station != null and not vacuum_equipped:
				_fp_action_pulse = 1.0
				hovered_station.interact(self)
				NetworkManager.request_sync_soon()
			elif mode == Mode.PLACE_TABLE or mode == Mode.PLACE_CONVEYOR or mode == Mode.PLACE_POWER_LINE:
				_fp_action_pulse = 1.0
				confirm_placement()
			elif mode == Mode.BUILD_EDIT:
				trigger_interact()


func _physics_process(delta: float) -> void:
	if mode == Mode.FPS or mode == Mode.PLACE_TABLE or mode == Mode.PLACE_CONVEYOR or mode == Mode.PLACE_POWER_LINE or mode == Mode.BUILD_EDIT:
		var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		input_dir += virtual_move_dir
		if input_dir.length() > 1.0:
			input_dir = input_dir.normalized()
		var dir := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
		if dir != Vector3.ZERO:
			velocity.x = dir.x * move_speed
			velocity.z = dir.z * move_speed
		else:
			velocity.x = move_toward(velocity.x, 0.0, move_speed * 10.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, move_speed * 10.0 * delta)

		if not is_on_floor():
			velocity.y -= 14.0 * delta
		else:
			velocity.y = 0.0

		move_and_slide()
		if mode == Mode.FPS or mode == Mode.PLACE_CONVEYOR or mode == Mode.PLACE_POWER_LINE or mode == Mode.BUILD_EDIT:
			_update_raycast()
			if mode == Mode.PLACE_CONVEYOR:
				_update_conveyor_ghost()
		elif mode == Mode.PLACE_TABLE:
			_update_table_ghost()
		if mode == Mode.FPS and vacuum_equipped:
			_process_vacuum(delta)
		else:
			_is_vacuuming = false
	if NetworkManager.is_connected_mp:
		_mp_pose_timer += delta
		var pose_interval := 0.066 if (mode == Mode.FPS or mode == Mode.PLACE_TABLE or mode == Mode.PLACE_CONVEYOR or mode == Mode.BUILD_EDIT) else 0.16
		if _mp_pose_timer >= pose_interval:
			_mp_pose_timer = 0.0
			NetworkManager.send_player_pose(global_position, rotation.y, GameState.held_type, GameState.held_count, GameState.held_card_id)


func _process_vacuum(delta: float) -> void:
	var holding: bool = touch_vacuum_held or Input.is_action_pressed("interact")
	if not GameState.is_touch_controls() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		holding = true
	_is_vacuuming = holding
	if _vacuum_root != null:
		if _is_vacuuming:
			_vacuum_root.position = Vector3(0.25 + randf_range(-0.004, 0.004), -0.22 + randf_range(-0.004, 0.004), -0.44)
			if _vacuum_led_mat != null:
				_vacuum_led_mat.emission = Color(0.2, 0.95, 1.0)
				_vacuum_led_mat.emission_energy_multiplier = 2.2
		else:
			_vacuum_root.position = Vector3(0.25, -0.22, -0.44)
			if _vacuum_led_mat != null:
				_vacuum_led_mat.emission = Color(0.15, 0.55, 0.25)
				_vacuum_led_mat.emission_energy_multiplier = 1.0
	if not _is_vacuuming or _vacuum_nozzle_tip == null:
		return
	_vac_sfx_timer += delta
	if _vac_sfx_timer >= 0.26:
		_vac_sfx_timer = 0.0
		GameState.play_tick_sfx(0.25)

	var main_node := get_tree().current_scene
	if main_node == null:
		return
	var floor_root := main_node.get_node_or_null("FloorItems")
	if floor_root == null:
		return
	var nozzle_pos := _vacuum_nozzle_tip.global_position
	var cam_fwd := -camera.global_transform.basis.z
	for fi in floor_root.get_children():
		if not (fi is RigidBody3D) or not is_instance_valid(fi):
			continue
		var rb := fi as RigidBody3D
		var to_nozzle := nozzle_pos - rb.global_position
		var dist := to_nozzle.length()
		if dist < 0.55:
			if rb.has_method("on_vacuumed"):
				rb.on_vacuumed()
			continue
		if dist <= 4.4:
			var from_cam := (rb.global_position - camera.global_position).normalized()
			if dist < 1.4 or cam_fwd.dot(from_cam) > 0.35:
				var pull_dir := to_nozzle.normalized()
				var pull_speed := lerpf(11.5, 4.5, clampf(dist / 4.4, 0.0, 1.0))
				rb.linear_velocity = pull_dir * pull_speed + Vector3(0.0, 0.85, 0.0)
				rb.angular_velocity = Vector3(randf_range(-8, 8), randf_range(-8, 8), randf_range(-8, 8))


func _process(delta: float) -> void:
	if mode == Mode.STATION:
		camera.global_transform = camera.global_transform.interpolate_with(_target_cam_transform, clampf(delta * 10.0, 0.0, 1.0))
	elif _returning_to_head:
		camera.global_transform = camera.global_transform.interpolate_with(camera_mount.global_transform, clampf(delta * 12.0, 0.0, 1.0))
		if camera.global_position.distance_to(camera_mount.global_position) < 0.01:
			camera.transform = Transform3D.IDENTITY
			_returning_to_head = false
	_animate_fp_hands(delta)


func _animate_fp_hands(delta: float) -> void:
	if _fp_hands_root == null or _fp_left_hand.is_empty() or _fp_right_hand.is_empty():
		return
	_fp_hands_root.visible = (mode != Mode.STATION)
	if not _fp_hands_root.visible:
		return

	_fp_hand_time += delta
	_fp_action_pulse = maxf(0.0, _fp_action_pulse - delta * 5.2)
	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	var move_amt := clampf(horiz_speed / maxf(move_speed, 0.1), 0.0, 1.0)
	if move_amt > 0.05:
		_fp_walk_phase += delta * (7.0 + move_amt * 4.0)

	var idle_y := sin(_fp_hand_time * 2.1) * 0.006
	var bob_x := cos(_fp_walk_phase) * 0.012 * move_amt
	var bob_y := absf(sin(_fp_walk_phase)) * 0.014 * move_amt
	var reach_z := -sin(_fp_action_pulse * PI) * 0.095
	var reach_pitch := -sin(_fp_action_pulse * PI) * 18.0

	var holding := (held_visual != null and held_visual.visible)
	var two_handed := holding and (GameState.held_type == GameState.ItemType.RAW_SHEET or GameState.held_type == GameState.ItemType.UNCUT_SHEET)
	var vac_active := (mode == Mode.FPS and vacuum_equipped and GameState.vacuum_collector)

	# Left hand target
	var l_pos := Vector3(-0.26 + bob_x, -0.22 + idle_y - bob_y, -0.36)
	var l_rot := Vector3(-16.0, 14.0, 10.0)
	var l_grip := 0.14
	if two_handed:
		l_pos = Vector3(0.06 + bob_x * 0.4, -0.21 + idle_y * 0.5 - bob_y * 0.4, -0.44 + reach_z * 0.5)
		l_rot = Vector3(12.0, -28.0, 26.0)
		l_grip = 0.85

	# Right hand target
	var r_pos := Vector3(0.26 + bob_x, -0.22 - idle_y - bob_y, -0.36 + reach_z)
	var r_rot := Vector3(-16.0 + reach_pitch, -14.0, -10.0)
	var r_grip := 0.14 + _fp_action_pulse * 0.55

	if vac_active:
		var shake := Vector3(randf_range(-0.003, 0.003), randf_range(-0.003, 0.003), 0.0) if _is_vacuuming else Vector3.ZERO
		r_pos = Vector3(0.24, -0.24, -0.41) + shake
		r_rot = Vector3(-42.0, 8.0, -16.0)
		r_grip = 0.92
	elif holding:
		r_pos = Vector3(0.21 + bob_x * 0.4, -0.20 + idle_y * 0.5 - bob_y * 0.4, -0.44 + reach_z * 0.6)
		r_rot = Vector3(14.0 + reach_pitch * 0.4, 24.0, -24.0)
		r_grip = 0.88

	var lh := _fp_left_hand["root"] as Node3D
	var rh := _fp_right_hand["root"] as Node3D
	var ht := clampf(delta * 16.0, 0.0, 1.0)
	lh.position = lh.position.lerp(l_pos, ht)
	lh.rotation_degrees = lh.rotation_degrees.lerp(l_rot, ht)
	rh.position = rh.position.lerp(r_pos, ht)
	rh.rotation_degrees = rh.rotation_degrees.lerp(r_rot, ht)
	HandBuilder.set_grip(_fp_left_hand, l_grip)
	HandBuilder.set_grip(_fp_right_hand, r_grip)


func _update_raycast() -> void:
	var hit_station: Node = null
	var hit_belt: Node = null
	var hit_pcable: Node = null
	if raycast.is_colliding():
		var col := raycast.get_collider()
		if col is StationBase:
			hit_station = col
		elif mode == Mode.FPS and col != null and col.has_method("on_interact") and col.has_method("get_prompt"):
			hit_station = col
		elif mode == Mode.BUILD_EDIT and col != null and col.has_meta("conveyor_belt"):
			hit_belt = col.get_meta("conveyor_belt")
		elif mode == Mode.BUILD_EDIT and col != null and col.has_meta("power_cable"):
			hit_pcable = col.get_meta("power_cable")

	if mode == Mode.BUILD_EDIT:
		if _hud != null and _hud.has_method("is_replace_picker_open") and _hud.is_replace_picker_open():
			return
		var main_node := get_tree().current_scene
		if hit_station != null and main_node != null and main_node.has_method("get_station_upgrade_id"):
			if str(main_node.get_station_upgrade_id(hit_station)) == "":
				hit_station = null
		if hit_station != hovered_station:
			if hovered_station != null:
				hovered_station.set_hovered(false)
			hovered_station = hit_station
			if hovered_station != null:
				hovered_station.set_hovered(true)
		if hit_belt != hovered_belt:
			if hovered_belt != null and is_instance_valid(hovered_belt) and hovered_belt.has_method("set_build_hovered"):
				hovered_belt.set_build_hovered(false)
			hovered_belt = hit_belt
			if hovered_belt != null and is_instance_valid(hovered_belt) and hovered_belt.has_method("set_build_hovered"):
				hovered_belt.set_build_hovered(true)
		hovered_power_cable = hit_pcable
		if _hud and _hud.has_method("set_build_edit_target"):
			if hovered_station != null and main_node != null and main_node.has_method("get_station_upgrade_id"):
				var uid := str(main_node.get_station_upgrade_id(hovered_station))
				var refund := GameState.get_table_sell_value(uid)
				_hud.set_build_edit_target(hovered_station.station_name, uid, true, refund, true, hovered_station)
			elif hovered_belt != null and is_instance_valid(hovered_belt):
				var b_label := str(hovered_belt.get_belt_label()) if hovered_belt.has_method("get_belt_label") else "Fließband"
				var b_refund := float(hovered_belt.build_cost) if "build_cost" in hovered_belt else GameState.CONVEYOR_TILE_COST * 2.0
				_hud.set_build_edit_target(b_label, "conveyor", false, b_refund, true)
			elif hovered_power_cable != null and is_instance_valid(hovered_power_cable):
				_hud.set_build_edit_target("Stromkabel", "power_cable", false, GameState.POWER_CABLE_COST, true)
			else:
				_hud.set_build_edit_target("", "", false, 0.0, false)
		return

	if hit_station != hovered_station:
		if hovered_station != null:
			hovered_station.set_hovered(false)
		hovered_station = hit_station
		if hovered_station != null:
			hovered_station.set_hovered(true)

	if _hud and _hud.has_method("set_prompt"):
		if hovered_station != null:
			_hud.set_prompt(hovered_station.get_prompt())
		else:
			_hud.set_prompt("")
	if _hud and _hud.has_method("set_secondary_prompt"):
		if mode == Mode.FPS and hovered_station != null and not vacuum_equipped and hovered_station.has_method("get_secondary_prompt"):
			_hud.set_secondary_prompt(hovered_station.get_secondary_prompt())
		else:
			_hud.set_secondary_prompt("")


func enter_station(station: StationBase) -> void:
	active_station = station
	mode = Mode.STATION
	_returning_to_head = false
	if hovered_station != null:
		hovered_station.set_hovered(false)
		hovered_station = null
	if _hud and _hud.has_method("set_prompt"):
		_hud.set_prompt("")
	held_visual.visible = false
	if not GameState.is_touch_controls():
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _hud and _hud.has_method("on_player_mode_changed"):
		_hud.on_player_mode_changed(mode)
	NetworkManager.request_sync_soon()


func enter_station_camera(station: StationBase, target_transform: Transform3D) -> void:
	active_station = station
	mode = Mode.STATION
	_returning_to_head = false
	_target_cam_transform = target_transform
	if hovered_station != null:
		hovered_station.set_hovered(false)
		hovered_station = null
	if _hud and _hud.has_method("set_prompt"):
		_hud.set_prompt("")
	held_visual.visible = false
	if not GameState.is_touch_controls():
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _hud and _hud.has_method("on_player_mode_changed"):
		_hud.on_player_mode_changed(mode)
	NetworkManager.request_sync_soon()


func start_table_placement(station: StationBase, label_text: String, is_moving: bool = false) -> void:
	if not _instant_replace_pose.is_empty():
		var pose := _instant_replace_pose
		_instant_replace_pose = {}
		station.global_position = pose["pos"]
		station.rotation_degrees = pose["rot"]
		station.set_table_unlocked(true, true)
		GameState.play_success_sfx()
		GameState.action_feedback.emit("Ersetzt durch %s!" % label_text, Color(0.35, 1.0, 0.55), true)
		GameState.state_changed.emit()
		return

	_placing_station = station
	_placing_label = label_text
	_is_moving_existing = is_moving
	_return_to_build_edit = is_moving or (mode == Mode.BUILD_EDIT)
	if is_moving:
		_orig_station_pos = station.global_position
		_orig_station_rot = station.rotation_degrees
		_ghost_rot_deg = station.rotation_degrees.y
		station.set_table_unlocked(false, false)
	else:
		_ghost_rot_deg = 0.0
	mode = Mode.PLACE_TABLE
	if hovered_station != null:
		hovered_station.set_hovered(false)
		hovered_station = null
	if _hud and _hud.has_method("set_prompt"):
		_hud.set_prompt("")
	if _ghost_root != null:
		_ghost_root.visible = true
	_update_table_ghost()
	if not GameState.is_touch_controls():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if _hud and _hud.has_method("on_player_mode_changed"):
		_hud.on_player_mode_changed(mode)
	NetworkManager.request_sync_soon()
	if _hud and _hud.has_method("set_placement_hint"):
		_hud.set_placement_hint("%s platzieren: [Klick/E] Absetzen | [R] Drehen | [ESC/Rechtsklick] Abbruch" % _placing_label, true)


func move_hovered_object() -> void:
	if mode != Mode.BUILD_EDIT or hovered_station == null:
		return
	var st := hovered_station
	_clear_build_hover()
	start_table_placement(st, st.station_name, true)


func sell_hovered_object() -> void:
	if mode != Mode.BUILD_EDIT:
		return
	var main_node := get_tree().current_scene
	if main_node == null:
		return
	if hovered_power_cable != null and is_instance_valid(hovered_power_cable):
		var c := hovered_power_cable
		hovered_power_cable = null
		main_node.remove_power_cable(c, true)
		GameState.play_cash_sfx()
		GameState.action_feedback.emit("Stromkabel getrennt (+%.0f €)" % GameState.POWER_CABLE_COST, Color(1.0, 0.85, 0.25), true)
		if _hud and _hud.has_method("set_build_edit_target"):
			_hud.set_build_edit_target("", "", false, 0.0, false)
		NetworkManager.request_sync_soon()
		return
	if hovered_belt != null and is_instance_valid(hovered_belt):
		var b := hovered_belt
		_clear_build_hover()
		var refund := float(b.build_cost) if "build_cost" in b else GameState.CONVEYOR_TILE_COST * 2.0
		main_node.remove_conveyor(b)
		GameState.play_cash_sfx()
		GameState.action_feedback.emit("Fließband entfernt (+%.0f €)" % refund, Color(1.0, 0.85, 0.25), true)
		if _hud and _hud.has_method("set_build_edit_target"):
			_hud.set_build_edit_target("", "", false, 0.0, false)
		NetworkManager.request_sync_soon()
		return
	if hovered_station != null:
		var st := hovered_station
		var uid := str(main_node.get_station_upgrade_id(st))
		if uid == "":
			return
		_clear_build_hover()
		var removed_belts: int = main_node.remove_conveyors_for(st)
		var refund := GameState.sell_table(uid)
		st.set_table_unlocked(false, false)
		var msg := "%s verkauft (+%.1f €)" % [st.station_name, refund]
		if removed_belts > 0:
			msg += " + %d Band/Bänder erstattet" % removed_belts
		GameState.action_feedback.emit(msg, Color(1.0, 0.85, 0.25), true)
		if _hud and _hud.has_method("set_build_edit_target"):
			_hud.set_build_edit_target("", "", false, 0.0, false)
		NetworkManager.request_sync_soon()


func replace_hovered_table_with(new_uid: String) -> void:
	if hovered_station == null:
		return
	var main_node := get_tree().current_scene
	if main_node == null:
		return
	var old_st := hovered_station
	var old_uid := str(main_node.get_station_upgrade_id(old_st))
	if old_uid == "" or old_uid == new_uid:
		return
	var refund := GameState.get_table_sell_value(old_uid)
	var new_cost := GameState.get_upgrade_cost(new_uid)
	if GameState.money + refund < new_cost:
		GameState.play_error_sfx()
		GameState.toast_message.emit("Nicht genug Geld für Ersatz (benötigt %.0f € inkl. Verkauf)!" % new_cost)
		return
	var pose := {"pos": old_st.global_position, "rot": old_st.rotation_degrees}
	_clear_build_hover()
	main_node.remove_conveyors_for(old_st)
	GameState.sell_table(old_uid)
	old_st.set_table_unlocked(false, false)
	_instant_replace_pose = pose
	if not GameState.buy_upgrade(new_uid):
		_instant_replace_pose = {}
	NetworkManager.request_sync_soon()


func toggle_power_hovered_object() -> void:
	if mode != Mode.BUILD_EDIT or hovered_station == null:
		return
	var main_node := get_tree().current_scene
	if main_node != null and main_node.has_method("toggle_power_for_station"):
		if main_node.toggle_power_for_station(hovered_station as Node3D):
			NetworkManager.request_sync_soon()


func start_power_line_placement(main_node: Node) -> void:
	_return_to_build_edit = (mode == Mode.BUILD_EDIT)
	_power_main = main_node
	_power_source = null
	mode = Mode.PLACE_POWER_LINE
	if _hud and _hud.has_method("set_prompt"):
		_hud.set_prompt("")
	if not GameState.is_touch_controls():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if _hud and _hud.has_method("on_player_mode_changed"):
		_hud.on_player_mode_changed(mode)
	if _hud and _hud.has_method("set_placement_hint"):
		_hud.set_placement_hint("STROMKABEL: Generator -> Tisch (oder direkt Tisch anklicken) | [RMT/Esc] Abbrechen", true)


func start_conveyor_placement(main_node: Node) -> void:
	_return_to_build_edit = (mode == Mode.BUILD_EDIT)
	_conveyor_main = main_node
	_conveyor_source = null
	_conveyor_waypoints.clear()
	mode = Mode.PLACE_CONVEYOR
	if _hud and _hud.has_method("set_prompt"):
		_hud.set_prompt("")
	if not GameState.is_touch_controls():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if _hud and _hud.has_method("on_player_mode_changed"):
		_hud.on_player_mode_changed(mode)
	NetworkManager.request_sync_soon()
	if _conveyor_ghost_root != null:
		_conveyor_ghost_root.visible = true
	_update_conveyor_ghost()


func rotate_placement() -> void:
	if mode != Mode.PLACE_TABLE:
		return
	_ghost_rot_deg = fmod(_ghost_rot_deg + 90.0, 360.0)
	_update_table_ghost()


func confirm_placement() -> void:
	if mode == Mode.PLACE_TABLE and _placing_station != null:
		if not _ghost_valid:
			GameState.play_error_sfx()
			GameState.toast_message.emit("Hier ist kein Platz — weiter weg von Wänden/Tischen!")
			return
		var placed_station := _placing_station
		var was_moving := _is_moving_existing
		var return_build := _return_to_build_edit
		placed_station.global_position = _ghost_pos
		placed_station.rotation_degrees = Vector3(0.0, _ghost_rot_deg, 0.0)
		placed_station.set_table_unlocked(true, true)
		_placing_station = null
		_is_moving_existing = false
		_return_to_build_edit = false
		if was_moving:
			var main_node := get_tree().current_scene
			if main_node != null and main_node.has_method("rebuild_conveyors_for"):
				main_node.rebuild_conveyors_for(placed_station)
		if _ghost_root != null:
			_ghost_root.visible = false
		mode = Mode.BUILD_EDIT if return_build else Mode.FPS
		GameState.play_success_sfx()
		GameState.action_feedback.emit("%s platziert!" % _placing_label, Color(0.35, 1.0, 0.55), true)
		GameState.state_changed.emit()
		GameState.save_game()
		NetworkManager.request_sync_soon()
		if _hud and _hud.has_method("set_placement_hint"):
			_hud.set_placement_hint("", false)
		if _hud and _hud.has_method("on_player_mode_changed"):
			_hud.on_player_mode_changed(mode)
	elif mode == Mode.PLACE_CONVEYOR and _conveyor_main != null:
		if _conveyor_source == null:
			if hovered_station == null:
				GameState.play_error_sfx()
				GameState.toast_message.emit("Schau eine Start-Station an!")
				return
			if not _conveyor_main.is_valid_conveyor_source(hovered_station):
				GameState.play_error_sfx()
				GameState.toast_message.emit("Ungültiger Start! Wähle Rolle, Druck-, Schneide-, Stanz-, Splitter- oder Merger-Station.")
				return
			_conveyor_source = hovered_station
			_conveyor_waypoints.clear()
			GameState.play_step_complete_sfx()
			_conveyor_source.pulse_feedback(Color(0.3, 0.9, 1.0))
			_update_conveyor_ghost()
		else:
			if hovered_station != null:
				if not _conveyor_main.is_valid_conveyor_pair(_conveyor_source, hovered_station):
					GameState.play_error_sfx()
					GameState.toast_message.emit("Ungültiges Ziel! Verbinde in Produktionsrichtung (z. B. Druck -> Schnitt -> Stanze -> Kiste).")
					return
				var pts := _build_conveyor_preview_points(hovered_station)
				var tiles := GameState.get_conveyor_tiles_for_path(pts)
				var cost := GameState.get_conveyor_cost_for_path(pts)
				if not GameState.charge_conveyor(cost):
					GameState.play_error_sfx()
					GameState.toast_message.emit("Zu teuer! %d Felder kosten %.0f € (du hast %.0f €)." % [tiles, cost, GameState.money])
					return
				_conveyor_main.add_conveyor(_conveyor_source, hovered_station, cost, _conveyor_waypoints)
				var return_build := _return_to_build_edit
				_conveyor_source = null
				_conveyor_waypoints.clear()
				_conveyor_main = null
				_return_to_build_edit = false
				if _conveyor_ghost_root != null:
					_conveyor_ghost_root.visible = false
				mode = Mode.BUILD_EDIT if return_build else Mode.FPS
				GameState.play_success_sfx()
				GameState.action_feedback.emit("Fließband gebaut (%d Felder, -%.0f €)!" % [tiles, cost], Color(0.35, 1.0, 0.55), true)
				GameState.save_game()
				NetworkManager.request_sync_soon()
				if _hud and _hud.has_method("set_placement_hint"):
					_hud.set_placement_hint("", false)
				if _hud and _hud.has_method("on_player_mode_changed"):
					_hud.on_player_mode_changed(mode)
			else:
				# Place intermediate floor waypoint
				var last_pt := _conveyor_waypoints[_conveyor_waypoints.size() - 1] if not _conveyor_waypoints.is_empty() else Vector3(_conveyor_source.global_position.x, 0.44, _conveyor_source.global_position.z)
				if last_pt.distance_to(_conveyor_aim_pt) < 0.45:
					GameState.play_error_sfx()
					GameState.toast_message.emit("Wegpunkt weiter weg setzen!")
					return
				if not _conveyor_ghost_valid:
					GameState.play_error_sfx()
					GameState.toast_message.emit("Zu teuer (%d Felder = %.0f €) oder Limit erreicht!" % [_conveyor_ghost_tiles, _conveyor_ghost_cost])
					return
				_conveyor_waypoints.append(_conveyor_aim_pt)
				GameState.play_step_complete_sfx()
				_update_conveyor_ghost()
	elif mode == Mode.PLACE_POWER_LINE and _power_main != null:
		if hovered_station == null:
			GameState.play_error_sfx()
			GameState.toast_message.emit("Generator oder Arbeitsstation anvisieren!")
			return
		if _power_source == null:
			if _power_main.is_generator_station(hovered_station):
				_power_source = hovered_station as Node3D
				GameState.play_pickup_sfx()
				if _hud and _hud.has_method("set_placement_hint"):
					_hud.set_placement_hint("STROMKABEL: Jetzt Arbeitsstation zum Einstecken anklicken! | [RMT/Esc] Abbrechen", true)
			elif hovered_station.has_method("supports_power") and hovered_station.supports_power():
				if _power_main.toggle_power_for_station(hovered_station as Node3D):
					var return_build := _return_to_build_edit
					_power_source = null
					_power_main = null
					_return_to_build_edit = false
					mode = Mode.BUILD_EDIT if return_build else Mode.FPS
					GameState.save_game()
					NetworkManager.request_sync_soon()
					if _hud and _hud.has_method("set_placement_hint"):
						_hud.set_placement_hint("", false)
					if _hud and _hud.has_method("on_player_mode_changed"):
						_hud.on_player_mode_changed(mode)
			else:
				GameState.play_error_sfx()
				GameState.toast_message.emit("Diese Station benötigt keinen Strom.")
		else:
			if hovered_station.has_method("supports_power") and hovered_station.supports_power():
				if _power_main.add_power_cable(_power_source, hovered_station as Node3D, true):
					var kw := int(hovered_station.get_power_kw()) if hovered_station.has_method("get_power_kw") else 2
					GameState.play_success_sfx()
					GameState.action_feedback.emit("%s eingesteckt! (-%d kW, Auto-Betrieb ⚡)" % [hovered_station.station_name, kw], Color(0.25, 0.92, 1.0), true)
					var return_build := _return_to_build_edit
					_power_source = null
					_power_main = null
					_return_to_build_edit = false
					mode = Mode.BUILD_EDIT if return_build else Mode.FPS
					GameState.save_game()
					NetworkManager.request_sync_soon()
					if _hud and _hud.has_method("set_placement_hint"):
						_hud.set_placement_hint("", false)
					if _hud and _hud.has_method("on_player_mode_changed"):
						_hud.on_player_mode_changed(mode)
			else:
				GameState.play_error_sfx()
				GameState.toast_message.emit("Ziel ist keine gültige Arbeitsstation!")


func cancel_placement() -> void:
	if mode == Mode.PLACE_TABLE and _placing_station != null:
		var return_build := _return_to_build_edit
		_return_to_build_edit = false
		if _is_moving_existing:
			_placing_station.global_position = _orig_station_pos
			_placing_station.rotation_degrees = _orig_station_rot
			_placing_station.set_table_unlocked(true, false)
			_placing_station = null
			_is_moving_existing = false
			if _ghost_root != null:
				_ghost_root.visible = false
			mode = Mode.BUILD_EDIT
		else:
			var main_node := get_tree().current_scene
			if main_node != null and main_node.has_method("cancel_new_station_placement"):
				main_node.cancel_new_station_placement(_placing_station)
			_placing_station = null
			_is_moving_existing = false
			if _ghost_root != null:
				_ghost_root.visible = false
			mode = Mode.BUILD_EDIT if return_build else Mode.FPS
		if _hud and _hud.has_method("set_placement_hint"):
			_hud.set_placement_hint("", false)
		if _hud and _hud.has_method("on_player_mode_changed"):
			_hud.on_player_mode_changed(mode)
		NetworkManager.request_sync_soon()
	elif mode == Mode.PLACE_POWER_LINE:
		var return_build := _return_to_build_edit
		_return_to_build_edit = false
		_power_source = null
		_power_main = null
		mode = Mode.BUILD_EDIT if return_build else Mode.FPS
		GameState.toast_message.emit("Stromkabel-Verlegung abgebrochen.")
		if _hud and _hud.has_method("set_placement_hint"):
			_hud.set_placement_hint("", false)
		if _hud and _hud.has_method("on_player_mode_changed"):
			_hud.on_player_mode_changed(mode)
	elif mode == Mode.PLACE_CONVEYOR:
		var return_build := _return_to_build_edit
		_return_to_build_edit = false
		_conveyor_source = null
		_conveyor_waypoints.clear()
		_conveyor_main = null
		if _conveyor_ghost_root != null:
			_conveyor_ghost_root.visible = false
		mode = Mode.BUILD_EDIT if return_build else Mode.FPS
		GameState.toast_message.emit("Fließband-Bau abgebrochen.")
		if _hud and _hud.has_method("set_placement_hint"):
			_hud.set_placement_hint("", false)
		if _hud and _hud.has_method("on_player_mode_changed"):
			_hud.on_player_mode_changed(mode)


func _get_conveyor_floor_aim() -> Vector3:
	var origin := camera.global_position
	var fwd := -camera.global_transform.basis.z
	var raw_pt := origin + fwd * 3.2
	if fwd.y < -0.04:
		var t := (0.44 - origin.y) / fwd.y
		if t > 0.4 and t < 12.0:
			raw_pt = origin + fwd * t
	var b := GameState.get_hall_bounds()
	var gx := clampf(snappedf(raw_pt.x, 0.25), b.position.x, b.position.x + b.size.x)
	var gz := clampf(snappedf(raw_pt.z, 0.25), b.position.y, b.position.y + b.size.y)
	return Vector3(gx, 0.44, gz)


func _build_conveyor_preview_points(target_st: Node3D) -> Array[Vector3]:
	var pts: Array[Vector3] = []
	if _conveyor_source == null:
		return pts
	var first_aim := _conveyor_waypoints[0] if not _conveyor_waypoints.is_empty() else (target_st.global_position if target_st != null else _conveyor_aim_pt)
	var p0 := Vector3(_conveyor_source.global_position.x, 0.44, _conveyor_source.global_position.z)
	if _conveyor_source.has_method("get_conveyor_anchor"):
		p0 = _conveyor_source.get_conveyor_anchor(first_aim)
		p0.y = 0.44
	pts.append(p0)
	for wp in _conveyor_waypoints:
		pts.append(Vector3(wp.x, 0.44, wp.z))
	if target_st != null:
		var last_src := _conveyor_waypoints[_conveyor_waypoints.size() - 1] if not _conveyor_waypoints.is_empty() else p0
		var p1 := Vector3(target_st.global_position.x, 0.44, target_st.global_position.z)
		if target_st.has_method("get_conveyor_anchor"):
			p1 = target_st.get_conveyor_anchor(last_src)
			p1.y = 0.44
		pts.append(p1)
	else:
		pts.append(_conveyor_aim_pt)
	return pts


func _update_conveyor_ghost() -> void:
	if _conveyor_ghost_root == null or _conveyor_ghost_mat == null:
		return
	for c in _conveyor_ghost_root.get_children():
		c.queue_free()
	_conveyor_ghost_root.visible = true
	_conveyor_aim_pt = _get_conveyor_floor_aim()

	if _conveyor_source == null:
		var src_ok: bool = (hovered_station != null and _conveyor_main != null and bool(_conveyor_main.is_valid_conveyor_source(hovered_station)))
		_conveyor_ghost_valid = src_ok
		if src_ok:
			_conveyor_ghost_mat.albedo_color = Color(0.25, 0.95, 0.45, 0.50)
			_conveyor_ghost_mat.emission = Color(0.15, 0.65, 0.3)
		else:
			_conveyor_ghost_mat.albedo_color = Color(1.0, 0.28, 0.25, 0.52)
			_conveyor_ghost_mat.emission = Color(0.75, 0.15, 0.12)
		var pad := MeshInstance3D.new()
		var pbox := BoxMesh.new()
		pbox.size = Vector3(0.56, 0.12, 0.56)
		pad.mesh = pbox
		if hovered_station != null:
			pad.position = Vector3(hovered_station.global_position.x, 0.46, hovered_station.global_position.z)
		else:
			pad.position = _conveyor_aim_pt
		pad.set_surface_override_material(0, _conveyor_ghost_mat)
		_conveyor_ghost_root.add_child(pad)
		if _hud and _hud.has_method("set_placement_hint"):
			if src_ok:
				_hud.set_placement_hint("FLIESSBAND: Start [%s] | [Klick/E] Start setzen | [ESC/Rechtsklick] Abbruch" % hovered_station.station_name, false)
			else:
				_hud.set_placement_hint("FLIESSBAND: Start-Station anschauen (%.0f €/Feld) | [ESC/Rechtsklick] Abbruch" % GameState.CONVEYOR_TILE_COST, false)
		return

	var target_st: Node3D = hovered_station if hovered_station != null else null
	var pts := _build_conveyor_preview_points(target_st)
	_conveyor_ghost_tiles = GameState.get_conveyor_tiles_for_path(pts)
	_conveyor_ghost_cost = GameState.get_conveyor_cost_for_path(pts)

	var can_afford := GameState.money >= _conveyor_ghost_cost and GameState.conveyor_count < GameState.get_max_conveyors()
	var valid := can_afford
	if target_st != null:
		valid = valid and (_conveyor_main != null and _conveyor_main.is_valid_conveyor_pair(_conveyor_source, target_st))
	_conveyor_ghost_valid = valid

	if valid:
		_conveyor_ghost_mat.albedo_color = Color(0.25, 0.95, 0.45, 0.50)
		_conveyor_ghost_mat.emission = Color(0.15, 0.65, 0.3)
	else:
		_conveyor_ghost_mat.albedo_color = Color(1.0, 0.28, 0.25, 0.52)
		_conveyor_ghost_mat.emission = Color(0.75, 0.15, 0.12)

	for i in range(pts.size() - 1):
		var a := pts[i]
		var b := pts[i + 1]
		var diff := b - a
		var seg_len := maxf(0.25, diff.length())
		var seg_dir := diff.normalized() if diff.length() > 0.001 else Vector3.FORWARD
		var seg := MeshInstance3D.new()
		var sbox := BoxMesh.new()
		sbox.size = Vector3(0.48, 0.10, seg_len)
		seg.mesh = sbox
		seg.position = (a + b) * 0.5
		seg.rotation.y = atan2(seg_dir.x, seg_dir.z)
		seg.set_surface_override_material(0, _conveyor_ghost_mat)
		_conveyor_ghost_root.add_child(seg)

	for i in range(1, pts.size()):
		var hub := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.28
		cyl.bottom_radius = 0.28
		cyl.height = 0.12
		hub.mesh = cyl
		hub.position = pts[i]
		hub.set_surface_override_material(0, _conveyor_ghost_mat)
		_conveyor_ghost_root.add_child(hub)

	if _hud and _hud.has_method("set_placement_hint"):
		if target_st != null:
			if _conveyor_main != null and _conveyor_main.is_valid_conveyor_pair(_conveyor_source, target_st):
				var cost_str := "%d Felder = %.0f €" % [_conveyor_ghost_tiles, _conveyor_ghost_cost]
				var act_str := "[Klick/E] Platzieren" if can_afford else "[ZU TEUER!]"
				_hud.set_placement_hint("FLIESSBAND: %s -> %s (%s) | %s | [ESC/Rechtsklick] Abbruch" % [_conveyor_source.station_name, target_st.station_name, cost_str, act_str], false)
			else:
				_hud.set_placement_hint("FLIESSBAND: Ungültiges Ziel [%s] | [ESC/Rechtsklick] Abbruch" % target_st.station_name, false)
		else:
			var cost_str := "%d Felder = %.0f €" % [_conveyor_ghost_tiles, _conveyor_ghost_cost]
			var afford_str := "[Klick/E] Wegpunkt setzen" if can_afford else "[ZU TEUER!]"
			_hud.set_placement_hint("FLIESSBAND (%s): %s | Ziel-Station anklicken | [ESC/Rechtsklick] Abbruch" % [cost_str, afford_str], false)


func _update_table_ghost() -> void:
	if _ghost_root == null:
		return
	var forward := -camera.global_transform.basis.z
	var flat_fwd := Vector3(forward.x, 0.0, forward.z)
	if flat_fwd.length() < 0.05:
		flat_fwd = -global_transform.basis.z
	flat_fwd = flat_fwd.normalized()
	var dist := clampf(2.4 - clampf(_pitch, -0.7, 0.4) * 1.4, 1.7, 3.8)
	var raw_pos := global_position + flat_fwd * dist
	var b := GameState.get_hall_bounds()
	var gx := clampf(snappedf(raw_pos.x, 0.25), b.position.x, b.position.x + b.size.x)
	var gz := clampf(snappedf(raw_pos.z, 0.25), b.position.y, b.position.y + b.size.y)
	_ghost_pos = Vector3(gx, 0.425, gz)
	_ghost_root.global_position = _ghost_pos
	_ghost_root.rotation_degrees = Vector3(0.0, _ghost_rot_deg, 0.0)

	var is_basket := _placing_label == "Auffangkorb"
	if _ghost_mesh != null and _ghost_mesh.mesh is BoxMesh:
		(_ghost_mesh.mesh as BoxMesh).size = Vector3(0.68, 0.42, 0.54) if is_basket else Vector3(1.5, 0.85, 1.0)
	var valid := true
	var p_flat := Vector2(global_position.x, global_position.z)
	var g_flat := Vector2(gx, gz)
	if p_flat.distance_to(g_flat) < (0.85 if is_basket else 1.15):
		valid = false
	var stations_parent := get_tree().current_scene.get_node_or_null("Stations")
	if valid and stations_parent != null:
		for child in stations_parent.get_children():
			if child == _placing_station:
				continue
			if child is StationBase and child.visible:
				var c_flat := Vector2(child.global_position.x, child.global_position.z)
				var min_d := 0.95 if (is_basket or str(child.station_name) == "Auffangkorb") else 1.55
				if c_flat.distance_to(g_flat) < min_d:
					valid = false
					break
	_ghost_valid = valid
	if _ghost_mat != null:
		if valid:
			_ghost_mat.albedo_color = Color(0.25, 0.95, 0.45, 0.48)
			_ghost_mat.emission = Color(0.15, 0.65, 0.3)
		else:
			_ghost_mat.albedo_color = Color(1.0, 0.28, 0.25, 0.52)
			_ghost_mat.emission = Color(0.75, 0.15, 0.12)


func exit_station() -> void:
	if active_station != null:
		var s := active_station
		active_station = null
		s.on_exit_station()
	elif _hand_craft_rig != null and _hand_craft_rig.has_method("stop_craft"):
		_hand_craft_rig.stop_craft()
		if _hud and _hud.has_method("close_craft_modal_from_station"):
			_hud.close_craft_modal_from_station()
	mode = Mode.FPS
	_returning_to_head = true
	_update_held_visual()
	if not GameState.is_touch_controls():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if _hud and _hud.has_method("set_station_hint"):
		_hud.set_station_hint("")
	if _hud and _hud.has_method("on_player_mode_changed"):
		_hud.on_player_mode_changed(mode)
	NetworkManager.request_sync_soon()


func set_ui_menu_mode(open: bool) -> void:
	if open:
		mode = Mode.UI_MENU
		if not GameState.is_touch_controls():
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		mode = Mode.FPS
		if not GameState.is_touch_controls():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if _hud and _hud.has_method("on_player_mode_changed"):
		_hud.on_player_mode_changed(mode)
	NetworkManager.request_sync_soon()


func _update_held_visual() -> void:
	if _vacuum_root != null:
		_vacuum_root.visible = (mode == Mode.FPS and vacuum_equipped and GameState.vacuum_collector)
	if mode == Mode.STATION or vacuum_equipped or GameState.held_type == GameState.ItemType.NONE or GameState.held_count <= 0:
		held_visual.visible = false
		return

	held_visual.visible = true
	var vis_count := mini(GameState.held_count, _held_items.size())
	var item_size := GameState.get_item_size(GameState.held_type)

	for i in range(_held_items.size()):
		var m := _held_items[i]
		if i >= vis_count:
			m.visible = false
			continue
		m.visible = true
		m.scale = Vector3.ONE
		if m.mesh is BoxMesh:
			(m.mesh as BoxMesh).size = item_size
		var cid: int = int(GameState.held_card_ids[i]) if i < GameState.held_card_ids.size() else GameState.held_card_id
		var cids: Array = GameState.held_card_slots[i] if i < GameState.held_card_slots.size() else []
		var q: float = float(GameState.held_qualities[i]) if i < GameState.held_qualities.size() else GameState.held_quality
		var cinfo: Dictionary = GameState.held_cut_infos[i] if i < GameState.held_cut_infos.size() else {}
		var tex: Texture2D
		if GameState.held_type == GameState.ItemType.UNCUT_SHEET and not cids.is_empty():
			tex = GameState.get_multi_sheet_texture(cids)
		elif GameState.held_type == GameState.ItemType.CARD_STRIP and not cids.is_empty():
			tex = GameState.get_multi_strip_texture(cids, q, cinfo)
		else:
			tex = GameState.get_item_texture(GameState.held_type, cid, i % 2, q, cinfo)
		GameState.apply_printed_top(m, tex)
		var skew := float(cinfo.get("skew_deg", 0.0))
		if absf(skew) < 0.5 and q < 0.9:
			skew = 5.0 if (i % 2 == 0) else -5.0
		var mid := float(vis_count - 1) * 0.5
		var offset := float(i) - mid
		if GameState.held_type == GameState.ItemType.FINISHED_CARD:
			# Fan out individual cards like a real hand
			var spread := clampf(0.032 - float(vis_count) * 0.001, 0.012, 0.032)
			m.position = Vector3(offset * spread, float(i) * 0.0055, absf(offset) * 0.008)
			m.rotation_degrees = Vector3(0.0, -offset * clampf(8.0 - float(vis_count) * 0.3, 2.5, 8.0) + skew, 0.0)
		elif GameState.held_type == GameState.ItemType.CARD_STRIP:
			m.position = Vector3(offset * 0.020, float(i) * 0.007, offset * 0.012)
			m.rotation_degrees = Vector3(0.0, -offset * 5.0 + skew, 0.0)
		else:
			m.position = Vector3(offset * 0.006, float(i) * 0.007, offset * 0.006)
			m.rotation_degrees = Vector3(0.0, offset * 2.5, 0.0)


func throw_held_item() -> void:
	if GameState.held_type == GameState.ItemType.NONE or GameState.held_count <= 0:
		return
	if GameState.world_node == null:
		return
	var t := GameState.held_type
	var res := GameState.consume_held(t, 1)
	if not res.get("ok", false):
		return
	var q: float = float(res.get("quality", 1.0))
	var cid: int = int(res.get("card_id", GameState.active_card_id))
	var cuts: Array = res.get("cut_infos", [])
	var cinfo: Dictionary = cuts[0] if cuts.size() > 0 else {}
	var slots_arr: Array = res.get("card_slots", [])
	var slots: Array = slots_arr[0] if slots_arr.size() > 0 else []
	var bvals: Array = res.get("booster_values", [])
	var bval: float = float(bvals[0]) if bvals.size() > 0 else 0.0
	var packs_arr: Array = res.get("pack_cards", [])
	var pcards: Array = packs_arr[0] if packs_arr.size() > 0 else []

	var aim := -camera.global_transform.basis.z.normalized()
	var spawn_pos := camera.global_position + aim * 0.65 + Vector3(0.0, -0.12, 0.0)
	var vel := aim * 8.6 + Vector3(0.0, 2.7, 0.0)

	var proj := ThrownItemScript.new()
	proj.setup(t, q, cid, vel, cinfo, slots, bval, pcards)
	proj.position = spawn_pos
	GameState.world_node.add_child(proj)
	_fp_action_pulse = 1.0
	GameState.play_pickup_sfx()
	NetworkManager.request_sync_soon()
