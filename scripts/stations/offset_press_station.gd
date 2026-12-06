extends "res://scripts/station_base.gd"

var input_buffer: int = 0
var output_buffer: Array[Dictionary] = []
var is_jammed: bool = false
var _auto_cycles: int = 0
var _auto_timer: float = 0.0
var _jam_spill_timer: float = 0.0
var _hud: Node = null

var _cylinders_part: MeshInstance3D = null
var _status_label: Label3D = null
var _input_stack_meshes: Array[MeshInstance3D] = []
var _output_stack_meshes: Array[MeshInstance3D] = []


func _ready() -> void:
	_build_station_geometry()
	super._ready()
	station_name = "Rollen-Offset-Presse"
	var model := apply_glb_model("res://assets/models/offset_press.glb", -0.425, ["TableTop"])
	if model != null:
		_cylinders_part = model.get_node_or_null("OffsetCylindersPart") as MeshInstance3D
	GameState.upgrade_purchased.connect(_on_upgrade)
	GameState.motif_updated.connect(_sync_stacks)
	GameState.prestige_triggered.connect(_on_prestige)
	set_table_unlocked(false, false)
	_build_table_stacks()
	_update_status_label()


func set_hud(hud_node: Node) -> void:
	_hud = hud_node


func _build_station_geometry() -> void:
	if get_node_or_null("CollisionShape3D") == null:
		var col := CollisionShape3D.new()
		col.name = "CollisionShape3D"
		var shape := BoxShape3D.new()
		shape.size = Vector3(1.56, 1.24, 1.04)
		col.shape = shape
		col.position = Vector3(0.0, 0.20, 0.0)
		add_child(col)

	if get_node_or_null("StatusLabel") == null:
		_status_label = Label3D.new()
		_status_label.name = "StatusLabel"
		_status_label.position = Vector3(0.0, 1.15, 0.0)
		add_child(_status_label)
	else:
		_status_label = get_node_or_null("StatusLabel") as Label3D
	configure_status_label(_status_label)


func _build_table_stacks() -> void:
	var box := BoxMesh.new()
	box.size = GameState.SIZE_SHEET
	for i in range(6):
		var m := MeshInstance3D.new()
		m.mesh = box
		GameState.apply_printed_top(m, GameState.raw_sheet_texture)
		m.position = Vector3(-0.70, 0.29 + float(i) * 0.008, 0.0)
		m.visible = false
		add_child(m)
		_input_stack_meshes.append(m)

	for i in range(8):
		var m := MeshInstance3D.new()
		m.mesh = box
		m.position = Vector3(0.70, 0.24 + float(i) * 0.008, 0.0)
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
			var cid := int(output_buffer[i].get("card_id", GameState.active_card_id))
			GameState.apply_printed_top(m, GameState.get_sheet_texture_for(cid))


func _on_upgrade(id: String) -> void:
	if id == "sheet_size":
		_sync_stacks()
		_update_status_label()


func _on_prestige() -> void:
	input_buffer = 0
	output_buffer.clear()
	is_jammed = false
	_sync_stacks()
	_update_status_label()


func supports_intern() -> bool:
	return true


func _process(delta: float) -> void:
	super._process(delta)
	if not visible:
		set_intern_working(false)
		return
	if is_jammed:
		set_intern_working(false)
		return

	if _cylinders_part != null:
		var rot_spd := (6.2 if GameState.is_overdrive_active() else 3.4) if input_buffer > 0 else 0.7
		_cylinders_part.rotate_x(delta * rot_spd)

	var can_run := input_buffer > 0 and output_buffer.size() < get_output_buffer_cap()
	set_intern_working(has_intern() and can_run)
	if can_run:
		_auto_timer += delta * GameState.get_machine_speed_mult() * 2.2 * get_automation_speed_mult()
		if _auto_timer >= 1.1:
			_auto_timer = 0.0
			input_buffer -= 1
			var sheet_cids := GameState.generate_sheet_card_ids()
			var cid := int(sheet_cids[0]) if not sheet_cids.is_empty() else GameState.advance_print_card_rotation()
			var q := 1.0 + get_intern_quality_bonus()
			var mal_chance := GameState.get_malfunction_chance() * 0.75 * (1.0 - get_intern_jam_resist())
			if randf() < mal_chance:
				q = 0.65
			output_buffer.append({"quality": q, "card_id": cid, "card_ids": sheet_cids})
			for scid in sheet_cids:
				GameState.record_cards_printed(int(scid), 1, q < 0.9)
			_auto_cycles += 1
			if _auto_cycles >= 12 and randf() < mal_chance:
				is_jammed = true
				_auto_cycles = 0
				GameState.play_error_sfx()
				GameState.toast_message.emit("Störung an der Offset-Presse! [E] zum Beheben.")
			else:
				GameState.play_print_sfx()
			_sync_stacks()
			_update_status_label()
			GameState.state_changed.emit()


func get_output_count() -> int:
	return output_buffer.size()


func get_prompt() -> String:
	if is_jammed:
		return "[E / Klick] STÖRUNG BEHEBEN! (Offset-Presse klemmt)"
	if GameState.held_type == GameState.ItemType.RAW_SHEET and GameState.held_count > 0:
		return "[E / Klick] Rohbogen in Offset-Presse legen (In: %d | Out: %d)" % [input_buffer, output_buffer.size()]
	if output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.UNCUT_SHEET, 1):
		return "[E / Klick] Druckbögen nehmen (%d bereit)" % output_buffer.size()
	return "Rollen-Offset-Presse (In: %d | Out: %d)" % [input_buffer, output_buffer.size()]


func on_interact(_player_ref) -> void:
	if is_jammed:
		is_jammed = false
		_jam_spill_timer = 0.0
		GameState.play_step_complete_sfx()
		pulse_feedback(Color(0.3, 1.0, 0.5))
		GameState.action_feedback.emit("Offset-Presse läuft wieder!", Color(0.35, 0.95, 0.55), true)
		_update_status_label()
		return
	if GameState.held_type == GameState.ItemType.RAW_SHEET and GameState.held_count > 0:
		var amt := GameState.held_count
		var res := GameState.consume_held(GameState.ItemType.RAW_SHEET, amt)
		if res.ok:
			input_buffer += amt
			GameState.play_pickup_sfx()
			_sync_stacks()
			_update_status_label()
			pulse_feedback(Color(0.3, 0.9, 1.0))
		return
	if output_buffer.size() > 0:
		var taken := 0
		while output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.UNCUT_SHEET, 1):
			var item: Dictionary = output_buffer.pop_front()
			GameState.add_held(GameState.ItemType.UNCUT_SHEET, 1, float(item.get("quality", 1.0)), int(item.get("card_id", GameState.active_card_id)), 0.0, {}, item.get("card_ids", []))
			taken += 1
		if taken > 0:
			GameState.play_pickup_sfx()
			_sync_stacks()
			_update_status_label()
			pulse_feedback(Color(0.3, 1.0, 0.5))
		else:
			GameState.toast_message.emit("Hände voll! (%s)" % GameState.ITEM_NAMES[GameState.held_type])


func _update_status_label() -> void:
	set_status_alert(_status_label, is_jammed, "⚠ STÖRUNG", Color(1.0, 0.32, 0.28))


func conveyor_can_accept() -> bool:
	return not is_jammed and input_buffer < 14


func conveyor_can_accept_item(data: Dictionary) -> bool:
	return conveyor_can_accept() and int(data.get("item_type", GameState.ItemType.RAW_SHEET)) == GameState.ItemType.RAW_SHEET


func conveyor_receive_item(_data: Dictionary) -> void:
	input_buffer += 1
	_sync_stacks()
	_update_status_label()


func conveyor_try_take() -> Dictionary:
	if output_buffer.size() > 0:
		var item: Dictionary = output_buffer.pop_front()
		_sync_stacks()
		_update_status_label()
		return {"ok": true, "quality": float(item.get("quality", 1.0)), "card_id": int(item.get("card_id", GameState.active_card_id)), "card_ids": item.get("card_ids", []), "item_type": GameState.ItemType.UNCUT_SHEET}
	return {"ok": false}
