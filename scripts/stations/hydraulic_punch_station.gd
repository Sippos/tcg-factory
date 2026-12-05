extends "res://scripts/station_base.gd"

var input_buffer: Array[Dictionary] = []
var output_buffer: Array[Dictionary] = []
var is_jammed: bool = false
var _auto_cycles: int = 0
var _auto_timer: float = 0.0
var _jam_spill_timer: float = 0.0
var _hud: Node = null

var _ram_part: MeshInstance3D = null
var _ram_base_y: float = 0.0
var _status_label: Label3D = null
var _input_stack_meshes: Array[MeshInstance3D] = []
var _output_stack_meshes: Array[MeshInstance3D] = []


func _ready() -> void:
	_build_station_geometry()
	super._ready()
	station_name = "Hydraulik-Großstanze"
	var model := apply_glb_model("res://assets/models/hydraulic_punch.glb", -0.425, ["TableTop"])
	if model != null:
		_ram_part = model.get_node_or_null("RamHeadPart") as MeshInstance3D
		if _ram_part != null:
			_ram_base_y = _ram_part.position.y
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
		shape.size = Vector3(1.52, 1.36, 1.02)
		col.shape = shape
		col.position = Vector3(0.0, 0.25, 0.0)
		add_child(col)

	if get_node_or_null("StatusLabel") == null:
		_status_label = Label3D.new()
		_status_label.name = "StatusLabel"
		_status_label.position = Vector3(0.0, 1.25, 0.0)
		add_child(_status_label)
	else:
		_status_label = get_node_or_null("StatusLabel") as Label3D
	configure_status_label(_status_label)


func _build_table_stacks() -> void:
	var in_box := BoxMesh.new()
	in_box.size = GameState.SIZE_SHEET
	for i in range(6):
		var m := MeshInstance3D.new()
		m.mesh = in_box.duplicate()
		m.position = Vector3(-0.44, 0.32 + float(i) * 0.008, 0.16)
		m.visible = false
		add_child(m)
		_input_stack_meshes.append(m)

	var out_box := BoxMesh.new()
	out_box.size = GameState.SIZE_CARD
	for i in range(10):
		var m := MeshInstance3D.new()
		m.mesh = out_box
		m.position = Vector3(0.44, 0.32 + float(i) * 0.007, 0.0)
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
			var is_sheet := bool(item.get("is_sheet", true))
			var bm := m.mesh as BoxMesh
			if bm != null:
				bm.size = GameState.SIZE_SHEET if is_sheet else GameState.SIZE_STRIP
			if is_sheet:
				GameState.apply_printed_top(m, GameState.get_sheet_texture_for(cid))
			else:
				GameState.apply_printed_top(m, GameState.get_strip_texture_for(cid, i % 2))
	for i in range(_output_stack_meshes.size()):
		var m := _output_stack_meshes[i]
		m.visible = i < output_buffer.size()
		if m.visible:
			var item := output_buffer[i]
			var cid := int(item.get("card_id", GameState.active_card_id))
			var q := float(item.get("quality", 1.0))
			GameState.apply_printed_top(m, GameState.get_miscut_card_texture(cid, q, {}))


func _on_upgrade(id: String) -> void:
	if id == "sheet_size":
		_sync_stacks()
		_update_status_label()


func _on_prestige() -> void:
	input_buffer.clear()
	output_buffer.clear()
	is_jammed = false
	_sync_stacks()
	_update_status_label()


func _process(delta: float) -> void:
	super._process(delta)
	if not visible:
		return
	if is_jammed:
		_jam_spill_timer += delta
		if _jam_spill_timer >= 2.8:
			_jam_spill_timer = 0.0
			if output_buffer.size() > 0:
				var sp: Dictionary = output_buffer.pop_front()
				GameState.request_floor_spill(GameState.ItemType.FINISHED_CARD, float(sp.get("quality", 1.0)), int(sp.get("card_id", GameState.active_card_id)), global_position)
				_sync_stacks()
				_update_status_label()
				GameState.state_changed.emit()
			elif input_buffer.size() > 0:
				var sp2: Dictionary = input_buffer.pop_front()
				var itype := GameState.ItemType.UNCUT_SHEET if bool(sp2.get("is_sheet", true)) else GameState.ItemType.CARD_STRIP
				GameState.request_floor_spill(itype, float(sp2.get("quality", 1.0)), int(sp2.get("card_id", GameState.active_card_id)), global_position)
				_sync_stacks()
				_update_status_label()
				GameState.state_changed.emit()
		return

	if input_buffer.size() > 0:
		_auto_timer += delta * GameState.get_machine_speed_mult() * 2.2
		if _auto_timer >= 0.95:
			_auto_timer = 0.0
			if _ram_part != null:
				var tw := create_tween()
				tw.tween_property(_ram_part, "position:y", _ram_base_y - 0.19, 0.08)
				tw.tween_property(_ram_part, "position:y", _ram_base_y, 0.18)
			var item: Dictionary = input_buffer.pop_front()
			var q := float(item.get("quality", 1.0))
			var cid := int(item.get("card_id", GameState.active_card_id))
			var is_sheet := bool(item.get("is_sheet", true))
			var mal_chance := GameState.get_malfunction_chance() * 0.55
			if randf() < mal_chance:
				q = minf(q, 0.68)
			var cards_out := GameState.get_cards_per_sheet() if is_sheet else GameState.get_cards_per_strip()
			for _k in range(cards_out):
				output_buffer.append({"quality": q, "card_id": cid})
			check_output_overflow(output_buffer, GameState.ItemType.FINISHED_CARD)
			if q < 0.9:
				GameState.record_punch_misprint(cid, cards_out)
			_auto_cycles += 1
			if _auto_cycles >= 14 and randf() < mal_chance:
				is_jammed = true
				_auto_cycles = 0
				GameState.play_error_sfx()
				GameState.toast_message.emit("Störung an der Hydraulik-Großstanze! [E] zum Beheben.")
			else:
				GameState.play_punch_sfx()
			_sync_stacks()
			_update_status_label()
			GameState.state_changed.emit()


func get_output_count() -> int:
	return output_buffer.size()


func get_prompt() -> String:
	if is_jammed:
		return "[E / Klick] STÖRUNG BEHEBEN! (Großstanze klemmt)"
	if GameState.held_type in [GameState.ItemType.UNCUT_SHEET, GameState.ItemType.CARD_STRIP] and GameState.held_count > 0:
		return "[E / Klick] Bogen/Streifen in Großstanze legen (In: %d | Out: %d)" % [input_buffer.size(), output_buffer.size()]
	if output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.FINISHED_CARD, 1):
		return "[E / Klick] Fertige Karten nehmen (%d bereit)" % output_buffer.size()
	return "Hydraulik-Großstanze (In: %d | Out: %d)" % [input_buffer.size(), output_buffer.size()]


func on_interact(_player_ref) -> void:
	if is_jammed:
		is_jammed = false
		_jam_spill_timer = 0.0
		GameState.play_step_complete_sfx()
		pulse_feedback(Color(0.3, 1.0, 0.5))
		GameState.action_feedback.emit("Hydraulik-Großstanze läuft wieder!", Color(0.35, 0.95, 0.55), true)
		_update_status_label()
		return
	if GameState.held_type in [GameState.ItemType.UNCUT_SHEET, GameState.ItemType.CARD_STRIP] and GameState.held_count > 0:
		var is_sheet := GameState.held_type == GameState.ItemType.UNCUT_SHEET
		var amt := GameState.held_count
		var items: Array = GameState.consume_held_items(amt)
		for it in items:
			input_buffer.append({"quality": float(it["quality"]), "card_id": int(it["card_id"]), "is_sheet": is_sheet})
		GameState.play_pickup_sfx()
		_sync_stacks()
		_update_status_label()
		pulse_feedback(Color(1.0, 0.72, 0.25))
		return
	if output_buffer.size() > 0:
		var taken := 0
		while output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.FINISHED_CARD, 1):
			var item: Dictionary = output_buffer.pop_front()
			GameState.add_held(GameState.ItemType.FINISHED_CARD, 1, float(item.get("quality", 1.0)), int(item.get("card_id", GameState.active_card_id)))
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
	return not is_jammed and input_buffer.size() < 14


func conveyor_receive_item(data: Dictionary) -> void:
	var quality := float(data.get("quality", 1.0))
	var card_id := int(data.get("card_id", GameState.active_card_id))
	var itype := int(data.get("item_type", GameState.ItemType.UNCUT_SHEET))
	var is_sheet := (itype == GameState.ItemType.UNCUT_SHEET)
	input_buffer.append({"quality": quality, "card_id": card_id, "is_sheet": is_sheet})
	_sync_stacks()
	_update_status_label()


func conveyor_try_take() -> Dictionary:
	if output_buffer.size() > 0:
		var item: Dictionary = output_buffer.pop_front()
		_sync_stacks()
		_update_status_label()
		return {"ok": true, "quality": float(item.get("quality", 1.0)), "card_id": int(item.get("card_id", GameState.active_card_id))}
	return {"ok": false}
