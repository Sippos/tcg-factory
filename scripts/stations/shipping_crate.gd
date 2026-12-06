extends "res://scripts/station_base.gd"

const SHIPPING_CRATE_GLB := "res://assets/models/shipping_crate.glb"

@onready var count_label: Label3D = get_node_or_null("CountLabel")


func _ready() -> void:
	super._ready()
	station_name = "Versandkiste"
	apply_glb_model(SHIPPING_CRATE_GLB, -0.425, ["TableTop"])
	configure_status_label(count_label)
	GameState.state_changed.connect(_update_label)
	_update_label()


func get_prompt() -> String:
	if GameState.held_type == GameState.ItemType.BOOSTER_PACK and GameState.held_count > 0:
		return "[E / Klick] %d Booster auf Laderampe stapeln (LKW: %d warten)" % [GameState.held_count, GameState.dock_booster_queue.size()]
	if GameState.held_type == GameState.ItemType.FINISHED_CARD and GameState.held_count > 0:
		var est := 0.0
		for i in range(GameState.held_count):
			var cid := int(GameState.held_card_ids[i]) if i < GameState.held_card_ids.size() else GameState.active_card_id
			var q := float(GameState.held_qualities[i]) if i < GameState.held_qualities.size() else GameState.held_quality
			est += GameState.get_card_sell_value(q, cid)
		return "[E / Klick] %d Karten verkaufen (+%.1f €)" % [GameState.held_count, snappedf(est, 0.1)]
	if GameState.dock_booster_queue.size() > 0:
		return "Versandkiste (LKW-Rampe: %d Booster warten)" % GameState.dock_booster_queue.size()
	return "Versandkiste (Karten verkaufen / Booster -> LKW)"


func on_interact(_player_ref) -> void:
	if GameState.held_type == GameState.ItemType.BOOSTER_PACK and GameState.held_count > 0:
		var count := GameState.held_count
		var res := GameState.consume_held(GameState.ItemType.BOOSTER_PACK, count)
		if res.ok:
			var bvals: Array = res.get("booster_values", [])
			for i in range(count):
				var v := float(bvals[i]) if i < bvals.size() else 25.0
				GameState.queue_booster_for_truck(v)
			GameState.play_pickup_sfx()
			pulse_feedback(Color(0.35, 0.85, 1.0))
			GameState.action_feedback.emit("%d Booster auf Laderampe gestapelt! (LKW: %d)" % [count, GameState.dock_booster_queue.size()], Color(0.45, 0.90, 1.0), true)
		return

	if GameState.held_type == GameState.ItemType.FINISHED_CARD and GameState.held_count > 0:
		var count := GameState.held_count
		var res := GameState.consume_held(GameState.ItemType.FINISHED_CARD, count)
		if res.ok:
			var ids: Array = res.get("card_ids", [])
			var qs: Array = res.get("qualities", [])
			var earned := GameState.sell_cards_batch(ids, qs, global_position + Vector3(0, 1.2, 0))
			pulse_feedback(Color(1.0, 0.85, 0.25))
			GameState.action_feedback.emit("+%.1f € (%d Karten verkauft!)" % [earned, count], Color(1.0, 0.88, 0.3), true)
		return

	GameState.play_error_sfx()
	pulse_feedback(Color(1.0, 0.35, 0.3))
	GameState.toast_message.emit("Du brauchst fertige Karten oder Booster-Packs zum Verkaufen!")


func _update_label() -> void:
	if count_label != null:
		count_label.visible = false


func conveyor_can_accept() -> bool:
	return true


func conveyor_can_accept_item(data: Dictionary) -> bool:
	var it := int(data.get("item_type", GameState.ItemType.FINISHED_CARD))
	return it == GameState.ItemType.FINISHED_CARD or it == GameState.ItemType.BOOSTER_PACK


func conveyor_receive_item(data: Dictionary) -> void:
	var it := int(data.get("item_type", GameState.ItemType.FINISHED_CARD))
	if it == GameState.ItemType.BOOSTER_PACK:
		var bval := float(data.get("booster_value", 25.0))
		GameState.queue_booster_for_truck(bval)
		pulse_feedback(Color(0.35, 0.85, 1.0))
	else:
		var cid := int(data.get("card_id", GameState.active_card_id))
		var q := float(data.get("quality", 1.0))
		GameState.sell_cards(1, q, global_position + Vector3(0, 1.2, 0), cid)
		pulse_feedback(Color(1.0, 0.85, 0.25))


func conveyor_receive(quality: float) -> void:
	conveyor_receive_item({"quality": quality, "card_id": GameState.active_card_id, "item_type": GameState.ItemType.FINISHED_CARD})
