extends "res://scripts/station_base.gd"

const MAX_CAPACITY := 18

var items: Array[Dictionary] = []
var _stack_meshes: Array[MeshInstance3D] = []
var _status_label: Label3D = null


func _ready() -> void:
	station_name = "Auffangkorb"
	_build_visuals()
	super._ready()
	var model := apply_glb_model("res://assets/models/basket.glb", -0.40, ["TableTop"])
	if model != null:
		for ch in get_children():
			if ch is MeshInstance3D and ch.name.begins_with("Graybox"):
				ch.visible = false
	_sync_visuals()


func _build_visuals() -> void:
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.72, 0.48, 0.58)
	col.shape = box
	col.position = Vector3(0.0, -0.18, 0.0)
	add_child(col)

	var metal_mat := StandardMaterial3D.new()
	metal_mat.albedo_color = Color(0.24, 0.28, 0.34)
	metal_mat.metallic = 0.45
	metal_mat.roughness = 0.5

	var crate_mat := StandardMaterial3D.new()
	crate_mat.albedo_color = Color(0.18, 0.48, 0.78)
	crate_mat.roughness = 0.55

	# Base plate (also acts as TableTop for StationBase highlight)
	var base := MeshInstance3D.new()
	base.name = "TableTop"
	var base_mesh := BoxMesh.new()
	base_mesh.size = Vector3(0.68, 0.04, 0.54)
	base.mesh = base_mesh
	base.position = Vector3(0.0, -0.38, 0.0)
	base.set_surface_override_material(0, crate_mat)
	add_child(base)

	# 4 corner posts
	for sx in [-0.31, 0.31]:
		for sz in [-0.24, 0.24]:
			var post := MeshInstance3D.new()
			post.name = "GrayboxPost"
			var pm := BoxMesh.new()
			pm.size = Vector3(0.045, 0.36, 0.045)
			post.mesh = pm
			post.position = Vector3(sx, -0.20, sz)
			post.set_surface_override_material(0, metal_mat)
			add_child(post)

	# Upper rim rails
	for sz in [-0.24, 0.24]:
		var rail_x := MeshInstance3D.new()
		rail_x.name = "GrayboxRailX"
		var rm := BoxMesh.new()
		rm.size = Vector3(0.68, 0.045, 0.04)
		rail_x.mesh = rm
		rail_x.position = Vector3(0.0, -0.02, sz)
		rail_x.set_surface_override_material(0, crate_mat)
		add_child(rail_x)
	for sx in [-0.31, 0.31]:
		var rail_z := MeshInstance3D.new()
		rail_z.name = "GrayboxRailZ"
		var rm2 := BoxMesh.new()
		rm2.size = Vector3(0.04, 0.045, 0.52)
		rail_z.mesh = rm2
		rail_z.position = Vector3(sx, -0.02, 0.0)
		rail_z.set_surface_override_material(0, crate_mat)
		add_child(rail_z)

	# Lower side slats
	for sz in [-0.25, 0.25]:
		var slat := MeshInstance3D.new()
		slat.name = "GrayboxSlat"
		var sm := BoxMesh.new()
		sm.size = Vector3(0.62, 0.14, 0.025)
		slat.mesh = sm
		slat.position = Vector3(0.0, -0.24, sz)
		slat.set_surface_override_material(0, crate_mat)
		add_child(slat)

	# Visible stacked items inside the basket
	for i in range(12):
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = GameState.SIZE_CARD
		m.mesh = bm
		var col_idx := i % 2
		var row_idx := i / 2
		m.position = Vector3(-0.12 + float(col_idx) * 0.24, -0.34 + float(row_idx) * 0.032, 0.0)
		m.rotation_degrees = Vector3(0.0, randf_range(-8.0, 8.0), 0.0)
		m.visible = false
		add_child(m)
		_stack_meshes.append(m)

	_status_label = Label3D.new()
	_status_label.position = Vector3(0.0, 0.24, 0.0)
	add_child(_status_label)
	configure_status_label(_status_label)


func _sync_visuals() -> void:
	var vis_start := maxi(0, items.size() - _stack_meshes.size())
	for i in range(_stack_meshes.size()):
		var m := _stack_meshes[i]
		var idx := vis_start + i
		m.visible = idx < items.size()
		if m.visible:
			var it: Dictionary = items[idx]
			var t := int(it.get("item_type", GameState.ItemType.FINISHED_CARD))
			var cid := int(it.get("card_id", GameState.active_card_id))
			var q := float(it.get("quality", 1.0))
			var cinfo: Dictionary = it.get("cut_info", {})
			if m.mesh is BoxMesh:
				var sz := GameState.get_item_size(t)
				(m.mesh as BoxMesh).size = Vector3(minf(sz.x, 0.24), sz.y, minf(sz.z, 0.34))
			GameState.apply_printed_top(m, GameState.get_item_texture(t, cid, i % 2, q, cinfo))
	set_status_alert(_status_label, items.size() >= MAX_CAPACITY, "⚠ KORB VOLL", Color(1.0, 0.32, 0.28))


func try_catch_item(item_type: int, quality: float, card_id: int, cut_info: Dictionary = {}) -> bool:
	if not visible or items.size() >= MAX_CAPACITY:
		return false
	items.append({
		"item_type": item_type,
		"quality": quality,
		"card_id": card_id,
		"cut_info": cut_info,
	})
	_sync_visuals()
	pulse_feedback(Color(0.35, 0.78, 1.0))
	GameState.state_changed.emit()
	return true


func get_prompt() -> String:
	if items.is_empty():
		return "Auffangkorb (0/%d) — fängt Überlauf auf" % MAX_CAPACITY
	return "[E / Klick] Aus Korb nehmen (%d/%d bereit)" % [items.size(), MAX_CAPACITY]


func on_interact(_player_ref) -> void:
	if items.is_empty():
		GameState.toast_message.emit("Auffangkorb ist leer.")
		return

	var target_type := GameState.held_type
	if target_type == GameState.ItemType.NONE:
		target_type = int(items.back().get("item_type", GameState.ItemType.FINISHED_CARD))

	if not GameState.can_pickup(target_type, 1):
		GameState.play_error_sfx()
		GameState.toast_message.emit("Hände voll oder falscher Item-Typ!")
		return

	var picked := 0
	var i := items.size() - 1
	while i >= 0 and GameState.can_pickup(target_type, 1):
		if int(items[i].get("item_type", -1)) == target_type:
			var it: Dictionary = items[i]
			items.remove_at(i)
			GameState.add_held(
				target_type,
				1,
				float(it.get("quality", 1.0)),
				int(it.get("card_id", GameState.active_card_id)),
				0.0,
				it.get("cut_info", {})
			)
			picked += 1
		i -= 1

	if picked > 0:
		GameState.play_pickup_sfx()
		pulse_feedback(Color(0.35, 1.0, 0.55))
		GameState.toast_message.emit("%d× aus Auffangkorb genommen." % picked)
		_sync_visuals()
		GameState.state_changed.emit()
	else:
		GameState.play_error_sfx()
		GameState.toast_message.emit("Keine passenden Items für deine aktuelle Hand!")
