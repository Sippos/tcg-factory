extends "res://scripts/station_base.gd"


const PAPER_RACK_GLB := "res://assets/models/paper_rack.glb"


func _ready() -> void:
	super._ready()
	station_name = "Rohstoff-Regal"
	apply_glb_model(PAPER_RACK_GLB, -0.425, ["TableTop"])
	var stack_mesh := get_node_or_null("PaperStack") as MeshInstance3D
	if stack_mesh != null:
		var box := BoxMesh.new()
		box.size = Vector3(GameState.SIZE_SHEET.x, 0.14, GameState.SIZE_SHEET.z)
		stack_mesh.mesh = box
		stack_mesh.position = Vector3(0.0, 0.485, 0.0)
		GameState.apply_printed_top(stack_mesh, GameState.raw_sheet_texture, Color(0.94, 0.90, 0.82))
	_sync_stack_scale()
	GameState.upgrade_purchased.connect(_on_upgrade)
	GameState.prestige_triggered.connect(_sync_stack_scale)


func _on_upgrade(id: String) -> void:
	if id == "sheet_size":
		_sync_stack_scale()


func _sync_stack_scale() -> void:
	var stack_mesh := get_node_or_null("PaperStack") as MeshInstance3D
	if stack_mesh != null:
		var s := GameState.get_sheet_visual_scale()
		stack_mesh.scale = Vector3(s, 1.0, s)


func get_prompt() -> String:
	var max_c := GameState.get_max_carry(GameState.ItemType.RAW_SHEET)
	if GameState.can_pickup(GameState.ItemType.RAW_SHEET, 1):
		var cur := GameState.held_count if GameState.held_type == GameState.ItemType.RAW_SHEET else 0
		return "[E / Klick] Rohbogen nehmen (%d/%d)" % [cur, max_c]
	return "Hände voll (%s)" % GameState.ITEM_NAMES[GameState.held_type]


func on_interact(_player_ref) -> void:
	if GameState.add_held(GameState.ItemType.RAW_SHEET, 1, 1.0):
		GameState.play_pickup_sfx()
		pulse_feedback(Color(0.3, 1.0, 0.5))
		if GameState.has_print_table:
			GameState.action_feedback.emit("Rohbogen genommen -> Zum Drucktisch!", Color(0.35, 0.95, 0.55), true)
		else:
			GameState.action_feedback.emit("Rohbogen genommen -> [F] Von Hand bemalen!", Color(0.35, 0.95, 0.55), true)
	else:
		GameState.play_error_sfx()
		pulse_feedback(Color(1.0, 0.35, 0.3))
		GameState.toast_message.emit("Hände voll! Verarbeite erst: %s" % GameState.ITEM_NAMES[GameState.held_type])


func conveyor_try_take() -> Dictionary:
	return {"ok": true, "quality": 1.0}
