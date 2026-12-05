extends Control

const UIThemeScript = preload("res://scripts/ui_theme.gd")

var _reset_confirm: bool = false
var _new_game_btn: Button = null
var _tab_buttons: Dictionary = {}
var _views: Dictionary = {}
var _active_tab: String = "play"

var _coop_status_lbl: Label = null
var _coop_name_edit: LineEdit = null
var _coop_url_edit: LineEdit = null
var _coop_code_edit: LineEdit = null


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build_ui()
	NetworkManager.connection_changed.connect(_on_coop_connection_changed)
	NetworkManager.room_error.connect(_on_coop_error)


func _exit_tree() -> void:
	if NetworkManager.connection_changed.is_connected(_on_coop_connection_changed):
		NetworkManager.connection_changed.disconnect(_on_coop_connection_changed)
	if NetworkManager.room_error.is_connected(_on_coop_error):
		NetworkManager.room_error.disconnect(_on_coop_error)


func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = UIThemeScript.BG_DEEP
	add_child(bg)

	# Subtle decorative top accent strip
	var top_glow := ColorRect.new()
	top_glow.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_glow.offset_bottom = 4
	top_glow.color = UIThemeScript.ACCENT_CYAN
	add_child(top_glow)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var shell := PanelContainer.new()
	shell.custom_minimum_size = Vector2(560, 0)
	shell.add_theme_stylebox_override("panel", UIThemeScript.make_panel_sb(UIThemeScript.BG_PANEL, UIThemeScript.BORDER_BRIGHT, 18, 26, 22, 2))
	center.add_child(shell)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 16)
	shell.add_child(root_vb)

	# Header
	var header_vb := VBoxContainer.new()
	header_vb.add_theme_constant_override("separation", 3)
	root_vb.add_child(header_vb)

	var title := Label.new()
	title.text = "TCG FACTORY"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", UIThemeScript.TEXT_PRIMARY)
	header_vb.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Sammelkarten-Produktion  •  Automatisierung  •  Tycoon"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 13)
	subtitle.add_theme_color_override("font_color", UIThemeScript.ACCENT_CYAN)
	header_vb.add_child(subtitle)

	# Tab Navigation Bar
	var nav_bar := HBoxContainer.new()
	nav_bar.add_theme_constant_override("separation", 8)
	nav_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	root_vb.add_child(nav_bar)

	var tabs := [
		["play", "Spielen", UIThemeScript.ACCENT_GREEN],
		["coop", "Co-op", UIThemeScript.ACCENT_CYAN],
		["progression", "Fortschritt", UIThemeScript.ACCENT_GOLD],
		["settings", "Einstellungen", UIThemeScript.ACCENT_AMBER],
	]
	for t in tabs:
		var tid: String = t[0]
		var tlabel: String = t[1]
		var tcol: Color = t[2]
		var b := Button.new()
		b.text = tlabel
		b.custom_minimum_size = Vector2(114, 36)
		b.add_theme_font_size_override("font_size", 13)
		b.pressed.connect(_select_tab.bind(tid))
		nav_bar.add_child(b)
		_tab_buttons[tid] = {"btn": b, "accent": tcol}

	var sep := HSeparator.new()
	sep.modulate = Color(1, 1, 1, 0.25)
	root_vb.add_child(sep)

	# Content Area
	_build_play_view(root_vb)
	_build_coop_view(root_vb)
	_build_progression_view(root_vb)
	_build_settings_view(root_vb)

	_select_tab("play")


func _select_tab(tid: String) -> void:
	_active_tab = tid
	for k in _views.keys():
		_views[k].visible = (k == tid)
	for k in _tab_buttons.keys():
		var info: Dictionary = _tab_buttons[k]
		UIThemeScript.style_pill_button(info["btn"], info["accent"], k == tid)


func _build_play_view(parent: VBoxContainer) -> void:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	parent.add_child(vb)
	_views["play"] = vb

	var has_save := FileAccess.file_exists(GameState.SAVE_PATH)
	if has_save:
		var summary := PanelContainer.new()
		summary.add_theme_stylebox_override("panel", UIThemeScript.make_panel_sb(UIThemeScript.BG_CARD, Color(UIThemeScript.ACCENT_GREEN.r, UIThemeScript.ACCENT_GREEN.g, UIThemeScript.ACCENT_GREEN.b, 0.45), 12, 14, 12, 1))
		vb.add_child(summary)

		var s_hb := HBoxContainer.new()
		s_hb.add_theme_constant_override("separation", 12)
		summary.add_child(s_hb)
		s_hb.add_child(UIThemeScript.make_stat_card("Guthaben", "%.0f €" % GameState.money, UIThemeScript.ACCENT_GOLD))
		s_hb.add_child(UIThemeScript.make_stat_card("Edition", "#%d  (★ %d)" % [GameState.edition_number, GameState.edition_stars], UIThemeScript.ACCENT_PURPLE))
		s_hb.add_child(UIThemeScript.make_stat_card("Verkauft", "%d Karten" % GameState.total_cards_sold, UIThemeScript.ACCENT_GREEN))

		var continue_btn := Button.new()
		continue_btn.text = "Fabrik fortsetzen"
		continue_btn.custom_minimum_size = Vector2(0, 50)
		continue_btn.add_theme_font_size_override("font_size", 18)
		UIThemeScript.style_button(continue_btn, UIThemeScript.ACCENT_GREEN, 12)
		continue_btn.pressed.connect(_on_continue_pressed)
		vb.add_child(continue_btn)

		_new_game_btn = Button.new()
		_new_game_btn.text = "Neues Spiel starten"
		_new_game_btn.custom_minimum_size = Vector2(0, 42)
		_new_game_btn.add_theme_font_size_override("font_size", 14)
		UIThemeScript.style_button(_new_game_btn, UIThemeScript.ACCENT_RED, 10)
		_new_game_btn.pressed.connect(_on_new_game_pressed)
		vb.add_child(_new_game_btn)
	else:
		var intro := Label.new()
		intro.text = "Starte deine eigene Sammelkarten-Fabrik: von der Riesen-Papierrolle bis zur vollautomatischen Booster-Produktion."
		intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		intro.add_theme_font_size_override("font_size", 13)
		intro.add_theme_color_override("font_color", UIThemeScript.TEXT_SECONDARY)
		vb.add_child(intro)

		var play_btn := Button.new()
		play_btn.text = "Neues Spiel starten"
		play_btn.custom_minimum_size = Vector2(0, 52)
		play_btn.add_theme_font_size_override("font_size", 18)
		UIThemeScript.style_button(play_btn, UIThemeScript.ACCENT_GREEN, 12)
		play_btn.pressed.connect(_on_continue_pressed)
		vb.add_child(play_btn)

	if OS.get_name() != "Web":
		var quit_btn := Button.new()
		quit_btn.text = "Spiel beenden"
		quit_btn.custom_minimum_size = Vector2(0, 38)
		quit_btn.add_theme_font_size_override("font_size", 13)
		UIThemeScript.style_button(quit_btn, UIThemeScript.ACCENT_SLATE, 10)
		quit_btn.pressed.connect(func(): get_tree().quit())
		vb.add_child(quit_btn)


func _build_coop_view(parent: VBoxContainer) -> void:
	var vb := VBoxContainer.new()
	vb.visible = false
	vb.add_theme_constant_override("separation", 10)
	parent.add_child(vb)
	_views["coop"] = vb

	_coop_status_lbl = Label.new()
	_coop_status_lbl.text = "Co-op Raum erstellen oder mit Raum-Code beitreten"
	_coop_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_coop_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_coop_status_lbl.add_theme_font_size_override("font_size", 13)
	_coop_status_lbl.add_theme_color_override("font_color", UIThemeScript.TEXT_SECONDARY)
	vb.add_child(_coop_status_lbl)

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 8)
	vb.add_child(name_row)
	var name_lbl := Label.new()
	name_lbl.text = "Name:"
	name_lbl.custom_minimum_size = Vector2(72, 0)
	name_lbl.add_theme_font_size_override("font_size", 13)
	name_row.add_child(name_lbl)
	_coop_name_edit = LineEdit.new()
	_coop_name_edit.text = NetworkManager.player_name
	_coop_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_coop_name_edit.max_length = 20
	UIThemeScript.style_line_edit(_coop_name_edit, UIThemeScript.ACCENT_CYAN)
	name_row.add_child(_coop_name_edit)

	var url_row := HBoxContainer.new()
	url_row.add_theme_constant_override("separation", 8)
	vb.add_child(url_row)
	var url_lbl := Label.new()
	url_lbl.text = "Server:"
	url_lbl.custom_minimum_size = Vector2(72, 0)
	url_lbl.add_theme_font_size_override("font_size", 13)
	url_row.add_child(url_lbl)
	_coop_url_edit = LineEdit.new()
	_coop_url_edit.text = NetworkManager.get_default_ws_url()
	_coop_url_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIThemeScript.style_line_edit(_coop_url_edit, UIThemeScript.ACCENT_CYAN)
	url_row.add_child(_coop_url_edit)

	var create_btn := Button.new()
	create_btn.text = "Raum erstellen (Host)"
	create_btn.custom_minimum_size = Vector2(0, 44)
	create_btn.add_theme_font_size_override("font_size", 15)
	UIThemeScript.style_button(create_btn, UIThemeScript.ACCENT_GREEN, 10)
	create_btn.pressed.connect(func():
		_coop_status_lbl.text = "Erstelle Raum..."
		_coop_status_lbl.add_theme_color_override("font_color", UIThemeScript.ACCENT_CYAN)
		NetworkManager.create_room(_coop_name_edit.text, _coop_url_edit.text)
	)
	vb.add_child(create_btn)

	var join_row := HBoxContainer.new()
	join_row.add_theme_constant_override("separation", 8)
	vb.add_child(join_row)
	_coop_code_edit = LineEdit.new()
	_coop_code_edit.placeholder_text = "CODE (z.B. AB12)"
	_coop_code_edit.custom_minimum_size = Vector2(180, 40)
	_coop_code_edit.max_length = 8
	UIThemeScript.style_line_edit(_coop_code_edit, UIThemeScript.ACCENT_CYAN)
	join_row.add_child(_coop_code_edit)

	var join_btn := Button.new()
	join_btn.text = "Beitreten"
	join_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join_btn.custom_minimum_size = Vector2(0, 40)
	join_btn.add_theme_font_size_override("font_size", 15)
	UIThemeScript.style_button(join_btn, UIThemeScript.ACCENT_CYAN, 10)
	join_btn.pressed.connect(func():
		_coop_status_lbl.text = "Trete Raum bei..."
		_coop_status_lbl.add_theme_color_override("font_color", UIThemeScript.ACCENT_CYAN)
		NetworkManager.join_room(_coop_code_edit.text, _coop_name_edit.text, _coop_url_edit.text)
	)
	join_row.add_child(join_btn)


func _build_progression_view(parent: VBoxContainer) -> void:
	var scroll := ScrollContainer.new()
	scroll.visible = false
	scroll.custom_minimum_size = Vector2(0, 320)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	_views["progression"] = scroll

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	scroll.add_child(vb)
	UIThemeScript.build_progression_section(vb)


func _build_settings_view(parent: VBoxContainer) -> void:
	var scroll := ScrollContainer.new()
	scroll.visible = false
	scroll.custom_minimum_size = Vector2(0, 340)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	_views["settings"] = scroll

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	scroll.add_child(vb)
	UIThemeScript.build_settings_section(vb)


func _on_coop_connection_changed(connected: bool) -> void:
	if not connected:
		return
	if NetworkManager.is_host and FileAccess.file_exists(GameState.SAVE_PATH):
		GameState.load_game()
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _on_coop_error(msg: String) -> void:
	if _coop_status_lbl != null:
		_coop_status_lbl.text = "Fehler: " + msg
		_coop_status_lbl.add_theme_color_override("font_color", UIThemeScript.ACCENT_RED)


func _on_continue_pressed() -> void:
	GameState.load_game()
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _on_new_game_pressed() -> void:
	if not _reset_confirm:
		_reset_confirm = true
		if _new_game_btn != null:
			_new_game_btn.text = "Wirklich alles zurücksetzen? (Nochmal klicken)"
		return
	GameState.reset_save()
	get_tree().change_scene_to_file("res://scenes/main.tscn")
