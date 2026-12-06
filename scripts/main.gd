extends Node3D

const ConveyorBeltScript = preload("res://scripts/conveyor_belt.gd")
const HoloStationScript = preload("res://scripts/stations/holo_station.gd")
const GradingStationScript = preload("res://scripts/stations/grading_station.gd")
const OverdriveLeverScript = preload("res://scripts/stations/overdrive_lever.gd")
const MasterPressScript = preload("res://scripts/stations/master_press_station.gd")
const FloorItemScript = preload("res://scripts/floor_item.gd")
const RemotePlayerScript = preload("res://scripts/remote_player.gd")
const BasketStationScript = preload("res://scripts/stations/basket_station.gd")
const JumboRollStationScript = preload("res://scripts/stations/jumbo_roll_station.gd")
const OffsetPressStationScript = preload("res://scripts/stations/offset_press_station.gd")
const HydraulicPunchStationScript = preload("res://scripts/stations/hydraulic_punch_station.gd")
const WallDisplaysScript = preload("res://scripts/wall_displays.gd")
const TruckDockScript = preload("res://scripts/stations/truck_dock_station.gd")
const SplitterStationScript = preload("res://scripts/stations/splitter_station.gd")
const MergerStationScript = preload("res://scripts/stations/merger_station.gd")
const RunnerInternScript = preload("res://scripts/runner_intern.gd")
const PowerGeneratorScript = preload("res://scripts/stations/power_generator_station.gd")
const PowerCableScript = preload("res://scripts/power_cable.gd")

@onready var player = $Player
@onready var hud = $HUD
@onready var paper_rack = $Stations/PaperRack
@onready var craft_station = $Stations/CraftStation
@onready var print_station = $Stations/PrintStation
@onready var cut_station = $Stations/CutStation
@onready var punch_station = $Stations/PunchStation
@onready var shipping_crate = $Stations/ShippingCrate
@onready var terminal_station = $Stations/TerminalStation
@onready var card_terminal_station = $Stations/CardTerminalStation
@onready var sort_station = $Stations/SortStation
@onready var booster_station = $Stations/BoosterStation
@onready var conveyors_root = $Conveyors
var holo_station: Node3D = null
var grading_station: Node3D = null
var basket_station: Node3D = null
var jumbo_roll_station: Node3D = null
var offset_press_station: Node3D = null
var hydraulic_punch_station: Node3D = null
var overdrive_lever: Node3D = null
var master_press_station: Node3D = null
var truck_dock_station: Node3D = null
var splitter_station: Node3D = null
var merger_station: Node3D = null
var power_generator_station: Node3D = null
var _power_cables_root: Node3D = null
var _wall_gallery: Node3D = null
var _wall_displays: Node3D = null
var _shipping_pallets: Node3D = null
var _floor_items_root: Node3D = null
var _runners_root: Node3D = null
var _remote_players_root: Node3D = null
var _remote_players: Dictionary = {} # peer_id -> RemotePlayer
var _last_synced_layout_json: String = ""
var _last_gallery_sig: String = ""
var _last_pallet_boxes: int = -1
var _station_templates: Dictionary = {}
var _extra_stations: Array[Dictionary] = []


func _ready() -> void:
	holo_station = HoloStationScript.new()
	holo_station.name = "HoloStation"
	holo_station.position = Vector3(2.4, 0.425, 0.8)
	$Stations.add_child(holo_station)

	grading_station = GradingStationScript.new()
	grading_station.name = "GradingStation"
	grading_station.position = Vector3(-2.4, 0.425, 0.8)
	$Stations.add_child(grading_station)

	basket_station = BasketStationScript.new()
	basket_station.name = "BasketStation"
	basket_station.position = Vector3(0.0, 0.425, 1.5)
	$Stations.add_child(basket_station)
	basket_station.set_table_unlocked(false, false)

	splitter_station = SplitterStationScript.new()
	splitter_station.name = "SplitterStation"
	splitter_station.position = Vector3(-0.9, 0.425, 1.5)
	$Stations.add_child(splitter_station)
	splitter_station.set_table_unlocked(false, false)

	merger_station = MergerStationScript.new()
	merger_station.name = "MergerStation"
	merger_station.position = Vector3(0.9, 0.425, 1.5)
	$Stations.add_child(merger_station)
	merger_station.set_table_unlocked(false, false)

	if paper_rack != null:
		paper_rack.visible = false
		paper_rack.process_mode = Node.PROCESS_MODE_DISABLED
		var pr_col := paper_rack.get_node_or_null("CollisionShape3D") as CollisionShape3D
		if pr_col != null:
			pr_col.disabled = true

	jumbo_roll_station = JumboRollStationScript.new()
	jumbo_roll_station.name = "JumboRollStation"
	jumbo_roll_station.position = Vector3(-7.6, 0.0, 0.4)
	jumbo_roll_station.rotation_degrees = Vector3(0, 90, 0)
	$Stations.add_child(jumbo_roll_station)
	jumbo_roll_station.set_table_unlocked(true, false)

	offset_press_station = OffsetPressStationScript.new()
	offset_press_station.name = "OffsetPressStation"
	offset_press_station.position = Vector3(-1.2, 0.425, -1.6)
	$Stations.add_child(offset_press_station)
	offset_press_station.set_table_unlocked(false, false)

	hydraulic_punch_station = HydraulicPunchStationScript.new()
	hydraulic_punch_station.name = "HydraulicPunchStation"
	hydraulic_punch_station.position = Vector3(1.2, 0.425, -1.6)
	$Stations.add_child(hydraulic_punch_station)
	hydraulic_punch_station.set_table_unlocked(false, false)

	overdrive_lever = OverdriveLeverScript.new()
	overdrive_lever.name = "OverdriveLever"
	overdrive_lever.position = Vector3(-4.6, 0.0, -3.6)
	$Stations.add_child(overdrive_lever)

	master_press_station = MasterPressScript.new()
	master_press_station.name = "MasterPressStation"
	master_press_station.position = Vector3(0.0, 0.0, -3.55)
	$Stations.add_child(master_press_station)

	truck_dock_station = TruckDockScript.new()
	truck_dock_station.name = "TruckDockStation"
	truck_dock_station.position = Vector3(5.2, 0.0, 2.2)
	$Stations.add_child(truck_dock_station)

	_wall_gallery = Node3D.new()
	_wall_gallery.name = "WallGallery"
	add_child(_wall_gallery)

	_wall_displays = WallDisplaysScript.new()
	_wall_displays.name = "WallDisplays"
	add_child(_wall_displays)

	_shipping_pallets = Node3D.new()
	_shipping_pallets.name = "ShippingPallets"
	_shipping_pallets.position = Vector3(4.75, 0.0, 2.85)
	add_child(_shipping_pallets)

	_floor_items_root = Node3D.new()
	_floor_items_root.name = "FloorItems"
	add_child(_floor_items_root)

	_runners_root = Node3D.new()
	_runners_root.name = "RunnerInterns"
	add_child(_runners_root)

	power_generator_station = PowerGeneratorScript.new()
	power_generator_station.name = "PowerGeneratorStation"
	power_generator_station.position = Vector3(-5.8, 0.0, -3.5)
	$Stations.add_child(power_generator_station)
	power_generator_station.set_table_unlocked(true, false)

	_power_cables_root = Node3D.new()
	_power_cables_root.name = "PowerCables"
	add_child(_power_cables_root)

	_remote_players_root = Node3D.new()
	_remote_players_root.name = "RemotePlayers"
	add_child(_remote_players_root)

	NetworkManager.peer_pose_received.connect(_on_peer_pose_received)
	NetworkManager.peer_removed.connect(_on_peer_removed)
	NetworkManager.snapshot_received.connect(_on_network_snapshot_received)
	NetworkManager.remote_event_received.connect(_on_remote_event_received)
	NetworkManager.connection_changed.connect(func(conn: bool):
		if not conn:
			_last_synced_layout_json = ""
	)

	_station_templates = {
		"buy_craft_table": craft_station,
		"buy_print_table": print_station,
		"buy_cut_table": cut_station,
		"buy_punch_table": punch_station,
		"buy_sort_table": sort_station,
		"buy_grading_table": grading_station,
		"buy_holo_table": holo_station,
		"buy_booster_table": booster_station,
		"buy_offset_press": offset_press_station,
		"buy_hydraulic_punch": hydraulic_punch_station,
		"buy_basket": basket_station,
		"buy_splitter": splitter_station,
		"buy_merger": merger_station,
		"buy_generator": power_generator_station,
	}

	player.set_hud(hud)
	hud.set_player(player)
	craft_station.set_hud(hud)
	print_station.set_hud(hud)
	cut_station.set_hud(hud)
	punch_station.set_hud(hud)
	sort_station.set_hud(hud)
	grading_station.set_hud(hud)
	holo_station.set_hud(hud)
	booster_station.set_hud(hud)
	jumbo_roll_station.set_hud(hud)
	offset_press_station.set_hud(hud)
	hydraulic_punch_station.set_hud(hud)
	terminal_station.set_hud(hud)
	card_terminal_station.set_hud(hud)
	GameState.world_node = self
	GameState.money_earned.connect(_spawn_floating_money)
	GameState.jackpot_hit.connect(_spawn_floating_jackpot)
	GameState.state_changed.connect(_update_station_guidance)
	GameState.state_changed.connect(_refresh_world_accumulation)
	GameState.catalog_updated.connect(_refresh_wall_gallery)
	GameState.motif_updated.connect(_refresh_wall_gallery)
	GameState.upgrade_purchased.connect(_on_upgrade_purchased)
	GameState.prestige_triggered.connect(_on_prestige_triggered)
	GameState.hall_expanded.connect(_apply_hall_size)
	GameState.floor_item_spilled.connect(_on_floor_item_spilled)
	_apply_hall_size(GameState.hall_level)
	_restore_saved_layout()
	_update_station_guidance()
	_refresh_wall_gallery()
	_refresh_world_accumulation()
	var offline_msg := GameState.consume_offline_banner()
	if not offline_msg.is_empty():
		GameState.action_feedback.emit(offline_msg, Color(0.32, 0.95, 0.56), true)
	if NetworkManager.is_connected_mp and not NetworkManager.is_host:
		NetworkManager.broadcast_event("request_host_sync", {})


func _apply_hall_size(level: int) -> void:
	var sz: Vector2 = GameState.HALL_SIZES.get(level, Vector2(24.0, 18.0))
	var w := sz.x
	var d := sz.y
	var hx := w * 0.5
	var hz := d * 0.5
	var wall_h := 9.0
	var floor_body := get_node_or_null("Room/Floor")
	if floor_body != null:
		var fc := floor_body.get_node_or_null("CollisionShape3D") as CollisionShape3D
		if fc != null and fc.shape is BoxShape3D:
			var fs := (fc.shape as BoxShape3D).duplicate() as BoxShape3D
			fs.size = Vector3(w, 0.2, d)
			fc.shape = fs
		var fm := floor_body.get_node_or_null("MeshInstance3D") as MeshInstance3D
		if fm != null and fm.mesh is BoxMesh:
			var fmesh := (fm.mesh as BoxMesh).duplicate() as BoxMesh
			fmesh.size = Vector3(w, 0.2, d)
			fm.mesh = fmesh
	var wn := get_node_or_null("Room/WallNorth")
	if wn != null:
		wn.position = Vector3(0, wall_h * 0.5, -hz)
		_resize_wall(wn, Vector3(w, wall_h, 0.3))
	var ws := get_node_or_null("Room/WallSouth")
	if ws != null:
		ws.position = Vector3(0, wall_h * 0.5, hz)
		_resize_wall(ws, Vector3(w, wall_h, 0.3))
	var ww := get_node_or_null("Room/WallWest")
	if ww != null:
		ww.position = Vector3(-hx, wall_h * 0.5, 0)
		_resize_wall(ww, Vector3(0.3, wall_h, d))
	var we := get_node_or_null("Room/WallEast")
	if we != null:
		we.position = Vector3(hx, wall_h * 0.5, 0)
		_resize_wall(we, Vector3(0.3, wall_h, d))
	_update_hall_roof_and_lights(w, d, wall_h)
	if master_press_station != null:
		master_press_station.position = Vector3(0.0, 0.0, -hz + 1.45)
	if overdrive_lever != null:
		overdrive_lever.position = Vector3(-hx + 1.4, 0.0, -hz + 1.4)
	if truck_dock_station != null:
		truck_dock_station.position = Vector3(hx - 0.80, 0.0, hz - 2.0)
	if _shipping_pallets != null:
		_shipping_pallets.position = Vector3(hx - 2.35, 0.0, hz - 1.35)
	if _wall_displays != null and _wall_displays.has_method("update_wall_positions"):
		_wall_displays.update_wall_positions(hx, hz)
	_refresh_wall_gallery()


func _resize_wall(wall: Node, new_size: Vector3) -> void:
	var c := wall.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if c != null and c.shape is BoxShape3D:
		var bs := (c.shape as BoxShape3D).duplicate() as BoxShape3D
		bs.size = new_size
		c.shape = bs
	var m := wall.get_node_or_null("MeshInstance3D") as MeshInstance3D
	if m != null and m.mesh is BoxMesh:
		var bm := (m.mesh as BoxMesh).duplicate() as BoxMesh
		bm.size = new_size
		m.mesh = bm


func _update_hall_roof_and_lights(w: float, d: float, wall_h: float) -> void:
	var l1 := get_node_or_null("ShopLight1") as OmniLight3D
	if l1 != null:
		l1.position = Vector3(-w * 0.24, wall_h - 1.4, -d * 0.12)
		l1.omni_range = maxf(24.0, w * 0.95)
		l1.light_energy = 2.6
	var l2 := get_node_or_null("ShopLight2") as OmniLight3D
	if l2 != null:
		l2.position = Vector3(w * 0.22, wall_h - 1.4, d * 0.08)
		l2.omni_range = maxf(24.0, w * 0.95)
		l2.light_energy = 2.6

	var room := get_node_or_null("Room")
	if room == null:
		return
	var roof_root := room.get_node_or_null("IndustrialRoof") as Node3D
	if roof_root == null:
		roof_root = Node3D.new()
		roof_root.name = "IndustrialRoof"
		room.add_child(roof_root)
	for child in roof_root.get_children():
		child.queue_free()

	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = Color(0.18, 0.20, 0.24)
	roof_mat.roughness = 0.85
	var beam_mat := StandardMaterial3D.new()
	beam_mat.albedo_color = Color(0.25, 0.28, 0.33)
	beam_mat.metallic = 0.65
	beam_mat.roughness = 0.45

	var ceiling := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(w, 0.2, d)
	ceiling.mesh = cm
	ceiling.position = Vector3(0.0, wall_h + 0.1, 0.0)
	ceiling.material_override = roof_mat
	roof_root.add_child(ceiling)

	var truss_count := maxi(3, int(round(d / 6.0)))
	for i in range(truss_count):
		var z_pos := -d * 0.5 + (float(i) + 0.5) * (d / float(truss_count))
		var beam := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(w - 0.4, 0.32, 0.24)
		beam.mesh = bm
		beam.position = Vector3(0.0, wall_h - 0.25, z_pos)
		beam.material_override = beam_mat
		roof_root.add_child(beam)

	# Dedicated light over the Giant Paper Roll monument
	var roll_light := OmniLight3D.new()
	roll_light.position = Vector3(-7.6, wall_h - 1.3, 0.4)
	roll_light.light_color = Color(1.0, 0.97, 0.90)
	roll_light.light_energy = 2.8
	roll_light.omni_range = 18.0
	roof_root.add_child(roll_light)


func try_catch_overflow_in_basket(item_type: int, quality: float, card_id: int, world_pos: Vector3, cut_info: Dictionary = {}) -> bool:
	var candidates: Array[Dictionary] = []
	if basket_station != null and basket_station.visible:
		var d := Vector2(basket_station.global_position.x, basket_station.global_position.z).distance_to(Vector2(world_pos.x, world_pos.z))
		if d <= 2.4:
			candidates.append({"node": basket_station, "dist": d})
	for entry in _extra_stations:
		if str(entry.get("uid", "")) == "buy_basket":
			var b: Node3D = entry.get("node", null)
			if b != null and is_instance_valid(b) and b.visible:
				var d := Vector2(b.global_position.x, b.global_position.z).distance_to(Vector2(world_pos.x, world_pos.z))
				if d <= 2.4:
					candidates.append({"node": b, "dist": d})
	if candidates.is_empty():
		return false
	candidates.sort_custom(func(a, b): return float(a["dist"]) < float(b["dist"]))
	for c in candidates:
		var b_node: Node3D = c["node"]
		if b_node.has_method("try_catch_item") and b_node.try_catch_item(item_type, quality, card_id, cut_info):
			return true
	return false


func _is_point_inside_any_station(px: float, pz: float) -> bool:
	var stations := _get_all_placed_stations()
	for extra in [terminal_station, card_terminal_station, overdrive_lever, master_press_station]:
		if extra != null and extra.visible:
			stations.append(extra)
	for st in stations:
		if st == null or not is_instance_valid(st) or not st.visible:
			continue
		var local := st.global_transform.affine_inverse() * Vector3(px, st.global_position.y, pz)
		if st == jumbo_roll_station:
			if absf(local.x) < 2.75 and absf(local.z) < 3.25:
				return true
		elif absf(local.x) < 0.88 and absf(local.z) < 0.64:
			return true
	return false


func _on_floor_item_spilled(item_type: int, quality: float, card_id: int, world_pos: Vector3, cut_info: Dictionary = {}) -> void:
	if _floor_items_root == null or _floor_items_root.get_child_count() >= 45:
		return
	var bounds := GameState.get_hall_bounds()
	var min_x := bounds.position.x + 0.30
	var max_x := bounds.position.x + bounds.size.x - 0.30
	var min_z := bounds.position.y + 0.30
	var max_z := bounds.position.y + bounds.size.y - 0.30

	var spawn_pos := Vector3(clampf(world_pos.x, min_x, max_x), 0.90, clampf(world_pos.z, min_z, max_z))
	var out_dir := Vector3(0.0, 0.0, 1.0)
	var base_ang := randf() * TAU
	var found_clear := false
	for i in range(12):
		var ang := base_ang + (float(i) / 12.0) * TAU
		var r := randf_range(1.02, 1.28)
		var cx := clampf(world_pos.x + cos(ang) * r, min_x, max_x)
		var cz := clampf(world_pos.z + sin(ang) * r, min_z, max_z)
		if not _is_point_inside_any_station(cx, cz):
			spawn_pos = Vector3(cx, 0.90, cz)
			out_dir = Vector3(cx - world_pos.x, 0.0, cz - world_pos.z)
			found_clear = true
			break
	if not found_clear:
		spawn_pos = Vector3(clampf(world_pos.x + cos(base_ang) * 1.15, min_x, max_x), 0.95, clampf(world_pos.z + sin(base_ang) * 1.15, min_z, max_z))
		out_dir = Vector3(cos(base_ang), 0.0, sin(base_ang))

	var fi := FloorItemScript.new()
	fi.setup(item_type, quality, card_id, cut_info, out_dir)
	fi.position = spawn_pos
	_floor_items_root.add_child(fi)


func _on_prestige_triggered() -> void:
	for belt in conveyors_root.get_children():
		belt.queue_free()
	if _power_cables_root != null:
		for c in _power_cables_root.get_children():
			c.queue_free()
	for entry in _extra_stations:
		var st: Node = entry["node"]
		if st != null and is_instance_valid(st):
			st.queue_free()
	_extra_stations.clear()
	for st in [craft_station, print_station, cut_station, punch_station, sort_station, grading_station, holo_station, booster_station, offset_press_station, hydraulic_punch_station, basket_station, splitter_station, merger_station, power_generator_station]:
		if st != null and st.has_method("set_assigned_intern"):
			st.set_assigned_intern("")
		if st != null and st.has_method("set_powered"):
			st.set_powered(false)
		if st != null and st.has_method("set_table_unlocked"):
			st.set_table_unlocked(st == power_generator_station, false)
	_recompute_power_usage()
	if _floor_items_root != null:
		for fi in _floor_items_root.get_children():
			fi.queue_free()
	if _runners_root != null:
		for r in _runners_root.get_children():
			r.queue_free()
	_apply_hall_size(GameState.hall_level)
	_update_station_guidance()


func _acquire_station_for_placement(uid: String) -> Node3D:
	var tmpl: Node3D = _station_templates.get(uid, null)
	if tmpl == null:
		return null
	if not tmpl.visible:
		return tmpl
	var dup := tmpl.duplicate() as Node3D
	dup.name = "%s_%d" % [tmpl.name, _extra_stations.size() + 2]
	dup.set_meta("station_uid", uid)
	$Stations.add_child(dup)
	if dup.has_method("set_hud"):
		dup.set_hud(hud)
	if dup.has_method("set_table_unlocked"):
		dup.set_table_unlocked(false, false)
	_extra_stations.append({"uid": uid, "node": dup})
	return dup


func cancel_new_station_placement(station: Node3D) -> void:
	if station == null:
		return
	var uid := get_station_upgrade_id(station)
	if station.has_method("set_table_unlocked"):
		station.set_table_unlocked(false, false)
	for i in range(_extra_stations.size() - 1, -1, -1):
		if _extra_stations[i].get("node", null) == station:
			_extra_stations.remove_at(i)
			if is_instance_valid(station):
				station.queue_free()
			break
	if uid != "":
		var refund := GameState.cancel_table_purchase(uid)
		if refund > 0.0:
			GameState.action_feedback.emit("Bau abgebrochen (+%.0f € erstattet)" % refund, Color(0.85, 0.90, 1.0), false)
		else:
			GameState.toast_message.emit("Bau abgebrochen.")
	_update_station_guidance()


func _on_upgrade_purchased(id: String) -> void:
	var labels := {
		"buy_craft_table": "Basteltisch",
		"buy_print_table": "Drucktisch",
		"buy_cut_table": "Schneidetisch",
		"buy_punch_table": "Stanz-Station",
		"buy_sort_table": "Sortier- / QC-Tisch",
		"buy_grading_table": "Grading-Presse",
		"buy_holo_table": "Holo-Veredler",
		"buy_booster_table": "Booster-Tisch",
		"buy_jumbo_roll": "Jumbo-Papierrolle",
		"buy_offset_press": "Rollen-Offset-Presse",
		"buy_hydraulic_punch": "Hydraulik-Großstanze",
		"buy_basket": "Auffangkorb",
		"buy_splitter": "Fließband-Splitter",
		"buy_merger": "Fließband-Merger",
		"buy_generator": "Strom-Generator",
	}
	if labels.has(id):
		if hud.has_method("close_upgrade_panel"):
			hud.close_upgrade_panel()
		var st := _acquire_station_for_placement(id)
		if st != null:
			player.start_table_placement(st, str(labels[id]))
	elif id == "buy_conveyor":
		if hud.has_method("close_upgrade_panel"):
			hud.close_upgrade_panel()
		player.start_conveyor_placement(self)
	elif id == "buy_power_line":
		if hud.has_method("close_upgrade_panel"):
			hud.close_upgrade_panel()
		if player.has_method("start_power_line_placement"):
			player.start_power_line_placement(self)


func get_station_upgrade_id(station: Node) -> String:
	if station == null:
		return ""
	if station.has_meta("station_uid"):
		return str(station.get_meta("station_uid"))
	if station == paper_rack: return "paper_rack"
	if station == shipping_crate: return "shipping_crate"
	if station == truck_dock_station: return "truck_dock"
	if station == craft_station: return "buy_craft_table"
	if station == print_station: return "buy_print_table"
	if station == cut_station: return "buy_cut_table"
	if station == punch_station: return "buy_punch_table"
	if station == sort_station: return "buy_sort_table"
	if station == grading_station: return "buy_grading_table"
	if station == holo_station: return "buy_holo_table"
	if station == booster_station: return "buy_booster_table"
	if station == jumbo_roll_station: return "buy_jumbo_roll"
	if station == offset_press_station: return "buy_offset_press"
	if station == hydraulic_punch_station: return "buy_hydraulic_punch"
	if station == basket_station: return "buy_basket"
	if station == splitter_station: return "buy_splitter"
	if station == merger_station: return "buy_merger"
	if station == power_generator_station: return "buy_generator"
	return ""


func get_station_by_upgrade_id(upgrade_id: String) -> Node3D:
	match upgrade_id:
		"paper_rack": return paper_rack
		"shipping_crate": return shipping_crate
		"truck_dock": return truck_dock_station
		"buy_craft_table": return craft_station
		"buy_print_table": return print_station
		"buy_cut_table": return cut_station
		"buy_punch_table": return punch_station
		"buy_sort_table": return sort_station
		"buy_grading_table": return grading_station
		"buy_holo_table": return holo_station
		"buy_booster_table": return booster_station
		"buy_jumbo_roll": return jumbo_roll_station
		"buy_offset_press": return offset_press_station
		"buy_hydraulic_punch": return hydraulic_punch_station
		"buy_basket": return basket_station
		"buy_splitter": return splitter_station
		"buy_merger": return merger_station
		"buy_generator": return power_generator_station
	return null


func _get_all_placed_stations() -> Array[Node3D]:
	var list: Array[Node3D] = [jumbo_roll_station, shipping_crate]
	if truck_dock_station != null:
		list.append(truck_dock_station)
	for uid in _station_templates.keys():
		var st: Node3D = _station_templates[uid]
		if st != null and st.visible:
			list.append(st)
	for entry in _extra_stations:
		var st: Node3D = entry["node"]
		if st != null and is_instance_valid(st) and st.visible:
			list.append(st)
	return list


func get_workable_stations() -> Array[Node3D]:
	var res: Array[Node3D] = []
	for st in _get_all_placed_stations():
		if st.has_method("supports_intern") and st.supports_intern():
			res.append(st)
	return res


func get_all_placed_stations() -> Array[Node3D]:
	return _get_all_placed_stations()


func set_runner_route(intern_id: String, src: Node3D, dst: Node3D) -> void:
	if _runners_root == null or intern_id == "" or src == null or dst == null:
		return
	remove_runner_for_intern(intern_id)
	var r := RunnerInternScript.new()
	r.setup(intern_id, src, dst)
	_runners_root.add_child(r)


func remove_runner_for_intern(intern_id: String) -> void:
	if _runners_root == null or intern_id == "":
		return
	for r in _runners_root.get_children():
		if "intern_id" in r and str(r.intern_id) == intern_id:
			r.queue_free()


func remove_runners_for_station(station: Node) -> void:
	if _runners_root == null or station == null:
		return
	for r in _runners_root.get_children():
		if ("source_station" in r and r.source_station == station) or ("target_station" in r and r.target_station == station):
			r.queue_free()


func get_runner_route(intern_id: String) -> Dictionary:
	if _runners_root == null or intern_id == "":
		return {}
	for r in _runners_root.get_children():
		if is_instance_valid(r) and not r.is_queued_for_deletion() and "intern_id" in r and str(r.intern_id) == intern_id:
			return {"src": r.source_station, "dst": r.target_station}
	return {}


func export_layout_data() -> Dictionary:
	var placed := _get_all_placed_stations()
	var stations_arr: Array = []
	for st in placed:
		var uid := get_station_upgrade_id(st)
		if uid == "" or uid == "paper_rack" or uid == "buy_jumbo_roll" or uid == "shipping_crate" or uid == "truck_dock":
			continue
		var entry := {
			"uid": uid,
			"pos": [st.position.x, st.position.y, st.position.z],
			"rot_y": st.rotation.y,
		}
		if "assigned_intern_id" in st and str(st.assigned_intern_id) != "":
			entry["intern_id"] = str(st.assigned_intern_id)
		stations_arr.append(entry)
	var belts: Array = []
	if conveyors_root != null:
		for belt in conveyors_root.get_children():
			if belt == null or not is_instance_valid(belt):
				continue
			var si := placed.find(belt.source_station)
			var di := placed.find(belt.target_station)
			if si >= 0 and di >= 0:
				var wps: Array = []
				if "waypoints" in belt and belt.waypoints.size() > 0:
					for wp in belt.waypoints:
						wps.append([wp.x, wp.y, wp.z])
				if wps.is_empty():
					belts.append([si, di])
				else:
					belts.append([si, di, wps])
	var runners: Array = []
	if _runners_root != null:
		for r in _runners_root.get_children():
			if r == null or not is_instance_valid(r) or r.is_queued_for_deletion():
				continue
			var si := placed.find(r.source_station)
			var di := placed.find(r.target_station)
			if si >= 0 and di >= 0 and "intern_id" in r and str(r.intern_id) != "":
				runners.append({"intern_id": str(r.intern_id), "src": si, "dst": di})
	var pcables: Array = []
	if _power_cables_root != null:
		for c in _power_cables_root.get_children():
			if c == null or not is_instance_valid(c) or c.is_queued_for_deletion():
				continue
			var si := placed.find(c.source_station)
			var di := placed.find(c.target_station)
			if si >= 0 and di >= 0:
				pcables.append([si, di])
	return {"stations": stations_arr, "belt_indices": belts, "runner_routes": runners, "power_cables": pcables}


func _restore_saved_layout() -> void:
	if typeof(GameState.pending_layout_load) != TYPE_DICTIONARY or GameState.pending_layout_load.is_empty():
		return
	var saved_stations = GameState.pending_layout_load.get("stations", [])
	if typeof(saved_stations) == TYPE_ARRAY and (saved_stations as Array).size() > 0:
		for entry in saved_stations:
			if typeof(entry) != TYPE_DICTIONARY:
				continue
			var sd: Dictionary = entry
			var uid := str(sd.get("uid", ""))
			var st := _acquire_station_for_placement(uid)
			if st == null:
				continue
			var p = sd.get("pos", [])
			if typeof(p) == TYPE_ARRAY and (p as Array).size() == 3:
				st.position = Vector3(float(p[0]), float(p[1]), float(p[2]))
			st.rotation.y = float(sd.get("rot_y", st.rotation.y))
			if st.has_method("set_table_unlocked"):
				st.set_table_unlocked(true, false)
			var iid := str(sd.get("intern_id", ""))
			if iid != "" and st.has_method("set_assigned_intern"):
				st.set_assigned_intern(iid)
		var placed := _get_all_placed_stations()
		var saved_bi = GameState.pending_layout_load.get("belt_indices", [])
		if typeof(saved_bi) == TYPE_ARRAY:
			for pair in saved_bi:
				if typeof(pair) == TYPE_ARRAY and (pair as Array).size() >= 2:
					var si := int(pair[0])
					var di := int(pair[1])
					if si >= 0 and si < placed.size() and di >= 0 and di < placed.size():
						var src := placed[si]
						var dst := placed[di]
						if is_valid_conveyor_pair(src, dst):
							var wps: Array[Vector3] = []
							if (pair as Array).size() >= 3 and typeof(pair[2]) == TYPE_ARRAY:
								for wp_arr in pair[2]:
									if typeof(wp_arr) == TYPE_ARRAY and (wp_arr as Array).size() == 3:
										wps.append(Vector3(float(wp_arr[0]), float(wp_arr[1]), float(wp_arr[2])))
							add_conveyor(src, dst, -1.0, wps)
		var saved_runners = GameState.pending_layout_load.get("runner_routes", [])
		if typeof(saved_runners) == TYPE_ARRAY:
			for rr in saved_runners:
				if typeof(rr) == TYPE_DICTIONARY:
					var iid := str(rr.get("intern_id", ""))
					var si := int(rr.get("src", -1))
					var di := int(rr.get("dst", -1))
					if iid != "" and not GameState.get_intern(iid).is_empty() and si >= 0 and si < placed.size() and di >= 0 and di < placed.size():
						var src := placed[si]
						var dst := placed[di]
						if is_valid_conveyor_pair(src, dst):
							set_runner_route(iid, src, dst)
		var saved_pcables = GameState.pending_layout_load.get("power_cables", [])
		if typeof(saved_pcables) == TYPE_ARRAY:
			for pair in saved_pcables:
				if typeof(pair) == TYPE_ARRAY and (pair as Array).size() >= 2:
					var si := int(pair[0])
					var di := int(pair[1])
					if si >= 0 and si < placed.size() and di >= 0 and di < placed.size():
						var src := placed[si]
						var dst := placed[di]
						if is_generator_station(src) and dst.has_method("supports_power") and dst.supports_power():
							add_power_cable(src, dst, false)
		_recompute_power_usage()
		return

	# Legacy v1 layout restore
	var unlock_map := [
		["buy_craft_table", GameState.has_craft_table],
		["buy_print_table", GameState.has_print_table],
		["buy_cut_table", GameState.has_cut_table],
		["buy_punch_table", GameState.has_punch_table],
		["buy_sort_table", GameState.has_sort_table],
		["buy_holo_table", GameState.has_holo_table],
		["buy_booster_table", GameState.has_booster_table],
	]
	var saved_tables: Dictionary = GameState.pending_layout_load.get("tables", {})
	for entry in unlock_map:
		var uid: String = entry[0]
		var unlocked: bool = entry[1]
		var st := get_station_by_upgrade_id(uid)
		if st != null and unlocked:
			if saved_tables.has(uid) and typeof(saved_tables[uid]) == TYPE_DICTIONARY:
				var td: Dictionary = saved_tables[uid]
				var p = td.get("pos", [])
				if typeof(p) == TYPE_ARRAY and p.size() == 3:
					st.position = Vector3(float(p[0]), float(p[1]), float(p[2]))
				st.rotation.y = float(td.get("rot_y", st.rotation.y))
			if st.has_method("set_table_unlocked"):
				st.set_table_unlocked(true, false)
	var saved_belts = GameState.pending_layout_load.get("belts", [])
	if typeof(saved_belts) == TYPE_ARRAY:
		for pair in saved_belts:
			if typeof(pair) == TYPE_ARRAY and pair.size() == 2:
				var src := get_station_by_upgrade_id(str(pair[0]))
				var dst := get_station_by_upgrade_id(str(pair[1]))
				if is_valid_conveyor_pair(src, dst):
					add_conveyor(src, dst)


func rebuild_conveyors_for(station: Node) -> void:
	rebuild_power_cables_for(station)
	if conveyors_root == null:
		return
	for belt in conveyors_root.get_children():
		if belt.source_station == station or belt.target_station == station:
			if belt.has_method("rebuild_geometry"):
				belt.rebuild_geometry()


func remove_conveyor(belt: Node) -> void:
	if belt == null or not is_instance_valid(belt):
		return
	var refund := float(belt.build_cost) if "build_cost" in belt else GameState.CONVEYOR_TILE_COST * 2.0
	belt.queue_free()
	GameState.refund_conveyor(refund)


func remove_conveyors_for(station: Node) -> int:
	remove_runners_for_station(station)
	remove_power_cables_for(station)
	if conveyors_root == null:
		return 0
	var removed := 0
	for belt in conveyors_root.get_children():
		if belt.source_station == station or belt.target_station == station:
			var refund := float(belt.build_cost) if "build_cost" in belt else GameState.CONVEYOR_TILE_COST * 2.0
			belt.queue_free()
			GameState.refund_conveyor(refund)
			removed += 1
	return removed


func is_generator_station(station: Node) -> bool:
	return get_station_upgrade_id(station) == "buy_generator"


func find_nearest_generator(world_pos: Vector3) -> Node3D:
	var best: Node3D = null
	var best_d := 1e9
	for st in _get_all_placed_stations():
		if is_generator_station(st) and st.visible:
			var d := st.global_position.distance_squared_to(world_pos)
			if d < best_d:
				best_d = d
				best = st
	return best


func get_power_cable_for_station(station: Node) -> Node:
	if _power_cables_root == null or station == null:
		return null
	for c in _power_cables_root.get_children():
		if is_instance_valid(c) and not c.is_queued_for_deletion() and c.target_station == station:
			return c
	return null


func add_power_cable(src_gen: Node3D, dst_station: Node3D, charge_cost: bool = true) -> bool:
	if _power_cables_root == null or src_gen == null or dst_station == null:
		return false
	if not is_generator_station(src_gen) or not dst_station.has_method("supports_power") or not dst_station.supports_power():
		return false
	if get_power_cable_for_station(dst_station) != null:
		return false
	var kw := int(dst_station.get_power_kw()) if dst_station.has_method("get_power_kw") else 2
	if charge_cost:
		if GameState.get_power_used_kw() + kw > GameState.get_power_capacity_kw():
			GameState.play_error_sfx()
			GameState.action_feedback.emit("Nicht genug Strom (%d/%d kW)! Mehr Generatoren oder Netz-Trafo bauen." % [GameState.get_power_used_kw() + kw, GameState.get_power_capacity_kw()], Color(1.0, 0.45, 0.32), false)
			return false
		if GameState.money < GameState.POWER_CABLE_COST:
			GameState.play_error_sfx()
			GameState.toast_message.emit("Benötigt %.0f € für Stromkabel!" % GameState.POWER_CABLE_COST)
			return false
		GameState.money = snappedf(GameState.money - GameState.POWER_CABLE_COST, 0.1)
	var cable := PowerCableScript.new()
	cable.setup(src_gen, dst_station, GameState.POWER_CABLE_COST)
	_power_cables_root.add_child(cable)
	if dst_station.has_method("set_powered"):
		dst_station.set_powered(true)
	_recompute_power_usage()
	return true


func remove_power_cable(cable: Node, refund: bool = true) -> void:
	if cable == null or not is_instance_valid(cable):
		return
	var dst: Node = cable.target_station if "target_station" in cable else null
	var cost := float(cable.cost_paid) if "cost_paid" in cable else GameState.POWER_CABLE_COST
	cable.queue_free()
	if dst != null and is_instance_valid(dst) and dst.has_method("set_powered"):
		dst.set_powered(false)
	if refund:
		GameState.refund_power_cable(cost)
	_recompute_power_usage()


func remove_power_cables_for(station: Node) -> void:
	if _power_cables_root == null or station == null:
		return
	for c in _power_cables_root.get_children():
		if is_instance_valid(c) and (c.source_station == station or c.target_station == station):
			remove_power_cable(c, true)


func rebuild_power_cables_for(station: Node) -> void:
	if _power_cables_root == null or station == null:
		return
	for c in _power_cables_root.get_children():
		if is_instance_valid(c) and (c.source_station == station or c.target_station == station):
			if c.has_method("rebuild_mesh"):
				c.rebuild_mesh()


func toggle_power_for_station(station: Node3D) -> bool:
	if station == null or not station.has_method("supports_power") or not station.supports_power():
		return false
	var existing := get_power_cable_for_station(station)
	if existing != null:
		remove_power_cable(existing, true)
		GameState.play_pickup_sfx()
		GameState.action_feedback.emit("%s vom Stromnetz getrennt (+%.0f €)." % [station.station_name, GameState.POWER_CABLE_COST], Color(0.95, 0.78, 0.45), false)
		return true
	var gen := find_nearest_generator(station.global_position)
	if gen == null:
		GameState.play_error_sfx()
		GameState.toast_message.emit("Kein Strom-Generator vorhanden!")
		return false
	if add_power_cable(gen, station, true):
		GameState.play_success_sfx()
		var kw := int(station.get_power_kw()) if station.has_method("get_power_kw") else 2
		GameState.action_feedback.emit("%s eingesteckt! (-%d kW, Auto-Betrieb aktiv ⚡)" % [station.station_name, kw], Color(0.25, 0.92, 1.0), true)
		return true
	return false


func _recompute_power_usage() -> void:
	var total := 0
	if _power_cables_root != null:
		for c in _power_cables_root.get_children():
			if is_instance_valid(c) and not c.is_queued_for_deletion() and c.target_station != null and is_instance_valid(c.target_station):
				var dst: Node = c.target_station
				total += int(dst.get_power_kw()) if dst.has_method("get_power_kw") else 2
	GameState.set_power_used_kw(total)


func is_valid_conveyor_source(station: Node) -> bool:
	var uid := get_station_upgrade_id(station)
	return uid in ["paper_rack", "buy_jumbo_roll", "buy_print_table", "buy_offset_press", "buy_cut_table", "buy_punch_table", "buy_hydraulic_punch", "buy_sort_table", "buy_grading_table", "buy_holo_table", "buy_booster_table", "buy_splitter", "buy_merger"]


func is_valid_conveyor_pair(src: Node, dst: Node) -> bool:
	if src == null or dst == null or src == dst:
		return false
	var su := get_station_upgrade_id(src)
	var du := get_station_upgrade_id(dst)
	if not dst.visible:
		return false
	if du in ["buy_splitter", "buy_merger"] and is_valid_conveyor_source(src):
		return true
	if su in ["buy_splitter", "buy_merger"]:
		return du in ["buy_print_table", "buy_offset_press", "buy_cut_table", "buy_punch_table", "buy_hydraulic_punch", "buy_sort_table", "buy_grading_table", "buy_holo_table", "buy_booster_table", "shipping_crate", "truck_dock", "buy_splitter", "buy_merger"]
	match su:
		"paper_rack", "buy_jumbo_roll":
			return du in ["buy_print_table", "buy_offset_press"]
		"buy_print_table", "buy_offset_press":
			return du in ["buy_cut_table", "buy_hydraulic_punch"]
		"buy_cut_table":
			return du in ["buy_punch_table", "buy_hydraulic_punch"]
		"buy_punch_table", "buy_hydraulic_punch":
			return du in ["shipping_crate", "buy_sort_table", "buy_grading_table", "buy_holo_table", "buy_booster_table"]
		"buy_sort_table":
			return du in ["shipping_crate", "buy_grading_table", "buy_holo_table", "buy_booster_table"]
		"buy_holo_table":
			return du in ["shipping_crate", "buy_grading_table", "buy_booster_table"]
		"buy_grading_table":
			return du in ["shipping_crate", "buy_booster_table"]
		"buy_booster_table":
			return du in ["shipping_crate", "truck_dock"]
	return false


func add_conveyor(src: Node3D, dst: Node3D, p_cost: float = -1.0, p_waypoints: Array[Vector3] = []) -> void:
	var su := get_station_upgrade_id(src)
	var item_t: int = GameState.ItemType.RAW_SHEET
	match su:
		"buy_print_table", "buy_offset_press":
			item_t = GameState.ItemType.UNCUT_SHEET
		"buy_cut_table":
			item_t = GameState.ItemType.CARD_STRIP
		"buy_punch_table", "buy_hydraulic_punch", "buy_sort_table", "buy_grading_table", "buy_holo_table":
			item_t = GameState.ItemType.FINISHED_CARD
		"buy_booster_table":
			item_t = GameState.ItemType.BOOSTER_PACK
	var belt := ConveyorBeltScript.new()
	belt.setup(src, dst, item_t, p_cost, p_waypoints)
	conveyors_root.add_child(belt)


func _update_station_guidance() -> void:
	var target: Node = null
	match GameState.held_type:
		GameState.ItemType.NONE:
			if punch_station.visible and punch_station.get_output_count() > 0:
				target = punch_station
			elif cut_station.visible and cut_station.get_output_count() > 0:
				target = cut_station
			elif print_station.visible and print_station.get_output_count() > 0:
				target = print_station
			else:
				target = jumbo_roll_station
		GameState.ItemType.RAW_SHEET:
			if print_station.visible:
				target = print_station
			elif craft_station.visible:
				target = craft_station
		GameState.ItemType.UNCUT_SHEET:
			if cut_station.visible:
				target = cut_station
			elif craft_station.visible:
				target = craft_station
		GameState.ItemType.CARD_STRIP:
			if punch_station.visible:
				target = punch_station
			elif craft_station.visible:
				target = craft_station
		GameState.ItemType.FINISHED_CARD:
			if holo_station != null and holo_station.visible:
				target = holo_station
			elif booster_station.visible:
				target = booster_station
			else:
				target = shipping_crate
		GameState.ItemType.BOOSTER_PACK:
			target = shipping_crate

	for s in [jumbo_roll_station, craft_station, print_station, cut_station, punch_station, sort_station, holo_station, booster_station, shipping_crate, terminal_station, card_terminal_station]:
		if s != null and s.has_method("set_guided"):
			s.set_guided(s == target)


func _spawn_floating_money(amount: float, world_pos: Vector3) -> void:
	var lbl := Label3D.new()
	lbl.text = "+%.1f €" % amount
	lbl.modulate = Color(1.0, 0.88, 0.22)
	lbl.outline_size = 8
	lbl.outline_color = Color(0.06, 0.05, 0.01, 0.92)
	lbl.font_size = 58
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position = world_pos
	add_child(lbl)
	var tw := create_tween()
	tw.tween_property(lbl, "position:y", world_pos.y + 1.25, 1.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 1.15).set_delay(0.25)
	tw.tween_callback(lbl.queue_free)


func _spawn_floating_jackpot(title: String, bonus: float, world_pos: Vector3) -> void:
	var lbl := Label3D.new()
	lbl.text = "★ %s ★\n+%.1f €" % [title, bonus]
	lbl.modulate = Color(1.0, 0.88, 0.22)
	lbl.outline_size = 8
	lbl.font_size = 58
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position = world_pos + Vector3(0, 0.4, 0)
	add_child(lbl)
	var tw := create_tween()
	tw.tween_property(lbl, "position:y", world_pos.y + 1.85, 1.7)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 1.7)
	tw.tween_callback(lbl.queue_free)


func _refresh_wall_gallery() -> void:
	if _wall_gallery == null:
		return
	for c in _wall_gallery.get_children():
		c.queue_free()
	var designs := GameState.card_designs
	if designs.is_empty():
		return
	var slots := [-2.75, -1.65, -0.55, 0.55, 1.65, 2.75]
	var count := mini(slots.size(), designs.size())
	var frame_mat := StandardMaterial3D.new()
	frame_mat.albedo_color = Color(0.28, 0.20, 0.12)
	frame_mat.roughness = 0.65
	var gold_frame_mat := StandardMaterial3D.new()
	gold_frame_mat.albedo_color = Color(0.88, 0.72, 0.22)
	gold_frame_mat.metallic = 0.6
	gold_frame_mat.roughness = 0.3

	var hz := GameState.get_hall_size().y * 0.5
	for i in range(count):
		var d: Dictionary = designs[designs.size() - 1 - i]
		var cid := int(d.get("id", 1))
		var rarity := str(d.get("rarity", "Common"))
		var holder := Node3D.new()
		holder.position = Vector3(slots[i], 2.15, -hz + 0.18)
		_wall_gallery.add_child(holder)

		var frame := MeshInstance3D.new()
		var fm := BoxMesh.new()
		fm.size = Vector3(0.68, 0.94, 0.04)
		frame.mesh = fm
		frame.material_override = gold_frame_mat if rarity in ["Legendary", "Mythic"] else frame_mat
		holder.add_child(frame)

		var card_face := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(0.56, 0.80)
		card_face.mesh = pm
		card_face.rotation.x = PI * 0.5
		card_face.position = Vector3(0, 0, 0.024)
		var tex := GameState.get_card_texture_for(cid)
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = tex
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		card_face.material_override = mat
		holder.add_child(card_face)


func _refresh_world_accumulation() -> void:
	var sig := "%d_%d_%d" % [GameState.card_designs.size(), GameState.active_card_id, GameState.total_jackpots]
	if sig != _last_gallery_sig:
		_last_gallery_sig = sig
		_refresh_wall_gallery()
	if _shipping_pallets == null:
		return
	var total_units := GameState.total_cards_sold + GameState.total_boosters_sold * 5
	var target_boxes := clampi(int(floor(float(total_units) / 4.0)), 0, 36)
	if target_boxes == _last_pallet_boxes:
		return
	_last_pallet_boxes = target_boxes
	for c in _shipping_pallets.get_children():
		c.queue_free()
	if target_boxes <= 0:
		return

	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_color = Color(0.52, 0.38, 0.22)
	var box_colors := [
		Color(0.76, 0.58, 0.34),
		Color(0.24, 0.52, 0.82),
		Color(0.84, 0.68, 0.22),
		Color(0.68, 0.28, 0.42),
	]
	var pallet_count := 1 if target_boxes <= 18 else 2
	for p_idx in range(pallet_count):
		var pallet := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(1.25, 0.12, 0.95)
		pallet.mesh = pm
		pallet.position = Vector3(0.0, 0.06, float(p_idx) * 1.15)
		pallet.material_override = wood_mat
		_shipping_pallets.add_child(pallet)

	for b in range(target_boxes):
		var p_idx := 0 if b < 18 else 1
		var local_b := b % 18
		var layer := int(local_b / 6)
		var slot := local_b % 6
		var col := slot % 3
		var row := int(slot / 3)
		var box := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.36, 0.24, 0.38)
		box.mesh = bm
		box.position = Vector3(
			-0.38 + float(col) * 0.38,
			0.24 + float(layer) * 0.25,
			float(p_idx) * 1.15 + (-0.21 + float(row) * 0.42)
		)
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = box_colors[b % box_colors.size()]
		box.material_override = bmat
		_shipping_pallets.add_child(box)


func _on_peer_pose_received(peer_id: int, data: Dictionary) -> void:
	if _remote_players_root == null:
		return
	var rp: Node3D = _remote_players.get(peer_id, null)
	if rp == null or not is_instance_valid(rp):
		var info: Dictionary = NetworkManager.peers.get(peer_id, {})
		rp = RemotePlayerScript.new()
		rp.name = "RemotePlayer_%d" % peer_id
		rp.setup(peer_id, str(info.get("name", "Spieler %d" % peer_id)), info.get("color", Color(0.3, 0.78, 1.0)))
		_remote_players_root.add_child(rp)
		_remote_players[peer_id] = rp
	rp.apply_pose(data)


func _on_peer_removed(peer_id: int) -> void:
	var rp: Node3D = _remote_players.get(peer_id, null)
	if rp != null and is_instance_valid(rp):
		rp.queue_free()
	_remote_players.erase(peer_id)


func export_station_buffers() -> Dictionary:
	var out: Dictionary = {}
	var placed := _get_all_placed_stations()
	for i in range(placed.size()):
		var st := placed[i]
		if st == null or not is_instance_valid(st):
			continue
		var entry: Dictionary = {}
		if "input_buffer" in st:
			if typeof(st.input_buffer) == TYPE_INT:
				entry["in_i"] = int(st.input_buffer)
			elif st.input_buffer is Array:
				entry["in"] = (st.input_buffer as Array).duplicate(true)
		if "output_buffer" in st and st.output_buffer is Array:
			entry["out"] = (st.output_buffer as Array).duplicate(true)
		if "common_buffer" in st and st.common_buffer is Array:
			entry["com"] = (st.common_buffer as Array).duplicate(true)
		if "rare_buffer" in st and st.rare_buffer is Array:
			entry["rar"] = (st.rare_buffer as Array).duplicate(true)
		if "items" in st and st.items is Array:
			entry["items"] = (st.items as Array).duplicate(true)
		if "is_jammed" in st:
			entry["jam"] = bool(st.is_jammed)
		if not entry.is_empty():
			out[str(i)] = entry
	return out


func _copy_dict_array(target: Array[Dictionary], src: Variant) -> void:
	if not (src is Array):
		return
	target.clear()
	for item in (src as Array):
		if item is Dictionary:
			target.append((item as Dictionary).duplicate(true))


func apply_station_buffers(bufs: Dictionary) -> void:
	if bufs.is_empty():
		return
	var placed := _get_all_placed_stations()
	for i in range(placed.size()):
		var k := str(i)
		if not bufs.has(k):
			continue
		var st := placed[i]
		if st == null or not is_instance_valid(st):
			continue
		var entry: Dictionary = bufs[k]
		if "input_buffer" in st:
			if typeof(st.input_buffer) == TYPE_INT and entry.has("in_i"):
				st.input_buffer = int(entry["in_i"])
			elif st.input_buffer is Array and entry.has("in"):
				_copy_dict_array(st.input_buffer, entry["in"])
		if "output_buffer" in st and st.output_buffer is Array and entry.has("out"):
			_copy_dict_array(st.output_buffer, entry["out"])
		if "common_buffer" in st and st.common_buffer is Array and entry.has("com"):
			_copy_dict_array(st.common_buffer, entry["com"])
		if "rare_buffer" in st and st.rare_buffer is Array and entry.has("rar"):
			_copy_dict_array(st.rare_buffer, entry["rar"])
		if "items" in st and st.items is Array and entry.has("items"):
			_copy_dict_array(st.items, entry["items"])
		if "is_jammed" in st and entry.has("jam"):
			st.is_jammed = bool(entry["jam"])
		if st.has_method("_refresh_stacks"):
			st._refresh_stacks()
		elif st.has_method("_refresh_visuals"):
			st._refresh_visuals()


func _clear_dynamic_layout() -> void:
	if conveyors_root != null:
		for belt in conveyors_root.get_children():
			conveyors_root.remove_child(belt)
			belt.queue_free()
	for extra in _extra_stations:
		var st: Node3D = extra.get("node", null)
		if st != null and is_instance_valid(st):
			if st.get_parent() != null:
				st.get_parent().remove_child(st)
			st.queue_free()
	_extra_stations.clear()
	for uid in _station_templates.keys():
		var tmpl: Node3D = _station_templates[uid]
		if tmpl != null and is_instance_valid(tmpl) and tmpl.has_method("set_table_unlocked"):
			tmpl.set_table_unlocked(false, false)


func _on_network_snapshot_received(state_dict: Dictionary, station_buffers: Dictionary) -> void:
	GameState.import_state_dict(state_dict, true)
	var layout_var = state_dict.get("layout", {})
	var layout_json := JSON.stringify(layout_var)
	var is_placing_table := (player != null and player.get("_placing_station") != null)
	if not is_placing_table and layout_json != _last_synced_layout_json and typeof(layout_var) == TYPE_DICTIONARY:
		_last_synced_layout_json = layout_json
		_clear_dynamic_layout()
		GameState.pending_layout_load = layout_var
		_restore_saved_layout()
	apply_station_buffers(station_buffers)
	_update_station_guidance()
	_refresh_wall_gallery()
	_refresh_world_accumulation()


func _on_remote_event_received(event_type: String, _payload: Dictionary) -> void:
	if event_type == "request_host_sync" and NetworkManager.is_host:
		NetworkManager.broadcast_state_snapshot(0)

