extends "res://scripts/station_base.gd"

@onready var sheet_visual: MeshInstance3D = $SheetVisual
@onready var roller_mesh: MeshInstance3D = $RollerMesh
@onready var press_plate: MeshInstance3D = $PressPlate
@onready var auto_machine_mesh: Node3D = $AutoMachine
@onready var status_label: Label3D = $StatusLabel

var _minigame_active: bool = false
var _has_sheet_on_bed: bool = false
var _ink_progress: float = 0.0
var _last_tick_progress: float = 0.0
var _press_progress: float = 0.0
var _is_dragging: bool = false
var _last_mouse_pos: Vector2 = Vector2.ZERO
var _phase: int = 0 # 0 = inking, 1 = pressing, 2 = completing/done
var _anim_time: float = 0.0

var input_buffer: int = 0
var output_buffer: Array[Dictionary] = []
var is_jammed: bool = false
var _auto_cycles: int = 0
var _auto_timer: float = 0.0
var _jam_spill_timer: float = 0.0
var _hud: Node = null

var _input_stack_meshes: Array[MeshInstance3D] = []
var _output_stack_meshes: Array[MeshInstance3D] = []
var _plate_print_face: MeshInstance3D = null
var _ink_tray_mesh: MeshInstance3D = null
var _reveal_timer_id: int = 0


func _ready() -> void:
	super._ready()
	station_name = "Drucktisch"
	GameState.upgrade_purchased.connect(_on_upgrade)
	GameState.motif_updated.connect(_on_motif_updated)
	set_table_unlocked(false, false)
	_apply_3d_model()
	_build_table_stacks()
	_sync_auto_visual()
	_sync_press_plate_visual()
	_sync_roller_color()
	configure_status_label(status_label)
	_update_status_label()
	_park_press_plate_open()
	GameState.prestige_triggered.connect(_sync_auto_visual)


func set_hud(hud_node: Node) -> void:
	_hud = hud_node


func _apply_3d_model() -> void:
	var model := apply_glb_model("res://assets/models/print_station.glb", -0.425, ["TableTop"])
	if model == null:
		return
	attach_glb_part(model, "PressPlatePart", press_plate, false)
	attach_glb_part(model, "RollerPart", roller_mesh, false)
	if auto_machine_mesh != null:
		attach_glb_part(model, "AutoMachinePart", auto_machine_mesh.get_node_or_null("Body") as MeshInstance3D, true)


func _build_table_stacks() -> void:
	if sheet_visual != null:
		var bed_box := BoxMesh.new()
		bed_box.size = GameState.SIZE_SHEET
		sheet_visual.mesh = bed_box
		sheet_visual.scale = Vector3.ONE
		sheet_visual.visible = false

	if press_plate != null:
		if press_plate.mesh == null or press_plate.mesh is BoxMesh:
			var plate_box := BoxMesh.new()
			plate_box.size = Vector3(0.46, 0.04, 0.62)
			press_plate.mesh = plate_box
		press_plate.scale = Vector3.ONE

		_plate_print_face = press_plate.get_node_or_null("PlatePrintFace") as MeshInstance3D
		if _plate_print_face == null:
			_plate_print_face = MeshInstance3D.new()
			_plate_print_face.name = "PlatePrintFace"
			var face_plane := PlaneMesh.new()
			face_plane.size = Vector2(GameState.SIZE_SHEET.x, GameState.SIZE_SHEET.z)
			_plate_print_face.mesh = face_plane
			_plate_print_face.position = Vector3(0.0, -0.021, 0.0)
			_plate_print_face.rotation_degrees = Vector3(180.0, 0.0, 0.0)
			press_plate.add_child(_plate_print_face)

	_ink_tray_mesh = MeshInstance3D.new()
	var tray_box := BoxMesh.new()
	tray_box.size = Vector3(0.165, 0.010, 0.225)
	_ink_tray_mesh.mesh = tray_box
	_ink_tray_mesh.position = Vector3(-0.36, 0.432, -0.18)
	add_child(_ink_tray_mesh)

	var box := BoxMesh.new()
	box.size = GameState.SIZE_SHEET
	for i in range(6):
		var m := MeshInstance3D.new()
		m.mesh = box
		GameState.apply_printed_top(m, GameState.raw_sheet_texture)
		m.position = Vector3(-0.50, 0.435 + float(i) * 0.008, 0.16)
		m.visible = false
		add_child(m)
		_input_stack_meshes.append(m)

	for i in range(8):
		var m := MeshInstance3D.new()
		m.mesh = box
		m.position = Vector3(0.48, 0.435 + float(i) * 0.008, 0.0)
		m.rotation_degrees.y = (i % 3 - 1) * 3.0
		m.visible = false
		add_child(m)
		_output_stack_meshes.append(m)


func _sync_stacks() -> void:
	var s := GameState.get_sheet_visual_scale()
	for i in range(_input_stack_meshes.size()):
		_input_stack_meshes[i].visible = i < input_buffer
		_input_stack_meshes[i].scale = Vector3(s, 1.0, s)
	for i in range(_output_stack_meshes.size()):
		var m := _output_stack_meshes[i]
		m.visible = i < output_buffer.size()
		m.scale = Vector3(s, 1.0, s)
		if m.visible:
			var item := output_buffer[i]
			var cids: Array = item.get("card_ids", [])
			if cids.is_empty():
				var cid := int(item.get("card_id", GameState.active_card_id))
				GameState.apply_printed_top(m, GameState.get_sheet_texture_for(cid))
			else:
				GameState.apply_printed_top(m, GameState.get_multi_sheet_texture(cids))
	if sheet_visual != null:
		sheet_visual.scale = Vector3(s, 1.0, s)


func supports_intern() -> bool:
	return true


func _on_upgrade(id: String) -> void:
	if id == "sheet_size":
		_sync_auto_visual()
		_sync_stacks()
		_sync_press_plate_visual()
		_update_status_label()


func _on_motif_updated() -> void:
	_sync_roller_color()
	_sync_press_plate_visual()
	_sync_stacks()


func _sync_auto_visual() -> void:
	if auto_machine_mesh != null:
		auto_machine_mesh.visible = is_power_active()
	if press_plate != null:
		press_plate.visible = true
	if roller_mesh != null:
		roller_mesh.visible = true


func _sync_roller_color() -> void:
	if roller_mesh != null:
		var mat := roller_mesh.get_surface_override_material(0) as StandardMaterial3D
		if mat == null or mat.resource_path != "":
			mat = StandardMaterial3D.new()
			roller_mesh.set_surface_override_material(0, mat)
		mat.albedo_color = GameState.motif_color
		mat.roughness = 0.42
		mat.emission_enabled = (_minigame_active and _has_sheet_on_bed and _phase == 0)
		mat.emission = GameState.motif_color * 0.45
	if _ink_tray_mesh != null:
		var tmat := _ink_tray_mesh.get_surface_override_material(0) as StandardMaterial3D
		if tmat == null or tmat.resource_path != "":
			tmat = StandardMaterial3D.new()
			tmat.roughness = 0.25
			_ink_tray_mesh.set_surface_override_material(0, tmat)
		tmat.albedo_color = GameState.motif_color


func _sync_press_plate_visual() -> void:
	if _plate_print_face == null:
		return
	var mat := _plate_print_face.get_surface_override_material(0) as StandardMaterial3D
	if mat == null:
		mat = StandardMaterial3D.new()
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		mat.roughness = 0.65
		mat.metallic = 0.1
		_plate_print_face.set_surface_override_material(0, mat)
	if GameState.sheet_mix_mode and GameState.card_designs.size() >= 2:
		mat.albedo_texture = GameState.get_multi_sheet_texture(GameState.generate_sheet_card_ids())
	else:
		mat.albedo_texture = GameState.get_sheet_texture_for(GameState.active_card_id)
	if _has_sheet_on_bed and _phase == 0:
		var dry_plate := Color(0.42, 0.43, 0.46)
		mat.albedo_color = dry_plate.lerp(Color.WHITE, _ink_progress)
		mat.roughness = lerpf(0.75, 0.25, _ink_progress)
	else:
		mat.albedo_color = Color(0.88, 0.88, 0.90)
		mat.roughness = 0.45


func _park_press_plate_open() -> void:
	if press_plate == null:
		return
	press_plate.position = Vector3(0.0, 0.65, -0.22)
	press_plate.rotation_degrees = Vector3(-50.0, 0.0, 0.0)


func get_output_count() -> int:
	return output_buffer.size()


func get_prompt() -> String:
	if is_jammed:
		return "[E / Klick] STÖRUNG BEHEBEN! (Papierstau im Drucker)"
	if is_automated():
		var iname := get_automation_label()
		if output_buffer.size() > 0 and GameState.held_type != GameState.ItemType.RAW_SHEET and GameState.can_pickup(GameState.ItemType.UNCUT_SHEET, 1):
			return "[E / Klick] Druckbogen nehmen (%d bereit) | %s arbeitet" % [output_buffer.size(), iname]
		if GameState.held_type == GameState.ItemType.RAW_SHEET and GameState.held_count > 0:
			return "[E / Klick] Rohbogen einlegen (In: %d | Out: %d) | %s" % [input_buffer, output_buffer.size(), iname]
		if output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.UNCUT_SHEET, 1):
			return "[E / Klick] Druckbogen nehmen (%d bereit)" % output_buffer.size()
		return "Drucktisch (%s: In %d | Out %d)" % [iname, input_buffer, output_buffer.size()]
	else:
		var raw_avail := input_buffer + (GameState.held_count if GameState.held_type == GameState.ItemType.RAW_SHEET else 0)
		if raw_avail > 0:
			return "[E / Klick] Drucken (%d Rohbögen)" % raw_avail
		if output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.UNCUT_SHEET, 1):
			return "[E / Klick] Druckbogen vom Tisch nehmen (%d bereit)" % output_buffer.size()
		return "[E / Klick] Drucktisch / Motiv-Editor"


func get_secondary_prompt() -> String:
	if is_jammed or is_automated():
		return ""
	var raw_avail := input_buffer + (GameState.held_count if GameState.held_type == GameState.ItemType.RAW_SHEET else 0)
	if raw_avail > 0 and output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.UNCUT_SHEET, 1):
		return "[Q] Druckbogen nehmen (%d)" % output_buffer.size()
	return ""


func on_interact_secondary(_player_ref) -> void:
	if output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.UNCUT_SHEET, 1):
		_pickup_output_sheets()


func on_interact(player) -> void:
	if is_jammed:
		is_jammed = false
		GameState.play_step_complete_sfx()
		pulse_feedback(Color(0.35, 1.0, 0.55))
		GameState.action_feedback.emit("Drucker-Störung behoben!", Color(0.35, 1.0, 0.55), true)
		_update_status_label()
		return
	if is_automated():
		if output_buffer.size() > 0 and GameState.held_type != GameState.ItemType.RAW_SHEET and GameState.can_pickup(GameState.ItemType.UNCUT_SHEET, 1):
			_pickup_output_sheets()
			return
		if GameState.held_type == GameState.ItemType.RAW_SHEET and GameState.held_count > 0:
			var count := GameState.held_count
			var res := GameState.consume_held(GameState.ItemType.RAW_SHEET, count)
			if res.ok:
				input_buffer += count
				GameState.play_pickup_sfx()
				pulse_feedback(Color(0.35, 0.85, 1.0))
				_sync_stacks()
				_update_status_label()
			return
		if output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.UNCUT_SHEET, 1):
			_pickup_output_sheets()
			return
		GameState.play_error_sfx()
		GameState.toast_message.emit("Rohbogen bringen oder fertige Druckbögen abholen!")
		return

	# Manual mode: if nothing to print and finished sheets are waiting, pick them up directly
	var raw_avail := input_buffer + (GameState.held_count if GameState.held_type == GameState.ItemType.RAW_SHEET else 0)
	if raw_avail == 0 and output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.UNCUT_SHEET, 1):
		_pickup_output_sheets()
		return

	# Manual mode: enter 2.5D camera snap
	_reveal_timer_id += 1
	_try_load_sheet_from_player_or_buffer()
	if not _has_sheet_on_bed and sheet_visual != null:
		sheet_visual.visible = false
	_minigame_active = true
	player.enter_station_camera(self, camera_anchor.global_transform)
	_sync_roller_color()
	_sync_press_plate_visual()
	if _hud:
		if _hud.has_method("set_motif_editor_visible"):
			_hud.set_motif_editor_visible(true)
		_update_hint()


func _pickup_output_sheets() -> void:
	var taken := 0
	while output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.UNCUT_SHEET, 1):
		var item: Dictionary = output_buffer.pop_front()
		var cids: Array = item.get("card_ids", [])
		GameState.add_held(GameState.ItemType.UNCUT_SHEET, 1, float(item.get("quality", 1.0)), int(item.get("card_id", GameState.active_card_id)), 0.0, {}, cids)
		taken += 1
	if taken > 0:
		GameState.play_pickup_sfx()
		pulse_feedback(Color(0.3, 1.0, 0.5))
		GameState.action_feedback.emit("%d Druckbogen aufgenommen -> Schneidetisch!" % taken, Color(0.35, 1.0, 0.55), true)
		_sync_stacks()
		_update_status_label()


func _try_load_sheet_from_player_or_buffer() -> void:
	if _has_sheet_on_bed:
		return
	var loaded := false
	if GameState.held_type == GameState.ItemType.RAW_SHEET and GameState.held_count > 0:
		var res := GameState.consume_held(GameState.ItemType.RAW_SHEET, 1)
		if res.ok:
			loaded = true
	elif input_buffer > 0:
		input_buffer -= 1
		loaded = true
		_sync_stacks()
		_update_status_label()
	if loaded:
		_has_sheet_on_bed = true
		_ink_progress = 0.0
		_last_tick_progress = 0.0
		_press_progress = 0.0
		_phase = 0
		_reset_bed_visuals()


func _reset_bed_visuals() -> void:
	if sheet_visual == null:
		return
	sheet_visual.visible = _has_sheet_on_bed
	_update_sheet_ink_visual()
	roller_mesh.visible = true
	roller_mesh.scale = Vector3.ONE
	roller_mesh.position = Vector3(0.0, 0.62, -0.14)
	roller_mesh.rotation = Vector3(0.0, 0.0, -0.55)
	_park_press_plate_open()
	_sync_roller_color()
	_sync_press_plate_visual()


func _update_sheet_ink_visual() -> void:
	if sheet_visual == null:
		return
	# Bed holds a blank raw sheet until the press stamps it in _complete_print()
	GameState.apply_printed_top(sheet_visual, GameState.raw_sheet_texture, Color(0.95, 0.93, 0.88))
	_sync_press_plate_visual()


func on_exit_station() -> void:
	super.on_exit_station()
	_reveal_timer_id += 1
	_minigame_active = false
	_is_dragging = false
	if _has_sheet_on_bed and _phase < 2:
		# Return unfinished raw sheet to input buffer so nothing is lost
		input_buffer += 1
		_has_sheet_on_bed = false
		_sync_stacks()
		_update_status_label()
	if sheet_visual != null:
		sheet_visual.visible = false
	_sync_roller_color()
	_sync_press_plate_visual()
	if _hud:
		if _hud.has_method("set_motif_editor_visible"):
			_hud.set_motif_editor_visible(false)
		if _hud.has_method("set_minigame_state"):
			_hud.set_minigame_state({"visible": false})


func _raycast_press_plate(screen_pos: Vector2) -> Dictionary:
	if press_plate == null:
		return {}
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return {}
	var ray_orig := cam.project_ray_origin(screen_pos)
	var ray_dir := cam.project_ray_normal(screen_pos)
	var inv := press_plate.global_transform.affine_inverse()
	var lo := inv * ray_orig
	var ld := (inv.basis * ray_dir).normalized()
	if absf(ld.y) < 0.0001:
		return {}
	var t := (-0.035 - lo.y) / ld.y
	if t <= 0.0:
		return {}
	var local_hit := lo + ld * t
	var station_pos := global_transform.affine_inverse() * (press_plate.global_transform * local_hit)
	return {"pos": station_pos}


func _unhandled_input(event: InputEvent) -> void:
	if not _minigame_active or not _has_sheet_on_bed or _phase == 2:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_is_dragging = event.pressed
		_last_mouse_pos = event.position
	elif event is InputEventScreenTouch:
		_is_dragging = event.pressed
		_last_mouse_pos = event.position
	elif (event is InputEventMouseMotion or event is InputEventScreenDrag) and _is_dragging:
		var delta_px: Vector2 = event.position - _last_mouse_pos
		_last_mouse_pos = event.position
		if _phase == 0:
			var hit := _raycast_press_plate(event.position)
			if hit.has("pos"):
				var lp: Vector3 = hit["pos"]
				var prev_x := roller_mesh.position.x
				roller_mesh.position.x = clampf(lp.x, -0.18, 0.18)
				roller_mesh.position.y = clampf(lp.y, 0.56, 0.84)
				roller_mesh.position.z = clampf(lp.z, -0.28, -0.14)
				roller_mesh.rotation.z -= (roller_mesh.position.x - prev_x) * 14.0
			else:
				roller_mesh.position.x = clampf(roller_mesh.position.x + delta_px.x * 0.0018, -0.18, 0.18)
				roller_mesh.position.y = clampf(roller_mesh.position.y - delta_px.y * 0.0018, 0.56, 0.84)
				roller_mesh.rotation.z -= delta_px.x * 0.035
			_ink_progress = clampf(_ink_progress + delta_px.length() * 0.0026, 0.0, 1.0)
			_sync_press_plate_visual()
			if _ink_progress - _last_tick_progress >= 0.14:
				_last_tick_progress = _ink_progress
				GameState.play_tick_sfx(_ink_progress)
			_update_hint()
			if _ink_progress >= 1.0:
				_enter_press_phase()
		elif _phase == 1:
			if delta_px.y > 0.0:
				_advance_press(delta_px.y * 0.006)


func _enter_press_phase() -> void:
	_phase = 1
	_is_dragging = false
	_sync_roller_color()
	_sync_press_plate_visual()
	GameState.play_step_complete_sfx()
	GameState.action_feedback.emit("Presse eingefärbt! Jetzt auf den Rohbogen drücken", Color(0.35, 0.85, 1.0), true)
	# Park roller onto the ink tray off the bed so PressPlate doesn't clip through it
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(roller_mesh, "position", Vector3(-0.36, 0.48, -0.18), 0.18)
	tw.tween_property(press_plate, "position", Vector3(0.0, 0.68, 0.0), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(press_plate, "rotation_degrees", Vector3.ZERO, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_update_hint()


func _advance_press(amount: float) -> void:
	_press_progress = clampf(_press_progress + amount, 0.0, 1.0)
	press_plate.position.y = lerpf(0.68, 0.455, _press_progress)
	_update_hint()
	if _press_progress >= 1.0:
		_complete_print()


func _process(delta: float) -> void:
	super._process(delta)
	if is_automated():
		var can_run := (not is_jammed) and input_buffer > 0 and output_buffer.size() < get_output_buffer_cap()
		set_intern_working(has_intern() and can_run)
		if can_run:
			_auto_timer += delta * GameState.get_print_speed_mult() * get_automation_speed_mult()
			if _auto_timer >= 1.2:
				_auto_timer = 0.0
				input_buffer -= 1
				var sheet_cids := GameState.generate_sheet_card_ids()
				var cid := int(sheet_cids[0]) if not sheet_cids.is_empty() else GameState.advance_print_card_rotation()
				var q := 1.0 + get_intern_quality_bonus()
				var mal_chance := GameState.get_malfunction_chance() * (1.0 - get_intern_jam_resist())
				if randf() < mal_chance:
					q = 0.55
				output_buffer.append({"quality": q, "card_id": cid, "card_ids": sheet_cids})
				for scid in sheet_cids:
					GameState.record_cards_printed(int(scid), 1, q < 0.9)
				_auto_cycles += 1
				if _auto_cycles >= 8 and randf() < mal_chance:
					is_jammed = true
					_auto_cycles = 0
					GameState.play_error_sfx()
					GameState.toast_message.emit("Störung am Drucktisch! [E] zum Beheben.")
				else:
					GameState.play_print_sfx()
				_sync_stacks()
				_sync_press_plate_visual()
				_update_status_label()
				GameState.state_changed.emit()
				if sheet_visual and not _has_sheet_on_bed:
					sheet_visual.visible = false
		return
	set_intern_working(false)

	if _minigame_active and _has_sheet_on_bed:
		_anim_time += delta
		if _phase == 0 and not _is_dragging:
			roller_mesh.position.z = -0.14 + sin(_anim_time * 5.0) * 0.008
		elif _phase == 1:
			var holding_action: bool = Input.is_key_pressed(KEY_SPACE) or (_hud != null and _hud.has_method("is_minigame_action_held") and bool(_hud.is_minigame_action_held()))
			if holding_action:
				_advance_press(delta * 1.9)


func _complete_print() -> void:
	_phase = 2
	_is_dragging = false
	GameState.play_print_sfx()
	GameState.play_success_sfx()
	pulse_feedback(Color(0.3, 1.0, 0.5))
	var sheet_cids := GameState.generate_sheet_card_ids()
	var cid := int(sheet_cids[0]) if not sheet_cids.is_empty() else GameState.active_card_id
	if sheet_visual != null:
		sheet_visual.visible = true
		GameState.apply_printed_top(sheet_visual, GameState.get_multi_sheet_texture(sheet_cids))
	var quality := clampf(0.75 + _ink_progress * 0.25, 0.75, 1.0)
	_has_sheet_on_bed = false
	# Sheet moves to the table output stack!
	output_buffer.append({"quality": quality, "card_id": cid, "card_ids": sheet_cids})
	for scid in sheet_cids:
		GameState.record_cards_printed(int(scid), 1, quality < 0.9)
	_sync_stacks()
	GameState.state_changed.emit()
	GameState.action_feedback.emit("Druckbogen fertig! Liegt im Stapel rechts (%d bereit)" % output_buffer.size(), Color(0.35, 1.0, 0.55), true)
	_update_hint()
	_update_status_label()
	# Lift press plate so player sees the freshly stamped print briefly, then clear bed so it stays empty
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(press_plate, "position", Vector3(0.0, 0.65, -0.22), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(press_plate, "rotation_degrees", Vector3(-50.0, 0.0, 0.0), 0.22)
	_reveal_timer_id += 1
	var my_id := _reveal_timer_id
	get_tree().create_timer(0.45).timeout.connect(func():
		if my_id != _reveal_timer_id:
			return
		if _minigame_active and (input_buffer > 0 or (GameState.held_type == GameState.ItemType.RAW_SHEET and GameState.held_count > 0)):
			_try_load_sheet_from_player_or_buffer()
			_update_hint()
			return
		if sheet_visual != null and not _has_sheet_on_bed:
			sheet_visual.visible = false
		if _minigame_active and _player != null:
			_player.exit_station()
	)


func _take_output_from_station() -> void:
	_pickup_output_sheets()
	if _minigame_active:
		_update_hint()


func _update_hint() -> void:
	if _hud == null or not _hud.has_method("set_minigame_state"):
		return
	var take_txt := ""
	var take_cb := Callable()
	if output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.UNCUT_SHEET, 1):
		take_txt = "Nehmen (%d)" % output_buffer.size()
		take_cb = Callable(self, "_take_output_from_station")
	if not _has_sheet_on_bed and _phase != 2:
		_hud.set_minigame_state({
			"visible": true,
			"title": "DRUCKTISCH",
			"steps": ["0. Rohbogen holen"],
			"current_step": 0,
			"progress": 0.0,
			"instruction": "Kein Rohbogen! Links Motiv malen oder [Zurück] zum Regal (0).",
			"action_btn_text": "",
			"take_btn_text": take_txt,
			"take_cb": take_cb,
		})
	elif _phase == 0:
		_hud.set_minigame_state({
			"visible": true,
			"title": "DRUCKTISCH",
			"steps": ["1. Presse einfärben", "2. Auf Bogen pressen"],
			"current_step": 0,
			"progress": _ink_progress,
			"instruction": "Wische über die Druckplatte oben, um sie mit Farbe einzufärben!",
			"action_btn_text": "",
			"take_btn_text": take_txt,
			"take_cb": take_cb,
		})
	elif _phase == 1:
		_hud.set_minigame_state({
			"visible": true,
			"title": "DRUCKTISCH",
			"steps": ["1. Presse einfärben", "2. Auf Bogen pressen"],
			"current_step": 1,
			"progress": _press_progress,
			"instruction": "Nach UNTEN ziehen oder Button halten, um auf den Rohbogen zu drucken!",
			"action_btn_text": "DRÜCKEN!",
			"take_btn_text": take_txt,
			"take_cb": take_cb,
		})
	else:
		_hud.set_minigame_state({
			"visible": true,
			"title": "DRUCKTISCH",
			"steps": ["1. Presse einfärben", "2. Auf Bogen pressen"],
			"current_step": 2,
			"progress": 1.0,
			"instruction": "Gedruckt! Bogen liegt rechts im Ausgabestapel.",
			"action_btn_text": "",
			"take_btn_text": take_txt,
			"take_cb": take_cb,
		})


func _update_status_label() -> void:
	set_status_alert(status_label, is_jammed, "⚠ STÖRUNG", Color(1.0, 0.32, 0.28))


func conveyor_can_accept() -> bool:
	return not is_jammed and input_buffer < 8


func conveyor_can_accept_item(data: Dictionary) -> bool:
	return conveyor_can_accept() and int(data.get("item_type", GameState.ItemType.RAW_SHEET)) == GameState.ItemType.RAW_SHEET


func conveyor_receive_item(_data: Dictionary) -> void:
	conveyor_receive(1.0)


func conveyor_receive(_quality: float) -> void:
	input_buffer += 1
	_sync_stacks()
	_update_status_label()
	GameState.state_changed.emit()


func conveyor_try_take() -> Dictionary:
	if output_buffer.is_empty():
		return {"ok": false}
	var item: Dictionary = output_buffer.pop_front()
	_sync_stacks()
	_update_status_label()
	GameState.state_changed.emit()
	return {
		"ok": true,
		"quality": float(item.get("quality", 1.0)),
		"card_id": int(item.get("card_id", GameState.active_card_id)),
		"card_ids": item.get("card_ids", []),
		"item_type": GameState.ItemType.UNCUT_SHEET,
	}
