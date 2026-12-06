class_name TCGFactoryTheme
extends RefCounted

# --- Print-Shop & TCG Materiality Palette ---
const COL_MAT_BG := Color("#15171A")

const COL_CARDSTOCK := Color("#EFECE4")
const COL_CARDSTOCK_ALT := Color("#E2DDD0")
const COL_CARDSTOCK_BORDER := Color("#C9C2B2")

const COL_INK := Color("#18181B")
const COL_INK_MUTED := Color("#52525B")

const COL_OFFWHITE := Color("#F4F1EA")

const COL_SLATE_SURFACE := Color("#1E2228")
const COL_SLATE_HOVER := Color("#272C34")
const COL_SLATE_PRESSED := Color("#15181D")
const COL_SLATE_BORDER := Color("#525866")

const COL_PRESS_ACCENT := Color("#D93829")
const COL_PRESS_HOVER := Color("#E44A3B")
const COL_PRESS_PRESSED := Color("#B82B1E")

# CMYK Registration Marks
const COL_CMYK_C := Color("#0095D9")
const COL_CMYK_M := Color("#D91E5B")
const COL_CMYK_Y := Color("#E6B800")
const COL_CMYK_K := Color("#18181B")


static func _sb(
	bg: Color,
	border: Color,
	border_w: int = 1,
	radius: int = 2,
	pad_l: int = 12,
	pad_t: int = 8,
	pad_r: int = 12,
	pad_b: int = 8
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_l
	sb.content_margin_top = pad_t
	sb.content_margin_right = pad_r
	sb.content_margin_bottom = pad_b
	return sb


static func _make_mono_font() -> SystemFont:
	var f := SystemFont.new()
	f.font_names = PackedStringArray([
		"JetBrains Mono",
		"Fira Code",
		"Liberation Mono",
		"DejaVu Sans Mono",
		"Consolas",
		"monospace"
	])
	return f


static func _make_display_font() -> SystemFont:
	var f := SystemFont.new()
	f.font_names = PackedStringArray([
		"DIN Condensed",
		"Bahnschrift",
		"Barlow Condensed",
		"Liberation Sans",
		"DejaVu Sans",
		"sans-serif"
	])
	f.font_weight = 700
	return f


static func build() -> Theme:
	var t := Theme.new()
	var mono_font := _make_mono_font()
	var display_font := _make_display_font()

	# --- Base Defaults (propagated to HUD & generic controls) ---
	t.set_color("font_color", "Label", COL_OFFWHITE)
	t.set_color("font_color", "Button", COL_OFFWHITE)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", COL_CARDSTOCK)
	t.set_color("font_disabled_color", "Button", COL_INK_MUTED)

	t.set_stylebox("panel", "PanelContainer", _sb(COL_SLATE_SURFACE, COL_SLATE_BORDER, 1, 2, 14, 12, 14, 12))
	t.set_stylebox("normal", "Button", _sb(COL_SLATE_SURFACE, COL_SLATE_BORDER, 1, 2, 14, 8, 14, 8))
	t.set_stylebox("hover", "Button", _sb(COL_SLATE_HOVER, COL_OFFWHITE, 1, 2, 14, 8, 14, 8))
	t.set_stylebox("pressed", "Button", _sb(COL_SLATE_PRESSED, COL_OFFWHITE, 1, 2, 14, 8, 14, 8))
	t.set_stylebox("disabled", "Button", _sb(COL_SLATE_PRESSED, COL_SLATE_BORDER, 1, 2, 14, 8, 14, 8))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())

	# --- OptionButton & PopupMenu ---
	t.set_stylebox("normal", "OptionButton", _sb(COL_MAT_BG, COL_SLATE_BORDER, 1, 2, 10, 6, 10, 6))
	t.set_stylebox("hover", "OptionButton", _sb(COL_SLATE_HOVER, COL_OFFWHITE, 1, 2, 10, 6, 10, 6))
	t.set_stylebox("pressed", "OptionButton", _sb(COL_SLATE_PRESSED, COL_OFFWHITE, 1, 2, 10, 6, 10, 6))
	t.set_stylebox("disabled", "OptionButton", _sb(COL_SLATE_PRESSED, COL_SLATE_BORDER, 1, 2, 10, 6, 10, 6))
	t.set_stylebox("focus", "OptionButton", StyleBoxEmpty.new())
	t.set_color("font_color", "OptionButton", COL_OFFWHITE)
	t.set_color("font_hover_color", "OptionButton", Color.WHITE)
	t.set_color("font_pressed_color", "OptionButton", COL_CARDSTOCK)
	t.set_font("font", "OptionButton", mono_font)
	t.set_font_size("font_size", "OptionButton", 12)

	t.set_stylebox("panel", "PopupMenu", _sb(COL_SLATE_SURFACE, COL_SLATE_BORDER, 1, 2, 6, 6, 6, 6))
	t.set_stylebox("hover", "PopupMenu", _sb(COL_PRESS_ACCENT, COL_PRESS_ACCENT, 0, 1, 8, 4, 8, 4))
	t.set_color("font_color", "PopupMenu", COL_OFFWHITE)
	t.set_color("font_hover_color", "PopupMenu", Color.WHITE)
	t.set_font("font", "PopupMenu", mono_font)
	t.set_font_size("font_size", "PopupMenu", 12)

	t.set_stylebox("normal", "LineEdit", _sb(COL_MAT_BG, COL_SLATE_BORDER, 1, 2, 10, 6, 10, 6))
	t.set_stylebox("focus", "LineEdit", _sb(COL_MAT_BG, COL_OFFWHITE, 2, 2, 10, 6, 10, 6))
	t.set_color("font_color", "LineEdit", COL_OFFWHITE)
	t.set_color("font_placeholder_color", "LineEdit", COL_INK_MUTED)

	# --- PanelContainer Variations ---
	# CardstockTicket: physical cream cardstock work-order ticket
	t.set_type_variation("CardstockTicket", "PanelContainer")
	t.set_stylebox("panel", "CardstockTicket", _sb(COL_CARDSTOCK, COL_INK, 2, 2, 0, 0, 0, 0))

	# TicketHeaderStrip: dark pressroom ink header bar inside CardstockTicket
	t.set_type_variation("TicketHeaderStrip", "PanelContainer")
	t.set_stylebox("panel", "TicketHeaderStrip", _sb(COL_INK, COL_INK, 0, 0, 18, 10, 18, 10))

	# LedgerSubBox: recessed alt-cream ledger box for stats on cardstock
	t.set_type_variation("LedgerSubBox", "PanelContainer")
	t.set_stylebox("panel", "LedgerSubBox", _sb(COL_CARDSTOCK_ALT, COL_CARDSTOCK_BORDER, 1, 1, 12, 10, 12, 10))

	# HudLedgerPanel: compact cream cardstock readout for in-game HUD cash
	t.set_type_variation("HudLedgerPanel", "PanelContainer")
	t.set_stylebox("panel", "HudLedgerPanel", _sb(COL_CARDSTOCK, COL_INK, 2, 2, 14, 6, 14, 6))

	# SlateHudPanel: compact slate surface for in-game HUD bars & prompts
	t.set_type_variation("SlateHudPanel", "PanelContainer")
	t.set_stylebox("panel", "SlateHudPanel", _sb(Color(COL_SLATE_SURFACE.r, COL_SLATE_SURFACE.g, COL_SLATE_SURFACE.b, 0.94), COL_SLATE_BORDER, 1, 2, 14, 10, 14, 10))

	# SlateModalPanel: high-contrast pressroom modal container
	t.set_type_variation("SlateModalPanel", "PanelContainer")
	t.set_stylebox("panel", "SlateModalPanel", _sb(Color(COL_SLATE_SURFACE.r, COL_SLATE_SURFACE.g, COL_SLATE_SURFACE.b, 0.97), COL_SLATE_BORDER, 2, 2, 18, 16, 18, 16))

	# MatInsetPanel: recessed dark cutting-mat inset box for lists, pills, pixel grid
	t.set_type_variation("MatInsetPanel", "PanelContainer")
	t.set_stylebox("panel", "MatInsetPanel", _sb(COL_MAT_BG, COL_SLATE_BORDER, 1, 1, 8, 6, 8, 6))

	# --- Panel Variations (Crosshair & Touch Joystick) ---
	t.set_type_variation("CrosshairDot", "Panel")
	t.set_stylebox("panel", "CrosshairDot", _sb(COL_OFFWHITE, COL_INK, 1, 1, 0, 0, 0, 0))

	t.set_type_variation("TouchJoyBase", "Panel")
	t.set_stylebox("panel", "TouchJoyBase", _sb(Color(COL_OFFWHITE.r, COL_OFFWHITE.g, COL_OFFWHITE.b, 0.14), Color(COL_OFFWHITE.r, COL_OFFWHITE.g, COL_OFFWHITE.b, 0.45), 2, 2, 0, 0, 0, 0))

	t.set_type_variation("TouchJoyKnob", "Panel")
	t.set_stylebox("panel", "TouchJoyKnob", _sb(Color(COL_OFFWHITE.r, COL_OFFWHITE.g, COL_OFFWHITE.b, 0.45), COL_INK, 1, 2, 0, 0, 0, 0))

	# --- ProgressBar Variations ---
	# PaperSpoolBar: vermilion 1.000.000 m paper spool meter
	t.set_type_variation("PaperSpoolBar", "ProgressBar")
	var spool_bg := _sb(COL_CARDSTOCK_ALT, COL_INK, 1, 1, 0, 0, 0, 0)
	var spool_fill := _sb(COL_PRESS_ACCENT, COL_PRESS_ACCENT, 0, 0, 0, 0, 0, 0)
	t.set_stylebox("background", "PaperSpoolBar", spool_bg)
	t.set_stylebox("fill", "PaperSpoolBar", spool_fill)

	# SlateProgressBar: machine/craft progress bar
	t.set_type_variation("SlateProgressBar", "ProgressBar")
	t.set_stylebox("background", "SlateProgressBar", _sb(COL_MAT_BG, COL_SLATE_BORDER, 1, 1, 0, 0, 0, 0))
	t.set_stylebox("fill", "SlateProgressBar", _sb(COL_CMYK_C, COL_CMYK_C, 0, 0, 0, 0, 0, 0))

	# --- HSlider ---
	t.set_stylebox("slider", "HSlider", _sb(COL_MAT_BG, COL_SLATE_BORDER, 1, 1, 0, 3, 0, 3))
	t.set_stylebox("grabber_area", "HSlider", _sb(COL_PRESS_ACCENT, COL_PRESS_ACCENT, 0, 1, 0, 0, 0, 0))
	t.set_stylebox("grabber_area_highlight", "HSlider", _sb(COL_PRESS_HOVER, COL_PRESS_HOVER, 0, 1, 0, 0, 0, 0))

	# --- Button Variations ---
	# PrimaryStampButton: vermilion ink stamp CTA
	t.set_type_variation("PrimaryStampButton", "Button")
	t.set_stylebox("normal", "PrimaryStampButton", _sb(COL_PRESS_ACCENT, COL_INK, 2, 2, 18, 12, 18, 12))
	t.set_stylebox("hover", "PrimaryStampButton", _sb(COL_PRESS_HOVER, COL_OFFWHITE, 2, 2, 18, 12, 18, 12))
	t.set_stylebox("pressed", "PrimaryStampButton", _sb(COL_PRESS_PRESSED, COL_INK, 2, 2, 18, 12, 18, 12))
	t.set_stylebox("disabled", "PrimaryStampButton", _sb(COL_SLATE_PRESSED, COL_SLATE_BORDER, 1, 2, 18, 12, 18, 12))
	t.set_stylebox("focus", "PrimaryStampButton", StyleBoxEmpty.new())
	t.set_color("font_color", "PrimaryStampButton", COL_OFFWHITE)
	t.set_color("font_hover_color", "PrimaryStampButton", Color.WHITE)
	t.set_color("font_pressed_color", "PrimaryStampButton", COL_CARDSTOCK)
	t.set_color("font_disabled_color", "PrimaryStampButton", COL_INK_MUTED)
	t.set_font("font", "PrimaryStampButton", display_font)
	t.set_font_size("font_size", "PrimaryStampButton", 18)

	# SecondaryOutlineButton: slate surface with crisp border
	t.set_type_variation("SecondaryOutlineButton", "Button")
	t.set_stylebox("normal", "SecondaryOutlineButton", _sb(COL_SLATE_SURFACE, COL_SLATE_BORDER, 1, 2, 14, 10, 14, 10))
	t.set_stylebox("hover", "SecondaryOutlineButton", _sb(COL_SLATE_HOVER, COL_OFFWHITE, 1, 2, 14, 10, 14, 10))
	t.set_stylebox("pressed", "SecondaryOutlineButton", _sb(COL_SLATE_PRESSED, COL_OFFWHITE, 1, 2, 14, 10, 14, 10))
	t.set_stylebox("disabled", "SecondaryOutlineButton", _sb(COL_SLATE_PRESSED, COL_SLATE_BORDER, 1, 2, 14, 10, 14, 10))
	t.set_stylebox("focus", "SecondaryOutlineButton", StyleBoxEmpty.new())
	t.set_color("font_color", "SecondaryOutlineButton", COL_OFFWHITE)
	t.set_color("font_hover_color", "SecondaryOutlineButton", Color.WHITE)
	t.set_color("font_pressed_color", "SecondaryOutlineButton", COL_CARDSTOCK)
	t.set_color("font_disabled_color", "SecondaryOutlineButton", COL_INK_MUTED)
	t.set_font_size("font_size", "SecondaryOutlineButton", 14)

	# UtilityFlatButton: low-contrast pressroom utility action
	t.set_type_variation("UtilityFlatButton", "Button")
	t.set_stylebox("normal", "UtilityFlatButton", _sb(COL_MAT_BG, COL_SLATE_BORDER, 1, 1, 12, 8, 12, 8))
	t.set_stylebox("hover", "UtilityFlatButton", _sb(COL_SLATE_SURFACE, COL_OFFWHITE, 1, 1, 12, 8, 12, 8))
	t.set_stylebox("pressed", "UtilityFlatButton", _sb(COL_SLATE_PRESSED, COL_SLATE_BORDER, 1, 1, 12, 8, 12, 8))
	t.set_stylebox("disabled", "UtilityFlatButton", _sb(COL_MAT_BG, COL_SLATE_BORDER, 1, 1, 12, 8, 12, 8))
	t.set_stylebox("focus", "UtilityFlatButton", StyleBoxEmpty.new())
	t.set_color("font_color", "UtilityFlatButton", COL_OFFWHITE)
	t.set_color("font_hover_color", "UtilityFlatButton", Color.WHITE)
	t.set_color("font_pressed_color", "UtilityFlatButton", COL_CARDSTOCK)
	t.set_color("font_disabled_color", "UtilityFlatButton", COL_INK_MUTED)
	t.set_font_size("font_size", "UtilityFlatButton", 13)

	# --- Label Variations ---
	t.set_type_variation("HeroTitle", "Label")
	t.set_font("font", "HeroTitle", display_font)
	t.set_font_size("font_size", "HeroTitle", 44)
	t.set_color("font_color", "HeroTitle", COL_OFFWHITE)

	t.set_type_variation("InkValueLarge", "Label")
	t.set_font("font", "InkValueLarge", mono_font)
	t.set_font_size("font_size", "InkValueLarge", 22)
	t.set_color("font_color", "InkValueLarge", COL_INK)

	t.set_type_variation("MonoTelemetry", "Label")
	t.set_font("font", "MonoTelemetry", mono_font)
	t.set_font_size("font_size", "MonoTelemetry", 12)
	t.set_color("font_color", "MonoTelemetry", COL_INK_MUTED)

	return t


static func build_progression_section(parent: VBoxContainer) -> void:
	var bp := GameState.get_binder_progress()
	var rows := [
		["EDITION", "#%d (Sterne: %d)" % [GameState.edition_number, GameState.edition_stars]],
		["KARTEN-SET", "%d / %d Varianten" % [bp["unlocked"], bp["total"]]],
		["KARTEN VERKAUFT", "%d" % GameState.total_cards_sold],
		["BOOSTER VERKAUFT", "%d" % GameState.total_boosters_sold],
		["HALLE", "Stufe %d" % GameState.hall_level],
		["PAPIERROLLE REST", GameState.format_meters(GameState.jumbo_roll_remaining)],
	]
	for r in rows:
		var box := PanelContainer.new()
		box.theme_type_variation = &"MatInsetPanel"
		parent.add_child(box)
		var hb := HBoxContainer.new()
		box.add_child(hb)
		var k := Label.new()
		k.text = r[0]
		k.theme_type_variation = &"MonoTelemetry"
		k.add_theme_color_override("font_color", COL_SLATE_BORDER)
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(k)
		var v := Label.new()
		v.text = r[1]
		v.theme_type_variation = &"MonoTelemetry"
		v.add_theme_color_override("font_color", COL_OFFWHITE)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		hb.add_child(v)


static func build_settings_section(parent: VBoxContainer) -> void:
	for c in parent.get_children():
		c.queue_free()

	var hw := GameState.detect_hardware_profile()
	var is_web: bool = bool(hw.get("is_web", false))
	var is_mobile_native := OS.get_name() in ["Android", "iOS"]

	# Hardware profile banner + Auto-Detect reset
	var hw_box := PanelContainer.new()
	hw_box.theme_type_variation = &"MatInsetPanel"
	parent.add_child(hw_box)

	var hw_vb := VBoxContainer.new()
	hw_vb.add_theme_constant_override("separation", 6)
	hw_box.add_child(hw_vb)

	var hw_hdr := HBoxContainer.new()
	hw_hdr.add_theme_constant_override("separation", 8)
	hw_vb.add_child(hw_hdr)

	var hw_title := Label.new()
	hw_title.text = "HARDWARE-PROFIL"
	hw_title.theme_type_variation = &"MonoTelemetry"
	hw_title.add_theme_color_override("font_color", COL_CMYK_C)
	hw_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hw_hdr.add_child(hw_title)

	var auto_btn := Button.new()
	auto_btn.text = "AUTO-ERKENNUNG"
	auto_btn.theme_type_variation = &"UtilityFlatButton"
	auto_btn.pressed.connect(func():
		GameState.reset_hardware_auto()
		build_settings_section(parent)
	)
	hw_hdr.add_child(auto_btn)

	var hw_lbl := Label.new()
	var active_ctrl := "Touch" if GameState.is_touch_controls() else "Maus+Tastatur"
	var eff_rs := int(round(GameState.get_effective_render_scale() * 100.0))
	var eff_ui := int(round(GameState.get_effective_ui_scale() * 100.0))
	hw_lbl.text = "%s\nAktiv: %s | 3D %d%% | UI %d%%" % [
		str(hw.get("summary_text", "")),
		active_ctrl,
		eff_rs,
		eff_ui
	]
	hw_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hw_lbl.theme_type_variation = &"MonoTelemetry"
	hw_lbl.add_theme_color_override("font_color", COL_OFFWHITE)
	hw_vb.add_child(hw_lbl)

	# --- Section: Resolution & Graphics ---
	_add_section_header(parent, "AUFLOESUNG & GRAFIK")

	var res_opts: Array = []
	if is_web:
		res_opts = [
			["auto", "Auto (Container)"],
			["windowed", "Fenster (Embed)"],
			["fullscreen", "Vollbild"],
		]
	elif is_mobile_native:
		res_opts = [["auto", "Auto (Nativ)"]]
	else:
		res_opts = [
			["auto", "Auto (Optimal)"],
			["1280x720", "1280 x 720 (HD)"],
			["1600x900", "1600 x 900 (HD+)"],
			["1920x1080", "1920 x 1080 (FHD)"],
			["2560x1440", "2560 x 1440 (QHD)"],
			["borderless", "Randlos"],
			["fullscreen", "Vollbild"],
		]
	_add_option_row(parent, "ANZEIGE", res_opts, GameState.resolution_preset, func(id: String):
		GameState.set_resolution_preset(id)
		build_settings_section(parent)
	)

	_add_option_row(parent, "3D RENDER-SKALA", [
		["auto", "Auto (%d%%)" % int(round(float(hw.get("recommended_render_scale", 1.0)) * 100.0))],
		["0.65", "65% (Leistung)"],
		["0.75", "75% (Mobil)"],
		["1.0", "100% (Nativ)"],
		["1.25", "125% (Scharf)"],
	], GameState.render_scale_mode, func(id: String):
		GameState.set_render_scale_mode(id)
		build_settings_section(parent)
	)

	_add_option_row(parent, "UI-SKALA", [
		["auto", "Auto (%d%%)" % int(round(float(hw.get("recommended_ui_scale", 1.0)) * 100.0))],
		["0.85", "85% (Kompakt)"],
		["1.0", "100% (Standard)"],
		["1.15", "115% (Gross)"],
		["1.3", "130% (Extra Gross)"],
	], GameState.ui_scale_mode, func(id: String):
		GameState.set_ui_scale_mode(id)
		build_settings_section(parent)
	)

	_add_option_row(parent, "KANTENGLAETTUNG", [
		["auto", "Auto"],
		["off", "Aus"],
		["2x", "2x MSAA"],
		["4x", "4x MSAA"],
	], GameState.msaa_mode, func(id: String):
		GameState.set_msaa_mode(id)
	)

	# --- Section: Controls ---
	_add_section_header(parent, "STEUERUNG")

	var rec_ctrl_lbl := "Touch" if str(hw.get("recommended_control_mode", "mouse_kb")) == "touch" else "Maus+Tastatur"
	_add_option_row(parent, "EINGABEMODUS", [
		["auto", "Auto (%s)" % rec_ctrl_lbl],
		["mouse_kb", "Maus + Tastatur"],
		["touch", "Touch (Mobil)"],
	], GameState.control_mode, func(id: String):
		GameState.set_control_mode(id)
		build_settings_section(parent)
	)

	var mouse_mult := GameState.mouse_sensitivity / GameState.DEFAULT_MOUSE_SENSITIVITY
	_add_slider_row(parent, "MAUS-EMPFINDL.", mouse_mult, 0.2, 2.5, 0.05, func(val: float) -> String:
		GameState.set_mouse_sensitivity(val * GameState.DEFAULT_MOUSE_SENSITIVITY)
		return "%.2fx" % val
	)

	var touch_mult := GameState.touch_sensitivity / GameState.DEFAULT_TOUCH_SENSITIVITY
	_add_slider_row(parent, "TOUCH-EMPFINDL.", touch_mult, 0.4, 2.5, 0.05, func(val: float) -> String:
		GameState.set_touch_sensitivity(val * GameState.DEFAULT_TOUCH_SENSITIVITY)
		return "%.2fx" % val
	)

	var inv_row := HBoxContainer.new()
	inv_row.add_theme_constant_override("separation", 8)
	parent.add_child(inv_row)
	var inv_lbl := Label.new()
	inv_lbl.text = "Y-ACHSE INVERTIEREN"
	inv_lbl.custom_minimum_size = Vector2(150, 0)
	inv_lbl.theme_type_variation = &"MonoTelemetry"
	inv_lbl.add_theme_color_override("font_color", COL_OFFWHITE)
	inv_row.add_child(inv_lbl)
	var inv_btn := Button.new()
	inv_btn.text = "AN" if GameState.invert_y else "AUS"
	inv_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inv_btn.theme_type_variation = &"UtilityFlatButton"
	inv_btn.pressed.connect(func():
		GameState.set_invert_y(not GameState.invert_y)
		inv_btn.text = "AN" if GameState.invert_y else "AUS"
	)
	inv_row.add_child(inv_btn)

	var keys_box := PanelContainer.new()
	keys_box.theme_type_variation = &"MatInsetPanel"
	parent.add_child(keys_box)

	var keys_lbl := Label.new()
	keys_lbl.text = "TASTENBELEGUNG:\nWASD Laufen  |  E / LMB Benutzen  |  Q Nehmen/Ablegen\nB Bau-Modus  |  R Drehen (Bau)  |  V Sauger  |  ESC Menue"
	keys_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	keys_lbl.theme_type_variation = &"MonoTelemetry"
	keys_lbl.add_theme_color_override("font_color", COL_OFFWHITE)
	keys_box.add_child(keys_lbl)

	# --- Section: Audio ---
	_add_section_header(parent, "AUDIO")

	_add_slider_row(parent, "GESAMT-LAUTSTAERKE", GameState.master_volume, 0.0, 1.0, 0.01, func(val: float) -> String:
		GameState.set_master_volume(val)
		return "%d%%" % int(round(val * 100.0))
	)
	_add_slider_row(parent, "EFFEKT-LAUTSTAERKE", GameState.sfx_volume, 0.0, 1.0, 0.01, func(val: float) -> String:
		GameState.set_sfx_volume(val)
		return "%d%%" % int(round(val * 100.0))
	)


static func _add_section_header(parent: VBoxContainer, title_text: String) -> void:
	var lbl := Label.new()
	lbl.text = title_text
	lbl.theme_type_variation = &"MonoTelemetry"
	lbl.add_theme_color_override("font_color", COL_CARDSTOCK_BORDER)
	parent.add_child(lbl)


static func _add_option_row(parent: VBoxContainer, label_text: String, options: Array, current_id: String, on_select: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(150, 0)
	lbl.theme_type_variation = &"MonoTelemetry"
	lbl.add_theme_color_override("font_color", COL_OFFWHITE)
	row.add_child(lbl)

	var opt := OptionButton.new()
	opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sel_idx := 0
	for i in range(options.size()):
		var entry: Array = options[i]
		opt.add_item(str(entry[1]), i)
		if str(entry[0]) == current_id:
			sel_idx = i
	opt.selected = sel_idx
	opt.item_selected.connect(func(idx: int):
		var chosen_id := str(options[idx][0])
		on_select.call(chosen_id)
	)
	row.add_child(opt)


static func _add_slider_row(parent: VBoxContainer, label_text: String, initial: float, min_v: float, max_v: float, step_v: float, on_change: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(160, 0)
	lbl.theme_type_variation = &"MonoTelemetry"
	lbl.add_theme_color_override("font_color", COL_OFFWHITE)
	row.add_child(lbl)

	var slider := HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step_v
	slider.value = initial
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(slider)

	var val_lbl := Label.new()
	val_lbl.custom_minimum_size = Vector2(48, 0)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lbl.theme_type_variation = &"MonoTelemetry"
	val_lbl.add_theme_color_override("font_color", COL_OFFWHITE)
	val_lbl.text = on_change.call(initial)
	row.add_child(val_lbl)

	slider.value_changed.connect(func(v: float):
		val_lbl.text = on_change.call(v)
	)
