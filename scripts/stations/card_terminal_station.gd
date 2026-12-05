extends "res://scripts/station_base.gd"

const CARD_TERMINAL_GLB := "res://assets/models/card_terminal.glb"

var _hud: Node = null


func _ready() -> void:
	super._ready()
	station_name = "Karten-Archiv"
	apply_glb_model(CARD_TERMINAL_GLB, -0.425, ["TableTop", "MonitorStand", "MonitorFrame", "MonitorScreen"])


func set_hud(hud_node: Node) -> void:
	_hud = hud_node


func get_prompt() -> String:
	return "[E / Klick] Karten-Archiv öffnen (%d Motive)" % GameState.card_designs.size()


func on_interact(_player_ref) -> void:
	if _hud != null and _hud.has_method("open_card_catalog"):
		GameState.play_pickup_sfx()
		pulse_feedback(Color(0.98, 0.78, 0.22))
		_hud.open_card_catalog()
