class_name UITheme
extends RefCounted

# --- Color Palette: Industrial Craft & TCG Studio ---
const BG_DEEP := Color(0.055, 0.068, 0.098, 0.98)
const BG_PANEL := Color(0.078, 0.098, 0.140, 0.94)
const BG_CARD := Color(0.105, 0.132, 0.188, 0.92)
const BG_ELEVATED := Color(0.140, 0.175, 0.245, 0.96)
const BG_GLASS := Color(0.065, 0.082, 0.118, 0.82)

const BORDER_SUBTLE := Color(0.28, 0.36, 0.50, 0.48)
const BORDER_BRIGHT := Color(0.45, 0.62, 0.85, 0.72)

const TEXT_PRIMARY := Color(0.95, 0.97, 1.00, 1.0)
const TEXT_SECONDARY := Color(0.74, 0.81, 0.91, 1.0)
const TEXT_MUTED := Color(0.52, 0.59, 0.70, 1.0)

const ACCENT_CYAN := Color(0.28, 0.76, 0.98)
const ACCENT_GREEN := Color(0.26, 0.86, 0.54)
const ACCENT_GOLD := Color(1.00, 0.86, 0.24)
const ACCENT_AMBER := Color(0.96, 0.66, 0.22)
const ACCENT_RED := Color(0.94, 0.36, 0.36)
const ACCENT_PURPLE := Color(0.76, 0.52, 0.98)
const ACCENT_SLATE := Color(0.54, 0.62, 0.74)

const RADIUS_LG := 16
const RADIUS_MD := 10
const RADIUS_SM := 6


static func make_panel_sb(bg: Color = BG_PANEL, border: Color = BORDER_SUBTLE, radius: int = RADIUS_LG, pad_h: int = 18, pad_v: int = 14, border_w: int = 1) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


static func style_button(btn: Button, accent: Color = ACCENT_CYAN, radius: int = RADIUS_MD, pad_h: int = 14, pad_v: int = 8) -> void:
	btn.focus_mode = Control.FOCUS_NONE
	var n := StyleBoxFlat.new()
	n.bg_color = Color(0.115, 0.145, 0.205, 0.94)
	n.border_color = Color(accent.r, accent.g, accent.b, 0.62)
	n.set_border_width_all(1)
	n.set_corner_radius_all(radius)
	n.content_margin_left = pad_h
	n.content_margin_right = pad_h
	n.content_margin_top = pad_v
	n.content_margin_bottom = pad_v
	btn.add_theme_stylebox_override("normal", n)

	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = Color(0.165, 0.215, 0.305, 0.98)
	h.border_color = Color(accent.r, accent.g, accent.b, 0.98)
	h.set_border_width_all(2)
	btn.add_theme_stylebox_override("hover", h)

	var p := n.duplicate() as StyleBoxFlat
	p.bg_color = Color(0.085, 0.110, 0.160, 1.0)
	p.border_color = accent
	btn.add_theme_stylebox_override("pressed", p)

	var d := n.duplicate() as StyleBoxFlat
	d.bg_color = Color(0.08, 0.095, 0.13, 0.55)
	d.border_color = Color(0.25, 0.30, 0.38, 0.35)
	btn.add_theme_stylebox_override("disabled", d)

	btn.add_theme_color_override("font_color", TEXT_PRIMARY)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color(0.92, 0.96, 1.0))
	btn.add_theme_color_override("font_disabled_color", TEXT_MUTED)


static func style_pill_button(btn: Button, accent: Color = ACCENT_CYAN, active: bool = false) -> void:
	style_button(btn, accent, 12, 14, 6)
	if active:
		var n := btn.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
		n.bg_color = Color(accent.r * 0.32, accent.g * 0.32, accent.b * 0.36, 0.96)
		n.border_color = accent
		n.set_border_width_all(2)
		btn.add_theme_stylebox_override("normal", n)


static func style_line_edit(edit: LineEdit, accent: Color = ACCENT_CYAN) -> void:
	var n := StyleBoxFlat.new()
	n.bg_color = Color(0.06, 0.075, 0.11, 0.96)
	n.border_color = Color(accent.r, accent.g, accent.b, 0.45)
	n.set_border_width_all(1)
	n.set_corner_radius_all(RADIUS_SM)
	n.content_margin_left = 10
	n.content_margin_right = 10
	n.content_margin_top = 6
	n.content_margin_bottom = 6
	edit.add_theme_stylebox_override("normal", n)
	var f := n.duplicate() as StyleBoxFlat
	f.border_color = accent
	f.set_border_width_all(2)
	edit.add_theme_stylebox_override("focus", f)
	edit.add_theme_color_override("font_color", TEXT_PRIMARY)


static func style_slider(slider: HSlider, accent: Color = ACCENT_CYAN) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.14, 0.17, 0.24, 0.95)
	track.set_corner_radius_all(4)
	track.content_margin_top = 4
	track.content_margin_bottom = 4
	slider.add_theme_stylebox_override("slider", track)

	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(accent.r, accent.g, accent.b, 0.85)
	fill.set_corner_radius_all(4)
	fill.content_margin_top = 4
	fill.content_margin_bottom = 4
	slider.add_theme_stylebox_override("grabber_area", fill)
	var fill_hi := fill.duplicate() as StyleBoxFlat
	fill_hi.bg_color = accent
	slider.add_theme_stylebox_override("grabber_area_highlight", fill_hi)


static func style_progress_bar(bar: ProgressBar, accent: Color = ACCENT_GREEN, radius: int = 6) -> StyleBoxFlat:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.11, 0.14, 0.20, 0.96)
	bg.border_color = Color(0.24, 0.30, 0.42, 0.55)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(radius)
	bar.add_theme_stylebox_override("background", bg)

	var fill := StyleBoxFlat.new()
	fill.bg_color = accent
	fill.set_corner_radius_all(maxi(1, radius - 1))
	bar.add_theme_stylebox_override("fill", fill)
	return fill


static func make_section_label(text: String, accent: Color = ACCENT_CYAN, font_size: int = 13) -> Label:
	var lbl := Label.new()
	lbl.text = text.to_upper()
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", accent)
	return lbl


static func make_stat_card(title: String, value_text: String, accent: Color = ACCENT_CYAN) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", make_panel_sb(BG_CARD, Color(accent.r, accent.g, accent.b, 0.42), RADIUS_MD, 12, 10, 1))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	card.add_child(vb)

	var t_lbl := Label.new()
	t_lbl.text = title
	t_lbl.add_theme_font_size_override("font_size", 11)
	t_lbl.add_theme_color_override("font_color", TEXT_MUTED)
	vb.add_child(t_lbl)

	var v_lbl := Label.new()
	v_lbl.text = value_text
	v_lbl.add_theme_font_size_override("font_size", 17)
	v_lbl.add_theme_color_override("font_color", TEXT_PRIMARY)
	vb.add_child(v_lbl)
	return card


static func build_settings_section(parent: Control) -> void:
	parent.add_child(make_section_label("Audio & Lautstärke", ACCENT_CYAN))

	var audio_card := PanelContainer.new()
	audio_card.add_theme_stylebox_override("panel", make_panel_sb(BG_CARD, BORDER_SUBTLE, RADIUS_MD, 14, 12, 1))
	parent.add_child(audio_card)
	var audio_vb := VBoxContainer.new()
	audio_vb.add_theme_constant_override("separation", 10)
	audio_card.add_child(audio_vb)

	# Master volume
	var master_row := HBoxContainer.new()
	master_row.add_theme_constant_override("separation", 10)
	audio_vb.add_child(master_row)
	var m_lbl := Label.new()
	m_lbl.text = "Gesamt-Lautstärke"
	m_lbl.custom_minimum_size = Vector2(148, 0)
	m_lbl.add_theme_font_size_override("font_size", 13)
	master_row.add_child(m_lbl)
	var m_slider := HSlider.new()
	m_slider.min_value = 0.0
	m_slider.max_value = 1.0
	m_slider.step = 0.01
	m_slider.value = GameState.master_volume
	m_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	style_slider(m_slider, ACCENT_CYAN)
	master_row.add_child(m_slider)
	var m_val := Label.new()
	m_val.text = "%d%%" % int(round(GameState.master_volume * 100.0))
	m_val.custom_minimum_size = Vector2(44, 0)
	m_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	m_val.add_theme_font_size_override("font_size", 13)
	master_row.add_child(m_val)
	m_slider.value_changed.connect(func(v: float):
		GameState.set_master_volume(v)
		m_val.text = "%d%%" % int(round(v * 100.0))
	)
	m_slider.mouse_exited.connect(m_slider.release_focus)

	# SFX volume
	var sfx_row := HBoxContainer.new()
	sfx_row.add_theme_constant_override("separation", 10)
	audio_vb.add_child(sfx_row)
	var s_lbl := Label.new()
	s_lbl.text = "Effekte (SFX)"
	s_lbl.custom_minimum_size = Vector2(148, 0)
	s_lbl.add_theme_font_size_override("font_size", 13)
	sfx_row.add_child(s_lbl)
	var s_slider := HSlider.new()
	s_slider.min_value = 0.0
	s_slider.max_value = 1.0
	s_slider.step = 0.01
	s_slider.value = GameState.sfx_volume
	s_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	style_slider(s_slider, ACCENT_GREEN)
	sfx_row.add_child(s_slider)
	var s_val := Label.new()
	s_val.text = "%d%%" % int(round(GameState.sfx_volume * 100.0))
	s_val.custom_minimum_size = Vector2(44, 0)
	s_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	s_val.add_theme_font_size_override("font_size", 13)
	sfx_row.add_child(s_val)
	s_slider.value_changed.connect(func(v: float):
		GameState.set_sfx_volume(v)
		s_val.text = "%d%%" % int(round(v * 100.0))
	)
	s_slider.mouse_exited.connect(s_slider.release_focus)

	var test_sfx_btn := Button.new()
	test_sfx_btn.text = "Test-Ton abspielen"
	test_sfx_btn.custom_minimum_size = Vector2(0, 32)
	test_sfx_btn.add_theme_font_size_override("font_size", 12)
	style_button(test_sfx_btn, ACCENT_SLATE, RADIUS_SM, 10, 4)
	test_sfx_btn.pressed.connect(func(): GameState.play_pickup_sfx())
	audio_vb.add_child(test_sfx_btn)

	parent.add_child(make_section_label("Steuerung & Empfindlichkeit", ACCENT_AMBER))

	var ctrl_card := PanelContainer.new()
	ctrl_card.add_theme_stylebox_override("panel", make_panel_sb(BG_CARD, BORDER_SUBTLE, RADIUS_MD, 14, 12, 1))
	parent.add_child(ctrl_card)
	var ctrl_vb := VBoxContainer.new()
	ctrl_vb.add_theme_constant_override("separation", 10)
	ctrl_card.add_child(ctrl_vb)

	var sens_row := HBoxContainer.new()
	sens_row.add_theme_constant_override("separation", 10)
	ctrl_vb.add_child(sens_row)
	var sens_lbl := Label.new()
	sens_lbl.text = "Maus-Empfindlichkeit"
	sens_lbl.custom_minimum_size = Vector2(148, 0)
	sens_lbl.add_theme_font_size_override("font_size", 13)
	sens_row.add_child(sens_lbl)
	var sens_slider := HSlider.new()
	sens_slider.min_value = 0.0008
	sens_slider.max_value = 0.0060
	sens_slider.step = 0.0002
	sens_slider.value = GameState.mouse_sensitivity
	sens_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	style_slider(sens_slider, ACCENT_AMBER)
	sens_row.add_child(sens_slider)
	var sens_val := Label.new()
	sens_val.text = "%.1fx" % (GameState.mouse_sensitivity / 0.0022)
	sens_val.custom_minimum_size = Vector2(44, 0)
	sens_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sens_val.add_theme_font_size_override("font_size", 13)
	sens_row.add_child(sens_val)
	sens_slider.value_changed.connect(func(v: float):
		GameState.set_mouse_sensitivity(v)
		sens_val.text = "%.1fx" % (v / 0.0022)
	)
	sens_slider.mouse_exited.connect(sens_slider.release_focus)

	var bindings := [
		["W / A / S / D", "Bewegen"],
		["E / Linksklick", "Station / Gegenstand benutzen"],
		["Q", "Gegenstand aufnehmen / ablegen"],
		["F", "Handwerk / Werkbank öffnen"],
		["B", "Bau- & Umbau-Modus umschalten"],
		["R / X", "Drehen (Bau) / Verkaufen (Umbau)"],
		["O / V", "Booster öffnen / Sauger ausrüsten"],
		["ESC", "Menü / Aktion abbrechen"],
	]
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 4)
	ctrl_vb.add_child(grid)
	for pair in bindings:
		var k_lbl := Label.new()
		k_lbl.text = pair[0]
		k_lbl.add_theme_font_size_override("font_size", 12)
		k_lbl.add_theme_color_override("font_color", ACCENT_GOLD)
		k_lbl.custom_minimum_size = Vector2(126, 0)
		grid.add_child(k_lbl)

		var d_lbl := Label.new()
		d_lbl.text = pair[1]
		d_lbl.add_theme_font_size_override("font_size", 12)
		d_lbl.add_theme_color_override("font_color", TEXT_SECONDARY)
		grid.add_child(d_lbl)


static func build_progression_section(parent: Control) -> void:
	parent.add_child(make_section_label("Fortschritt & Statistik", ACCENT_GOLD))

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 10)
	parent.add_child(row1)
	row1.add_child(make_stat_card("Guthaben", "%.2f €" % GameState.money, ACCENT_GOLD))
	row1.add_child(make_stat_card("Edition & Sterne", "#%d (%d Sterne)" % [GameState.edition_number, GameState.edition_stars], ACCENT_PURPLE))

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 10)
	parent.add_child(row2)
	row2.add_child(make_stat_card("Karten verkauft", "%d" % GameState.total_cards_sold, ACCENT_GREEN))
	row2.add_child(make_stat_card("Booster verkauft", "%d" % GameState.total_boosters_sold, ACCENT_CYAN))

	var row3 := HBoxContainer.new()
	row3.add_theme_constant_override("separation", 10)
	parent.add_child(row3)
	row3.add_child(make_stat_card("Riesen-Rolle #%d übrig" % (GameState.total_jumbo_rolls_finished + 1), "%s / %s" % [GameState.format_meters(GameState.jumbo_roll_remaining), GameState.format_meters(GameState.get_jumbo_roll_capacity())], ACCENT_AMBER))
	row3.add_child(make_stat_card("Fertige Rollen / Hype", "%d (+%d%%)  |  %.1fx" % [GameState.total_jumbo_rolls_finished, GameState.total_jumbo_rolls_finished * 15, GameState.hype_level], ACCENT_CYAN))

	var detail_card := PanelContainer.new()
	detail_card.add_theme_stylebox_override("panel", make_panel_sb(BG_CARD, BORDER_SUBTLE, RADIUS_MD, 14, 10, 1))
	parent.add_child(detail_card)
	var d_vb := VBoxContainer.new()
	d_vb.add_theme_constant_override("separation", 4)
	detail_card.add_child(d_vb)

	var hall_name: String = str(GameState.HALL_NAMES.get(GameState.hall_level, "Halle"))
	var lines := [
		"Hallen-Ausbau: %s (Stufe %d/4)" % [hall_name, GameState.hall_level],
		"Karten-Designs im Archiv: %d  |  Abgeschlossene Aufträge: %d" % [GameState.card_designs.size(), GameState.completed_orders],
		"LKW-Lieferungen: %d  |  Fließbänder: %d/%d" % [GameState.total_truck_runs, GameState.conveyor_count, GameState.get_max_conveyors()],
	]
	for line in lines:
		var lbl := Label.new()
		lbl.text = line
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", TEXT_SECONDARY)
		d_vb.add_child(lbl)
