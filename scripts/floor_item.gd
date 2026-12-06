extends RigidBody3D

var station_name: String = "Überlauf-Item"
var item_type: int = GameState.ItemType.FINISHED_CARD
var quality: float = 1.0
var card_id: int = 1
var cut_info: Dictionary = {}
var card_slots: Array = []
var booster_value: float = 0.0
var pack_cards: Array = []
var outward_dir: Vector3 = Vector3.ZERO
var _mesh: MeshInstance3D = null
var _is_hovered: bool = false


func setup(p_type: int, p_quality: float, p_card_id: int, p_cut_info: Dictionary = {}, p_outward_dir: Vector3 = Vector3.ZERO, p_slots: Array = [], p_bval: float = 0.0, p_pack_cards: Array = []) -> void:
	item_type = p_type
	quality = p_quality
	card_id = p_card_id
	cut_info = p_cut_info.duplicate()
	card_slots = p_slots.duplicate()
	booster_value = p_bval
	pack_cards = p_pack_cards.duplicate(true)
	outward_dir = p_outward_dir
	station_name = "Überlauf-Item"


func _ready() -> void:
	mass = 0.18
	collision_layer = 8
	collision_mask = 1 | 8
	continuous_cd = true
	can_sleep = true
	linear_damp = 1.6
	angular_damp = 3.2
	var pm := PhysicsMaterial.new()
	pm.friction = 0.88
	pm.bounce = 0.04
	physics_material_override = pm

	var sz := GameState.get_item_size(item_type)
	var col_h := maxf(0.016, sz.y * 2.5)
	var col := CollisionShape3D.new()
	var cs := BoxShape3D.new()
	cs.size = Vector3(sz.x, col_h, sz.z)
	col.shape = cs
	add_child(col)

	_mesh = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	_mesh.mesh = bm
	_mesh.position.y = -(col_h - sz.y) * 0.5 + 0.0015
	_mesh.name = "TableTop"
	var tex: Texture2D
	if item_type == GameState.ItemType.UNCUT_SHEET and not card_slots.is_empty():
		tex = GameState.get_multi_sheet_texture(card_slots)
	elif item_type == GameState.ItemType.CARD_STRIP and not card_slots.is_empty():
		tex = GameState.get_multi_strip_texture(card_slots)
	else:
		tex = GameState.get_item_texture(item_type, card_id, 0, quality, cut_info)
	GameState.apply_printed_top(_mesh, tex)
	add_child(_mesh)

	var dir := outward_dir
	if dir.length_squared() < 0.01:
		var ang := randf() * TAU
		dir = Vector3(cos(ang), 0.0, sin(ang))
	else:
		dir = Vector3(dir.x, 0.0, dir.z).normalized()
	apply_central_impulse(dir * randf_range(0.35, 0.68) + Vector3(0.0, randf_range(0.18, 0.36), 0.0))
	angular_velocity = Vector3(randf_range(-2.0, 2.0), randf_range(-2.4, 2.4), randf_range(-2.0, 2.0))


func set_hovered(hovered: bool) -> void:
	_is_hovered = hovered


func set_guided(_guided: bool) -> void:
	pass


func get_prompt() -> String:
	match item_type:
		GameState.ItemType.RAW_SHEET:
			return "[E / Klick] Rohbogen aufheben"
		GameState.ItemType.UNCUT_SHEET:
			return "[E / Klick] Druckbogen aufheben"
		GameState.ItemType.CARD_STRIP:
			return "[E / Klick] Streifen aufheben"
		GameState.ItemType.BOOSTER_PACK:
			return "[E / Klick] Booster aufheben"
		_:
			return "[E / Klick] Karte aufheben"


func interact(player_ref) -> void:
	on_interact(player_ref)


func on_interact(_player_ref) -> void:
	if GameState.can_pickup(item_type, 1):
		GameState.add_held(item_type, 1, quality, card_id, booster_value, cut_info, card_slots, pack_cards)
		GameState.play_pickup_sfx()
		queue_free()
	else:
		GameState.play_error_sfx()
		GameState.toast_message.emit("Hände voll oder falscher Item-Typ!")


func on_vacuumed() -> void:
	GameState.collect_vacuumed_item(item_type, quality, card_id, global_position, cut_info)
	queue_free()
