class_name MainMenu
extends Control

signal continue_pressed
signal new_game_pressed
signal coop_pressed
signal progress_pressed
signal settings_pressed

const CUTTING_MAT_SHADER := preload("res://ui/cutting_mat.gdshader")

var _has_save: bool = false
var _reset_confirm: bool = false

# Ticket widgets
var _ticket_status_lbl: Label
var _edition_lbl: Label
var _spool_bar: ProgressBar
var _spool_value_lbl: Label
var _money_val_lbl: Label
var _sold_val_lbl: Label

# Right-column views & CTAs
var _main_actions_vb: VBoxContainer
var _subpanel_wrap: PanelContainer
var _subpanel_title: Label
var _subpanel_body: VBoxContainer

var _continue_btn: Button
var _new_game_btn: Button
var _coop_btn: Button
var _progress_btn: Button
var _settings_btn: Button
var _fullscreen_btn: Button
var _hw_badge_lbl: Label
var _columns_box: BoxContainer
var _main_scroll: ScrollContainer
var _ticket_panel: PanelContainer
var _right_vb: VBoxContainer

# Co-op controls
var _coop_status_lbl: Label
var _coop_name_edit: LineEdit
var _coop_url_edit: LineEdit
var _coop_code_edit: LineEdit


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	theme = TCGFactoryTheme.build()

	_has_save = FileAccess.file_exists(GameState.SAVE_PATH)
	if _has_save:
		GameState.load_game()

	_build_ui()
	_populate_ticket()
	_wire_signals()
	_refresh_hw_badge()
	_update_responsive_layout()

	GameState.apply_display_settings()
	GameState.settings_changed.connect(_on_settings_changed)
	get_viewport().size_changed.connect(_update_responsive_layout)
	NetworkManager.connection_changed.connect(_on_coop_connection_changed)
	NetworkManager.room_error.connect(_on_coop_error)


func _exit_tree() -> void:
	if GameState.settings_changed.is_connected(_on_settings_changed):
		GameState.settings_changed.disconnect(_on_settings_changed)
	if get_viewport() != null and get_viewport().size_changed.is_connected(_update_responsive_layout):
		get_viewport().size_changed.disconnect(_update_responsive_layout)
	if NetworkManager.connection_changed.is_connected(_on_coop_connection_changed):
		NetworkManager.connection_changed.disconnect(_on_coop_connection_changed)
	if NetworkManager.room_error.is_connected(_on_coop_error):
		NetworkManager.room_error.disconnect(_on_coop_error)


func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	# Cutting mat shader background
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	var mat := ShaderMaterial.new()
	mat.shader = CUTTING_MAT_SHADER
	bg.material = mat
	add_child(bg)

	_main_scroll = ScrollContainer.new()
	_main_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_main_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_main_scroll)

	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_main_scroll.add_child(center)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	center.add_child(margin)

	_columns_box = BoxContainer.new()
	_columns_box.vertical = false
	_columns_box.add_theme_constant_override("separation", 36)
	_columns_box.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(_columns_box)

	_build_left_ticket(_columns_box)
	_build_right_column(_columns_box)


func _build_left_ticket(parent: BoxContainer) -> void:
	var ticket := PanelContainer.new()
	ticket.theme_type_variation = &"CardstockTicket"
	ticket.custom_minimum_size = Vector2(400, 440)
	_ticket_panel = ticket
	parent.add_child(ticket)

	var ticket_vb := VBoxContainer.new()
	ticket_vb.add_theme_constant_override("separation", 0)
	ticket.add_child(ticket_vb)

	# Dark pressroom ink header strip
	var strip := PanelContainer.new()
	strip.theme_type_variation = &"TicketHeaderStrip"
	ticket_vb.add_child(strip)

	var strip_hb := HBoxContainer.new()
	strip_hb.add_theme_constant_override("separation", 8)
	strip.add_child(strip_hb)

	_ticket_status_lbl = Label.new()
	_ticket_status_lbl.text = "AKTIVER SPIELSTAND"
	_ticket_status_lbl.theme_type_variation = &"MonoTelemetry"
	_ticket_status_lbl.add_theme_color_override("font_color", TCGFactoryTheme.COL_OFFWHITE)
	_ticket_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strip_hb.add_child(_ticket_status_lbl)

	_edition_lbl = Label.new()
	_edition_lbl.text = "EDITION #1 // SET 0 / 5"
	_edition_lbl.theme_type_variation = &"MonoTelemetry"
	_edition_lbl.add_theme_color_override("font_color", TCGFactoryTheme.COL_CARDSTOCK_ALT)
	_edition_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	strip_hb.add_child(_edition_lbl)

	# Inner cardstock body
	var body_margin := MarginContainer.new()
	body_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_margin.add_theme_constant_override("margin_left", 20)
	body_margin.add_theme_constant_override("margin_right", 20)
	body_margin.add_theme_constant_override("margin_top", 18)
	body_margin.add_theme_constant_override("margin_bottom", 18)
	ticket_vb.add_child(body_margin)

	var body_vb := VBoxContainer.new()
	body_vb.add_theme_constant_override("separation", 16)
	body_margin.add_child(body_vb)

	# Paper spool section
	var spool_box := VBoxContainer.new()
	spool_box.add_theme_constant_override("separation", 6)
	body_vb.add_child(spool_box)

	var spool_header := HBoxContainer.new()
	spool_box.add_child(spool_header)

	var spool_title := Label.new()
	spool_title.text = "PAPIERROLLE REST (ZIEL: 0 m)"
	spool_title.theme_type_variation = &"MonoTelemetry"
	spool_title.add_theme_color_override("font_color", TCGFactoryTheme.COL_INK_MUTED)
	spool_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spool_header.add_child(spool_title)

	_spool_value_lbl = Label.new()
	_spool_value_lbl.text = "1.000 m"
	_spool_value_lbl.theme_type_variation = &"MonoTelemetry"
	_spool_value_lbl.add_theme_color_override("font_color", TCGFactoryTheme.COL_INK)
	_spool_value_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	spool_header.add_child(_spool_value_lbl)

	_spool_bar = ProgressBar.new()
	_spool_bar.theme_type_variation = &"PaperSpoolBar"
	_spool_bar.custom_minimum_size = Vector2(0, 18)
	_spool_bar.min_value = 0.0
	_spool_bar.max_value = float(GameState.get_jumbo_roll_capacity(0))
	_spool_bar.value = float(GameState.get_jumbo_roll_capacity(0))
	_spool_bar.show_percentage = false
	spool_box.add_child(_spool_bar)

	# Hairline rule
	var rule1 := ColorRect.new()
	rule1.custom_minimum_size = Vector2(0, 1)
	rule1.color = TCGFactoryTheme.COL_CARDSTOCK_BORDER
	body_vb.add_child(rule1)

	# Ledger sub-boxes: GUTHABEN & VERKAUFT
	var ledger_hb := HBoxContainer.new()
	ledger_hb.add_theme_constant_override("separation", 12)
	body_vb.add_child(ledger_hb)

	var money_box := PanelContainer.new()
	money_box.theme_type_variation = &"LedgerSubBox"
	money_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ledger_hb.add_child(money_box)

	var money_vb := VBoxContainer.new()
	money_vb.add_theme_constant_override("separation", 4)
	money_box.add_child(money_vb)

	var money_k := Label.new()
	money_k.text = "GUTHABEN"
	money_k.theme_type_variation = &"MonoTelemetry"
	money_k.add_theme_color_override("font_color", TCGFactoryTheme.COL_INK_MUTED)
	money_vb.add_child(money_k)

	_money_val_lbl = Label.new()
	_money_val_lbl.text = "0.00 EUR"
	_money_val_lbl.theme_type_variation = &"InkValueLarge"
	money_vb.add_child(_money_val_lbl)

	var sold_box := PanelContainer.new()
	sold_box.theme_type_variation = &"LedgerSubBox"
	sold_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ledger_hb.add_child(sold_box)

	var sold_vb := VBoxContainer.new()
	sold_vb.add_theme_constant_override("separation", 4)
	sold_box.add_child(sold_vb)

	var sold_k := Label.new()
	sold_k.text = "VERKAUFT"
	sold_k.theme_type_variation = &"MonoTelemetry"
	sold_k.add_theme_color_override("font_color", TCGFactoryTheme.COL_INK_MUTED)
	sold_vb.add_child(sold_k)

	_sold_val_lbl = Label.new()
	_sold_val_lbl.text = "0 Karten"
	_sold_val_lbl.theme_type_variation = &"InkValueLarge"
	sold_vb.add_child(_sold_val_lbl)

	# Spacer pushes CMYK marks to bottom
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_vb.add_child(spacer)

	var rule2 := ColorRect.new()
	rule2.custom_minimum_size = Vector2(0, 1)
	rule2.color = TCGFactoryTheme.COL_CARDSTOCK_BORDER
	body_vb.add_child(rule2)

	# CMYK Registration Marks footer
	var cmyk_hb := HBoxContainer.new()
	cmyk_hb.add_theme_constant_override("separation", 6)
	body_vb.add_child(cmyk_hb)

	for col in [TCGFactoryTheme.COL_CMYK_C, TCGFactoryTheme.COL_CMYK_M, TCGFactoryTheme.COL_CMYK_Y, TCGFactoryTheme.COL_CMYK_K]:
		var swatch := ColorRect.new()
		swatch.custom_minimum_size = Vector2(14, 14)
		swatch.color = col
		cmyk_hb.add_child(swatch)

	var lot_lbl := Label.new()
	lot_lbl.text = "DRUCKAUFTRAG // CMYK-PASS"
	lot_lbl.theme_type_variation = &"MonoTelemetry"
	lot_lbl.add_theme_color_override("font_color", TCGFactoryTheme.COL_INK_MUTED)
	lot_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lot_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cmyk_hb.add_child(lot_lbl)


func _build_right_column(parent: BoxContainer) -> void:
	var right_vb := VBoxContainer.new()
	right_vb.custom_minimum_size = Vector2(460, 440)
	right_vb.add_theme_constant_override("separation", 16)
	right_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	_right_vb = right_vb
	parent.add_child(right_vb)

	# Title block
	var title_vb := VBoxContainer.new()
	title_vb.add_theme_constant_override("separation", 4)
	right_vb.add_child(title_vb)

	var title := Label.new()
	title.text = "TCG FACTORY"
	title.theme_type_variation = &"HeroTitle"
	title_vb.add_child(title)

	var sub := Label.new()
	sub.text = "SAMMELKARTEN-DRUCKEREI // AUTOMATION"
	sub.theme_type_variation = &"MonoTelemetry"
	sub.add_theme_color_override("font_color", TCGFactoryTheme.COL_SLATE_BORDER)
	title_vb.add_child(sub)

	_hw_badge_lbl = Label.new()
	_hw_badge_lbl.text = "HARDWARE: AUTO"
	_hw_badge_lbl.theme_type_variation = &"MonoTelemetry"
	_hw_badge_lbl.add_theme_color_override("font_color", TCGFactoryTheme.COL_CMYK_C)
	title_vb.add_child(_hw_badge_lbl)

	# Primary actions stack
	_main_actions_vb = VBoxContainer.new()
	_main_actions_vb.add_theme_constant_override("separation", 10)
	right_vb.add_child(_main_actions_vb)

	_continue_btn = Button.new()
	_continue_btn.custom_minimum_size = Vector2(0, 64)
	_continue_btn.theme_type_variation = &"PrimaryStampButton"
	_attach_press_tween(_continue_btn)
	_main_actions_vb.add_child(_continue_btn)

	var sec_row := HBoxContainer.new()
	sec_row.add_theme_constant_override("separation", 10)
	_main_actions_vb.add_child(sec_row)

	_new_game_btn = Button.new()
	_new_game_btn.text = "NEUES SPIEL"
	_new_game_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_new_game_btn.custom_minimum_size = Vector2(0, 46)
	_new_game_btn.theme_type_variation = &"SecondaryOutlineButton"
	_attach_press_tween(_new_game_btn)
	sec_row.add_child(_new_game_btn)

	_coop_btn = Button.new()
	_coop_btn.text = "CO-OP LOBBY"
	_coop_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_coop_btn.custom_minimum_size = Vector2(0, 46)
	_coop_btn.theme_type_variation = &"SecondaryOutlineButton"
	_attach_press_tween(_coop_btn)
	sec_row.add_child(_coop_btn)

	var util_row := HBoxContainer.new()
	util_row.add_theme_constant_override("separation", 10)
	_main_actions_vb.add_child(util_row)

	_progress_btn = Button.new()
	_progress_btn.text = "FORTSCHRITT"
	_progress_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_progress_btn.custom_minimum_size = Vector2(0, 38)
	_progress_btn.theme_type_variation = &"UtilityFlatButton"
	_attach_press_tween(_progress_btn)
	util_row.add_child(_progress_btn)

	_settings_btn = Button.new()
	_settings_btn.text = "EINSTELLUNGEN"
	_settings_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_btn.custom_minimum_size = Vector2(0, 38)
	_settings_btn.theme_type_variation = &"UtilityFlatButton"
	_attach_press_tween(_settings_btn)
	util_row.add_child(_settings_btn)

	_fullscreen_btn = Button.new()
	_fullscreen_btn.text = "VOLLBILD"
	_fullscreen_btn.custom_minimum_size = Vector2(96, 38)
	_fullscreen_btn.theme_type_variation = &"UtilityFlatButton"
	_attach_press_tween(_fullscreen_btn)
	util_row.add_child(_fullscreen_btn)

	if OS.get_name() != "Web":
		var quit_btn := Button.new()
		quit_btn.text = "BEENDEN"
		quit_btn.custom_minimum_size = Vector2(0, 34)
		quit_btn.theme_type_variation = &"UtilityFlatButton"
		_attach_press_tween(quit_btn)
		quit_btn.pressed.connect(func(): get_tree().quit())
		_main_actions_vb.add_child(quit_btn)

	# Sub-panel drawer (Co-op / Fortschritt / Einstellungen)
	_subpanel_wrap = PanelContainer.new()
	_subpanel_wrap.theme_type_variation = &"SlateModalPanel"
	_subpanel_wrap.visible = false
	_subpanel_wrap.custom_minimum_size = Vector2(460, 410)
	_subpanel_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_child(_subpanel_wrap)

	var sp_vb := VBoxContainer.new()
	sp_vb.add_theme_constant_override("separation", 10)
	_subpanel_wrap.add_child(sp_vb)

	var sp_hdr := HBoxContainer.new()
	sp_vb.add_child(sp_hdr)

	_subpanel_title = Label.new()
	_subpanel_title.theme_type_variation = &"MonoTelemetry"
	_subpanel_title.add_theme_color_override("font_color", TCGFactoryTheme.COL_OFFWHITE)
	_subpanel_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp_hdr.add_child(_subpanel_title)

	var back_btn := Button.new()
	back_btn.text = "ZURUECK"
	back_btn.theme_type_variation = &"UtilityFlatButton"
	_attach_press_tween(back_btn)
	back_btn.pressed.connect(_close_subpanel)
	sp_hdr.add_child(back_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sp_vb.add_child(scroll)

	_subpanel_body = VBoxContainer.new()
	_subpanel_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_subpanel_body.add_theme_constant_override("separation", 10)
	scroll.add_child(_subpanel_body)


func _populate_ticket() -> void:
	if _has_save:
		var bp := GameState.get_binder_progress()
		_ticket_status_lbl.text = "AKTIVER SPIELSTAND"
		_edition_lbl.text = "EDITION #%d // SET %d / %d" % [GameState.edition_number, bp["unlocked"], bp["total"]]
		var rem_str := GameState.format_meters(GameState.jumbo_roll_remaining)
		_spool_value_lbl.text = rem_str
		_spool_bar.max_value = float(GameState.get_jumbo_roll_capacity())
		_spool_bar.value = float(GameState.jumbo_roll_remaining)
		_money_val_lbl.text = "%.2f EUR" % GameState.money
		_sold_val_lbl.text = "%d Karten" % GameState.total_cards_sold

		_continue_btn.disabled = false
		_continue_btn.text = "FABRIK FORTSETZEN\nRest: %s" % rem_str
		_continue_btn.theme_type_variation = &"PrimaryStampButton"
		_new_game_btn.theme_type_variation = &"SecondaryOutlineButton"
	else:
		_ticket_status_lbl.text = "NEUER DRUCKAUFTRAG"
		_edition_lbl.text = "EDITION #1 // SET 0 / 5"
		var base_cap := GameState.get_jumbo_roll_capacity(0)
		var cap_str := GameState.format_meters(base_cap)
		_spool_value_lbl.text = cap_str
		_spool_bar.max_value = float(base_cap)
		_spool_bar.value = float(base_cap)
		_money_val_lbl.text = "0.00 EUR"
		_sold_val_lbl.text = "0 Karten"

		_continue_btn.disabled = true
		_continue_btn.text = "FABRIK FORTSETZEN\nKein Spielstand"
		_continue_btn.theme_type_variation = &"SecondaryOutlineButton"
		_new_game_btn.theme_type_variation = &"PrimaryStampButton"


func _wire_signals() -> void:
	_continue_btn.pressed.connect(func(): continue_pressed.emit())
	_new_game_btn.pressed.connect(func(): new_game_pressed.emit())
	_coop_btn.pressed.connect(func(): coop_pressed.emit())
	_progress_btn.pressed.connect(func(): progress_pressed.emit())
	_settings_btn.pressed.connect(func(): settings_pressed.emit())
	_fullscreen_btn.pressed.connect(_toggle_fullscreen_quick)

	continue_pressed.connect(_on_continue_flow)
	new_game_pressed.connect(_on_new_game_flow)
	coop_pressed.connect(_open_coop_subpanel)
	progress_pressed.connect(_open_progress_subpanel)
	settings_pressed.connect(_open_settings_subpanel)


func _attach_press_tween(btn: Button) -> void:
	btn.button_down.connect(func():
		btn.pivot_offset = btn.size * 0.5
		var tw := create_tween()
		tw.tween_property(btn, "scale", Vector2(0.97, 0.97), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)
	btn.button_up.connect(func():
		btn.pivot_offset = btn.size * 0.5
		var tw := create_tween()
		tw.tween_property(btn, "scale", Vector2.ONE, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)


func _on_continue_flow() -> void:
	if not _has_save:
		return
	GameState.load_game()
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _on_new_game_flow() -> void:
	if _has_save and not _reset_confirm:
		_reset_confirm = true
		_new_game_btn.text = "BESTAETIGEN?"
		return
	GameState.reset_save()
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _clear_subpanel() -> void:
	for c in _subpanel_body.get_children():
		c.queue_free()


func _open_subpanel(title_text: String) -> void:
	_clear_subpanel()
	_subpanel_title.text = title_text
	_main_actions_vb.visible = false
	_subpanel_wrap.visible = true


func _close_subpanel() -> void:
	_subpanel_wrap.visible = false
	_main_actions_vb.visible = true
	_reset_confirm = false
	_new_game_btn.text = "NEUES SPIEL"


func _open_coop_subpanel() -> void:
	_open_subpanel("CO-OP LOBBY")

	_coop_status_lbl = Label.new()
	_coop_status_lbl.text = "Raum erstellen oder mit Code beitreten"
	_coop_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_coop_status_lbl.theme_type_variation = &"MonoTelemetry"
	_coop_status_lbl.add_theme_color_override("font_color", TCGFactoryTheme.COL_OFFWHITE)
	_subpanel_body.add_child(_coop_status_lbl)

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 8)
	_subpanel_body.add_child(name_row)
	var name_lbl := Label.new()
	name_lbl.text = "NAME"
	name_lbl.custom_minimum_size = Vector2(72, 0)
	name_lbl.theme_type_variation = &"MonoTelemetry"
	name_lbl.add_theme_color_override("font_color", TCGFactoryTheme.COL_OFFWHITE)
	name_row.add_child(name_lbl)
	_coop_name_edit = LineEdit.new()
	_coop_name_edit.text = NetworkManager.player_name
	_coop_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_coop_name_edit.max_length = 20
	name_row.add_child(_coop_name_edit)

	var url_row := HBoxContainer.new()
	url_row.add_theme_constant_override("separation", 8)
	_subpanel_body.add_child(url_row)
	var url_lbl := Label.new()
	url_lbl.text = "SERVER"
	url_lbl.custom_minimum_size = Vector2(72, 0)
	url_lbl.theme_type_variation = &"MonoTelemetry"
	url_lbl.add_theme_color_override("font_color", TCGFactoryTheme.COL_OFFWHITE)
	url_row.add_child(url_lbl)
	_coop_url_edit = LineEdit.new()
	_coop_url_edit.text = NetworkManager.get_default_ws_url()
	_coop_url_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	url_row.add_child(_coop_url_edit)

	var create_btn := Button.new()
	create_btn.text = "RAUM ERSTELLEN (HOST)"
	create_btn.custom_minimum_size = Vector2(0, 44)
	create_btn.theme_type_variation = &"PrimaryStampButton"
	_attach_press_tween(create_btn)
	create_btn.pressed.connect(func():
		_coop_status_lbl.text = "Erstelle Raum..."
		NetworkManager.create_room(_coop_name_edit.text, _coop_url_edit.text)
	)
	_subpanel_body.add_child(create_btn)

	var join_row := HBoxContainer.new()
	join_row.add_theme_constant_override("separation", 8)
	_subpanel_body.add_child(join_row)
	_coop_code_edit = LineEdit.new()
	_coop_code_edit.placeholder_text = "CODE (z.B. AB12)"
	_coop_code_edit.custom_minimum_size = Vector2(160, 40)
	_coop_code_edit.max_length = 8
	join_row.add_child(_coop_code_edit)

	var join_btn := Button.new()
	join_btn.text = "BEITRETEN"
	join_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join_btn.custom_minimum_size = Vector2(0, 40)
	join_btn.theme_type_variation = &"SecondaryOutlineButton"
	_attach_press_tween(join_btn)
	join_btn.pressed.connect(func():
		_coop_status_lbl.text = "Trete Raum bei..."
		NetworkManager.join_room(_coop_code_edit.text, _coop_name_edit.text, _coop_url_edit.text)
	)
	join_row.add_child(join_btn)


func _open_progress_subpanel() -> void:
	_open_subpanel("FORTSCHRITT")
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
		var hb := HBoxContainer.new()
		_subpanel_body.add_child(hb)
		var k := Label.new()
		k.text = r[0]
		k.theme_type_variation = &"MonoTelemetry"
		k.add_theme_color_override("font_color", TCGFactoryTheme.COL_SLATE_BORDER)
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(k)
		var v := Label.new()
		v.text = r[1]
		v.theme_type_variation = &"MonoTelemetry"
		v.add_theme_color_override("font_color", TCGFactoryTheme.COL_OFFWHITE)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		hb.add_child(v)


func _open_settings_subpanel() -> void:
	_open_subpanel("EINSTELLUNGEN // HARDWARE & STEUERUNG")
	TCGFactoryTheme.build_settings_section(_subpanel_body)


func _toggle_fullscreen_quick() -> void:
	var is_fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	GameState.set_resolution_preset("auto" if is_fs else "fullscreen")


func _on_settings_changed() -> void:
	_refresh_hw_badge()
	_update_responsive_layout()


func _refresh_hw_badge() -> void:
	var hw := GameState.detect_hardware_profile()
	var ctrl := "TOUCH" if GameState.is_touch_controls() else "MAUS+TASTATUR"
	var rs := int(round(GameState.get_effective_render_scale() * 100.0))
	var vp: Vector2i = hw.get("viewport_size", Vector2i(1280, 720))
	if _hw_badge_lbl != null:
		_hw_badge_lbl.text = "%s  |  %dx%d  |  3D %d%%" % [ctrl, vp.x, vp.y, rs]
	if _fullscreen_btn != null:
		var is_fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		_fullscreen_btn.text = "FENSTER" if is_fs else "VOLLBILD"


func _update_responsive_layout() -> void:
	if _columns_box == null or get_viewport() == null:
		return
	var vp_size := get_viewport().get_visible_rect().size
	var narrow := vp_size.x > 0.0 and vp_size.x < 940.0
	_columns_box.vertical = narrow
	_columns_box.add_theme_constant_override("separation", 20 if narrow else 36)
	var col_w := clampf(vp_size.x - 48.0, 300.0, 460.0) if narrow else 460.0
	if _ticket_panel != null:
		_ticket_panel.custom_minimum_size = Vector2(col_w if narrow else 400.0, 360.0 if narrow else 440.0)
	if _right_vb != null:
		_right_vb.custom_minimum_size = Vector2(col_w, 380.0 if narrow else 440.0)
	if _subpanel_wrap != null:
		_subpanel_wrap.custom_minimum_size = Vector2(col_w, 380.0 if narrow else 410.0)


func _on_coop_connection_changed(connected: bool) -> void:
	if not connected:
		return
	if NetworkManager.is_host and FileAccess.file_exists(GameState.SAVE_PATH):
		GameState.load_game()
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _on_coop_error(msg: String) -> void:
	if _coop_status_lbl != null:
		_coop_status_lbl.text = "FEHLER: " + msg
		_coop_status_lbl.add_theme_color_override("font_color", TCGFactoryTheme.COL_PRESS_ACCENT)
