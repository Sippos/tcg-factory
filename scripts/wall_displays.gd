extends Node3D

var _wb_root: Node3D
var _wb_order_num: Label3D
var _wb_rank_lbl: Label3D
var _wb_title_lbl: Label3D
var _wb_prog_lbl: Label3D
var _wb_reward_lbl: Label3D
var _wb_bar_fill: MeshInstance3D

var _lcd_root: Node3D
var _lcd_stars_lbl: Label3D
var _lcd_hype_lbl: Label3D
var _lcd_rate_lbl: Label3D
var _lcd_trend_lbl: Label3D
var _lcd_event_lbl: Label3D
var _lcd_hype_fill: MeshInstance3D
var _lcd_hype_mat: StandardMaterial3D

var _tick_accum: float = 0.0


func _ready() -> void:
	_build_whiteboard()
	_build_lcd_screen()
	GameState.state_changed.connect(refresh)
	GameState.catalog_updated.connect(refresh)
	refresh()


func _process(delta: float) -> void:
	_tick_accum += delta
	if _tick_accum >= 0.5:
		_tick_accum = 0.0
		refresh()


func update_wall_positions(_hx: float, hz: float) -> void:
	var z_pos := -hz + 0.18
	if _wb_root != null:
		_wb_root.position = Vector3(-4.35, 2.04, z_pos)
	if _lcd_root != null:
		_lcd_root.position = Vector3(4.35, 2.04, z_pos)


func _make_mat(col: Color, rough: float = 0.5, metal: float = 0.0, emit: Color = Color.BLACK, emit_energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emit_energy > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_energy
	return m


func _build_whiteboard() -> void:
	_wb_root = Node3D.new()
	_wb_root.name = "QuestWhiteboard"
	add_child(_wb_root)

	# Aluminum outer frame
	var frame := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(1.88, 1.16, 0.04)
	frame.mesh = fm
	frame.material_override = _make_mat(Color(0.68, 0.72, 0.78), 0.35, 0.75)
	_wb_root.add_child(frame)

	# White dry-erase board
	var board := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.78, 1.06, 0.02)
	board.mesh = bm
	board.position = Vector3(0, 0, 0.015)
	board.material_override = _make_mat(Color(0.95, 0.96, 0.98), 0.22, 0.0)
	_wb_root.add_child(board)

	# Marker tray at bottom
	var tray := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(1.45, 0.035, 0.07)
	tray.mesh = tm
	tray.position = Vector3(0, -0.57, 0.045)
	tray.material_override = _make_mat(Color(0.62, 0.66, 0.72), 0.35, 0.75)
	_wb_root.add_child(tray)

	# Dry-erase markers & eraser on tray
	for m_info in [
		[Vector3(-0.35, -0.54, 0.055), Color(0.82, 0.18, 0.18)],
		[Vector3(-0.18, -0.54, 0.055), Color(0.16, 0.38, 0.82)],
	]:
		var marker := MeshInstance3D.new()
		var mm := CylinderMesh.new()
		mm.top_radius = 0.012
		mm.bottom_radius = 0.012
		mm.height = 0.13
		marker.mesh = mm
		marker.rotation.z = PI * 0.5
		marker.position = m_info[0]
		marker.material_override = _make_mat(m_info[1], 0.4)
		_wb_root.add_child(marker)

	var eraser := MeshInstance3D.new()
	var em := BoxMesh.new()
	em.size = Vector3(0.12, 0.03, 0.045)
	eraser.mesh = em
	eraser.position = Vector3(0.32, -0.538, 0.052)
	eraser.material_override = _make_mat(Color(0.18, 0.20, 0.24), 0.75)
	_wb_root.add_child(eraser)

	# Corner magnets
	for mag_pos in [
		[Vector3(-0.80, 0.45, 0.03), Color(0.85, 0.22, 0.22)],
		[Vector3(0.80, 0.45, 0.03), Color(0.20, 0.48, 0.88)],
	]:
		var mag := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.024
		cm.bottom_radius = 0.024
		cm.height = 0.014
		mag.mesh = cm
		mag.rotation.x = PI * 0.5
		mag.position = mag_pos[0]
		mag.material_override = _make_mat(mag_pos[1], 0.35)
		_wb_root.add_child(mag)

	# Labels on board
	_wb_order_num = _add_board_label(_wb_root, Vector3(-0.76, 0.42, 0.028), HorizontalAlignment.HORIZONTAL_ALIGNMENT_LEFT, 32, Color(0.78, 0.18, 0.18))
	_wb_rank_lbl = _add_board_label(_wb_root, Vector3(0.76, 0.42, 0.028), HorizontalAlignment.HORIZONTAL_ALIGNMENT_RIGHT, 24, Color(0.18, 0.38, 0.72))
	_wb_title_lbl = _add_board_label(_wb_root, Vector3(0.0, 0.18, 0.028), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER, 54, Color(0.10, 0.12, 0.16))
	_wb_prog_lbl = _add_board_label(_wb_root, Vector3(0.0, -0.02, 0.028), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER, 34, Color(0.22, 0.26, 0.32))

	# Progress track + fill on whiteboard
	var track := MeshInstance3D.new()
	var trm := BoxMesh.new()
	trm.size = Vector3(1.42, 0.065, 0.008)
	track.mesh = trm
	track.position = Vector3(0.0, -0.18, 0.025)
	track.material_override = _make_mat(Color(0.82, 0.85, 0.89), 0.5)
	_wb_root.add_child(track)

	_wb_bar_fill = MeshInstance3D.new()
	var bfm := BoxMesh.new()
	bfm.size = Vector3(1.40, 0.048, 0.010)
	_wb_bar_fill.mesh = bfm
	_wb_bar_fill.position = Vector3(0.0, -0.18, 0.027)
	_wb_bar_fill.material_override = _make_mat(Color(0.18, 0.68, 0.36), 0.35)
	_wb_root.add_child(_wb_bar_fill)

	_wb_reward_lbl = _add_board_label(_wb_root, Vector3(0.0, -0.36, 0.028), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER, 32, Color(0.12, 0.52, 0.26))


func _build_lcd_screen() -> void:
	_lcd_root = Node3D.new()
	_lcd_root.name = "WallLCDScreen"
	add_child(_lcd_root)

	# Dark industrial monitor housing
	var bezel := MeshInstance3D.new()
	var bzm := BoxMesh.new()
	bzm.size = Vector3(1.88, 1.16, 0.06)
	bezel.mesh = bzm
	bezel.material_override = _make_mat(Color(0.12, 0.14, 0.18), 0.45, 0.65)
	_lcd_root.add_child(bezel)

	# Recessed emissive LCD glass
	var glass := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(1.74, 1.02, 0.016)
	glass.mesh = gm
	glass.position = Vector3(0, 0, 0.026)
	glass.material_override = _make_mat(Color(0.04, 0.07, 0.11), 0.18, 0.1, Color(0.03, 0.07, 0.12), 0.9)
	_lcd_root.add_child(glass)

	# Power LED
	var led := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.045, 0.018, 0.01)
	led.mesh = lm
	led.position = Vector3(0.80, -0.535, 0.032)
	led.material_override = _make_mat(Color(0.2, 0.95, 0.45), 0.3, 0.0, Color(0.2, 0.95, 0.45), 2.2)
	_lcd_root.add_child(led)

	var hdr := _add_board_label(_lcd_root, Vector3(-0.80, 0.42, 0.038), HorizontalAlignment.HORIZONTAL_ALIGNMENT_LEFT, 28, Color(0.42, 0.86, 1.0))
	hdr.text = "HYPE & MARKT"
	_lcd_stars_lbl = _add_board_label(_lcd_root, Vector3(0.80, 0.42, 0.038), HorizontalAlignment.HORIZONTAL_ALIGNMENT_RIGHT, 28, Color(1.0, 0.86, 0.30))
	_lcd_hype_lbl = _add_board_label(_lcd_root, Vector3(0.0, 0.20, 0.038), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER, 76, Color(1.0, 0.86, 0.28))

	# Hype progress bar
	var track := MeshInstance3D.new()
	var trm := BoxMesh.new()
	trm.size = Vector3(1.44, 0.055, 0.008)
	track.mesh = trm
	track.position = Vector3(0.0, 0.02, 0.036)
	track.material_override = _make_mat(Color(0.10, 0.14, 0.20), 0.4)
	_lcd_root.add_child(track)

	_lcd_hype_fill = MeshInstance3D.new()
	var hfm := BoxMesh.new()
	hfm.size = Vector3(1.42, 0.040, 0.010)
	_lcd_hype_fill.mesh = hfm
	_lcd_hype_fill.position = Vector3(0.0, 0.02, 0.038)
	_lcd_hype_mat = _make_mat(Color(1.0, 0.78, 0.22), 0.3, 0.0, Color(1.0, 0.72, 0.16), 1.4)
	_lcd_hype_fill.material_override = _lcd_hype_mat
	_lcd_root.add_child(_lcd_hype_fill)

	_lcd_rate_lbl = _add_board_label(_lcd_root, Vector3(0.0, -0.14, 0.038), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER, 32, Color(0.45, 0.96, 0.65))
	_lcd_trend_lbl = _add_board_label(_lcd_root, Vector3(0.0, -0.28, 0.038), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER, 28, Color(0.68, 0.88, 1.0))
	_lcd_event_lbl = _add_board_label(_lcd_root, Vector3(0.0, -0.41, 0.038), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER, 28, Color(1.0, 0.62, 0.22))


func _add_board_label(parent: Node3D, pos: Vector3, align: HorizontalAlignment, fsize: int, col: Color) -> Label3D:
	var lbl := Label3D.new()
	lbl.position = pos
	lbl.horizontal_alignment = align
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.font_size = fsize
	lbl.pixel_size = 0.0022
	lbl.modulate = col
	lbl.shaded = false
	parent.add_child(lbl)
	return lbl


func refresh() -> void:
	if _wb_root != null:
		var ord := GameState.current_order
		_wb_order_num.text = "AUFTRAG #%d" % (GameState.completed_orders + 1)
		_wb_rank_lbl.text = "ED.%d • %s" % [GameState.edition_number, GameState.get_factory_rank()]
		if ord.is_empty():
			_wb_title_lbl.text = "Freies Spiel"
			_wb_prog_lbl.text = "Alle Aufträge erledigt"
			_wb_reward_lbl.text = ""
			_wb_bar_fill.scale.x = 1.0
			_wb_bar_fill.position.x = 0.0
		else:
			var prog := mini(int(ord.get("progress", 0)), int(ord.get("target", 1)))
			var tgt := maxi(1, int(ord.get("target", 1)))
			var ratio := clampf(float(prog) / float(tgt), 0.0, 1.0)
			var verb := "Karten verkaufen"
			match str(ord.get("type", "")):
				"print": verb = "Karten drucken"
				"design": verb = "Motive erstellen"
				"sell_booster": verb = "Booster verkaufen"
				"sell_rare": verb = "Rare+ verkaufen"
				"misprint": verb = "Fehldrucke"
				"sort_qc": verb = "QC-Prüfungen"
				"grade": verb = "Karten graden"
				"holo": verb = "Holo-Karten"
			_wb_title_lbl.text = str(ord.get("title", "Auftrag"))
			_wb_prog_lbl.text = "%d / %d %s" % [prog, tgt, verb]
			_wb_reward_lbl.text = "Belohnung: +%.0f €  |  +%.0f%% Hype" % [float(ord.get("reward_money", 0.0)), float(ord.get("reward_hype", 0.0)) * 100.0]
			var vis_ratio := maxf(0.02, ratio)
			_wb_bar_fill.scale.x = vis_ratio
			_wb_bar_fill.position.x = -0.70 * (1.0 - vis_ratio)

	if _lcd_root != null:
		_lcd_stars_lbl.text = "★ %d" % GameState.edition_stars
		_lcd_hype_lbl.text = "%.2fx" % GameState.hype_level
		var hype_norm := clampf((GameState.hype_level - 1.0) / 7.0, 0.03, 1.0)
		_lcd_hype_fill.scale.x = hype_norm
		_lcd_hype_fill.position.x = -0.71 * (1.0 - hype_norm)
		_lcd_rate_lbl.text = "%.1f €/min   •   %d K/min" % [GameState.get_income_per_min(), GameState.get_cards_per_min()]
		_lcd_trend_lbl.text = GameState.get_trend_summary()
		var ev_parts: Array[String] = []
		if GameState.overdrive_timer > 0.0:
			ev_parts.append("OVERDRIVE 2.0x (%ds)" % int(ceilf(GameState.overdrive_timer)))
		var me := GameState.get_market_event_summary()
		if not me.is_empty():
			ev_parts.append(me)
		if ev_parts.is_empty():
			_lcd_event_lbl.text = "MARKT: Stabil"
			_lcd_event_lbl.modulate = Color(0.55, 0.62, 0.72)
		else:
			_lcd_event_lbl.text = "⚡ " + " | ".join(ev_parts)
			_lcd_event_lbl.modulate = Color(1.0, 0.65, 0.22)
