extends "res://scripts/station_base.gd"

var input_buffer: Array[Dictionary] = []
var output_buffer: Array[Dictionary] = []
var _hud = null
var _is_working: bool = false
var _phase: int = 0
var _laser_pos: float = 0.0
var _laser_dir: float = 1.0
var _center_acc: float = 1.0
var _active_item: Dictionary = {}
var _auto_timer: float = 0.0

var _status_lbl: Label3D = null
var _card_mesh: MeshInstance3D = null
var _slab_mesh: MeshInstance3D = null
var _laser_bar: MeshInstance3D = null
var _out_meshes: Array[MeshInstance3D] = []


func _ready() -> void:
	station_name = "Grading- / Acryl-Presse"
	_build_visuals()
	super._ready()
	var model := apply_glb_model("res://assets/models/grading_table.glb", -0.425, ["TableTop", "Pad"])
	if _slab_mesh != null:
		var part := attach_glb_part(model, "PressLidPart", _slab_mesh, false)
		if part != null:
			_slab_mesh.material_override = null
	set_table_unlocked(false, false)
	_refresh_visuals()


func set_hud(hud_node) -> void:
	_hud = hud_node


func _build_visuals() -> void:
	var col := CollisionShape3D.new()
	var cs := BoxShape3D.new()
	cs.size = Vector3(1.5, 0.85, 1.0)
	col.shape = cs
	add_child(col)

	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.5, 0.85, 1.0)
	body.mesh = bm
	body.name = "TableTop"
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.18, 0.22, 0.30)
	bmat.metallic = 0.35
	body.set_surface_override_material(0, bmat)
	add_child(body)

	var pad := MeshInstance3D.new()
	pad.name = "Pad"
	var pm := BoxMesh.new()
	pm.size = Vector3(0.65, 0.02, 0.55)
	pad.mesh = pm
	pad.position = Vector3(-0.1, 0.435, 0.0)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.10, 0.45, 0.52)
	pad.material_override = pmat
	add_child(pad)

	_card_mesh = MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.180, 0.007, 0.255)
	_card_mesh.mesh = cm
	_card_mesh.position = Vector3(-0.1, 0.455, 0.0)
	_card_mesh.visible = false
	add_child(_card_mesh)

	_slab_mesh = MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.24, 0.022, 0.32)
	_slab_mesh.mesh = sm
	_slab_mesh.position = Vector3(-0.1, 0.62, 0.0)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.65, 0.90, 1.0, 0.42)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.metallic = 0.2
	_slab_mesh.material_override = smat
	_slab_mesh.visible = false
	add_child(_slab_mesh)

	_laser_bar = MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.015, 0.02, 0.38)
	_laser_bar.mesh = lm
	_laser_bar.position = Vector3(-0.1, 0.47, 0.0)
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color(0.2, 1.0, 0.4)
	lmat.emission_enabled = true
	lmat.emission = Color(0.2, 1.0, 0.4)
	_laser_bar.material_override = lmat
	_laser_bar.visible = false
	add_child(_laser_bar)

	for i in range(6):
		var om := MeshInstance3D.new()
		var obm := BoxMesh.new()
		obm.size = Vector3(0.144, 0.016, 0.204)
		om.mesh = obm
		om.position = Vector3(0.48, 0.44 + float(i) * 0.02, 0.0)
		om.visible = false
		add_child(om)
		_out_meshes.append(om)

	var anchor := Marker3D.new()
	anchor.name = "CameraAnchor"
	anchor.position = Vector3(-0.08, 1.25, 0.62)
	anchor.rotation_degrees = Vector3(-58, 0, 0)
	add_child(anchor)
	camera_anchor = anchor

	_status_lbl = Label3D.new()
	_status_lbl.position = Vector3(0, 1.08, 0)
	add_child(_status_lbl)
	configure_status_label(_status_lbl)


func get_output_count() -> int:
	return output_buffer.size()


func get_prompt() -> String:
	if GameState.held_type == GameState.ItemType.FINISHED_CARD and GameState.held_count > 0:
		return "[E / Klick] Karte in Grading-Presse legen & graden (In: %d | Out: %d)" % [input_buffer.size(), output_buffer.size()]
	if input_buffer.size() > 0:
		return "[E / Klick] Karte manuell graden & versiegeln (%d bereit)" % input_buffer.size()
	if output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.FINISHED_CARD, 1):
		return "[E / Klick] Gegradete Karten nehmen (%d bereit)" % output_buffer.size()
	return "Grading-Presse (In: %d | Out: %d)" % [input_buffer.size(), output_buffer.size()]


func get_secondary_prompt() -> String:
	var has_work := input_buffer.size() > 0 or (GameState.held_type == GameState.ItemType.FINISHED_CARD and GameState.held_count > 0)
	if has_work and output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.FINISHED_CARD, 1):
		return "[Q] Gegradete nehmen (%d)" % output_buffer.size()
	return ""


func on_interact_secondary(_player_ref) -> void:
	if output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.FINISHED_CARD, 1):
		_pickup_output()


func on_interact(player_ref) -> void:
	if GameState.held_type == GameState.ItemType.FINISHED_CARD and GameState.held_count > 0:
		var count := mini(GameState.held_count, 8 - input_buffer.size())
		if count <= 0:
			GameState.toast_message.emit("Grading-Eingang ist voll!")
			return
		var res := GameState.consume_held(GameState.ItemType.FINISHED_CARD, count)
		if res.ok:
			var ids: Array = res.get("card_ids", [])
			var qs: Array = res.get("qualities", [])
			for i in range(ids.size()):
				input_buffer.append({"card_id": int(ids[i]), "quality": float(qs[i])})
			GameState.play_pickup_sfx()
			pulse_feedback(Color(0.3, 0.9, 1.0))
			_refresh_visuals()
			return

	if output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.FINISHED_CARD, 1) and input_buffer.is_empty():
		_pickup_output()
		return

	if input_buffer.size() > 0:
		_start_grading(player_ref)
	elif output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.FINISHED_CARD, 1):
		_pickup_output()
	else:
		GameState.toast_message.emit("Bringe eine fertige Karte zum Graden!")


func supports_intern() -> bool:
	return true


func _pickup_output() -> void:
	var taken := 0
	while output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.FINISHED_CARD, 1):
		var item: Dictionary = output_buffer.pop_front()
		GameState.add_held(GameState.ItemType.FINISHED_CARD, 1, float(item["quality"]), int(item["card_id"]))
		taken += 1
	if taken > 0:
		GameState.play_pickup_sfx()
		pulse_feedback(Color(0.35, 1.0, 0.55))
		_refresh_visuals()


func _start_grading(player_ref) -> void:
	_active_item = input_buffer.pop_front()
	_is_working = true
	_phase = 0
	_laser_pos = -0.22
	_laser_dir = 1.0
	_card_mesh.visible = true
	_slab_mesh.visible = true
	_slab_mesh.position.y = 0.62
	_laser_bar.visible = true
	var cid := int(_active_item.get("card_id", GameState.active_card_id))
	GameState.apply_printed_top(_card_mesh, GameState.get_card_texture_for(cid))
	if camera_anchor != null:
		player_ref.enter_station_camera(self, camera_anchor.global_transform)
	else:
		player_ref.enter_station(self)
	_push_hud()
	_refresh_visuals()


func on_exit_station() -> void:
	if _is_working:
		input_buffer.push_front(_active_item)
		_active_item = {}
	_is_working = false
	_card_mesh.visible = false
	_slab_mesh.visible = false
	_laser_bar.visible = false
	if _hud and _hud.has_method("set_minigame_state"):
		_hud.set_minigame_state({"visible": false})
	_refresh_visuals()
	super.on_exit_station()


func _process(delta: float) -> void:
	super._process(delta)
	if not _is_working:
		var can_auto := visible and is_automated() and input_buffer.size() > 0 and output_buffer.size() < get_output_buffer_cap()
		set_intern_working(has_intern() and can_auto)
		if can_auto:
			_auto_timer += delta * GameState.get_machine_speed_mult() * get_automation_speed_mult()
			if _auto_timer >= 1.4:
				_auto_timer = 0.0
				var it: Dictionary = input_buffer.pop_front()
				var base_q := float(it.get("quality", 1.0))
				var cid := int(it.get("card_id", GameState.active_card_id))
				var grade_mult := clampf(2.05 + get_intern_quality_bonus() * 1.4, 1.85, 2.75)
				var final_q := clampf(base_q * grade_mult, 1.8, 3.6)
				output_buffer.append({"card_id": cid, "quality": final_q})
				GameState.mark_binder(cid, "graded")
				GameState.record_card_graded(1)
				GameState.play_tick_sfx(0.95)
				_refresh_visuals()
				GameState.state_changed.emit()
		return
	set_intern_working(false)
	if _phase == 0:
		_laser_pos += _laser_dir * delta * 0.62
		if _laser_pos >= 0.22:
			_laser_pos = 0.22
			_laser_dir = -1.0
		elif _laser_pos <= -0.22:
			_laser_pos = -0.22
			_laser_dir = 1.0
		_laser_bar.position.x = -0.1 + _laser_pos
		var action_now: bool = Input.is_action_just_pressed("minigame_action") or (_hud != null and _hud.is_minigame_action_held())
		if action_now:
			var err := absf(_laser_pos)
			_center_acc = clampf(1.0 - err * 2.4, 0.55, 1.0)
			_phase = 1
			GameState.play_punch_sfx()
			var tw := create_tween()
			tw.tween_property(_slab_mesh, "position:y", 0.465, 0.22).set_trans(Tween.TRANS_QUAD)
			tw.tween_callback(_finish_grading)
			_push_hud()


func _finish_grading() -> void:
	if not _is_working:
		return
	var base_q := float(_active_item.get("quality", 1.0))
	var cid := int(_active_item.get("card_id", GameState.active_card_id))
	var grade_mult := lerpf(1.75, 2.75, clampf((_center_acc - 0.55) / 0.45, 0.0, 1.0))
	var final_q := clampf(base_q * grade_mult, 1.8, 3.6)
	var psa_label := "PSA 10 GEM MINT!" if _center_acc >= 0.90 else ("PSA 9 MINT" if _center_acc >= 0.75 else "PSA 7")
	_is_working = false
	_card_mesh.visible = false
	_slab_mesh.visible = false
	_laser_bar.visible = false
	_active_item = {}
	output_buffer.append({"card_id": cid, "quality": final_q})
	GameState.mark_binder(cid, "graded")
	GameState.record_card_graded(1)
	GameState.play_success_sfx()
	GameState.action_feedback.emit("%s! Karte versiegelt (%.1fx Wert)" % [psa_label, final_q], Color(0.35, 0.95, 1.0), true)
	_refresh_visuals()
	if input_buffer.size() > 0:
		_start_grading(_player)
		return
	if _player != null:
		_player.exit_station()


func _take_output_from_station() -> void:
	_pickup_output()
	if _is_working:
		_push_hud()


func _push_hud() -> void:
	if _hud == null or not _hud.has_method("set_minigame_state"):
		return
	var take_txt := ""
	var take_cb := Callable()
	if output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.FINISHED_CARD, 1):
		take_txt = "Nehmen (%d)" % output_buffer.size()
		take_cb = Callable(self, "_take_output_from_station")
	_hud.set_minigame_state({
		"visible": true,
		"title": "GRADING-PRESSE (Acryl-Slab)",
		"steps": ["1. Laser genau mittig stoppen", "2. Acryl-Slab versiegeln"],
		"current_step": _phase,
		"instruction": "Drücke [LEERTASTE] oder TIPPE den Button wenn der Laser mittig steht!",
		"progress": 1.0 if _phase == 1 else 0.5,
		"action_btn_text": "JETZT VERSIEGELN!",
		"take_btn_text": take_txt,
		"take_cb": take_cb,
	})


func _refresh_visuals() -> void:
	for i in range(_out_meshes.size()):
		var m := _out_meshes[i]
		m.visible = i < output_buffer.size()
		if m.visible:
			var cid := int(output_buffer[i].get("card_id", GameState.active_card_id))
			GameState.apply_printed_top(m, GameState.get_card_texture_for(cid), Color(0.80, 0.96, 1.0))
	if _status_lbl != null:
		_status_lbl.visible = false


func conveyor_can_accept() -> bool:
	return input_buffer.size() < 8


func conveyor_can_accept_item(data: Dictionary) -> bool:
	return conveyor_can_accept() and int(data.get("item_type", GameState.ItemType.FINISHED_CARD)) == GameState.ItemType.FINISHED_CARD


func conveyor_receive_item(item: Dictionary) -> void:
	if input_buffer.size() < 8:
		input_buffer.append({"card_id": int(item.get("card_id", GameState.active_card_id)), "quality": float(item.get("quality", 1.0))})
		_refresh_visuals()


func conveyor_try_take() -> Dictionary:
	if output_buffer.is_empty():
		return {"ok": false}
	var item: Dictionary = output_buffer.pop_front()
	_refresh_visuals()
	return {"ok": true, "quality": float(item["quality"]), "card_id": int(item["card_id"]), "item_type": GameState.ItemType.FINISHED_CARD}
