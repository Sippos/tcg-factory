extends "res://scripts/station_base.gd"

var input_buffer: Array[Dictionary] = []
var output_buffer: Array[Dictionary] = []
var _auto_timer: float = 0.0
var _hud: Node = null

var _auto_machine_mesh: Node3D = null
var _status_label: Label3D = null
var _input_stack_meshes: Array[MeshInstance3D] = []
var _output_stack_meshes: Array[MeshInstance3D] = []


func _ready() -> void:
	_build_station_geometry()
	super._ready()
	station_name = "Holo-Veredler"
	var model := apply_glb_model("res://assets/models/holo_table.glb", -0.425, ["TableTop"])
	if _auto_machine_mesh != null:
		attach_glb_part(model, "AutoMachinePart", _auto_machine_mesh.get_node_or_null("Body") as MeshInstance3D, true)
	GameState.upgrade_purchased.connect(_on_upgrade)
	GameState.motif_updated.connect(_sync_stacks)
	GameState.prestige_triggered.connect(_on_prestige)
	set_table_unlocked(false, false)
	_build_table_stacks()
	_sync_auto_visual()
	_update_status_label()


func _build_station_geometry() -> void:
	if get_node_or_null("CollisionShape3D") == null:
		var col := CollisionShape3D.new()
		col.name = "CollisionShape3D"
		var shape := BoxShape3D.new()
		shape.size = Vector3(1.5, 0.85, 1.0)
		col.shape = shape
		add_child(col)

	if get_node_or_null("TableTop") == null:
		var top := MeshInstance3D.new()
		top.name = "TableTop"
		var box := BoxMesh.new()
		box.size = Vector3(1.5, 0.85, 1.0)
		top.mesh = box
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.26, 0.20, 0.36)
		top.set_surface_override_material(0, mat)
		add_child(top)

	if get_node_or_null("AutoMachine") == null:
		_auto_machine_mesh = Node3D.new()
		_auto_machine_mesh.name = "AutoMachine"
		_auto_machine_mesh.visible = false
		var body := MeshInstance3D.new()
		body.name = "Body"
		var mbox := BoxMesh.new()
		mbox.size = Vector3(0.46, 0.34, 0.44)
		body.mesh = mbox
		body.position = Vector3(0.0, 0.59, -0.05)
		var mmat := StandardMaterial3D.new()
		mmat.albedo_color = Color(0.68, 0.35, 0.88)
		mmat.metallic = 0.5
		mmat.emission_enabled = true
		mmat.emission = Color(0.28, 0.10, 0.42)
		body.set_surface_override_material(0, mmat)
		_auto_machine_mesh.add_child(body)
		add_child(_auto_machine_mesh)

	if get_node_or_null("StatusLabel") == null:
		_status_label = Label3D.new()
		_status_label.name = "StatusLabel"
		_status_label.position = Vector3(0.0, 1.08, 0.0)
		add_child(_status_label)
	else:
		_status_label = get_node_or_null("StatusLabel") as Label3D
	configure_status_label(_status_label)


func set_hud(hud_node: Node) -> void:
	_hud = hud_node


func _on_prestige() -> void:
	input_buffer.clear()
	output_buffer.clear()
	set_table_unlocked(false, false)
	_sync_stacks()
	_sync_auto_visual()
	_update_status_label()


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
			GameState.apply_printed_top(m, GameState.get_card_texture_for(int(output_buffer[i].get("card_id", GameState.active_card_id))), Color(0.95, 0.88, 1.0))


func supports_intern() -> bool:
	return true


func _on_upgrade(_id: String) -> void:
	_sync_auto_visual()
	_update_status_label()


func _sync_auto_visual() -> void:
	if _auto_machine_mesh != null:
		_auto_machine_mesh.visible = is_power_active()


func get_output_count() -> int:
	return output_buffer.size()


func get_prompt() -> String:
	if GameState.held_type == GameState.ItemType.FINISHED_CARD and GameState.held_count > 0:
		return "[E / Klick] Karten in Holo-Veredler legen (In: %d | Out: %d)" % [input_buffer.size(), output_buffer.size()]
	if not is_automated() and input_buffer.size() > 0:
		return "[E / Klick] %d Karten mit Holo-Folie prägen" % input_buffer.size()
	if output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.FINISHED_CARD, 1):
		return "[E / Klick] Holo-Karten nehmen (%d bereit)" % output_buffer.size()
	return "Holo-Veredler (In: %d | Out: %d)" % [input_buffer.size(), output_buffer.size()]


func get_secondary_prompt() -> String:
	var can_work := (not is_automated() and input_buffer.size() > 0) or (GameState.held_type == GameState.ItemType.FINISHED_CARD and GameState.held_count > 0)
	if can_work and output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.FINISHED_CARD, 1):
		return "[Q] Holo-Karten nehmen (%d)" % output_buffer.size()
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
			pulse_feedback(Color(0.85, 0.45, 1.0))
			_sync_stacks()
			_update_status_label()
		return

	if not is_automated() and input_buffer.size() > 0:
		var processed := 0
		while input_buffer.size() > 0 and output_buffer.size() < 24:
			var item: Dictionary = input_buffer.pop_front()
			var mult := 1.85 if GameState.booster_foil else 1.60
			item["quality"] = minf(2.6, maxf(1.5, float(item.get("quality", 1.0)) * mult))
			output_buffer.append(item)
			processed += 1
		if processed > 0:
			GameState.record_holo_stamped(processed)
			GameState.play_success_sfx()
			pulse_feedback(Color(0.92, 0.55, 1.0))
			GameState.action_feedback.emit("%d Karten mit Holo-Folie veredelt! (1.6x Wert)" % processed, Color(0.92, 0.55, 1.0), true)
			_sync_stacks()
			_update_status_label()
		return

	if output_buffer.size() > 0:
		var took := 0
		while output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.FINISHED_CARD, 1):
			var item: Dictionary = output_buffer.pop_front()
			GameState.add_held(GameState.ItemType.FINISHED_CARD, 1, float(item["quality"]), int(item["card_id"]))
			took += 1
		if took > 0:
			GameState.play_pickup_sfx()
			pulse_feedback(Color(0.85, 0.45, 1.0))
			_sync_stacks()
			_update_status_label()
		else:
			GameState.play_error_sfx()
			GameState.toast_message.emit("Hände voll! Erst Karten abgeben.")
		return

	GameState.play_error_sfx()
	GameState.toast_message.emit("Lege fertige Karten ein zum Holo-Veredeln!")


func _process(delta: float) -> void:
	super._process(delta)
	var can_run := visible and is_automated() and input_buffer.size() > 0 and output_buffer.size() < get_output_buffer_cap(24)
	set_intern_working(has_intern() and can_run)
	if not can_run:
		return
	_auto_timer += delta * GameState.get_machine_speed_mult() * get_automation_speed_mult()
	if _auto_timer >= 1.1:
		_auto_timer = 0.0
		var item: Dictionary = input_buffer.pop_front()
		var mult := 1.85 if GameState.booster_foil else 1.60
		item["quality"] = minf(2.6 + get_intern_quality_bonus(), maxf(1.5, float(item.get("quality", 1.0)) * mult + get_intern_quality_bonus()))
		output_buffer.append(item)
		GameState.mark_binder(int(item.get("card_id", GameState.active_card_id)), "holo")
		GameState.record_holo_stamped(1)
		pulse_feedback(Color(0.85, 0.45, 1.0))
		_sync_stacks()
		_update_status_label()


func _update_status_label() -> void:
	if _status_label != null:
		_status_label.visible = false


func conveyor_can_accept() -> bool:
	return visible and input_buffer.size() < 16


func conveyor_can_accept_item(data: Dictionary) -> bool:
	return conveyor_can_accept() and int(data.get("item_type", GameState.ItemType.FINISHED_CARD)) == GameState.ItemType.FINISHED_CARD


func conveyor_receive_item(data: Dictionary) -> void:
	input_buffer.append({
		"quality": float(data.get("quality", 1.0)),
		"card_id": int(data.get("card_id", GameState.active_card_id)),
	})
	_sync_stacks()
	_update_status_label()


func conveyor_try_take() -> Dictionary:
	if output_buffer.size() > 0:
		var item: Dictionary = output_buffer.pop_front()
		_sync_stacks()
		_update_status_label()
		return {"ok": true, "quality": float(item["quality"]), "card_id": int(item["card_id"]), "item_type": GameState.ItemType.FINISHED_CARD}
	return {"ok": false}
