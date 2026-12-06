extends "res://scripts/station_base.gd"

@onready var strip_visual: MeshInstance3D = $StripVisual
@onready var punch_head: MeshInstance3D = $PunchHead
@onready var auto_machine_mesh: Node3D = $AutoMachine
@onready var status_label: Label3D = $StatusLabel

var _minigame_active: bool = false
var _has_strip: bool = false
var _completing: bool = false
var _strip_quality: float = 1.0
var _phase: int = 0 # 0 = align strip, 1 = pull lever, 2 = completing
var _align_progress: float = 0.0
var _last_tick_progress: float = 0.0
var _punch_progress: float = 0.0
var _is_dragging: bool = false
var _last_mouse_pos: Vector2 = Vector2.ZERO
var _target_bar: MeshInstance3D = null
var _card_left: MeshInstance3D = null
var _card_right: MeshInstance3D = null
var _waste_frame: MeshInstance3D = null
var _center_accuracy: float = 1.0
var _strip_cut_info: Dictionary = {}

var input_buffer: Array[Dictionary] = []
var output_buffer: Array[Dictionary] = []
var is_jammed: bool = false
var _auto_cycles: int = 0
var _strip_card_id: int = 1
var _strip_card_ids: Array = []
var _auto_timer: float = 0.0
var _jam_spill_timer: float = 0.0
var _reveal_timer_id: int = 0
var _hud: Node = null

var _input_stack_meshes: Array[MeshInstance3D] = []
var _output_stack_meshes: Array[MeshInstance3D] = []
var _phys_pieces: Array[RigidBody3D] = []


func _ready() -> void:
	super._ready()
	station_name = "Stanz-Station"
	var model := apply_glb_model("res://assets/models/punch_table.glb", -0.425, ["TableTop"])
	attach_glb_part(model, "PunchHeadPart", punch_head, false)
	if auto_machine_mesh != null:
		attach_glb_part(model, "AutoMachinePart", auto_machine_mesh.get_node_or_null("Body") as MeshInstance3D, true)
	GameState.upgrade_purchased.connect(_on_upgrade)
	GameState.motif_updated.connect(_sync_stacks)
	set_table_unlocked(false, false)
	_create_target_bar()
	_create_split_cards()
	_build_table_stacks()
	_sync_auto_visual()
	configure_status_label(status_label)
	_update_status_label()
	GameState.prestige_triggered.connect(_sync_auto_visual)


func _build_table_stacks() -> void:
	if strip_visual != null:
		var bed_strip := BoxMesh.new()
		bed_strip.size = GameState.SIZE_STRIP
		strip_visual.mesh = bed_strip
		var s := GameState.get_sheet_visual_scale()
		strip_visual.scale = Vector3(s, 1.0, s)

	var in_box := BoxMesh.new()
	in_box.size = GameState.SIZE_STRIP
	for i in range(6):
		var m := MeshInstance3D.new()
		m.mesh = in_box
		m.position = Vector3(-0.50, 0.435 + float(i) * 0.008, 0.16)
		m.visible = false
		add_child(m)
		_input_stack_meshes.append(m)

	var out_box := BoxMesh.new()
	out_box.size = GameState.SIZE_CARD
	for i in range(10):
		var m := MeshInstance3D.new()
		m.mesh = out_box
		m.position = Vector3(0.48, 0.435 + float(i) * 0.007, 0.0)
		m.rotation_degrees.y = (i % 4 - 1.5) * 4.0
		m.visible = false
		add_child(m)
		_output_stack_meshes.append(m)


func _sync_stacks() -> void:
	var s := GameState.get_sheet_visual_scale()
	for i in range(_input_stack_meshes.size()):
		var m := _input_stack_meshes[i]
		m.visible = i < input_buffer.size()
		m.scale = Vector3(s, 1.0, s)
		if m.visible:
			var item := input_buffer[i]
			var cid := int(item.get("card_id", GameState.active_card_id))
			var cids: Array = item.get("card_ids", [])
			if cids.is_empty():
				GameState.apply_printed_top(m, GameState.get_strip_texture_for(cid, i % 2))
			else:
				GameState.apply_printed_top(m, GameState.get_multi_strip_texture(cids))
	for i in range(_output_stack_meshes.size()):
		var m := _output_stack_meshes[i]
		m.visible = i < output_buffer.size()
		if m.visible:
			var item := output_buffer[i]
			var cid := int(item.get("card_id", GameState.active_card_id))
			var q := float(item.get("quality", 1.0))
			var cinfo: Dictionary = item.get("cut_info", {})
			GameState.apply_printed_top(m, GameState.get_miscut_card_texture(cid, q, cinfo))


func _create_target_bar() -> void:
	_target_bar = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.48, 0.014, 0.022)
	_target_bar.mesh = box
	_target_bar.position = Vector3(0.0, 0.438, -0.155)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 0.95, 0.45)
	mat.emission_enabled = true
	mat.emission = Color(0.2, 0.9, 0.4) * 0.7
	_target_bar.set_surface_override_material(0, mat)
	_target_bar.visible = false
	add_child(_target_bar)


func _create_split_cards() -> void:
	var box := BoxMesh.new()
	box.size = GameState.SIZE_CARD
	_card_left = MeshInstance3D.new()
	_card_left.mesh = box
	_card_left.visible = false
	add_child(_card_left)
	_card_right = MeshInstance3D.new()
	_card_right.mesh = box
	_card_right.visible = false
	add_child(_card_right)

	_waste_frame = MeshInstance3D.new()
	var wbox := BoxMesh.new()
	wbox.size = GameState.SIZE_STRIP
	_waste_frame.mesh = wbox
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.92, 0.90, 0.84)
	_waste_frame.set_surface_override_material(0, wmat)
	_waste_frame.visible = false
	add_child(_waste_frame)


func set_hud(hud_node: Node) -> void:
	_hud = hud_node


func supports_intern() -> bool:
	return true


func _on_upgrade(id: String) -> void:
	if id == "sheet_size":
		_sync_auto_visual()
		_sync_stacks()
		_update_status_label()


func _sync_auto_visual() -> void:
	if auto_machine_mesh != null:
		auto_machine_mesh.visible = is_power_active()


func get_output_count() -> int:
	return output_buffer.size()


func get_prompt() -> String:
	if is_jammed:
		return "[E / Klick] STÖRUNG BEHEBEN! (Stanze klemmt)"
	if is_automated():
		var iname := get_automation_label()
		if output_buffer.size() > 0 and GameState.held_type != GameState.ItemType.CARD_STRIP and GameState.can_pickup(GameState.ItemType.FINISHED_CARD, 1):
			return "[E / Klick] Fertige Karten nehmen (%d bereit) | %s" % [output_buffer.size(), iname]
		if GameState.held_type == GameState.ItemType.CARD_STRIP and GameState.held_count > 0:
			return "[E / Klick] Streifen einlegen (In: %d | Out: %d) | %s" % [input_buffer.size(), output_buffer.size(), iname]
		if output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.FINISHED_CARD, 1):
			return "[E / Klick] Fertige Karten nehmen (%d bereit)" % output_buffer.size()
		return "Stanz-Station (%s: In %d | Out %d)" % [iname, input_buffer.size(), output_buffer.size()]
	else:
		var strip_avail := input_buffer.size() + (GameState.held_count if GameState.held_type == GameState.ItemType.CARD_STRIP else 0)
		if strip_avail > 0:
			return "[E / Klick] Streifen stanzen (%d bereit)" % strip_avail
		if output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.FINISHED_CARD, 1):
			return "[E / Klick] Fertige Karten nehmen (%d bereit)" % output_buffer.size()
		return "Stanz-Station (benötigt Karten-Streifen)"


func get_secondary_prompt() -> String:
	if is_jammed or is_automated():
		return ""
	var strip_avail := input_buffer.size() + (GameState.held_count if GameState.held_type == GameState.ItemType.CARD_STRIP else 0)
	if strip_avail > 0 and output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.FINISHED_CARD, 1):
		return "[Q] Karten nehmen (%d)" % output_buffer.size()
	return ""


func on_interact_secondary(_player_ref) -> void:
	if output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.FINISHED_CARD, 1):
		_pickup_output_cards()


func on_interact(player) -> void:
	if is_jammed:
		is_jammed = false
		GameState.play_step_complete_sfx()
		pulse_feedback(Color(0.35, 1.0, 0.55))
		GameState.action_feedback.emit("Stanze wieder frei!", Color(0.35, 1.0, 0.55), true)
		_update_status_label()
		return
	if is_automated():
		if output_buffer.size() > 0 and GameState.held_type != GameState.ItemType.CARD_STRIP and GameState.can_pickup(GameState.ItemType.FINISHED_CARD, 1):
			_pickup_output_cards()
			return
		if GameState.held_type == GameState.ItemType.CARD_STRIP and GameState.held_count > 0:
			var count := GameState.held_count
			var res := GameState.consume_held(GameState.ItemType.CARD_STRIP, count)
			if res.ok:
				var ids: Array = res.get("card_ids", [])
				var slots: Array = res.get("card_slots", [])
				var qs: Array = res.get("qualities", [])
				var cinfos: Array = res.get("cut_infos", [])
				for i in range(count):
					var cid_i := int(ids[i]) if i < ids.size() else GameState.active_card_id
					input_buffer.append({
						"quality": float(qs[i]) if i < qs.size() else float(res.quality),
						"card_id": cid_i,
						"card_ids": slots[i] if i < slots.size() else [cid_i],
						"cut_info": cinfos[i] if i < cinfos.size() else {},
					})
				GameState.play_pickup_sfx()
				pulse_feedback(Color(0.35, 0.85, 1.0))
				_sync_stacks()
				_update_status_label()
			return
		if output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.FINISHED_CARD, 1):
			_pickup_output_cards()
			return
		GameState.play_error_sfx()
		GameState.toast_message.emit("Streifen einlegen oder fertige Karten abholen!")
		return

	var strip_avail := input_buffer.size() + (GameState.held_count if GameState.held_type == GameState.ItemType.CARD_STRIP else 0)
	if strip_avail == 0 and output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.FINISHED_CARD, 1):
		_pickup_output_cards()
		return

	_reveal_timer_id += 1
	if _load_next_strip():
		_minigame_active = true
		player.enter_station_camera(self, camera_anchor.global_transform)
		_update_hint()
	else:
		GameState.play_error_sfx()
		pulse_feedback(Color(1.0, 0.35, 0.3))
		GameState.toast_message.emit("Du brauchst Karten-Streifen vom Schneidetisch!")


func _pickup_output_cards() -> void:
	var taken := 0
	while output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.FINISHED_CARD, 1):
		var item: Dictionary = output_buffer.pop_front()
		GameState.add_held(GameState.ItemType.FINISHED_CARD, 1, float(item.get("quality", 1.0)), int(item.get("card_id", GameState.active_card_id)), 0.0, item.get("cut_info", {}))
		taken += 1
	if taken > 0:
		GameState.play_pickup_sfx()
		pulse_feedback(Color(0.3, 1.0, 0.5))
		GameState.action_feedback.emit("%d Karten aufgenommen -> Booster-Tisch / Kiste!" % taken, Color(0.35, 1.0, 0.55), true)
		_sync_stacks()
		_update_status_label()


func _load_next_strip() -> bool:
	var q := 1.0
	var cid := GameState.active_card_id
	var cids: Array = []
	var cinfo: Dictionary = {}
	var loaded := false
	if GameState.held_type == GameState.ItemType.CARD_STRIP and GameState.held_count > 0:
		var res := GameState.consume_held(GameState.ItemType.CARD_STRIP, 1)
		if res.ok:
			q = res.quality
			cid = int(res.get("card_id", GameState.active_card_id))
			cids = res.get("slot_card_ids", [cid])
			cinfo = res.get("cut_info", {})
			loaded = true
	elif input_buffer.size() > 0:
		var item: Dictionary = input_buffer.pop_front()
		q = float(item.get("quality", 1.0))
		cid = int(item.get("card_id", GameState.active_card_id))
		cids = item.get("card_ids", [cid])
		cinfo = item.get("cut_info", {})
		loaded = true
		_sync_stacks()
		_update_status_label()
	if not loaded:
		return false
	_has_strip = true
	_completing = false
	_strip_quality = q
	_strip_card_id = cid
	_strip_card_ids = cids.duplicate()
	_strip_cut_info = cinfo.duplicate(true)
	_phase = 0
	_align_progress = 0.0
	_last_tick_progress = 0.0
	_punch_progress = 0.0
	_reset_visuals()
	return true


func _reset_visuals() -> void:
	var s := GameState.get_sheet_visual_scale()
	strip_visual.visible = true
	strip_visual.scale = Vector3(s, 1.0, s)
	strip_visual.position = Vector3(0.0, 0.435, 0.24)
	punch_head.position = Vector3(0.0, 0.72, 0.0)
	_center_accuracy = 1.0
	if _target_bar != null:
		_target_bar.visible = true
		_update_target_bar_color(0.0)
	if _card_left != null:
		_card_left.visible = false
	if _card_right != null:
		_card_right.visible = false
	if _waste_frame != null:
		_waste_frame.visible = false
	GameState.apply_printed_top(strip_visual, GameState.get_multi_strip_texture(_strip_card_ids))


func _update_target_bar_color(align_p: float) -> void:
	if _target_bar == null:
		return
	var mat := _target_bar.get_surface_override_material(0) as StandardMaterial3D
	if mat == null:
		return
	var err := absf(align_p - 1.0)
	var col := Color(0.2, 0.95, 0.45) if err < 0.09 else (Color(1.0, 0.82, 0.2) if err < 0.22 else Color(1.0, 0.35, 0.25))
	mat.albedo_color = col
	mat.emission = col * 0.7


func _clear_phys_pieces() -> void:
	for rb in _phys_pieces:
		if is_instance_valid(rb):
			rb.queue_free()
	_phys_pieces.clear()


func _spawn_phys_piece(box_size: Vector3, local_pos: Vector3, tex: Texture2D, paper_col: Color, impulse: Vector3, ang_vel: Vector3) -> void:
	var rb := RigidBody3D.new()
	rb.mass = 0.25
	rb.collision_layer = 0
	rb.collision_mask = 1
	rb.continuous_cd = true
	rb.linear_damp = 0.8
	rb.angular_damp = 1.5
	rb.position = Vector3(local_pos.x, maxf(local_pos.y, 0.46), local_pos.z)
	var col := CollisionShape3D.new()
	var cs := BoxShape3D.new()
	cs.size = box_size
	col.shape = cs
	rb.add_child(col)
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = box_size
	m.mesh = bm
	GameState.apply_printed_top(m, tex, paper_col)
	rb.add_child(m)
	add_child(rb)
	rb.apply_central_impulse(global_transform.basis * impulse)
	rb.angular_velocity = ang_vel
	_phys_pieces.append(rb)
	get_tree().create_timer(1.4).timeout.connect(func():
		if is_instance_valid(rb):
			rb.queue_free()
	)


func _raycast_bed(screen_pos: Vector2) -> Dictionary:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return {}
	var ray_orig := cam.project_ray_origin(screen_pos)
	var ray_dir := cam.project_ray_normal(screen_pos)
	var inv := global_transform.affine_inverse()
	var lo := inv * ray_orig
	var ld := (inv.basis * ray_dir).normalized()
	if absf(ld.y) < 0.0001:
		return {}
	var t := (0.435 - lo.y) / ld.y
	if t <= 0.0:
		return {}
	return {"pos": lo + ld * t}


func on_exit_station() -> void:
	super.on_exit_station()
	_reveal_timer_id += 1
	_minigame_active = false
	_is_dragging = false
	_completing = false
	_clear_phys_pieces()
	if _has_strip:
		input_buffer.push_front({"quality": _strip_quality, "card_id": _strip_card_id, "cut_info": _strip_cut_info})
		_has_strip = false
		_sync_stacks()
		_update_status_label()
	strip_visual.visible = false
	if _card_left != null:
		_card_left.visible = false
	if _card_right != null:
		_card_right.visible = false
	if _target_bar != null:
		_target_bar.visible = false
	punch_head.position.y = 0.72
	if _hud and _hud.has_method("set_minigame_state"):
		_hud.set_minigame_state({"visible": false})


func _unhandled_input(event: InputEvent) -> void:
	if not _minigame_active or not _has_strip or _completing:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_is_dragging = event.pressed
		_last_mouse_pos = event.position
		if not _is_dragging and _phase == 0 and _align_progress >= 0.45:
			_lock_alignment()
	elif event is InputEventScreenTouch:
		_is_dragging = event.pressed
		_last_mouse_pos = event.position
		if not _is_dragging and _phase == 0 and _align_progress >= 0.45:
			_lock_alignment()
	elif (event is InputEventMouseMotion or event is InputEventScreenDrag) and _is_dragging:
		var delta_px: Vector2 = event.position - _last_mouse_pos
		_last_mouse_pos = event.position
		if _phase == 0:
			var hit := _raycast_bed(event.position)
			if hit.has("pos"):
				var lp: Vector3 = hit["pos"]
				var z_clamped := clampf(lp.z, -0.09, 0.24)
				_align_progress = clampf((0.24 - z_clamped) / 0.24, 0.0, 1.38)
				strip_visual.position.z = z_clamped
				strip_visual.position.x = clampf(lp.x * 0.15, -0.04, 0.04)
			else:
				_align_progress = clampf(_align_progress + (-delta_px.y) * 0.0052, 0.0, 1.38)
				strip_visual.position.z = lerpf(0.24, 0.0, _align_progress)
			_update_target_bar_color(_align_progress)
			if absf(_align_progress - _last_tick_progress) >= 0.16:
				_last_tick_progress = _align_progress
				GameState.play_tick_sfx(minf(_align_progress, 1.0))
			_update_hint()
		elif _phase == 1:
			if delta_px.y > 0.0:
				_advance_punch(delta_px.y * 0.006)


func _lock_alignment() -> void:
	if _phase != 0:
		return
	var err := absf(_align_progress - 1.0)
	_center_accuracy = 1.15 if err < 0.09 else (1.0 if err < 0.20 else 0.72)
	_phase = 1
	_is_dragging = false
	GameState.play_step_complete_sfx()
	var tag := "PERFEKT ZENTRIERT!" if err < 0.09 else ("Eingerastet!" if err < 0.20 else "SCHIEF (Miscut)!")
	GameState.action_feedback.emit("%s Jetzt stanzen!" % tag, Color(0.35, 0.9, 1.0) if err < 0.20 else Color(1.0, 0.65, 0.25), true)
	_update_hint()


func _advance_punch(amount: float) -> void:
	_punch_progress = clampf(_punch_progress + amount, 0.0, 1.0)
	punch_head.position.y = lerpf(0.72, 0.46, _punch_progress)
	_update_hint()
	if _punch_progress >= 1.0:
		_complete_punch()


func _process(delta: float) -> void:
	super._process(delta)
	if is_automated():
		var can_run := (not is_jammed) and input_buffer.size() > 0 and output_buffer.size() < get_output_buffer_cap()
		set_intern_working(has_intern() and can_run)
		if can_run:
			_auto_timer += delta * GameState.get_cut_punch_speed_mult() * get_automation_speed_mult()
			if _auto_timer >= 0.9:
				_auto_timer = 0.0
				var item: Dictionary = input_buffer.pop_front()
				var q := float(item.get("quality", 1.0)) + get_intern_quality_bonus()
				var cid := int(item.get("card_id", GameState.active_card_id))
				var strip_cids: Array = item.get("card_ids", [cid])
				if strip_cids.is_empty():
					strip_cids = [cid]
				var cinfo: Dictionary = item.get("cut_info", {})
				var mal_chance := GameState.get_malfunction_chance() * 0.6 * (1.0 - get_intern_jam_resist())
				if randf() < mal_chance:
					q = minf(q, 0.65)
				var cards_out := GameState.get_cards_per_strip()
				for k in range(cards_out):
					var out_cid := int(strip_cids[k % strip_cids.size()])
					output_buffer.append({"quality": q, "card_id": out_cid, "cut_info": cinfo})
					if q < 0.9:
						GameState.record_punch_misprint(out_cid, 1)
				_auto_cycles += 1
				if _auto_cycles >= 12 and randf() < mal_chance:
					is_jammed = true
					_auto_cycles = 0
					GameState.play_error_sfx()
					GameState.toast_message.emit("Störung an der Stanze! [E] zum Beheben.")
				else:
					GameState.play_punch_sfx()
				_sync_stacks()
				_update_status_label()
				GameState.state_changed.emit()
		return
	set_intern_working(false)

	if _minigame_active and _has_strip and not _completing:
		var holding_action: bool = Input.is_key_pressed(KEY_SPACE) or (_hud != null and _hud.has_method("is_minigame_action_held") and bool(_hud.is_minigame_action_held()))
		if _phase == 0 and holding_action and _align_progress >= 0.45:
			_lock_alignment()
		elif _phase == 1 and holding_action:
			_advance_punch(delta * 2.2)


func _complete_punch() -> void:
	_has_strip = false
	_completing = true
	_phase = 2
	_is_dragging = false
	GameState.play_punch_sfx()
	GameState.play_success_sfx()
	pulse_feedback(Color(0.3, 1.0, 0.5))
	var tw := create_tween()
	tw.tween_property(punch_head, "position:y", 0.72, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	strip_visual.visible = false
	if _waste_frame != null:
		_waste_frame.visible = false
	var final_q := clampf(_strip_quality * _center_accuracy, 0.55, 1.25)
	var out_cut := _strip_cut_info.duplicate(true)
	var signed_align := _align_progress - 1.0
	if absf(signed_align) >= 0.08:
		out_cut["offset_y"] = clampf(float(out_cut.get("offset_y", 0.0)) + signed_align * 0.9, -0.50, 0.50)
	if absf(strip_visual.position.x) >= 0.008:
		out_cut["offset_x"] = clampf(float(out_cut.get("offset_x", 0.0)) + strip_visual.position.x * 6.5, -0.50, 0.50)
	var cid_left := int(_strip_card_ids[0]) if _strip_card_ids.size() > 0 else _strip_card_id
	var cid_right := int(_strip_card_ids[1 % _strip_card_ids.size()]) if _strip_card_ids.size() > 0 else _strip_card_id
	var ctex_left := GameState.get_miscut_card_texture(cid_left, final_q, out_cut)
	var ctex_right := GameState.get_miscut_card_texture(cid_right, final_q, out_cut)
	var strip_sz := GameState.get_item_size(GameState.ItemType.CARD_STRIP)
	var card_sz := GameState.get_item_size(GameState.ItemType.FINISHED_CARD)
	var card_half_x := card_sz.x * 0.5 + 0.008
	_spawn_phys_piece(strip_sz, Vector3(0.0, 0.44, strip_visual.position.z), null, Color(0.90, 0.88, 0.82), Vector3(randf_range(-0.2, 0.2), 0.65, -0.85), Vector3(randf_range(-4, 4), randf_range(-3, 3), randf_range(-4, 4)))
	_spawn_phys_piece(card_sz, Vector3(-card_half_x, 0.45, 0.0), ctex_left, Color(0.94, 0.92, 0.86), Vector3(-0.35, 0.72, 0.22), Vector3(randf_range(-2, 2), randf_range(-4, 4), randf_range(-2, 2)))
	_spawn_phys_piece(card_sz, Vector3(card_half_x, 0.45, 0.0), ctex_right, Color(0.94, 0.92, 0.86), Vector3(0.35, 0.72, -0.18), Vector3(randf_range(-2, 2), randf_range(-4, 4), randf_range(-2, 2)))
	var cards_out := GameState.get_cards_per_strip()
	var src_ids := _strip_card_ids if not _strip_card_ids.is_empty() else [_strip_card_id]
	for k in range(cards_out):
		var out_cid := int(src_ids[k % src_ids.size()])
		output_buffer.append({"quality": final_q, "card_id": out_cid, "cut_info": out_cut})
		if final_q < 0.9:
			GameState.record_punch_misprint(out_cid, 1)
	_sync_stacks()
	GameState.state_changed.emit()
	GameState.action_feedback.emit("%d Karten gestanzt! Liegen auf dem Tisch (%d)" % [cards_out, output_buffer.size()], Color(0.35, 1.0, 0.55), true)
	_update_hint()
	_update_status_label()
	_reveal_timer_id += 1
	var my_id := _reveal_timer_id
	get_tree().create_timer(0.45).timeout.connect(func():
		if my_id != _reveal_timer_id:
			return
		if _minigame_active and _load_next_strip():
			_update_hint()
			return
		if _minigame_active and _player != null:
			_player.exit_station()
	)


func _take_output_from_station() -> void:
	_pickup_output_cards()
	if _minigame_active:
		_update_hint()


func _update_hint() -> void:
	if _hud == null or not _hud.has_method("set_minigame_state"):
		return
	var take_txt := ""
	var take_cb := Callable()
	if output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.FINISHED_CARD, 1):
		take_txt = "Nehmen (%d)" % output_buffer.size()
		take_cb = Callable(self, "_take_output_from_station")
	if _phase == 0:
		var err := absf(_align_progress - 1.0)
		var zone := "MINT!" if err < 0.09 else ("OK" if err < 0.20 else "SCHIEF")
		_hud.set_minigame_state({
			"visible": true,
			"title": "STANZ-STATION (ECKEN & FORMAT)",
			"steps": ["1. Streifen zentrieren (%s)" % zone, "2. Ecken & Karten stanzen"],
			"current_step": 0,
			"progress": clampf(_align_progress, 0.0, 1.0),
			"instruction": "Streifen genau auf die grüne Linie schieben & loslassen!" if _align_progress < 0.45 else "Genau auf Grün stoppen & loslassen (oder EINLEGEN!) [%s]" % zone,
			"action_btn_text": "EINLEGEN!" if _align_progress >= 0.45 else "",
			"take_btn_text": take_txt,
			"take_cb": take_cb,
		})
	elif _phase == 1:
		_hud.set_minigame_state({
			"visible": true,
			"title": "STANZ-STATION",
			"steps": ["1. Streifen anlegen", "2. Stanzen"],
			"current_step": 1,
			"progress": _punch_progress,
			"instruction": "Nach UNTEN ziehen oder Button halten um zu STANZEN!",
			"action_btn_text": "STANZEN!",
			"take_btn_text": take_txt,
			"take_cb": take_cb,
		})
	else:
		_hud.set_minigame_state({
			"visible": true,
			"title": "STANZ-STATION",
			"steps": ["1. Streifen anlegen", "2. Stanzen"],
			"current_step": 2,
			"progress": 1.0,
			"instruction": "2 Karten gestanzt! Liegen auf dem Tisch.",
			"action_btn_text": "",
			"take_btn_text": take_txt,
			"take_cb": take_cb,
		})


func _update_status_label() -> void:
	set_status_alert(status_label, is_jammed, "⚠ STÖRUNG", Color(1.0, 0.32, 0.28))


func conveyor_can_accept() -> bool:
	return not is_jammed and input_buffer.size() < 8


func conveyor_can_accept_item(data: Dictionary) -> bool:
	if not conveyor_can_accept():
		return false
	return int(data.get("item_type", GameState.ItemType.CARD_STRIP)) == GameState.ItemType.CARD_STRIP


func conveyor_receive_item(data: Dictionary) -> void:
	var cid := int(data.get("card_id", GameState.active_card_id))
	var cids: Array = data.get("card_ids", [])
	input_buffer.append({
		"quality": float(data.get("quality", 1.0)),
		"card_id": cid,
		"card_ids": cids if not cids.is_empty() else [cid],
		"cut_info": data.get("cut_info", {}),
	})
	_sync_stacks()
	_update_status_label()
	GameState.state_changed.emit()


func conveyor_receive(quality: float) -> void:
	conveyor_receive_item({"quality": quality, "card_id": GameState.active_card_id, "item_type": GameState.ItemType.CARD_STRIP})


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
		"item_type": GameState.ItemType.FINISHED_CARD,
		"cut_info": item.get("cut_info", {}),
	}
