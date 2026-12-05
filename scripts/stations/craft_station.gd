extends "res://scripts/station_base.gd"

const Craft3DRigScript = preload("res://scripts/craft_3d_rig.gd")
const CRAFT_TABLE_GLB := "res://assets/models/craft_table.glb"

@onready var status_label: Label3D = $StatusLabel
@onready var pencil_prop: MeshInstance3D = $PencilProp
@onready var scissors_prop: MeshInstance3D = $ScissorsProp

var _hud: Node = null
var _craft_rig: Node3D = null


func _ready() -> void:
	super._ready()
	station_name = "Basteltisch"
	var model := apply_glb_model(CRAFT_TABLE_GLB, -0.425, ["TableTop", "CuttingMat"])
	attach_glb_part(model, "PencilPart", pencil_prop, true)
	attach_glb_part(model, "ScissorsPart", scissors_prop, true)
	_craft_rig = Craft3DRigScript.new()
	_craft_rig.position = Vector3(0.0, 0.445, 0.0)
	add_child(_craft_rig)
	set_table_unlocked(false, false)
	configure_status_label(status_label)
	_update_status_label()


func get_craft_rig() -> Node3D:
	return _craft_rig


func set_hud(hud_node: Node) -> void:
	_hud = hud_node


func _update_status_label() -> void:
	if status_label != null:
		status_label.visible = false


func get_prompt() -> String:
	var info := GameState.get_table_craft_info()
	if info.get("possible", false):
		return "[E / Klick] %s" % str(info["label"])
	return "Basteltisch (Rohbogen, Druckbogen oder Streifen mitbringen)"


func on_interact(player) -> void:
	var info := GameState.get_table_craft_info()
	if not info.get("possible", false):
		GameState.play_error_sfx()
		pulse_feedback(Color(1.0, 0.35, 0.3))
		if GameState.held_type == GameState.ItemType.FINISHED_CARD:
			GameState.toast_message.emit("Fertige Karten gehören in die Versandkiste!")
		else:
			GameState.toast_message.emit("Hol dir erst einen Rohbogen vom Regal!")
		return
	if pencil_prop != null:
		pencil_prop.visible = false
	if scissors_prop != null:
		scissors_prop.visible = false
	if camera_anchor != null:
		player.enter_station_camera(self, camera_anchor.global_transform)
	else:
		player.enter_station(self)
	if _hud != null and _hud.has_method("open_table_craft_modal"):
		_hud.open_table_craft_modal(self)


func on_exit_station() -> void:
	super.on_exit_station()
	if _craft_rig != null and _craft_rig.has_method("stop_craft"):
		_craft_rig.stop_craft()
	if pencil_prop != null:
		pencil_prop.visible = true
	if scissors_prop != null:
		scissors_prop.visible = true
	if _hud != null and _hud.has_method("close_craft_modal_from_station"):
		_hud.close_craft_modal_from_station()
