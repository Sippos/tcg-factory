extends Node

enum ItemType {
	NONE,
	RAW_SHEET,
	UNCUT_SHEET,
	CARD_STRIP,
	FINISHED_CARD,
	BOOSTER_PACK,
}

const ITEM_NAMES := {
	ItemType.NONE: "Leer",
	ItemType.RAW_SHEET: "Rohbogen",
	ItemType.UNCUT_SHEET: "Druckbogen (2x2)",
	ItemType.CARD_STRIP: "Karten-Streifen",
	ItemType.FINISHED_CARD: "Fertige Karte",
	ItemType.BOOSTER_PACK: "Booster-Pack (5 Karten)",
}

const RARITY_MULT := {
	"Common": 1.0,
	"Rare": 1.8,
	"Legendary": 3.5,
	"Mythic": 6.0,
}

const RARITY_BORDER := {
	"Common": Color(0.18, 0.20, 0.24),
	"Rare": Color(0.18, 0.56, 0.96),
	"Legendary": Color(0.96, 0.76, 0.16),
	"Mythic": Color(0.95, 0.24, 0.72),
}

const CARD_NAME_PREFIXES := [
	"Glut", "Kristall", "Schatten", "Sturm", "Moos", "Blitz", "Eisen", "Mond", "Stern", "Nebel"
]
const CARD_NAME_NOUNS := [
	"Fuchs", "Golem", "Drache", "Falke", "Käfer", "Geist", "Wolf", "Krake", "Ritter", "Phönix"
]

signal state_changed
signal money_earned(amount: float, world_pos: Vector3)
signal motif_updated
signal catalog_updated
signal settings_changed
signal upgrade_purchased(upgrade_id: String)
signal table_sold(upgrade_id: String)
signal prestige_triggered
signal jackpot_hit(title: String, bonus_money: float, world_pos: Vector3)
signal toast_message(text: String)
signal action_feedback(text: String, color: Color, is_success: bool)
signal hall_expanded(new_level: int)
signal floor_item_spilled(item_type: int, quality: float, card_id: int, world_pos: Vector3, cut_info: Dictionary)
signal finale_reached
signal overdrive_changed(active: bool)
signal truck_state_changed(phase: String, count: int, earned: float)
signal interns_changed
signal jumbo_roll_completed(new_tier: int, bonus: float)

var money: float = 0.0
var total_cards_sold: int = 0
var total_boosters_sold: int = 0
var total_packs_opened: int = 0
var total_holos_stamped: int = 0
var total_misprints_made: int = 0
var total_jackpots: int = 0
var total_truck_runs: int = 0
var total_jumbo_rolls_finished: int = 0
var base_card_price: float = 1.15

const TRUCK_INTERVAL: float = 45.0
const TRUCK_MAX_QUEUE: int = 36
var dock_booster_queue: Array[float] = []
var truck_timer: float = 0.0
var truck_phase: String = "idle" # "idle", "arriving", "loading", "departing"
var truck_phase_timer: float = 0.0

const JUMBO_ROLL_BASE_METERS: int = 1000
const JUMBO_ROLL_TIERS: Array[Dictionary] = [
	{"name": "Standard-Kraftrolle", "paper_col": Color(0.96, 0.95, 0.90), "edge_col": Color(0.86, 0.84, 0.76), "bonus": 250.0},
	{"name": "Profi-Satinrolle", "paper_col": Color(0.90, 0.95, 1.0), "edge_col": Color(0.64, 0.78, 0.94), "bonus": 2000.0},
	{"name": "Gold-Foil-Rolle", "paper_col": Color(1.0, 0.90, 0.52), "edge_col": Color(0.86, 0.64, 0.14), "bonus": 15000.0},
	{"name": "Holo-Prism-Rolle", "paper_col": Color(0.76, 0.94, 1.0), "edge_col": Color(0.38, 0.82, 0.98), "bonus": 100000.0},
	{"name": "Mythic-Diamantrolle", "paper_col": Color(0.92, 0.78, 1.0), "edge_col": Color(0.72, 0.42, 0.96), "bonus": 750000.0},
	{"name": "Titan-Endlosrolle", "paper_col": Color(1.0, 0.64, 0.78), "edge_col": Color(0.94, 0.30, 0.56), "bonus": 5000000.0},
]
var jumbo_roll_remaining: int = 1000

var hype_level: float = 1.0
var edition_number: int = 1
var edition_stars: int = 0
var perk_start_cash: int = 0
var perk_value_mult: int = 0
var perk_auto_speed: int = 0

var completed_orders: int = 0
var current_order: Dictionary = {}

var held_type: ItemType = ItemType.NONE
var held_count: int = 0
var held_quality: float = 1.0
var held_card_ids: Array[int] = []
var held_qualities: Array[float] = []
var held_cut_infos: Array[Dictionary] = []
var held_booster_values: Array[float] = []
var held_card_slots: Array[Array] = []
var held_pack_cards: Array[Array] = []
var _miscut_tex_cache: Dictionary = {}
var _multi_sheet_tex_cache: Dictionary = {}
var _multi_strip_tex_cache: Dictionary = {}

var carry_tier: int = 1
var card_value_level: int = 1
var print_speed_level: int = 1
const CONVEYOR_TILE_COST: float = 25.0

var conveyor_speed_level: int = 1
var power_capacity_level: int = 0
var power_efficiency_level: int = 0
var power_used_kw: int = 0
const POWER_CABLE_COST: float = 25.0
var jam_reduction_level: int = 0
var sheet_size_level: int = 1
var marketing_level: int = 0

var has_craft_table: bool = false
var has_print_table: bool = false
var has_cut_table: bool = false
var has_punch_table: bool = false
var has_sort_table: bool = false
var has_holo_table: bool = false
var has_booster_table: bool = false
var has_grading_table: bool = false

var hall_level: int = 1
const HALL_SIZES := {
	1: Vector2(24.0, 18.0),
	2: Vector2(30.0, 22.0),
	3: Vector2(38.0, 28.0),
	4: Vector2(48.0, 36.0),
}
const HALL_NAMES := {
	1: "Produktionshalle (24x18m)",
	2: "Große Halle (30x22m)",
	3: "Mega-Halle (38x28m)",
	4: "Gigant-Fabrik (48x36m)",
}

var table_counts: Dictionary = {
	"buy_craft_table": 0,
	"buy_print_table": 0,
	"buy_cut_table": 0,
	"buy_punch_table": 0,
	"buy_sort_table": 0,
	"buy_holo_table": 0,
	"buy_booster_table": 0,
	"buy_grading_table": 0,
	"buy_jumbo_roll": 0,
	"buy_offset_press": 0,
	"buy_hydraulic_punch": 0,
	"buy_basket": 0,
	"buy_splitter": 0,
	"buy_merger": 0,
	"buy_generator": 1,
}
const MAX_TABLE_COUNTS := {
	"buy_craft_table": 1,
	"buy_print_table": 4,
	"buy_cut_table": 4,
	"buy_punch_table": 4,
	"buy_sort_table": 2,
	"buy_holo_table": 2,
	"buy_booster_table": 2,
	"buy_grading_table": 2,
	"buy_jumbo_roll": 2,
	"buy_offset_press": 2,
	"buy_hydraulic_punch": 2,
	"buy_basket": 10,
	"buy_splitter": 6,
	"buy_merger": 6,
	"buy_generator": 4,
}

var has_jumbo_roll: bool = true
var has_offset_press: bool = false
var has_hydraulic_punch: bool = false
var miscut_collector: bool = false
var vacuum_collector: bool = false
var unlock_rare: bool = false
var unlock_legendary: bool = false
var unlock_mythic: bool = false
var booster_foil: bool = false
var conveyor_count: int = 0

var hired_interns: Array[Dictionary] = []
var intern_candidates: Array[Dictionary] = []
var _next_intern_id: int = 1
const INTERN_REROLL_BASE_COST := 45.0

var overdrive_timer: float = 0.0
var overdrive_cooldown: float = 0.0
var market_event_id: String = ""
var market_event_timer: float = 0.0
var _market_event_cooldown: float = 55.0
var finale_triggered: bool = false
var playtime_seconds: float = 0.0

var card_designs: Array[Dictionary] = []
var active_card_id: int = 1
var auto_rotate_cards: bool = false
var sheet_mix_mode: bool = true
var _next_card_id: int = 2
var _rotate_index: int = 0
var _sheet_mix_cursor: int = 0

const CARD_ELEMENTS := ["Feuer", "Wasser", "Blitz", "Natur", "Schatten", "Cyber", "Licht"]
const ELEMENT_COLORS := {
	"Feuer": Color(0.84, 0.24, 0.16),
	"Wasser": Color(0.16, 0.48, 0.86),
	"Blitz": Color(0.88, 0.68, 0.12),
	"Natur": Color(0.18, 0.64, 0.32),
	"Schatten": Color(0.42, 0.20, 0.64),
	"Cyber": Color(0.10, 0.68, 0.78),
	"Licht": Color(0.86, 0.72, 0.28),
}
const CARD_SUBTITLES := [
	"Flammenbiss", "Hyper-Strahl", "Schattenhieb", "Donnerknall", "Kristall-Schild",
	"Turbo-Biss", "Chaos-Nova", "Pixel-Sturm", "Mega-Konter", "Holo-Impuls",
]

var motif_image: Image
var motif_texture: ImageTexture
var raw_sheet_texture: ImageTexture
var card_texture: ImageTexture
var strip_texture: ImageTexture
var sheet_texture: ImageTexture
var booster_texture: ImageTexture

const SIZE_CARD := Vector3(0.120, 0.004, 0.170)      # 96:136 = 0.706
const SIZE_STRIP := Vector3(0.260, 0.005, 0.185)     # 208:148 = 1.405
const SIZE_SHEET := Vector3(0.260, 0.005, 0.370)     # 208:296 = 0.703
const SIZE_BOOSTER := Vector3(0.132, 0.018, 0.186)   # Foil pack
var motif_color: Color = Color(0.16, 0.42, 0.88)
var hand_sheet_arts: Array[Image] = []

var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_index: int = 0

const SAVE_PATH := "user://tcg_factory_save.json"
var world_node: Node = null
var pending_layout_load: Dictionary = {}
const SETTINGS_PATH := "user://settings.cfg"
const DEFAULT_MOUSE_SENSITIVITY := 0.0022
const DEFAULT_TOUCH_SENSITIVITY := 0.0045
var master_volume: float = 0.85
var sfx_volume: float = 0.90
var mouse_sensitivity: float = DEFAULT_MOUSE_SENSITIVITY
var touch_sensitivity: float = DEFAULT_TOUCH_SENSITIVITY
var invert_y: bool = false
var control_mode: String = "auto" # "auto", "mouse_kb", "touch"
var resolution_preset: String = "auto" # "auto", "windowed", "1280x720", "1600x900", "1920x1080", "2560x1440", "borderless", "fullscreen"
var render_scale_mode: String = "auto" # "auto", "0.65", "0.75", "1.0", "1.25"
var ui_scale_mode: String = "auto" # "auto", "0.85", "1.0", "1.15", "1.3"
var msaa_mode: String = "auto" # "auto", "off", "2x", "4x"
var _hw_profile_cache: Dictionary = {}
var trend_card_id: int = 1
var _trend_timer: float = 90.0
var _autosave_timer: float = 15.0
var _income_events: Array[Dictionary] = []
var _card_events: Array[Dictionary] = []
var _offline_earned_pending: float = 0.0
var _offline_seconds_pending: int = 0


func _ready() -> void:
	_init_motif()
	_init_sfx_pool()
	load_settings()
	_spawn_next_order()
	load_game()
	ensure_intern_candidates()
	trend_card_id = active_card_id


func _process(delta: float) -> void:
	playtime_seconds += delta
	if overdrive_timer > 0.0:
		overdrive_timer = maxf(0.0, overdrive_timer - delta)
		if overdrive_timer == 0.0:
			overdrive_changed.emit(false)
			toast_message.emit("Overdrive beendet!")
			state_changed.emit()
	elif overdrive_cooldown > 0.0:
		overdrive_cooldown = maxf(0.0, overdrive_cooldown - delta)

	if market_event_timer > 0.0:
		market_event_timer = maxf(0.0, market_event_timer - delta)
		if market_event_timer == 0.0:
			market_event_id = ""
			_market_event_cooldown = 75.0
			state_changed.emit()
	else:
		_market_event_cooldown -= delta
		if _market_event_cooldown <= 0.0 and total_cards_sold >= 12:
			_trigger_random_market_event()

	_trend_timer -= delta
	if _trend_timer <= 0.0:
		_trend_timer = 90.0
		_rotate_trend_card()
	_autosave_timer -= delta
	if _autosave_timer <= 0.0:
		_autosave_timer = 15.0
		save_game()
	_process_truck_dock(delta)
	_prune_telemetry()


func _init_motif() -> void:
	motif_image = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	var starter_img := _generate_random_pixel_art()
	var starter := _make_card_design(1, "Starter-Kreatur #1", "Common", starter_img)
	card_designs.append(starter)
	active_card_id = 1
	motif_image.blit_rect(starter_img, Rect2i(0, 0, 16, 16), Vector2i.ZERO)
	_build_raw_sheet_texture()
	_build_booster_texture()
	_sync_motif_texture()


func _generate_random_pixel_art() -> Image:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.96, 0.94, 0.88))
	var palette := [
		Color(0.15, 0.35, 0.82),
		Color(0.85, 0.24, 0.22),
		Color(0.16, 0.62, 0.36),
		Color(0.55, 0.22, 0.72),
		Color(0.92, 0.58, 0.12),
	]
	var accent: Color = palette[randi() % palette.size()]
	var dark := Color(0.12, 0.12, 0.16)
	for y in range(2, 14):
		for x in range(2, 8):
			if randf() < 0.48:
				var c := accent if randf() < 0.75 else dark
				img.set_pixel(x, y, c)
				img.set_pixel(15 - x, y, c)
	img.set_pixel(5, 6, Color.WHITE)
	img.set_pixel(10, 6, Color.WHITE)
	img.set_pixel(5, 7, dark)
	img.set_pixel(10, 7, dark)
	return img


func _pick_element_for_art(img: Image) -> String:
	var accent := _detect_accent_color(img)
	var best_el := "Feuer"
	var best_dist := 999.0
	for el in CARD_ELEMENTS:
		var ec: Color = ELEMENT_COLORS.get(el, Color.WHITE)
		var d := Vector3(accent.r - ec.r, accent.g - ec.g, accent.b - ec.b).length()
		if d < best_dist:
			best_dist = d
			best_el = el
	return best_el


func _roll_card_stats(rarity: String) -> Dictionary:
	match rarity:
		"Mythic":
			return {"atk": randi_range(135, 195), "hp": randi_range(180, 250)}
		"Legendary":
			return {"atk": randi_range(85, 125), "hp": randi_range(115, 165)}
		"Rare":
			return {"atk": randi_range(50, 85), "hp": randi_range(75, 115)}
		_:
			return {"atk": randi_range(20, 50), "hp": randi_range(40, 75)}


func _make_card_design(id: int, card_name: String, rarity: String, img: Image, element: String = "", subtitle: String = "", atk: int = -1, hp: int = -1) -> Dictionary:
	var final_el := element if element in CARD_ELEMENTS else _pick_element_for_art(img)
	var stats := _roll_card_stats(rarity)
	var final_atk := atk if atk > 0 else int(stats["atk"])
	var final_hp := hp if hp > 0 else int(stats["hp"])
	var final_sub := subtitle.strip_edges()
	if final_sub.is_empty():
		final_sub = "%s %d" % [CARD_SUBTITLES[id % CARD_SUBTITLES.size()], final_atk]
	var tex := ImageTexture.create_from_image(img)
	var c_img := _build_single_card_image_for(img, rarity, final_el)
	var c_tex := ImageTexture.create_from_image(c_img)
	var pack := _build_sheet_and_strip_images(c_img, c_img, c_img, c_img)
	return {
		"id": id,
		"name": card_name,
		"rarity": rarity,
		"element": final_el,
		"subtitle": final_sub,
		"atk": final_atk,
		"hp": final_hp,
		"image": img,
		"texture": tex,
		"card_texture": c_tex,
		"strip_top_texture": ImageTexture.create_from_image(pack["strip_top"]),
		"strip_bottom_texture": ImageTexture.create_from_image(pack["strip_bottom"]),
		"sheet_texture": ImageTexture.create_from_image(pack["sheet"]),
		"printed_count": 0,
		"misprint_count": 0,
		"sold_count": 0,
		"binder": {
			"normal": false,
			"holo": false,
			"misprint": false,
			"jackpot": false,
			"graded": false,
		},
	}


func get_card_design(card_id: int) -> Dictionary:
	for d in card_designs:
		if int(d["id"]) == card_id:
			return d
	if card_designs.size() > 0:
		return card_designs[0]
	return {}


func select_active_card(card_id: int) -> void:
	var d := get_card_design(card_id)
	if d.is_empty():
		return
	hand_sheet_arts.clear()
	active_card_id = int(d["id"])
	var img: Image = d["image"]
	motif_image.blit_rect(img, Rect2i(0, 0, 16, 16), Vector2i.ZERO)
	_sync_motif_texture()
	catalog_updated.emit()


func create_card_design(card_name: String = "", rarity: String = "Common", randomize_art: bool = true, element: String = "", subtitle: String = "") -> int:
	if rarity == "Rare" and not unlock_rare:
		rarity = "Common"
	if rarity == "Legendary" and not unlock_legendary:
		rarity = "Rare" if unlock_rare else "Common"
	if rarity == "Mythic" and not unlock_mythic:
		rarity = "Legendary" if unlock_legendary else ("Rare" if unlock_rare else "Common")
	var id := _next_card_id
	_next_card_id += 1
	var final_name := card_name.strip_edges()
	if final_name.is_empty():
		var p: String = CARD_NAME_PREFIXES[randi() % CARD_NAME_PREFIXES.size()]
		var n: String = CARD_NAME_NOUNS[randi() % CARD_NAME_NOUNS.size()]
		final_name = "%s-%s #%d" % [p, n, id]
	var img: Image
	if randomize_art:
		img = _generate_random_pixel_art()
	else:
		img = Image.create(16, 16, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.96, 0.94, 0.88))
	var d := _make_card_design(id, final_name, rarity, img, element, subtitle)
	card_designs.append(d)
	_clear_multi_tex_cache()
	select_active_card(id)
	add_hype(0.05)
	_advance_order_progress("design", 1)
	catalog_updated.emit()
	return id


func update_card_design(card_id: int, card_name: String = "", element: String = "", subtitle: String = "") -> void:
	for d in card_designs:
		if int(d["id"]) == card_id:
			var clean_name := card_name.strip_edges()
			if not clean_name.is_empty():
				d["name"] = clean_name
			if element in CARD_ELEMENTS:
				d["element"] = element
			var clean_sub := subtitle.strip_edges()
			if not clean_sub.is_empty():
				d["subtitle"] = clean_sub
			var c_img := _build_single_card_image_for(d["image"], str(d.get("rarity", "Common")), str(d.get("element", "")))
			(d["card_texture"] as ImageTexture).update(c_img)
			var pack := _build_sheet_and_strip_images(c_img, c_img, c_img, c_img)
			if d.has("strip_top_texture"):
				(d["strip_top_texture"] as ImageTexture).update(pack["strip_top"])
			if d.has("strip_bottom_texture"):
				(d["strip_bottom_texture"] as ImageTexture).update(pack["strip_bottom"])
			if d.has("sheet_texture"):
				(d["sheet_texture"] as ImageTexture).update(pack["sheet"])
			_clear_multi_tex_cache()
			if card_id == active_card_id:
				_sync_motif_texture()
			else:
				catalog_updated.emit()
			return


func set_card_rarity(card_id: int, rarity: String) -> void:
	if rarity == "Rare" and not unlock_rare:
		return
	if rarity == "Legendary" and not unlock_legendary:
		return
	if rarity == "Mythic" and not unlock_mythic:
		return
	for d in card_designs:
		if int(d["id"]) == card_id:
			d["rarity"] = rarity
			var c_img := _build_single_card_image_for(d["image"], rarity, str(d.get("element", "")))
			(d["card_texture"] as ImageTexture).update(c_img)
			var pack := _build_sheet_and_strip_images(c_img, c_img, c_img, c_img)
			if d.has("strip_top_texture"):
				(d["strip_top_texture"] as ImageTexture).update(pack["strip_top"])
			if d.has("strip_bottom_texture"):
				(d["strip_bottom_texture"] as ImageTexture).update(pack["strip_bottom"])
			if d.has("sheet_texture"):
				(d["sheet_texture"] as ImageTexture).update(pack["sheet"])
			_clear_multi_tex_cache()
			if card_id == active_card_id:
				_sync_motif_texture()
			catalog_updated.emit()
			return


func advance_print_card_rotation() -> int:
	if not auto_rotate_cards or card_designs.size() <= 1:
		return active_card_id
	_rotate_index = (_rotate_index + 1) % card_designs.size()
	var d := card_designs[_rotate_index]
	return int(d["id"])


func mark_binder(card_id: int, variant: String) -> void:
	var d := get_card_design(card_id)
	if d.is_empty():
		return
	var b: Dictionary = d.get("binder", {})
	if typeof(b) != TYPE_DICTIONARY:
		b = {"normal": false, "holo": false, "misprint": false, "jackpot": false, "graded": false}
		d["binder"] = b
	if not bool(b.get(variant, false)):
		b[variant] = true
		catalog_updated.emit()


func get_binder_progress() -> Dictionary:
	var unlocked := 0
	var total := card_designs.size() * 5
	for d in card_designs:
		var b: Dictionary = d.get("binder", {})
		for k in ["normal", "holo", "misprint", "jackpot", "graded"]:
			if bool(b.get(k, false)):
				unlocked += 1
	return {"unlocked": unlocked, "total": maxi(1, total)}


func save_current_motif_as_new_card() -> int:
	var id := create_card_design("", "Common", false)
	var d := get_card_design(id)
	if not d.is_empty():
		(d["image"] as Image).blit_rect(motif_image, Rect2i(0, 0, 16, 16), Vector2i.ZERO)
		_sync_motif_texture()
	return id


func record_punch_misprint(card_id: int, count: int) -> void:
	var d := get_card_design(card_id)
	if d.is_empty():
		return
	d["misprint_count"] = int(d["misprint_count"]) + count
	total_misprints_made += count
	mark_binder(card_id, "misprint")
	_advance_order_progress("misprint", count)
	catalog_updated.emit()


func record_cards_printed(card_id: int, count: int, is_misprint: bool) -> void:
	var d := get_card_design(card_id)
	if d.is_empty():
		return
	d["printed_count"] = int(d["printed_count"]) + count
	if is_misprint:
		d["misprint_count"] = int(d["misprint_count"]) + count
		total_misprints_made += count
		mark_binder(card_id, "misprint")
		_advance_order_progress("misprint", count)
	else:
		mark_binder(card_id, "normal")
	_advance_order_progress("print", count)
	catalog_updated.emit()


func record_cards_sold(card_id: int, count: int) -> void:
	var d := get_card_design(card_id)
	if d.is_empty():
		return
	d["sold_count"] = int(d["sold_count"]) + count
	catalog_updated.emit()


func get_card_texture_for(card_id: int) -> ImageTexture:
	var d := get_card_design(card_id)
	if not d.is_empty() and d.has("card_texture"):
		return d["card_texture"]
	return card_texture


func get_sheet_texture_for(card_id: int) -> ImageTexture:
	if hand_sheet_arts.size() >= 4 and card_id == active_card_id and sheet_texture != null:
		return sheet_texture
	var d := get_card_design(card_id)
	if not d.is_empty() and d.has("sheet_texture"):
		return d["sheet_texture"]
	return sheet_texture


func get_strip_texture_for(card_id: int, row_index: int = 0) -> ImageTexture:
	if hand_sheet_arts.size() >= 4 and card_id == active_card_id:
		var d_active := get_card_design(card_id)
		if row_index == 1 and not d_active.is_empty() and d_active.has("strip_bottom_texture"):
			return d_active["strip_bottom_texture"]
		if strip_texture != null:
			return strip_texture
	var d := get_card_design(card_id)
	if not d.is_empty():
		var key := "strip_bottom_texture" if row_index == 1 else "strip_top_texture"
		if d.has(key):
			return d[key]
	return strip_texture


func randomize_motif() -> void:
	hand_sheet_arts.clear()
	var img := _generate_random_pixel_art()
	motif_image.blit_rect(img, Rect2i(0, 0, 16, 16), Vector2i.ZERO)
	_sync_motif_texture()


func set_motif_pixel(x: int, y: int, color: Color) -> void:
	if x < 0 or x >= 16 or y < 0 or y >= 16:
		return
	hand_sheet_arts.clear()
	motif_image.set_pixel(x, y, color)
	_sync_motif_texture()


func clear_motif() -> void:
	hand_sheet_arts.clear()
	motif_image.fill(Color(0.96, 0.94, 0.88))
	_sync_motif_texture()


func _clear_multi_tex_cache() -> void:
	_multi_sheet_tex_cache.clear()
	_multi_strip_tex_cache.clear()


func generate_sheet_card_ids(force_card_id: int = -1) -> Array[int]:
	var total := get_cards_per_sheet()
	var out: Array[int] = []
	if force_card_id > 0:
		for _i in range(total):
			out.append(force_card_id)
		return out
	if not sheet_mix_mode or card_designs.size() <= 1:
		var cid := active_card_id
		for _i in range(total):
			out.append(cid)
		return out
	# Multi-design sheet: distribute distinct card designs across the sheet slots!
	var n := card_designs.size()
	var start := _sheet_mix_cursor % n
	_sheet_mix_cursor = (_sheet_mix_cursor + 1) % n
	for i in range(total):
		var d := card_designs[(start + i) % n]
		out.append(int(d["id"]))
	return out


func _sync_motif_texture() -> void:
	if motif_texture == null:
		motif_texture = ImageTexture.create_from_image(motif_image)
	else:
		motif_texture.update(motif_image)
	_clear_multi_tex_cache()
	var d := get_card_design(active_card_id)
	if not d.is_empty():
		(d["image"] as Image).blit_rect(motif_image, Rect2i(0, 0, 16, 16), Vector2i.ZERO)
		(d["texture"] as ImageTexture).update(motif_image)
		var c_img := _build_single_card_image_for(motif_image, str(d["rarity"]), str(d.get("element", "")))
		(d["card_texture"] as ImageTexture).update(c_img)
		var pack := _build_sheet_and_strip_images(c_img, c_img, c_img, c_img)
		if d.has("strip_top_texture"):
			(d["strip_top_texture"] as ImageTexture).update(pack["strip_top"])
		if d.has("strip_bottom_texture"):
			(d["strip_bottom_texture"] as ImageTexture).update(pack["strip_bottom"])
		if d.has("sheet_texture"):
			(d["sheet_texture"] as ImageTexture).update(pack["sheet"])
	_rebuild_card_textures()
	motif_updated.emit()
	catalog_updated.emit()


func _detect_accent_color(img: Image) -> Color:
	var counts: Dictionary = {}
	var best_color := motif_color
	var best_score := -1
	for y in range(16):
		for x in range(16):
			var c := img.get_pixel(x, y)
			if c.r > 0.85 and c.g > 0.82 and c.b > 0.76:
				continue
			if c.v < 0.2 or c.s < 0.25:
				continue
			var key := Vector3i(int(c.r * 10.0), int(c.g * 10.0), int(c.b * 10.0))
			var n: int = int(counts.get(key, 0)) + 1
			counts[key] = n
			if n > best_score:
				best_score = n
				best_color = c
	return best_color


func set_hand_sheet_arts(arts: Array[Image]) -> void:
	hand_sheet_arts.clear()
	for img in arts:
		if img != null:
			var copy := Image.create(16, 16, false, Image.FORMAT_RGBA8)
			copy.blit_rect(img, Rect2i(0, 0, 16, 16), Vector2i.ZERO)
			hand_sheet_arts.append(copy)
	if hand_sheet_arts.size() > 0:
		motif_image.blit_rect(hand_sheet_arts[0], Rect2i(0, 0, 16, 16), Vector2i.ZERO)
		_sync_motif_texture()
	else:
		_rebuild_card_textures()
		motif_updated.emit()


static func apply_printed_top(mesh_node: MeshInstance3D, tex: Texture2D, paper_color: Color = Color(0.94, 0.92, 0.86)) -> void:
	if mesh_node == null:
		return
	var base_mat := mesh_node.get_surface_override_material(0) as StandardMaterial3D
	if base_mat == null:
		base_mat = StandardMaterial3D.new()
		mesh_node.set_surface_override_material(0, base_mat)
	var box_size := Vector3.ONE
	if mesh_node.mesh is BoxMesh:
		box_size = (mesh_node.mesh as BoxMesh).size
	if tex != null and box_size.y <= 0.012:
		base_mat.albedo_texture = tex
		base_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		base_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		base_mat.alpha_scissor_threshold = 0.5
		base_mat.albedo_color = paper_color
	else:
		base_mat.albedo_texture = null
		base_mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		base_mat.albedo_color = paper_color
	var front := mesh_node.get_node_or_null("PrintFront") as MeshInstance3D
	if tex == null:
		if front != null:
			front.visible = false
		return
	var y_off := box_size.y * 0.5 + maxf(0.0014, box_size.y * 0.05)
	if front == null:
		front = MeshInstance3D.new()
		front.name = "PrintFront"
		var pm := PlaneMesh.new()
		pm.size = Vector2(box_size.x, box_size.z)
		front.mesh = pm
		front.position = Vector3(0.0, y_off, 0.0)
		mesh_node.add_child(front)
	else:
		if front.mesh is PlaneMesh:
			(front.mesh as PlaneMesh).size = Vector2(box_size.x, box_size.z)
		front.position = Vector3(0.0, y_off, 0.0)
	front.visible = true
	var fmat := front.get_surface_override_material(0) as StandardMaterial3D
	if fmat == null:
		fmat = StandardMaterial3D.new()
		fmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		fmat.alpha_scissor_threshold = 0.5
		front.set_surface_override_material(0, fmat)
	fmat.albedo_texture = tex
	fmat.albedo_color = Color.WHITE
	fmat.roughness = 0.85
	fmat.metallic = 0.0
	base_mat.roughness = 0.88


func _build_single_card_image_for(art_img: Image, rarity: String = "Common", element: String = "") -> Image:
	var w := 96
	var h := 136
	var card := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var border: Color = RARITY_BORDER.get(rarity, Color(0.14, 0.14, 0.18))
	var frame := Color(0.95, 0.92, 0.84)
	if rarity == "Mythic":
		frame = Color(0.18, 0.14, 0.24)
	elif rarity == "Legendary":
		frame = Color(0.98, 0.91, 0.68)
	elif rarity == "Rare":
		frame = Color(0.88, 0.93, 0.98)
	var accent: Color = ELEMENT_COLORS.get(element, _detect_accent_color(art_img))
	var is_dark_card := (rarity == "Mythic")
	var dark_bar := Color(0.86, 0.84, 0.92) if is_dark_card else Color(0.24, 0.25, 0.30)
	var light_bar := Color(0.55, 0.50, 0.68) if is_dark_card else Color(0.62, 0.60, 0.54)
	var gem_col := Color(0.96, 0.30, 0.90) if rarity == "Mythic" else (Color(0.98, 0.84, 0.24) if rarity == "Legendary" else (Color(0.28, 0.78, 1.0) if rarity == "Rare" else Color(0.76, 0.78, 0.82)))

	# Outer border + subtle rounded corner cut
	card.fill(border)
	card.fill_rect(Rect2i(4, 4, w - 8, h - 8), frame)
	# Subtle inner border (double-trim for Rare/Legendary/Mythic)
	card.fill_rect(Rect2i(6, 6, w - 12, 1), border.lightened(0.25))
	card.fill_rect(Rect2i(6, h - 7, w - 12, 1), border.lightened(0.25))
	if rarity in ["Rare", "Legendary", "Mythic"]:
		card.fill_rect(Rect2i(6, 6, 1, h - 12), gem_col)
		card.fill_rect(Rect2i(w - 7, 6, 1, h - 12), gem_col)

	# Header bar (Name + Cost/Rarity gem)
	card.fill_rect(Rect2i(8, 8, w - 16, 13), accent)
	card.fill_rect(Rect2i(8, 20, w - 16, 1), border)
	# Card title bars
	card.fill_rect(Rect2i(11, 12, 42, 4), Color(0.98, 0.98, 0.96))
	card.fill_rect(Rect2i(11, 17, 26, 2), Color(0.88, 0.90, 0.94))
	# Element/Rarity badge top-right
	card.fill_rect(Rect2i(w - 22, 10, 11, 9), border)
	card.fill_rect(Rect2i(w - 20, 12, 7, 5), gem_col)

	# Artwork frame (64x64 scaled 4x from 16x16)
	card.fill_rect(Rect2i(12, 23, 72, 70), border)
	card.fill_rect(Rect2i(14, 25, 68, 66), Color(0.14, 0.12, 0.20) if is_dark_card else Color(0.98, 0.97, 0.93))
	var scaled_art := art_img.duplicate()
	scaled_art.resize(64, 64, Image.INTERPOLATE_NEAREST)
	card.blend_rect(scaled_art, Rect2i(0, 0, 64, 64), Vector2i(16, 26))

	# Type / Edition divider bar
	card.fill_rect(Rect2i(10, 96, w - 20, 6), accent.darkened(0.15))
	card.fill_rect(Rect2i(13, 98, 28, 2), Color(0.96, 0.95, 0.90))

	# Rules / Attack box
	card.fill_rect(Rect2i(10, 104, w - 20, 22), frame.lightened(0.08) if is_dark_card else frame.darkened(0.06))
	card.fill_rect(Rect2i(10, 104, w - 20, 1), border.lightened(0.2))
	card.fill_rect(Rect2i(14, 108, 54, 3), dark_bar)
	card.fill_rect(Rect2i(14, 113, 64, 2), light_bar)
	card.fill_rect(Rect2i(14, 118, 42, 3), dark_bar)

	# Bottom-right ATK / Set badge
	card.fill_rect(Rect2i(w - 28, 117, 16, 8), border)
	card.fill_rect(Rect2i(w - 26, 119, 12, 4), gem_col)

	# Rounded corner bevels (visible 3px corner trim)
	var corner_clear := Color(0.0, 0.0, 0.0, 0.0)
	for cy in range(3):
		for cx in range(3 - cy):
			card.set_pixel(cx, cy, corner_clear)
			card.set_pixel(w - 1 - cx, cy, corner_clear)
			card.set_pixel(cx, h - 1 - cy, corner_clear)
			card.set_pixel(w - 1 - cx, h - 1 - cy, corner_clear)
	return card


func _build_single_card_image() -> Image:
	var d := get_card_design(active_card_id)
	var rarity := str(d.get("rarity", "Common"))
	var element := str(d.get("element", ""))
	return _build_single_card_image_for(motif_image, rarity, element)


func get_item_size(item_type: ItemType) -> Vector3:
	var s := get_sheet_visual_scale()
	match item_type:
		ItemType.RAW_SHEET, ItemType.UNCUT_SHEET:
			return Vector3(SIZE_SHEET.x * s, SIZE_SHEET.y, SIZE_SHEET.z * s)
		ItemType.CARD_STRIP:
			return Vector3(SIZE_STRIP.x * s, SIZE_STRIP.y, SIZE_STRIP.z * s)
		ItemType.FINISHED_CARD:
			return SIZE_CARD
		ItemType.BOOSTER_PACK:
			return SIZE_BOOSTER
	return SIZE_CARD


func get_sheet_grid() -> int:
	match sheet_size_level:
		1: return 2
		2: return 3
		3: return 5
		4: return 10
	return 2


func get_cards_per_sheet() -> int:
	var g := get_sheet_grid()
	return g * g


func get_strips_per_sheet() -> int:
	return get_sheet_grid()


func get_cards_per_strip() -> int:
	return get_sheet_grid()


func get_sheet_visual_scale() -> float:
	return 1.0 + float(clampi(sheet_size_level, 1, 4) - 1) * 0.18


func get_sheet_size_label() -> String:
	var g := get_sheet_grid()
	return "%dx%d" % [g, g]


func get_item_texture(item_type: ItemType, card_id: int = -1, row_index: int = 0, quality: float = 1.0, cut_info: Dictionary = {}) -> Texture2D:
	var cid := active_card_id if card_id <= 0 else card_id
	match item_type:
		ItemType.RAW_SHEET:
			return raw_sheet_texture
		ItemType.UNCUT_SHEET:
			return get_sheet_texture_for(cid)
		ItemType.CARD_STRIP:
			return get_miscut_strip_texture(cid, row_index, quality, cut_info)
		ItemType.FINISHED_CARD:
			return get_miscut_card_texture(cid, quality, cut_info)
		ItemType.BOOSTER_PACK:
			return booster_texture
	return null


func _has_cut_defects(cut_info: Dictionary, quality: float) -> bool:
	if quality < 0.90:
		return true
	if cut_info.is_empty():
		return false
	if absf(float(cut_info.get("offset_x", 0.0))) > 0.04 or absf(float(cut_info.get("offset_y", 0.0))) > 0.04:
		return true
	if absf(float(cut_info.get("skew_deg", 0.0))) > 1.5:
		return true
	var notches: Array = cut_info.get("notches", [])
	for n in notches:
		if int(n) != 0:
			return true
	return false


func _normalize_cut_info(cut_info: Dictionary, quality: float, card_id: int) -> Dictionary:
	var ox := float(cut_info.get("offset_x", 0.0))
	var oy := float(cut_info.get("offset_y", 0.0))
	var skew := float(cut_info.get("skew_deg", 0.0))
	var notches: Array = cut_info.get("notches", [0, 0, 0, 0]).duplicate()
	while notches.size() < 4:
		notches.append(0)
	if quality < 0.90 and absf(ox) < 0.04 and absf(oy) < 0.04 and not (2 in notches) and not (1 in notches):
		# Auto-machine misprint fallback: visible off-center shift
		var s := 1.0 if (card_id % 2 == 0) else -1.0
		ox = 0.28 * s
		oy = -0.14
		skew = 4.5 * s
	return {
		"offset_x": clampf(ox, -0.55, 0.55),
		"offset_y": clampf(oy, -0.55, 0.55),
		"skew_deg": clampf(skew, -16.0, 16.0),
		"notches": notches,
	}


func get_miscut_card_texture(card_id: int, quality: float = 1.0, cut_info: Dictionary = {}) -> Texture2D:
	var base_tex := get_card_texture_for(card_id)
	if base_tex == null or not _has_cut_defects(cut_info, quality):
		return base_tex
	var norm := _normalize_cut_info(cut_info, quality, card_id)
	var dx := roundi(float(norm["offset_x"]) * 36.0)
	var dy := roundi(float(norm["offset_y"]) * 44.0)
	var notches: Array = norm["notches"]
	var key := "%d_%d_%d_%d%d%d%d" % [card_id, dx, dy, int(notches[0]), int(notches[1]), int(notches[2]), int(notches[3])]
	if _miscut_tex_cache.has(key):
		return _miscut_tex_cache[key]
	var src := base_tex.get_image()
	if src == null:
		return base_tex
	var w := src.get_width()
	var h := src.get_height()
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var paper_col := Color(0.94, 0.91, 0.84, 1.0)
	var bleed_line := Color(0.76, 0.24, 0.20, 1.0)
	out.fill(paper_col)
	# Blit shifted card face
	out.blit_rect(src, Rect2i(0, 0, w, h), Vector2i(dx, dy))
	# If shifted strongly, draw exposed cut-line / sliver of neighbor card edge on the bleed margin
	if dx > 5:
		out.fill_rect(Rect2i(dx - 2, 0, 2, h), bleed_line)
		out.blit_rect(src, Rect2i(w - maxi(1, dx - 3), 0, maxi(1, dx - 3), h), Vector2i(0, dy))
	elif dx < -5:
		var rx := w + dx
		if rx >= 0 and rx < w:
			out.fill_rect(Rect2i(rx, 0, 2, h), bleed_line)
		var rem := mini(w - (rx + 2), w)
		if rem > 0 and rx + 2 < w:
			out.blit_rect(src, Rect2i(0, 0, rem, h), Vector2i(rx + 2, dy))
	if dy > 5:
		out.fill_rect(Rect2i(0, dy - 2, w, 2), bleed_line)
	elif dy < -5:
		var by := h + dy
		if by >= 0 and by < h:
			out.fill_rect(Rect2i(0, by, w, 2), bleed_line)

	# Re-apply standard 3px rounded corner alpha unless a corner is untrimmed (1) or notched (2)
	for ci in range(4):
		var nstate := int(notches[ci])
		if nstate == 1:
			# Untrimmed sharp white paper corner
			for py in range(6):
				for px in range(6):
					var rx := px if (ci == 0 or ci == 2) else (w - 1 - px)
					var ry := py if (ci == 0 or ci == 1) else (h - 1 - py)
					if out.get_pixel(rx, ry).a < 0.5:
						out.set_pixel(rx, ry, paper_col)
		elif nstate == 2:
			# Cut TOO DEEP: carve out a jagged missing triangular chunk!
			var cut_sz := 20
			for py in range(cut_sz):
				for px in range(cut_sz):
					if px + py < cut_sz:
						var rx := px if (ci == 0 or ci == 2) else (w - 1 - px)
						var ry := py if (ci == 0 or ci == 1) else (h - 1 - py)
						if px + py >= cut_sz - 2:
							out.set_pixel(rx, ry, Color(0.28, 0.24, 0.20, 1.0))
						else:
							out.set_pixel(rx, ry, Color(0, 0, 0, 0))
		else:
			for c in [[0, 0], [1, 0], [2, 0], [0, 1], [1, 1], [0, 2]]:
				var rx: int = int(c[0]) if (ci == 0 or ci == 2) else (w - 1 - int(c[0]))
				var ry: int = int(c[1]) if (ci == 0 or ci == 1) else (h - 1 - int(c[1]))
				out.set_pixel(rx, ry, Color(0, 0, 0, 0))

	if _miscut_tex_cache.size() > 64:
		_miscut_tex_cache.clear()
	var tex := ImageTexture.create_from_image(out)
	_miscut_tex_cache[key] = tex
	return tex


func get_miscut_strip_texture(card_id: int, row_index: int = 0, quality: float = 1.0, cut_info: Dictionary = {}) -> Texture2D:
	var base_tex := get_strip_texture_for(card_id, row_index)
	if base_tex == null or not _has_cut_defects(cut_info, quality):
		return base_tex
	var norm := _normalize_cut_info(cut_info, quality, card_id)
	var dy := roundi(float(norm["offset_y"]) * 34.0)
	if absf(dy) < 3:
		return base_tex
	var key := "s_%d_%d_%d" % [card_id, row_index, dy]
	if _miscut_tex_cache.has(key):
		return _miscut_tex_cache[key]
	var src := base_tex.get_image()
	if src == null:
		return base_tex
	var w := src.get_width()
	var h := src.get_height()
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	out.fill(Color(0.94, 0.91, 0.84, 1.0))
	out.blit_rect(src, Rect2i(0, 0, w, h), Vector2i(0, dy))
	if dy > 4:
		out.fill_rect(Rect2i(0, dy - 2, w, 2), Color(0.76, 0.24, 0.20, 1.0))
	elif dy < -4 and h + dy >= 0 and h + dy < h:
		out.fill_rect(Rect2i(0, h + dy, w, 2), Color(0.76, 0.24, 0.20, 1.0))
	if _miscut_tex_cache.size() > 64:
		_miscut_tex_cache.clear()
	var tex := ImageTexture.create_from_image(out)
	_miscut_tex_cache[key] = tex
	return tex


func _build_raw_sheet_texture() -> void:
	var img := Image.create(208, 296, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.94, 0.90, 0.82))
	var border_col := Color(0.55, 0.50, 0.42)
	var slot_col := Color(0.24, 0.52, 0.68)
	var cut_col := Color(0.82, 0.34, 0.26)
	# Outer bleed border + 2x2 card slot outlines
	img.fill_rect(Rect2i(4, 4, 200, 2), border_col)
	img.fill_rect(Rect2i(4, 290, 200, 2), border_col)
	img.fill_rect(Rect2i(4, 4, 2, 288), border_col)
	img.fill_rect(Rect2i(202, 4, 2, 288), border_col)
	for slot in [Vector2i(6, 6), Vector2i(106, 6), Vector2i(6, 154), Vector2i(106, 154)]:
		img.fill_rect(Rect2i(slot.x, slot.y, 96, 2), slot_col)
		img.fill_rect(Rect2i(slot.x, slot.y + 134, 96, 2), slot_col)
		img.fill_rect(Rect2i(slot.x, slot.y, 2, 136), slot_col)
		img.fill_rect(Rect2i(slot.x + 94, slot.y, 2, 136), slot_col)
		# Inner art box hint
		img.fill_rect(Rect2i(slot.x + 14, slot.y + 22, 68, 60), Color(0.86, 0.88, 0.90))
		img.fill_rect(Rect2i(slot.x + 14, slot.y + 22, 68, 2), slot_col)
		img.fill_rect(Rect2i(slot.x + 14, slot.y + 80, 68, 2), slot_col)
	for x in range(6, 202, 10):
		img.fill_rect(Rect2i(x, 147, 6, 3), cut_col)
	for y in range(6, 290, 10):
		img.fill_rect(Rect2i(103, y, 3, 6), cut_col)
	raw_sheet_texture = ImageTexture.create_from_image(img)


func _build_booster_texture() -> void:
	var img := Image.create(96, 136, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.14, 0.18, 0.34))
	# Foil crimp top & bottom
	img.fill_rect(Rect2i(0, 0, 96, 14), Color(0.86, 0.72, 0.22))
	img.fill_rect(Rect2i(0, 122, 96, 14), Color(0.86, 0.72, 0.22))
	for x in range(0, 96, 4):
		img.fill_rect(Rect2i(x, 2, 2, 10), Color(0.70, 0.56, 0.16))
		img.fill_rect(Rect2i(x, 124, 2, 10), Color(0.70, 0.56, 0.16))
	img.fill_rect(Rect2i(8, 22, 80, 92), Color(0.20, 0.32, 0.64))
	img.fill_rect(Rect2i(14, 38, 68, 44), Color(0.96, 0.78, 0.22))
	img.fill_rect(Rect2i(20, 44, 56, 32), Color(0.98, 0.95, 0.85))
	img.fill_rect(Rect2i(26, 52, 44, 6), Color(0.18, 0.22, 0.36))
	img.fill_rect(Rect2i(32, 62, 32, 4), Color(0.86, 0.28, 0.24))
	booster_texture = ImageTexture.create_from_image(img)


func _build_sheet_and_strip_images(c0: Image, c1: Image, c2: Image, c3: Image) -> Dictionary:
	var paper_bg := Color(0.93, 0.91, 0.85)
	var cut_dark := Color(0.28, 0.32, 0.38)
	var trim_mark := Color(0.72, 0.70, 0.64)
	var grid := get_sheet_grid()

	if grid <= 2:
		var make_strip := func(left_c: Image, right_c: Image) -> Image:
			var s_img := Image.create(208, 148, false, Image.FORMAT_RGBA8)
			s_img.fill(paper_bg)
			s_img.blit_rect(left_c, Rect2i(0, 0, 96, 136), Vector2i(6, 6))
			s_img.blit_rect(right_c, Rect2i(0, 0, 96, 136), Vector2i(106, 6))
			s_img.fill_rect(Rect2i(5, 5, 198, 1), trim_mark)
			s_img.fill_rect(Rect2i(5, 142, 198, 1), trim_mark)
			s_img.fill_rect(Rect2i(5, 5, 1, 138), trim_mark)
			s_img.fill_rect(Rect2i(202, 5, 1, 138), trim_mark)
			for y in range(4, 144):
				if (y % 8) < 4:
					s_img.fill_rect(Rect2i(103, y, 2, 1), cut_dark)
			return s_img

		var strip_top_img: Image = make_strip.call(c0, c1)
		var strip_bot_img: Image = make_strip.call(c2, c3)

		var sheet_img := Image.create(208, 296, false, Image.FORMAT_RGBA8)
		sheet_img.fill(paper_bg)
		sheet_img.blit_rect(c0, Rect2i(0, 0, 96, 136), Vector2i(6, 6))
		sheet_img.blit_rect(c1, Rect2i(0, 0, 96, 136), Vector2i(106, 6))
		sheet_img.blit_rect(c2, Rect2i(0, 0, 96, 136), Vector2i(6, 154))
		sheet_img.blit_rect(c3, Rect2i(0, 0, 96, 136), Vector2i(106, 154))
		sheet_img.fill_rect(Rect2i(5, 5, 198, 1), trim_mark)
		sheet_img.fill_rect(Rect2i(5, 290, 198, 1), trim_mark)
		sheet_img.fill_rect(Rect2i(5, 5, 1, 286), trim_mark)
		sheet_img.fill_rect(Rect2i(202, 5, 1, 286), trim_mark)
		for x in range(4, 204):
			if (x % 8) < 4:
				sheet_img.fill_rect(Rect2i(x, 147, 1, 2), cut_dark)
		for y in range(4, 292):
			if (y % 8) < 4:
				sheet_img.fill_rect(Rect2i(103, y, 2, 1), cut_dark)
		return {
			"strip_top": strip_top_img,
			"strip_bottom": strip_bot_img,
			"sheet": sheet_img,
		}

	# Multi-tier industrial sheets (3x3, 5x5, 10x10)
	var sw := 300
	var sh := 420
	var margin := 8
	var cell_w := int((sw - margin * 2) / grid)
	var cell_h := int((sh - margin * 2) / grid)
	var pad := 2 if grid <= 5 else 1
	var card_w := maxi(8, cell_w - pad * 2)
	var card_h := maxi(12, cell_h - pad * 2)
	var mini_c := c0.duplicate()
	mini_c.resize(card_w, card_h, Image.INTERPOLATE_NEAREST)

	var sheet_img := Image.create(sw, sh, false, Image.FORMAT_RGBA8)
	sheet_img.fill(paper_bg)
	for row in range(grid):
		for col in range(grid):
			var px := margin + col * cell_w + pad
			var py := margin + row * cell_h + pad
			sheet_img.blit_rect(mini_c, Rect2i(0, 0, card_w, card_h), Vector2i(px, py))
	for r in range(1, grid):
		var ly := margin + r * cell_h
		for x in range(margin, sw - margin):
			if (x % 6) < 3:
				sheet_img.fill_rect(Rect2i(x, ly, 1, 1), cut_dark)
	for c in range(1, grid):
		var lx := margin + c * cell_w
		for y in range(margin, sh - margin):
			if (y % 6) < 3:
				sheet_img.fill_rect(Rect2i(lx, y, 1, 1), cut_dark)

	var strip_h := maxi(28, cell_h + 10)
	var strip_img := Image.create(sw, strip_h, false, Image.FORMAT_RGBA8)
	strip_img.fill(paper_bg)
	for col in range(grid):
		var px := margin + col * cell_w + pad
		strip_img.blit_rect(mini_c, Rect2i(0, 0, card_w, card_h), Vector2i(px, 5))
	for c in range(1, grid):
		var lx := margin + c * cell_w
		for y in range(3, strip_h - 3):
			if (y % 6) < 3:
				strip_img.fill_rect(Rect2i(lx, y, 1, 1), cut_dark)

	return {
		"strip_top": strip_img,
		"strip_bottom": strip_img.duplicate(),
		"sheet": sheet_img,
	}


func _get_card_image_for_id(cid: int) -> Image:
	var d := get_card_design(cid)
	if d.is_empty():
		return _build_single_card_image()
	return _build_single_card_image_for(d["image"], str(d.get("rarity", "Common")), str(d.get("element", "")))


func get_multi_sheet_texture(card_ids: Array) -> Texture2D:
	if card_ids.is_empty():
		return get_sheet_texture_for(active_card_id)
	var all_same := true
	var first_id := int(card_ids[0])
	for cid in card_ids:
		if int(cid) != first_id:
			all_same = false
			break
	if all_same:
		return get_sheet_texture_for(first_id)
	var sig := "%d_%s" % [sheet_size_level, ",".join(card_ids.map(func(x): return str(x)))]
	if _multi_sheet_tex_cache.has(sig):
		return _multi_sheet_tex_cache[sig]
	var grid := get_sheet_grid()
	var paper_bg := Color(0.93, 0.91, 0.85)
	var cut_dark := Color(0.28, 0.32, 0.38)
	var trim_mark := Color(0.72, 0.70, 0.64)
	var sheet_img: Image
	if grid <= 2:
		var c0 := _get_card_image_for_id(int(card_ids[0]))
		var c1 := _get_card_image_for_id(int(card_ids[1 % card_ids.size()]))
		var c2 := _get_card_image_for_id(int(card_ids[2 % card_ids.size()]))
		var c3 := _get_card_image_for_id(int(card_ids[3 % card_ids.size()]))
		var pack := _build_sheet_and_strip_images(c0, c1, c2, c3)
		sheet_img = pack["sheet"]
	else:
		var sw := 300
		var sh := 420
		var margin := 8
		var cell_w := int((sw - margin * 2) / grid)
		var cell_h := int((sh - margin * 2) / grid)
		var pad := 2 if grid <= 5 else 1
		var card_w := maxi(8, cell_w - pad * 2)
		var card_h := maxi(12, cell_h - pad * 2)
		sheet_img = Image.create(sw, sh, false, Image.FORMAT_RGBA8)
		sheet_img.fill(paper_bg)
		var mini_cache: Dictionary = {}
		for row in range(grid):
			for col in range(grid):
				var idx := (row * grid + col) % card_ids.size()
				var cid := int(card_ids[idx])
				if not mini_cache.has(cid):
					var mc := _get_card_image_for_id(cid)
					mc.resize(card_w, card_h, Image.INTERPOLATE_NEAREST)
					mini_cache[cid] = mc
				var px := margin + col * cell_w + pad
				var py := margin + row * cell_h + pad
				sheet_img.blit_rect(mini_cache[cid], Rect2i(0, 0, card_w, card_h), Vector2i(px, py))
		for r in range(1, grid):
			var ly := margin + r * cell_h
			for x in range(margin, sw - margin):
				if (x % 6) < 3:
					sheet_img.fill_rect(Rect2i(x, ly, 1, 1), cut_dark)
		for c in range(1, grid):
			var lx := margin + c * cell_w
			for y in range(margin, sh - margin):
				if (y % 6) < 3:
					sheet_img.fill_rect(Rect2i(lx, y, 1, 1), cut_dark)
	var tex := ImageTexture.create_from_image(sheet_img)
	_multi_sheet_tex_cache[sig] = tex
	return tex


func get_multi_strip_texture(card_ids: Array, quality: float = 1.0, cut_info: Dictionary = {}) -> Texture2D:
	if card_ids.is_empty():
		return get_miscut_strip_texture(active_card_id, 0, quality, cut_info)
	var all_same := true
	var first_id := int(card_ids[0])
	for cid in card_ids:
		if int(cid) != first_id:
			all_same = false
			break
	if all_same:
		return get_miscut_strip_texture(first_id, 0, quality, cut_info)
	var norm := _normalize_cut_info(cut_info, quality, first_id)
	var has_def := _has_cut_defects(norm, quality)
	var sig := "%d_%s_%.2f_%.2f" % [sheet_size_level, ",".join(card_ids.map(func(x): return str(x))), float(norm["offset_y"]) if has_def else 0.0, float(norm["skew_deg"]) if has_def else 0.0]
	if _multi_strip_tex_cache.has(sig):
		return _multi_strip_tex_cache[sig]
	var grid := get_sheet_grid()
	var paper_bg := Color(0.93, 0.91, 0.85)
	var cut_dark := Color(0.28, 0.32, 0.38)
	var trim_mark := Color(0.72, 0.70, 0.64)
	var strip_img: Image
	if grid <= 2:
		var c0 := _get_card_image_for_id(int(card_ids[0]))
		var c1 := _get_card_image_for_id(int(card_ids[1 % card_ids.size()]))
		strip_img = Image.create(208, 148, false, Image.FORMAT_RGBA8)
		strip_img.fill(paper_bg)
		strip_img.blit_rect(c0, Rect2i(0, 0, 96, 136), Vector2i(6, 6))
		strip_img.blit_rect(c1, Rect2i(0, 0, 96, 136), Vector2i(106, 6))
		strip_img.fill_rect(Rect2i(5, 5, 198, 1), trim_mark)
		strip_img.fill_rect(Rect2i(5, 142, 198, 1), trim_mark)
		strip_img.fill_rect(Rect2i(5, 5, 1, 138), trim_mark)
		strip_img.fill_rect(Rect2i(202, 5, 1, 138), trim_mark)
		for y in range(4, 144):
			if (y % 8) < 4:
				strip_img.fill_rect(Rect2i(103, y, 2, 1), cut_dark)
	else:
		var sw := 300
		var margin := 8
		var cell_w := int((sw - margin * 2) / grid)
		var cell_h := int((420 - margin * 2) / grid)
		var pad := 2 if grid <= 5 else 1
		var card_w := maxi(8, cell_w - pad * 2)
		var card_h := maxi(12, cell_h - pad * 2)
		var strip_h := maxi(28, cell_h + 10)
		strip_img = Image.create(sw, strip_h, false, Image.FORMAT_RGBA8)
		strip_img.fill(paper_bg)
		for col in range(grid):
			var mc := _get_card_image_for_id(int(card_ids[col % card_ids.size()]))
			mc.resize(card_w, card_h, Image.INTERPOLATE_NEAREST)
			var px := margin + col * cell_w + pad
			strip_img.blit_rect(mc, Rect2i(0, 0, card_w, card_h), Vector2i(px, 5))
		for c in range(1, grid):
			var lx := margin + c * cell_w
			for y in range(3, strip_h - 3):
				if (y % 6) < 3:
					strip_img.fill_rect(Rect2i(lx, y, 1, 1), cut_dark)
	var tex := ImageTexture.create_from_image(strip_img)
	_multi_strip_tex_cache[sig] = tex
	return tex


func _rebuild_all_design_sheets() -> void:
	_clear_multi_tex_cache()
	for d in card_designs:
		var c_img := _build_single_card_image_for(d["image"], str(d.get("rarity", "Common")), str(d.get("element", "")))
		var pack := _build_sheet_and_strip_images(c_img, c_img, c_img, c_img)
		d["strip_top_texture"] = ImageTexture.create_from_image(pack["strip_top"])
		d["strip_bottom_texture"] = ImageTexture.create_from_image(pack["strip_bottom"])
		d["sheet_texture"] = ImageTexture.create_from_image(pack["sheet"])
	_rebuild_card_textures()
	motif_updated.emit()
	catalog_updated.emit()


func build_card_preview_image(art_img: Image, rarity: String = "Common", element: String = "") -> Image:
	return _build_single_card_image_for(art_img, rarity, element)


func _rebuild_card_textures() -> void:
	var d := get_card_design(active_card_id)
	var rarity := str(d.get("rarity", "Common"))
	var card_img := _build_single_card_image()
	if card_texture == null:
		card_texture = ImageTexture.create_from_image(card_img)
	else:
		card_texture.update(card_img)

	var c0 := card_img
	var c1 := card_img
	var c2 := card_img
	var c3 := card_img
	if hand_sheet_arts.size() >= 4:
		c0 = _build_single_card_image_for(hand_sheet_arts[0], rarity)
		c1 = _build_single_card_image_for(hand_sheet_arts[1], rarity)
		c2 = _build_single_card_image_for(hand_sheet_arts[2], rarity)
		c3 = _build_single_card_image_for(hand_sheet_arts[3], rarity)

	var pack := _build_sheet_and_strip_images(c0, c1, c2, c3)
	var strip_img: Image = pack["strip_top"]
	var strip_bot_img: Image = pack["strip_bottom"]
	var sheet_img: Image = pack["sheet"]

	if strip_texture == null:
		strip_texture = ImageTexture.create_from_image(strip_img)
	else:
		strip_texture.update(strip_img)
	if sheet_texture == null:
		sheet_texture = ImageTexture.create_from_image(sheet_img)
	else:
		sheet_texture.update(sheet_img)

	if not d.is_empty():
		if d.has("strip_top_texture"):
			(d["strip_top_texture"] as ImageTexture).update(strip_img)
		if d.has("strip_bottom_texture"):
			(d["strip_bottom_texture"] as ImageTexture).update(strip_bot_img)
		if d.has("sheet_texture"):
			(d["sheet_texture"] as ImageTexture).update(sheet_img)


func get_max_carry(item_type: ItemType) -> int:
	var base := 1
	match item_type:
		ItemType.RAW_SHEET:
			base = 1
		ItemType.UNCUT_SHEET:
			base = 1
		ItemType.CARD_STRIP:
			base = 2
		ItemType.FINISHED_CARD:
			base = 5
		ItemType.BOOSTER_PACK:
			base = 2
		_:
			base = 0
	return base * carry_tier


func can_pickup(item_type: ItemType, amount: int = 1) -> bool:
	if item_type == ItemType.NONE or amount <= 0:
		return false
	if held_type == ItemType.NONE:
		return amount <= get_max_carry(item_type)
	if held_type == item_type:
		return held_count + amount <= get_max_carry(item_type)
	return false


func add_held(item_type: ItemType, amount: int = 1, quality: float = 1.0, card_id: int = -1, booster_val: float = 0.0, cut_info: Dictionary = {}, card_ids: Array = [], pack_cards: Array = []) -> bool:
	if not can_pickup(item_type, amount):
		return false
	var cid := active_card_id if card_id <= 0 else card_id
	var slots_copy: Array = card_ids.duplicate() if not card_ids.is_empty() else [cid]
	var pack_copy: Array = pack_cards.duplicate(true)
	if held_type == ItemType.NONE:
		held_type = item_type
		held_count = 0
		held_quality = quality
		held_card_ids.clear()
		held_qualities.clear()
		held_cut_infos.clear()
		held_booster_values.clear()
		held_card_slots.clear()
		held_pack_cards.clear()
	for i in range(amount):
		held_card_ids.append(cid)
		held_qualities.append(quality)
		held_cut_infos.append(cut_info.duplicate(true))
		held_card_slots.append(slots_copy.duplicate())
		if item_type == ItemType.BOOSTER_PACK:
			held_booster_values.append(booster_val)
			held_pack_cards.append(pack_copy.duplicate(true))
	held_count = held_card_ids.size()
	var sum_q := 0.0
	for q in held_qualities:
		sum_q += q
	held_quality = sum_q / float(maxi(1, held_count))
	state_changed.emit()
	return true


func consume_held(item_type: ItemType, amount: int = 1) -> Dictionary:
	if held_type != item_type or held_count < amount:
		return {"ok": false, "quality": 1.0, "card_id": active_card_id}
	var sum_q := 0.0
	var out_ids: Array[int] = []
	var out_qs: Array[float] = []
	var out_cuts: Array[Dictionary] = []
	var out_bvals: Array[float] = []
	var out_slots: Array[Array] = []
	var out_packs: Array[Array] = []
	for i in range(amount):
		var q: float = float(held_qualities.pop_front()) if held_qualities.size() > 0 else held_quality
		var cid: int = int(held_card_ids.pop_front()) if held_card_ids.size() > 0 else active_card_id
		var cinfo: Dictionary = held_cut_infos.pop_front() if held_cut_infos.size() > 0 else {}
		var slots: Array = held_card_slots.pop_front() if held_card_slots.size() > 0 else [cid]
		sum_q += q
		out_ids.append(cid)
		out_qs.append(q)
		out_cuts.append(cinfo)
		out_slots.append(slots)
		if item_type == ItemType.BOOSTER_PACK:
			if held_booster_values.size() > 0:
				out_bvals.append(held_booster_values.pop_front())
			if held_pack_cards.size() > 0:
				out_packs.append(held_pack_cards.pop_front())
	held_count = held_card_ids.size()
	if held_count <= 0:
		held_count = 0
		held_type = ItemType.NONE
		held_quality = 1.0
		held_card_ids.clear()
		held_qualities.clear()
		held_cut_infos.clear()
		held_booster_values.clear()
		held_card_slots.clear()
		held_pack_cards.clear()
	else:
		var rem_q := 0.0
		for q in held_qualities:
			rem_q += q
		held_quality = rem_q / float(held_count)
	state_changed.emit()
	return {
		"ok": true,
		"quality": sum_q / float(maxi(1, amount)),
		"card_id": out_ids[0] if out_ids.size() > 0 else active_card_id,
		"card_ids": out_ids,
		"card_slots": out_slots,
		"slot_card_ids": out_slots[0] if out_slots.size() > 0 else [active_card_id],
		"qualities": out_qs,
		"cut_infos": out_cuts,
		"cut_info": out_cuts[0] if out_cuts.size() > 0 else {},
		"booster_values": out_bvals,
		"pack_cards": out_packs[0] if out_packs.size() > 0 else [],
		"pack_cards_list": out_packs,
	}


func is_card_holo_or_rare(card_id: int, quality: float) -> bool:
	if quality >= 1.5:
		return true
	var d := get_card_design(card_id)
	var r := str(d.get("rarity", "Common"))
	return r in ["Rare", "Legendary", "Mythic"]


func get_album_value_mult() -> float:
	var unlocked := 0
	var completed_sets := 0
	for d in card_designs:
		var b: Dictionary = d.get("binder", {})
		var c := 0
		for k in ["normal", "holo", "misprint", "jackpot", "graded"]:
			if bool(b.get(k, false)):
				unlocked += 1
				c += 1
		if c >= 5:
			completed_sets += 1
	return 1.0 + float(unlocked) * 0.03 + float(completed_sets) * 0.15


func get_card_sell_value(quality: float = 1.0, card_id: int = -1) -> float:
	var cid := active_card_id if card_id <= 0 else card_id
	var d := get_card_design(cid)
	var rarity := str(d.get("rarity", "Common"))
	var r_mult := float(RARITY_MULT.get(rarity, 1.0))
	var perk_mult := 1.0 + float(perk_value_mult) * 0.4
	var album_mult := get_album_value_mult()
	var trend_mult := 1.35 if (cid == trend_card_id and card_designs.size() > 1) else 1.0
	var event_mult := 1.0
	if market_event_timer > 0.0:
		if market_event_id == "misprint_hype" and quality < 0.9:
			event_mult = 3.0
		elif market_event_id == "holo_shortage" and quality >= 1.5 and quality < 2.2:
			event_mult = 1.75
		elif market_event_id == "collector_rush" and rarity in ["Rare", "Legendary", "Mythic"]:
			event_mult = 1.60
	var mult := (1.0 + float(card_value_level - 1) * 0.5) * r_mult * hype_level * perk_mult * album_mult * trend_mult * event_mult * get_jumbo_roll_value_mult()
	var effective_q := quality
	if miscut_collector and quality < 0.9:
		effective_q = 1.75
	return snappedf(base_card_price * mult * effective_q, 0.1)


func get_booster_sell_value(card_ids: Array, qualities: Array) -> float:
	var total := 0.0
	var unique := {}
	for i in range(card_ids.size()):
		var cid := int(card_ids[i])
		var q := float(qualities[i]) if i < qualities.size() else 1.0
		unique[cid] = true
		total += get_card_sell_value(q, cid)
	var distinct_count := unique.size()
	# Set bonus: 5 different cards = 2.2x total, 3-4 different = 1.6x, else 1.25x
	var set_mult := 1.25
	if distinct_count >= 5:
		set_mult = 2.2
	elif distinct_count >= 3:
		set_mult = 1.6
	elif distinct_count >= 2:
		set_mult = 1.4
	if booster_foil:
		set_mult *= 1.75
	if market_event_timer > 0.0 and market_event_id == "tournament":
		set_mult *= 1.80
	return snappedf(total * set_mult, 0.1)


func _roll_jackpot(rolls: int, unit_value: float, world_pos: Vector3) -> float:
	# Needle-in-a-haystack natural jackpot roll (1.5% per card)
	var bonus_total := 0.0
	var best_title := ""
	for _i in range(maxi(1, rolls)):
		if randf() < 0.015:
			var tier_r := randf()
			var title := "GOLD-PRINT"
			var mult := 5.0
			var min_bonus := 12.0
			if tier_r < 0.14:
				title = "1-OF-1 FEHLDRUCK-SCHATZ"
				mult = 14.0
				min_bonus = 45.0
			elif tier_r < 0.45:
				title = "GHOST-RARE"
				mult = 8.5
				min_bonus = 24.0
			var b := snappedf(maxf(min_bonus, unit_value * mult), 0.5)
			bonus_total += b
			best_title = title
			total_jackpots += 1
	if bonus_total > 0.0:
		money = snappedf(money + bonus_total, 0.1)
		add_hype(0.08)
		play_sequence([587.33, 783.99, 987.77, 1174.66, 1567.98], 0.055, -9.0)
		jackpot_hit.emit(best_title, bonus_total, world_pos)
		action_feedback.emit("JACKPOT! %s (+%.1f €)" % [best_title, bonus_total], Color(1.0, 0.88, 0.2), true)
	return bonus_total


func sell_cards(count: int, quality: float, world_pos: Vector3, card_id: int = -1) -> float:
	var cid := active_card_id if card_id <= 0 else card_id
	var unit_v := get_card_sell_value(quality, cid)
	var earned := snappedf(float(count) * unit_v, 0.1)
	money = snappedf(money + earned, 0.1)
	total_cards_sold += count
	record_cards_sold(cid, count)
	if quality >= 2.2:
		mark_binder(cid, "graded")
	elif quality >= 1.5:
		mark_binder(cid, "holo")
	_advance_order_progress("sell_card", count)
	var d := get_card_design(cid)
	if str(d.get("rarity", "Common")) in ["Rare", "Legendary", "Mythic"]:
		_advance_order_progress("sell_rare", count)
	var jp := _roll_jackpot(count, unit_v, world_pos)
	if jp > 0.0:
		mark_binder(cid, "jackpot")
	earned = snappedf(earned + jp, 0.1)
	money_earned.emit(earned, world_pos)
	_record_sale_telemetry(earned, count)
	check_finale()
	state_changed.emit()
	play_cash_sfx()
	return earned


func sell_cards_batch(card_ids: Array, qualities: Array, world_pos: Vector3) -> float:
	var earned := 0.0
	var rare_count := 0
	for i in range(card_ids.size()):
		var cid := int(card_ids[i])
		var q := float(qualities[i]) if i < qualities.size() else 1.0
		earned += get_card_sell_value(q, cid)
		record_cards_sold(cid, 1)
		var d := get_card_design(cid)
		if str(d.get("rarity", "Common")) in ["Rare", "Legendary", "Mythic"]:
			rare_count += 1
	earned = snappedf(earned, 0.1)
	money = snappedf(money + earned, 0.1)
	total_cards_sold += card_ids.size()
	_advance_order_progress("sell_card", card_ids.size())
	if rare_count > 0:
		_advance_order_progress("sell_rare", rare_count)
	var avg_unit := earned / maxf(1.0, float(card_ids.size()))
	var jp := _roll_jackpot(card_ids.size(), avg_unit, world_pos)
	earned = snappedf(earned + jp, 0.1)
	money_earned.emit(earned, world_pos)
	_record_sale_telemetry(earned, card_ids.size())
	state_changed.emit()
	play_cash_sfx()
	return earned


func sell_boosters(count: int, total_value: float, world_pos: Vector3) -> float:
	var earned := snappedf(total_value, 0.1)
	money = snappedf(money + earned, 0.1)
	total_boosters_sold += count
	total_cards_sold += count * 5
	add_hype(float(count) * (0.02 + float(marketing_level) * 0.02))
	_advance_order_progress("sell_booster", count)
	_advance_order_progress("sell_card", count * 5)
	var jp := _roll_jackpot(count * 5, earned / maxf(1.0, float(count * 5)), world_pos)
	earned = snappedf(earned + jp, 0.1)
	money_earned.emit(earned, world_pos)
	_record_sale_telemetry(earned, count * 5)
	state_changed.emit()
	play_cash_sfx()
	return earned


func queue_booster_for_truck(booster_val: float) -> void:
	dock_booster_queue.append(booster_val)
	if dock_booster_queue.size() >= 12 and truck_phase == "idle":
		truck_timer = maxf(truck_timer, TRUCK_INTERVAL - 3.0)
	state_changed.emit()


func get_truck_volume_bonus_mult() -> float:
	var n := dock_booster_queue.size()
	if n <= 0:
		return 1.0
	return minf(1.60, 1.15 + float(n - 1) * 0.025)


func call_truck_now() -> bool:
	if dock_booster_queue.is_empty():
		return false
	if truck_phase == "idle":
		truck_phase = "arriving"
		truck_phase_timer = 1.6
		truck_state_changed.emit("arriving", dock_booster_queue.size(), 0.0)
		state_changed.emit()
		return true
	return false


func _process_truck_dock(delta: float) -> void:
	if truck_phase == "idle":
		if dock_booster_queue.size() > 0:
			truck_timer += delta
			if truck_timer >= TRUCK_INTERVAL:
				truck_timer = 0.0
				truck_phase = "arriving"
				truck_phase_timer = 1.8
				truck_state_changed.emit("arriving", dock_booster_queue.size(), 0.0)
	elif truck_phase == "arriving":
		truck_phase_timer -= delta
		if truck_phase_timer <= 0.0:
			truck_phase = "loading"
			truck_phase_timer = 1.5
			truck_state_changed.emit("loading", dock_booster_queue.size(), 0.0)
	elif truck_phase == "loading":
		truck_phase_timer -= delta
		if truck_phase_timer <= 0.0:
			var count := dock_booster_queue.size()
			var raw_sum := 0.0
			for v in dock_booster_queue:
				raw_sum += float(v)
			var mult := get_truck_volume_bonus_mult()
			var total_val := snappedf(raw_sum * mult, 0.1)
			dock_booster_queue.clear()
			total_truck_runs += 1
			var dock_pos := Vector3(get_hall_size().x * 0.5 - 1.5, 1.4, get_hall_size().y * 0.5 - 2.0)
			var earned := sell_boosters(count, total_val, dock_pos) if count > 0 else 0.0
			if count > 0:
				action_feedback.emit("LKW-ABHOLUNG! %d Booster (+%d%% Bonus -> +%.1f €)" % [count, int(round((mult - 1.0) * 100.0)), earned], Color(1.0, 0.85, 0.25), true)
			truck_phase = "departing"
			truck_phase_timer = 1.8
			truck_state_changed.emit("departing", count, earned)
	elif truck_phase == "departing":
		truck_phase_timer -= delta
		if truck_phase_timer <= 0.0:
			truck_phase = "idle"
			truck_timer = 0.0
			truck_state_changed.emit("idle", dock_booster_queue.size(), 0.0)


func format_meters(meters: int) -> String:
	var s := str(maxi(0, meters))
	var out := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = "." + out
		out = s[i] + out
		count += 1
	return out + " m"


func get_jumbo_roll_capacity(tier: int = total_jumbo_rolls_finished) -> int:
	var exp := clampi(tier, 0, 6)
	var cap := JUMBO_ROLL_BASE_METERS
	for _i in range(exp):
		cap *= 10
	return cap


func get_jumbo_roll_tier_info(tier: int = total_jumbo_rolls_finished) -> Dictionary:
	var idx := clampi(tier, 0, JUMBO_ROLL_TIERS.size() - 1)
	var info: Dictionary = JUMBO_ROLL_TIERS[idx].duplicate()
	if tier >= JUMBO_ROLL_TIERS.size():
		info["bonus"] = float(info["bonus"]) * pow(2.0, float(tier - JUMBO_ROLL_TIERS.size() + 1))
	return info


func get_jumbo_roll_value_mult() -> float:
	return 1.0 + float(total_jumbo_rolls_finished) * 0.15


func get_sheet_meter_cost() -> int:
	return maxi(1, sheet_size_level)


func consume_jumbo_sheet(amount: int, world_pos: Vector3) -> bool:
	if jumbo_roll_remaining <= 0:
		refill_jumbo_roll(world_pos)
	var meters_used := maxi(1, amount) * get_sheet_meter_cost()
	jumbo_roll_remaining = maxi(0, jumbo_roll_remaining - meters_used)
	if jumbo_roll_remaining == 0:
		refill_jumbo_roll(world_pos)
	state_changed.emit()
	return true


func refill_jumbo_roll(world_pos: Vector3) -> void:
	var tier_info := get_jumbo_roll_tier_info(total_jumbo_rolls_finished)
	var bonus := snappedf(float(tier_info.get("bonus", 250.0)), 0.5)
	total_jumbo_rolls_finished += 1
	jumbo_roll_remaining = get_jumbo_roll_capacity(total_jumbo_rolls_finished)
	money = snappedf(money + bonus, 0.1)
	add_hype(0.5)
	play_sequence([523.25, 659.25, 783.99, 1046.50], 0.06, -10.0)
	money_earned.emit(bonus, world_pos)
	jumbo_roll_completed.emit(total_jumbo_rolls_finished, bonus)
	var next_info := get_jumbo_roll_tier_info(total_jumbo_rolls_finished)
	action_feedback.emit("ROLLE #%d LEER! +%.0f € | Neu: %s (%s)" % [total_jumbo_rolls_finished, bonus, str(next_info.get("name", "Rolle")), format_meters(jumbo_roll_remaining)], Color(0.45, 0.92, 1.0), true)
	state_changed.emit()


func resolve_card_variant(card_id: int, quality: float, is_chase: bool = false) -> String:
	if quality < 0.90:
		return "misprint"
	if quality >= 1.85:
		return "graded"
	if is_chase and randf() < (0.18 if booster_foil else 0.08):
		return "jackpot"
	if quality >= 1.45 or is_card_holo_or_rare(card_id, quality):
		return "holo"
	return "normal"


func open_held_booster_pack() -> Dictionary:
	var res := consume_held(ItemType.BOOSTER_PACK, 1)
	if not res.ok:
		return {"ok": false}
	total_packs_opened += 1
	add_hype(0.05)
	var pack_cards: Array = res.get("pack_cards", [])
	var pulls: Array[Dictionary] = []
	var new_slots := 0
	var total_val := 0.0
	for i in range(5):
		var is_chase := (i == 4)
		var cid := 1
		var q := 1.0
		var variant := "normal"
		if i < pack_cards.size() and typeof(pack_cards[i]) == TYPE_DICTIONARY:
			var pc: Dictionary = pack_cards[i]
			cid = int(pc.get("card_id", active_card_id))
			q = float(pc.get("quality", 1.0))
			variant = str(pc.get("variant", resolve_card_variant(cid, q, is_chase)))
		else:
			cid = _pick_pack_card_id(is_chase)
			q = 1.55 if is_chase else 1.0
			if is_chase:
				var r := randf()
				variant = "jackpot" if r < 0.14 else ("graded" if r < 0.42 else "holo")
			else:
				var r2 := randf()
				variant = "holo" if r2 < 0.14 else ("misprint" if r2 < 0.26 else "normal")
		var d := get_card_design(cid)
		var b: Dictionary = d.get("binder", {})
		var was_unlocked := bool(b.get(variant, false))
		mark_binder(cid, variant)
		if not was_unlocked:
			new_slots += 1
		var card_val := get_card_sell_value(q, cid)
		if variant == "jackpot":
			card_val *= 2.0
		total_val += card_val
		pulls.append({
			"card_id": cid,
			"name": str(d.get("name", "Karte")),
			"rarity": str(d.get("rarity", "Common")),
			"element": str(d.get("element", "Feuer")),
			"subtitle": str(d.get("subtitle", "")),
			"atk": int(d.get("atk", 30)),
			"hp": int(d.get("hp", 50)),
			"variant": variant,
			"quality": q,
			"value": snappedf(card_val, 0.1),
			"is_new": not was_unlocked,
			"is_chase": is_chase,
		})
	play_sequence([523.25, 659.25, 783.99, 1046.50, 1318.51], 0.055, -8.0)
	state_changed.emit()
	return {
		"ok": true,
		"pulls": pulls,
		"new_slots": new_slots,
		"total_value": snappedf(total_val, 0.1),
		"album_mult": get_album_value_mult(),
	}


func _pick_pack_card_id(prefer_rare: bool) -> int:
	if card_designs.is_empty():
		return active_card_id
	if prefer_rare:
		var rares: Array[int] = []
		for d in card_designs:
			if str(d.get("rarity", "Common")) in ["Rare", "Legendary", "Mythic"]:
				rares.append(int(d["id"]))
		if not rares.is_empty():
			return rares[randi() % rares.size()]
	var picked: Dictionary = card_designs[randi() % card_designs.size()]
	return int(picked["id"])


func get_machine_speed_mult() -> float:
	var od := 2.0 if overdrive_timer > 0.0 else 1.0
	return (1.0 + float(print_speed_level - 1) * 0.35) * (1.0 + float(perk_auto_speed) * 0.3) * od


func get_print_speed_mult() -> float:
	return get_machine_speed_mult()


func get_cut_punch_speed_mult() -> float:
	return get_machine_speed_mult()


func get_conveyor_speed_mult() -> float:
	var od := 1.85 if overdrive_timer > 0.0 else 1.0
	return (1.0 + float(conveyor_speed_level - 1) * 0.5) * od


func get_power_capacity_kw() -> int:
	var gen_count := maxi(1, get_table_count("buy_generator"))
	return 6 + (gen_count - 1) * 8 + power_capacity_level * 4


func get_power_used_kw() -> int:
	return power_used_kw


func set_power_used_kw(kw: int) -> void:
	var clamped := maxi(0, kw)
	if power_used_kw != clamped:
		power_used_kw = clamped
		state_changed.emit()


func is_power_overloaded() -> bool:
	return power_used_kw > get_power_capacity_kw()


func get_power_synergy_mult() -> float:
	return 1.0 + float(power_efficiency_level) * 0.20


func refund_power_cable(amount: float) -> void:
	if amount > 0.0:
		money = snappedf(money + amount, 0.1)
	state_changed.emit()


func get_malfunction_chance() -> float:
	# Base 14% misprint/jam chance on auto-machines, reduced by calibration upgrades
	var base := maxf(0.02, 0.14 - float(jam_reduction_level) * 0.04)
	return base * (1.5 if overdrive_timer > 0.0 else 1.0)


func is_overdrive_active() -> bool:
	return overdrive_timer > 0.0


func activate_overdrive() -> bool:
	if overdrive_timer > 0.0 or overdrive_cooldown > 0.0:
		return false
	overdrive_timer = 18.0
	overdrive_cooldown = 35.0
	overdrive_changed.emit(true)
	play_sequence([330.0, 440.0, 659.25, 880.0], 0.05, -10.0)
	action_feedback.emit("OVERDRIVE AKTIV! (2.0x Tempo für 18s)", Color(1.0, 0.52, 0.16), true)
	state_changed.emit()
	return true


func _trigger_random_market_event() -> void:
	var pool := ["tournament", "misprint_hype", "holo_shortage", "collector_rush"]
	market_event_id = pool[randi() % pool.size()]
	market_event_timer = 45.0
	play_sequence([523.25, 659.25, 783.99], 0.06, -12.0)
	toast_message.emit("MARKT-EVENT: %s" % get_market_event_summary())
	state_changed.emit()


func get_market_event_summary() -> String:
	if market_event_timer <= 0.0 or market_event_id.is_empty():
		return ""
	var sec := int(ceilf(market_event_timer))
	match market_event_id:
		"tournament":
			return "Turnier-Wochenende: Booster +80%% (%ds)" % sec
		"misprint_hype":
			return "Fehldruck-Hype: Miscuts 3.0x (%ds)" % sec
		"holo_shortage":
			return "Holo-Knappheit: Holo +75%% (%ds)" % sec
		"collector_rush":
			return "Sammler-Sturm: Rare+ +60%% (%ds)" % sec
	return ""


func get_hall_size() -> Vector2:
	return HALL_SIZES.get(hall_level, Vector2(12.0, 10.0))


func get_hall_bounds() -> Rect2:
	var s := get_hall_size()
	var hx := s.x * 0.5 - 1.25
	var hz := s.y * 0.5 - 1.25
	return Rect2(-hx, -hz, hx * 2.0, hz * 2.0)


func get_table_count(upgrade_id: String) -> int:
	return int(table_counts.get(upgrade_id, 0))


func get_max_conveyors() -> int:
	return 12 + (hall_level - 1) * 6


func request_floor_spill(item_type: int, quality: float, card_id: int, world_pos: Vector3, cut_info: Dictionary = {}) -> void:
	if world_node != null and world_node.has_method("try_catch_overflow_in_basket"):
		if world_node.try_catch_overflow_in_basket(item_type, quality, card_id, world_pos, cut_info):
			return
	floor_item_spilled.emit(item_type, quality, card_id, world_pos, cut_info)


func collect_vacuumed_item(item_type: int, quality: float, card_id: int, world_pos: Vector3, _cut_info: Dictionary = {}) -> float:
	var val := 0.4
	match item_type:
		ItemType.FINISHED_CARD:
			val = snappedf(get_card_sell_value(quality, card_id) * 0.90, 0.1)
			total_cards_sold += 1
			record_cards_sold(card_id, 1)
			_record_sale_telemetry(val, 1)
			_advance_order_progress("sell_card", 1)
		ItemType.BOOSTER_PACK:
			val = snappedf(get_card_sell_value(quality, card_id) * 4.5, 0.1)
			total_boosters_sold += 1
			_record_sale_telemetry(val, 5)
			_advance_order_progress("sell_booster", 1)
		ItemType.CARD_STRIP:
			val = snappedf(1.20 * quality, 0.1)
			_record_sale_telemetry(val, 0)
		ItemType.UNCUT_SHEET:
			val = snappedf(1.80 * quality, 0.1)
			_record_sale_telemetry(val, 0)
		_:
			val = 0.40
			_record_sale_telemetry(val, 0)
	money = snappedf(money + val, 0.1)
	money_earned.emit(val, world_pos)
	play_step_complete_sfx()
	state_changed.emit()
	check_finale()
	return val


func check_finale() -> void:
	if finale_triggered:
		return
	if hall_level >= 4 and (total_cards_sold >= 400 or money >= 5000.0):
		finale_triggered = true
		play_sequence([523.25, 659.25, 783.99, 1046.5, 1318.5], 0.08, -8.0)
		finale_reached.emit()
		save_game()


func get_hand_craft_info() -> Dictionary:
	if held_count <= 0 or has_craft_table:
		return {"possible": false}
	match held_type:
		ItemType.RAW_SHEET:
			if not has_print_table:
				return {
					"possible": true,
					"tool": "brush",
					"label": "Pinsel: Karten bemalen",
					"btn_label": "Pinsel [F]",
					"next_type": ItemType.UNCUT_SHEET,
				}
		ItemType.UNCUT_SHEET:
			if not has_cut_table:
				return {
					"possible": true,
					"tool": "scissors",
					"label": "Schere: Bogen schneiden",
					"btn_label": "Schere [F]",
					"next_type": ItemType.CARD_STRIP,
				}
		ItemType.CARD_STRIP:
			if not has_punch_table:
				return {
					"possible": true,
					"tool": "scissors",
					"label": "Schere: Karten ausschneiden",
					"btn_label": "Schere [F]",
					"next_type": ItemType.FINISHED_CARD,
				}
	return {"possible": false}


func get_table_craft_info() -> Dictionary:
	if held_count <= 0:
		return {"possible": false}
	match held_type:
		ItemType.RAW_SHEET:
			return {
				"possible": true,
				"tool": "brush",
				"label": "Basteltisch: Karten bemalen",
				"next_type": ItemType.UNCUT_SHEET,
			}
		ItemType.UNCUT_SHEET:
			return {
				"possible": true,
				"tool": "scissors",
				"label": "Basteltisch: Bogen schneiden",
				"next_type": ItemType.CARD_STRIP,
			}
		ItemType.CARD_STRIP:
			return {
				"possible": true,
				"tool": "scissors",
				"label": "Basteltisch: Karten ausschneiden",
				"next_type": ItemType.FINISHED_CARD,
			}
	return {"possible": false}


func perform_hand_craft(from_table: bool = false, accuracy_quality: float = 1.0, cut_info: Dictionary = {}) -> Dictionary:
	var info := get_table_craft_info() if from_table else get_hand_craft_info()
	if not info.get("possible", false):
		return {"ok": false}
	var count := held_count
	var old_type := held_type
	var res := consume_held(old_type, count)
	if not res.ok:
		return {"ok": false}
	var next_type: ItemType = info["next_type"]
	var q: float
	if old_type == ItemType.RAW_SHEET:
		q = 1.0 if from_table else 0.78
	else:
		var base_q := float(res.quality)
		var table_bonus := 1.05 if from_table else 0.95
		q = clampf(base_q * accuracy_quality * table_bonus, 0.55, 1.25)
	var prev_cut: Dictionary = res.get("cut_info", {})
	var merged_cut := prev_cut.duplicate(true)
	for k in cut_info.keys():
		if k == "offset_x" or k == "offset_y":
			merged_cut[k] = clampf(float(merged_cut.get(k, 0.0)) + float(cut_info[k]), -0.55, 0.55)
		elif k == "skew_deg":
			merged_cut[k] = clampf(float(merged_cut.get(k, 0.0)) + float(cut_info[k]), -16.0, 16.0)
		else:
			merged_cut[k] = cut_info[k]
	var cid := int(res.get("card_id", active_card_id))
	var mult := 2 if (old_type == ItemType.UNCUT_SHEET or old_type == ItemType.CARD_STRIP) else 1
	var out_count := mini(count * mult, get_max_carry(next_type))
	add_held(next_type, out_count, q, cid, 0.0, merged_cut)
	match old_type:
		ItemType.RAW_SHEET:
			play_print_sfx()
		ItemType.UNCUT_SHEET:
			play_cut_sfx()
		ItemType.CARD_STRIP:
			play_punch_sfx()
			record_cards_printed(cid, out_count, q < 0.9)
	play_step_complete_sfx()
	return {"ok": true, "next_type": next_type, "count": out_count, "quality": q}


func get_upgrade_cost(upgrade_id: String) -> float:
	match upgrade_id:
		"buy_craft_table":
			return 12.0
		"buy_print_table":
			return snappedf(40.0 * pow(1.65, get_table_count(upgrade_id)), 1.0)
		"buy_cut_table":
			return snappedf(65.0 * pow(1.65, get_table_count(upgrade_id)), 1.0)
		"buy_punch_table":
			return snappedf(95.0 * pow(1.65, get_table_count(upgrade_id)), 1.0)
		"buy_sort_table":
			return snappedf(220.0 * pow(1.65, get_table_count(upgrade_id)), 1.0)
		"buy_grading_table":
			return snappedf(340.0 * pow(1.65, get_table_count(upgrade_id)), 1.0)
		"buy_holo_table":
			return snappedf(480.0 * pow(1.65, get_table_count(upgrade_id)), 1.0)
		"buy_booster_table":
			return snappedf(680.0 * pow(1.65, get_table_count(upgrade_id)), 1.0)
		"buy_jumbo_roll":
			return snappedf(580.0 * pow(1.65, get_table_count(upgrade_id)), 1.0)
		"buy_offset_press":
			return snappedf(1150.0 * pow(1.65, get_table_count(upgrade_id)), 1.0)
		"buy_hydraulic_punch":
			return snappedf(1650.0 * pow(1.65, get_table_count(upgrade_id)), 1.0)
		"buy_basket":
			return snappedf(35.0 * pow(1.18, get_table_count(upgrade_id)), 5.0)
		"buy_splitter", "buy_merger":
			return snappedf(65.0 * pow(1.25, get_table_count(upgrade_id)), 5.0)
		"buy_generator":
			return snappedf(140.0 * pow(1.85, maxi(0, get_table_count("buy_generator") - 1)), 5.0)
		"buy_power_line":
			return POWER_CABLE_COST
		"buy_conveyor":
			return CONVEYOR_TILE_COST
		"power_capacity":
			return snappedf(90.0 * pow(1.85, power_capacity_level), 5.0)
		"power_efficiency":
			return snappedf(150.0 * pow(2.0, power_efficiency_level), 5.0)
		"expand_hall":
			match hall_level:
				1: return 200.0
				2: return 650.0
				3: return 1800.0
			return 9999.0
		"carry_tier":
			return snappedf(24.0 * pow(2.3, carry_tier - 1), 1.0)
		"card_value":
			return snappedf(32.0 * pow(2.2, card_value_level - 1), 1.0)
		"print_speed":
			return snappedf(95.0 * pow(2.1, print_speed_level - 1), 1.0)
		"conveyor_speed":
			return snappedf(110.0 * pow(2.1, conveyor_speed_level - 1), 1.0)
		"jam_reduction":
			return snappedf(120.0 * pow(2.0, jam_reduction_level), 1.0)
		"sheet_size":
			match sheet_size_level:
				1: return 350.0
				2: return 1100.0
				3: return 3200.0
			return 3200.0
		"marketing":
			return snappedf(160.0 * pow(2.2, marketing_level), 1.0)
		"unlock_rare":
			return 220.0
		"unlock_legendary":
			return 600.0
		"unlock_mythic":
			return 1600.0
		"miscut_collector":
			return 200.0
		"vacuum_collector":
			return 260.0
		"booster_foil":
			return 1150.0
		"perk_start_cash":
			return 1.0 + float(perk_start_cash)
		"perk_value_mult":
			return 1.0 + float(perk_value_mult)
		"perk_auto_speed":
			return 1.0 + float(perk_auto_speed)
	return 9999.0


func is_upgrade_unlocked(upgrade_id: String) -> bool:
	match upgrade_id:
		"print_speed", "sheet_size":
			return has_print_table
		"buy_jumbo_roll":
			return false
		"buy_offset_press":
			return has_print_table and sheet_size_level >= 2
		"buy_hydraulic_punch":
			return has_punch_table
		"jam_reduction":
			return has_print_table or has_cut_table or has_punch_table
		"miscut_collector":
			return has_cut_table
		"booster_foil":
			return has_booster_table
		"buy_grading_table":
			return has_punch_table or has_craft_table
		"vacuum_collector":
			return has_print_table or has_cut_table or has_punch_table
		"buy_conveyor", "conveyor_speed", "buy_splitter", "buy_merger":
			return has_print_table or has_craft_table
		"buy_generator", "buy_power_line", "power_capacity", "power_efficiency":
			return has_print_table or has_cut_table or has_punch_table or has_craft_table
		"unlock_legendary":
			return unlock_rare
		"unlock_mythic":
			return unlock_legendary
	return true


func get_upgrade_requirement_text(upgrade_id: String) -> String:
	match upgrade_id:
		"print_speed", "sheet_size", "buy_jumbo_roll":
			return "Benötigt Drucktisch"
		"buy_offset_press":
			return "Benötigt 3x3 Druckbogen"
		"buy_hydraulic_punch":
			return "Benötigt Stanz-Station"
		"jam_reduction":
			return "Benötigt Druck-/Schneide-/Stanz-Tisch"
		"miscut_collector":
			return "Benötigt Schneidetisch"
		"booster_foil":
			return "Benötigt Booster-Tisch"
		"vacuum_collector":
			return "Benötigt ersten Tisch"
		"conveyor_speed", "buy_splitter", "buy_merger":
			return "Benötigt Druck- o. Basteltisch"
		"buy_generator", "buy_power_line", "power_capacity", "power_efficiency":
			return "Benötigt ersten Tisch"
		"unlock_legendary":
			return "Benötigt Rare-Karten"
		"unlock_mythic":
			return "Benötigt Legendary"
	return "Benötigt Tisch"


func get_upgrade_level_info(upgrade_id: String) -> Vector2i:
	match upgrade_id:
		"expand_hall":
			return Vector2i(hall_level - 1, 3)
		"carry_tier":
			return Vector2i(carry_tier - 1, 3)
		"card_value":
			return Vector2i(card_value_level - 1, 5)
		"print_speed":
			return Vector2i(print_speed_level - 1, 3)
		"conveyor_speed":
			return Vector2i(conveyor_speed_level - 1, 2)
		"power_capacity":
			return Vector2i(power_capacity_level, 6)
		"power_efficiency":
			return Vector2i(power_efficiency_level, 5)
		"jam_reduction":
			return Vector2i(jam_reduction_level, 3)
		"sheet_size":
			return Vector2i(sheet_size_level - 1, 3)
		"marketing":
			return Vector2i(marketing_level, 3)
		"unlock_rare":
			return Vector2i(1 if unlock_rare else 0, 1)
		"unlock_legendary":
			return Vector2i(1 if unlock_legendary else 0, 1)
		"unlock_mythic":
			return Vector2i(1 if unlock_mythic else 0, 1)
		"miscut_collector":
			return Vector2i(1 if miscut_collector else 0, 1)
		"vacuum_collector":
			return Vector2i(1 if vacuum_collector else 0, 1)
		"booster_foil":
			return Vector2i(1 if booster_foil else 0, 1)
	return Vector2i(0, 1)


func has_upgrade_purchased(upgrade_id: String) -> bool:
	return get_upgrade_level_info(upgrade_id).x >= 1


func can_buy_upgrade(upgrade_id: String) -> bool:
	if not is_upgrade_unlocked(upgrade_id):
		return false
	if is_upgrade_maxed(upgrade_id):
		return false
	if upgrade_id.begins_with("perk_"):
		return edition_stars >= int(get_upgrade_cost(upgrade_id))
	return money >= get_upgrade_cost(upgrade_id)


func is_upgrade_maxed(upgrade_id: String) -> bool:
	if MAX_TABLE_COUNTS.has(upgrade_id):
		return get_table_count(upgrade_id) >= int(MAX_TABLE_COUNTS[upgrade_id])
	match upgrade_id:
		"expand_hall":
			return hall_level >= 4
		"buy_conveyor":
			return conveyor_count >= get_max_conveyors()
		"buy_power_line":
			return false
		"power_capacity":
			return power_capacity_level >= 6
		"power_efficiency":
			return power_efficiency_level >= 5
		"carry_tier":
			return carry_tier >= 4
		"card_value":
			return card_value_level >= 6
		"print_speed":
			return print_speed_level >= 4
		"conveyor_speed":
			return conveyor_speed_level >= 3
		"jam_reduction":
			return jam_reduction_level >= 3
		"sheet_size":
			return sheet_size_level >= 4
		"marketing":
			return marketing_level >= 3
		"unlock_rare":
			return unlock_rare
		"unlock_legendary":
			return unlock_legendary
		"unlock_mythic":
			return unlock_mythic
		"miscut_collector":
			return miscut_collector
		"vacuum_collector":
			return vacuum_collector
		"booster_foil":
			return booster_foil
		"perk_start_cash":
			return perk_start_cash >= 5
		"perk_value_mult":
			return perk_value_mult >= 5
		"perk_auto_speed":
			return perk_auto_speed >= 5
	return true


func buy_upgrade(upgrade_id: String) -> bool:
	if not can_buy_upgrade(upgrade_id):
		return false
	if upgrade_id == "buy_conveyor" or upgrade_id == "buy_power_line":
		upgrade_purchased.emit(upgrade_id)
		return true
	var cost := get_upgrade_cost(upgrade_id)
	if upgrade_id.begins_with("perk_"):
		edition_stars -= int(cost)
	else:
		money = snappedf(money - cost, 0.1)
	match upgrade_id:
		"buy_craft_table":
			has_craft_table = true
			table_counts[upgrade_id] = get_table_count(upgrade_id) + 1
		"buy_print_table":
			has_print_table = true
			table_counts[upgrade_id] = get_table_count(upgrade_id) + 1
		"buy_cut_table":
			has_cut_table = true
			table_counts[upgrade_id] = get_table_count(upgrade_id) + 1
		"buy_punch_table":
			has_punch_table = true
			table_counts[upgrade_id] = get_table_count(upgrade_id) + 1
		"buy_sort_table":
			has_sort_table = true
			table_counts[upgrade_id] = get_table_count(upgrade_id) + 1
		"buy_grading_table":
			has_grading_table = true
			table_counts[upgrade_id] = get_table_count(upgrade_id) + 1
		"buy_holo_table":
			has_holo_table = true
			table_counts[upgrade_id] = get_table_count(upgrade_id) + 1
		"buy_booster_table":
			has_booster_table = true
			table_counts[upgrade_id] = get_table_count(upgrade_id) + 1
		"buy_jumbo_roll":
			has_jumbo_roll = true
			table_counts[upgrade_id] = get_table_count(upgrade_id) + 1
		"buy_offset_press":
			has_offset_press = true
			table_counts[upgrade_id] = get_table_count(upgrade_id) + 1
		"buy_hydraulic_punch":
			has_hydraulic_punch = true
			table_counts[upgrade_id] = get_table_count(upgrade_id) + 1
		"buy_basket":
			table_counts[upgrade_id] = get_table_count(upgrade_id) + 1
		"buy_splitter", "buy_merger":
			table_counts[upgrade_id] = get_table_count(upgrade_id) + 1
		"expand_hall":
			hall_level = mini(4, hall_level + 1)
			hall_expanded.emit(hall_level)
			action_feedback.emit("HALLE VERGRÖSSERT: %s!" % HALL_NAMES.get(hall_level, "Halle"), Color(0.35, 0.95, 1.0), true)
			check_finale()
		"buy_conveyor":
			conveyor_count += 1
		"carry_tier":
			carry_tier += 1
		"card_value":
			card_value_level += 1
		"print_speed":
			print_speed_level += 1
		"conveyor_speed":
			conveyor_speed_level += 1
		"power_capacity":
			power_capacity_level += 1
			action_feedback.emit("STROMNETZ ERWEITERT: %d kW Gesamtkapazität!" % get_power_capacity_kw(), Color(0.35, 0.90, 1.0), true)
		"power_efficiency":
			power_efficiency_level += 1
			action_feedback.emit("STARKSTROM-SYNERGIE: %.0f%% Worker+Strom Tempo!" % (get_power_synergy_mult() * 145.0), Color(0.35, 0.90, 1.0), true)
		"jam_reduction":
			jam_reduction_level += 1
		"sheet_size":
			sheet_size_level = mini(4, sheet_size_level + 1)
			_rebuild_all_design_sheets()
			action_feedback.emit("DRUCKBOGEN VERGRÖSSERT: %s (%d Karten/Bogen)!" % [get_sheet_size_label(), get_cards_per_sheet()], Color(0.35, 0.95, 1.0), true)
		"marketing":
			marketing_level += 1
		"unlock_rare":
			unlock_rare = true
		"unlock_legendary":
			unlock_legendary = true
		"unlock_mythic":
			unlock_mythic = true
		"miscut_collector":
			miscut_collector = true
		"vacuum_collector":
			vacuum_collector = true
		"booster_foil":
			booster_foil = true
		"perk_start_cash":
			perk_start_cash += 1
		"perk_value_mult":
			perk_value_mult += 1
		"perk_auto_speed":
			perk_auto_speed += 1
	upgrade_purchased.emit(upgrade_id)
	state_changed.emit()
	play_cash_sfx()
	save_game()
	return true


func get_table_sell_value(upgrade_id: String) -> float:
	var c := maxi(0, get_table_count(upgrade_id) - 1)
	var base := 12.0
	match upgrade_id:
		"buy_craft_table": base = 12.0
		"buy_print_table": base = 40.0
		"buy_cut_table": base = 65.0
		"buy_punch_table": base = 95.0
		"buy_sort_table": base = 220.0
		"buy_grading_table": base = 340.0
		"buy_holo_table": base = 480.0
		"buy_booster_table": base = 680.0
		"buy_jumbo_roll": base = 580.0
		"buy_offset_press": base = 1150.0
		"buy_hydraulic_punch": base = 1650.0
		"buy_basket":
			return snappedf(35.0 * pow(1.18, c) * 0.75, 0.5)
		"buy_splitter", "buy_merger":
			return snappedf(65.0 * pow(1.25, c) * 0.75, 0.5)
		"buy_generator":
			return snappedf(140.0 * pow(1.85, maxi(0, c - 1)) * 0.75, 0.5)
	return snappedf(base * pow(1.65, c) * 0.75, 0.5)


func sell_table(upgrade_id: String) -> float:
	var cnt := get_table_count(upgrade_id)
	if cnt <= 0:
		return 0.0
	var refund := get_table_sell_value(upgrade_id)
	table_counts[upgrade_id] = cnt - 1
	var rem := cnt - 1
	match upgrade_id:
		"buy_craft_table": has_craft_table = rem > 0
		"buy_print_table": has_print_table = rem > 0
		"buy_cut_table": has_cut_table = rem > 0
		"buy_punch_table": has_punch_table = rem > 0
		"buy_sort_table": has_sort_table = rem > 0
		"buy_grading_table": has_grading_table = rem > 0
		"buy_holo_table": has_holo_table = rem > 0
		"buy_booster_table": has_booster_table = rem > 0
		"buy_jumbo_roll": has_jumbo_roll = rem > 0
		"buy_offset_press": has_offset_press = rem > 0
		"buy_hydraulic_punch": has_hydraulic_punch = rem > 0
		"buy_basket": pass
		"buy_splitter": pass
		"buy_merger": pass
		_: return 0.0
	money = snappedf(money + refund, 0.1)
	table_sold.emit(upgrade_id)
	state_changed.emit()
	play_cash_sfx()
	save_game()
	return refund


func cancel_table_purchase(upgrade_id: String) -> float:
	var cnt := get_table_count(upgrade_id)
	if cnt <= 0:
		return 0.0
	table_counts[upgrade_id] = cnt - 1
	var rem := cnt - 1
	match upgrade_id:
		"buy_craft_table": has_craft_table = rem > 0
		"buy_print_table": has_print_table = rem > 0
		"buy_cut_table": has_cut_table = rem > 0
		"buy_punch_table": has_punch_table = rem > 0
		"buy_sort_table": has_sort_table = rem > 0
		"buy_grading_table": has_grading_table = rem > 0
		"buy_holo_table": has_holo_table = rem > 0
		"buy_booster_table": has_booster_table = rem > 0
		"buy_jumbo_roll": has_jumbo_roll = rem > 0
		"buy_offset_press": has_offset_press = rem > 0
		"buy_hydraulic_punch": has_hydraulic_punch = rem > 0
		"buy_basket", "buy_splitter", "buy_merger": pass
		_: return 0.0
	var refund := get_upgrade_cost(upgrade_id)
	money = snappedf(money + refund, 0.1)
	state_changed.emit()
	save_game()
	return refund


func add_hype(delta_hype: float) -> void:
	hype_level = snappedf(minf(8.0, hype_level + delta_hype), 0.01)
	state_changed.emit()


func record_holo_stamped(count: int = 1) -> void:
	total_holos_stamped += count
	_advance_order_progress("holo", count)


func record_card_sorted(count: int = 1) -> void:
	_advance_order_progress("sort_qc", count)


func record_card_graded(count: int = 1) -> void:
	_advance_order_progress("grade", count)


func _spawn_next_order() -> void:
	var idx := completed_orders
	var curated := [
		{"title": "Lokal-Turnier", "type": "sell_card", "target": 8, "reward_money": 25.0, "reward_hype": 0.15},
		{"title": "Erster Druck-Run", "type": "print", "target": 16, "reward_money": 40.0, "reward_hype": 0.15},
		{"title": "Karten-Designer", "type": "design", "target": 3, "reward_money": 55.0, "reward_hype": 0.20},
		{"title": "Fehldruck-Auktion", "type": "misprint", "target": 4, "reward_money": 95.0, "reward_hype": 0.25},
		{"title": "Qualitäts-Check", "type": "sort_qc", "target": 10, "reward_money": 135.0, "reward_hype": 0.25},
		{"title": "PSA-Sammler", "type": "grade", "target": 4, "reward_money": 180.0, "reward_hype": 0.30},
		{"title": "Holo-Premiere", "type": "holo", "target": 8, "reward_money": 240.0, "reward_hype": 0.35},
		{"title": "Booster-Drop", "type": "sell_booster", "target": 3, "reward_money": 320.0, "reward_hype": 0.40},
		{"title": "Rare-Jäger", "type": "sell_rare", "target": 10, "reward_money": 400.0, "reward_hype": 0.40},
		{"title": "Groß-Turnier", "type": "sell_booster", "target": 12, "reward_money": 600.0, "reward_hype": 0.50},
	]
	if idx < curated.size():
		current_order = curated[idx].duplicate()
		current_order["progress"] = 0
	else:
		var scale := idx - curated.size() + 1
		var types := ["sell_card", "sell_booster", "holo", "sell_rare"]
		var t: String = types[idx % types.size()]
		var tgt := 25 * scale if t == "sell_card" else (8 + scale * 4)
		current_order = {
			"title": "Großauftrag #%d" % (idx + 1),
			"type": t,
			"target": tgt,
			"progress": 0,
			"reward_money": snappedf(350.0 * pow(1.35, scale - 1), 5.0),
			"reward_hype": 0.25,
		}


func _advance_order_progress(o_type: String, amount: int) -> void:
	if current_order.is_empty() or str(current_order.get("type", "")) != o_type:
		return
	current_order["progress"] = int(current_order.get("progress", 0)) + amount
	if int(current_order["progress"]) >= int(current_order["target"]):
		var r_money := float(current_order.get("reward_money", 25.0))
		var r_hype := float(current_order.get("reward_hype", 0.15))
		var title := str(current_order.get("title", "Auftrag"))
		money = snappedf(money + r_money, 0.1)
		add_hype(r_hype)
		completed_orders += 1
		play_success_sfx()
		action_feedback.emit("AUFTRAG ERFÜLLT: %s (+%.0f € | +%.0f%% Hype)" % [title, r_money, r_hype * 100.0], Color(1.0, 0.85, 0.25), true)
		_spawn_next_order()
	state_changed.emit()


func get_order_summary() -> String:
	if current_order.is_empty():
		return ""
	var t := str(current_order.get("type", ""))
	var verb := "Karten verkaufen"
	match t:
		"print": verb = "Karten drucken"
		"design": verb = "Neue Motive erstellen"
		"sell_booster": verb = "Booster verkaufen"
		"sell_rare": verb = "Rare+ Karten verkaufen"
		"misprint": verb = "Fehldrucke erzeugen"
		"sort_qc": verb = "Karten am QC-Tisch prüfen"
		"grade": verb = "Karten graden (Acryl-Slab)"
		"holo": verb = "Karten holo-veredeln"
	return "Auftrag: %s (%d/%d %s) -> +%.0f €" % [
		str(current_order.get("title", "")),
		mini(int(current_order.get("progress", 0)), int(current_order.get("target", 1))),
		int(current_order.get("target", 1)),
		verb,
		float(current_order.get("reward_money", 0.0)),
	]


func can_prestige() -> bool:
	return total_cards_sold >= 120 or money >= 1500.0


func get_prestige_stars_preview() -> int:
	if not can_prestige():
		return 0
	var score := float(total_cards_sold) * 0.04 + money * 0.006 + float(card_designs.size()) * 0.5
	return maxi(1, int(floor(score)))


func perform_prestige() -> void:
	var stars := get_prestige_stars_preview()
	if stars <= 0:
		return
	edition_stars += stars
	edition_number += 1
	money = float(perk_start_cash) * 35.0
	total_cards_sold = 0
	total_boosters_sold = 0
	total_packs_opened = 0
	total_holos_stamped = 0
	total_misprints_made = 0
	total_jackpots = 0
	total_truck_runs = 0
	total_jumbo_rolls_finished = 0
	jumbo_roll_remaining = get_jumbo_roll_capacity(0)
	dock_booster_queue.clear()
	truck_timer = 0.0
	truck_phase = "idle"
	truck_phase_timer = 0.0
	hype_level = 1.0 + float(edition_number - 1) * 0.25
	held_type = ItemType.NONE
	held_count = 0
	held_card_ids.clear()
	held_qualities.clear()
	held_cut_infos.clear()
	held_booster_values.clear()
	held_card_slots.clear()
	held_pack_cards.clear()
	carry_tier = 1
	card_value_level = 1
	print_speed_level = 1
	conveyor_speed_level = 1
	power_capacity_level = 0
	power_efficiency_level = 0
	power_used_kw = 0
	jam_reduction_level = 0
	sheet_size_level = 1
	marketing_level = 0
	has_craft_table = false
	has_print_table = false
	has_cut_table = false
	has_punch_table = false
	has_sort_table = false
	has_grading_table = false
	has_holo_table = false
	has_booster_table = false
	for k in table_counts.keys():
		table_counts[k] = 1 if k == "buy_generator" else 0
	hall_level = 1
	playtime_seconds = 0.0
	finale_triggered = false
	overdrive_timer = 0.0
	overdrive_cooldown = 0.0
	market_event_id = ""
	market_event_timer = 0.0
	hired_interns.clear()
	intern_candidates.clear()
	_next_intern_id = 1
	ensure_intern_candidates()
	has_jumbo_roll = true
	has_offset_press = false
	has_hydraulic_punch = false
	miscut_collector = false
	vacuum_collector = false
	unlock_rare = false
	unlock_legendary = false
	unlock_mythic = false
	booster_foil = false
	conveyor_count = 0
	completed_orders = 0
	_spawn_next_order()
	prestige_triggered.emit()
	state_changed.emit()
	play_success_sfx()
	save_game()
	action_feedback.emit("EDITION #%d GESTARTET! (+%d Edition-Sterne)" % [edition_number, stars], Color(1.0, 0.78, 0.22), true)


func get_conveyor_tiles_between(src: Node3D, dst: Node3D) -> int:
	if src == null or dst == null:
		return 1
	var p0 := Vector2(src.global_position.x, src.global_position.z)
	var p1 := Vector2(dst.global_position.x, dst.global_position.z)
	return maxi(1, int(ceilf(p0.distance_to(p1))))


func get_conveyor_cost_between(src: Node3D, dst: Node3D) -> float:
	return float(get_conveyor_tiles_between(src, dst)) * CONVEYOR_TILE_COST


func get_conveyor_tiles_for_path(pts: Array[Vector3]) -> int:
	if pts.size() < 2:
		return 1
	var total_len := 0.0
	for i in range(pts.size() - 1):
		var a := Vector2(pts[i].x, pts[i].z)
		var b := Vector2(pts[i + 1].x, pts[i + 1].z)
		total_len += a.distance_to(b)
	return maxi(1, int(ceilf(total_len)))


func get_conveyor_cost_for_path(pts: Array[Vector3]) -> float:
	return float(get_conveyor_tiles_for_path(pts)) * CONVEYOR_TILE_COST


func charge_conveyor(cost: float) -> bool:
	if conveyor_count >= get_max_conveyors() or money < cost:
		return false
	money = snappedf(money - cost, 0.1)
	conveyor_count += 1
	state_changed.emit()
	play_cash_sfx()
	save_game()
	return true


func refund_conveyor(refund_amount: float = -1.0) -> void:
	if conveyor_count <= 0:
		return
	conveyor_count -= 1
	var amt := refund_amount if refund_amount >= 0.0 else CONVEYOR_TILE_COST * 2.0
	money = snappedf(money + amt, 0.1)
	state_changed.emit()


func _init_sfx_pool() -> void:
	if AudioServer.get_bus_index("SFX") == -1:
		AudioServer.add_bus()
		var idx := AudioServer.get_bus_count() - 1
		AudioServer.set_bus_name(idx, "SFX")
		AudioServer.set_bus_send(idx, "Master")
	for i in range(8):
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_sfx_players.append(p)
	_apply_audio_settings()


func _apply_audio_settings() -> void:
	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_mute(master_idx, master_volume <= 0.001)
		AudioServer.set_bus_volume_db(master_idx, -80.0 if master_volume <= 0.001 else linear_to_db(master_volume))
	var sfx_idx := AudioServer.get_bus_index("SFX")
	if sfx_idx >= 0:
		AudioServer.set_bus_mute(sfx_idx, sfx_volume <= 0.001)
		AudioServer.set_bus_volume_db(sfx_idx, -80.0 if sfx_volume <= 0.001 else linear_to_db(sfx_volume))


func set_master_volume(v: float) -> void:
	master_volume = clampf(v, 0.0, 1.0)
	_apply_audio_settings()
	save_settings()


func set_sfx_volume(v: float) -> void:
	sfx_volume = clampf(v, 0.0, 1.0)
	_apply_audio_settings()
	save_settings()


func set_mouse_sensitivity(v: float) -> void:
	mouse_sensitivity = clampf(v, 0.0004, 0.006)
	save_settings()
	settings_changed.emit()


func set_touch_sensitivity(v: float) -> void:
	touch_sensitivity = clampf(v, 0.0015, 0.012)
	save_settings()
	settings_changed.emit()


func set_invert_y(v: bool) -> void:
	invert_y = v
	save_settings()
	settings_changed.emit()


func set_control_mode(mode_id: String) -> void:
	if mode_id in ["auto", "mouse_kb", "touch"]:
		control_mode = mode_id
		save_settings()
		settings_changed.emit()


func set_resolution_preset(preset: String) -> void:
	resolution_preset = preset
	apply_display_settings()
	save_settings()
	settings_changed.emit()


func set_render_scale_mode(mode_id: String) -> void:
	render_scale_mode = mode_id
	apply_display_settings()
	save_settings()
	settings_changed.emit()


func set_ui_scale_mode(mode_id: String) -> void:
	ui_scale_mode = mode_id
	apply_display_settings()
	save_settings()
	settings_changed.emit()


func set_msaa_mode(mode_id: String) -> void:
	msaa_mode = mode_id
	apply_display_settings()
	save_settings()
	settings_changed.emit()


func reset_hardware_auto() -> void:
	_hw_profile_cache.clear()
	control_mode = "auto"
	resolution_preset = "auto"
	render_scale_mode = "auto"
	ui_scale_mode = "auto"
	msaa_mode = "auto"
	apply_display_settings()
	save_settings()
	settings_changed.emit()


func detect_hardware_profile(force_refresh: bool = false) -> Dictionary:
	if not force_refresh and not _hw_profile_cache.is_empty():
		return _hw_profile_cache

	var os_name := OS.get_name()
	var is_web := OS.has_feature("web")
	var is_headless := DisplayServer.get_name() == "headless"
	var cpu_cores := maxi(1, OS.get_processor_count())
	var has_touch := DisplayServer.is_touchscreen_available()
	var screen_size := Vector2i(1280, 720)
	if not is_headless:
		screen_size = DisplayServer.screen_get_size()
	var vp_size := Vector2i(1280, 720)
	if get_viewport() != null:
		var vr := get_viewport().get_visible_rect().size
		if vr.x > 0.0 and vr.y > 0.0:
			vp_size = Vector2i(int(vr.x), int(vr.y))
	var dpr := 1.0
	if not is_headless:
		dpr = maxf(1.0, DisplayServer.screen_get_scale())

	var is_mobile_hw := os_name in ["Android", "iOS"] or OS.has_feature("mobile")
	if is_web and Engine.has_singleton("JavaScriptBridge"):
		var raw_info = JavaScriptBridge.eval("""(function(){
			try {
				var coarse = window.matchMedia && window.matchMedia('(pointer: coarse)').matches;
				var hover = window.matchMedia && window.matchMedia('(hover: hover)').matches;
				var uaMob = /Android|iPhone|iPad|iPod|Mobile/i.test(navigator.userAgent || '');
				var cores = navigator.hardwareConcurrency || 0;
				var dpr = window.devicePixelRatio || 1;
				var sw = (window.screen && window.screen.width) ? window.screen.width : window.innerWidth;
				var sh = (window.screen && window.screen.height) ? window.screen.height : window.innerHeight;
				var iw = window.innerWidth || sw;
				var ih = window.innerHeight || sh;
				var touchPts = navigator.maxTouchPoints || 0;
				return JSON.stringify({
					coarse: !!coarse,
					hover: !!hover,
					uaMob: !!uaMob,
					cores: cores,
					dpr: dpr,
					sw: sw,
					sh: sh,
					iw: iw,
					ih: ih,
					touchPts: touchPts
				});
			} catch(e) { return ''; }
		})()""")
		if typeof(raw_info) == TYPE_STRING and not raw_info.is_empty():
			var parsed = JSON.parse_string(raw_info)
			if typeof(parsed) == TYPE_DICTIONARY:
				if int(parsed.get("cores", 0)) > 0:
					cpu_cores = int(parsed["cores"])
				dpr = maxf(1.0, float(parsed.get("dpr", dpr)))
				var sw := int(parsed.get("sw", screen_size.x))
				var sh := int(parsed.get("sh", screen_size.y))
				if sw > 0 and sh > 0:
					screen_size = Vector2i(sw, sh)
				var iw := int(parsed.get("iw", vp_size.x))
				var ih := int(parsed.get("ih", vp_size.y))
				if iw > 0 and ih > 0:
					vp_size = Vector2i(iw, ih)
				var coarse: bool = bool(parsed.get("coarse", false))
				var hover: bool = bool(parsed.get("hover", true))
				var ua_mob: bool = bool(parsed.get("uaMob", false))
				var touch_pts: int = int(parsed.get("touchPts", 0))
				has_touch = has_touch or coarse or touch_pts > 0
				is_mobile_hw = ua_mob or (coarse and not hover)

	var recommended_control := "touch" if is_mobile_hw else "mouse_kb"
	var tier := "medium"
	if is_mobile_hw or cpu_cores <= 4:
		tier = "low"
	elif cpu_cores >= 8 and screen_size.x >= 1920:
		tier = "high"

	var rec_render_scale := 0.75 if tier == "low" else 1.0
	var rec_msaa := Viewport.MSAA_DISABLED if tier == "low" else (Viewport.MSAA_4X if tier == "high" else Viewport.MSAA_2X)
	var rec_ui_scale := 1.15 if (vp_size.x > 0 and vp_size.x < 900) else 1.0

	var rec_win_size := Vector2i(1280, 720)
	if screen_size.x >= 1920 and screen_size.y >= 1080:
		rec_win_size = Vector2i(1600, 900)

	var plat_label := ("Web Mobil" if is_mobile_hw else "Web Desktop") if is_web else ("Mobil" if is_mobile_hw else "Desktop")
	var ctrl_label := "Touch" if recommended_control == "touch" else "Maus+Tastatur"
	var summary := "%s // %d Kerne // %dx%d // DPR %.1f // %s" % [
		plat_label, cpu_cores, vp_size.x, vp_size.y, dpr, ctrl_label
	]

	_hw_profile_cache = {
		"platform": os_name,
		"is_web": is_web,
		"is_mobile_hardware": is_mobile_hw,
		"has_touch": has_touch,
		"cpu_cores": cpu_cores,
		"screen_size": screen_size,
		"viewport_size": vp_size,
		"dpr": dpr,
		"tier": tier,
		"recommended_control_mode": recommended_control,
		"recommended_render_scale": rec_render_scale,
		"recommended_msaa": rec_msaa,
		"recommended_ui_scale": rec_ui_scale,
		"recommended_window_size": rec_win_size,
		"summary_text": summary,
	}
	return _hw_profile_cache


func is_touch_controls() -> bool:
	if control_mode == "touch":
		return true
	if control_mode == "mouse_kb":
		return false
	var hw := detect_hardware_profile()
	return str(hw.get("recommended_control_mode", "mouse_kb")) == "touch"


func get_effective_render_scale() -> float:
	if render_scale_mode == "auto":
		return float(detect_hardware_profile().get("recommended_render_scale", 1.0))
	return clampf(float(render_scale_mode), 0.5, 1.5)


func get_effective_ui_scale() -> float:
	if ui_scale_mode == "auto":
		return float(detect_hardware_profile().get("recommended_ui_scale", 1.0))
	return clampf(float(ui_scale_mode), 0.75, 1.5)


func get_effective_msaa() -> int:
	match msaa_mode:
		"off": return Viewport.MSAA_DISABLED
		"2x": return Viewport.MSAA_2X
		"4x": return Viewport.MSAA_4X
		_: return int(detect_hardware_profile().get("recommended_msaa", Viewport.MSAA_2X))


func apply_display_settings() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var hw := detect_hardware_profile(true)
	var vp := get_viewport()
	if vp != null:
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		vp.scaling_3d_scale = get_effective_render_scale()
		vp.msaa_3d = get_effective_msaa()

	var win := get_window()
	if win != null:
		win.content_scale_factor = get_effective_ui_scale()

	var is_web: bool = bool(hw.get("is_web", false))
	var is_mobile_native := OS.get_name() in ["Android", "iOS"]
	if is_web:
		if resolution_preset == "fullscreen":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		elif resolution_preset == "windowed":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	elif not is_mobile_native:
		match resolution_preset:
			"fullscreen":
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
			"borderless":
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
				DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
				var s_size: Vector2i = hw.get("screen_size", Vector2i(1280, 720))
				DisplayServer.window_set_size(s_size)
				DisplayServer.window_set_position(Vector2i.ZERO)
			"1280x720", "1600x900", "1920x1080", "2560x1440":
				var parts := resolution_preset.split("x")
				var target_sz := Vector2i(int(parts[0]), int(parts[1]))
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
				DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
				DisplayServer.window_set_size(target_sz)
				var scr: Vector2i = hw.get("screen_size", Vector2i(1280, 720))
				DisplayServer.window_set_position(Vector2i(maxi(0, (scr.x - target_sz.x) / 2), maxi(0, (scr.y - target_sz.y) / 2)))
			_:
				# "auto": pick comfortable desktop window without exceeding screen
				var rec_sz: Vector2i = hw.get("recommended_window_size", Vector2i(1280, 720))
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
				DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
				DisplayServer.window_set_size(rec_sz)
				var scr2: Vector2i = hw.get("screen_size", Vector2i(1280, 720))
				DisplayServer.window_set_position(Vector2i(maxi(0, (scr2.x - rec_sz.x) / 2), maxi(0, (scr2.y - rec_sz.y) / 2)))


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master_volume", master_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("controls", "mouse_sensitivity", mouse_sensitivity)
	cfg.set_value("controls", "touch_sensitivity", touch_sensitivity)
	cfg.set_value("controls", "invert_y", invert_y)
	cfg.set_value("controls", "control_mode", control_mode)
	cfg.set_value("display", "resolution_preset", resolution_preset)
	cfg.set_value("display", "render_scale_mode", render_scale_mode)
	cfg.set_value("display", "ui_scale_mode", ui_scale_mode)
	cfg.set_value("display", "msaa_mode", msaa_mode)
	cfg.save(SETTINGS_PATH)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		master_volume = clampf(float(cfg.get_value("audio", "master_volume", 0.85)), 0.0, 1.0)
		sfx_volume = clampf(float(cfg.get_value("audio", "sfx_volume", 0.90)), 0.0, 1.0)
		var loaded_ms := float(cfg.get_value("controls", "mouse_sensitivity", DEFAULT_MOUSE_SENSITIVITY))
		# Migrate buggy 0.2..2.5 values saved by earlier main_menu slider
		if loaded_ms > 0.05:
			loaded_ms = DEFAULT_MOUSE_SENSITIVITY
		mouse_sensitivity = clampf(loaded_ms, 0.0004, 0.006)
		touch_sensitivity = clampf(float(cfg.get_value("controls", "touch_sensitivity", DEFAULT_TOUCH_SENSITIVITY)), 0.0015, 0.012)
		invert_y = bool(cfg.get_value("controls", "invert_y", false))
		control_mode = str(cfg.get_value("controls", "control_mode", "auto"))
		resolution_preset = str(cfg.get_value("display", "resolution_preset", "auto"))
		render_scale_mode = str(cfg.get_value("display", "render_scale_mode", "auto"))
		ui_scale_mode = str(cfg.get_value("display", "ui_scale_mode", "auto"))
		msaa_mode = str(cfg.get_value("display", "msaa_mode", "auto"))
	_apply_audio_settings()
	call_deferred("apply_display_settings")


func play_tone(freq: float, duration: float = 0.08, volume_db: float = -14.0, slide_to: float = -1.0, harmonic: float = 0.25) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var sample_rate := 22050
	var num_samples := int(sample_rate * duration)
	if num_samples <= 0:
		return
	var data := PackedByteArray()
	data.resize(num_samples * 2)
	var phase := 0.0
	for i in range(num_samples):
		var t := float(i) / float(num_samples)
		var f := freq if slide_to < 0.0 else lerpf(freq, slide_to, t)
		phase += TAU * f / float(sample_rate)
		var attack := minf(1.0, t / 0.06)
		var env := attack * (1.0 - t)
		var sample := (sin(phase) + harmonic * sin(phase * 2.0)) * env * 0.45
		var s16 := int(clampf(sample, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, s16)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.data = data
	var p := _sfx_players[_sfx_index]
	_sfx_index = (_sfx_index + 1) % _sfx_players.size()
	p.stream = wav
	p.volume_db = volume_db
	p.play()


func play_sequence(freqs: Array, step_dur: float = 0.075, volume_db: float = -12.0) -> void:
	if DisplayServer.get_name() == "headless" or freqs.is_empty():
		return
	var sample_rate := 22050
	var step_samples := int(sample_rate * step_dur)
	var tail_samples := int(sample_rate * 0.09)
	var total_samples := step_samples * freqs.size() + tail_samples
	var data := PackedByteArray()
	data.resize(total_samples * 2)
	var phase := 0.0
	for i in range(total_samples):
		var note_idx := mini(int(i / maxi(1, step_samples)), freqs.size() - 1)
		var local_i := i - note_idx * step_samples
		var local_len := step_samples if note_idx < freqs.size() - 1 else (step_samples + tail_samples)
		var t := clampf(float(local_i) / float(maxi(1, local_len)), 0.0, 1.0)
		var f := float(freqs[note_idx])
		phase += TAU * f / float(sample_rate)
		var attack := minf(1.0, t / 0.08)
		var env := attack * (1.0 - t * 0.85)
		var sample := (sin(phase) + 0.3 * sin(phase * 2.0)) * env * 0.42
		var s16 := int(clampf(sample, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, s16)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.data = data
	var p := _sfx_players[_sfx_index]
	_sfx_index = (_sfx_index + 1) % _sfx_players.size()
	p.stream = wav
	p.volume_db = volume_db
	p.play()


func play_pickup_sfx() -> void:
	play_sequence([440.0, 587.33], 0.045, -14.0)


func play_tick_sfx(progress: float = 0.5) -> void:
	var f := lerpf(320.0, 680.0, clampf(progress, 0.0, 1.0))
	play_tone(f, 0.032, -20.0, -1.0, 0.15)


func play_step_complete_sfx() -> void:
	play_sequence([523.25, 783.99], 0.065, -12.0)


func play_success_sfx() -> void:
	play_sequence([523.25, 659.25, 783.99, 1046.5], 0.06, -11.0)


func play_print_sfx() -> void:
	play_tone(150.0, 0.14, -12.0, 85.0, 0.4)


func play_cut_sfx() -> void:
	play_tone(860.0, 0.10, -14.0, 310.0, 0.2)


func play_punch_sfx() -> void:
	play_tone(115.0, 0.16, -10.0, 52.0, 0.45)


func play_cash_sfx() -> void:
	play_sequence([987.77, 1318.51], 0.065, -11.0)


func play_error_sfx() -> void:
	play_sequence([220.0, 165.0], 0.075, -14.0)


func _record_sale_telemetry(earned: float, cards: int) -> void:
	var now := Time.get_unix_time_from_system()
	_income_events.append({"t": now, "v": earned})
	_card_events.append({"t": now, "v": float(cards)})


func _prune_telemetry() -> void:
	var cutoff := Time.get_unix_time_from_system() - 30.0
	while _income_events.size() > 0 and float(_income_events[0]["t"]) < cutoff:
		_income_events.pop_front()
	while _card_events.size() > 0 and float(_card_events[0]["t"]) < cutoff:
		_card_events.pop_front()


func get_income_per_min() -> float:
	_prune_telemetry()
	var sum := 0.0
	for ev in _income_events:
		sum += float(ev["v"])
	return snappedf(sum * 2.0, 0.1)


func get_cards_per_min() -> int:
	_prune_telemetry()
	var sum := 0.0
	for ev in _card_events:
		sum += float(ev["v"])
	return int(round(sum * 2.0))


func _rotate_trend_card() -> void:
	if card_designs.is_empty():
		return
	if card_designs.size() == 1:
		trend_card_id = int(card_designs[0]["id"])
		return
	var pool: Array[int] = []
	for d in card_designs:
		var cid := int(d["id"])
		if cid != trend_card_id:
			pool.append(cid)
	if pool.size() > 0:
		trend_card_id = pool[randi() % pool.size()]
		var td := get_card_design(trend_card_id)
		toast_message.emit("Markt-Trend: %s (+35%% Wert!)" % str(td.get("name", "Karte")))
		state_changed.emit()


func get_trend_summary() -> String:
	if card_designs.size() <= 1:
		return "Trend: Zeichne 2+ Motive im Archiv für +35%% Trend-Bonus"
	var d := get_card_design(trend_card_id)
	return "Trend (+35%%): %s (%s)" % [str(d.get("name", "Karte")), str(d.get("rarity", "Common"))]


func get_factory_rank() -> String:
	if hall_level >= 4 and (unlock_mythic or finale_triggered):
		return "7/7 1-of-1 Mythic-Imperium"
	if hall_level >= 3 or (has_holo_table and has_booster_table):
		return "6/7 TCG-Manufaktur"
	if has_booster_table or has_sort_table or has_grading_table:
		return "5/7 Booster- & QC-Werk"
	if hired_interns.size() >= 1 or hall_level >= 2:
		return "4/7 Fließband-Automatik"
	if has_print_table and has_cut_table and has_punch_table:
		return "3/7 Handdruck-Studio"
	if has_craft_table or has_print_table:
		return "2/7 Werkbank-Atelier"
	return "1/7 Garagen-Bastler"


func export_state_dict() -> Dictionary:
	var designs_arr: Array = []
	for d in card_designs:
		var img: Image = d.get("image", null)
		var png_b64 := ""
		if img != null:
			png_b64 = Marshalls.raw_to_base64(img.save_png_to_buffer())
		designs_arr.append({
			"id": int(d["id"]),
			"name": str(d["name"]),
			"rarity": str(d["rarity"]),
			"element": str(d.get("element", "Feuer")),
			"subtitle": str(d.get("subtitle", "")),
			"atk": int(d.get("atk", 30)),
			"hp": int(d.get("hp", 50)),
			"png_b64": png_b64,
			"printed_count": int(d.get("printed_count", 0)),
			"misprint_count": int(d.get("misprint_count", 0)),
			"sold_count": int(d.get("sold_count", 0)),
			"binder": d.get("binder", {}),
		})
	var layout_data: Dictionary = pending_layout_load.duplicate(true)
	if world_node != null and is_instance_valid(world_node) and world_node.has_method("export_layout_data"):
		layout_data = world_node.export_layout_data()
	return {
		"version": 2,
		"saved_unix": int(Time.get_unix_time_from_system()),
		"money": money,
		"playtime_seconds": playtime_seconds,
		"finale_triggered": finale_triggered,
		"hall_level": hall_level,
		"table_counts": table_counts,
		"total_cards_sold": total_cards_sold,
		"total_boosters_sold": total_boosters_sold,
		"total_packs_opened": total_packs_opened,
		"total_holos_stamped": total_holos_stamped,
		"total_misprints_made": total_misprints_made,
		"total_jackpots": total_jackpots,
		"total_truck_runs": total_truck_runs,
		"total_jumbo_rolls_finished": total_jumbo_rolls_finished,
		"jumbo_roll_remaining": jumbo_roll_remaining,
		"jumbo_roll_tiers_v3": true,
		"dock_booster_queue": dock_booster_queue,
		"overdrive_timer": overdrive_timer,
		"overdrive_cooldown": overdrive_cooldown,
		"market_event_id": market_event_id,
		"market_event_timer": market_event_timer,
		"hype_level": hype_level,
		"edition_number": edition_number,
		"edition_stars": edition_stars,
		"perk_start_cash": perk_start_cash,
		"perk_value_mult": perk_value_mult,
		"perk_auto_speed": perk_auto_speed,
		"completed_orders": completed_orders,
		"current_order": current_order,
		"carry_tier": carry_tier,
		"card_value_level": card_value_level,
		"print_speed_level": print_speed_level,
		"conveyor_speed_level": conveyor_speed_level,
		"power_capacity_level": power_capacity_level,
		"power_efficiency_level": power_efficiency_level,
		"jam_reduction_level": jam_reduction_level,
		"sheet_size_level": sheet_size_level,
		"marketing_level": marketing_level,
		"has_craft_table": has_craft_table,
		"has_print_table": has_print_table,
		"has_cut_table": has_cut_table,
		"has_punch_table": has_punch_table,
		"has_sort_table": has_sort_table,
		"has_grading_table": has_grading_table,
		"has_holo_table": has_holo_table,
		"has_booster_table": has_booster_table,
		"hired_interns": hired_interns.duplicate(true),
		"intern_candidates": intern_candidates.duplicate(true),
		"next_intern_id": _next_intern_id,
		"has_jumbo_roll": has_jumbo_roll,
		"has_offset_press": has_offset_press,
		"has_hydraulic_punch": has_hydraulic_punch,
		"miscut_collector": miscut_collector,
		"vacuum_collector": vacuum_collector,
		"unlock_rare": unlock_rare,
		"unlock_legendary": unlock_legendary,
		"unlock_mythic": unlock_mythic,
		"booster_foil": booster_foil,
		"conveyor_count": conveyor_count,
		"active_card_id": active_card_id,
		"auto_rotate_cards": auto_rotate_cards,
		"sheet_mix_mode": sheet_mix_mode,
		"next_card_id": _next_card_id,
		"card_designs": designs_arr,
		"layout": layout_data,
	}


func save_game() -> void:
	var payload := export_state_dict()
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload))
		f.close()


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var txt := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	import_state_dict(parsed as Dictionary, false)


func import_state_dict(data: Dictionary, is_network_sync: bool = false) -> void:
	var prev_hall := hall_level
	var prev_sheet := sheet_size_level
	money = float(data.get("money", 0.0))
	playtime_seconds = float(data.get("playtime_seconds", 0.0))
	finale_triggered = bool(data.get("finale_triggered", false))
	hall_level = clampi(int(data.get("hall_level", 1)), 1, 4)
	total_cards_sold = int(data.get("total_cards_sold", 0))
	total_boosters_sold = int(data.get("total_boosters_sold", 0))
	total_packs_opened = int(data.get("total_packs_opened", 0))
	total_holos_stamped = int(data.get("total_holos_stamped", 0))
	total_misprints_made = int(data.get("total_misprints_made", 0))
	total_jackpots = int(data.get("total_jackpots", 0))
	total_truck_runs = int(data.get("total_truck_runs", 0))
	total_jumbo_rolls_finished = int(data.get("total_jumbo_rolls_finished", 0))
	var roll_cap := get_jumbo_roll_capacity(total_jumbo_rolls_finished)
	if bool(data.get("jumbo_roll_tiers_v3", false)):
		jumbo_roll_remaining = clampi(int(data.get("jumbo_roll_remaining", roll_cap)), 1, roll_cap)
	else:
		jumbo_roll_remaining = roll_cap
	dock_booster_queue.clear()
	var saved_dock = data.get("dock_booster_queue", [])
	if typeof(saved_dock) == TYPE_ARRAY:
		for dv in saved_dock:
			dock_booster_queue.append(float(dv))
	overdrive_timer = float(data.get("overdrive_timer", overdrive_timer))
	overdrive_cooldown = float(data.get("overdrive_cooldown", overdrive_cooldown))
	if data.has("market_event_id"):
		market_event_id = str(data.get("market_event_id", ""))
		market_event_timer = float(data.get("market_event_timer", 0.0))
	hype_level = float(data.get("hype_level", 1.0))
	edition_number = int(data.get("edition_number", 1))
	edition_stars = int(data.get("edition_stars", 0))
	perk_start_cash = int(data.get("perk_start_cash", 0))
	perk_value_mult = int(data.get("perk_value_mult", 0))
	perk_auto_speed = int(data.get("perk_auto_speed", 0))
	completed_orders = int(data.get("completed_orders", 0))
	if typeof(data.get("current_order", null)) == TYPE_DICTIONARY and not (data["current_order"] as Dictionary).is_empty():
		current_order = data["current_order"]
	carry_tier = int(data.get("carry_tier", 1))
	card_value_level = int(data.get("card_value_level", 1))
	print_speed_level = int(data.get("print_speed_level", 1))
	conveyor_speed_level = int(data.get("conveyor_speed_level", 1))
	power_capacity_level = int(data.get("power_capacity_level", 0))
	power_efficiency_level = int(data.get("power_efficiency_level", 0))
	jam_reduction_level = int(data.get("jam_reduction_level", 0))
	sheet_size_level = clampi(int(data.get("sheet_size_level", 1)), 1, 4)
	if sheet_size_level >= 2:
		_rebuild_all_design_sheets()
	marketing_level = int(data.get("marketing_level", 0))
	has_craft_table = bool(data.get("has_craft_table", false))
	has_print_table = bool(data.get("has_print_table", false))
	has_cut_table = bool(data.get("has_cut_table", false))
	has_punch_table = bool(data.get("has_punch_table", false))
	has_sort_table = bool(data.get("has_sort_table", false))
	has_grading_table = bool(data.get("has_grading_table", false))
	has_holo_table = bool(data.get("has_holo_table", false))
	has_booster_table = bool(data.get("has_booster_table", false))
	if completed_orders == 3 and str(current_order.get("type", "")) == "sell_booster" and not has_booster_table:
		_spawn_next_order()
	var saved_tc = data.get("table_counts", {})
	if typeof(saved_tc) == TYPE_DICTIONARY and (saved_tc as Dictionary).size() > 0:
		for k in table_counts.keys():
			table_counts[k] = int(saved_tc.get(k, 0))
	else:
		table_counts["buy_craft_table"] = 1 if has_craft_table else 0
		table_counts["buy_print_table"] = 1 if has_print_table else 0
		table_counts["buy_cut_table"] = 1 if has_cut_table else 0
		table_counts["buy_punch_table"] = 1 if has_punch_table else 0
		table_counts["buy_sort_table"] = 1 if has_sort_table else 0
		table_counts["buy_grading_table"] = 1 if has_grading_table else 0
		table_counts["buy_holo_table"] = 1 if has_holo_table else 0
		table_counts["buy_booster_table"] = 1 if has_booster_table else 0
	hired_interns.clear()
	var saved_interns = data.get("hired_interns", [])
	if typeof(saved_interns) == TYPE_ARRAY:
		for entry in saved_interns:
			if typeof(entry) == TYPE_DICTIONARY:
				hired_interns.append((entry as Dictionary).duplicate(true))
	intern_candidates.clear()
	var saved_cands = data.get("intern_candidates", [])
	if typeof(saved_cands) == TYPE_ARRAY:
		for entry in saved_cands:
			if typeof(entry) == TYPE_DICTIONARY:
				intern_candidates.append((entry as Dictionary).duplicate(true))
	_next_intern_id = int(data.get("next_intern_id", hired_interns.size() + 1))
	ensure_intern_candidates()
	has_jumbo_roll = bool(data.get("has_jumbo_roll", true))
	has_offset_press = bool(data.get("has_offset_press", false))
	has_hydraulic_punch = bool(data.get("has_hydraulic_punch", false))
	miscut_collector = bool(data.get("miscut_collector", false))
	vacuum_collector = bool(data.get("vacuum_collector", false))
	unlock_rare = bool(data.get("unlock_rare", false))
	unlock_legendary = bool(data.get("unlock_legendary", false))
	unlock_mythic = bool(data.get("unlock_mythic", false))
	booster_foil = bool(data.get("booster_foil", false))
	conveyor_count = int(data.get("conveyor_count", 0))
	auto_rotate_cards = bool(data.get("auto_rotate_cards", false))
	sheet_mix_mode = bool(data.get("sheet_mix_mode", true))
	_next_card_id = int(data.get("next_card_id", 2))

	var designs_raw = data.get("card_designs", [])
	if typeof(designs_raw) == TYPE_ARRAY and (designs_raw as Array).size() > 0:
		card_designs.clear()
		for entry in designs_raw:
			if typeof(entry) != TYPE_DICTIONARY:
				continue
			var ed: Dictionary = entry
			var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
			img.fill(Color(0.96, 0.94, 0.88))
			var b64 := str(ed.get("png_b64", ""))
			if not b64.is_empty():
				var raw := Marshalls.base64_to_raw(b64)
				if raw.size() > 0:
					img.load_png_from_buffer(raw)
			var d := _make_card_design(
				int(ed.get("id", 1)),
				str(ed.get("name", "Karte")),
				str(ed.get("rarity", "Common")),
				img,
				str(ed.get("element", "")),
				str(ed.get("subtitle", "")),
				int(ed.get("atk", -1)),
				int(ed.get("hp", -1))
			)
			d["printed_count"] = int(ed.get("printed_count", 0))
			d["misprint_count"] = int(ed.get("misprint_count", 0))
			d["sold_count"] = int(ed.get("sold_count", 0))
			if typeof(ed.get("binder", null)) == TYPE_DICTIONARY:
				var eb: Dictionary = ed["binder"]
				var db: Dictionary = d["binder"]
				for k in ["normal", "holo", "misprint", "jackpot", "graded"]:
					db[k] = bool(eb.get(k, false))
			card_designs.append(d)
	select_active_card(int(data.get("active_card_id", 1)))

	if typeof(data.get("layout", null)) == TYPE_DICTIONARY:
		pending_layout_load = data["layout"]

	if is_network_sync:
		if hall_level != prev_hall:
			hall_expanded.emit(hall_level)
		if sheet_size_level != prev_sheet:
			_rebuild_all_design_sheets()
		catalog_updated.emit()
		state_changed.emit()
		return

	# Offline catch-up when automated machines are running (up to 4 hours)
	var saved_unix := int(data.get("saved_unix", 0))
	var now_unix := int(Time.get_unix_time_from_system())
	if saved_unix > 0 and now_unix > saved_unix + 30:
		var auto_count := mini(4, hired_interns.size())
		if auto_count > 0:
			var elapsed := mini(now_unix - saved_unix, 14400)
			var cards_per_sec := (0.22 * float(auto_count) / 3.0) * get_machine_speed_mult() * (float(get_cards_per_sheet()) / 4.0)
			var avg_val := get_card_sell_value(1.0, active_card_id)
			var offline_earned := snappedf(float(elapsed) * cards_per_sec * avg_val * 0.45, 0.5)
			if offline_earned >= 1.0:
				money = snappedf(money + offline_earned, 0.1)
				_offline_earned_pending = offline_earned
				_offline_seconds_pending = elapsed


func consume_offline_banner() -> String:
	if _offline_earned_pending <= 0.0:
		return ""
	var mins := maxi(1, int(_offline_seconds_pending / 60))
	var msg := "OFFLINE-PRODUKTION (%d Min): +%.1f €" % [mins, _offline_earned_pending]
	_offline_earned_pending = 0.0
	_offline_seconds_pending = 0
	return msg


func reset_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)
	money = 0.0
	total_cards_sold = 0
	total_boosters_sold = 0
	total_packs_opened = 0
	total_holos_stamped = 0
	total_misprints_made = 0
	total_jackpots = 0
	total_truck_runs = 0
	total_jumbo_rolls_finished = 0
	jumbo_roll_remaining = get_jumbo_roll_capacity(0)
	dock_booster_queue.clear()
	truck_timer = 0.0
	truck_phase = "idle"
	truck_phase_timer = 0.0
	hype_level = 1.0
	edition_number = 1
	edition_stars = 0
	perk_start_cash = 0
	perk_value_mult = 0
	perk_auto_speed = 0
	completed_orders = 0
	carry_tier = 1
	card_value_level = 1
	print_speed_level = 1
	conveyor_speed_level = 1
	power_capacity_level = 0
	power_efficiency_level = 0
	power_used_kw = 0
	jam_reduction_level = 0
	sheet_size_level = 1
	marketing_level = 0
	has_craft_table = false
	has_print_table = false
	has_cut_table = false
	has_punch_table = false
	has_sort_table = false
	has_grading_table = false
	has_holo_table = false
	has_booster_table = false
	for k in table_counts.keys():
		table_counts[k] = 1 if k == "buy_generator" else 0
	hall_level = 1
	playtime_seconds = 0.0
	finale_triggered = false
	overdrive_timer = 0.0
	overdrive_cooldown = 0.0
	market_event_id = ""
	market_event_timer = 0.0
	hired_interns.clear()
	intern_candidates.clear()
	_next_intern_id = 1
	ensure_intern_candidates()
	has_jumbo_roll = true
	has_offset_press = false
	has_hydraulic_punch = false
	miscut_collector = false
	vacuum_collector = false
	unlock_rare = false
	unlock_legendary = false
	unlock_mythic = false
	booster_foil = false
	conveyor_count = 0
	held_type = ItemType.NONE
	held_count = 0
	held_card_ids.clear()
	held_qualities.clear()
	held_cut_infos.clear()
	held_booster_values.clear()
	held_card_slots.clear()
	held_pack_cards.clear()
	card_designs.clear()
	_next_card_id = 2
	_init_motif()
	_spawn_next_order()
	pending_layout_load.clear()
	prestige_triggered.emit()
	state_changed.emit()
	action_feedback.emit("SPIELSTAND ZURÜCKGESETZT", Color(0.95, 0.45, 0.35), false)


# === INTERN / PRAKTIKANTEN SYSTEM ===

const INTERN_FIRST_NAMES := [
	"Lena", "Tim", "Mila", "Jonas", "Sora", "Kaito", "Noah", "Emil",
	"Nora", "Felix", "Maya", "Lukas", "Hana", "Leo", "Clara", "Ben",
	"Zoe", "Max", "Yuki", "Paul", "Sofia", "Jan", "Mira", "Oskar",
]
const INTERN_LAST_INITIALS := ["M.", "K.", "S.", "B.", "W.", "T.", "R.", "H.", "L.", "N.", "V.", "P."]
const INTERN_TRAITS := [
	"Koffein-Junkie", "Ruhige Hand", "Adlerauge", "Fließband-Profi",
	"Präzisions-Nerd", "Schnellläufer", "Ordnungshüter", "Foil-Spezialist",
	"Nachtschicht-Ass", "Karten-Sammler", "Multitasker", "Perfektionist",
]


func get_max_interns() -> int:
	return 4 + hall_level * 3


func get_intern_reroll_cost() -> float:
	return snappedf(INTERN_REROLL_BASE_COST + float(hired_interns.size()) * 12.0, 5.0)


func get_intern_rarity_color(rarity: String) -> Color:
	match rarity:
		"Meister":
			return Color(1.0, 0.78, 0.22)
		"Profi":
			return Color(0.76, 0.46, 1.0)
		"Talent":
			return Color(0.28, 0.76, 1.0)
		_:
			return Color(0.68, 0.75, 0.84)


func _roll_one_intern(force_rarity: String = "") -> Dictionary:
	var rarity := force_rarity
	if rarity == "":
		var r := randf()
		if r < 0.03:
			rarity = "Meister"
		elif r < 0.16:
			rarity = "Profi"
		elif r < 0.46:
			rarity = "Talent"
		else:
			rarity = "Azubi"

	var speed := 1.0
	var q_bonus := 0.0
	var jam_res := 0.1
	var cost := 100.0
	match rarity:
		"Meister":
			speed = snappedf(randf_range(1.75, 2.15), 0.05)
			q_bonus = snappedf(randf_range(0.26, 0.40), 0.02)
			jam_res = snappedf(randf_range(0.70, 0.88), 0.02)
			cost = snappedf(randf_range(650.0, 900.0), 10.0)
		"Profi":
			speed = snappedf(randf_range(1.40, 1.72), 0.05)
			q_bonus = snappedf(randf_range(0.15, 0.25), 0.02)
			jam_res = snappedf(randf_range(0.48, 0.68), 0.02)
			cost = snappedf(randf_range(340.0, 480.0), 10.0)
		"Talent":
			speed = snappedf(randf_range(1.12, 1.38), 0.05)
			q_bonus = snappedf(randf_range(0.06, 0.14), 0.02)
			jam_res = snappedf(randf_range(0.25, 0.45), 0.02)
			cost = snappedf(randf_range(180.0, 260.0), 5.0)
		_:
			speed = snappedf(randf_range(0.85, 1.10), 0.05)
			q_bonus = snappedf(randf_range(0.00, 0.05), 0.02)
			jam_res = snappedf(randf_range(0.05, 0.20), 0.02)
			cost = snappedf(randf_range(95.0, 140.0), 5.0)

	var fname: String = INTERN_FIRST_NAMES[randi() % INTERN_FIRST_NAMES.size()]
	var lname: String = INTERN_LAST_INITIALS[randi() % INTERN_LAST_INITIALS.size()]
	var trait_name: String = INTERN_TRAITS[randi() % INTERN_TRAITS.size()]
	var iid := "intern_%d" % _next_intern_id
	_next_intern_id += 1
	return {
		"id": iid,
		"name": "%s %s" % [fname, lname],
		"rarity": rarity,
		"trait": trait_name,
		"speed_mult": speed,
		"quality_bonus": q_bonus,
		"jam_resist": jam_res,
		"cost": cost,
	}


func ensure_intern_candidates() -> void:
	while intern_candidates.size() < 3:
		intern_candidates.append(_roll_one_intern())


func reroll_intern_candidates(free: bool = false) -> bool:
	var cost := 0.0 if free else get_intern_reroll_cost()
	if cost > 0.0 and money < cost:
		play_error_sfx()
		toast_message.emit("Nicht genug Geld für Reroll (%.0f € benötigt)!" % cost)
		return false
	if cost > 0.0:
		money = snappedf(money - cost, 0.1)
	intern_candidates.clear()
	for _i in range(3):
		intern_candidates.append(_roll_one_intern())
	if not free:
		play_tick_sfx(0.9)
	interns_changed.emit()
	state_changed.emit()
	save_game()
	return true


func hire_intern(candidate_idx: int) -> Dictionary:
	if candidate_idx < 0 or candidate_idx >= intern_candidates.size():
		return {}
	if hired_interns.size() >= get_max_interns():
		play_error_sfx()
		toast_message.emit("Personal-Limit erreicht (%d/%d)! Halle vergrößern." % [hired_interns.size(), get_max_interns()])
		return {}
	var cand: Dictionary = intern_candidates[candidate_idx]
	var cost := float(cand.get("cost", 100.0))
	if money < cost:
		play_error_sfx()
		toast_message.emit("Nicht genug Geld! (%.0f € benötigt)" % cost)
		return {}
	money = snappedf(money - cost, 0.1)
	var hired := cand.duplicate(true)
	hired_interns.append(hired)
	intern_candidates.remove_at(candidate_idx)
	intern_candidates.append(_roll_one_intern())
	play_cash_sfx()
	action_feedback.emit("PRAKTIKANT EINGESTELLT: %s (%s)" % [str(hired["name"]), str(hired["rarity"])], get_intern_rarity_color(str(hired["rarity"])), true)
	interns_changed.emit()
	state_changed.emit()
	save_game()
	return hired


func fire_intern(intern_id: String) -> float:
	for i in range(hired_interns.size()):
		var it: Dictionary = hired_interns[i]
		if str(it.get("id", "")) == intern_id:
			unassign_intern(intern_id)
			var refund := snappedf(float(it.get("cost", 100.0)) * 0.5, 1.0)
			hired_interns.remove_at(i)
			money = snappedf(money + refund, 0.1)
			play_cash_sfx()
			toast_message.emit("%s entlassen (+%.0f € Abfindung zurück)" % [str(it.get("name", "Praktikant")), refund])
			interns_changed.emit()
			state_changed.emit()
			save_game()
			return refund
	return 0.0


func get_intern(intern_id: String) -> Dictionary:
	if intern_id == "":
		return {}
	for it in hired_interns:
		if str(it.get("id", "")) == intern_id:
			return it
	return {}


func get_station_for_intern(intern_id: String) -> Node3D:
	if intern_id == "" or world_node == null or not world_node.has_method("get_workable_stations"):
		return null
	var stations: Array = world_node.get_workable_stations()
	for st in stations:
		if st != null and is_instance_valid(st) and "assigned_intern_id" in st and str(st.assigned_intern_id) == intern_id:
			return st
	return null


func get_runner_route_for_intern(intern_id: String) -> Dictionary:
	if intern_id == "" or world_node == null or not world_node.has_method("get_runner_route"):
		return {}
	return world_node.get_runner_route(intern_id)


func unassign_intern(intern_id: String) -> void:
	if intern_id == "" or world_node == null:
		return
	if world_node.has_method("get_workable_stations"):
		var stations: Array = world_node.get_workable_stations()
		for st in stations:
			if st != null and is_instance_valid(st) and "assigned_intern_id" in st and str(st.assigned_intern_id) == intern_id:
				if st.has_method("set_assigned_intern"):
					st.set_assigned_intern("")
	if world_node.has_method("remove_runner_for_intern"):
		world_node.remove_runner_for_intern(intern_id)
	interns_changed.emit()
	state_changed.emit()


func assign_intern_to_station(intern_id: String, station: Node) -> bool:
	if station == null or not is_instance_valid(station) or not station.has_method("set_assigned_intern"):
		return false
	if intern_id != "" and get_intern(intern_id).is_empty():
		return false
	if intern_id != "":
		unassign_intern(intern_id)
	station.set_assigned_intern(intern_id)
	if intern_id != "":
		var it := get_intern(intern_id)
		play_pickup_sfx()
		var st_name := str(station.station_name) if "station_name" in station else "Station"
		toast_message.emit("%s arbeitet jetzt an: %s" % [str(it.get("name", "Praktikant")), st_name])
	interns_changed.emit()
	state_changed.emit()
	save_game()
	return true


func assign_intern_route(intern_id: String, src: Node, dst: Node) -> bool:
	if intern_id == "" or get_intern(intern_id).is_empty():
		return false
	if src == null or dst == null or not is_instance_valid(src) or not is_instance_valid(dst) or src == dst:
		return false
	if world_node == null or not world_node.has_method("set_runner_route"):
		return false
	unassign_intern(intern_id)
	world_node.set_runner_route(intern_id, src as Node3D, dst as Node3D)
	var it := get_intern(intern_id)
	var s_name := str(src.station_name) if "station_name" in src else "Start"
	var d_name := str(dst.station_name) if "station_name" in dst else "Ziel"
	play_pickup_sfx()
	toast_message.emit("%s läuft jetzt: %s -> %s" % [str(it.get("name", "Praktikant")), s_name, d_name])
	interns_changed.emit()
	state_changed.emit()
	save_game()
	return true
