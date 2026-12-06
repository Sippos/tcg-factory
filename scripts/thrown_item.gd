extends Node3D

const FloorItemScript = preload("res://scripts/floor_item.gd")

var item_type: int = GameState.ItemType.FINISHED_CARD
var quality: float = 1.0
var card_id: int = 1
var card_slots: Array = []
var booster_value: float = 0.0
var pack_cards: Array = []
var cut_info: Dictionary = {}

var _vel: Vector3 = Vector3.ZERO
var _spin: Vector3 = Vector3.ZERO
var _mesh: MeshInstance3D = null
var _age: float = 0.0


func setup(p_type: int, p_quality: float, p_card_id: int, p_vel: Vector3, p_cut_info: Dictionary = {}, p_slots: Array = [], p_bval: float = 0.0, p_pack_cards: Array = []) -> void:
	item_type = p_type
	quality = p_quality
	card_id = p_card_id
	_vel = p_vel
	cut_info = p_cut_info.duplicate(true)
	card_slots = p_slots.duplicate()
	booster_value = p_bval
	pack_cards = p_pack_cards.duplicate(true)


func _ready() -> void:
	_mesh = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = GameState.get_item_size(item_type)
	_mesh.mesh = bm
	var tex: Texture2D
	if item_type == GameState.ItemType.UNCUT_SHEET and not card_slots.is_empty():
		tex = GameState.get_multi_sheet_texture(card_slots)
	elif item_type == GameState.ItemType.CARD_STRIP and not card_slots.is_empty():
		tex = GameState.get_multi_strip_texture(card_slots)
	else:
		tex = GameState.get_item_texture(item_type, card_id, 0, quality, cut_info)
	GameState.apply_printed_top(_mesh, tex)
	add_child(_mesh)
	_spin = Vector3(randf_range(-5.0, 5.0), randf_range(-7.0, 7.0), randf_range(-5.0, 5.0))


func _physics_process(delta: float) -> void:
	_age += delta
	_vel.y -= 14.5 * delta
	global_position += _vel * delta
	if _mesh != null:
		_mesh.rotation += _spin * delta

	var bounds := GameState.get_hall_bounds()
	var min_x := bounds.position.x + 0.25
	var max_x := bounds.position.x + bounds.size.x - 0.25
	var min_z := bounds.position.y + 0.25
	var max_z := bounds.position.y + bounds.size.y - 0.25
	if global_position.x < min_x:
		global_position.x = min_x
		_vel.x = absf(_vel.x) * 0.45
	elif global_position.x > max_x:
		global_position.x = max_x
		_vel.x = -absf(_vel.x) * 0.45
	if global_position.z < min_z:
		global_position.z = min_z
		_vel.z = absf(_vel.z) * 0.45
	elif global_position.z > max_z:
		global_position.z = max_z
		_vel.z = -absf(_vel.z) * 0.45

	if _age >= 0.08 and global_position.y <= 1.38 and GameState.world_node != null and GameState.world_node.has_method("get_all_placed_stations"):
		var pkt_data := {
			"item_type": item_type,
			"quality": quality,
			"card_id": card_id,
			"card_ids": card_slots.duplicate(),
			"booster_value": booster_value,
			"pack_cards": pack_cards.duplicate(true),
			"cut_info": cut_info.duplicate(true),
		}
		var stations: Array = GameState.world_node.get_all_placed_stations()
		for st_raw in stations:
			var st := st_raw as Node3D
			if st == null or not is_instance_valid(st) or not st.visible:
				continue
			var dx: float = global_position.x - st.global_position.x
			var dz: float = global_position.z - st.global_position.z
			if dx * dx + dz * dz <= 0.92 * 0.92:
				if "is_jammed" in st and st.is_jammed:
					continue
				var accepts := false
				if st.has_method("conveyor_can_accept_item"):
					accepts = bool(st.conveyor_can_accept_item(pkt_data))
				elif st.has_method("conveyor_can_accept"):
					accepts = bool(st.conveyor_can_accept())
				if accepts:
					if st.has_method("conveyor_receive_item"):
						st.conveyor_receive_item(pkt_data)
					elif st.has_method("conveyor_receive"):
						st.conveyor_receive(quality)
					if st.has_method("pulse_feedback"):
						st.pulse_feedback(Color(0.3, 1.0, 0.5))
					GameState.play_pickup_sfx()
					queue_free()
					return

	if global_position.y <= 0.12 or _age >= 4.0:
		_land_on_floor()


func _land_on_floor() -> void:
	if GameState.world_node != null:
		var root := GameState.world_node.get_node_or_null("FloorItems")
		if root != null and root.get_child_count() < 45:
			var fi := FloorItemScript.new()
			fi.setup(item_type, quality, card_id, cut_info, Vector3(_vel.x, 0.0, _vel.z) * 0.25, card_slots, booster_value, pack_cards)
			fi.position = Vector3(global_position.x, 0.18, global_position.z)
			root.add_child(fi)
	queue_free()
