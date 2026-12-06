extends "res://scripts/station_base.gd"

var _stack_boxes: Array[MeshInstance3D] = []
var _truck_root: Node3D = null
var _door_mesh: MeshInstance3D = null
var _status_label: Label3D = null
var _last_queue_count: int = -1


func _ready() -> void:
	_build_dock_geometry()
	super._ready()
	station_name = "LKW-Laderampe"
	configure_status_label(_status_label)
	GameState.state_changed.connect(_sync_dock_visuals)
	GameState.truck_state_changed.connect(_on_truck_state_changed)
	_sync_dock_visuals()


func _build_dock_geometry() -> void:
	if get_node_or_null("CollisionShape3D") == null:
		var col := CollisionShape3D.new()
		col.name = "CollisionShape3D"
		var shape := BoxShape3D.new()
		shape.size = Vector3(1.4, 0.9, 2.4)
		col.shape = shape
		col.position = Vector3(0.0, 0.45, 0.0)
		add_child(col)

	var concrete_mat := StandardMaterial3D.new()
	concrete_mat.albedo_color = Color(0.36, 0.38, 0.42)
	concrete_mat.roughness = 0.85

	var platform := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(1.35, 0.24, 2.35)
	platform.mesh = pm
	platform.position = Vector3(0.0, 0.12, 0.0)
	platform.material_override = concrete_mat
	add_child(platform)

	# Safety yellow edge strip
	var stripe := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.08, 0.03, 2.36)
	stripe.mesh = sm
	stripe.position = Vector3(-0.64, 0.245, 0.0)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.95, 0.78, 0.14)
	stripe.material_override = smat
	add_child(stripe)

	# Warehouse roll-up gate frame on the east side
	var frame_mat := StandardMaterial3D.new()
	frame_mat.albedo_color = Color(0.20, 0.23, 0.28)
	for z_off in [-1.12, 1.12]:
		var post := MeshInstance3D.new()
		var pbm := BoxMesh.new()
		pbm.size = Vector3(0.18, 2.4, 0.16)
		post.mesh = pbm
		post.position = Vector3(0.66, 1.2, z_off)
		post.material_override = frame_mat
		add_child(post)

	var lintel := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.22, 0.22, 2.42)
	lintel.mesh = lm
	lintel.position = Vector3(0.66, 2.38, 0.0)
	lintel.material_override = frame_mat
	add_child(lintel)

	_door_mesh = MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(0.06, 2.05, 2.08)
	_door_mesh.mesh = dm
	_door_mesh.position = Vector3(0.66, 1.26, 0.0)
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.45, 0.49, 0.55)
	dmat.metallic = 0.35
	dmat.roughness = 0.55
	_door_mesh.material_override = dmat
	add_child(_door_mesh)

	# 36 stackable booster carton slots on the dock
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(0.32, 0.22, 0.34)
	var colors := [
		Color(0.22, 0.52, 0.86),
		Color(0.92, 0.68, 0.18),
		Color(0.76, 0.30, 0.46),
		Color(0.26, 0.72, 0.54),
	]
	for i in range(36):
		var b := MeshInstance3D.new()
		b.mesh = box_mesh
		var layer := int(i / 12)
		var slot := i % 12
		var col := slot % 2
		var row := int(slot / 2)
		b.position = Vector3(
			-0.22 + float(col) * 0.38,
			0.35 + float(layer) * 0.23,
			-0.88 + float(row) * 0.35
		)
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = colors[i % colors.size()]
		b.material_override = bmat
		b.visible = false
		add_child(b)
		_stack_boxes.append(b)

	# 3D Delivery Truck (LKW) outside the East gate
	_truck_root = Node3D.new()
	_truck_root.position = Vector3(6.8, 0.0, 0.0)
	_truck_root.visible = false
	add_child(_truck_root)

	var cargo_mat := StandardMaterial3D.new()
	cargo_mat.albedo_color = Color(0.92, 0.93, 0.95)
	cargo_mat.roughness = 0.5
	var cargo := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(2.8, 1.85, 1.85)
	cargo.mesh = cm
	cargo.position = Vector3(0.0, 1.25, 0.0)
	cargo.material_override = cargo_mat
	_truck_root.add_child(cargo)

	var stripe_t := MeshInstance3D.new()
	var stm := BoxMesh.new()
	stm.size = Vector3(2.82, 0.28, 1.87)
	stripe_t.mesh = stm
	stripe_t.position = Vector3(0.0, 1.32, 0.0)
	var stmat := StandardMaterial3D.new()
	stmat.albedo_color = Color(0.18, 0.52, 0.88)
	stripe_t.material_override = stmat
	_truck_root.add_child(stripe_t)

	var cab := MeshInstance3D.new()
	var cabm := BoxMesh.new()
	cabm.size = Vector3(1.15, 1.45, 1.75)
	cab.mesh = cabm
	cab.position = Vector3(2.02, 1.05, 0.0)
	cab.material_override = stmat
	_truck_root.add_child(cab)

	var tire_mat := StandardMaterial3D.new()
	tire_mat.albedo_color = Color(0.12, 0.13, 0.15)
	for wx in [-0.85, 0.75, 2.05]:
		for wz in [-0.82, 0.82]:
			var wheel := MeshInstance3D.new()
			var wm := CylinderMesh.new()
			wm.top_radius = 0.34
			wm.bottom_radius = 0.34
			wm.height = 0.24
			wheel.mesh = wm
			wheel.rotation_degrees.x = 90.0
			wheel.position = Vector3(wx, 0.34, wz)
			wheel.material_override = tire_mat
			_truck_root.add_child(wheel)

	_status_label = Label3D.new()
	_status_label.name = "StatusLabel"
	_status_label.position = Vector3(0.0, 1.6, 0.0)
	add_child(_status_label)


func _on_truck_state_changed(_phase: String, _count: int, _earned: float) -> void:
	_sync_dock_visuals()


func _sync_dock_visuals() -> void:
	var q_count := GameState.dock_booster_queue.size()
	if q_count != _last_queue_count:
		_last_queue_count = q_count
		for i in range(_stack_boxes.size()):
			_stack_boxes[i].visible = i < q_count


func _process(delta: float) -> void:
	super._process(delta)
	if _truck_root == null or _door_mesh == null:
		return
	var phase := GameState.truck_phase
	var target_x := 6.8
	var door_y := 1.26
	var show_truck := false
	if phase == "arriving":
		show_truck = true
		var t := 1.0 - clampf(GameState.truck_phase_timer / 1.8, 0.0, 1.0)
		target_x = lerpf(6.8, 2.15, t)
		door_y = lerpf(1.26, 2.25, t)
	elif phase == "loading":
		show_truck = true
		target_x = 2.15
		door_y = 2.25
	elif phase == "departing":
		show_truck = true
		var t := 1.0 - clampf(GameState.truck_phase_timer / 1.8, 0.0, 1.0)
		target_x = lerpf(2.15, 7.2, t)
		door_y = lerpf(2.25, 1.26, t)
	_truck_root.visible = show_truck
	_truck_root.position.x = lerpf(_truck_root.position.x, target_x, minf(1.0, delta * 8.0))
	_door_mesh.position.y = lerpf(_door_mesh.position.y, door_y, minf(1.0, delta * 8.0))


func get_prompt() -> String:
	if GameState.held_type == GameState.ItemType.BOOSTER_PACK and GameState.held_count > 0:
		return "[E / Klick] %d Booster auf Laderampe stapeln (%d warten)" % [GameState.held_count, GameState.dock_booster_queue.size()]
	if GameState.truck_phase != "idle":
		return "LKW lädt Booster ein..."
	if GameState.dock_booster_queue.size() > 0:
		var rem := maxi(1, int(ceil(GameState.TRUCK_INTERVAL - GameState.truck_timer)))
		var bonus_pct := int(round((GameState.get_truck_volume_bonus_mult() - 1.0) * 100.0))
		return "[E / Klick] LKW rufen (%d Booster | +%d%% Bonus | Auto in %ds)" % [GameState.dock_booster_queue.size(), bonus_pct, rem]
	return "LKW-Laderampe (Stapelt Booster-Packs für Mengenbonus)"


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
			GameState.action_feedback.emit("%d Booster auf Laderampe gestapelt!" % count, Color(0.45, 0.90, 1.0), true)
		return
	if GameState.dock_booster_queue.size() > 0 and GameState.truck_phase == "idle":
		if GameState.call_truck_now():
			GameState.play_step_complete_sfx()
			pulse_feedback(Color(1.0, 0.85, 0.25))
			GameState.toast_message.emit("LKW fährt an die Laderampe!")
		return
	GameState.play_error_sfx()
	GameState.toast_message.emit("Staple Booster-Packs hier (oder an der Versandkiste) für die LKW-Abholung!")


func conveyor_can_accept() -> bool:
	return true


func conveyor_can_accept_item(data: Dictionary) -> bool:
	var it := int(data.get("item_type", GameState.ItemType.BOOSTER_PACK))
	return it == GameState.ItemType.BOOSTER_PACK or it == GameState.ItemType.FINISHED_CARD


func conveyor_receive_item(data: Dictionary) -> void:
	var it := int(data.get("item_type", GameState.ItemType.BOOSTER_PACK))
	if it == GameState.ItemType.BOOSTER_PACK:
		GameState.queue_booster_for_truck(float(data.get("booster_value", 25.0)))
		pulse_feedback(Color(0.35, 0.85, 1.0))
	else:
		var cid := int(data.get("card_id", GameState.active_card_id))
		var q := float(data.get("quality", 1.0))
		GameState.sell_cards(1, q, global_position + Vector3(0, 1.2, 0), cid)
		pulse_feedback(Color(1.0, 0.85, 0.25))
