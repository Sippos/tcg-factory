extends "res://scripts/station_base.gd"

var _handle_pivot: Node3D = null
var _beacon_mat: StandardMaterial3D = null
var _status_lbl: Label3D = null


func _ready() -> void:
	station_name = "OVERDRIVE-HEBEL"
	_build_visuals()
	super._ready()
	var model := apply_glb_model("res://assets/models/overdrive_lever.glb", 0.0, ["TableTop", "TopPlate"])
	if model != null and _handle_pivot != null:
		var lh := model.get_node_or_null("LeverHandle") as MeshInstance3D
		if lh != null and lh.mesh != null:
			for ch in _handle_pivot.get_children():
				if ch is MeshInstance3D:
					(ch as MeshInstance3D).visible = false
			var handle_mesh := MeshInstance3D.new()
			handle_mesh.mesh = lh.mesh
			_handle_pivot.add_child(handle_mesh)
			lh.visible = false
	GameState.overdrive_changed.connect(_on_overdrive_changed)
	GameState.state_changed.connect(_refresh_label)
	_refresh_label()


func _build_visuals() -> void:
	var col := CollisionShape3D.new()
	var cs := BoxShape3D.new()
	cs.size = Vector3(0.55, 1.1, 0.55)
	col.shape = cs
	col.position = Vector3(0, 0.55, 0)
	add_child(col)

	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.48, 0.85, 0.48)
	base.mesh = bm
	base.position = Vector3(0, 0.425, 0)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.22, 0.24, 0.28)
	bmat.metallic = 0.4
	base.material_override = bmat
	base.name = "TableTop"
	add_child(base)

	var top_plate := MeshInstance3D.new()
	top_plate.name = "TopPlate"
	var tpm := BoxMesh.new()
	tpm.size = Vector3(0.40, 0.05, 0.40)
	top_plate.mesh = tpm
	top_plate.position = Vector3(0, 0.87, 0)
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color(0.85, 0.35, 0.12)
	top_plate.material_override = tmat
	add_child(top_plate)

	_handle_pivot = Node3D.new()
	_handle_pivot.position = Vector3(0, 0.90, 0)
	_handle_pivot.rotation_degrees = Vector3(-28, 0, 0)
	add_child(_handle_pivot)

	var shaft := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.025
	sm.bottom_radius = 0.025
	sm.height = 0.44
	shaft.mesh = sm
	shaft.position = Vector3(0, 0.22, 0)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.75, 0.78, 0.82)
	smat.metallic = 0.7
	shaft.material_override = smat
	_handle_pivot.add_child(shaft)

	var knob := MeshInstance3D.new()
	var km := SphereMesh.new()
	km.radius = 0.065
	knob.mesh = km
	knob.position = Vector3(0, 0.45, 0)
	_beacon_mat = StandardMaterial3D.new()
	_beacon_mat.albedo_color = Color(1.0, 0.32, 0.12)
	_beacon_mat.emission_enabled = true
	_beacon_mat.emission = Color(0.95, 0.25, 0.08)
	_beacon_mat.emission_energy_multiplier = 1.4
	knob.material_override = _beacon_mat
	_handle_pivot.add_child(knob)

	_status_lbl = Label3D.new()
	_status_lbl.position = Vector3(0, 1.45, 0)
	add_child(_status_lbl)
	configure_status_label(_status_lbl)


func _process(delta: float) -> void:
	super._process(delta)
	if GameState.overdrive_timer > 0.0 or GameState.overdrive_cooldown > 0.0:
		_refresh_label()


func _on_overdrive_changed(active: bool) -> void:
	if _handle_pivot != null:
		var tw := create_tween()
		tw.tween_property(_handle_pivot, "rotation_degrees:x", 32.0 if active else -28.0, 0.25).set_trans(Tween.TRANS_BACK)
	if _beacon_mat != null:
		_beacon_mat.emission = Color(1.0, 0.65, 0.12) if active else Color(0.95, 0.25, 0.08)
		_beacon_mat.emission_energy_multiplier = 2.6 if active else 1.2
	_refresh_label()


func _refresh_label() -> void:
	var active := GameState.overdrive_timer > 0.0
	var txt := "⚡ 2.0x · %ds" % int(ceilf(GameState.overdrive_timer)) if active else ""
	set_status_alert(_status_lbl, active, txt, Color(1.0, 0.72, 0.22))


func get_prompt() -> String:
	if GameState.overdrive_timer > 0.0:
		return "OVERDRIVE läuft noch %ds!" % int(ceilf(GameState.overdrive_timer))
	if GameState.overdrive_cooldown > 0.0:
		return "Overdrive lädt (%ds)..." % int(ceilf(GameState.overdrive_cooldown))
	return "[E / Klick] OVERDRIVE ziehen (2.0x Tempo für 18s!)"


func on_interact(_player_ref) -> void:
	if GameState.activate_overdrive():
		pulse_feedback(Color(1.0, 0.55, 0.15))
	else:
		GameState.play_error_sfx()
		GameState.toast_message.emit(get_prompt())
