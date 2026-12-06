extends "res://scripts/station_base.gd"

@onready var auto_machine_mesh: Node3D = get_node_or_null("AutoMachine")
@onready var status_label: Label3D = get_node_or_null("StatusLabel")

var common_buffer: Array[Dictionary] = []
var rare_buffer: Array[Dictionary] = []
var output_buffer: Array[Dictionary] = []
var _auto_timer: float = 0.0
var _hud: Node = null

var _common_stack_meshes: Array[MeshInstance3D] = []
var _rare_stack_meshes: Array[MeshInstance3D] = []
var _output_stack_meshes: Array[MeshInstance3D] = []


func _ready() -> void:
	super._ready()
	station_name = "Booster-Tisch"
	var model := apply_glb_model("res://assets/models/booster_table.glb", -0.425, ["TableTop"])
	if auto_machine_mesh != null:
		attach_glb_part(model, "AutoMachinePart", auto_machine_mesh.get_node_or_null("Body") as MeshInstance3D, true)
	GameState.upgrade_purchased.connect(_on_upgrade)
	set_table_unlocked(false, false)
	_build_table_stacks()
	_sync_auto_visual()
	configure_status_label(status_label)
	_update_status_label()


func set_hud(hud_node: Node) -> void:
	_hud = hud_node


func _build_table_stacks() -> void:
	var card_box := BoxMesh.new()
	card_box.size = GameState.SIZE_CARD
	for i in range(8):
		var m := MeshInstance3D.new()
		m.mesh = card_box
		m.position = Vector3(-0.48, 0.435 + float(i) * 0.011, 0.22)
		m.visible = false
		add_child(m)
		_common_stack_meshes.append(m)

	for i in range(6):
		var m := MeshInstance3D.new()
		m.mesh = card_box
		m.position = Vector3(-0.48, 0.435 + float(i) * 0.012, -0.18)
		m.visible = false
		add_child(m)
		_rare_stack_meshes.append(m)

	# Visual gold rim marker under the Holo/Rare slot
	var rim := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(0.16, 0.008, 0.21)
	rim.mesh = rm
	rim.position = Vector3(-0.48, 0.427, -0.18)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.95, 0.78, 0.18)
	rmat.emission_enabled = true
	rmat.emission = Color(0.35, 0.26, 0.04)
	rim.material_override = rmat
	add_child(rim)

	var pack_box := BoxMesh.new()
	pack_box.size = GameState.SIZE_BOOSTER
	for i in range(6):
		var m := MeshInstance3D.new()
		m.mesh = pack_box
		m.position = Vector3(0.46, 0.44 + float(i) * 0.024, 0.0)
		m.rotation_degrees.y = (i % 3 - 1) * 5.0
		m.visible = false
		add_child(m)
		_output_stack_meshes.append(m)


func _sync_stacks() -> void:
	for i in range(_common_stack_meshes.size()):
		var m := _common_stack_meshes[i]
		m.visible = i < common_buffer.size()
		if m.visible:
			GameState.apply_printed_top(m, GameState.get_card_texture_for(int(common_buffer[i].get("card_id", GameState.active_card_id))))
	for i in range(_rare_stack_meshes.size()):
		var m := _rare_stack_meshes[i]
		m.visible = i < rare_buffer.size()
		if m.visible:
			GameState.apply_printed_top(m, GameState.get_card_texture_for(int(rare_buffer[i].get("card_id", GameState.active_card_id))))
	for i in range(_output_stack_meshes.size()):
		var m := _output_stack_meshes[i]
		m.visible = i < output_buffer.size()
		if m.visible:
			GameState.apply_printed_top(m, GameState.booster_texture, Color(0.16, 0.20, 0.36))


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


func _can_pack_now() -> bool:
	return common_buffer.size() >= 4 and rare_buffer.size() >= 1


func _count_unique_in_next_five() -> int:
	var u := {}
	for i in range(mini(4, common_buffer.size())):
		u[int(common_buffer[i].get("card_id", 1))] = true
	if rare_buffer.size() > 0:
		u[int(rare_buffer[0].get("card_id", 1))] = true
	return u.size()


func get_prompt() -> String:
	if GameState.held_type == GameState.ItemType.FINISHED_CARD and GameState.held_count > 0:
		return "[E / Klick] Karten einlegen (Common %d/4 | Holo/Rare %d/1)" % [common_buffer.size(), rare_buffer.size()]
	if not is_automated() and _can_pack_now():
		return "[E / Klick] Booster versiegeln (4C + 1H/R | %d/5 Motive)" % _count_unique_in_next_five()
	if output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.BOOSTER_PACK, 1):
		return "[E / Klick] Booster-Pack nehmen (%d bereit)" % output_buffer.size()
	return "Booster-Tisch (C: %d/4 | H/R: %d/1 | Packs: %d)" % [common_buffer.size(), rare_buffer.size(), output_buffer.size()]


func get_secondary_prompt() -> String:
	var can_work := (not is_automated() and _can_pack_now()) or (GameState.held_type == GameState.ItemType.FINISHED_CARD and GameState.held_count > 0)
	if can_work and output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.BOOSTER_PACK, 1):
		return "[Q] Booster nehmen (%d)" % output_buffer.size()
	return ""


func on_interact_secondary(_player_ref) -> void:
	if output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.BOOSTER_PACK, 1):
		var taken := 0
		while output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.BOOSTER_PACK, 1):
			var p: Dictionary = output_buffer.pop_front()
			GameState.add_held(GameState.ItemType.BOOSTER_PACK, 1, 1.0, -1, float(p.get("booster_value", 25.0)), {}, [], p.get("pack_cards", []))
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
			var added_c := 0
			var added_r := 0
			for i in range(count):
				var cid := int(ids[i]) if i < ids.size() else GameState.active_card_id
				var q := float(qs[i]) if i < qs.size() else float(res.quality)
				var entry := {"card_id": cid, "quality": q}
				if GameState.is_card_holo_or_rare(cid, q):
					rare_buffer.append(entry)
					added_r += 1
				else:
					common_buffer.append(entry)
					added_c += 1
			GameState.play_pickup_sfx()
			pulse_feedback(Color(0.35, 0.85, 1.0))
			GameState.action_feedback.emit("+%d Common, +%d Holo/Rare eingelegt" % [added_c, added_r], Color(0.45, 0.90, 1.0), true)
			_sync_stacks()
			_update_status_label()
		return

	if not is_automated() and _can_pack_now():
		var pack := _pack_five_cards()
		GameState.play_success_sfx()
		pulse_feedback(Color(0.98, 0.78, 0.22))
		GameState.action_feedback.emit("Booster-Pack versiegelt! (%d/5 versch. Motive -> %.1f €)" % [int(pack["unique"]), float(pack["booster_value"])], Color(0.98, 0.82, 0.25), true)
		return

	if output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.BOOSTER_PACK, 1):
		var taken := 0
		while output_buffer.size() > 0 and GameState.can_pickup(GameState.ItemType.BOOSTER_PACK, 1):
			var p: Dictionary = output_buffer.pop_front()
			GameState.add_held(GameState.ItemType.BOOSTER_PACK, 1, 1.0, -1, float(p.get("booster_value", 25.0)), {}, [], p.get("pack_cards", []))
			taken += 1
		if taken > 0:
			GameState.play_pickup_sfx()
			pulse_feedback(Color(0.3, 1.0, 0.5))
			_sync_stacks()
			_update_status_label()
		return

	GameState.play_error_sfx()
	GameState.toast_message.emit("Benötigt 4 Common (%d/4) + 1 Holo/Rare (%d/1)!" % [common_buffer.size(), rare_buffer.size()])


func _pack_five_cards() -> Dictionary:
	var ids: Array[int] = []
	var qs: Array[float] = []
	var pack_cards: Array[Dictionary] = []
	var unique := {}
	for i in range(4):
		var item: Dictionary = common_buffer.pop_front()
		var cid := int(item.get("card_id", 1))
		var q := float(item.get("quality", 1.0))
		ids.append(cid)
		qs.append(q)
		unique[cid] = true
		pack_cards.append({
			"card_id": cid,
			"quality": q,
			"variant": GameState.resolve_card_variant(cid, q, false),
		})
	var r_item: Dictionary = rare_buffer.pop_front()
	var r_cid := int(r_item.get("card_id", 1))
	var r_q := float(r_item.get("quality", 1.5))
	ids.append(r_cid)
	qs.append(r_q)
	unique[r_cid] = true
	pack_cards.append({
		"card_id": r_cid,
		"quality": r_q,
		"variant": GameState.resolve_card_variant(r_cid, r_q, true),
	})
	var val := GameState.get_booster_sell_value(ids, qs)
	var pack := {"booster_value": val, "unique": unique.size(), "pack_cards": pack_cards}
	output_buffer.append(pack)
	_sync_stacks()
	_update_status_label()
	GameState.state_changed.emit()
	return pack


func _process(delta: float) -> void:
	super._process(delta)
	var can_run := is_automated() and _can_pack_now() and output_buffer.size() < get_output_buffer_cap(16)
	set_intern_working(has_intern() and can_run)
	if can_run:
		_auto_timer += delta * GameState.get_machine_speed_mult() * get_automation_speed_mult()
		if _auto_timer >= 1.5:
			_auto_timer = 0.0
			_pack_five_cards()
			GameState.play_step_complete_sfx()


func _update_status_label() -> void:
	if status_label != null:
		status_label.visible = false


func conveyor_can_accept() -> bool:
	return common_buffer.size() < 20 or rare_buffer.size() < 10


func conveyor_can_accept_item(data: Dictionary) -> bool:
	if int(data.get("item_type", GameState.ItemType.FINISHED_CARD)) != GameState.ItemType.FINISHED_CARD:
		return false
	var cid := int(data.get("card_id", GameState.active_card_id))
	var q := float(data.get("quality", 1.0))
	if GameState.is_card_holo_or_rare(cid, q):
		return rare_buffer.size() < 10
	return common_buffer.size() < 20


func conveyor_receive_item(data: Dictionary) -> void:
	var cid := int(data.get("card_id", GameState.active_card_id))
	var q := float(data.get("quality", 1.0))
	var entry := {"quality": q, "card_id": cid}
	if GameState.is_card_holo_or_rare(cid, q):
		rare_buffer.append(entry)
	else:
		common_buffer.append(entry)
	_sync_stacks()
	_update_status_label()
	GameState.state_changed.emit()


func conveyor_receive(quality: float) -> void:
	conveyor_receive_item({"quality": quality, "card_id": GameState.active_card_id})


func conveyor_try_take() -> Dictionary:
	if output_buffer.is_empty():
		return {"ok": false}
	var pack: Dictionary = output_buffer.pop_front()
	_sync_stacks()
	_update_status_label()
	GameState.state_changed.emit()
	return {
		"ok": true,
		"quality": 1.0,
		"item_type": GameState.ItemType.BOOSTER_PACK,
		"booster_value": float(pack.get("booster_value", 25.0)),
		"pack_cards": pack.get("pack_cards", []),
	}
