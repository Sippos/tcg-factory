extends "res://scripts/station_base.gd"

const MAX_CAPACITY := 8

var items: Array[Dictionary] = []
var _status_label: Label3D = null
var _item_meshes: Array[MeshInstance3D] = []


func _ready() -> void:
	station_name = "Fließband-Splitter"
	_build_visuals()
	super._ready()
	_refresh_visuals()


func _build_visuals() -> void:
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.76, 0.50, 0.64)
	col.shape = box
	col.position = Vector3(0.0, -0.17, 0.0)
	add_child(col)

	var frame_mat := StandardMaterial3D.new()
	frame_mat.albedo_color = Color(0.20, 0.24, 0.30)
	frame_mat.metallic = 0.55
	frame_mat.roughness = 0.45

	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.12, 0.56, 0.68)
	body_mat.metallic = 0.25
	body_mat.roughness = 0.45

	var arrow_mat := StandardMaterial3D.new()
	arrow_mat.albedo_color = Color(0.32, 0.94, 0.98)
	arrow_mat.emission_enabled = true
	arrow_mat.emission = Color(0.15, 0.58, 0.65)

	var base := MeshInstance3D.new()
	base.name = "TableTop"
	var base_mesh := BoxMesh.new()
	base_mesh.size = Vector3(0.72, 0.06, 0.60)
	base.mesh = base_mesh
	base.position = Vector3(0.0, -0.39, 0.0)
	base.set_surface_override_material(0, frame_mat)
	add_child(base)

	var housing := MeshInstance3D.new()
	var h_mesh := BoxMesh.new()
	h_mesh.size = Vector3(0.64, 0.26, 0.52)
	housing.mesh = h_mesh
	housing.position = Vector3(0.0, -0.23, 0.0)
	housing.set_surface_override_material(0, body_mat)
	add_child(housing)

	# 1 input chute + 2 diverging output indicators
	var in_bar := MeshInstance3D.new()
	var in_mesh := BoxMesh.new()
	in_mesh.size = Vector3(0.16, 0.03, 0.16)
	in_bar.mesh = in_mesh
	in_bar.position = Vector3(0.0, -0.09, -0.14)
	in_bar.set_surface_override_material(0, arrow_mat)
	add_child(in_bar)

	for sx in [-0.15, 0.15]:
		var out_bar := MeshInstance3D.new()
		var out_mesh := BoxMesh.new()
		out_mesh.size = Vector3(0.13, 0.03, 0.18)
		out_bar.mesh = out_mesh
		out_bar.position = Vector3(sx, -0.09, 0.14)
		out_bar.rotation_degrees = Vector3(0.0, 22.0 if sx < 0.0 else -22.0, 0.0)
		out_bar.set_surface_override_material(0, arrow_mat)
		add_child(out_bar)

	for i in range(4):
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = GameState.SIZE_CARD
		m.mesh = bm
		m.position = Vector3(-0.14 + float(i % 2) * 0.28, -0.06 + float(i / 2) * 0.025, 0.0)
		m.visible = false
		add_child(m)
		_item_meshes.append(m)

	_status_label = Label3D.new()
	_status_label.position = Vector3(0.0, 0.26, 0.0)
	add_child(_status_label)
	configure_status_label(_status_label)


func _refresh_visuals() -> void:
	for i in range(_item_meshes.size()):
		var m := _item_meshes[i]
		m.visible = i < items.size()
		if m.visible:
			var it: Dictionary = items[i]
			var t := int(it.get("item_type", GameState.ItemType.FINISHED_CARD))
			var cid := int(it.get("card_id", GameState.active_card_id))
			var bm := m.mesh as BoxMesh
			if bm != null:
				bm.size = GameState.get_item_size(t)
			GameState.apply_printed_top(m, GameState.get_item_texture(t, cid, 0))
	if _status_label != null:
		_status_label.text = "SPLITTER\n%d / %d" % [items.size(), MAX_CAPACITY]
		_status_label.modulate = Color(0.45, 0.95, 1.0) if items.size() < MAX_CAPACITY else Color(1.0, 0.55, 0.30)


func conveyor_can_accept() -> bool:
	return visible and items.size() < MAX_CAPACITY


func conveyor_can_accept_item(_data: Dictionary) -> bool:
	return conveyor_can_accept()


func conveyor_receive_item(data: Dictionary) -> void:
	if not conveyor_can_accept():
		return
	items.append({
		"item_type": int(data.get("item_type", GameState.ItemType.FINISHED_CARD)),
		"quality": float(data.get("quality", 1.0)),
		"card_id": int(data.get("card_id", GameState.active_card_id)),
		"card_ids": data.get("card_ids", []),
		"booster_value": float(data.get("booster_value", 0.0)),
		"pack_cards": data.get("pack_cards", []),
		"cut_info": data.get("cut_info", {}),
	})
	_refresh_visuals()


func conveyor_try_take() -> Dictionary:
	if not visible or items.is_empty():
		return {"ok": false}
	var it: Dictionary = items.pop_front()
	_refresh_visuals()
	return {
		"ok": true,
		"item_type": int(it.get("item_type", GameState.ItemType.FINISHED_CARD)),
		"quality": float(it.get("quality", 1.0)),
		"card_id": int(it.get("card_id", GameState.active_card_id)),
		"card_ids": it.get("card_ids", []),
		"booster_value": float(it.get("booster_value", 0.0)),
		"pack_cards": it.get("pack_cards", []),
		"cut_info": it.get("cut_info", {}),
	}


func get_interact_prompt() -> String:
	return "Splitter (%d/%d) — Verbinde Fließbänder (1 rein, 2+ raus)" % [items.size(), MAX_CAPACITY]
