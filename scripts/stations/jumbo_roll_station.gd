extends "res://scripts/station_base.gd"

var _hud: Node = null
var _roll_cylinder: MeshInstance3D = null
var _paper_web: MeshInstance3D = null
var _status_label: Label3D = null
var _feeder_label: Label3D = null
var _base_roll_radius: float = 2.30
var _paper_mat: StandardMaterial3D = null
var _paper_edge_mat: StandardMaterial3D = null
var _drop_tween: Tween = null


func _ready() -> void:
	_build_station_geometry()
	super._ready()
	station_name = "Riesen-Papierrolle"
	if _guide_beacon != null:
		_guide_beacon.scale = Vector3(2.4, 2.4, 2.4)
		_guide_beacon.position = Vector3(0.0, 6.45, 0.0)
	set_table_unlocked(true, false)
	GameState.state_changed.connect(_update_status_label)
	GameState.jumbo_roll_completed.connect(_on_jumbo_roll_completed)
	_apply_tier_materials()
	_update_status_label()


func set_hud(hud_node: Node) -> void:
	_hud = hud_node


func get_conveyor_anchor(_towards_world: Vector3 = Vector3.ZERO) -> Vector3:
	return to_global(Vector3(0.0, 0.44, 2.65))


func _make_mat(col: Color, rough: float = 0.65, metal: float = 0.0, emit: Color = Color.BLACK, emit_energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emit_energy > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_energy
	return m


func _build_station_geometry() -> void:
	# Main monument collider (covers plinth + giant roll)
	var col := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if col == null:
		col = CollisionShape3D.new()
		col.name = "CollisionShape3D"
		add_child(col)
	var shape := BoxShape3D.new()
	shape.size = Vector3(4.9, 5.7, 4.7)
	col.shape = shape
	col.position = Vector3(0.0, 2.85, 0.0)

	# Front feeder chute collider so clicking/E on the dispenser works seamlessly
	if get_node_or_null("FeederCollision") == null:
		var fcol := CollisionShape3D.new()
		fcol.name = "FeederCollision"
		var fshape := BoxShape3D.new()
		fshape.size = Vector3(2.8, 1.25, 1.35)
		fcol.shape = fshape
		fcol.position = Vector3(0.0, 0.625, 2.35)
		add_child(fcol)

	var concrete_mat := _make_mat(Color(0.22, 0.24, 0.27), 0.9, 0.05)
	var hazard_mat := _make_mat(Color(0.88, 0.68, 0.12), 0.55, 0.1)
	var steel_mat := _make_mat(Color(0.24, 0.28, 0.34), 0.45, 0.72)
	var chrome_mat := _make_mat(Color(0.76, 0.80, 0.86), 0.25, 0.85)
	var core_mat := _make_mat(Color(0.46, 0.34, 0.22), 0.8, 0.05)
	var paper_mat := _make_mat(Color(0.96, 0.95, 0.90), 0.78, 0.0)
	var paper_edge_mat := _make_mat(Color(0.86, 0.84, 0.76), 0.85, 0.0)
	_paper_mat = paper_mat
	_paper_edge_mat = paper_edge_mat

	var visual_root := Node3D.new()
	visual_root.name = "GiantRollRig"
	add_child(visual_root)

	# Heavy concrete plinth
	var plinth := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(5.2, 0.36, 4.9)
	plinth.mesh = pm
	plinth.position = Vector3(0.0, 0.18, 0.0)
	plinth.material_override = concrete_mat
	visual_root.add_child(plinth)

	# Yellow industrial safety trim around plinth
	var trim := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(5.32, 0.08, 5.02)
	trim.mesh = tm
	trim.position = Vector3(0.0, 0.34, 0.0)
	trim.material_override = hazard_mat
	visual_root.add_child(trim)

	# Steel A-frame gantry pillars on left (-X) and right (+X)
	for side_x in [-2.28, 2.28]:
		for leg_z in [-1.15, 1.15]:
			var leg := MeshInstance3D.new()
			var lm := BoxMesh.new()
			lm.size = Vector3(0.32, 3.65, 0.38)
			leg.mesh = lm
			leg.position = Vector3(side_x, 2.05, leg_z * 0.55)
			leg.rotation.x = -leg_z * 0.26
			leg.material_override = steel_mat
			visual_root.add_child(leg)

		# Bearing block at axle height (y = 3.25)
		var bearing := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.46, 0.68, 0.72)
		bearing.mesh = bm
		bearing.position = Vector3(side_x, 3.25, 0.0)
		bearing.material_override = steel_mat
		visual_root.add_child(bearing)

	# Top gantry crossbeam above the roll
	var top_beam := MeshInstance3D.new()
	var tbm := BoxMesh.new()
	tbm.size = Vector3(5.0, 0.24, 0.32)
	top_beam.mesh = tbm
	top_beam.position = Vector3(0.0, 5.78, 0.0)
	top_beam.material_override = steel_mat
	visual_root.add_child(top_beam)

	for side_x in [-2.28, 2.28]:
		var riser := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(0.24, 2.45, 0.26)
		riser.mesh = rm
		riser.position = Vector3(side_x, 4.55, 0.0)
		riser.material_override = steel_mat
		visual_root.add_child(riser)

	# Massive central steel axle
	var axle := MeshInstance3D.new()
	var am := CylinderMesh.new()
	am.top_radius = 0.24
	am.bottom_radius = 0.24
	am.height = 5.1
	axle.mesh = am
	axle.position = Vector3(0.0, 3.25, 0.0)
	axle.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	axle.material_override = chrome_mat
	visual_root.add_child(axle)

	# Inner cardboard core (visible as roll shrinks)
	var core := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.46
	cm.bottom_radius = 0.46
	cm.height = 4.16
	core.mesh = cm
	core.position = Vector3(0.0, 3.25, 0.0)
	core.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	core.material_override = core_mat
	visual_root.add_child(core)

	# THE GIANT PAPER ROLL CYLINDER (4.6m diameter at full 1,000,000 m!)
	_roll_cylinder = MeshInstance3D.new()
	_roll_cylinder.name = "RollCylinderPart"
	var rmesh := CylinderMesh.new()
	rmesh.top_radius = _base_roll_radius
	rmesh.bottom_radius = _base_roll_radius
	rmesh.height = 4.08
	rmesh.radial_segments = 48
	_roll_cylinder.mesh = rmesh
	_roll_cylinder.position = Vector3(0.0, 3.25, 0.0)
	_roll_cylinder.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	_roll_cylinder.material_override = paper_mat
	visual_root.add_child(_roll_cylinder)
	_highlight_mesh = _roll_cylinder
	_base_emission_enabled = false
	_base_emission = Color.BLACK

	# Concentric ring bands on both ends of the roll for wound-paper detail
	for end_x in [-2.05, 2.05]:
		for ring_r in [0.95, 1.45, 1.95]:
			var ring := MeshInstance3D.new()
			var rring := TorusMesh.new()
			rring.inner_radius = ring_r - 0.025
			rring.outer_radius = ring_r + 0.025
			ring.mesh = rring
			ring.position = Vector3(0.0, end_x if end_x > 0 else -2.05, 0.0)
			ring.material_override = paper_edge_mat
			_roll_cylinder.add_child(ring)

	# Unspooling wide paper web from bottom-front of giant roll to feeder chute
	_paper_web = MeshInstance3D.new()
	var wm := BoxMesh.new()
	wm.size = Vector3(3.4, 0.03, 2.25)
	_paper_web.mesh = wm
	_paper_web.position = Vector3(0.0, 1.15, 1.55)
	_paper_web.rotation_degrees = Vector3(34.0, 0.0, 0.0)
	_paper_web.material_override = paper_mat
	visual_root.add_child(_paper_web)

	# Chrome guide roller
	var guide_roller := MeshInstance3D.new()
	var grm := CylinderMesh.new()
	grm.top_radius = 0.14
	grm.bottom_radius = 0.14
	grm.height = 3.8
	guide_roller.mesh = grm
	guide_roller.position = Vector3(0.0, 1.25, 1.95)
	guide_roller.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	guide_roller.material_override = chrome_mat
	visual_root.add_child(guide_roller)

	# Front Output Feeder Table / Conveyor Dock (y = 0.44 at z = 2.45)
	var feeder := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(2.8, 0.52, 1.2)
	feeder.mesh = fm
	feeder.position = Vector3(0.0, 0.26, 2.35)
	feeder.material_override = steel_mat
	visual_root.add_child(feeder)

	var feeder_sheet := MeshInstance3D.new()
	var fsm := BoxMesh.new()
	fsm.size = Vector3(2.4, 0.04, 0.95)
	feeder_sheet.mesh = fsm
	feeder_sheet.position = Vector3(0.0, 0.54, 2.35)
	feeder_sheet.material_override = paper_mat
	visual_root.add_child(feeder_sheet)

	# Giant overhead status label above the gantry
	if get_node_or_null("StatusLabel") == null:
		_status_label = Label3D.new()
		_status_label.name = "StatusLabel"
		_status_label.position = Vector3(0.0, 6.18, 0.0)
		add_child(_status_label)
	else:
		_status_label = get_node_or_null("StatusLabel") as Label3D
	if _status_label != null:
		_status_label.font_size = 36
		_status_label.pixel_size = 0.0055
		_status_label.outline_size = 6
		_status_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_status_label.visible = true

	# Eye-level feeder label
	_feeder_label = Label3D.new()
	_feeder_label.name = "FeederLabel"
	_feeder_label.position = Vector3(0.0, 1.48, 2.45)
	_feeder_label.font_size = 22
	_feeder_label.pixel_size = 0.0028
	_feeder_label.outline_size = 5
	_feeder_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(_feeder_label)


func _process(delta: float) -> void:
	if _is_guided and _guide_beacon != null and _guide_beacon.visible:
		_guide_time += delta * 3.5
		_guide_beacon.position.y = 6.45 + sin(_guide_time) * 0.18
		_guide_beacon.rotation.y += delta * 2.2
	if visible and _roll_cylinder != null:
		var spd := 1.1 if GameState.is_overdrive_active() else 0.45
		_roll_cylinder.rotate_x(delta * spd)
		var cap := float(maxi(1, GameState.get_jumbo_roll_capacity()))
		var ratio := clampf(float(GameState.jumbo_roll_remaining) / cap, 0.0, 1.0)
		var r_scale := sqrt(lerpf(0.04, 1.0, ratio))
		_roll_cylinder.scale = Vector3(r_scale, 1.0, r_scale)


func _apply_tier_materials() -> void:
	var info := GameState.get_jumbo_roll_tier_info()
	if _paper_mat != null:
		_paper_mat.albedo_color = info.get("paper_col", Color(0.96, 0.95, 0.90))
	if _paper_edge_mat != null:
		_paper_edge_mat.albedo_color = info.get("edge_col", Color(0.86, 0.84, 0.76))


func _on_jumbo_roll_completed(_new_tier: int, _bonus: float) -> void:
	_apply_tier_materials()
	pulse_feedback(Color(0.45, 0.95, 1.0))
	if _roll_cylinder != null and is_inside_tree():
		if _drop_tween != null and _drop_tween.is_valid():
			_drop_tween.kill()
		_roll_cylinder.position.y = 5.6
		_drop_tween = create_tween()
		_drop_tween.tween_property(_roll_cylinder, "position:y", 3.25, 0.65).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_update_status_label()


func _update_status_label() -> void:
	var rem := GameState.jumbo_roll_remaining
	var cap := maxi(1, GameState.get_jumbo_roll_capacity())
	var ratio := clampf(float(rem) / float(cap), 0.0, 1.0)
	var pct := int(round(ratio * 100.0))
	var rem_str := GameState.format_meters(rem)
	var cap_str := GameState.format_meters(cap)
	var tier_name := str(GameState.get_jumbo_roll_tier_info().get("name", "Rolle"))
	if _status_label != null:
		_status_label.visible = visible
		_status_label.text = "ROLLE #%d · %s\n%s / %s (%d%%)" % [GameState.total_jumbo_rolls_finished + 1, tier_name, rem_str, cap_str, pct]
		_status_label.modulate = Color(0.98, 0.94, 0.62)
	if _feeder_label != null:
		_feeder_label.visible = visible
		_feeder_label.text = "AUSGABE (%s)" % rem_str
		_feeder_label.modulate = Color(0.75, 0.96, 1.0)


func get_prompt() -> String:
	var max_c := GameState.get_max_carry(GameState.ItemType.RAW_SHEET)
	var rem_str := GameState.format_meters(GameState.jumbo_roll_remaining)
	if GameState.can_pickup(GameState.ItemType.RAW_SHEET, 1):
		var cur := GameState.held_count if GameState.held_type == GameState.ItemType.RAW_SHEET else 0
		return "[E / Klick] Papierbogen nehmen (%d/%d | %s)" % [cur, max_c, rem_str]
	return "Hände voll (%s) | %s" % [GameState.ITEM_NAMES[GameState.held_type], rem_str]


func on_interact(_player_ref) -> void:
	var amt := 2 if GameState.can_pickup(GameState.ItemType.RAW_SHEET, 2) else 1
	if GameState.add_held(GameState.ItemType.RAW_SHEET, amt, 1.0):
		GameState.consume_jumbo_sheet(amt, to_global(Vector3(0.0, 1.2, 2.5)))
		GameState.play_pickup_sfx()
		pulse_feedback(Color(0.3, 1.0, 0.5))
		var rem_str := GameState.format_meters(GameState.jumbo_roll_remaining)
		if GameState.has_print_table:
			GameState.action_feedback.emit("%d Papierbogen genommen (%s übrig) -> Zum Drucktisch!" % [amt, rem_str], Color(0.35, 0.95, 0.55), true)
		else:
			GameState.action_feedback.emit("%d Papierbogen genommen (%s übrig) -> [F] Von Hand bemalen!" % [amt, rem_str], Color(0.35, 0.95, 0.55), true)
	else:
		GameState.play_error_sfx()
		pulse_feedback(Color(1.0, 0.35, 0.3))
		GameState.toast_message.emit("Hände voll! Verarbeite erst: %s" % GameState.ITEM_NAMES[GameState.held_type])


func conveyor_try_take() -> Dictionary:
	GameState.consume_jumbo_sheet(1, to_global(Vector3(0.0, 1.2, 2.5)))
	return {"ok": true, "quality": 1.0}
