extends "res://scripts/station_base.gd"

const TERMINAL_GLB_PATH := "res://assets/models/terminal_station.glb"

var _hud: Node = null


func _ready() -> void:
	super._ready()
	station_name = "Upgrade-Terminal"
	_apply_3d_model()


func _apply_3d_model() -> void:
	if not ResourceLoader.exists(TERMINAL_GLB_PATH):
		return
	var scene := load(TERMINAL_GLB_PATH) as PackedScene
	if scene == null:
		return
	var root := scene.instantiate()
	if root == null:
		return

	for old_name in ["TableTop", "MonitorStand", "MonitorFrame", "MonitorScreen"]:
		var old_node := get_node_or_null(old_name) as Node3D
		if old_node != null:
			old_node.visible = false

	root.name = "TerminalModel"
	root.position = Vector3(0.0, -0.425, 0.0)
	add_child(root)

	var first_mesh := _find_first_mesh(root)
	if first_mesh != null:
		_highlight_mesh = first_mesh
		if first_mesh.mesh != null and first_mesh.mesh.get_surface_count() > 0:
			var base_mat := first_mesh.mesh.surface_get_material(0)
			if base_mat is StandardMaterial3D:
				first_mesh.set_surface_override_material(0, (base_mat as StandardMaterial3D).duplicate())


func _find_first_mesh(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D:
		return node as MeshInstance3D
	for child in node.get_children():
		var found := _find_first_mesh(child)
		if found != null:
			return found
	return null


func set_hud(hud_node: Node) -> void:
	_hud = hud_node


func get_prompt() -> String:
	return "[E / Klick] Upgrade-Terminal öffnen (Gebäude-Upgrades & Edition)"


func on_interact(_player_ref) -> void:
	if _hud != null and _hud.has_method("open_upgrade_panel"):
		GameState.play_pickup_sfx()
		pulse_feedback(Color(0.25, 0.85, 1.0))
		_hud.open_upgrade_panel()
