extends "res://scripts/station_base.gd"

@onready var auto_machine_mesh: Node3D = get_node_or_null("AutoMachine")
@onready var status_label: Label3D = get_node_or_null("StatusLabel")

var input_buffer: Array[Dictionary] = []
var output_buffer: Array[Dictionary] = []
var _auto_timer: float = 0.0
var _hud: Node = null

var _input_stack_meshes: Array[MeshInstance3D] = []
var _output_stack_meshes: Array[MeshInstance3D] = []


func _ready() -> void:
	super._ready()
	station_name = "Sortier- / QC-Tisch"
	var model := apply_glb_model("res://assets/models/sort_table.glb", -0.425, ["TableTop"])
	if auto_machine_mesh != null:
		attach_glb_part(model, "AutoMachinePart", auto_machine_mesh.get_node_or_null("Body") as MeshInstance3D, true)
	GameState.upgrade_purchased.connect(_on_upgrade)
	GameState.motif_updated.connect(_sync_stacks)
	set_table_unlocked(false, false)
	_build_table_stacks()
	_sync_auto_visual()
	configure_status_label(status_label)
	_update_status_label()


func set_hud(hud_node: Node) -> void:
	_hud = hud_node


func _build_table_stacks() -> void:
	var box := BoxMesh.new()
	box.size = GameState.SIZE_CARD
	for i in range(8):
		var m := MeshInstance3D.new()
		m.mesh = box
		m.position = Vector3(-0.46, 0.435 + float(i) * 0.011, 0.14)
		m.visible = false
		add_child(m)
		_input_stack_meshes.append(m)

	for i in range(8):
		var m := MeshInstance3D.new()
		m.mesh = box
		m.position = Vector3(0.46, 0.435 + float(i) * 0.011, 0.0)
		m.visible = false
		add_child(m)
		_output_stack_meshes.append(m)


func _sync_stacks() -> void:
	for i in range(_input_stack_meshes.size()):
		var m := _input_stack_meshes[i]
		m.visible = i < input_buffer.size()
		if m.visible:
			GameState.apply_printed_top(m, GameState.get_card_texture_for(int(input_buffer[i].get("card_id", GameState.active_card_id))))
	for i in range(_output_stack_meshes.size()):
		var m := _output_stack_meshes[i]
		m.visible = i < output_buffer.size()
		if m.visible:
			GameState.apply_printed_top(m, GameState.get_card_texture_for(int(output_buffer[i].get("card_id", GameState.active_card_id))), Color(0.92, 1.0, 0.95))


func supports_intern() -> bool:
	return true


func _on_upgrade(_id: String) -> void:
	_sync_auto_visual()
	_update_status_label()


func _sync_auto_visual() -> void:
	if auto_machine_mesh != null:
		auto_machine_mesh.visible = is_power_active()


func get_output_count() -> int:
	return output_buffer.size()


func get_prompt() -> String:
	if GameState.held_type == GameState.ItemType.FINISHED_CARD and GameState.held_count > 0:
		return "[E / Klick] Karten in QC-Tisch legen (In: %d | Out: %d)" % [input_buffer.size(), output_buffer.size()]
	if not is_automated() and input_buffer.size() > 0:
		return "[E / Klick] %d Karten prüfen & polieren" % input_buffer.size()
	if output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.FINISHED_CARD, 1):
		return "[E / Klick] Geprüfte Karten nehmen (%d bereit)" % output_buffer.size()
	return "Sortier- / QC-Tisch (In: %d | Out: %d)" % [input_buffer.size(), output_buffer.size()]


func get_secondary_prompt() -> String:
	var can_work := (not is_automated() and input_buffer.size() > 0) or (GameState.held_type == GameState.ItemType.FINISHED_CARD and GameState.held_count > 0)
	if can_work and output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.FINISHED_CARD, 1):
		return "[Q] Karten nehmen (%d)" % output_buffer.size()
	return ""


func on_interact_secondary(_player_ref) -> void:
	if output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.FINISHED_CARD, 1):
		var taken := 0
		while output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.FINISHED_CARD, 1):
			var item: Dictionary = output_buffer.pop_front()
			GameState.add_held(GameState.ItemType.FINISHED_CARD, 1, float(item.get("quality", 1.0)), int(item.get("card_id", GameState.active_card_id)))
			taken += 1
		if taken > 0:
			GameState.play_pickup_sfx()
			pulse_feedback(Color(0.3, 1.0, 0.5))
			_sync_stacks()
			_update_status_label()


func on_interact(_player_ref) -> void:
	if GameState.held_type == GameState.ItemType.FINISHED_CARD and GameState.held_count > 0:
		var count := GameState.held_count
		var res := GameState.consume_held(GameState.ItemType.FINISHED_CARD, count)
		if res.ok:
			var ids: Array = res.get("card_ids", [])
			var qs: Array = res.get("qualities", [])
			for i in range(count):
				var cid := int(ids[i]) if i < ids.size() else GameState.active_card_id
				var q := float(qs[i]) if i < qs.size() else float(res.quality)
				input_buffer.append({"card_id": cid, "quality": q})
			GameState.play_pickup_sfx()
			pulse_feedback(Color(0.35, 0.85, 1.0))
			_sync_stacks()
			_update_status_label()
		return

	if not is_automated() and input_buffer.size() > 0:
		var processed := 0
		var fixed := 0
		while input_buffer.size() > 0 and processed < 5:
			var item: Dictionary = input_buffer.pop_front()
			var q := float(item.get("quality", 1.0))
			if q < 0.9 and not GameState.miscut_collector:
				q = 1.0
				fixed += 1
			elif q >= 0.9:
				q = maxf(q, 1.15)
			item["quality"] = q
			output_buffer.append(item)
			processed += 1
		GameState.record_card_sorted(processed)
		GameState.play_step_complete_sfx()
		pulse_feedback(Color(0.35, 1.0, 0.55))
		var msg := "%d Karten geprüft (+15%% Mint!)" % processed
		if fixed > 0:
			msg = "%d Karten geprüft (%d Fehldrucke gerettet!)" % [processed, fixed]
		GameState.action_feedback.emit(msg, Color(0.35, 1.0, 0.55), true)
		_sync_stacks()
		_update_status_label()
		GameState.state_changed.emit()
		return

	if output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.FINISHED_CARD, 1):
		var taken := 0
		while output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.FINISHED_CARD, 1):
			var item: Dictionary = output_buffer.pop_front()
			GameState.add_held(GameState.ItemType.FINISHED_CARD, 1, float(item.get("quality", 1.0)), int(item.get("card_id", GameState.active_card_id)))
			taken += 1
		if taken > 0:
			GameState.play_pickup_sfx()
			pulse_feedback(Color(0.3, 1.0, 0.5))
			_sync_stacks()
			_update_status_label()
		return

	GameState.play_error_sfx()
	GameState.toast_message.emit("Fertige Karten einlegen zum Prüfen & Polieren!")


func _process(delta: float) -> void:
	super._process(delta)
	var can_run := is_automated() and input_buffer.size() > 0 and output_buffer.size() < get_output_buffer_cap()
	set_intern_working(has_intern() and can_run)
	if can_run:
		_auto_timer += delta * GameState.get_machine_speed_mult() * get_automation_speed_mult()
		if _auto_timer >= 0.85:
			_auto_timer = 0.0
			var item: Dictionary = input_buffer.pop_front()
			var q := float(item.get("quality", 1.0))
			if q < 0.9 and not GameState.miscut_collector:
				q = 1.0
			elif q >= 0.9:
				q = maxf(q, 1.15 + get_intern_quality_bonus())
			item["quality"] = q
			output_buffer.append(item)
			GameState.record_card_sorted(1)
			GameState.play_tick_sfx(0.8)
			_sync_stacks()
			_update_status_label()
			GameState.state_changed.emit()


func _update_status_label() -> void:
	if status_label != null:
		status_label.visible = false


func conveyor_can_accept() -> bool:
	return input_buffer.size() < 12


func conveyor_can_accept_item(data: Dictionary) -> bool:
	return conveyor_can_accept() and int(data.get("item_type", GameState.ItemType.FINISHED_CARD)) == GameState.ItemType.FINISHED_CARD


func conveyor_receive_item(data: Dictionary) -> void:
	input_buffer.append({
		"quality": float(data.get("quality", 1.0)),
		"card_id": int(data.get("card_id", GameState.active_card_id)),
	})
	_sync_stacks()
	_update_status_label()
	GameState.state_changed.emit()


func conveyor_receive(quality: float) -> void:
	conveyor_receive_item({"quality": quality, "card_id": GameState.active_card_id})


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
	}
