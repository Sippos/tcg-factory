extends CanvasLayer

const PlayerScript = preload("res://scripts/player.gd")

var _player = null

var _stats_panel: PanelContainer
var _money_label: Label
var _edition_label: Label
var _paper_roll_panel: PanelContainer
var _paper_roll_title: Label
var _paper_roll_label: Label
var _paper_roll_bar: ProgressBar
var _reset_confirm: bool = false
var _last_money: float = -1.0
var _crosshair: Panel
var _prompt_panel: PanelContainer
var _prompt_label: Label
var _station_hint_panel: PanelContainer
var _station_hint_label: Label
var _toast_label: Label
var _toast_timer: float = 0.0

var _flash_border: ReferenceRect
var _flash_tween: Tween
var _feedback_panel: PanelContainer
var _feedback_label: Label
var _feedback_tween: Tween

var _minigame_panel: PanelContainer
var _minigame_title: Label
var _minigame_steps_box: HBoxContainer
var _minigame_progress: ProgressBar
var _minigame_instruction: Label
var _minigame_action_btn: Button
var _minigame_action_held: bool = false
var _minigame_take_btn: Button
var _minigame_take_cb: Callable = Callable()

var _upgrade_panel: PanelContainer
var _upgrade_status_lbl: Label
var _upgrade_buttons: Dictionary = {}
var _upgrade_tab_scroll: ScrollContainer
var _prestige_tab_scroll: ScrollContainer
var _prestige_info_lbl: Label
var _prestige_stars_lbl: Label
var _prestige_btn: Button
var _prestige_buttons: Dictionary = {}

var _hand_craft_panel: PanelContainer
var _hand_craft_label: Label
var _hand_craft_btn: Button

var _hc_modal: PanelContainer
var _hc_title: Label
var _hc_instruction: Label
var _hc_color_row: HBoxContainer
var _hc_progress_bar: ProgressBar
var _hc_canvas: Control
var _hc_mode: int = -1 # 0=paint, 1=cut_sheet, 2=cut_strip
var _hc_from_table: bool = false
var _hc_active_station = null
var _hc_3d_rig: Node3D = null
var _hc_dragging: bool = false
var _hc_completing: bool = false
var _hc_draw_progress: float = 0.0
var _hc_card_images: Array[Image] = []
var _hc_card_textures: Array[ImageTexture] = []
var _hc_card_progress: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _hc_cursor_pos: Vector2 = Vector2(180, 180)
var _hc_cut_progress: float = 0.0
var _hc_cut_step: int = 0
var _hc_cut_total: int = 1
var _hc_strip_phase: int = 0 # 0=cut center, 1=trim 4 outer blank edges, 2=trim 8 corners
var _hc_edges_trimmed: Array[bool] = [false, false, false, false] # top, bottom, left, right
var _hc_corners_trimmed: Array[bool] = [false, false, false, false, false, false, false, false]
var _hc_dev_accum: float = 0.0
var _hc_dev_samples: int = 0
var _hc_accuracy: float = 1.0
var _hc_split_anim: float = 0.0
var _hc_last_tick: float = 0.0
var _hc_last_pos: Vector2 = Vector2.ZERO

var _motif_panel: PanelContainer
var _motif_active_lbl: Label
var _motif_draw_box: VBoxContainer
var _motif_toggle_btn: Button
var _motif_grid: GridContainer
var _motif_cells: Array[ColorRect] = []
var _motif_design_row: HBoxContainer
var _is_painting: bool = false

var _touch_enabled: bool = false
var _touch_fps_layer: Control
var _joy_base: Panel
var _joy_knob: Panel
var _joy_finger_id: int = -1
var _joy_center: Vector2 = Vector2.ZERO
var _joy_radius: float = 56.0
var _look_finger_id: int = -1
var _touch_interact_btn: Button
var _touch_take_btn: Button
var _open_pack_btn: Button
var _pack_open_panel: PanelContainer
var _pack_cards_row: HBoxContainer
var _pack_summary_lbl: Label
var _pack_again_btn: Button
var _pack_reveal_all_btn: Button
var _pack_card_flip_fns: Array[Callable] = []
var _primary_prompt_text: String = ""
var _secondary_prompt_text: String = ""
var _touch_build_btn: Button
var _touch_vacuum_btn: Button
var _touch_vacuum_hold_btn: Button
var _touch_back_btn: Button

var _placement_panel: PanelContainer
var _placement_label: Label
var _place_rotate_btn: Button
var _place_confirm_btn: Button
var _place_cancel_btn: Button

var _build_edit_panel: PanelContainer
var _build_edit_label: Label
var _build_move_btn: Button
var _build_power_btn: Button
var _build_power_lbl: Label
var _build_replace_btn: Button
var _build_sell_btn: Button
var _build_demolish_btn: Button
var _build_cursor_btn: Button
var _build_dock_tabs: Array[Button] = []
var _build_dock_tab: int = 0
var _build_dock_grid: HBoxContainer
var _build_dock_scroll: ScrollContainer
var _build_dock_entries: Array = []
var _build_demolish_active: bool = false
var _build_cursor_unlocked: bool = false
var _build_target_has: bool = false
var _build_target_name: String = ""
var _upgrade_intern_tab_btn: Button
var _intern_panel: PanelContainer
var _intern_header_lbl: Label
var _intern_reroll_btn: Button
var _intern_cand_row: HBoxContainer
var _intern_roster_vb: VBoxContainer
var _build_edit_uid: String = ""
var _replace_panel: PanelContainer
var _replace_list: VBoxContainer

var _terminal_panel: PanelContainer
var _terminal_buttons: Dictionary = {}

var _catalog_panel: PanelContainer
var _catalog_list: VBoxContainer
var _catalog_rotate_btn: Button
var _catalog_mix_btn: Button
var _catalog_name_edit: LineEdit
var _catalog_elem_opt: OptionButton
var _catalog_new_rare_btn: Button
var _catalog_new_leg_btn: Button
var _catalog_new_mythic_btn: Button
var _binder_summary_lbl: Label

var _skill_canvas: Control
var _skill_edges: Array = []

var _finale_panel: PanelContainer
var _finale_stats_lbl: Label

var _home_btn: Button
var _ingame_menu_panel: PanelContainer
var _ingame_menu_tabs: Dictionary = {}
var _ingame_menu_views: Dictionary = {}
var _ingame_prog_vb: VBoxContainer
var _ingame_save_btn: Button
var _coop_panel: PanelContainer
var _coop_name_edit: LineEdit
var _coop_code_edit: LineEdit
var _coop_url_edit: LineEdit
var _coop_status_lbl: Label
var _coop_peers_lbl: Label
var _coop_create_btn: Button
var _coop_join_btn: Button
var _coop_leave_btn: Button


func _ready() -> void:
	_touch_enabled = GameState.is_touch_controls()
	_build_ui()
	GameState.apply_display_settings()
	GameState.state_changed.connect(_refresh_stats)
	GameState.motif_updated.connect(_refresh_motif)
	GameState.catalog_updated.connect(_refresh_catalog)
	GameState.toast_message.connect(_show_toast)
	GameState.action_feedback.connect(_on_action_feedback)
	GameState.finale_reached.connect(_on_finale_reached)
	GameState.settings_changed.connect(_on_settings_changed)
	GameState.interns_changed.connect(_refresh_intern_panel)
	if get_viewport() != null:
		get_viewport().size_changed.connect(_layout_build_edit_panel)
		get_viewport().size_changed.connect(_layout_upgrade_panel)
	NetworkManager.room_updated.connect(_refresh_coop_panel)
	NetworkManager.connection_changed.connect(func(_c): _refresh_coop_panel())
	NetworkManager.room_error.connect(_on_coop_error)
	_refresh_stats()
	_refresh_motif()
	_refresh_catalog()
	on_player_mode_changed(PlayerScript.Mode.FPS)


func set_player(player) -> void:
	_player = player


func _on_settings_changed() -> void:
	_touch_enabled = GameState.is_touch_controls()
	if _player != null:
		on_player_mode_changed(_player.mode)


var _ui_sprite_cache: Dictionary = {}


func _get_ui_sprite(id: String) -> Texture2D:
	if _ui_sprite_cache.has(id):
		return _ui_sprite_cache[id]
	var sprite_name := ""
	match id:
		"buy_craft_table": sprite_name = "craft_table"
		"buy_print_table", "print_speed", "sheet_size": sprite_name = "print_station"
		"buy_cut_table", "miscut_collector": sprite_name = "cut_table"
		"buy_punch_table", "jam_reduction": sprite_name = "punch_table"
		"buy_sort_table": sprite_name = "sort_table"
		"buy_grading_table": sprite_name = "grading_table"
		"buy_holo_table": sprite_name = "holo_table"
		"buy_booster_table", "booster_foil": sprite_name = "booster_table"
		"buy_basket", "vacuum_collector": sprite_name = "basket"
		"buy_jumbo_roll": sprite_name = "jumbo_roll"
		"buy_offset_press": sprite_name = "offset_press"
		"buy_hydraulic_punch": sprite_name = "hydraulic_punch"
		"carry_tier": sprite_name = "paper_rack"
		"card_value", "unlock_rare", "unlock_legendary", "unlock_mythic": sprite_name = "card_terminal"
		"marketing": sprite_name = "master_press"
		"expand_hall": sprite_name = "shipping_crate"
		"buy_conveyor", "conveyor_speed", "buy_splitter", "buy_merger": sprite_name = "terminal_station"
		"buy_generator", "buy_power_line", "power_capacity", "power_efficiency": sprite_name = "overdrive_lever"
	if sprite_name.is_empty():
		return null
	var path := "res://assets/sprites/machines/%s.png" % sprite_name
	if not ResourceLoader.exists(path):
		return null
	var tex := load(path) as Texture2D
	_ui_sprite_cache[id] = tex
	return tex


func _build_ui() -> void:
	var root := Control.new()
	root.theme = TCGFactoryTheme.build()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Top-left cardstock cash ledger
	_stats_panel = PanelContainer.new()
	_stats_panel.position = Vector2(18, 16)
	_stats_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stats_panel.theme_type_variation = &"HudLedgerPanel"
	root.add_child(_stats_panel)

	_money_label = Label.new()
	_money_label.theme_type_variation = &"InkValueLarge"
	_stats_panel.add_child(_money_label)

	# Top-middle Giant Paper Roll vermilion spool bar with meter readout inside
	_paper_roll_panel = null
	_paper_roll_title = null
	_paper_roll_bar = ProgressBar.new()
	_paper_roll_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_paper_roll_bar.offset_left = -150
	_paper_roll_bar.offset_right = 150
	_paper_roll_bar.offset_top = 16
	_paper_roll_bar.offset_bottom = 44
	_paper_roll_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper_roll_bar.min_value = 0.0
	_paper_roll_bar.max_value = 100.0
	_paper_roll_bar.value = 100.0
	_paper_roll_bar.show_percentage = false
	_paper_roll_bar.theme_type_variation = &"PaperSpoolBar"
	root.add_child(_paper_roll_bar)

	_paper_roll_label = Label.new()
	_paper_roll_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_paper_roll_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_paper_roll_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_paper_roll_label.theme_type_variation = &"MonoTelemetry"
	_paper_roll_label.add_theme_font_size_override("font_size", 14)
	_paper_roll_label.add_theme_color_override("font_color", TCGFactoryTheme.COL_OFFWHITE)
	_paper_roll_label.add_theme_color_override("font_outline_color", TCGFactoryTheme.COL_INK)
	_paper_roll_label.add_theme_constant_override("outline_size", 3)
	_paper_roll_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper_roll_bar.add_child(_paper_roll_label)

	_home_btn = Button.new()
	_home_btn.text = "MENU [ESC]"
	_home_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_home_btn.offset_left = -126
	_home_btn.offset_right = -18
	_home_btn.offset_top = 16
	_home_btn.offset_bottom = 52
	_home_btn.theme_type_variation = &"SecondaryOutlineButton"
	_home_btn.pressed.connect(toggle_ingame_menu)
	root.add_child(_home_btn)

	# Sharp pressroom crosshair dot
	_crosshair = Panel.new()
	_crosshair.size = Vector2(6, 6)
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair.offset_left = -3
	_crosshair.offset_top = -3
	_crosshair.offset_right = 3
	_crosshair.offset_bottom = 3
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crosshair.theme_type_variation = &"CrosshairDot"
	root.add_child(_crosshair)

	# Contextual interaction prompt
	_prompt_panel = PanelContainer.new()
	_prompt_panel.set_anchors_preset(Control.PRESET_CENTER)
	_prompt_panel.offset_left = -160
	_prompt_panel.offset_right = 160
	_prompt_panel.offset_top = 20
	_prompt_panel.offset_bottom = 48
	_prompt_panel.visible = false
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.theme_type_variation = &"SlateHudPanel"
	root.add_child(_prompt_panel)

	_prompt_label = Label.new()
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt_label.theme_type_variation = &"MonoTelemetry"
	_prompt_label.add_theme_color_override("font_color", TCGFactoryTheme.COL_OFFWHITE)
	_prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.add_child(_prompt_label)

	# Station hint banner (fallback)
	_station_hint_panel = PanelContainer.new()
	_station_hint_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_station_hint_panel.offset_left = -240
	_station_hint_panel.offset_right = 240
	_station_hint_panel.offset_top = 52
	_station_hint_panel.offset_bottom = 86
	_station_hint_panel.visible = false
	_station_hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_station_hint_panel.theme_type_variation = &"SlateHudPanel"
	root.add_child(_station_hint_panel)

	_station_hint_label = Label.new()
	_station_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_station_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_station_hint_label.theme_type_variation = &"MonoTelemetry"
	_station_hint_label.add_theme_color_override("font_color", TCGFactoryTheme.COL_OFFWHITE)
	_station_hint_panel.add_child(_station_hint_label)

	# Toast label (sits cleanly above the bottom minigame bar)
	_toast_label = Label.new()
	_toast_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_toast_label.offset_left = -280
	_toast_label.offset_right = 280
	_toast_label.offset_top = -146
	_toast_label.offset_bottom = -118
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.theme_type_variation = &"MonoTelemetry"
	_toast_label.add_theme_font_size_override("font_size", 14)
	_toast_label.add_theme_color_override("font_color", TCGFactoryTheme.COL_CMYK_Y)
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_toast_label)

	# Top-middle notifications removed per UI rework (sales use yellow floating 3D text)
	_feedback_panel = null
	_feedback_label = null

	# Fullscreen flash border for tactile visual stimulation
	_flash_border = ReferenceRect.new()
	_flash_border.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_border.editor_only = false
	_flash_border.border_width = 6.0
	_flash_border.border_color = Color(TCGFactoryTheme.COL_CMYK_C.r, TCGFactoryTheme.COL_CMYK_C.g, TCGFactoryTheme.COL_CMYK_C.b, 0.0)
	root.add_child(_flash_border)

	_build_minigame_panel(root)
	_build_hand_craft_panel(root)
	_build_hand_craft_modal(root)
	_build_touch_controls(root)
	_build_motif_editor(root)
	_build_upgrade_panel(root)
	_build_terminal_panel(root)
	_build_intern_panel(root)
	_build_catalog_panel(root)
	_build_pack_open_panel(root)
	_build_finale_panel(root)
	_build_placement_panel(root)
	_build_build_edit_panel(root)
	_build_replace_panel(root)
	_build_coop_panel(root)
	_build_ingame_menu_panel(root)


func _build_minigame_panel(root: Control) -> void:
	_minigame_panel = PanelContainer.new()
	_minigame_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_minigame_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_minigame_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_minigame_panel.offset_left = -240
	_minigame_panel.offset_right = 240
	_minigame_panel.offset_top = -124
	_minigame_panel.offset_bottom = -16
	_minigame_panel.custom_minimum_size = Vector2(480, 0)
	_minigame_panel.visible = false
	_minigame_panel.theme_type_variation = &"SlateHudPanel"
	root.add_child(_minigame_panel)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 14)
	_minigame_panel.add_child(hbox)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 7)
	hbox.add_child(vbox)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	vbox.add_child(top_row)

	_minigame_title = Label.new()
	_minigame_title.text = "STATION"
	_minigame_title.theme_type_variation = &"MonoTelemetry"
	_minigame_title.add_theme_font_size_override("font_size", 14)
	_minigame_title.add_theme_color_override("font_color", TCGFactoryTheme.COL_OFFWHITE)
	top_row.add_child(_minigame_title)

	_minigame_steps_box = HBoxContainer.new()
	_minigame_steps_box.add_theme_constant_override("separation", 6)
	_minigame_steps_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_minigame_steps_box.alignment = BoxContainer.ALIGNMENT_END
	top_row.add_child(_minigame_steps_box)

	_minigame_progress = ProgressBar.new()
	_minigame_progress.custom_minimum_size = Vector2(0, 14)
	_minigame_progress.min_value = 0.0
	_minigame_progress.max_value = 100.0
	_minigame_progress.show_percentage = false
	_minigame_progress.theme_type_variation = &"SlateProgressBar"
	vbox.add_child(_minigame_progress)

	_minigame_instruction = Label.new()
	_minigame_instruction.add_theme_font_size_override("font_size", 13)
	_minigame_instruction.add_theme_color_override("font_color", TCGFactoryTheme.COL_CARDSTOCK_ALT)
	_minigame_instruction.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_minigame_instruction)

	_minigame_action_btn = Button.new()
	_minigame_action_btn.text = "DRUECKEN!"
	_minigame_action_btn.custom_minimum_size = Vector2(114, 62)
	_minigame_action_btn.theme_type_variation = &"PrimaryStampButton"
	_minigame_action_btn.visible = false
	_minigame_action_btn.button_down.connect(func(): _minigame_action_held = true)
	_minigame_action_btn.button_up.connect(func(): _minigame_action_held = false)
	hbox.add_child(_minigame_action_btn)

	_minigame_take_btn = Button.new()
	_minigame_take_btn.text = "NEHMEN"
	_minigame_take_btn.custom_minimum_size = Vector2(94, 62)
	_minigame_take_btn.theme_type_variation = &"SecondaryOutlineButton"
	_minigame_take_btn.visible = false
	_minigame_take_btn.pressed.connect(func():
		if _minigame_take_cb.is_valid():
			_minigame_take_cb.call()
	)
	hbox.add_child(_minigame_take_btn)


func _build_hand_craft_panel(root: Control) -> void:
	_hand_craft_panel = PanelContainer.new()
	_hand_craft_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hand_craft_panel.offset_left = -230
	_hand_craft_panel.offset_right = 230
	_hand_craft_panel.offset_top = -94
	_hand_craft_panel.offset_bottom = -18
	_hand_craft_panel.visible = false
	_hand_craft_panel.theme_type_variation = &"SlateHudPanel"
	root.add_child(_hand_craft_panel)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	_hand_craft_panel.add_child(hbox)

	_hand_craft_label = Label.new()
	_hand_craft_label.text = "[F] Handarbeit starten"
	_hand_craft_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hand_craft_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hand_craft_label.theme_type_variation = &"MonoTelemetry"
	_hand_craft_label.add_theme_font_size_override("font_size", 13)
	_hand_craft_label.add_theme_color_override("font_color", TCGFactoryTheme.COL_OFFWHITE)
	hbox.add_child(_hand_craft_label)

	_hand_craft_btn = Button.new()
	_hand_craft_btn.text = "WERKBANK [F]"
	_hand_craft_btn.custom_minimum_size = Vector2(138, 46)
	_hand_craft_btn.theme_type_variation = &"SecondaryOutlineButton"
	_hand_craft_btn.pressed.connect(_open_hand_craft_modal)
	hbox.add_child(_hand_craft_btn)


func _build_hand_craft_modal(root: Control) -> void:
	_hc_modal = PanelContainer.new()
	_hc_modal.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hc_modal.offset_left = -230
	_hc_modal.offset_right = 230
	_hc_modal.offset_top = -120
	_hc_modal.offset_bottom = -14
	_hc_modal.visible = false
	_hc_modal.theme_type_variation = &"SlateHudPanel"
	root.add_child(_hc_modal)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	_hc_modal.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)

	_hc_title = Label.new()
	_hc_title.text = "HANDARBEIT"
	_hc_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hc_title.theme_type_variation = &"MonoTelemetry"
	_hc_title.add_theme_font_size_override("font_size", 13)
	_hc_title.add_theme_color_override("font_color", TCGFactoryTheme.COL_OFFWHITE)
	header.add_child(_hc_title)

	var close_btn := Button.new()
	close_btn.text = "X"
	close_btn.custom_minimum_size = Vector2(32, 26)
	close_btn.theme_type_variation = &"UtilityFlatButton"
	close_btn.pressed.connect(_close_hand_craft_modal)
	header.add_child(close_btn)

	_hc_progress_bar = ProgressBar.new()
	_hc_progress_bar.custom_minimum_size = Vector2(0, 14)
	_hc_progress_bar.min_value = 0.0
	_hc_progress_bar.max_value = 100.0
	_hc_progress_bar.show_percentage = false
	_hc_progress_bar.theme_type_variation = &"SlateProgressBar"
	vbox.add_child(_hc_progress_bar)

	_hc_instruction = Label.new()
	_hc_instruction.text = ""
	_hc_instruction.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hc_instruction.add_theme_font_size_override("font_size", 12)
	_hc_instruction.add_theme_color_override("font_color", TCGFactoryTheme.COL_CARDSTOCK_ALT)
	vbox.add_child(_hc_instruction)

	_hc_color_row = HBoxContainer.new()
	_hc_color_row.add_theme_constant_override("separation", 6)
	_hc_color_row.visible = false
	vbox.add_child(_hc_color_row)
	var hc_colors := [
		TCGFactoryTheme.COL_CMYK_C,
		TCGFactoryTheme.COL_PRESS_ACCENT,
		TCGFactoryTheme.COL_CMYK_M,
		TCGFactoryTheme.COL_CMYK_Y,
		TCGFactoryTheme.COL_INK,
	]
	for c in hc_colors:
		var cb := Button.new()
		cb.custom_minimum_size = Vector2(30, 24)
		cb.flat = true
		var swatch := ColorRect.new()
		swatch.color = c
		swatch.set_anchors_preset(Control.PRESET_FULL_RECT)
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cb.add_child(swatch)
		cb.pressed.connect(func():
			GameState.motif_color = c
			if _hc_canvas != null:
				_hc_canvas.queue_redraw()
		)
		_hc_color_row.add_child(cb)
	var hc_rand_btn := Button.new()
	hc_rand_btn.text = "ZUFALL-MOTIV"
	hc_rand_btn.custom_minimum_size = Vector2(104, 24)
	hc_rand_btn.theme_type_variation = &"UtilityFlatButton"
	hc_rand_btn.pressed.connect(func():
		if _hc_3d_rig != null and _hc_3d_rig.has_method("randomize_all_cards"):
			_hc_3d_rig.randomize_all_cards()
		else:
			GameState.randomize_motif()
	)
	_hc_color_row.add_child(hc_rand_btn)

	_hc_canvas = Control.new()
	_hc_canvas.visible = false


func _build_motif_editor(root: Control) -> void:
	_motif_panel = PanelContainer.new()
	_motif_panel.position = Vector2(18, 72)
	_motif_panel.custom_minimum_size = Vector2(280, 0)
	_motif_panel.size = Vector2(280, 0)
	_motif_panel.visible = false
	_motif_panel.theme_type_variation = &"SlateModalPanel"
	root.add_child(_motif_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_motif_panel.add_child(vbox)

	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 8)
	vbox.add_child(header_row)

	var title_vb := VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.add_theme_constant_override("separation", 1)
	header_row.add_child(title_vb)

	var title := Label.new()
	title.text = "DRUCKPLATTE"
	title.theme_type_variation = &"MonoTelemetry"
	title.add_theme_color_override("font_color", TCGFactoryTheme.COL_SLATE_BORDER)
	title_vb.add_child(title)

	_motif_active_lbl = Label.new()
	_motif_active_lbl.text = "Aktives Motiv"
	_motif_active_lbl.clip_text = true
	_motif_active_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_motif_active_lbl.add_theme_font_size_override("font_size", 13)
	_motif_active_lbl.add_theme_color_override("font_color", TCGFactoryTheme.COL_OFFWHITE)
	title_vb.add_child(_motif_active_lbl)

	_motif_toggle_btn = Button.new()
	_motif_toggle_btn.text = "MALEN [+]"
	_motif_toggle_btn.custom_minimum_size = Vector2(88, 30)
	_motif_toggle_btn.theme_type_variation = &"SecondaryOutlineButton"
	_motif_toggle_btn.pressed.connect(func():
		if _motif_draw_box != null:
			_motif_draw_box.visible = not _motif_draw_box.visible
			_motif_toggle_btn.text = "MALEN [-]" if _motif_draw_box.visible else "MALEN [+]"
			_motif_panel.reset_size()
	)
	header_row.add_child(_motif_toggle_btn)

	var design_scroll := ScrollContainer.new()
	design_scroll.custom_minimum_size = Vector2(244, 74)
	design_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	design_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(design_scroll)

	_motif_design_row = HBoxContainer.new()
	_motif_design_row.add_theme_constant_override("separation", 6)
	design_scroll.add_child(_motif_design_row)

	_motif_draw_box = VBoxContainer.new()
	_motif_draw_box.add_theme_constant_override("separation", 8)
	_motif_draw_box.visible = false
	vbox.add_child(_motif_draw_box)

	var grid_frame := PanelContainer.new()
	grid_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid_frame.theme_type_variation = &"MatInsetPanel"
	_motif_draw_box.add_child(grid_frame)

	_motif_grid = GridContainer.new()
	_motif_grid.columns = 16
	_motif_grid.add_theme_constant_override("h_separation", 1)
	_motif_grid.add_theme_constant_override("v_separation", 1)
	_motif_grid.mouse_filter = Control.MOUSE_FILTER_STOP
	_motif_grid.gui_input.connect(_on_motif_grid_input)
	grid_frame.add_child(_motif_grid)

	for y in range(16):
		for x in range(16):
			var cell := ColorRect.new()
			cell.custom_minimum_size = Vector2(14, 14)
			cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_motif_grid.add_child(cell)
			_motif_cells.append(cell)

	var color_row := HBoxContainer.new()
	color_row.add_theme_constant_override("separation", 6)
	color_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_motif_draw_box.add_child(color_row)
	var colors := [
		TCGFactoryTheme.COL_CMYK_C,
		TCGFactoryTheme.COL_PRESS_ACCENT,
		TCGFactoryTheme.COL_CMYK_M,
		TCGFactoryTheme.COL_CMYK_Y,
		TCGFactoryTheme.COL_INK,
		TCGFactoryTheme.COL_CARDSTOCK,
	]
	for c in colors:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(30, 24)
		b.flat = true
		var swatch := ColorRect.new()
		swatch.color = c
		swatch.set_anchors_preset(Control.PRESET_FULL_RECT)
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(swatch)
		b.pressed.connect(func(): GameState.motif_color = c)
		color_row.add_child(b)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 6)
	_motif_draw_box.add_child(btn_row)

	var rand_btn := Button.new()
	rand_btn.text = "ZUFALL"
	rand_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rand_btn.theme_type_variation = &"UtilityFlatButton"
	rand_btn.pressed.connect(func(): GameState.randomize_motif())
	btn_row.add_child(rand_btn)

	var clr_btn := Button.new()
	clr_btn.text = "LEEREN"
	clr_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clr_btn.theme_type_variation = &"UtilityFlatButton"
	clr_btn.pressed.connect(func(): GameState.clear_motif())
	btn_row.add_child(clr_btn)

	var save_btn := Button.new()
	save_btn.text = "+ NEU"
	save_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_btn.tooltip_text = "Aktuelles Motiv als neue Karte ins Archiv speichern"
	save_btn.theme_type_variation = &"PrimaryStampButton"
	save_btn.pressed.connect(func():
		GameState.save_current_motif_as_new_card()
		GameState.play_success_sfx()
		_show_toast("Neues Motiv im Karten-Archiv gespeichert!")
	)
	btn_row.add_child(save_btn)


func _paint_motif_at(local_pos: Vector2) -> void:
	var grid_size := _motif_grid.size
	if grid_size.x <= 0.0 or grid_size.y <= 0.0:
		return
	var gx := int(floor(local_pos.x / grid_size.x * 16.0))
	var gy := int(floor(local_pos.y / grid_size.y * 16.0))
	if gx >= 0 and gx < 16 and gy >= 0 and gy < 16:
		GameState.set_motif_pixel(gx, gy, GameState.motif_color)


func _on_motif_grid_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_is_painting = event.pressed
		if _is_painting:
			_paint_motif_at(event.position)
	elif event is InputEventScreenTouch:
		_is_painting = event.pressed
		if _is_painting:
			_paint_motif_at(event.position)
	elif (event is InputEventMouseMotion or event is InputEventScreenDrag) and _is_painting:
		_paint_motif_at(event.position)


func _build_touch_controls(root: Control) -> void:
	_touch_fps_layer = Control.new()
	_touch_fps_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_touch_fps_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_touch_fps_layer.visible = false
	root.add_child(_touch_fps_layer)

	# Virtual joystick base (bottom-left)
	_joy_base = Panel.new()
	_joy_base.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_joy_base.offset_left = 36
	_joy_base.offset_right = 176
	_joy_base.offset_top = -176
	_joy_base.offset_bottom = -36
	_joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_base.theme_type_variation = &"TouchJoyBase"
	_touch_fps_layer.add_child(_joy_base)

	_joy_knob = Panel.new()
	_joy_knob.size = Vector2(56, 56)
	_joy_knob.position = Vector2(42, 42)
	_joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_knob.theme_type_variation = &"TouchJoyKnob"
	_joy_base.add_child(_joy_knob)

	# Interact button (bottom-right)
	_touch_interact_btn = Button.new()
	_touch_interact_btn.text = "BENUTZEN"
	_touch_interact_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_touch_interact_btn.offset_left = -184
	_touch_interact_btn.offset_right = -28
	_touch_interact_btn.offset_top = -108
	_touch_interact_btn.offset_bottom = -36
	_touch_interact_btn.theme_type_variation = &"PrimaryStampButton"
	_touch_interact_btn.disabled = true
	_touch_interact_btn.pressed.connect(func():
		if _player != null:
			_player.trigger_interact()
	)
	_touch_fps_layer.add_child(_touch_interact_btn)

	_touch_take_btn = Button.new()
	_touch_take_btn.text = "NEHMEN"
	_touch_take_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_touch_take_btn.offset_left = -184
	_touch_take_btn.offset_right = -28
	_touch_take_btn.offset_top = -172
	_touch_take_btn.offset_bottom = -118
	_touch_take_btn.theme_type_variation = &"SecondaryOutlineButton"
	_touch_take_btn.visible = false
	_touch_take_btn.pressed.connect(func():
		if _player != null:
			_player.trigger_secondary_interact()
	)
	_touch_fps_layer.add_child(_touch_take_btn)

	# Top-right Build button (FPS -> Build Menu, BUILD_EDIT -> Fertig)
	_touch_build_btn = Button.new()
	_touch_build_btn.text = "BAU [B]"
	_touch_build_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_touch_build_btn.offset_left = -226
	_touch_build_btn.offset_right = -134
	_touch_build_btn.offset_top = 16
	_touch_build_btn.offset_bottom = 52
	_touch_build_btn.theme_type_variation = &"SecondaryOutlineButton"
	_touch_build_btn.visible = true
	_touch_build_btn.pressed.connect(func():
		if _player != null:
			_player.toggle_build_mode()
	)
	root.add_child(_touch_build_btn)

	# Top-right Vacuum toggle button (FPS, when unlocked)
	_touch_vacuum_btn = Button.new()
	_touch_vacuum_btn.text = "SAUGER"
	_touch_vacuum_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_touch_vacuum_btn.offset_left = -444
	_touch_vacuum_btn.offset_right = -344
	_touch_vacuum_btn.offset_top = 16
	_touch_vacuum_btn.offset_bottom = 52
	_touch_vacuum_btn.theme_type_variation = &"UtilityFlatButton"
	_touch_vacuum_btn.visible = false
	_touch_vacuum_btn.pressed.connect(func():
		if _player != null and _player.has_method("toggle_vacuum_mode"):
			_player.toggle_vacuum_mode()
	)
	root.add_child(_touch_vacuum_btn)

	# Bottom-right Hold-to-Vacuum button (when vacuum equipped)
	_touch_vacuum_hold_btn = Button.new()
	_touch_vacuum_hold_btn.text = "SAUGEN"
	_touch_vacuum_hold_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_touch_vacuum_hold_btn.offset_left = -184
	_touch_vacuum_hold_btn.offset_right = -28
	_touch_vacuum_hold_btn.offset_top = -108
	_touch_vacuum_hold_btn.offset_bottom = -36
	_touch_vacuum_hold_btn.theme_type_variation = &"PrimaryStampButton"
	_touch_vacuum_hold_btn.visible = false
	_touch_vacuum_hold_btn.button_down.connect(func():
		if _player != null and _player.has_method("set_touch_vacuum_held"):
			_player.set_touch_vacuum_held(true)
	)
	_touch_vacuum_hold_btn.button_up.connect(func():
		if _player != null and _player.has_method("set_touch_vacuum_held"):
			_player.set_touch_vacuum_held(false)
	)
	_touch_fps_layer.add_child(_touch_vacuum_hold_btn)

	# Top-right Back button (STATION mode)
	_touch_back_btn = Button.new()
	_touch_back_btn.text = "ZURUECK"
	_touch_back_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_touch_back_btn.offset_left = -142
	_touch_back_btn.offset_right = -18
	_touch_back_btn.offset_top = 16
	_touch_back_btn.offset_bottom = 52
	_touch_back_btn.theme_type_variation = &"PrimaryStampButton"
	_touch_back_btn.visible = false
	_touch_back_btn.pressed.connect(func():
		if _player != null:
			_player.exit_station()
	)
	root.add_child(_touch_back_btn)

	_open_pack_btn = Button.new()
	_open_pack_btn.text = "BOOSTER OEFFNEN [O]"
	_open_pack_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_open_pack_btn.offset_left = -362
	_open_pack_btn.offset_right = -194
	_open_pack_btn.offset_top = -94
	_open_pack_btn.offset_bottom = -38
	_open_pack_btn.theme_type_variation = &"PrimaryStampButton"
	_open_pack_btn.visible = false
	_open_pack_btn.pressed.connect(open_held_booster_pack)
	root.add_child(_open_pack_btn)


func _input(event: InputEvent) -> void:
	if not _touch_enabled or _player == null:
		return
	var is_nav_mode: bool = (_player.mode == PlayerScript.Mode.FPS or _player.mode == PlayerScript.Mode.PLACE_TABLE or _player.mode == PlayerScript.Mode.PLACE_CONVEYOR or _player.mode == PlayerScript.Mode.BUILD_EDIT)
	if not is_nav_mode:
		return
	if _replace_panel != null and _replace_panel.visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if _touch_interact_btn.visible and _touch_interact_btn.get_global_rect().has_point(event.position):
				return
			if _touch_take_btn != null and _touch_take_btn.visible and _touch_take_btn.get_global_rect().has_point(event.position):
				return
			if _touch_build_btn != null and _touch_build_btn.visible and _touch_build_btn.get_global_rect().has_point(event.position):
				return
			if _touch_vacuum_btn != null and _touch_vacuum_btn.visible and _touch_vacuum_btn.get_global_rect().has_point(event.position):
				return
			if _touch_vacuum_hold_btn != null and _touch_vacuum_hold_btn.visible and _touch_vacuum_hold_btn.get_global_rect().has_point(event.position):
				return
			if _open_pack_btn != null and _open_pack_btn.visible and _open_pack_btn.get_global_rect().has_point(event.position):
				return
			if _home_btn != null and _home_btn.visible and _home_btn.get_global_rect().has_point(event.position):
				return
			if _build_edit_panel != null and _build_edit_panel.visible and _build_edit_panel.get_global_rect().has_point(event.position):
				return
			if _placement_panel != null and _placement_panel.visible and _placement_panel.get_global_rect().has_point(event.position):
				return
			if _hand_craft_panel != null and _hand_craft_panel.visible and _hand_craft_panel.get_global_rect().has_point(event.position):
				return
			if _joy_finger_id == -1 and _joy_base.get_global_rect().grow(36.0).has_point(event.position):
				_joy_finger_id = event.index
				_joy_center = _joy_base.get_global_rect().get_center()
				_update_joystick(event.position)
			elif _look_finger_id == -1 and event.position.x > get_viewport().get_visible_rect().size.x * 0.35:
				_look_finger_id = event.index
		else:
			if event.index == _joy_finger_id:
				_reset_joystick()
			elif event.index == _look_finger_id:
				_look_finger_id = -1
	elif event is InputEventScreenDrag:
		if event.index == _joy_finger_id:
			_update_joystick(event.position)
		elif event.index == _look_finger_id:
			_player.apply_look_delta(event.relative)


func _update_joystick(pos: Vector2) -> void:
	var offset := pos - _joy_center
	if offset.length() > _joy_radius:
		offset = offset.normalized() * _joy_radius
	var base_half := _joy_base.size * 0.5
	var knob_half := _joy_knob.size * 0.5
	_joy_knob.position = base_half - knob_half + offset
	if _player != null:
		_player.virtual_move_dir = offset / _joy_radius


func _reset_joystick() -> void:
	_joy_finger_id = -1
	if _joy_base != null and _joy_knob != null:
		_joy_knob.position = (_joy_base.size - _joy_knob.size) * 0.5
	if _player != null:
		_player.virtual_move_dir = Vector2.ZERO


func on_player_mode_changed(new_mode: int) -> void:
	_reset_joystick()
	_look_finger_id = -1
	_minigame_action_held = false
	var is_placing: bool = (new_mode == PlayerScript.Mode.PLACE_TABLE or new_mode == PlayerScript.Mode.PLACE_CONVEYOR)
	var is_build: bool = (new_mode == PlayerScript.Mode.BUILD_EDIT)
	if _touch_fps_layer != null:
		_touch_fps_layer.visible = _touch_enabled and (new_mode == PlayerScript.Mode.FPS or is_placing or is_build)
	var vac_eq: bool = (_player != null and "vacuum_equipped" in _player and _player.vacuum_equipped)
	if _touch_interact_btn != null:
		_touch_interact_btn.visible = (new_mode == PlayerScript.Mode.FPS) and not vac_eq
	if _touch_take_btn != null:
		_touch_take_btn.visible = _touch_enabled and (new_mode == PlayerScript.Mode.FPS) and not vac_eq and not _secondary_prompt_text.is_empty()
	if _touch_vacuum_hold_btn != null:
		_touch_vacuum_hold_btn.visible = _touch_enabled and (new_mode == PlayerScript.Mode.FPS) and vac_eq
	if _touch_build_btn != null:
		_touch_build_btn.visible = (new_mode == PlayerScript.Mode.FPS or is_build)
		_touch_build_btn.text = "Fertig" if is_build else "Bau [B]"
	if _touch_vacuum_btn != null:
		_touch_vacuum_btn.visible = _touch_enabled and new_mode == PlayerScript.Mode.FPS and GameState.vacuum_collector
		_touch_vacuum_btn.text = "Sauger: AN" if vac_eq else "Sauger"
	if _touch_back_btn != null:
		_touch_back_btn.visible = _touch_enabled and new_mode == PlayerScript.Mode.STATION
	if _open_pack_btn != null:
		_open_pack_btn.visible = (new_mode == PlayerScript.Mode.FPS) and GameState.held_type == GameState.ItemType.BOOSTER_PACK and GameState.held_count > 0
	if _home_btn != null:
		_home_btn.visible = (new_mode == PlayerScript.Mode.FPS or new_mode == PlayerScript.Mode.UI_MENU)
	if _crosshair != null:
		_crosshair.visible = (new_mode == PlayerScript.Mode.FPS or new_mode == PlayerScript.Mode.PLACE_CONVEYOR or is_build)
	if _prompt_panel != null and new_mode != PlayerScript.Mode.FPS:
		_prompt_panel.visible = false
	if _placement_panel != null and not is_placing:
		_placement_panel.visible = false
	if _build_edit_panel != null:
		_build_edit_panel.visible = is_build
		if is_build:
			_layout_build_edit_panel()
			if _build_cursor_btn != null:
				_build_cursor_btn.visible = not GameState.is_touch_controls()
			_refresh_build_dock()
	if _replace_panel != null and not is_build:
		_replace_panel.visible = false
	if _minigame_panel != null and new_mode != PlayerScript.Mode.STATION:
		_minigame_panel.visible = false
	if new_mode != PlayerScript.Mode.UI_MENU:
		if _upgrade_panel != null:
			_upgrade_panel.visible = false
		if _intern_panel != null:
			_intern_panel.visible = false
		if _intern_panel != null:
			_intern_panel.visible = false
		if _terminal_panel != null:
			_terminal_panel.visible = false
		if _catalog_panel != null:
			_catalog_panel.visible = false
		if _ingame_menu_panel != null:
			_ingame_menu_panel.visible = false
		if _coop_panel != null:
			_coop_panel.visible = false
		if _hc_modal != null and _hc_modal.visible:
			_hc_modal.visible = false
			_hc_mode = -1
			_hc_dragging = false
			_hc_completing = false


func _layout_upgrade_panel() -> void:
	if _upgrade_panel == null:
		return
	var vrect := get_viewport().get_visible_rect() if get_viewport() != null else Rect2(0, 0, 1280, 720)
	var vw := vrect.size.x if vrect.size.x > 0.0 else 1280.0
	var vh := vrect.size.y if vrect.size.y > 0.0 else 720.0
	var pw := clampf(vw - 40.0, 340.0, 860.0)
	var ph := clampf(vh - 40.0, 360.0, 620.0)
	_upgrade_panel.set_anchors_preset(Control.PRESET_CENTER)
	_upgrade_panel.offset_left = -pw * 0.5
	_upgrade_panel.offset_right = pw * 0.5
	_upgrade_panel.offset_top = -ph * 0.5
	_upgrade_panel.offset_bottom = ph * 0.5


func _build_upgrade_panel(root: Control) -> void:
	_upgrade_panel = PanelContainer.new()
	_upgrade_panel.visible = false
	_upgrade_panel.clip_contents = true
	_upgrade_panel.theme_type_variation = &"SlateModalPanel"
	root.add_child(_upgrade_panel)
	_layout_upgrade_panel()

	var outer_vbox := VBoxContainer.new()
	outer_vbox.add_theme_constant_override("separation", 8)
	_upgrade_panel.add_child(outer_vbox)

	var header_row := HBoxContainer.new()
	outer_vbox.add_child(header_row)

	var header := Label.new()
	header.text = "SKILL-TREE & EDITION"
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	header.theme_type_variation = &"MonoTelemetry"
	header.add_theme_font_size_override("font_size", 16)
	header.add_theme_color_override("font_color", TCGFactoryTheme.COL_OFFWHITE)
	header_row.add_child(header)

	_upgrade_status_lbl = Label.new()
	_upgrade_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_upgrade_status_lbl.add_theme_font_size_override("font_size", 12)
	_upgrade_status_lbl.add_theme_color_override("font_color", Color(0.55, 0.90, 1.0))
	header_row.add_child(_upgrade_status_lbl)

	var close_btn := Button.new()
	close_btn.text = "X"
	close_btn.custom_minimum_size = Vector2(34, 30)
	close_btn.theme_type_variation = &"UtilityFlatButton"
	close_btn.pressed.connect(close_upgrade_panel)
	header_row.add_child(close_btn)

	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	outer_vbox.add_child(tab_row)

	var tab_upg_btn := Button.new()
	tab_upg_btn.text = "SKILL-TREE"
	tab_upg_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_upg_btn.custom_minimum_size = Vector2(0, 34)
	tab_upg_btn.theme_type_variation = &"PrimaryStampButton"
	tab_row.add_child(tab_upg_btn)

	var tab_pre_btn := Button.new()
	tab_pre_btn.text = "EDITION / PRESTIGE"
	tab_pre_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_pre_btn.custom_minimum_size = Vector2(0, 34)
	tab_pre_btn.theme_type_variation = &"SecondaryOutlineButton"
	tab_row.add_child(tab_pre_btn)

	_upgrade_intern_tab_btn = Button.new()
	_upgrade_intern_tab_btn.text = "TEAM (%d) [P]" % GameState.hired_interns.size()
	_upgrade_intern_tab_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_upgrade_intern_tab_btn.custom_minimum_size = Vector2(0, 34)
	_upgrade_intern_tab_btn.theme_type_variation = &"SecondaryOutlineButton"
	_upgrade_intern_tab_btn.pressed.connect(open_intern_panel)
	tab_row.add_child(_upgrade_intern_tab_btn)

	_upgrade_tab_scroll = ScrollContainer.new()
	_upgrade_tab_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer_vbox.add_child(_upgrade_tab_scroll)

	_skill_canvas = Control.new()
	_skill_canvas.custom_minimum_size = Vector2(780, 480)
	_skill_canvas.draw.connect(_on_skill_canvas_draw)
	_upgrade_tab_scroll.add_child(_skill_canvas)

	# 4-branch skill tree with clean card nodes and parent->child Fog-of-War
	var col_headers := [
		["HANDWERK & WERT", 10.0],
		["DRUCK & BAENDER", 204.0],
		["STROM & NETZ", 398.0],
		["SPEZIAL & HALLE", 592.0],
	]
	for ch in col_headers:
		var clbl := Label.new()
		clbl.text = str(ch[0])
		clbl.position = Vector2(float(ch[1]), 4.0)
		clbl.size = Vector2(182.0, 20.0)
		clbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		clbl.add_theme_font_size_override("font_size", 11)
		clbl.add_theme_color_override("font_color", Color(0.75, 0.84, 0.96))
		_skill_canvas.add_child(clbl)

	var nodes := [
		# Col 0: Handwerk & Wert
		["carry_tier", "Tragekapazitaet x2", Vector2(10, 30), ""],
		["card_value", "Kartenwert +50%", Vector2(10, 118), "carry_tier"],
		["unlock_rare", "Rare-Karten (1.8x)", Vector2(10, 206), "card_value"],
		["unlock_legendary", "Legendary (3.5x)", Vector2(10, 294), "unlock_rare"],
		["unlock_mythic", "Mythic 1-of-1 (6x)", Vector2(10, 382), "unlock_legendary"],
		# Col 1: Druck & Baender
		["print_speed", "Maschinen-Tempo", Vector2(204, 30), ""],
		["sheet_size", "Grossbogen (3x3..10x10)", Vector2(204, 118), "print_speed"],
		["booster_foil", "Holo-Booster-Folie", Vector2(204, 206), ""],
		["conveyor_speed", "Fliessband-Tempo", Vector2(204, 294), ""],
		["jam_reduction", "Kalibrierung", Vector2(204, 382), ""],
		# Col 2: Strom & Netz
		["power_capacity", "Netz-Trafo (+4 kW)", Vector2(398, 30), ""],
		["power_efficiency", "Starkstrom-Synergie", Vector2(398, 118), "power_capacity"],
		["buy_generator", "Strom-Generator", Vector2(398, 206), ""],
		["buy_power_line", "Stromkabel verlegen", Vector2(398, 294), ""],
		# Col 3: Spezial & Halle
		["vacuum_collector", "Hand-Sauger [V]", Vector2(592, 30), ""],
		["miscut_collector", "Miscut-Sammler", Vector2(592, 118), ""],
		["marketing", "Marketing (+Hype)", Vector2(592, 206), ""],
		["expand_hall", "Halle vergroessern", Vector2(592, 294), ""],
	]
	_skill_edges.clear()
	var pos_map := {}
	for n in nodes:
		pos_map[n[0]] = n[2]
	for n in nodes:
		var id: String = n[0]
		var label_text: String = n[1]
		var pos: Vector2 = n[2]
		var parent_id: String = n[3]
		if not parent_id.is_empty() and pos_map.has(parent_id):
			_skill_edges.append([id, parent_id, pos_map[parent_id] + Vector2(91, 35), pos + Vector2(91, 35)])
		var btn := Button.new()
		btn.position = pos
		btn.size = Vector2(182, 70)
		btn.text = ""
		btn.theme_type_variation = &"SecondaryOutlineButton"
		btn.pressed.connect(_on_upgrade_pressed.bind(id))
		_skill_canvas.add_child(btn)

		var cm := MarginContainer.new()
		cm.set_anchors_preset(Control.PRESET_FULL_RECT)
		cm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cm.add_theme_constant_override("margin_left", 8)
		cm.add_theme_constant_override("margin_right", 8)
		cm.add_theme_constant_override("margin_top", 6)
		cm.add_theme_constant_override("margin_bottom", 6)
		btn.add_child(cm)

		var chbox := HBoxContainer.new()
		chbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chbox.add_theme_constant_override("separation", 8)
		cm.add_child(chbox)

		var icon_rect := TextureRect.new()
		icon_rect.custom_minimum_size = Vector2(34, 34)
		icon_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chbox.add_child(icon_rect)

		var tvbox := VBoxContainer.new()
		tvbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tvbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tvbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tvbox.add_theme_constant_override("separation", 2)
		chbox.add_child(tvbox)

		var tlbl := Label.new()
		tlbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tlbl.clip_text = true
		tlbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		tlbl.add_theme_font_size_override("font_size", 11)
		tlbl.add_theme_color_override("font_color", Color(0.96, 0.97, 0.99))
		tvbox.add_child(tlbl)

		var slbl := Label.new()
		slbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slbl.clip_text = true
		slbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		slbl.add_theme_font_size_override("font_size", 11)
		slbl.add_theme_color_override("font_color", Color(0.95, 0.88, 0.55))
		tvbox.add_child(slbl)

		_upgrade_buttons[id] = {"btn": btn, "label": label_text, "parent": parent_id, "icon": icon_rect, "title_lbl": tlbl, "sub_lbl": slbl}

	_prestige_tab_scroll = ScrollContainer.new()
	_prestige_tab_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_prestige_tab_scroll.visible = false
	outer_vbox.add_child(_prestige_tab_scroll)

	var pvbox := VBoxContainer.new()
	pvbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pvbox.add_theme_constant_override("separation", 8)
	_prestige_tab_scroll.add_child(pvbox)

	_prestige_stars_lbl = Label.new()
	_prestige_stars_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prestige_stars_lbl.add_theme_font_size_override("font_size", 17)
	_prestige_stars_lbl.modulate = Color(1.0, 0.85, 0.3)
	pvbox.add_child(_prestige_stars_lbl)

	_prestige_info_lbl = Label.new()
	_prestige_info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prestige_info_lbl.add_theme_font_size_override("font_size", 13)
	_prestige_info_lbl.modulate = Color(0.86, 0.90, 0.96)
	pvbox.add_child(_prestige_info_lbl)

	_prestige_btn = Button.new()
	_prestige_btn.custom_minimum_size = Vector2(0, 46)
	_prestige_btn.pressed.connect(func():
		GameState.perform_prestige()
		_refresh_stats()
	)
	pvbox.add_child(_prestige_btn)

	var perk_hdr := Label.new()
	perk_hdr.text = "Permanente Edition-Perks (mit Sternen kaufen):"
	perk_hdr.add_theme_font_size_override("font_size", 14)
	pvbox.add_child(perk_hdr)

	var perks := [
		["perk_start_cash", "Startkapital +35 € pro Edition"],
		["perk_value_mult", "Permanenter Kartenwert +40%"],
		["perk_auto_speed", "Permanentes Maschinen-Tempo +30%"],
	]
	for p_entry in perks:
		var pid: String = p_entry[0]
		var plabel: String = p_entry[1]
		var pbtn := Button.new()
		pbtn.custom_minimum_size = Vector2(0, 42)
		pbtn.pressed.connect(_on_upgrade_pressed.bind(pid))
		pvbox.add_child(pbtn)
		_prestige_buttons[pid] = {"btn": pbtn, "label": plabel}

	tab_upg_btn.pressed.connect(func():
		_upgrade_tab_scroll.visible = true
		_prestige_tab_scroll.visible = false
		tab_upg_btn.theme_type_variation = &"PrimaryStampButton"
		tab_pre_btn.theme_type_variation = &"SecondaryOutlineButton"
	)
	tab_pre_btn.pressed.connect(func():
		_upgrade_tab_scroll.visible = false
		_prestige_tab_scroll.visible = true
		tab_upg_btn.theme_type_variation = &"SecondaryOutlineButton"
		tab_pre_btn.theme_type_variation = &"PrimaryStampButton"
		_refresh_stats()
	)

	var save_row := HBoxContainer.new()
	save_row.add_theme_constant_override("separation", 8)
	outer_vbox.add_child(save_row)

	var save_btn := Button.new()
	save_btn.text = "Spielstand speichern"
	save_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_btn.custom_minimum_size = Vector2(0, 34)
	save_btn.pressed.connect(func():
		GameState.save_game()
		GameState.play_step_complete_sfx()
		_show_toast("Spielstand gespeichert!")
	)
	save_row.add_child(save_btn)

	var reset_btn := Button.new()
	reset_btn.text = "Reset"
	reset_btn.custom_minimum_size = Vector2(110, 34)
	reset_btn.pressed.connect(func():
		if not _reset_confirm:
			_reset_confirm = true
			reset_btn.text = "Wirklich?"
			_show_toast("Nochmal drücken zum Zurücksetzen!")
		else:
			_reset_confirm = false
			reset_btn.text = "Reset"
			GameState.reset_save()
			close_upgrade_panel()
	)
	save_row.add_child(reset_btn)


func _build_terminal_panel(root: Control) -> void:
	_terminal_panel = PanelContainer.new()
	_terminal_panel.set_anchors_preset(Control.PRESET_CENTER)
	_terminal_panel.offset_left = -275
	_terminal_panel.offset_right = 275
	_terminal_panel.offset_top = -255
	_terminal_panel.offset_bottom = 255
	_terminal_panel.visible = false
	_terminal_panel.theme_type_variation = &"SlateModalPanel"
	root.add_child(_terminal_panel)

	var outer_vbox := VBoxContainer.new()
	outer_vbox.add_theme_constant_override("separation", 10)
	_terminal_panel.add_child(outer_vbox)

	var header_row := HBoxContainer.new()
	outer_vbox.add_child(header_row)

	var header := Label.new()
	header.text = "BAU-MENUE (MASCHINEN & BAENDER)"
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.theme_type_variation = &"MonoTelemetry"
	header.add_theme_font_size_override("font_size", 16)
	header.add_theme_color_override("font_color", TCGFactoryTheme.COL_OFFWHITE)
	header_row.add_child(header)

	var close_btn := Button.new()
	close_btn.text = "X"
	close_btn.custom_minimum_size = Vector2(36, 32)
	close_btn.theme_type_variation = &"UtilityFlatButton"
	close_btn.pressed.connect(close_upgrade_panel)
	header_row.add_child(close_btn)

	var edit_mode_btn := Button.new()
	edit_mode_btn.text = "BESTEHENDE UMBAUEN / VERSCHIEBEN / VERKAUFEN [B]"
	edit_mode_btn.custom_minimum_size = Vector2(0, 38)
	edit_mode_btn.theme_type_variation = &"PrimaryStampButton"
	edit_mode_btn.pressed.connect(func():
		close_upgrade_panel()
		if _player != null and _player.has_method("toggle_build_mode") and _player.mode == PlayerScript.Mode.FPS:
			_player.toggle_build_mode()
	)
	outer_vbox.add_child(edit_mode_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer_vbox.add_child(scroll)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 6)
	scroll.add_child(vbox)

	var items := [
		["buy_craft_table", "1. Basteltisch (Malen & Schneiden)"],
		["buy_print_table", "2. Drucktisch (Platzieren)"],
		["buy_cut_table", "3. Schneidetisch (Platzieren)"],
		["buy_punch_table", "4. Stanz-Station (Platzieren)"],
		["buy_sort_table", "5. Sortier- / QC-Tisch (Fehldrucke sortieren)"],
		["buy_grading_table", "6. Grading-Presse (PSA-Slab: bis 2.8x Wert!)"],
		["buy_holo_table", "7. Holo-Veredler (Foil-Presse: 1.6x Wert)"],
		["buy_booster_table", "8. Booster-Tisch (5 Karten -> Pack)"],
		["buy_offset_press", "9. Rollen-Offset-Presse (2.2x Auto-Druck)"],
		["buy_hydraulic_punch", "10. Hydraulik-Großstanze (Bogen/Streifen 2.2x)"],
		["buy_basket", "Auffangkorb (fängt Überlauf & Störung auf)"],
		["buy_conveyor", "Fließband (Station -> Station)"],
		["buy_splitter", "Fließband-Splitter (1 -> 2+ Wege)"],
		["buy_merger", "Fließband-Merger (2+ -> 1 Weg)"],
		["expand_hall", "Halle vergrößern (Mehr Platz, kein Reset!)"],
	]
	for entry in items:
		var id: String = entry[0]
		var label_text: String = entry[1]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 52)
		btn.icon = _get_ui_sprite(id)
		btn.expand_icon = true
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.theme_type_variation = &"SecondaryOutlineButton"
		btn.pressed.connect(_on_upgrade_pressed.bind(id))
		vbox.add_child(btn)
		_terminal_buttons[id] = {"btn": btn, "label": label_text}


func _build_catalog_panel(root: Control) -> void:
	_catalog_panel = PanelContainer.new()
	_catalog_panel.set_anchors_preset(Control.PRESET_CENTER)
	_catalog_panel.offset_left = -315
	_catalog_panel.offset_right = 315
	_catalog_panel.offset_top = -285
	_catalog_panel.offset_bottom = 285
	_catalog_panel.visible = false
	_catalog_panel.theme_type_variation = &"SlateModalPanel"
	root.add_child(_catalog_panel)

	var outer_vbox := VBoxContainer.new()
	outer_vbox.add_theme_constant_override("separation", 8)
	_catalog_panel.add_child(outer_vbox)

	var header_row := HBoxContainer.new()
	outer_vbox.add_child(header_row)

	var header := Label.new()
	header.text = "KARTEN-ARCHIV & MOTIVE"
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.theme_type_variation = &"MonoTelemetry"
	header.add_theme_font_size_override("font_size", 16)
	header.add_theme_color_override("font_color", TCGFactoryTheme.COL_OFFWHITE)
	header_row.add_child(header)

	var close_btn := Button.new()
	close_btn.text = "X"
	close_btn.custom_minimum_size = Vector2(36, 32)
	close_btn.theme_type_variation = &"UtilityFlatButton"
	close_btn.pressed.connect(close_upgrade_panel)
	header_row.add_child(close_btn)

	var creator_row := HBoxContainer.new()
	creator_row.add_theme_constant_override("separation", 6)
	outer_vbox.add_child(creator_row)

	_catalog_name_edit = LineEdit.new()
	_catalog_name_edit.placeholder_text = "Kartenname (optional, z.B. Chat-Golem)..."
	_catalog_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_catalog_name_edit.custom_minimum_size = Vector2(0, 32)
	creator_row.add_child(_catalog_name_edit)

	_catalog_elem_opt = OptionButton.new()
	_catalog_elem_opt.custom_minimum_size = Vector2(110, 32)
	_catalog_elem_opt.add_item("Auto-Element", 0)
	for el_i in range(GameState.CARD_ELEMENTS.size()):
		_catalog_elem_opt.add_item(GameState.CARD_ELEMENTS[el_i], el_i + 1)
	creator_row.add_child(_catalog_elem_opt)

	var apply_active_btn := Button.new()
	apply_active_btn.text = "Aktive umbenennen"
	apply_active_btn.custom_minimum_size = Vector2(138, 32)
	apply_active_btn.theme_type_variation = &"SecondaryOutlineButton"
	apply_active_btn.pressed.connect(func():
		var el_str: String = "" if _catalog_elem_opt.selected <= 0 else str(GameState.CARD_ELEMENTS[_catalog_elem_opt.selected - 1])
		GameState.update_card_design(GameState.active_card_id, _catalog_name_edit.text, el_str)
		_catalog_name_edit.text = ""
		GameState.play_pickup_sfx()
		_show_toast("Aktive Karte aktualisiert!")
	)
	creator_row.add_child(apply_active_btn)

	var top_actions := HBoxContainer.new()
	top_actions.add_theme_constant_override("separation", 6)
	outer_vbox.add_child(top_actions)

	var new_common_btn := Button.new()
	new_common_btn.text = "+ Neue Karte"
	new_common_btn.custom_minimum_size = Vector2(0, 34)
	new_common_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	new_common_btn.pressed.connect(func():
		var el_str: String = "" if _catalog_elem_opt.selected <= 0 else str(GameState.CARD_ELEMENTS[_catalog_elem_opt.selected - 1])
		GameState.create_card_design(_catalog_name_edit.text, "Common", true, el_str)
		_catalog_name_edit.text = ""
		GameState.play_pickup_sfx()
		_show_toast("Neue Karte erstellt & aktiviert!")
	)
	top_actions.add_child(new_common_btn)

	_catalog_new_rare_btn = Button.new()
	_catalog_new_rare_btn.text = "+ Neue Rare (1.8x)"
	_catalog_new_rare_btn.custom_minimum_size = Vector2(0, 34)
	_catalog_new_rare_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_catalog_new_rare_btn.pressed.connect(func():
		var el_str: String = "" if _catalog_elem_opt.selected <= 0 else str(GameState.CARD_ELEMENTS[_catalog_elem_opt.selected - 1])
		GameState.create_card_design(_catalog_name_edit.text, "Rare", true, el_str)
		_catalog_name_edit.text = ""
		GameState.play_step_complete_sfx()
		_show_toast("Neue Rare-Karte erstellt!")
	)
	top_actions.add_child(_catalog_new_rare_btn)

	_catalog_new_leg_btn = Button.new()
	_catalog_new_leg_btn.text = "+ Legendary (3.5x)"
	_catalog_new_leg_btn.custom_minimum_size = Vector2(0, 34)
	_catalog_new_leg_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_catalog_new_leg_btn.pressed.connect(func():
		var el_str: String = "" if _catalog_elem_opt.selected <= 0 else str(GameState.CARD_ELEMENTS[_catalog_elem_opt.selected - 1])
		GameState.create_card_design(_catalog_name_edit.text, "Legendary", true, el_str)
		_catalog_name_edit.text = ""
		GameState.play_success_sfx()
		_show_toast("Neue Legendary-Karte erstellt!")
	)
	top_actions.add_child(_catalog_new_leg_btn)

	_catalog_new_mythic_btn = Button.new()
	_catalog_new_mythic_btn.text = "+ Mythic (6.0x)"
	_catalog_new_mythic_btn.custom_minimum_size = Vector2(0, 34)
	_catalog_new_mythic_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_catalog_new_mythic_btn.pressed.connect(func():
		var el_str: String = "" if _catalog_elem_opt.selected <= 0 else str(GameState.CARD_ELEMENTS[_catalog_elem_opt.selected - 1])
		GameState.create_card_design(_catalog_name_edit.text, "Mythic", true, el_str)
		_catalog_name_edit.text = ""
		GameState.play_success_sfx()
		_show_toast("Neue 1-of-1 Mythic-Karte erstellt!")
	)
	top_actions.add_child(_catalog_new_mythic_btn)

	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 6)
	outer_vbox.add_child(mode_row)

	_catalog_mix_btn = Button.new()
	_catalog_mix_btn.text = "Bogen-Mix (mehrere Motive pro Bogen): AN"
	_catalog_mix_btn.custom_minimum_size = Vector2(0, 32)
	_catalog_mix_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_catalog_mix_btn.pressed.connect(func():
		GameState.sheet_mix_mode = not GameState.sheet_mix_mode
		GameState.play_pickup_sfx()
		_refresh_catalog()
	)
	mode_row.add_child(_catalog_mix_btn)

	_catalog_rotate_btn = Button.new()
	_catalog_rotate_btn.text = "Set-Rotation: AUS"
	_catalog_rotate_btn.custom_minimum_size = Vector2(0, 32)
	_catalog_rotate_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_catalog_rotate_btn.pressed.connect(func():
		GameState.auto_rotate_cards = not GameState.auto_rotate_cards
		GameState.play_pickup_sfx()
		_refresh_catalog()
	)
	mode_row.add_child(_catalog_rotate_btn)

	_binder_summary_lbl = Label.new()
	_binder_summary_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_binder_summary_lbl.add_theme_font_size_override("font_size", 14)
	_binder_summary_lbl.modulate = Color(0.58, 0.92, 1.0)
	outer_vbox.add_child(_binder_summary_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer_vbox.add_child(scroll)

	_catalog_list = VBoxContainer.new()
	_catalog_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_catalog_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_catalog_list)


func _build_pack_open_panel(root: Control) -> void:
	_pack_open_panel = PanelContainer.new()
	_pack_open_panel.set_anchors_preset(Control.PRESET_CENTER)
	_pack_open_panel.offset_left = -410
	_pack_open_panel.offset_right = 410
	_pack_open_panel.offset_top = -235
	_pack_open_panel.offset_bottom = 235
	_pack_open_panel.visible = false
	_pack_open_panel.theme_type_variation = &"SlateModalPanel"
	root.add_child(_pack_open_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	_pack_open_panel.add_child(vbox)

	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 8)
	vbox.add_child(header_row)

	var title := Label.new()
	title.text = "BOOSTER-PACK GEOEFFNET! (Klicke Karten zum Aufdecken)"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.theme_type_variation = &"MonoTelemetry"
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", TCGFactoryTheme.COL_OFFWHITE)
	header_row.add_child(title)

	_pack_reveal_all_btn = Button.new()
	_pack_reveal_all_btn.text = "ALLE AUFDECKEN"
	_pack_reveal_all_btn.custom_minimum_size = Vector2(150, 32)
	_pack_reveal_all_btn.theme_type_variation = &"PrimaryStampButton"
	_pack_reveal_all_btn.pressed.connect(_reveal_all_pack_cards)
	header_row.add_child(_pack_reveal_all_btn)

	var close_btn := Button.new()
	close_btn.text = "X"
	close_btn.custom_minimum_size = Vector2(36, 32)
	close_btn.theme_type_variation = &"UtilityFlatButton"
	close_btn.pressed.connect(close_upgrade_panel)
	header_row.add_child(close_btn)

	_pack_cards_row = HBoxContainer.new()
	_pack_cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_pack_cards_row.add_theme_constant_override("separation", 12)
	_pack_cards_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(_pack_cards_row)

	_pack_summary_lbl = Label.new()
	_pack_summary_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pack_summary_lbl.add_theme_font_size_override("font_size", 14)
	_pack_summary_lbl.modulate = Color(0.85, 0.94, 1.0)
	vbox.add_child(_pack_summary_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	vbox.add_child(btn_row)

	_pack_again_btn = Button.new()
	_pack_again_btn.text = "NAECHSTES PACK OEFFNEN"
	_pack_again_btn.custom_minimum_size = Vector2(210, 40)
	_pack_again_btn.theme_type_variation = &"PrimaryStampButton"
	_pack_again_btn.pressed.connect(open_held_booster_pack)
	btn_row.add_child(_pack_again_btn)

	var done_btn := Button.new()
	done_btn.text = "WEITER"
	done_btn.custom_minimum_size = Vector2(120, 40)
	done_btn.theme_type_variation = &"SecondaryOutlineButton"
	done_btn.pressed.connect(close_upgrade_panel)
	btn_row.add_child(done_btn)


func _reveal_all_pack_cards() -> void:
	for i in range(_pack_card_flip_fns.size()):
		var fn: Callable = _pack_card_flip_fns[i]
		if fn.is_valid():
			if i == 0:
				fn.call()
			else:
				get_tree().create_timer(float(i) * 0.11).timeout.connect(fn)


func open_held_booster_pack() -> void:
	if GameState.held_type != GameState.ItemType.BOOSTER_PACK or GameState.held_count <= 0:
		return
	var res := GameState.open_held_booster_pack()
	if not res.get("ok", false):
		return
	NetworkManager.request_sync_soon()
	_upgrade_panel.visible = false
	if _terminal_panel != null:
		_terminal_panel.visible = false
	if _catalog_panel != null:
		_catalog_panel.visible = false
	_pack_open_panel.visible = true
	if _player != null:
		_player.set_ui_menu_mode(true)

	_pack_card_flip_fns.clear()
	for ch in _pack_cards_row.get_children():
		ch.queue_free()

	var variant_colors := {
		"normal": Color(0.68, 0.74, 0.84),
		"holo": Color(0.28, 0.88, 1.0),
		"misprint": Color(0.96, 0.45, 0.32),
		"graded": Color(0.40, 0.96, 0.56),
		"jackpot": Color(1.0, 0.86, 0.22),
	}
	var rarity_colors := {
		"Common": Color(0.62, 0.68, 0.76),
		"Rare": Color(0.28, 0.78, 1.0),
		"Legendary": Color(1.0, 0.82, 0.22),
		"Mythic": Color(0.95, 0.32, 0.88),
	}
	var pulls: Array = res.get("pulls", [])
	var revealed_count := [0]
	var total_pulls := pulls.size()
	if _pack_reveal_all_btn != null:
		_pack_reveal_all_btn.visible = true
		_pack_reveal_all_btn.disabled = false

	for idx in range(pulls.size()):
		var p: Dictionary = pulls[idx]
		var cid := int(p.get("card_id", 1))
		var cname := str(p.get("name", "Karte"))
		var rarity := str(p.get("rarity", "Common"))
		var element := str(p.get("element", "Feuer"))
		var variant := str(p.get("variant", "normal"))
		var card_val := float(p.get("value", 5.0))
		var is_new := bool(p.get("is_new", false))
		var is_chase := bool(p.get("is_chase", idx == 4))

		var rcol: Color = rarity_colors.get(rarity, Color(0.65, 0.72, 0.82))
		var vcol: Color = variant_colors.get(variant, Color(0.68, 0.74, 0.84))

		var card_box := PanelContainer.new()
		card_box.theme_type_variation = &"MatInsetPanel"
		card_box.custom_minimum_size = Vector2(142, 266)
		card_box.pivot_offset = Vector2(71, 133)
		card_box.self_modulate = rcol.lerp(Color.WHITE, 0.35)
		_pack_cards_row.add_child(card_box)

		# Face-down back cover
		var back_btn := Button.new()
		back_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		back_btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		back_btn.theme_type_variation = &"SecondaryOutlineButton"
		back_btn.text = "%s\n\n%s\n\n[KLICK]" % [
			"★ CHASE 5/5 ★" if is_chase else ("KARTE %d/5" % (idx + 1)),
			rarity.to_upper() if (is_chase or rarity != "Common") else "TIPPEN"
		]
		back_btn.add_theme_color_override("font_color", rcol if (is_chase or rarity != "Common") else TCGFactoryTheme.COL_OFFWHITE)
		card_box.add_child(back_btn)

		# Face-up revealed content
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 4)
		cv.visible = false
		card_box.add_child(cv)

		var tag_lbl := Label.new()
		var v_tag := variant.to_upper()
		if variant == "holo":
			v_tag = "★ HOLO ★"
		elif variant == "jackpot":
			v_tag = "★ JACKPOT ★"
		elif variant == "graded":
			v_tag = "GRADED 10"
		tag_lbl.text = ("%s · NEU!" % v_tag) if is_new else v_tag
		tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag_lbl.theme_type_variation = &"MonoTelemetry"
		tag_lbl.add_theme_font_size_override("font_size", 11)
		tag_lbl.add_theme_color_override("font_color", TCGFactoryTheme.COL_CMYK_Y if is_new else vcol)
		cv.add_child(tag_lbl)

		var tr := TextureRect.new()
		tr.texture = GameState.get_card_texture_for(cid)
		tr.custom_minimum_size = Vector2(110, 156)
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		cv.add_child(tr)

		var n_lbl := Label.new()
		n_lbl.text = cname
		n_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n_lbl.add_theme_font_size_override("font_size", 12)
		n_lbl.add_theme_color_override("font_color", TCGFactoryTheme.COL_OFFWHITE)
		n_lbl.clip_text = true
		cv.add_child(n_lbl)

		var meta_lbl := Label.new()
		meta_lbl.text = "%s · %s" % [element, rarity]
		meta_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		meta_lbl.add_theme_font_size_override("font_size", 11)
		meta_lbl.add_theme_color_override("font_color", rcol)
		cv.add_child(meta_lbl)

		var val_lbl := Label.new()
		val_lbl.text = "%.1f EUR" % card_val
		val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		val_lbl.theme_type_variation = &"MonoTelemetry"
		val_lbl.add_theme_color_override("font_color", TCGFactoryTheme.COL_CMYK_Y if (variant in ["holo", "jackpot", "graded"] or rarity in ["Legendary", "Mythic"]) else TCGFactoryTheme.COL_OFFWHITE)
		cv.add_child(val_lbl)

		var flipped := [false]
		var flip_fn := func():
			if flipped[0] or not is_instance_valid(card_box):
				return
			flipped[0] = true
			revealed_count[0] += 1
			if revealed_count[0] >= total_pulls and _pack_reveal_all_btn != null:
				_pack_reveal_all_btn.visible = false
			if variant in ["jackpot", "graded"] or rarity in ["Legendary", "Mythic"]:
				GameState.play_success_sfx()
			elif variant == "holo" or rarity == "Rare":
				GameState.play_step_complete_sfx()
			else:
				GameState.play_pickup_sfx()
			var tw := card_box.create_tween()
			tw.tween_property(card_box, "scale:x", 0.05, 0.09)
			tw.tween_callback(func():
				if is_instance_valid(back_btn):
					back_btn.visible = false
				if is_instance_valid(cv):
					cv.visible = true
				if is_instance_valid(card_box):
					card_box.self_modulate = vcol.lerp(Color.WHITE, 0.25)
			)
			tw.tween_property(card_box, "scale:x", 1.0, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

		back_btn.pressed.connect(flip_fn)
		_pack_card_flip_fns.append(flip_fn)

	var new_slots := int(res.get("new_slots", 0))
	var amult := float(res.get("album_mult", 1.0))
	var pack_val := float(res.get("total_value", 0.0))
	_pack_summary_lbl.text = "Pack-Wert: %.1f EUR  |  +%d neue Album-Varianten  |  Album-Bonus: x%.2f  (Geoeffnet: %d)" % [pack_val, new_slots, amult, GameState.total_packs_opened]
	_pack_again_btn.visible = GameState.held_type == GameState.ItemType.BOOSTER_PACK and GameState.held_count > 0
	_pack_again_btn.text = "Nächstes Pack (%d)" % GameState.held_count


func _on_skill_canvas_draw() -> void:
	if _skill_canvas == null:
		return
	for edge in _skill_edges:
		var cid: String = edge[0]
		var pid: String = edge[1]
		var p0: Vector2 = edge[2]
		var p1: Vector2 = edge[3]
		var col := Color(0.28, 0.32, 0.40, 0.7)
		if GameState.has_upgrade_purchased(pid):
			col = Color(0.32, 0.88, 0.48, 0.95) if GameState.has_upgrade_purchased(cid) else Color(0.95, 0.78, 0.25, 0.9)
		_skill_canvas.draw_line(p0, p1, col, 3.0, true)


func _build_finale_panel(root: Control) -> void:
	_finale_panel = PanelContainer.new()
	_finale_panel.set_anchors_preset(Control.PRESET_CENTER)
	_finale_panel.offset_left = -260
	_finale_panel.offset_right = 260
	_finale_panel.offset_top = -200
	_finale_panel.offset_bottom = 200
	_finale_panel.visible = false
	_finale_panel.theme_type_variation = &"CardstockTicket"
	root.add_child(_finale_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	_finale_panel.add_child(vbox)

	var strip := PanelContainer.new()
	strip.theme_type_variation = &"TicketHeaderStrip"
	vbox.add_child(strip)

	var title := Label.new()
	title.text = "MEGA-FABRIK VOLLENDET!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.theme_type_variation = &"MonoTelemetry"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", TCGFactoryTheme.COL_OFFWHITE)
	strip.add_child(title)

	_finale_stats_lbl = Label.new()
	_finale_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_finale_stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_finale_stats_lbl.theme_type_variation = &"MonoTelemetry"
	_finale_stats_lbl.add_theme_color_override("font_color", TCGFactoryTheme.COL_INK)
	vbox.add_child(_finale_stats_lbl)

	var cont_btn := Button.new()
	cont_btn.text = "WEITER IM ENDLESS-MODE"
	cont_btn.custom_minimum_size = Vector2(0, 44)
	cont_btn.theme_type_variation = &"PrimaryStampButton"
	cont_btn.pressed.connect(func():
		_finale_panel.visible = false
		if _player != null and _player.mode == PlayerScript.Mode.UI_MENU:
			_player.set_ui_menu_mode(false)
	)
	vbox.add_child(cont_btn)


func _on_finale_reached() -> void:
	if _finale_panel == null:
		return
	var mins := int(GameState.playtime_seconds / 60.0)
	var secs := int(GameState.playtime_seconds) % 60
	var bp := GameState.get_binder_progress()
	_finale_stats_lbl.text = "Deine Garagen-Druckerei ist zur vollwertigen Mega-Fabrik gewachsen!\n\nSpielzeit: %02d:%02d Min\nVerkaufte Karten: %d\nVerkaufte Booster: %d\nJackpots: %d\nMaster-Binder: %d / %d Varianten\nAktuelles Guthaben: %.1f €" % [
		mins, secs, GameState.total_cards_sold, GameState.total_boosters_sold, GameState.total_jackpots, bp["unlocked"], bp["total"], GameState.money
	]
	_finale_panel.visible = true
	if _player != null:
		_player.set_ui_menu_mode(true)


func _build_placement_panel(root: Control) -> void:
	_placement_panel = PanelContainer.new()
	_placement_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_placement_panel.offset_left = -260
	_placement_panel.offset_right = 260
	_placement_panel.offset_top = -126
	_placement_panel.offset_bottom = -20
	_placement_panel.visible = false
	_placement_panel.theme_type_variation = &"SlateHudPanel"
	root.add_child(_placement_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_placement_panel.add_child(vbox)

	_placement_label = Label.new()
	_placement_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_placement_label.add_theme_font_size_override("font_size", 15)
	_placement_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_placement_label)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 10)
	vbox.add_child(btn_row)

	_place_rotate_btn = Button.new()
	_place_rotate_btn.text = "DREHEN 90 [R]"
	_place_rotate_btn.custom_minimum_size = Vector2(130, 40)
	_place_rotate_btn.theme_type_variation = &"SecondaryOutlineButton"
	_place_rotate_btn.pressed.connect(func():
		if _player != null:
			_player.rotate_placement()
	)
	btn_row.add_child(_place_rotate_btn)

	_place_confirm_btn = Button.new()
	_place_confirm_btn.text = "PLATZIEREN [E]"
	_place_confirm_btn.custom_minimum_size = Vector2(140, 40)
	_place_confirm_btn.theme_type_variation = &"PrimaryStampButton"
	_place_confirm_btn.pressed.connect(func():
		if _player != null:
			_player.confirm_placement()
	)
	btn_row.add_child(_place_confirm_btn)

	_place_cancel_btn = Button.new()
	_place_cancel_btn.text = "ABBRECHEN"
	_place_cancel_btn.custom_minimum_size = Vector2(110, 40)
	_place_cancel_btn.theme_type_variation = &"UtilityFlatButton"
	_place_cancel_btn.pressed.connect(func():
		if _player != null:
			_player.cancel_placement()
	)
	btn_row.add_child(_place_cancel_btn)


func set_placement_hint(text: String, can_rotate: bool) -> void:
	if _placement_panel == null:
		return
	_placement_panel.visible = not text.is_empty()
	if _placement_label != null:
		_placement_label.text = text
	if _place_rotate_btn != null:
		_place_rotate_btn.visible = can_rotate
	if _place_cancel_btn != null:
		_place_cancel_btn.visible = true
	if _place_confirm_btn != null:
		_place_confirm_btn.text = "Platzieren [E]" if can_rotate else "Setzen [E]"


func _layout_build_edit_panel() -> void:
	if _build_edit_panel == null:
		return
	var vrect := get_viewport().get_visible_rect() if get_viewport() != null else Rect2(0, 0, 1280, 720)
	var vw := vrect.size.x if vrect.size.x > 0.0 else 1280.0
	var vh := vrect.size.y if vrect.size.y > 0.0 else 720.0
	var panel_h := clampf(vh * 0.28, 178.0, 210.0)
	if _touch_enabled:
		var left_pad := 184.0 if vw >= 760.0 else 16.0
		_build_edit_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		_build_edit_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_build_edit_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_build_edit_panel.offset_left = left_pad
		_build_edit_panel.offset_right = -16.0
	else:
		var panel_w := clampf(vw - 32.0, 320.0, 880.0)
		var half_w := panel_w * 0.5
		_build_edit_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		_build_edit_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_build_edit_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_build_edit_panel.offset_left = -half_w
		_build_edit_panel.offset_right = half_w
	_build_edit_panel.offset_bottom = -12.0
	_build_edit_panel.offset_top = -12.0 - panel_h


func _build_build_edit_panel(root: Control) -> void:
	_build_edit_panel = PanelContainer.new()
	_build_edit_panel.visible = false
	_build_edit_panel.clip_contents = true
	_build_edit_panel.theme_type_variation = &"SlateHudPanel"
	root.add_child(_build_edit_panel)
	_layout_build_edit_panel()

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	_build_edit_panel.add_child(vbox)

	# Top row: target status + quick mode/done actions
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 6)
	vbox.add_child(top_row)

	_build_edit_label = Label.new()
	_build_edit_label.text = "BAU-MODUS | [1-9] Bauen | [F] Strom | [Q] Abriss | [TAB] Maus"
	_build_edit_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_build_edit_label.clip_text = true
	_build_edit_label.add_theme_font_size_override("font_size", 13)
	top_row.add_child(_build_edit_label)

	_build_power_lbl = Label.new()
	_build_power_lbl.text = "⚡ 0/6 kW"
	_build_power_lbl.add_theme_font_size_override("font_size", 12)
	_build_power_lbl.add_theme_color_override("font_color", Color(0.35, 0.90, 1.0))
	top_row.add_child(_build_power_lbl)

	_build_demolish_btn = Button.new()
	_build_demolish_btn.text = "Abriss [Q]"
	_build_demolish_btn.custom_minimum_size = Vector2(0, 28)
	_build_demolish_btn.theme_type_variation = &"UtilityFlatButton"
	_build_demolish_btn.pressed.connect(func():
		if _player != null and _player.has_method("toggle_demolish_mode"):
			_player.toggle_demolish_mode()
	)
	top_row.add_child(_build_demolish_btn)

	_build_cursor_btn = Button.new()
	_build_cursor_btn.text = "Maus [TAB]"
	_build_cursor_btn.custom_minimum_size = Vector2(0, 28)
	_build_cursor_btn.theme_type_variation = &"UtilityFlatButton"
	_build_cursor_btn.pressed.connect(func():
		if _player != null and _player.has_method("toggle_build_cursor"):
			_player.toggle_build_cursor()
	)
	top_row.add_child(_build_cursor_btn)

	var done_btn := Button.new()
	done_btn.text = "Fertig [B]"
	done_btn.custom_minimum_size = Vector2(0, 28)
	done_btn.theme_type_variation = &"PrimaryStampButton"
	done_btn.pressed.connect(func():
		if _player != null:
			_player.toggle_build_mode()
	)
	top_row.add_child(done_btn)

	# Middle row: Category tabs + target actions + Skill-Tree shortcut (wraps cleanly on narrow frames)
	var tab_row := HFlowContainer.new()
	tab_row.add_theme_constant_override("h_separation", 6)
	tab_row.add_theme_constant_override("v_separation", 4)
	vbox.add_child(tab_row)

	_build_dock_tabs.clear()
	var tab_names := ["Stationen", "Baender", "Strom & Halle", "Upgrades"]
	for i in range(tab_names.size()):
		var tbtn := Button.new()
		tbtn.text = tab_names[i]
		tbtn.custom_minimum_size = Vector2(0, 28)
		tbtn.theme_type_variation = &"PrimaryStampButton" if i == 0 else &"SecondaryOutlineButton"
		tbtn.pressed.connect(_select_build_dock_tab.bind(i))
		tab_row.add_child(tbtn)
		_build_dock_tabs.append(tbtn)

	_build_power_btn = Button.new()
	_build_power_btn.text = "Strom [F]"
	_build_power_btn.custom_minimum_size = Vector2(0, 28)
	_build_power_btn.theme_type_variation = &"SecondaryOutlineButton"
	_build_power_btn.pressed.connect(func():
		if _player != null and _player.has_method("toggle_power_hovered_object"):
			_player.toggle_power_hovered_object()
	)
	tab_row.add_child(_build_power_btn)

	_build_move_btn = Button.new()
	_build_move_btn.text = "Bewegen [E]"
	_build_move_btn.custom_minimum_size = Vector2(0, 28)
	_build_move_btn.theme_type_variation = &"SecondaryOutlineButton"
	_build_move_btn.pressed.connect(func():
		if _player != null:
			_player.move_hovered_object()
	)
	tab_row.add_child(_build_move_btn)

	_build_replace_btn = Button.new()
	_build_replace_btn.text = "Ersetzen"
	_build_replace_btn.custom_minimum_size = Vector2(0, 28)
	_build_replace_btn.theme_type_variation = &"SecondaryOutlineButton"
	_build_replace_btn.pressed.connect(_open_replace_picker)
	tab_row.add_child(_build_replace_btn)

	_build_sell_btn = Button.new()
	_build_sell_btn.text = "Verkaufen [X]"
	_build_sell_btn.custom_minimum_size = Vector2(0, 28)
	_build_sell_btn.theme_type_variation = &"SecondaryOutlineButton"
	_build_sell_btn.pressed.connect(func():
		if _player != null:
			_player.sell_hovered_object()
	)
	tab_row.add_child(_build_sell_btn)

	var full_tree_btn := Button.new()
	full_tree_btn.text = "Skill-Tree"
	full_tree_btn.custom_minimum_size = Vector2(0, 28)
	full_tree_btn.theme_type_variation = &"UtilityFlatButton"
	full_tree_btn.pressed.connect(func():
		if _player != null and _player.mode == PlayerScript.Mode.BUILD_EDIT:
			_player.toggle_build_mode()
		open_upgrade_panel()
	)
	tab_row.add_child(full_tree_btn)

	# Bottom row: Horizontal scrollable hotbar of buildable machines & upgrades
	_build_dock_scroll = ScrollContainer.new()
	_build_dock_scroll.custom_minimum_size = Vector2(0, 76)
	_build_dock_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_build_dock_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_build_dock_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_build_dock_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(_build_dock_scroll)

	_build_dock_grid = HBoxContainer.new()
	_build_dock_grid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_build_dock_grid.add_theme_constant_override("separation", 6)
	_build_dock_scroll.add_child(_build_dock_grid)

	_refresh_build_dock()


func _select_build_dock_tab(tab_idx: int) -> void:
	_build_dock_tab = clampi(tab_idx, 0, 3)
	for i in range(_build_dock_tabs.size()):
		_build_dock_tabs[i].theme_type_variation = &"PrimaryStampButton" if i == _build_dock_tab else &"SecondaryOutlineButton"
	_refresh_build_dock()


func _get_build_dock_items(tab_idx: int) -> Array:
	match tab_idx:
		0:
			return [
				["buy_craft_table", "Basteltisch"],
				["buy_print_table", "Drucktisch"],
				["buy_cut_table", "Schneidetisch"],
				["buy_punch_table", "Stanz-Station"],
				["buy_sort_table", "Sortier / QC"],
				["buy_grading_table", "Grading-Presse"],
				["buy_holo_table", "Holo-Veredler"],
				["buy_booster_table", "Booster-Tisch"],
				["buy_offset_press", "Offset-Presse"],
				["buy_hydraulic_punch", "Hydraulik-Stanze"],
				["buy_basket", "Auffangkorb"],
			]
		1:
			return [
				["buy_conveyor", "Fliessband"],
				["buy_splitter", "Splitter"],
				["buy_merger", "Merger"],
				["conveyor_speed", "Band-Tempo"],
			]
		2:
			return [
				["buy_generator", "Strom-Generator"],
				["buy_power_line", "Stromkabel"],
				["power_capacity", "Netz-Trafo (+4kW)"],
				["power_efficiency", "Starkstrom-Boost"],
				["expand_hall", "Halle +"],
			]
		_:
			return [
				["carry_tier", "Tragekapazitaet"],
				["card_value", "Kartenwert +50%"],
				["unlock_rare", "Rare-Karten"],
				["unlock_legendary", "Legendary"],
				["unlock_mythic", "Mythic 1-of-1"],
				["print_speed", "Maschinen-Tempo"],
				["sheet_size", "Grossbogen"],
				["booster_foil", "Holo-Booster"],
				["vacuum_collector", "Hand-Sauger [V]"],
				["jam_reduction", "Kalibrierung"],
				["miscut_collector", "Miscut-Sammler"],
				["marketing", "Marketing"],
			]


func _refresh_build_dock() -> void:
	if _build_dock_grid == null:
		return
	for ch in _build_dock_grid.get_children():
		ch.queue_free()
	_build_dock_entries.clear()

	var items := _get_build_dock_items(_build_dock_tab)
	for i in range(items.size()):
		var entry: Array = items[i]
		var id: String = str(entry[0])
		var base_label: String = str(entry[1])
		var hk_prefix := "[%d] " % (i + 1) if i < 9 else ""

		var count_tag := ""
		if GameState.MAX_TABLE_COUNTS.has(id) and int(GameState.MAX_TABLE_COUNTS[id]) > 1:
			count_tag = " (%d/%d)" % [GameState.get_table_count(id), int(GameState.MAX_TABLE_COUNTS[id])]
		elif id == "buy_conveyor":
			count_tag = " (%d/%d)" % [GameState.conveyor_count, GameState.get_max_conveyors()]
		elif id == "expand_hall":
			count_tag = " (%d/4)" % GameState.hall_level
		else:
			var lvl_info: Vector2i = GameState.get_upgrade_level_info(id)
			if lvl_info.y > 1:
				count_tag = " (%d/%d)" % [lvl_info.x, lvl_info.y]

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(182, 68)
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		btn.text = ""
		btn.theme_type_variation = &"SecondaryOutlineButton"

		var sub_text := ""
		var sub_color := Color(0.95, 0.88, 0.55)
		if not GameState.is_upgrade_unlocked(id):
			sub_text = GameState.get_upgrade_requirement_text(id)
			sub_color = Color(0.72, 0.76, 0.84)
			btn.disabled = true
			btn.modulate = Color(0.72, 0.75, 0.82)
		elif GameState.is_upgrade_maxed(id):
			sub_text = "MAX"
			sub_color = Color(0.45, 1.0, 0.62)
			btn.disabled = true
			btn.modulate = Color(0.65, 1.0, 0.78)
		else:
			var cost := GameState.get_upgrade_cost(id)
			sub_text = ("%.0f €/Feld" % cost) if id == "buy_conveyor" else ("%.0f €" % cost)
			var can_buy := GameState.can_buy_upgrade(id)
			btn.disabled = not can_buy
			sub_color = Color(1.0, 0.92, 0.45) if can_buy else Color(0.75, 0.78, 0.84)
			btn.modulate = Color(1.0, 0.96, 0.78) if can_buy else Color(0.78, 0.80, 0.86)

		var card_margin := MarginContainer.new()
		card_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
		card_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_margin.add_theme_constant_override("margin_left", 8)
		card_margin.add_theme_constant_override("margin_right", 8)
		card_margin.add_theme_constant_override("margin_top", 6)
		card_margin.add_theme_constant_override("margin_bottom", 6)
		btn.add_child(card_margin)

		var card_hbox := HBoxContainer.new()
		card_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_hbox.add_theme_constant_override("separation", 8)
		card_margin.add_child(card_hbox)

		var tex := _get_ui_sprite(id)
		if tex != null:
			var icon_rect := TextureRect.new()
			icon_rect.texture = tex
			icon_rect.custom_minimum_size = Vector2(36, 36)
			icon_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card_hbox.add_child(icon_rect)

		var text_vbox := VBoxContainer.new()
		text_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_vbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		text_vbox.add_theme_constant_override("separation", 2)
		card_hbox.add_child(text_vbox)

		var title_lbl := Label.new()
		title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_lbl.text = "%s%s%s" % [hk_prefix, base_label, count_tag]
		title_lbl.clip_text = true
		title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		title_lbl.add_theme_font_size_override("font_size", 12)
		title_lbl.add_theme_color_override("font_color", Color(0.96, 0.97, 0.99))
		text_vbox.add_child(title_lbl)

		var sub_lbl := Label.new()
		sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sub_lbl.text = sub_text
		sub_lbl.clip_text = true
		sub_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		sub_lbl.add_theme_font_size_override("font_size", 11)
		sub_lbl.add_theme_color_override("font_color", sub_color)
		text_vbox.add_child(sub_lbl)

		btn.pressed.connect(_on_upgrade_pressed.bind(id))
		_build_dock_grid.add_child(btn)
		_build_dock_entries.append({"id": id, "btn": btn})


func trigger_build_hotkey(slot_idx: int) -> void:
	if _build_edit_panel == null or not _build_edit_panel.visible:
		return
	if slot_idx < 0 or slot_idx >= _build_dock_entries.size():
		return
	var entry: Dictionary = _build_dock_entries[slot_idx]
	var id: String = str(entry.get("id", ""))
	if id.is_empty():
		return
	if GameState.can_buy_upgrade(id):
		_on_upgrade_pressed(id)
	else:
		GameState.play_error_sfx()
		if not GameState.is_upgrade_unlocked(id):
			_show_toast("Gesperrt: %s" % GameState.get_upgrade_requirement_text(id))
		elif GameState.is_upgrade_maxed(id):
			_show_toast("Bereits auf Maximum!")
		else:
			_show_toast("Zu wenig Geld (benötigt %.0f €)!" % GameState.get_upgrade_cost(id))


func set_build_demolish_mode(active: bool) -> void:
	_build_demolish_active = active
	if _build_demolish_btn != null:
		_build_demolish_btn.text = "ABRISS: AN [Q]" if active else "Abriss [Q]"
		_build_demolish_btn.theme_type_variation = &"PrimaryStampButton" if active else &"UtilityFlatButton"
		_build_demolish_btn.modulate = Color(1.0, 0.45, 0.42) if active else Color.WHITE
	_update_build_edit_header()


func set_build_cursor_unlocked(unlocked: bool) -> void:
	_build_cursor_unlocked = unlocked
	if _build_cursor_btn != null:
		_build_cursor_btn.text = "Zielen [TAB]" if unlocked else "Maus [TAB]"
		_build_cursor_btn.theme_type_variation = &"PrimaryStampButton" if unlocked else &"UtilityFlatButton"
	_update_build_edit_header()


func _update_build_edit_header() -> void:
	if _build_edit_label == null:
		return
	if _build_demolish_active:
		if _build_target_has:
			_build_edit_label.text = "ABRISS-MODUS: Klick/%s sofort verkaufen!" % _build_target_name
		else:
			_build_edit_label.text = "ABRISS-MODUS [Q]: Station/Band anschauen & Klick zum Verkaufen"
		_build_edit_label.modulate = Color(1.0, 0.55, 0.48)
		return
	_build_edit_label.modulate = Color.WHITE
	if _build_target_has:
		_build_edit_label.text = "Ausgewählt: %s" % _build_target_name
	elif _build_cursor_unlocked:
		_build_edit_label.text = "DOCK-AUSWAHL: Unten klicken oder ins Feld klicken zum Zielen"
	else:
		_build_edit_label.text = "BAU-MODUS: [1-9] Bauen | [Q] Abriss | [TAB] Maus-Cursor"


func _build_replace_panel(root: Control) -> void:
	_replace_panel = PanelContainer.new()
	_replace_panel.set_anchors_preset(Control.PRESET_CENTER)
	_replace_panel.offset_left = -225
	_replace_panel.offset_right = 225
	_replace_panel.offset_top = -185
	_replace_panel.offset_bottom = 185
	_replace_panel.visible = false
	_replace_panel.theme_type_variation = &"SlateModalPanel"
	root.add_child(_replace_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_replace_panel.add_child(vbox)

	var hdr := HBoxContainer.new()
	vbox.add_child(hdr)
	var lbl := Label.new()
	lbl.text = "TISCH ERSETZEN"
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.theme_type_variation = &"MonoTelemetry"
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", TCGFactoryTheme.COL_OFFWHITE)
	hdr.add_child(lbl)
	var xbtn := Button.new()
	xbtn.text = "X"
	xbtn.custom_minimum_size = Vector2(34, 30)
	xbtn.theme_type_variation = &"UtilityFlatButton"
	xbtn.pressed.connect(func():
		_replace_panel.visible = false
		if not GameState.is_touch_controls():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	)
	hdr.add_child(xbtn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	_replace_list = VBoxContainer.new()
	_replace_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_replace_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_replace_list)


func set_build_edit_target(target_name: String, uid: String, is_table: bool, refund: float, has_target: bool, target_node: Node = null) -> void:
	_build_edit_uid = uid
	_build_target_has = has_target
	_build_target_name = target_name
	_update_build_edit_header()
	if _build_edit_label == null:
		return
	if not has_target:
		_build_move_btn.disabled = true
		_build_replace_btn.disabled = true
		_build_sell_btn.disabled = true
		_build_sell_btn.text = "Verkaufen [X]"
		if _build_power_btn != null:
			_build_power_btn.disabled = true
			_build_power_btn.text = "Strom [F]"
		return
	_build_move_btn.disabled = not is_table
	_build_replace_btn.disabled = not is_table or uid == "buy_generator"
	_build_sell_btn.disabled = false
	_build_sell_btn.text = "Verkaufen (+%.0f €) [X]" % refund
	if _build_power_btn != null:
		var can_pwr: bool = is_table and target_node != null and target_node.has_method("supports_power") and bool(target_node.supports_power())
		_build_power_btn.disabled = not can_pwr
		if can_pwr:
			var is_p := bool(target_node.get("is_powered"))
			var kw := int(target_node.get_power_kw()) if target_node.has_method("get_power_kw") else 2
			_build_power_btn.text = ("Ausstecken [F]" if is_p else "Einstecken (-%dkW) [F]" % kw)
		else:
			_build_power_btn.text = "Strom [F]"


func is_replace_picker_open() -> bool:
	return _replace_panel != null and _replace_panel.visible


func _open_replace_picker() -> void:
	if _replace_panel == null or _replace_list == null or _build_edit_uid == "":
		return
	for ch in _replace_list.get_children():
		ch.queue_free()
	var refund := GameState.get_table_sell_value(_build_edit_uid)
	var opts := [
		["buy_craft_table", "Basteltisch"],
		["buy_print_table", "Drucktisch"],
		["buy_cut_table", "Schneidetisch"],
		["buy_punch_table", "Stanz-Station"],
		["buy_sort_table", "Sortier- / QC-Tisch"],
		["buy_grading_table", "Grading-Presse"],
		["buy_holo_table", "Holo-Veredler"],
		["buy_booster_table", "Booster-Tisch"],
		["buy_offset_press", "Rollen-Offset-Presse"],
		["buy_hydraulic_punch", "Hydraulik-Großstanze"],
	]
	var any_added := false
	for entry in opts:
		var uid: String = entry[0]
		var label_t: String = entry[1]
		if uid == _build_edit_uid or GameState.is_upgrade_maxed(uid):
			continue
		any_added = true
		var cost := GameState.get_upgrade_cost(uid)
		var net := cost - refund
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 46)
		btn.icon = _get_ui_sprite(uid)
		btn.expand_icon = true
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var net_str := ("+%.0f €" % absf(net)) if net < 0.0 else ("-%.0f €" % net)
		btn.text = "%s (%s)" % [label_t, net_str]
		btn.disabled = (GameState.money + refund < cost)
		btn.pressed.connect(func():
			_replace_panel.visible = false
			if not GameState.is_touch_controls():
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			if _player != null:
				_player.replace_hovered_table_with(uid)
		)
		_replace_list.add_child(btn)
	if not any_added:
		var none_lbl := Label.new()
		none_lbl.text = "Alle anderen Tische stehen bereits im Raum."
		none_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_replace_list.add_child(none_lbl)
	_replace_panel.visible = true
	if not GameState.is_touch_controls():
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_upgrade_pressed(id: String) -> void:
	if GameState.buy_upgrade(id):
		if id == "buy_conveyor":
			_show_toast("Start- & Ziel-Station wählen (%.0f €/1x1 Feld)!" % GameState.CONVEYOR_TILE_COST)
		elif id.begins_with("buy_"):
			_show_toast("Bestellt! Jetzt im Raum platzieren.")
		else:
			_show_toast("Upgrade gekauft!")
		_refresh_stats()


func _go_to_main_menu() -> void:
	GameState.save_game()
	NetworkManager.leave_room()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://ui/main_menu.tscn")


func open_upgrade_panel() -> void:
	if _terminal_panel != null:
		_terminal_panel.visible = false
	if _catalog_panel != null:
		_catalog_panel.visible = false
	if _intern_panel != null:
		_intern_panel.visible = false
	_upgrade_panel.visible = true
	if _player != null:
		_player.set_ui_menu_mode(true)
	_refresh_stats()


func open_terminal_shop() -> void:
	_upgrade_panel.visible = false
	if _catalog_panel != null:
		_catalog_panel.visible = false
	_terminal_panel.visible = true
	if _player != null:
		_player.set_ui_menu_mode(true)
	_refresh_stats()


func open_card_catalog() -> void:
	_upgrade_panel.visible = false
	if _terminal_panel != null:
		_terminal_panel.visible = false
	_catalog_panel.visible = true
	if _player != null:
		_player.set_ui_menu_mode(true)
	_refresh_catalog()


func open_intern_panel() -> void:
	if _intern_panel == null:
		return
	if _upgrade_panel != null:
		_upgrade_panel.visible = false
	if _terminal_panel != null:
		_terminal_panel.visible = false
	if _catalog_panel != null:
		_catalog_panel.visible = false
	if _ingame_menu_panel != null:
		_ingame_menu_panel.visible = false
	_intern_panel.visible = true
	if _player != null:
		_player.set_ui_menu_mode(true)
	_refresh_intern_panel()


func toggle_intern_panel() -> void:
	if _intern_panel == null:
		return
	if _intern_panel.visible:
		close_upgrade_panel()
	else:
		open_intern_panel()


func close_upgrade_panel() -> void:
	_upgrade_panel.visible = false
	if _terminal_panel != null:
		_terminal_panel.visible = false
	if _catalog_panel != null:
		_catalog_panel.visible = false
	if _intern_panel != null:
		_intern_panel.visible = false
	if _pack_open_panel != null:
		_pack_open_panel.visible = false
	if _ingame_menu_panel != null:
		_ingame_menu_panel.visible = false
	if _player != null and _player.mode == PlayerScript.Mode.UI_MENU:
		_player.set_ui_menu_mode(false)


func close_all_menus() -> void:
	close_upgrade_panel()


func toggle_ingame_menu() -> void:
	if _ingame_menu_panel == null:
		return
	var next_vis := not _ingame_menu_panel.visible
	if next_vis:
		if _upgrade_panel != null:
			_upgrade_panel.visible = false
		if _intern_panel != null:
			_intern_panel.visible = false
		if _terminal_panel != null:
			_terminal_panel.visible = false
		if _catalog_panel != null:
			_catalog_panel.visible = false
		if _pack_open_panel != null:
			_pack_open_panel.visible = false
		_refresh_ingame_progression()
		_select_ingame_tab("pause")
	_ingame_menu_panel.visible = next_vis
	if _player != null:
		_player.set_ui_menu_mode(next_vis)


func _select_ingame_tab(tid: String) -> void:
	for k in _ingame_menu_views.keys():
		_ingame_menu_views[k].visible = (k == tid)
	for k in _ingame_menu_tabs.keys():
		var info: Dictionary = _ingame_menu_tabs[k]
		var b: Button = info["btn"]
		b.theme_type_variation = &"PrimaryStampButton" if k == tid else &"UtilityFlatButton"


func _refresh_ingame_progression() -> void:
	if _ingame_prog_vb == null:
		return
	for ch in _ingame_prog_vb.get_children():
		ch.queue_free()
	TCGFactoryTheme.build_progression_section(_ingame_prog_vb)


func _build_ingame_menu_panel(root: Control) -> void:
	_ingame_menu_panel = PanelContainer.new()
	_ingame_menu_panel.set_anchors_preset(Control.PRESET_CENTER)
	_ingame_menu_panel.offset_left = -280
	_ingame_menu_panel.offset_right = 280
	_ingame_menu_panel.offset_top = -250
	_ingame_menu_panel.offset_bottom = 250
	_ingame_menu_panel.visible = false
	_ingame_menu_panel.theme_type_variation = &"SlateModalPanel"
	root.add_child(_ingame_menu_panel)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 12)
	_ingame_menu_panel.add_child(root_vb)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	root_vb.add_child(header)

	var title := Label.new()
	title.text = "PAUSE & MENUE"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.theme_type_variation = &"MonoTelemetry"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", TCGFactoryTheme.COL_OFFWHITE)
	header.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "X"
	close_btn.custom_minimum_size = Vector2(36, 32)
	close_btn.theme_type_variation = &"UtilityFlatButton"
	close_btn.pressed.connect(toggle_ingame_menu)
	header.add_child(close_btn)

	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 8)
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	root_vb.add_child(nav)

	var tabs := [
		["pause", "MENUE"],
		["prog", "FORTSCHRITT"],
		["settings", "EINSTELLUNGEN"],
	]
	for t in tabs:
		var tid: String = t[0]
		var b := Button.new()
		b.text = t[1]
		b.custom_minimum_size = Vector2(142, 34)
		b.theme_type_variation = &"UtilityFlatButton"
		b.pressed.connect(_select_ingame_tab.bind(tid))
		nav.add_child(b)
		_ingame_menu_tabs[tid] = {"btn": b}

	var sep := HSeparator.new()
	sep.modulate = Color(1, 1, 1, 0.25)
	root_vb.add_child(sep)

	# Pause view
	var pause_vb := VBoxContainer.new()
	pause_vb.add_theme_constant_override("separation", 10)
	root_vb.add_child(pause_vb)
	_ingame_menu_views["pause"] = pause_vb

	var resume_btn := Button.new()
	resume_btn.text = "WEITERSPIELEN"
	resume_btn.custom_minimum_size = Vector2(0, 48)
	resume_btn.theme_type_variation = &"PrimaryStampButton"
	resume_btn.pressed.connect(toggle_ingame_menu)
	pause_vb.add_child(resume_btn)

	_ingame_save_btn = Button.new()
	_ingame_save_btn.text = "SPIELSTAND SPEICHERN"
	_ingame_save_btn.custom_minimum_size = Vector2(0, 42)
	_ingame_save_btn.theme_type_variation = &"SecondaryOutlineButton"
	_ingame_save_btn.pressed.connect(func():
		GameState.save_game()
		GameState.play_success_sfx()
		_ingame_save_btn.text = "[OK] GESPEICHERT!"
		get_tree().create_timer(1.5).timeout.connect(func():
			if is_instance_valid(_ingame_save_btn):
				_ingame_save_btn.text = "SPIELSTAND SPEICHERN"
		)
	)
	pause_vb.add_child(_ingame_save_btn)

	var main_menu_btn := Button.new()
	main_menu_btn.text = "SPEICHERN & HAUPTMENUE"
	main_menu_btn.custom_minimum_size = Vector2(0, 42)
	main_menu_btn.theme_type_variation = &"UtilityFlatButton"
	main_menu_btn.pressed.connect(_go_to_main_menu)
	pause_vb.add_child(main_menu_btn)

	# Progression view
	var prog_scroll := ScrollContainer.new()
	prog_scroll.visible = false
	prog_scroll.custom_minimum_size = Vector2(0, 340)
	prog_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_vb.add_child(prog_scroll)
	_ingame_menu_views["prog"] = prog_scroll

	_ingame_prog_vb = VBoxContainer.new()
	_ingame_prog_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ingame_prog_vb.add_theme_constant_override("separation", 10)
	prog_scroll.add_child(_ingame_prog_vb)

	# Settings view
	var set_scroll := ScrollContainer.new()
	set_scroll.visible = false
	set_scroll.custom_minimum_size = Vector2(0, 340)
	set_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_vb.add_child(set_scroll)
	_ingame_menu_views["settings"] = set_scroll

	var set_vb := VBoxContainer.new()
	set_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	set_vb.add_theme_constant_override("separation", 10)
	set_scroll.add_child(set_vb)
	TCGFactoryTheme.build_settings_section(set_vb)

	_select_ingame_tab("pause")


func toggle_upgrade_panel() -> void:
	var next_vis := not _upgrade_panel.visible
	_upgrade_panel.visible = next_vis
	if _terminal_panel != null:
		_terminal_panel.visible = false
	if _catalog_panel != null:
		_catalog_panel.visible = false
	if _player != null:
		_player.set_ui_menu_mode(next_vis)
	_refresh_stats()


func _refresh_catalog() -> void:
	if _catalog_list == null:
		return
	if _binder_summary_lbl != null:
		var bp := GameState.get_binder_progress()
		var amult := GameState.get_album_value_mult()
		_binder_summary_lbl.text = "Master-Album: %d/%d Varianten (Wert-Bonus: x%.2f) [N H M J G]" % [bp["unlocked"], bp["total"], amult]
	if _catalog_new_rare_btn != null:
		_catalog_new_rare_btn.disabled = not GameState.unlock_rare
		_catalog_new_rare_btn.text = "+ Rare (1.8x)" if GameState.unlock_rare else "Rare (Upgrade)"
	if _catalog_new_leg_btn != null:
		_catalog_new_leg_btn.disabled = not GameState.unlock_legendary
		_catalog_new_leg_btn.text = "+ Legendary (3.5x)" if GameState.unlock_legendary else "Legendary (Upgrade)"
	if _catalog_new_mythic_btn != null:
		_catalog_new_mythic_btn.disabled = not GameState.unlock_mythic
		_catalog_new_mythic_btn.text = "+ Mythic (6.0x)" if GameState.unlock_mythic else "Mythic (500 €)"
	if _catalog_mix_btn != null:
		var dis_mix := GameState.card_designs.size() < 2
		_catalog_mix_btn.disabled = dis_mix
		if dis_mix:
			_catalog_mix_btn.text = "Bogen-Mix: Erstelle >= 2 Motive"
		else:
			_catalog_mix_btn.text = "Bogen-Mix (mehrere Motive/Bogen): %s" % ("AN" if GameState.sheet_mix_mode else "AUS")
	if _catalog_rotate_btn != null:
		var dis := GameState.card_designs.size() < 2
		_catalog_rotate_btn.disabled = dis
		if dis:
			_catalog_rotate_btn.text = "Set-Rotation: >= 2 Karten"
		else:
			_catalog_rotate_btn.text = "Auto-Rotation: %s" % ("AN" if GameState.auto_rotate_cards else "AUS")

	for child in _catalog_list.get_children():
		child.queue_free()

	for d in GameState.card_designs:
		var cid := int(d["id"])
		var cname := str(d["name"])
		var rarity := str(d["rarity"])
		var printed := int(d["printed_count"])
		var misprints := int(d["misprint_count"])
		var val := GameState.get_card_sell_value(1.0, cid)
		var is_active := (cid == GameState.active_card_id)

		var row_panel := PanelContainer.new()
		row_panel.theme_type_variation = &"LedgerSubBox" if is_active else &"MatInsetPanel"
		_catalog_list.add_child(row_panel)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 10)
		row_panel.add_child(hbox)

		var tex_rect := TextureRect.new()
		tex_rect.texture = d["card_texture"]
		tex_rect.custom_minimum_size = Vector2(44, 62)
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		hbox.add_child(tex_rect)

		var info_vbox := VBoxContainer.new()
		info_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hbox.add_child(info_vbox)

		var el_str := str(d.get("element", "Feuer"))
		var atk_val := int(d.get("atk", 30))
		var hp_val := int(d.get("hp", 50))
		var title_lbl := Label.new()
		title_lbl.text = "%s [%s | %s]%s" % [cname, el_str, rarity, " * AKTIV" if is_active else ""]
		title_lbl.add_theme_font_size_override("font_size", 15)
		if is_active:
			title_lbl.add_theme_color_override("font_color", TCGFactoryTheme.COL_INK)
		elif rarity == "Mythic":
			title_lbl.add_theme_color_override("font_color", TCGFactoryTheme.COL_CMYK_M)
		elif rarity == "Legendary":
			title_lbl.add_theme_color_override("font_color", TCGFactoryTheme.COL_CMYK_Y)
		elif rarity == "Rare":
			title_lbl.add_theme_color_override("font_color", TCGFactoryTheme.COL_CMYK_C)
		else:
			title_lbl.add_theme_color_override("font_color", TCGFactoryTheme.COL_OFFWHITE)
		info_vbox.add_child(title_lbl)

		var stats_lbl := Label.new()
		var b: Dictionary = d.get("binder", {})
		var badges := "[%sN %sH %sM %sJ %sG]" % [
			"+" if bool(b.get("normal", false)) else "-",
			"+" if bool(b.get("holo", false)) else "-",
			"+" if bool(b.get("misprint", false)) else "-",
			"+" if bool(b.get("jackpot", false)) else "-",
			"+" if bool(b.get("graded", false)) else "-",
		]
		stats_lbl.text = "ATK %d / HP %d | Gedruckt: %d | Wert: %.1f EUR | %s" % [atk_val, hp_val, printed, val, badges]
		stats_lbl.theme_type_variation = &"MonoTelemetry"
		stats_lbl.add_theme_color_override("font_color", TCGFactoryTheme.COL_INK_MUTED if is_active else TCGFactoryTheme.COL_CARDSTOCK_ALT)
		info_vbox.add_child(stats_lbl)

		var btn_col := VBoxContainer.new()
		btn_col.add_theme_constant_override("separation", 4)
		hbox.add_child(btn_col)

		var sel_btn := Button.new()
		sel_btn.text = "Aktiv" if is_active else "Auswählen"
		sel_btn.disabled = is_active
		sel_btn.custom_minimum_size = Vector2(96, 28)
		sel_btn.pressed.connect(func():
			GameState.select_active_card(cid)
			GameState.play_pickup_sfx()
		)
		btn_col.add_child(sel_btn)

		var rand_btn := Button.new()
		rand_btn.text = "Neu würfeln"
		rand_btn.custom_minimum_size = Vector2(96, 28)
		rand_btn.pressed.connect(func():
			GameState.select_active_card(cid)
			GameState.randomize_motif()
			GameState.play_tick_sfx(0.7)
		)
		btn_col.add_child(rand_btn)


func set_motif_editor_visible(v: bool) -> void:
	_motif_panel.visible = v
	if v:
		if _motif_draw_box != null:
			_motif_draw_box.visible = false
		if _motif_toggle_btn != null:
			_motif_toggle_btn.text = "Malen [+]"
		_refresh_motif_designs()
		_motif_panel.reset_size()


func on_vacuum_toggled(equipped: bool) -> void:
	if _touch_vacuum_btn != null:
		_touch_vacuum_btn.text = "Sauger: AN" if equipped else "Sauger"
	if _touch_interact_btn != null:
		_touch_interact_btn.visible = (_player == null or _player.mode == PlayerScript.Mode.FPS) and not equipped
	if _touch_take_btn != null:
		_touch_take_btn.visible = _touch_enabled and (_player == null or _player.mode == PlayerScript.Mode.FPS) and not equipped and not _secondary_prompt_text.is_empty()
	if _touch_vacuum_hold_btn != null:
		_touch_vacuum_hold_btn.visible = _touch_enabled and (_player != null and _player.mode == PlayerScript.Mode.FPS) and equipped


func set_prompt(text: String) -> void:
	_primary_prompt_text = text
	_refresh_prompt_display()
	_crosshair.visible = (_player == null or _player.mode == PlayerScript.Mode.FPS or _player.mode == PlayerScript.Mode.PLACE_CONVEYOR or _player.mode == PlayerScript.Mode.BUILD_EDIT)
	if _touch_interact_btn != null:
		_touch_interact_btn.disabled = text.is_empty()


func set_secondary_prompt(text: String) -> void:
	_secondary_prompt_text = text
	_refresh_prompt_display()
	var vac_eq: bool = (_player != null and "vacuum_equipped" in _player and _player.vacuum_equipped)
	if _touch_take_btn != null:
		_touch_take_btn.visible = _touch_enabled and (_player == null or _player.mode == PlayerScript.Mode.FPS) and not vac_eq and not text.is_empty()
		if not text.is_empty():
			var short_t := text.replace("[Q] ", "")
			_touch_take_btn.text = short_t


func _refresh_prompt_display() -> void:
	var combined := _primary_prompt_text
	if not _secondary_prompt_text.is_empty():
		combined = (_primary_prompt_text + "\n" + _secondary_prompt_text) if not _primary_prompt_text.is_empty() else _secondary_prompt_text
	_prompt_label.text = combined
	if _prompt_panel != null:
		_prompt_panel.visible = not combined.is_empty()


func set_station_hint(text: String) -> void:
	_station_hint_label.text = text
	_station_hint_panel.visible = not text.is_empty()


func is_minigame_action_held() -> bool:
	return _minigame_action_held


func set_minigame_state(data: Dictionary) -> void:
	if _minigame_panel == null:
		return
	var vis: bool = data.get("visible", false)
	_minigame_panel.visible = vis
	if not vis:
		_minigame_action_held = false
		return

	_minigame_title.text = str(data.get("title", "STATION"))
	var prog := clampf(float(data.get("progress", 0.0)), 0.0, 1.0)
	_minigame_progress.value = prog * 100.0
	_minigame_instruction.text = str(data.get("instruction", ""))

	var action_text: String = str(data.get("action_btn_text", ""))
	if action_text.is_empty():
		_minigame_action_btn.visible = false
		_minigame_action_held = false
	else:
		_minigame_action_btn.text = action_text
		_minigame_action_btn.visible = true

	var take_text: String = str(data.get("take_btn_text", ""))
	var take_cb = data.get("take_cb", Callable())
	if _minigame_take_btn != null:
		if not take_text.is_empty() and take_cb is Callable and (take_cb as Callable).is_valid():
			_minigame_take_btn.text = take_text
			_minigame_take_cb = take_cb
			_minigame_take_btn.visible = true
		else:
			_minigame_take_btn.visible = false
			_minigame_take_cb = Callable()

	for child in _minigame_steps_box.get_children():
		child.queue_free()
	var steps: Array = data.get("steps", [])
	var cur_step: int = int(data.get("current_step", 0))
	for i in range(steps.size()):
		var pill := PanelContainer.new()
		pill.theme_type_variation = &"LedgerSubBox" if i == cur_step else &"MatInsetPanel"
		var col: Color = TCGFactoryTheme.COL_INK if i == cur_step else (TCGFactoryTheme.COL_CMYK_C if i < cur_step else TCGFactoryTheme.COL_SLATE_BORDER)
		var lbl := Label.new()
		lbl.theme_type_variation = &"MonoTelemetry"
		lbl.add_theme_color_override("font_color", col)
		if i < cur_step:
			lbl.text = str(steps[i])
		elif i == cur_step:
			lbl.text = "> " + str(steps[i])
		else:
			lbl.text = str(steps[i])
		pill.add_child(lbl)
		_minigame_steps_box.add_child(pill)


func _on_action_feedback(_text: String, color: Color, is_success: bool) -> void:
	# Top-middle notification banners removed; sales use yellow floating 3D text.
	if _flash_border != null and is_success:
		if _flash_tween != null and _flash_tween.is_valid():
			_flash_tween.kill()
		_flash_border.border_color = Color(color.r, color.g, color.b, 0.45)
		_flash_tween = create_tween()
		_flash_tween.tween_property(_flash_border, "border_color:a", 0.0, 0.35).set_ease(Tween.EASE_OUT)


func _show_toast(text: String) -> void:
	_toast_label.text = text
	_toast_timer = 2.6


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_label.text = ""

	if _hc_modal != null and _hc_modal.visible and _hc_completing:
		_hc_split_anim = clampf(_hc_split_anim + delta * 3.5, 0.0, 1.0)
		_hc_canvas.queue_redraw()

	if _hand_craft_panel == null:
		return

	var in_fps: bool = (_player != null and _player.mode == PlayerScript.Mode.FPS)
	var mg_active: bool = (_minigame_panel != null and _minigame_panel.visible)
	var hc_info: Dictionary = GameState.get_hand_craft_info() if (in_fps and not mg_active) else {"possible": false}
	if hc_info.get("possible", false):
		_hand_craft_panel.visible = true
		_hand_craft_label.text = "[F] %s" % str(hc_info["label"])
		_hand_craft_btn.text = str(hc_info.get("btn_label", "WERKZEUG [F]"))
		if Input.is_key_pressed(KEY_F) and not _hc_modal.visible:
			_open_hand_craft_modal(false, null)
	else:
		_hand_craft_panel.visible = false


func open_table_craft_modal(station) -> void:
	_open_hand_craft_modal(true, station)


func close_craft_modal_from_station() -> void:
	if _hc_modal != null and _hc_modal.visible:
		_hc_modal.visible = false
		_hc_mode = -1
		_hc_from_table = false
		_hc_active_station = null
		_hc_dragging = false
		_hc_completing = false


func _open_hand_craft_modal(from_table: bool = false, station = null) -> void:
	var hc_info := GameState.get_table_craft_info() if from_table else GameState.get_hand_craft_info()
	if not hc_info.get("possible", false):
		return
	var rig: Node3D = null
	if from_table and station != null and station.has_method("get_craft_rig"):
		rig = station.get_craft_rig()
	elif _player != null and _player.has_method("get_hand_craft_rig"):
		rig = _player.get_hand_craft_rig()
	if rig == null:
		return

	_hc_from_table = from_table
	_hc_active_station = station
	_hc_3d_rig = rig
	if not rig.craft_state_updated.is_connected(_on_3d_craft_state_updated):
		rig.craft_state_updated.connect(_on_3d_craft_state_updated)
	if not rig.craft_completed.is_connected(_on_3d_craft_completed):
		rig.craft_completed.connect(_on_3d_craft_completed)

	if not from_table and _player != null and _player.has_method("enter_hand_craft"):
		_player.enter_hand_craft()

	if not rig.start_craft(from_table):
		return
	_hc_modal.visible = true


func _on_3d_craft_state_updated(state: Dictionary) -> void:
	if _hc_modal == null:
		return
	_hc_title.text = str(state.get("title", "3D-WERKBANK"))
	_hc_instruction.text = str(state.get("instruction", ""))
	_hc_progress_bar.value = float(state.get("progress", 0.0))
	if _hc_color_row != null:
		_hc_color_row.visible = bool(state.get("show_colors", false))


func _on_3d_craft_completed(res: Dictionary) -> void:
	if res.get("ok", false):
		var out_q := float(res.get("quality", 1.0))
		var qual_tag := " (MINT!)" if out_q >= 1.05 else (" (VERSCHNITTEN!)" if out_q < 0.85 else (" (100% Tisch!)" if _hc_from_table else ""))
		var next_t: int = int(res["next_type"])
		var msg := ""
		if next_t == GameState.ItemType.UNCUT_SHEET:
			msg = "3D-Bogen bemalt -> Schere nutzen!"
		elif next_t == GameState.ItemType.CARD_STRIP:
			msg = "%d Streifen geschnitten%s!" % [int(res["count"]), qual_tag]
		elif next_t == GameState.ItemType.FINISHED_CARD:
			msg = "%d Karten fertig%s -> ab in die Kiste!" % [int(res["count"]), qual_tag]
		GameState.action_feedback.emit(msg, Color(0.35, 1.0, 0.55) if out_q >= 0.85 else Color(1.0, 0.65, 0.25), true)
		if _hc_active_station != null and _hc_active_station.has_method("pulse_feedback"):
			_hc_active_station.pulse_feedback(Color(0.3, 1.0, 0.5))
		NetworkManager.request_sync_soon()
		var next_info := GameState.get_table_craft_info() if _hc_from_table else GameState.get_hand_craft_info()
		if next_info.get("possible", false) and _hc_3d_rig != null and _hc_3d_rig.start_craft(_hc_from_table):
			return
	_close_hand_craft_modal()


func _close_hand_craft_modal() -> void:
	if _hc_modal == null:
		return
	if _hc_3d_rig != null and _hc_3d_rig.has_method("stop_craft"):
		_hc_3d_rig.stop_craft()
	_hc_3d_rig = null
	_hc_modal.visible = false
	_hc_mode = -1
	_hc_from_table = false
	_hc_active_station = null
	_hc_dragging = false
	_hc_completing = false
	if _player != null and _player.mode == PlayerScript.Mode.STATION:
		_player.exit_station()


func _hc_card_rects() -> Array[Rect2]:
	var s := _hc_canvas.size
	var cw := 102.0
	var ch := 142.0
	var gap := 12.0
	var x0 := (s.x - (cw * 2.0 + gap)) * 0.5
	var y0 := (s.y - (ch * 2.0 + gap)) * 0.5
	return [
		Rect2(x0, y0, cw, ch),
		Rect2(x0 + cw + gap, y0, cw, ch),
		Rect2(x0, y0 + ch + gap, cw, ch),
		Rect2(x0 + cw + gap, y0 + ch + gap, cw, ch),
	]


func _draw_scissors(pos: Vector2, horizontal: bool, phase: float) -> void:
	var snip := 0.25 + 0.22 * absf(sin(phase * 26.0))
	var dir := Vector2(1, 0) if horizontal else Vector2(0, 1)
	var b1 := dir.rotated(snip)
	var b2 := dir.rotated(-snip)
	var h1 := (-dir).rotated(-snip * 0.85)
	var h2 := (-dir).rotated(snip * 0.85)
	_hc_canvas.draw_line(pos, pos + b1 * 22.0, Color(0.84, 0.88, 0.94), 4.0)
	_hc_canvas.draw_line(pos, pos + b2 * 22.0, Color(0.70, 0.75, 0.82), 4.0)
	_hc_canvas.draw_line(pos, pos + h1 * 15.0, Color(0.92, 0.28, 0.24), 4.0)
	_hc_canvas.draw_line(pos, pos + h2 * 15.0, Color(0.92, 0.28, 0.24), 4.0)
	_hc_canvas.draw_circle(pos + h1 * 17.0, 6.0, Color(0.92, 0.28, 0.24), false, 2.5)
	_hc_canvas.draw_circle(pos + h2 * 17.0, 6.0, Color(0.92, 0.28, 0.24), false, 2.5)
	_hc_canvas.draw_circle(pos, 3.0, Color.WHITE)


func _draw_brush(pos: Vector2, col: Color) -> void:
	var tip := pos
	var shaft_end := pos + Vector2(20, -28)
	_hc_canvas.draw_line(tip, tip + Vector2(5, -7), col, 6.0)
	_hc_canvas.draw_line(tip + Vector2(5, -7), tip + Vector2(8, -11), Color(0.78, 0.80, 0.85), 6.0)
	_hc_canvas.draw_line(tip + Vector2(8, -11), shaft_end, Color(0.88, 0.62, 0.28), 7.0)
	_hc_canvas.draw_circle(tip, 3.5, col)


func _hc_art_rect_for_card(r: Rect2) -> Rect2:
	var pad_x := 11.0
	return Rect2(r.position + Vector2(pad_x, 22.0), Vector2(r.size.x - pad_x * 2.0, r.size.x - pad_x * 2.0))


func _hc_strip_trim_rects(s: Vector2) -> Array[Rect2]:
	var tw := 290.0
	var th := 196.0
	var tx := (s.x - tw) * 0.5
	var ty := (s.y - th) * 0.5
	return [
		Rect2(tx - 10, ty - 14, tw + 20, 32), # 0: Top margin
		Rect2(tx - 10, ty + th - 18, tw + 20, 32), # 1: Bottom margin
		Rect2(tx - 14, ty - 6, 34, th + 12), # 2: Left margin
		Rect2(tx + tw - 20, ty - 6, 34, th + 12), # 3: Right margin
	]


func _hc_card_pair_rects(s: Vector2) -> Array[Rect2]:
	var tw := 290.0
	var th := 196.0
	var tx := (s.x - tw) * 0.5
	var ty := (s.y - th) * 0.5
	var sep := 14.0 + _hc_split_anim * 12.0
	var cw := 124.0
	var ch := 174.0
	return [
		Rect2(tx + 12.0 - sep * 0.5, ty + 11.0, cw, ch),
		Rect2(tx + tw - 12.0 - cw + sep * 0.5, ty + 11.0, cw, ch),
	]


func _hc_corner_trim_rects(s: Vector2) -> Array[Rect2]:
	var cards := _hc_card_pair_rects(s)
	var out: Array[Rect2] = []
	var hit := 30.0
	for cr in cards:
		out.append(Rect2(cr.position.x - 6, cr.position.y - 6, hit, hit)) # TL
		out.append(Rect2(cr.end.x - hit + 6, cr.position.y - 6, hit, hit)) # TR
		out.append(Rect2(cr.position.x - 6, cr.end.y - hit + 6, hit, hit)) # BL
		out.append(Rect2(cr.end.x - hit + 6, cr.end.y - hit + 6, hit, hit)) # BR
	return out


func _hc_guide_color() -> Color:
	if _hc_dev_samples <= 0:
		return Color(0.25, 0.95, 0.50)
	var avg := _hc_dev_accum / float(_hc_dev_samples)
	if avg < 14.0:
		return Color(0.25, 0.95, 0.50)
	if avg < 30.0:
		return Color(1.0, 0.82, 0.22)
	return Color(1.0, 0.32, 0.26)


func _hc_compute_accuracy() -> float:
	if _hc_dev_samples <= 0:
		return 1.0
	var avg := _hc_dev_accum / float(_hc_dev_samples)
	if avg < 12.0:
		return 1.22
	if avg < 24.0:
		return 1.05
	if avg < 40.0:
		return 0.88
	return 0.65


func _on_hc_canvas_draw() -> void:
	var s := _hc_canvas.size
	_hc_canvas.draw_rect(Rect2(Vector2.ZERO, s), Color(0.13, 0.16, 0.21))
	if _hc_mode == 0:
		var rects := _hc_card_rects()
		var sheet_bg := Rect2(rects[0].position - Vector2(10, 10), Vector2(rects[1].end.x - rects[0].position.x + 20, rects[2].end.y - rects[0].position.y + 20))
		_hc_canvas.draw_rect(sheet_bg, Color(0.93, 0.91, 0.85))
		for i in range(4):
			var r: Rect2 = rects[i]
			var card_p: float = _hc_card_progress[i] if i < _hc_card_progress.size() else 0.0
			var card_done := card_p >= 0.999
			# Outer card border & cream frame
			_hc_canvas.draw_rect(r, Color(0.18, 0.20, 0.24))
			_hc_canvas.draw_rect(r.grow(-3.0), Color(0.95, 0.92, 0.84))
			# Header bar + title lines + rarity gem
			var hdr := Rect2(r.position + Vector2(6, 6), Vector2(r.size.x - 12, 13))
			_hc_canvas.draw_rect(hdr, GameState.motif_color)
			_hc_canvas.draw_rect(Rect2(hdr.position + Vector2(4, 4), Vector2(42, 3)), Color(0.98, 0.98, 0.96))
			_hc_canvas.draw_rect(Rect2(hdr.end.x - 12, hdr.position.y + 2, 9, 9), Color(0.18, 0.20, 0.24))
			_hc_canvas.draw_rect(Rect2(hdr.end.x - 10, hdr.position.y + 4, 5, 5), Color(0.76, 0.78, 0.82))
			# Art window
			var inner := _hc_art_rect_for_card(r)
			_hc_canvas.draw_rect(inner.grow(2.0), Color(0.18, 0.20, 0.24))
			if i < _hc_card_textures.size() and _hc_card_textures[i] != null:
				_hc_canvas.draw_texture_rect(_hc_card_textures[i], inner, false)
			# Type divider & rules box
			var div_y := inner.end.y + 4.0
			_hc_canvas.draw_rect(Rect2(r.position.x + 8, div_y, r.size.x - 16, 5), GameState.motif_color.darkened(0.2))
			var box_y := div_y + 7.0
			var box_h := maxf(14.0, r.end.y - box_y - 11.0)
			_hc_canvas.draw_rect(Rect2(r.position.x + 8, box_y, r.size.x - 16, box_h), Color(0.89, 0.86, 0.78))
			_hc_canvas.draw_rect(Rect2(r.position.x + 12, box_y + 4, r.size.x * 0.52, 2.5), Color(0.28, 0.30, 0.35))
			_hc_canvas.draw_rect(Rect2(r.position.x + 12, box_y + 9, r.size.x * 0.62, 2.0), Color(0.60, 0.58, 0.52))
			# Mini progress bar at bottom of each card
			var bar_w := r.size.x - 16
			_hc_canvas.draw_rect(Rect2(r.position + Vector2(8, r.size.y - 8), Vector2(bar_w, 4)), Color(0.72, 0.69, 0.63))
			_hc_canvas.draw_rect(Rect2(r.position + Vector2(8, r.size.y - 8), Vector2(bar_w * clampf(card_p, 0.0, 1.0), 4)), Color(0.22, 0.85, 0.45) if card_done else Color(0.95, 0.70, 0.24))
			var border_col := Color(0.22, 0.85, 0.45) if card_done else (Color(0.95, 0.70, 0.24) if card_p > 0.0 else Color(0.45, 0.48, 0.52))
			_hc_canvas.draw_rect(r, border_col, false, 3.0 if card_done else 1.5)
		_draw_brush(_hc_cursor_pos, GameState.motif_color)
	elif _hc_mode == 1:
		var sw := 214.0
		var sh := 304.0
		var sx := (s.x - sw) * 0.5
		var sy := (s.y - sh) * 0.5
		var split_off := _hc_split_anim * 24.0
		if GameState.sheet_texture != null:
			var tex_sz := GameState.sheet_texture.get_size()
			var top_r := Rect2(sx, sy - split_off, sw, sh * 0.5)
			var bot_r := Rect2(sx, sy + sh * 0.5 + split_off, sw, sh * 0.5)
			_hc_canvas.draw_texture_rect_region(GameState.sheet_texture, top_r, Rect2(0, 0, tex_sz.x, tex_sz.y * 0.5))
			_hc_canvas.draw_texture_rect_region(GameState.sheet_texture, bot_r, Rect2(0, tex_sz.y * 0.5, tex_sz.x, tex_sz.y * 0.5))
		var line_y := sy + sh * 0.5
		_hc_canvas.draw_dashed_line(Vector2(sx - 16, line_y), Vector2(sx + sw + 16, line_y), _hc_guide_color(), 3.0, 8.0)
		var cut_x := lerpf(sx - 12, sx + sw + 12, _hc_cut_progress)
		_hc_canvas.draw_line(Vector2(sx - 12, line_y), Vector2(cut_x, line_y), Color(1.0, 0.85, 0.25), 4.0)
		_draw_scissors(Vector2(cut_x, line_y), true, _hc_cut_progress)
	elif _hc_mode == 2:
		var tw := 290.0
		var th := 196.0
		var tx := (s.x - tw) * 0.5
		var ty := (s.y - th) * 0.5
		if _hc_strip_phase == 0:
			var strip_tex := GameState.get_strip_texture_for(GameState.active_card_id, _hc_cut_step % 2)
			if strip_tex != null:
				_hc_canvas.draw_texture_rect(strip_tex, Rect2(tx, ty, tw, th), false)
			var line_x := tx + tw * 0.5
			_hc_canvas.draw_dashed_line(Vector2(line_x, ty - 16), Vector2(line_x, ty + th + 16), _hc_guide_color(), 3.0, 8.0)
			var cut_y := lerpf(ty - 12, ty + th + 12, _hc_cut_progress)
			_hc_canvas.draw_line(Vector2(line_x, ty - 12), Vector2(line_x, cut_y), Color(1.0, 0.85, 0.25), 4.0)
			_draw_scissors(Vector2(line_x, cut_y), false, _hc_cut_progress)
		elif _hc_strip_phase == 1:
			# Phase 1: 2 separated cards with visible outer blank paper margins to trim!
			var pair := _hc_card_pair_rects(s)
			var sep := 14.0 + _hc_split_anim * 12.0
			var mt := 0.0 if _hc_edges_trimmed[0] else 12.0
			var mb := 0.0 if _hc_edges_trimmed[1] else 12.0
			var ml := 0.0 if _hc_edges_trimmed[2] else 12.0
			var mr := 0.0 if _hc_edges_trimmed[3] else 12.0
			var c_tex := GameState.get_card_texture_for(GameState.active_card_id)
			for cr in pair:
				var bleed := Rect2(cr.position.x - ml, cr.position.y - mt, cr.size.x + ml + mr, cr.size.y + mt + mb)
				_hc_canvas.draw_rect(bleed, Color(0.93, 0.91, 0.85))
				if c_tex != null:
					_hc_canvas.draw_texture_rect(c_tex, cr, false)
			var edge_lines := [
				[Vector2(tx - 16, ty + 11), Vector2(tx + tw + 16, ty + 11)], # Top
				[Vector2(tx - 16, ty + th - 11), Vector2(tx + tw + 16, ty + th - 11)], # Bottom
				[Vector2(tx + 12 - sep * 0.5, ty - 10), Vector2(tx + 12 - sep * 0.5, ty + th + 10)], # Left
				[Vector2(tx + tw - 12 + sep * 0.5, ty - 10), Vector2(tx + tw - 12 + sep * 0.5, ty + th + 10)], # Right
			]
			for ei in range(4):
				if not _hc_edges_trimmed[ei]:
					var p0: Vector2 = edge_lines[ei][0]
					var p1: Vector2 = edge_lines[ei][1]
					_hc_canvas.draw_dashed_line(p0, p1, Color(0.22, 0.95, 0.65), 3.0, 7.0)
			_draw_scissors(_hc_cursor_pos, _hc_cursor_pos.y < ty + 28 or _hc_cursor_pos.y > ty + th - 28, _hc_cut_progress)
		else:
			# Phase 2: Trim all 8 sharp corners!
			var pair := _hc_card_pair_rects(s)
			var c_tex := GameState.get_card_texture_for(GameState.active_card_id)
			var bg_col := Color(0.13, 0.16, 0.21)
			var cut_len := 14.0
			for ci in range(2):
				var cr: Rect2 = pair[ci]
				if c_tex != null:
					_hc_canvas.draw_texture_rect(c_tex, cr, false)
				var base_idx := ci * 4
				var corners := [
					[cr.position, Vector2(cut_len, 0), Vector2(0, cut_len)], # TL
					[Vector2(cr.end.x, cr.position.y), Vector2(-cut_len, 0), Vector2(0, cut_len)], # TR
					[Vector2(cr.position.x, cr.end.y), Vector2(cut_len, 0), Vector2(0, -cut_len)], # BL
					[cr.end, Vector2(-cut_len, 0), Vector2(0, -cut_len)], # BR
				]
				for k in range(4):
					var pt: Vector2 = corners[k][0]
					var d1: Vector2 = corners[k][1]
					var d2: Vector2 = corners[k][2]
					if _hc_corners_trimmed[base_idx + k]:
						# Visually clip sharp corner
						_hc_canvas.draw_colored_polygon(PackedVector2Array([pt, pt + d1 * 0.65, pt + d2 * 0.65]), bg_col)
					else:
						# Show untrimmed sharp paper corner + diagonal snip guide
						_hc_canvas.draw_colored_polygon(PackedVector2Array([pt, pt + d1 * 0.85, pt + d2 * 0.85]), Color(0.93, 0.91, 0.85))
						_hc_canvas.draw_dashed_line(pt + d1, pt + d2, Color(0.25, 0.98, 0.55), 2.5, 4.0)
			_draw_scissors(_hc_cursor_pos, false, _hc_cut_progress)


func _hc_try_trim_edge(pos: Vector2) -> void:
	if _hc_mode != 2 or _hc_strip_phase != 1 or _hc_completing:
		return
	var trim_rects := _hc_strip_trim_rects(_hc_canvas.size)
	var changed := false
	for ei in range(4):
		if not _hc_edges_trimmed[ei] and trim_rects[ei].has_point(pos):
			_hc_edges_trimmed[ei] = true
			GameState.play_cut_sfx()
			changed = true
	if not changed:
		return
	var done_edges := 0
	for b in _hc_edges_trimmed:
		if b:
			done_edges += 1
	var step_frac := 0.4 + 0.3 * (float(done_edges) / 4.0)
	_hc_progress_bar.value = ((float(_hc_cut_step) + step_frac) / float(_hc_cut_total)) * 100.0
	_hc_instruction.text = ("Streifen %d/%d: " % [_hc_cut_step + 1, _hc_cut_total] if _hc_cut_total > 1 else "") + "2. Überstehende Ränder abschneiden (%d/4)!" % done_edges
	_hc_canvas.queue_redraw()
	if done_edges >= 4:
		_hc_strip_phase = 2
		_hc_corners_trimmed = [false, false, false, false, false, false, false, false]
		GameState.play_step_complete_sfx()
		_hc_instruction.text = ("Streifen %d/%d: " % [_hc_cut_step + 1, _hc_cut_total] if _hc_cut_total > 1 else "") + "3. Alle 8 Ecken abrunden (0/8)!"
		_hc_canvas.queue_redraw()


func _hc_try_trim_corner(pos: Vector2) -> void:
	if _hc_mode != 2 or _hc_strip_phase != 2 or _hc_completing:
		return
	var corner_rects := _hc_corner_trim_rects(_hc_canvas.size)
	var changed := false
	for ci in range(8):
		if not _hc_corners_trimmed[ci] and corner_rects[ci].has_point(pos):
			_hc_corners_trimmed[ci] = true
			GameState.play_cut_sfx()
			changed = true
	if not changed:
		return
	var done_corners := 0
	for b in _hc_corners_trimmed:
		if b:
			done_corners += 1
	var step_frac := 0.7 + 0.3 * (float(done_corners) / 8.0)
	_hc_progress_bar.value = ((float(_hc_cut_step) + step_frac) / float(_hc_cut_total)) * 100.0
	_hc_instruction.text = ("Streifen %d/%d: " % [_hc_cut_step + 1, _hc_cut_total] if _hc_cut_total > 1 else "") + "3. Alle 8 Ecken abrunden (%d/8)!" % done_corners
	_hc_canvas.queue_redraw()
	if done_corners >= 8:
		_hc_accuracy = _hc_compute_accuracy()
		_advance_or_complete_cut()


func _on_hc_canvas_input(event: InputEvent) -> void:
	if _hc_mode == -1 or _hc_completing:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_hc_dragging = event.pressed
		_hc_last_pos = event.position
		_hc_cursor_pos = event.position
		if _hc_dragging and _hc_mode == 0:
			_hc_paint_at(event.position, 0.08)
		elif _hc_dragging and _hc_mode == 2 and _hc_strip_phase == 1:
			_hc_try_trim_edge(event.position)
		elif _hc_dragging and _hc_mode == 2 and _hc_strip_phase == 2:
			_hc_try_trim_corner(event.position)
		else:
			_hc_canvas.queue_redraw()
	elif event is InputEventMouseMotion:
		_hc_cursor_pos = event.position
		if not _hc_dragging:
			if _hc_mode == 0 or (_hc_mode == 2 and _hc_strip_phase >= 1):
				_hc_canvas.queue_redraw()
			return
		var delta_px: Vector2 = event.position - _hc_last_pos
		_hc_last_pos = event.position
		if _hc_mode == 0:
			_hc_paint_at(event.position, clampf(delta_px.length() * 0.0045, 0.02, 0.14))
		elif _hc_mode == 1:
			if delta_px.x > 0.0:
				var line_y := _hc_canvas.size.y * 0.5
				_hc_dev_accum += absf(event.position.y - line_y)
				_hc_dev_samples += 1
				_hc_cut_progress = clampf(_hc_cut_progress + delta_px.x / 230.0, 0.0, 1.0)
				_hc_progress_bar.value = ((float(_hc_cut_step) + _hc_cut_progress) / float(_hc_cut_total)) * 100.0
				_hc_canvas.queue_redraw()
				if _hc_cut_progress - _hc_last_tick >= 0.2:
					_hc_last_tick = _hc_cut_progress
					GameState.play_tick_sfx(_hc_cut_progress)
				if _hc_cut_progress >= 1.0:
					_hc_accuracy = _hc_compute_accuracy()
					_advance_or_complete_cut()
		elif _hc_mode == 2:
			if _hc_strip_phase == 0:
				if delta_px.y > 0.0:
					var line_x := _hc_canvas.size.x * 0.5
					_hc_dev_accum += absf(event.position.x - line_x)
					_hc_dev_samples += 1
					_hc_cut_progress = clampf(_hc_cut_progress + delta_px.y / 210.0, 0.0, 1.0)
					_hc_progress_bar.value = ((float(_hc_cut_step) + _hc_cut_progress * 0.4) / float(_hc_cut_total)) * 100.0
					_hc_canvas.queue_redraw()
					if _hc_cut_progress - _hc_last_tick >= 0.2:
						_hc_last_tick = _hc_cut_progress
						GameState.play_tick_sfx(_hc_cut_progress)
					if _hc_cut_progress >= 1.0:
						_hc_strip_phase = 1
						_hc_edges_trimmed = [false, false, false, false]
						_hc_cut_progress = 0.0
						_hc_last_tick = 0.0
						GameState.play_cut_sfx()
						GameState.play_step_complete_sfx()
						_hc_instruction.text = ("Streifen %d/%d: " % [_hc_cut_step + 1, _hc_cut_total] if _hc_cut_total > 1 else "") + "2. Überstehende Ränder abschneiden (0/4)!"
						_hc_canvas.queue_redraw()
			elif _hc_strip_phase == 1:
				_hc_try_trim_edge(event.position)
				_hc_canvas.queue_redraw()
			else:
				_hc_try_trim_corner(event.position)
				_hc_canvas.queue_redraw()


func _init_hc_card_canvases() -> void:
	_hc_card_images.clear()
	_hc_card_textures.clear()
	_hc_card_progress = [0.0, 0.0, 0.0, 0.0]
	for i in range(4):
		var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.96, 0.94, 0.88))
		_hc_card_images.append(img)
		_hc_card_textures.append(ImageTexture.create_from_image(img))


func _recalc_draw_progress() -> void:
	var done_count := 0
	var total_p := 0.0
	for i in range(4):
		total_p += _hc_card_progress[i]
		if _hc_card_progress[i] >= 0.999:
			done_count += 1
	_hc_draw_progress = total_p / 4.0
	_hc_progress_bar.value = _hc_draw_progress * 100.0
	var prefix := "BASTELTISCH: " if _hc_from_table else ""
	_hc_instruction.text = "Jede der 4 Karten einzeln bemalen (%d/4 fertig)!" % done_count
	if _hc_draw_progress - _hc_last_tick >= 0.18:
		_hc_last_tick = _hc_draw_progress
		GameState.play_tick_sfx(_hc_draw_progress)
	_hc_canvas.queue_redraw()
	if done_count >= 4:
		if _hc_card_images.size() >= 4:
			GameState.set_hand_sheet_arts(_hc_card_images)
		elif _hc_card_images.size() > 0 and GameState.motif_image != null:
			GameState.motif_image.blit_rect(_hc_card_images[0], Rect2i(0, 0, 16, 16), Vector2i.ZERO)
			GameState._sync_motif_texture()
		_complete_hand_craft_modal()


func _advance_or_complete_cut() -> void:
	if _hc_cut_step + 1 < _hc_cut_total:
		_hc_cut_step += 1
		_hc_cut_progress = 0.0
		_hc_strip_phase = 0
		_hc_edges_trimmed = [false, false, false, false]
		_hc_last_tick = 0.0
		GameState.play_cut_sfx()
		GameState.play_step_complete_sfx()
		if _hc_mode == 1:
			_hc_instruction.text = "Bogen %d/%d: Schere von LINKS nach RECHTS ziehen!" % [_hc_cut_step + 1, _hc_cut_total]
		else:
			_hc_instruction.text = "Streifen %d/%d: 1. Schere von OBEN nach UNTEN ziehen!" % [_hc_cut_step + 1, _hc_cut_total]
		_hc_progress_bar.value = (float(_hc_cut_step) / float(_hc_cut_total)) * 100.0
		_hc_canvas.queue_redraw()
	else:
		_complete_hand_craft_modal()


func _hc_paint_at(pos: Vector2, amount: float) -> void:
	var rects := _hc_card_rects()
	var painted := false
	for i in range(4):
		var art_r := _hc_art_rect_for_card(rects[i])
		if rects[i].grow(6.0).has_point(pos):
			var uv := (pos - art_r.position) / art_r.size
			var gx := clampi(int(uv.x * 16.0), 0, 15)
			var gy := clampi(int(uv.y * 16.0), 0, 15)
			var img := _hc_card_images[i]
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					if abs(dx) + abs(dy) <= 1:
						var px := gx + dx
						var py := gy + dy
						if px >= 0 and px < 16 and py >= 0 and py < 16:
							img.set_pixel(px, py, GameState.motif_color)
			_hc_card_textures[i].update(img)
			var prev_done := _hc_card_progress[i] >= 0.999
			_hc_card_progress[i] = clampf(_hc_card_progress[i] + amount * 2.2, 0.0, 1.0)
			if not prev_done and _hc_card_progress[i] >= 0.999:
				GameState.play_step_complete_sfx()
			painted = true
			break
	if not painted:
		_hc_canvas.queue_redraw()
		return
	_recalc_draw_progress()


func _complete_hand_craft_modal() -> void:
	_hc_completing = true
	_hc_dragging = false
	_hc_progress_bar.value = 100.0
	var res: Dictionary = GameState.perform_hand_craft(_hc_from_table, _hc_accuracy)
	if res.get("ok", false):
		var nt: int = int(res["next_type"])
		var cnt: int = int(res["count"])
		var out_q: float = float(res.get("quality", 1.0))
		var qual_tag := " (MINT!)" if out_q >= 1.05 else (" (MISCUT!)" if out_q < 0.85 else (" (100% Tisch!)" if _hc_from_table else ""))
		match nt:
			GameState.ItemType.UNCUT_SHEET:
				GameState.action_feedback.emit("Karten bemalt%s -> Schneiden" % qual_tag, Color(0.95, 0.78, 0.3), true)
			GameState.ItemType.CARD_STRIP:
				GameState.action_feedback.emit("%d Streifen geschnitten%s -> Ausschneiden" % [cnt, qual_tag], Color(0.95, 0.78, 0.3), true)
			GameState.ItemType.FINISHED_CARD:
				GameState.action_feedback.emit("%d Karte(n) fertig%s -> Versandkiste" % [cnt, qual_tag], Color(0.35, 1.0, 0.55), true)
		if _hc_active_station != null and _hc_active_station.has_method("pulse_feedback"):
			_hc_active_station.pulse_feedback(Color(0.3, 1.0, 0.5))
	get_tree().create_timer(0.38).timeout.connect(_close_hand_craft_modal)


func _pop_control(ctrl: Control) -> void:
	if ctrl == null:
		return
	ctrl.pivot_offset = ctrl.size * 0.5
	var tw := create_tween()
	tw.tween_property(ctrl, "scale", Vector2(1.12, 1.12), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "scale", Vector2.ONE, 0.14)


func _refresh_stats() -> void:
	if _open_pack_btn != null:
		var fps_ok: bool = (_player == null or _player.mode == PlayerScript.Mode.FPS)
		_open_pack_btn.visible = fps_ok and GameState.held_type == GameState.ItemType.BOOSTER_PACK and GameState.held_count > 0
		if _open_pack_btn.visible:
			_open_pack_btn.text = "Pack öffnen [O] (%d)" % GameState.held_count

	_money_label.text = "%.2f EUR" % GameState.money
	if _last_money >= 0.0 and GameState.money > _last_money:
		_pop_control(_money_label)
	_last_money = GameState.money
	var roll_cap := maxi(1, GameState.get_jumbo_roll_capacity())
	var roll_ratio := clampf(float(GameState.jumbo_roll_remaining) / float(roll_cap), 0.0, 1.0)
	if _paper_roll_label != null:
		_paper_roll_label.text = "Rolle #%d: %s / %s (%d%%)" % [
			GameState.total_jumbo_rolls_finished + 1,
			GameState.format_meters(GameState.jumbo_roll_remaining),
			GameState.format_meters(roll_cap),
			int(round(roll_ratio * 100.0)),
		]
	if _paper_roll_bar != null:
		_paper_roll_bar.value = roll_ratio * 100.0

	if _build_edit_panel != null and _build_edit_panel.visible:
		_refresh_build_dock()
	if _upgrade_intern_tab_btn != null:
		_upgrade_intern_tab_btn.text = "TEAM (%d) [P]" % GameState.hired_interns.size()
	if _intern_panel != null and _intern_panel.visible:
		_refresh_intern_panel()

	if _build_power_lbl != null:
		var p_used := GameState.get_power_used_kw()
		var p_cap := GameState.get_power_capacity_kw()
		_build_power_lbl.text = "⚡ %d/%d kW" % [p_used, p_cap]
		_build_power_lbl.add_theme_color_override("font_color", Color(1.0, 0.35, 0.32) if GameState.is_power_overloaded() else Color(0.35, 0.90, 1.0))

	if _upgrade_status_lbl != null:
		_upgrade_status_lbl.text = "%.1f €  |  ⚡ %d/%d kW  |  Team: %d" % [GameState.money, GameState.get_power_used_kw(), GameState.get_power_capacity_kw(), GameState.hired_interns.size()]

	if _skill_canvas != null:
		_skill_canvas.queue_redraw()
	for id in _upgrade_buttons.keys():
		var info: Dictionary = _upgrade_buttons[id]
		var btn: Button = info["btn"]
		var base_label: String = info["label"]
		var parent_id: String = str(info.get("parent", ""))
		var icon_rect: TextureRect = info.get("icon", null)
		var tlbl: Label = info.get("title_lbl", null)
		var slbl: Label = info.get("sub_lbl", null)
		var lvl_info: Vector2i = GameState.get_upgrade_level_info(id)
		var lvl_tag := ""
		if GameState.MAX_TABLE_COUNTS.has(id) and int(GameState.MAX_TABLE_COUNTS[id]) > 1:
			lvl_tag = " (%d/%d)" % [GameState.get_table_count(id), int(GameState.MAX_TABLE_COUNTS[id])]
		elif lvl_info.y > 1:
			lvl_tag = " (%d/%d)" % [lvl_info.x, lvl_info.y]
		var fogged := (not parent_id.is_empty()) and (not GameState.has_upgrade_purchased(parent_id))
		if fogged:
			var parent_label := str(_upgrade_buttons.get(parent_id, {}).get("label", "Vorgänger"))
			if tlbl != null:
				tlbl.text = "???"
			if slbl != null:
				slbl.text = "Erst: %s" % parent_label
				slbl.add_theme_color_override("font_color", Color(0.65, 0.68, 0.75))
			if icon_rect != null:
				icon_rect.texture = null
			btn.disabled = true
			btn.modulate = Color(0.60, 0.63, 0.70)
		elif not GameState.is_upgrade_unlocked(id):
			if tlbl != null:
				tlbl.text = "%s%s" % [base_label, lvl_tag]
			if slbl != null:
				slbl.text = GameState.get_upgrade_requirement_text(id)
				slbl.add_theme_color_override("font_color", Color(0.75, 0.78, 0.85))
			if icon_rect != null:
				icon_rect.texture = _get_ui_sprite(id)
			btn.disabled = true
			btn.modulate = Color(0.76, 0.79, 0.86)
		elif GameState.is_upgrade_maxed(id):
			if tlbl != null:
				tlbl.text = "%s%s" % [base_label, lvl_tag]
			if slbl != null:
				slbl.text = "MAX"
				slbl.add_theme_color_override("font_color", Color(0.45, 1.0, 0.62))
			if icon_rect != null:
				icon_rect.texture = _get_ui_sprite(id)
			btn.disabled = true
			btn.modulate = Color(0.68, 1.0, 0.80)
		else:
			var cost := GameState.get_upgrade_cost(id)
			var can_buy := GameState.can_buy_upgrade(id)
			if tlbl != null:
				tlbl.text = "%s%s" % [base_label, lvl_tag]
			if slbl != null:
				slbl.text = "%.0f €" % cost
				slbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.45) if can_buy else Color(0.78, 0.80, 0.86))
			if icon_rect != null:
				icon_rect.texture = _get_ui_sprite(id)
			btn.disabled = not can_buy
			btn.modulate = Color(1.0, 0.96, 0.76) if can_buy else Color(0.84, 0.86, 0.90)

	for id in _terminal_buttons.keys():
		var info: Dictionary = _terminal_buttons[id]
		var btn: Button = info["btn"]
		var base_label: String = info["label"]
		var count_suffix := ""
		if GameState.MAX_TABLE_COUNTS.has(id) and int(GameState.MAX_TABLE_COUNTS[id]) > 1:
			count_suffix = " (%d/%d)" % [GameState.get_table_count(id), int(GameState.MAX_TABLE_COUNTS[id])]
		elif id == "expand_hall":
			count_suffix = " (Stufe %d/4)" % GameState.hall_level
		if not GameState.is_upgrade_unlocked(id):
			btn.text = "%s%s [Benötigt vorherigen Tisch]" % [base_label, count_suffix]
			btn.disabled = true
		elif GameState.is_upgrade_maxed(id):
			btn.text = "%s%s [MAX]" % [base_label, count_suffix]
			btn.disabled = true
		else:
			var cost := GameState.get_upgrade_cost(id)
			if id == "buy_conveyor":
				btn.text = "%s (%d/%d) — %.0f €/1x1 Feld" % [base_label, GameState.conveyor_count, GameState.get_max_conveyors(), cost]
			else:
				btn.text = "%s%s — %.0f €" % [base_label, count_suffix, cost]
			btn.disabled = not GameState.can_buy_upgrade(id)

	if _prestige_stars_lbl != null:
		_prestige_stars_lbl.text = "Edition #%d  |  Edition-Sterne: %d" % [GameState.edition_number, GameState.edition_stars]
	if _prestige_info_lbl != null:
		_prestige_info_lbl.text = "Set-Wechsel (Prestige) setzt Geld & Tische zurueck, behaelt aber alle deine gezeichneten Karten im Archiv und gewaehrt permanente Edition-Sterne + Basis-Hype!"
	if _prestige_btn != null:
		var preview := GameState.get_prestige_stars_preview()
		if GameState.can_prestige():
			_prestige_btn.text = "Set #%d starten (+%d Sterne & +25%% Basis-Hype)" % [GameState.edition_number + 1, preview]
			_prestige_btn.disabled = false
		else:
			_prestige_btn.text = "Prestige ab 120 verkauften Karten oder 1500 EUR"
			_prestige_btn.disabled = true
	for pid in _prestige_buttons.keys():
		var pinfo: Dictionary = _prestige_buttons[pid]
		var pbtn: Button = pinfo["btn"]
		var plabel: String = pinfo["label"]
		if GameState.is_upgrade_maxed(pid):
			pbtn.text = "%s [MAX]" % plabel
			pbtn.disabled = true
		else:
			var pcost := int(GameState.get_upgrade_cost(pid))
			pbtn.text = "%s -- %d Sterne" % [plabel, pcost]
			pbtn.disabled = not GameState.can_buy_upgrade(pid)


func _refresh_motif_designs() -> void:
	if _motif_active_lbl != null:
		var ad := GameState.get_card_design(GameState.active_card_id)
		_motif_active_lbl.text = "%s (%s)" % [str(ad.get("name", "Karte")), str(ad.get("rarity", "Common"))]
	if _motif_design_row == null:
		return
	for ch in _motif_design_row.get_children():
		ch.queue_free()
	for d in GameState.card_designs:
		var cid := int(d["id"])
		var is_active := (cid == GameState.active_card_id)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(44, 56)
		btn.tooltip_text = "%s (%s)" % [str(d["name"]), str(d["rarity"])]
		btn.theme_type_variation = &"PrimaryStampButton" if is_active else &"SecondaryOutlineButton"
		var tex := TextureRect.new()
		tex.texture = d["card_texture"]
		tex.set_anchors_preset(Control.PRESET_FULL_RECT)
		tex.offset_left = 3
		tex.offset_right = -3
		tex.offset_top = 3
		tex.offset_bottom = -3
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(tex)
		btn.pressed.connect(func():
			GameState.select_active_card(cid)
			GameState.play_pickup_sfx()
			_refresh_motif_designs()
		)
		_motif_design_row.add_child(btn)


func _refresh_motif() -> void:
	if _motif_cells.size() == 256 and GameState.motif_image != null:
		for y in range(16):
			for x in range(16):
				_motif_cells[y * 16 + x].color = GameState.motif_image.get_pixel(x, y)
	if _motif_panel != null and _motif_panel.visible:
		_refresh_motif_designs()


func _build_coop_panel(root: Control) -> void:
	_coop_panel = PanelContainer.new()
	_coop_panel.set_anchors_preset(Control.PRESET_CENTER)
	_coop_panel.offset_left = -240
	_coop_panel.offset_right = 240
	_coop_panel.offset_top = -225
	_coop_panel.offset_bottom = 225
	_coop_panel.theme_type_variation = &"SlateModalPanel"
	_coop_panel.visible = false
	root.add_child(_coop_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	_coop_panel.add_child(vbox)

	var hdr := HBoxContainer.new()
	vbox.add_child(hdr)
	var title := Label.new()
	title.text = "CO-OP FABRIK (MULTIPLAYER)"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.theme_type_variation = &"MonoTelemetry"
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", TCGFactoryTheme.COL_OFFWHITE)
	hdr.add_child(title)
	var close_btn := Button.new()
	close_btn.text = "X"
	close_btn.custom_minimum_size = Vector2(36, 32)
	close_btn.theme_type_variation = &"UtilityFlatButton"
	close_btn.pressed.connect(func():
		_coop_panel.visible = false
		if _player != null:
			_player.set_ui_menu_mode(false)
	)
	hdr.add_child(close_btn)

	_coop_status_lbl = Label.new()
	_coop_status_lbl.text = "Offline (Singleplayer)"
	_coop_status_lbl.add_theme_font_size_override("font_size", 14)
	_coop_status_lbl.modulate = Color(0.82, 0.88, 0.94)
	vbox.add_child(_coop_status_lbl)

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 8)
	vbox.add_child(name_row)
	var name_lbl := Label.new()
	name_lbl.text = "Name:"
	name_lbl.custom_minimum_size = Vector2(74, 0)
	name_lbl.add_theme_font_size_override("font_size", 14)
	name_row.add_child(name_lbl)
	_coop_name_edit = LineEdit.new()
	_coop_name_edit.text = NetworkManager.player_name
	_coop_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_coop_name_edit.max_length = 20
	name_row.add_child(_coop_name_edit)

	var url_row := HBoxContainer.new()
	url_row.add_theme_constant_override("separation", 8)
	vbox.add_child(url_row)
	var url_lbl := Label.new()
	url_lbl.text = "Server:"
	url_lbl.custom_minimum_size = Vector2(74, 0)
	url_lbl.add_theme_font_size_override("font_size", 14)
	url_row.add_child(url_lbl)
	_coop_url_edit = LineEdit.new()
	_coop_url_edit.text = NetworkManager.get_default_ws_url()
	_coop_url_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	url_row.add_child(_coop_url_edit)

	_coop_create_btn = Button.new()
	_coop_create_btn.text = "RAUM ERSTELLEN (HOST)"
	_coop_create_btn.custom_minimum_size = Vector2(0, 42)
	_coop_create_btn.theme_type_variation = &"PrimaryStampButton"
	_coop_create_btn.pressed.connect(func():
		_coop_status_lbl.text = "Erstelle Raum..."
		NetworkManager.create_room(_coop_name_edit.text, _coop_url_edit.text)
	)
	vbox.add_child(_coop_create_btn)

	var join_row := HBoxContainer.new()
	join_row.add_theme_constant_override("separation", 8)
	vbox.add_child(join_row)
	_coop_code_edit = LineEdit.new()
	_coop_code_edit.placeholder_text = "CODE (z.B. AB12)"
	_coop_code_edit.custom_minimum_size = Vector2(180, 40)
	_coop_code_edit.max_length = 8
	join_row.add_child(_coop_code_edit)
	_coop_join_btn = Button.new()
	_coop_join_btn.text = "BEITRETEN"
	_coop_join_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_coop_join_btn.custom_minimum_size = Vector2(0, 40)
	_coop_join_btn.theme_type_variation = &"SecondaryOutlineButton"
	_coop_join_btn.pressed.connect(func():
		_coop_status_lbl.text = "Trete Raum bei..."
		NetworkManager.join_room(_coop_code_edit.text, _coop_name_edit.text, _coop_url_edit.text)
	)
	join_row.add_child(_coop_join_btn)

	_coop_peers_lbl = Label.new()
	_coop_peers_lbl.text = ""
	_coop_peers_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_coop_peers_lbl.custom_minimum_size = Vector2(0, 68)
	_coop_peers_lbl.add_theme_font_size_override("font_size", 13)
	_coop_peers_lbl.modulate = Color(0.85, 0.92, 0.98)
	vbox.add_child(_coop_peers_lbl)

	_coop_leave_btn = Button.new()
	_coop_leave_btn.text = "RAUM VERLASSEN"
	_coop_leave_btn.custom_minimum_size = Vector2(0, 38)
	_coop_leave_btn.theme_type_variation = &"UtilityFlatButton"
	_coop_leave_btn.visible = false
	_coop_leave_btn.pressed.connect(func():
		NetworkManager.leave_room()
	)
	vbox.add_child(_coop_leave_btn)


func toggle_coop_panel() -> void:
	if _coop_panel == null:
		return
	var show_panel := not _coop_panel.visible
	if show_panel:
		if _upgrade_panel != null:
			_upgrade_panel.visible = false
		if _intern_panel != null:
			_intern_panel.visible = false
		_refresh_coop_panel()
	_coop_panel.visible = show_panel
	if _player != null:
		_player.set_ui_menu_mode(show_panel)


func _refresh_coop_panel() -> void:
	if _coop_panel == null:
		return
	var conn := NetworkManager.is_connected_mp
	_coop_create_btn.visible = not conn
	_coop_join_btn.visible = not conn
	_coop_code_edit.visible = not conn
	_coop_name_edit.editable = not conn
	_coop_url_edit.editable = not conn
	_coop_leave_btn.visible = conn
	if conn:
		var role := "Host" if NetworkManager.is_host else "Gast"
		_coop_status_lbl.text = "Verbunden | Raum-Code: %s (%s)" % [NetworkManager.room_code, role]
		_coop_status_lbl.modulate = Color(0.45, 0.96, 0.62)
		var lines: Array[String] = ["Spieler im Raum:"]
		for pid in NetworkManager.peers.keys():
			var pinfo: Dictionary = NetworkManager.peers[pid]
			var tag := " (Du)" if int(pid) == NetworkManager.my_peer_id else ""
			var htag := " [Host]" if int(pid) == NetworkManager.host_id else ""
			lines.append("• %s%s%s" % [str(pinfo.get("name", "Spieler")), htag, tag])
		_coop_peers_lbl.text = "\n".join(lines)
	else:
		_coop_status_lbl.text = "Offline — erstelle einen Raum oder gib einen Code ein."
		_coop_status_lbl.modulate = Color(0.82, 0.88, 0.94)
		_coop_peers_lbl.text = "Alle Spieler teilen sich Fabrik, Geld, Tische, Fließbänder und Karten-Archiv."


func _on_coop_error(msg: String) -> void:
	if _coop_status_lbl != null:
		_coop_status_lbl.text = "Fehler: " + msg
		_coop_status_lbl.modulate = Color(1.0, 0.45, 0.40)
	_show_toast(msg)


func _build_intern_panel(root: Control) -> void:
	_intern_panel = PanelContainer.new()
	_intern_panel.set_anchors_preset(Control.PRESET_CENTER)
	_intern_panel.offset_left = -370
	_intern_panel.offset_right = 370
	_intern_panel.offset_top = -270
	_intern_panel.offset_bottom = 270
	_intern_panel.visible = false
	_intern_panel.theme_type_variation = &"SlateModalPanel"
	root.add_child(_intern_panel)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	_intern_panel.add_child(outer)

	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 8)
	outer.add_child(hdr_row)

	_intern_header_lbl = Label.new()
	_intern_header_lbl.text = "PRAKTIKANTEN-TERMINAL"
	_intern_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_intern_header_lbl.theme_type_variation = &"MonoTelemetry"
	_intern_header_lbl.add_theme_font_size_override("font_size", 16)
	_intern_header_lbl.add_theme_color_override("font_color", TCGFactoryTheme.COL_OFFWHITE)
	hdr_row.add_child(_intern_header_lbl)

	_intern_reroll_btn = Button.new()
	_intern_reroll_btn.text = "NEU WÜRFELN (45 €)"
	_intern_reroll_btn.custom_minimum_size = Vector2(180, 34)
	_intern_reroll_btn.theme_type_variation = &"SecondaryOutlineButton"
	_intern_reroll_btn.pressed.connect(func():
		GameState.reroll_intern_candidates(false)
		_refresh_intern_panel()
	)
	hdr_row.add_child(_intern_reroll_btn)

	var close_btn := Button.new()
	close_btn.text = "X"
	close_btn.custom_minimum_size = Vector2(36, 34)
	close_btn.theme_type_variation = &"UtilityFlatButton"
	close_btn.pressed.connect(close_upgrade_panel)
	hdr_row.add_child(close_btn)

	var intern_tab_row := HBoxContainer.new()
	intern_tab_row.add_theme_constant_override("separation", 8)
	outer.add_child(intern_tab_row)

	var back_upg_btn := Button.new()
	back_upg_btn.text = "SKILL-TREE & PRESTIGE"
	back_upg_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back_upg_btn.custom_minimum_size = Vector2(0, 32)
	back_upg_btn.theme_type_variation = &"SecondaryOutlineButton"
	back_upg_btn.pressed.connect(open_upgrade_panel)
	intern_tab_row.add_child(back_upg_btn)

	var active_team_btn := Button.new()
	active_team_btn.text = "TEAM / PRAKTIKANTEN"
	active_team_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	active_team_btn.custom_minimum_size = Vector2(0, 32)
	active_team_btn.theme_type_variation = &"PrimaryStampButton"
	intern_tab_row.add_child(active_team_btn)

	var cand_title := Label.new()
	cand_title.text = "BEWERBER-POOL (Kaufen oder neu würfeln)"
	cand_title.theme_type_variation = &"MonoTelemetry"
	cand_title.add_theme_font_size_override("font_size", 12)
	cand_title.add_theme_color_override("font_color", Color(0.70, 0.74, 0.80))
	outer.add_child(cand_title)

	_intern_cand_row = HBoxContainer.new()
	_intern_cand_row.add_theme_constant_override("separation", 8)
	_intern_cand_row.custom_minimum_size = Vector2(0, 148)
	outer.add_child(_intern_cand_row)

	var roster_title := Label.new()
	roster_title.text = "DEIN TEAM & STATIONS-ZUWEISUNG"
	roster_title.theme_type_variation = &"MonoTelemetry"
	roster_title.add_theme_font_size_override("font_size", 12)
	roster_title.add_theme_color_override("font_color", Color(0.70, 0.74, 0.80))
	outer.add_child(roster_title)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(scroll)

	_intern_roster_vb = VBoxContainer.new()
	_intern_roster_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_intern_roster_vb.add_theme_constant_override("separation", 6)
	scroll.add_child(_intern_roster_vb)


func _refresh_intern_panel() -> void:
	if _intern_panel == null or _intern_cand_row == null or _intern_roster_vb == null:
		return
	GameState.ensure_intern_candidates()
	if _intern_header_lbl != null:
		_intern_header_lbl.text = "PRAKTIKANTEN-TERMINAL (%d/%d Team)" % [GameState.hired_interns.size(), GameState.get_max_interns()]
	if _intern_reroll_btn != null:
		var rcost := GameState.get_intern_reroll_cost()
		_intern_reroll_btn.text = "NEU WÜRFELN (%.0f €)" % rcost
		_intern_reroll_btn.disabled = GameState.money < rcost

	for ch in _intern_cand_row.get_children():
		ch.queue_free()
	var team_full := GameState.hired_interns.size() >= GameState.get_max_interns()
	for i in range(GameState.intern_candidates.size()):
		var c: Dictionary = GameState.intern_candidates[i]
		var rarity := str(c.get("rarity", "Azubi"))
		var col := GameState.get_intern_rarity_color(rarity)
		var cost := float(c.get("cost", 100.0))

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.theme_type_variation = &"HudLedgerPanel"
		_intern_cand_row.add_child(card)

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		card.add_child(vb)

		var top_lbl := Label.new()
		top_lbl.text = "%s [%s]" % [str(c.get("name", "Praktikant")), rarity]
		top_lbl.add_theme_font_size_override("font_size", 14)
		top_lbl.add_theme_color_override("font_color", col)
		vb.add_child(top_lbl)

		var trait_lbl := Label.new()
		trait_lbl.text = str(c.get("trait", ""))
		trait_lbl.add_theme_font_size_override("font_size", 11)
		trait_lbl.add_theme_color_override("font_color", Color(0.70, 0.74, 0.80))
		vb.add_child(trait_lbl)

		var stats_lbl := Label.new()
		stats_lbl.text = "Tempo: %.2fx\nQualität: +%d%%\nStör.-Schutz: %d%%" % [
			float(c.get("speed_mult", 1.0)),
			int(round(float(c.get("quality_bonus", 0.0)) * 100.0)),
			int(round(float(c.get("jam_resist", 0.0)) * 100.0)),
		]
		stats_lbl.add_theme_font_size_override("font_size", 12)
		stats_lbl.add_theme_color_override("font_color", TCGFactoryTheme.COL_OFFWHITE)
		vb.add_child(stats_lbl)

		var hire_btn := Button.new()
		hire_btn.text = "VOLL" if team_full else ("EINSTELLEN (%.0f €)" % cost)
		hire_btn.custom_minimum_size = Vector2(0, 32)
		hire_btn.theme_type_variation = &"PrimaryStampButton"
		hire_btn.disabled = team_full or (GameState.money < cost)
		var idx := i
		hire_btn.pressed.connect(func():
			GameState.hire_intern(idx)
			_refresh_intern_panel()
		)
		vb.add_child(hire_btn)

	for ch in _intern_roster_vb.get_children():
		ch.queue_free()

	if GameState.hired_interns.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "Noch keine Praktikanten eingestellt. Stelle oben jemanden ein, um Stationen zu automatisieren!"
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.add_theme_color_override("font_color", Color(0.70, 0.74, 0.80))
		_intern_roster_vb.add_child(empty_lbl)
		return

	var stations: Array = []
	var all_placed: Array = []
	if GameState.world_node != null and GameState.world_node.has_method("get_workable_stations"):
		stations = GameState.world_node.get_workable_stations()
	if GameState.world_node != null and GameState.world_node.has_method("get_all_placed_stations"):
		all_placed = GameState.world_node.get_all_placed_stations()

	var placed_counts := {}
	for ps in all_placed:
		var pn := str(ps.station_name) if "station_name" in ps else "Station"
		placed_counts[pn] = int(placed_counts.get(pn, 0)) + 1
	var placed_seen := {}
	var placed_labels := {}
	for ps in all_placed:
		var pn := str(ps.station_name) if "station_name" in ps else "Station"
		placed_seen[pn] = int(placed_seen.get(pn, 0)) + 1
		placed_labels[ps] = ("%s #%d" % [pn, int(placed_seen[pn])]) if int(placed_counts.get(pn, 1)) > 1 else pn

	var valid_sources: Array = []
	if GameState.world_node != null and GameState.world_node.has_method("is_valid_conveyor_source"):
		for ps in all_placed:
			if GameState.world_node.is_valid_conveyor_source(ps):
				valid_sources.append(ps)

	for it in GameState.hired_interns:
		var iid := str(it.get("id", ""))
		var rarity := str(it.get("rarity", "Azubi"))
		var col := GameState.get_intern_rarity_color(rarity)
		var active_route := GameState.get_runner_route_for_intern(iid)
		var is_runner := not active_route.is_empty()

		var row := PanelContainer.new()
		row.theme_type_variation = &"HudLedgerPanel"
		_intern_roster_vb.add_child(row)

		var row_vb := VBoxContainer.new()
		row_vb.add_theme_constant_override("separation", 5)
		row.add_child(row_vb)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		row_vb.add_child(hb)

		var info_lbl := Label.new()
		info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var role_tag := " [LÄUFER]" if is_runner else ""
		info_lbl.text = "%s (%s)%s — %.2fx Tempo | +%d%% Qual. | %d%% Schutz" % [
			str(it.get("name", "Praktikant")),
			rarity,
			role_tag,
			float(it.get("speed_mult", 1.0)),
			int(round(float(it.get("quality_bonus", 0.0)) * 100.0)),
			int(round(float(it.get("jam_resist", 0.0)) * 100.0)),
		]
		info_lbl.add_theme_font_size_override("font_size", 12)
		info_lbl.add_theme_color_override("font_color", col.lightened(0.15))
		hb.add_child(info_lbl)

		var st_opt := OptionButton.new()
		st_opt.custom_minimum_size = Vector2(210, 30)
		st_opt.add_item("— Läufer aktiv (Bank) —" if is_runner else "— Frei (Bank) —")
		var selected_idx := 0
		var st_refs: Array = [null]
		var name_counts := {}
		for s in stations:
			var sn := str(s.station_name) if "station_name" in s else "Station"
			name_counts[sn] = int(name_counts.get(sn, 0)) + 1
		var seen_counts := {}
		for s in stations:
			var sn := str(s.station_name) if "station_name" in s else "Station"
			seen_counts[sn] = int(seen_counts.get(sn, 0)) + 1
			var label := sn
			if int(name_counts.get(sn, 1)) > 1:
				label = "%s #%d" % [sn, int(seen_counts[sn])]
			var cur_occ := str(s.assigned_intern_id) if "assigned_intern_id" in s else ""
			if cur_occ == iid:
				selected_idx = st_refs.size()
			elif cur_occ != "":
				var occ_data := GameState.get_intern(cur_occ)
				if not occ_data.is_empty():
					label += " [%s]" % str(occ_data.get("name", "belegt"))
			st_opt.add_item(label)
			st_refs.append(s)
		st_opt.selected = selected_idx
		st_opt.item_selected.connect(func(opt_idx: int):
			if opt_idx == 0:
				GameState.unassign_intern(iid)
			elif opt_idx > 0 and opt_idx < st_refs.size():
				GameState.assign_intern_to_station(iid, st_refs[opt_idx])
			_refresh_intern_panel()
		)
		hb.add_child(st_opt)

		var refund := snappedf(float(it.get("cost", 100.0)) * 0.5, 1.0)
		var fire_btn := Button.new()
		fire_btn.text = "Entlassen (+%.0f €)" % refund
		fire_btn.custom_minimum_size = Vector2(128, 30)
		fire_btn.theme_type_variation = &"UtilityFlatButton"
		fire_btn.pressed.connect(func():
			GameState.fire_intern(iid)
			_refresh_intern_panel()
		)
		hb.add_child(fire_btn)

		if valid_sources.size() > 0:
			var route_hb := HBoxContainer.new()
			route_hb.add_theme_constant_override("separation", 6)
			row_vb.add_child(route_hb)

			var r_lbl := Label.new()
			r_lbl.text = "Läufer-Route:"
			r_lbl.add_theme_font_size_override("font_size", 11)
			r_lbl.add_theme_color_override("font_color", Color(0.70, 0.78, 0.88))
			route_hb.add_child(r_lbl)

			var src_opt := OptionButton.new()
			src_opt.custom_minimum_size = Vector2(165, 26)
			var src_sel := 0
			for si in range(valid_sources.size()):
				var vs: Node3D = valid_sources[si]
				src_opt.add_item(str(placed_labels.get(vs, "Start")))
				if is_runner and active_route.get("src", null) == vs:
					src_sel = si
			src_opt.selected = src_sel
			route_hb.add_child(src_opt)

			var arrow_lbl := Label.new()
			arrow_lbl.text = "->"
			arrow_lbl.add_theme_font_size_override("font_size", 12)
			route_hb.add_child(arrow_lbl)

			var dst_opt := OptionButton.new()
			dst_opt.custom_minimum_size = Vector2(165, 26)
			var dst_refs: Array = []
			var populate_dst := func(src_idx: int):
				dst_opt.clear()
				dst_refs.clear()
				if src_idx < 0 or src_idx >= valid_sources.size():
					return
				var src_node: Node3D = valid_sources[src_idx]
				var d_sel := 0
				for ps in all_placed:
					if GameState.world_node.is_valid_conveyor_pair(src_node, ps):
						if is_runner and active_route.get("dst", null) == ps:
							d_sel = dst_refs.size()
						dst_opt.add_item(str(placed_labels.get(ps, "Ziel")))
						dst_refs.append(ps)
				if dst_refs.is_empty():
					dst_opt.add_item("— Kein Ziel —")
				else:
					dst_opt.selected = d_sel
			populate_dst.call(src_sel)
			src_opt.item_selected.connect(func(new_si: int):
				populate_dst.call(new_si)
			)
			route_hb.add_child(dst_opt)

			var route_btn := Button.new()
			route_btn.text = "Route aktiv ✓" if is_runner else "Als Läufer starten"
			route_btn.custom_minimum_size = Vector2(138, 26)
			route_btn.theme_type_variation = &"PositiveActionButton" if is_runner else &"UtilityFlatButton"
			route_btn.pressed.connect(func():
				var s_i := src_opt.selected
				var d_i := dst_opt.selected
				if s_i >= 0 and s_i < valid_sources.size() and d_i >= 0 and d_i < dst_refs.size():
					GameState.assign_intern_route(iid, valid_sources[s_i], dst_refs[d_i])
					_refresh_intern_panel()
			)
			route_hb.add_child(route_btn)
