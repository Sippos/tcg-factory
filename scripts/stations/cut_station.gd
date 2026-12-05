extends "res://scripts/station_base.gd"

@onready var strip_top: MeshInstance3D = $StripTop
@onready var strip_bottom: MeshInstance3D = $StripBottom
@onready var cut_guide: MeshInstance3D = $CutGuide
@onready var blade_mesh: MeshInstance3D = $BladeMesh
@onready var auto_machine_mesh: Node3D = $AutoMachine
@onready var status_label: Label3D = $StatusLabel

var _minigame_active: bool = false
var _has_sheet: bool = false
var _completing: bool = false
var _sheet_quality: float = 1.0
var _is_dragging: bool = false
var _last_mouse_pos: Vector2 = Vector2.ZERO
var _deviation_accum: float = 0.0
var _signed_dev_accum: float = 0.0
var _deviation_samples: int = 0
var _last_tick_progress: float = 0.0

var input_buffer: Array[Dictionary] = []
var output_buffer: Array[Dictionary] = []
var is_jammed: bool = false
var _auto_cycles: int = 0
var _sheet_card_id: int = 1
var _current_item_type: int = GameState.ItemType.UNCUT_SHEET
var _sheet_cut_info: Dictionary = {}
var _auto_timer: float = 0.0
var _jam_spill_timer: float = 0.0
var _reveal_timer_id: int = 0
var _hud: Node = null

var _input_stack_meshes: Array[MeshInstance3D] = []
var _output_stack_meshes: Array[MeshInstance3D] = []
var _phys_pieces: Array[RigidBody3D] = []


func _ready() -> void:
	super._ready()
	station_name = "Schneidetisch"
	var model := apply_glb_model("res://assets/models/cut_table.glb", -0.425, ["TableTop"])
	attach_glb_part(model, "BladePart", blade_mesh, false)
	if auto_machine_mesh != null:
		attach_glb_part(model, "AutoMachinePart", auto_machine_mesh.get_node_or_null("Body") as MeshInstance3D, true)
	GameState.upgrade_purchased.connect(_on_upgrade)
	GameState.motif_updated.connect(_sync_stacks)
	set_table_unlocked(false, false)
	_build_table_stacks()
	_sync_auto_visual()
	configure_status_label(status_label)
	_update_status_label()
	GameState.prestige_triggered.connect(_sync_auto_visual)


func set_hud(hud_node: Node) -> void:
	_hud = hud_node


func _build_table_stacks() -> void:
	var bed_strip := BoxMesh.new()
	bed_strip.size = GameState.SIZE_STRIP
	var s := GameState.get_sheet_visual_scale()
	var half_z := GameState.SIZE_STRIP.z * s * 0.5 + 0.002
	if strip_top != null:
		strip_top.mesh = bed_strip
		strip_top.scale = Vector3(s, 1.0, s)
		strip_top.position = Vector3(0.0, 0.435, -half_z)
	if strip_bottom != null:
		strip_bottom.mesh = bed_strip
		strip_bottom.scale = Vector3(s, 1.0, s)
		strip_bottom.position = Vector3(0.0, 0.435, half_z)

	var in_box := BoxMesh.new()
	in_box.size = GameState.SIZE_SHEET
	for i in range(6):
		var m := MeshInstance3D.new()
		m.mesh = in_box.duplicate()
		m.position = Vector3(-0.50, 0.435 + float(i) * 0.008, 0.16)
		m.visible = false
		add_child(m)
		_input_stack_meshes.append(m)

	var out_box := BoxMesh.new()
	out_box.size = GameState.SIZE_STRIP
	for i in range(8):
		var m := MeshInstance3D.new()
		m.mesh = out_box.duplicate()
		m.position = Vector3(0.48, 0.435 + float(i) * 0.008, 0.0)
		m.rotation_degrees.y = (i % 3 - 1) * 3.0
		m.visible = false
		add_child(m)
		_output_stack_meshes.append(m)


func _sync_stacks() -> void:
	var s := GameState.get_sheet_visual_scale()
	for i in range(_input_stack_meshes.size()):
		var m := _input_stack_meshes[i]
		m.visible = i < input_buffer.size()
		if m.visible:
			var item := input_buffer[i]
			var cid := int(item.get("card_id", GameState.active_card_id))
			var itype := int(item.get("item_type", GameState.ItemType.UNCUT_SHEET))
			var bm := m.mesh as BoxMesh
			if bm != null:
				bm.size = GameState.SIZE_STRIP if itype == GameState.ItemType.CARD_STRIP else GameState.SIZE_SHEET
			m.scale = Vector3(s, 1.0, s)
			if itype == GameState.ItemType.CARD_STRIP:
				GameState.apply_printed_top(m, GameState.get_strip_texture_for(cid, i % 2))
			else:
				GameState.apply_printed_top(m, GameState.get_sheet_texture_for(cid))
	for i in range(_output_stack_meshes.size()):
		var m := _output_stack_meshes[i]
		m.visible = i < output_buffer.size()
		if m.visible:
			var item := output_buffer[i]
			var cid := int(item.get("card_id", GameState.active_card_id))
			var q := float(item.get("quality", 1.0))
			var cinfo: Dictionary = item.get("cut_info", {})
			var itype := int(item.get("item_type", GameState.ItemType.CARD_STRIP))
			var bm := m.mesh as BoxMesh
			if bm != null:
				bm.size = GameState.SIZE_CARD if itype == GameState.ItemType.FINISHED_CARD else GameState.SIZE_STRIP
			m.scale = Vector3.ONE if itype == GameState.ItemType.FINISHED_CARD else Vector3(s, 1.0, s)
			if itype == GameState.ItemType.FINISHED_CARD:
				GameState.apply_printed_top(m, GameState.get_miscut_card_texture(cid, q, cinfo))
			else:
				GameState.apply_printed_top(m, GameState.get_miscut_strip_texture(cid, i % 2, q, cinfo))


func _on_upgrade(id: String) -> void:
	if id == "auto_cut" or id == "sheet_size":
		_sync_auto_visual()
		_sync_stacks()
		_update_status_label()


func _sync_auto_visual() -> void:
	var show_auto := GameState.auto_cut
	if auto_machine_mesh != null:
		auto_machine_mesh.visible = show_auto


func get_output_count() -> int:
	return output_buffer.size()


func _can_pickup_output() -> bool:
	if output_buffer.is_empty():
		return false
	var first_type := int(output_buffer[0].get("item_type", GameState.ItemType.CARD_STRIP))
	return GameState.can_pickup(first_type, 1)


func _has_held_cuttable() -> bool:
	return GameState.held_count > 0 and (GameState.held_type == GameState.ItemType.UNCUT_SHEET or GameState.held_type == GameState.ItemType.CARD_STRIP)


func get_prompt() -> String:
	if is_jammed:
		return "[E / Klick] STÖRUNG BEHEBEN! (Klinge klemmt)"
	if GameState.auto_cut:
		if _has_held_cuttable():
			return "[E / Klick] Bogen/Streifen in Schneidwalze legen (In: %d | Out: %d)" % [input_buffer.size(), output_buffer.size()]
		if _can_pickup_output():
			return "[E / Klick] Fertige Teile nehmen (%d bereit)" % output_buffer.size()
		return "Auto-Schneider (In: %d | Out: %d)" % [input_buffer.size(), output_buffer.size()]
	else:
		if GameState.held_type == GameState.ItemType.CARD_STRIP and GameState.held_count > 0:
			return "[E / Klick] Streifen in Karten schneiden (%d bereit)" % (input_buffer.size() + GameState.held_count)
		var sheet_avail := input_buffer.size() + (GameState.held_count if GameState.held_type == GameState.ItemType.UNCUT_SHEET else 0)
		if sheet_avail > 0:
			return "[E / Klick] Druckbogen/Streifen schneiden (%d bereit)" % sheet_avail
		if _can_pickup_output():
			var first_type := int(output_buffer[0].get("item_type", GameState.ItemType.CARD_STRIP))
			var what := "Karten" if first_type == GameState.ItemType.FINISHED_CARD else "Streifen"
			return "[E / Klick] %s vom Tisch nehmen (%d bereit)" % [what, output_buffer.size()]
		return "Schneidetisch (benötigt Druckbogen oder Streifen)"


func get_secondary_prompt() -> String:
	if is_jammed or GameState.auto_cut:
		return ""
	var avail := input_buffer.size() + (GameState.held_count if _has_held_cuttable() else 0)
	if avail > 0 and _can_pickup_output():
		var first_type := int(output_buffer[0].get("item_type", GameState.ItemType.CARD_STRIP))
		var what := "Karten" if first_type == GameState.ItemType.FINISHED_CARD else "Streifen"
		return "[Q] %s nehmen (%d)" % [what, output_buffer.size()]
	return ""


func on_interact_secondary(_player_ref) -> void:
	if _can_pickup_output():
		_pickup_output_strips()


func on_interact(player) -> void:
	if is_jammed:
		is_jammed = false
		GameState.play_step_complete_sfx()
		pulse_feedback(Color(0.35, 1.0, 0.55))
		GameState.action_feedback.emit("Schneidwalze wieder frei!", Color(0.35, 1.0, 0.55), true)
		_update_status_label()
		return
	if GameState.auto_cut:
		if _has_held_cuttable():
			var count := GameState.held_count
			var held_t := GameState.held_type
			var res := GameState.consume_held(held_t, count)
			if res.ok:
				var ids: Array = res.get("card_ids", [])
				var qs: Array = res.get("qualities", [])
				var cinfos: Array = res.get("cut_infos", [])
				for i in range(count):
					input_buffer.append({
						"quality": float(qs[i]) if i < qs.size() else float(res.quality),
						"card_id": int(ids[i]) if i < ids.size() else GameState.active_card_id,
						"item_type": held_t,
						"cut_info": cinfos[i] if i < cinfos.size() else {},
					})
				GameState.play_pickup_sfx()
				pulse_feedback(Color(0.35, 0.85, 1.0))
				_sync_stacks()
				_update_status_label()
			return
		if _can_pickup_output():
			_pickup_output_strips()
			return
		GameState.play_error_sfx()
		GameState.toast_message.emit("Druckbogen/Streifen einlegen oder Ausgabe abholen!")
		return

	var avail := input_buffer.size() + (GameState.held_count if _has_held_cuttable() else 0)
	if avail == 0 and _can_pickup_output():
		_pickup_output_strips()
		return

	_reveal_timer_id += 1
	if not _load_next_sheet():
		GameState.play_error_sfx()
		pulse_feedback(Color(1.0, 0.35, 0.3))
		GameState.toast_message.emit("Du brauchst einen Druckbogen oder Kartenstreifen!")
		return

	_minigame_active = true
	player.enter_station_camera(self, camera_anchor.global_transform)
	_update_hint()


func _load_next_sheet() -> bool:
	var loaded := false
	var q := 1.0
	var cid := GameState.active_card_id
	var itype := GameState.ItemType.UNCUT_SHEET
	var cinfo: Dictionary = {}
	if _has_held_cuttable():
		itype = GameState.held_type
		var res := GameState.consume_held(itype, 1)
		if res.ok:
			loaded = true
			q = res.quality
			cid = int(res.get("card_id", GameState.active_card_id))
			cinfo = res.get("cut_info", {})
	elif input_buffer.size() > 0:
		var item: Dictionary = input_buffer.pop_front()
		q = float(item.get("quality", 1.0))
		cid = int(item.get("card_id", GameState.active_card_id))
		itype = int(item.get("item_type", GameState.ItemType.UNCUT_SHEET))
		cinfo = item.get("cut_info", {})
		loaded = true
		_sync_stacks()
		_update_status_label()
	if not loaded:
		return false
	_has_sheet = true
	_completing = false
	_sheet_quality = q
	_sheet_card_id = cid
	_current_item_type = itype
	_sheet_cut_info = cinfo
	_deviation_accum = 0.0
	_signed_dev_accum = 0.0
	_deviation_samples = 0
	_last_tick_progress = 0.0
	_reset_visuals()
	return true


func _pickup_output_strips() -> void:
	if output_buffer.is_empty():
		return
	var target_type := int(output_buffer[0].get("item_type", GameState.ItemType.CARD_STRIP))
	var taken := 0
	while output_buffer.size() > 0 and int(output_buffer[0].get("item_type", GameState.ItemType.CARD_STRIP)) == target_type and GameState.can_pickup(target_type, 1):
		var item: Dictionary = output_buffer.pop_front()
		GameState.add_held(target_type, 1, float(item.get("quality", 1.0)), int(item.get("card_id", GameState.active_card_id)), 0.0, item.get("cut_info", {}))
		taken += 1
	if taken > 0:
		GameState.play_pickup_sfx()
		pulse_feedback(Color(0.3, 1.0, 0.5))
		if target_type == GameState.ItemType.FINISHED_CARD:
			GameState.action_feedback.emit("%d Karten aufgenommen -> zur Versandkiste!" % taken, Color(0.35, 1.0, 0.55), true)
		else:
			GameState.action_feedback.emit("%d Streifen aufgenommen -> nochmal schneiden oder zur Stanze!" % taken, Color(0.35, 1.0, 0.55), true)
		_sync_stacks()
		_update_status_label()


func _reset_visuals() -> void:
	strip_top.visible = true
	strip_bottom.visible = true
	cut_guide.visible = true
	blade_mesh.position = Vector3(-0.26, 0.47, 0.0)
	_update_guide_color(0.0)
	var s := GameState.get_sheet_visual_scale()
	if _current_item_type == GameState.ItemType.CARD_STRIP:
		var card_bm := BoxMesh.new()
		card_bm.size = GameState.SIZE_CARD
		strip_top.mesh = card_bm
		strip_bottom.mesh = card_bm.duplicate()
		strip_top.scale = Vector3.ONE
		strip_bottom.scale = Vector3.ONE
		var card_half_z := GameState.SIZE_CARD.z * 0.5 + 0.004
		strip_top.position = Vector3(0.0, 0.435, -card_half_z)
		strip_bottom.position = Vector3(0.0, 0.435, card_half_z)
		var ctex := GameState.get_card_texture_for(_sheet_card_id)
		GameState.apply_printed_top(strip_top, ctex)
		GameState.apply_printed_top(strip_bottom, ctex)
	else:
		var strip_bm := BoxMesh.new()
		strip_bm.size = GameState.SIZE_STRIP
		strip_top.mesh = strip_bm
		strip_bottom.mesh = strip_bm.duplicate()
		strip_top.scale = Vector3(s, 1.0, s)
		strip_bottom.scale = Vector3(s, 1.0, s)
		var strip_half_z := GameState.SIZE_STRIP.z * s * 0.5 + 0.002
		strip_top.position = Vector3(0.0, 0.435, -strip_half_z)
		strip_bottom.position = Vector3(0.0, 0.435, strip_half_z)
		GameState.apply_printed_top(strip_top, GameState.get_strip_texture_for(_sheet_card_id, 0))
		GameState.apply_printed_top(strip_bottom, GameState.get_strip_texture_for(_sheet_card_id, 1))


func _update_guide_color(dev: float) -> void:
	if cut_guide == null:
		return
	var mat := cut_guide.get_surface_override_material(0) as StandardMaterial3D
	if mat == null:
		mat = StandardMaterial3D.new()
		cut_guide.set_surface_override_material(0, mat)
	var col := Color(0.2, 0.95, 0.45) if dev < 0.03 else (Color(1.0, 0.8, 0.2) if dev < 0.07 else Color(1.0, 0.3, 0.25))
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col * 0.7


func _clear_phys_pieces() -> void:
	for rb in _phys_pieces:
		if is_instance_valid(rb):
			rb.queue_free()
	_phys_pieces.clear()


func _spawn_phys_strip(local_pos: Vector3, tex: Texture2D, impulse: Vector3, ang_vel: Vector3, piece_size: Vector3 = GameState.SIZE_STRIP) -> void:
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
	cs.size = piece_size
	col.shape = cs
	rb.add_child(col)
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = piece_size
	m.mesh = bm
	GameState.apply_printed_top(m, tex)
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
	if _has_sheet:
		input_buffer.push_front({
			"quality": _sheet_quality,
			"card_id": _sheet_card_id,
			"item_type": _current_item_type,
			"cut_info": _sheet_cut_info,
		})
		_has_sheet = false
		_sync_stacks()
		_update_status_label()
	strip_top.visible = false
	strip_bottom.visible = false
	cut_guide.visible = false
	if _hud and _hud.has_method("set_minigame_state"):
		_hud.set_minigame_state({"visible": false})


func _unhandled_input(event: InputEvent) -> void:
	if not _minigame_active or not _has_sheet or _completing:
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
		var hit := _raycast_bed(event.position)
		if hit.has("pos"):
			var lp: Vector3 = hit["pos"]
			blade_mesh.position.x = clampf(lp.x, -0.26, 0.27)
			blade_mesh.position.z = clampf(lp.z, -0.14, 0.14)
		else:
			blade_mesh.position.x = clampf(blade_mesh.position.x + delta_px.x * 0.0022, -0.26, 0.27)
			blade_mesh.position.z = clampf(blade_mesh.position.z + delta_px.y * 0.0018, -0.14, 0.14)
		var dev := absf(blade_mesh.position.z)
		_deviation_accum += dev
		_signed_dev_accum += blade_mesh.position.z
		_deviation_samples += 1
		_update_guide_color(dev)
		var prog := clampf((blade_mesh.position.x + 0.26) / 0.51, 0.0, 1.0)
		if prog - _last_tick_progress >= 0.14:
			_last_tick_progress = prog
			GameState.play_tick_sfx(prog)
		_update_hint()
		if blade_mesh.position.x >= 0.25:
			_complete_cut()


func _process(delta: float) -> void:
	super._process(delta)
	if GameState.auto_cut and is_jammed:
		_jam_spill_timer += delta
		if _jam_spill_timer >= 2.8:
			_jam_spill_timer = 0.0
			if output_buffer.size() > 0:
				var sp: Dictionary = output_buffer.pop_front()
				var sp_type := int(sp.get("item_type", GameState.ItemType.CARD_STRIP))
				GameState.request_floor_spill(sp_type, float(sp.get("quality", 1.0)), int(sp.get("card_id", GameState.active_card_id)), global_position, sp.get("cut_info", {}))
				_sync_stacks()
				_update_status_label()
				GameState.state_changed.emit()
			elif input_buffer.size() > 0:
				var sp2: Dictionary = input_buffer.pop_front()
				var sp2_type := int(sp2.get("item_type", GameState.ItemType.UNCUT_SHEET))
				GameState.request_floor_spill(sp2_type, float(sp2.get("quality", 1.0)), int(sp2.get("card_id", GameState.active_card_id)), global_position, sp2.get("cut_info", {}))
				_sync_stacks()
				_update_status_label()
				GameState.state_changed.emit()
		return
	if GameState.auto_cut and not is_jammed and input_buffer.size() > 0:
		_auto_timer += delta * GameState.get_cut_punch_speed_mult()
		if _auto_timer >= 1.0:
			_auto_timer = 0.0
			var item: Dictionary = input_buffer.pop_front()
			var q := float(item.get("quality", 1.0))
			var cid := int(item.get("card_id", GameState.active_card_id))
			var in_type := int(item.get("item_type", GameState.ItemType.UNCUT_SHEET))
			var in_cinfo: Dictionary = item.get("cut_info", {})
			var mal_chance := GameState.get_malfunction_chance() * 0.65
			if randf() < mal_chance:
				q = minf(q, 0.72)
			if in_type == GameState.ItemType.CARD_STRIP:
				var cards_out := GameState.get_cards_per_strip()
				for _k in range(cards_out):
					output_buffer.append({"quality": q, "card_id": cid, "item_type": GameState.ItemType.FINISHED_CARD, "cut_info": in_cinfo})
				check_output_overflow(output_buffer, GameState.ItemType.FINISHED_CARD)
			else:
				var strips_out := GameState.get_strips_per_sheet()
				for _k in range(strips_out):
					output_buffer.append({"quality": q, "card_id": cid, "item_type": GameState.ItemType.CARD_STRIP})
				check_output_overflow(output_buffer, GameState.ItemType.CARD_STRIP)
			_auto_cycles += 1
			if _auto_cycles >= 10 and randf() < mal_chance:
				is_jammed = true
				_auto_cycles = 0
				GameState.play_error_sfx()
				GameState.toast_message.emit("Störung am Auto-Schneider! [E] zum Beheben.")
			else:
				GameState.play_cut_sfx()
			_sync_stacks()
			_update_status_label()
			GameState.state_changed.emit()


func _complete_cut() -> void:
	_has_sheet = false
	_completing = true
	_is_dragging = false
	GameState.play_cut_sfx()
	strip_top.visible = false
	strip_bottom.visible = false
	var is_strip_cut := _current_item_type == GameState.ItemType.CARD_STRIP
	if is_strip_cut:
		var ctex := GameState.get_card_texture_for(_sheet_card_id)
		var card_sz := GameState.get_item_size(GameState.ItemType.FINISHED_CARD)
		var cz := card_sz.z * 0.5 + 0.004
		_spawn_phys_strip(Vector3(0.0, 0.44, -cz), ctex, Vector3(randf_range(-0.12, 0.12), 0.48, -0.45), Vector3(randf_range(-2, 2), randf_range(-3, 3), randf_range(-2, 2)), card_sz)
		_spawn_phys_strip(Vector3(0.0, 0.44, cz), ctex, Vector3(randf_range(-0.12, 0.12), 0.48, 0.45), Vector3(randf_range(-2, 2), randf_range(-3, 3), randf_range(-2, 2)), card_sz)
	else:
		var strip_sz := GameState.get_item_size(GameState.ItemType.CARD_STRIP)
		var sz_half := strip_sz.z * 0.5 + 0.002
		_spawn_phys_strip(Vector3(0.0, 0.44, -sz_half), GameState.get_strip_texture_for(_sheet_card_id, 0), Vector3(randf_range(-0.12, 0.12), 0.48, -0.45), Vector3(randf_range(-2, 2), randf_range(-3, 3), randf_range(-2, 2)), strip_sz)
		_spawn_phys_strip(Vector3(0.0, 0.44, sz_half), GameState.get_strip_texture_for(_sheet_card_id, 1), Vector3(randf_range(-0.12, 0.12), 0.48, 0.45), Vector3(randf_range(-2, 2), randf_range(-3, 3), randf_range(-2, 2)), strip_sz)

	var avg_dev := _deviation_accum / float(maxi(1, _deviation_samples))
	var avg_signed := _signed_dev_accum / float(maxi(1, _deviation_samples))
	var cut_mult := 1.20 if avg_dev < 0.025 else (1.05 if avg_dev < 0.045 else (0.70 if avg_dev > 0.075 else 0.92))
	var final_q := clampf(_sheet_quality * cut_mult, 0.55, 1.25)
	var cut_info := _sheet_cut_info.duplicate(true)
	if is_strip_cut:
		cut_info["offset_x"] = clampf(float(cut_info.get("offset_x", 0.0)) + avg_signed / 0.11, -0.55, 0.55)
		if cut_mult < 0.95:
			cut_info["skew_deg"] = clampf(float(cut_info.get("skew_deg", 0.0)) + avg_signed * 55.0, -14.0, 14.0)
		var cards_out := GameState.get_cards_per_strip()
		for _k in range(cards_out):
			output_buffer.append({"quality": final_q, "card_id": _sheet_card_id, "item_type": GameState.ItemType.FINISHED_CARD, "cut_info": cut_info})
	else:
		cut_info["offset_y"] = clampf(avg_signed / 0.11, -0.45, 0.45)
		cut_info["skew_deg"] = clampf(avg_signed * 55.0, -10.0, 10.0) if cut_mult < 0.95 else 0.0
		var strips_out := GameState.get_strips_per_sheet()
		for _k in range(strips_out):
			output_buffer.append({"quality": final_q, "card_id": _sheet_card_id, "item_type": GameState.ItemType.CARD_STRIP, "cut_info": cut_info})
	_sync_stacks()
	GameState.state_changed.emit()
	var out_count := GameState.get_cards_per_strip() if is_strip_cut else GameState.get_strips_per_sheet()
	var out_word := "Karten" if is_strip_cut else "Streifen"
	if cut_mult < 0.9:
		GameState.play_step_complete_sfx()
		pulse_feedback(Color(1.0, 0.65, 0.2))
		GameState.action_feedback.emit("Miscut! %d %s liegen auf dem Tisch (%d)" % [out_count, out_word, output_buffer.size()], Color(1.0, 0.72, 0.25), true)
	else:
		GameState.play_success_sfx()
		pulse_feedback(Color(0.3, 1.0, 0.5))
		GameState.action_feedback.emit("Sauberer Schnitt! %d %s auf dem Tisch (%d)" % [out_count, out_word, output_buffer.size()], Color(0.35, 1.0, 0.55), true)
	_update_hint()
	_update_status_label()
	_reveal_timer_id += 1
	var my_id := _reveal_timer_id
	get_tree().create_timer(0.45).timeout.connect(func():
		if my_id != _reveal_timer_id:
			return
		if _minigame_active and _load_next_sheet():
			_update_hint()
			return
		if _minigame_active and _player != null:
			_player.exit_station()
	)


func _take_output_from_station() -> void:
	_pickup_output_strips()
	if _minigame_active:
		_update_hint()


func _update_hint() -> void:
	if _hud == null or not _hud.has_method("set_minigame_state"):
		return
	var take_txt := ""
	var take_cb := Callable()
	if _can_pickup_output():
		take_txt = "Nehmen (%d)" % output_buffer.size()
		take_cb = Callable(self, "_take_output_from_station")
	var prog := 1.0 if _completing else clampf((blade_mesh.position.x + 0.26) / 0.51, 0.0, 1.0)
	var avg_dev := _deviation_accum / float(maxi(1, _deviation_samples))
	var acc_pct := clampi(int((1.0 - avg_dev / 0.12) * 100.0), 35, 100)
	var grade := "MINT" if avg_dev < 0.025 else ("SAUBER" if avg_dev < 0.055 else "MISCUT!")
	var is_strip_cut := _current_item_type == GameState.ItemType.CARD_STRIP
	var step_txt := "2. Streifen in %d Karten schneiden (%d%% %s)" % [GameState.get_cards_per_strip(), acc_pct, grade] if is_strip_cut else "1. Bogen in %d Streifen schneiden (%d%% %s)" % [GameState.get_strips_per_sheet(), acc_pct, grade]
	var done_txt := "Schnitt fertig! Karten liegen auf dem Tisch." if is_strip_cut else "Schnitt fertig! Streifen liegen auf dem Tisch."
	_hud.set_minigame_state({
		"visible": true,
		"title": "SCHNEIDETISCH",
		"steps": [step_txt],
		"current_step": 1 if _completing else 0,
		"progress": prog,
		"instruction": done_txt if _completing else "Klinge exakt auf der grünen Linie von LINKS nach RECHTS ziehen! (%d%% %s)" % [acc_pct, grade],
		"action_btn_text": "",
		"take_btn_text": take_txt,
		"take_cb": take_cb,
	})


func _update_status_label() -> void:
	set_status_alert(status_label, is_jammed, "⚠ STÖRUNG", Color(1.0, 0.32, 0.28))


func conveyor_can_accept() -> bool:
	return not is_jammed and input_buffer.size() < 8


func conveyor_can_accept_item(data: Dictionary) -> bool:
	if is_jammed or input_buffer.size() >= 8:
		return false
	var itype := int(data.get("item_type", GameState.ItemType.UNCUT_SHEET))
	return itype == GameState.ItemType.UNCUT_SHEET or itype == GameState.ItemType.CARD_STRIP


func conveyor_receive_item(data: Dictionary) -> void:
	input_buffer.append({
		"quality": float(data.get("quality", 1.0)),
		"card_id": int(data.get("card_id", GameState.active_card_id)),
		"item_type": int(data.get("item_type", GameState.ItemType.UNCUT_SHEET)),
		"cut_info": data.get("cut_info", {}),
	})
	_sync_stacks()
	_update_status_label()
	GameState.state_changed.emit()


func conveyor_receive(quality: float) -> void:
	conveyor_receive_item({"quality": quality, "card_id": GameState.active_card_id, "item_type": GameState.ItemType.UNCUT_SHEET})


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
		"item_type": int(item.get("item_type", GameState.ItemType.CARD_STRIP)),
		"cut_info": item.get("cut_info", {}),
	}
