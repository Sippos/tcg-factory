extends "res://scripts/station_base.gd"

var _core_mat: StandardMaterial3D = null
var _led_mat: StandardMaterial3D = null
var _status_label: Label3D = null
var _pulse_time: float = 0.0
var _coil_rings: Array[MeshInstance3D] = []


func _ready() -> void:
	station_name = "Strom-Generator"
	_build_generator_model()
	super._ready()
	if GameState.has_signal("state_changed"):
		GameState.state_changed.connect(_refresh_status)
	_refresh_status()


func _build_generator_model() -> void:
	# Collision box for raycasting & player collision
	if get_node_or_null("CollisionShape3D") == null:
		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(1.25, 1.35, 0.95)
		col.shape = box
		col.position = Vector3(0.0, 0.675, 0.0)
		add_child(col)

	var metal_dark := StandardMaterial3D.new()
	metal_dark.albedo_color = Color(0.14, 0.17, 0.22)
	metal_dark.metallic = 0.72
	metal_dark.roughness = 0.38

	var housing_mat := StandardMaterial3D.new()
	housing_mat.albedo_color = Color(0.20, 0.28, 0.36)
	housing_mat.metallic = 0.55
	housing_mat.roughness = 0.42

	var hazard_mat := StandardMaterial3D.new()
	hazard_mat.albedo_color = Color(0.95, 0.72, 0.12)
	hazard_mat.roughness = 0.45

	var copper_mat := StandardMaterial3D.new()
	copper_mat.albedo_color = Color(0.82, 0.46, 0.22)
	copper_mat.metallic = 0.85
	copper_mat.roughness = 0.28

	_core_mat = StandardMaterial3D.new()
	_core_mat.albedo_color = Color(0.18, 0.85, 1.0)
	_core_mat.emission_enabled = true
	_core_mat.emission = Color(0.15, 0.82, 1.0)
	_core_mat.emission_energy_multiplier = 1.6
	_core_mat.roughness = 0.2

	_led_mat = StandardMaterial3D.new()
	_led_mat.albedo_color = Color(0.25, 0.95, 0.55)
	_led_mat.emission_enabled = true
	_led_mat.emission = Color(0.25, 0.95, 0.55)
	_led_mat.emission_energy_multiplier = 1.8

	# Heavy base plinth
	var plinth := MeshInstance3D.new()
	plinth.name = "TableTop"
	var plinth_m := BoxMesh.new()
	plinth_m.size = Vector3(1.26, 0.14, 0.96)
	plinth.mesh = plinth_m
	plinth.position = Vector3(0.0, 0.07, 0.0)
	plinth.set_surface_override_material(0, metal_dark)
	add_child(plinth)

	# Hazard trim strip
	var trim := MeshInstance3D.new()
	var trim_m := BoxMesh.new()
	trim_m.size = Vector3(1.28, 0.04, 0.98)
	trim.mesh = trim_m
	trim.position = Vector3(0.0, 0.15, 0.0)
	trim.set_surface_override_material(0, hazard_mat)
	add_child(trim)

	# Main turbine / transformer housing
	var body := MeshInstance3D.new()
	var body_m := BoxMesh.new()
	body_m.size = Vector3(1.04, 0.72, 0.78)
	body.mesh = body_m
	body.position = Vector3(0.0, 0.53, 0.0)
	body.set_surface_override_material(0, housing_mat)
	add_child(body)

	# Side cooling radiator fins (left & right)
	for side in [-1.0, 1.0]:
		for i in range(4):
			var fin := MeshInstance3D.new()
			var fin_m := BoxMesh.new()
			fin_m.size = Vector3(0.08, 0.48, 0.10)
			fin.mesh = fin_m
			fin.position = Vector3(side * 0.55, 0.52, -0.24 + float(i) * 0.16)
			fin.set_surface_override_material(0, metal_dark)
			add_child(fin)

	# Glowing central power core cylinder
	var core := MeshInstance3D.new()
	var core_m := CylinderMesh.new()
	core_m.top_radius = 0.14
	core_m.bottom_radius = 0.14
	core_m.height = 0.44
	core.mesh = core_m
	core.position = Vector3(0.0, 1.08, -0.10)
	core.set_surface_override_material(0, _core_mat)
	add_child(core)

	# Twin copper HV insulator coils
	for side in [-1.0, 1.0]:
		var coil := MeshInstance3D.new()
		var coil_m := CylinderMesh.new()
		coil_m.top_radius = 0.075
		coil_m.bottom_radius = 0.095
		coil_m.height = 0.36
		coil.mesh = coil_m
		coil.position = Vector3(side * 0.32, 1.06, -0.10)
		coil.set_surface_override_material(0, copper_mat)
		add_child(coil)

		var ring := MeshInstance3D.new()
		var ring_m := TorusMesh.new()
		ring_m.inner_radius = 0.06
		ring_m.outer_radius = 0.105
		ring.mesh = ring_m
		ring.position = Vector3(side * 0.32, 1.16, -0.10)
		ring.set_surface_override_material(0, hazard_mat)
		add_child(ring)
		_coil_rings.append(ring)

	# Top busbar bridge connecting coils + cable output socket
	var bridge := MeshInstance3D.new()
	var bridge_m := BoxMesh.new()
	bridge_m.size = Vector3(0.76, 0.07, 0.14)
	bridge.mesh = bridge_m
	bridge.position = Vector3(0.0, 1.28, -0.10)
	bridge.set_surface_override_material(0, metal_dark)
	add_child(bridge)

	var socket := MeshInstance3D.new()
	var socket_m := CylinderMesh.new()
	socket_m.top_radius = 0.07
	socket_m.bottom_radius = 0.07
	socket_m.height = 0.12
	socket.mesh = socket_m
	socket.rotation_degrees = Vector3(90, 0, 0)
	socket.position = Vector3(0.0, 0.36, 0.42)
	socket.set_surface_override_material(0, hazard_mat)
	add_child(socket)

	# Front control panel + status LED
	var panel := MeshInstance3D.new()
	var panel_m := BoxMesh.new()
	panel_m.size = Vector3(0.56, 0.32, 0.06)
	panel.mesh = panel_m
	panel.position = Vector3(0.0, 0.62, 0.40)
	panel.set_surface_override_material(0, metal_dark)
	add_child(panel)

	var led := MeshInstance3D.new()
	var led_m := SphereMesh.new()
	led_m.radius = 0.038
	led.mesh = led_m
	led.position = Vector3(0.20, 0.70, 0.44)
	led.set_surface_override_material(0, _led_mat)
	add_child(led)

	_status_label = Label3D.new()
	_status_label.position = Vector3(0.0, 1.62, 0.0)
	configure_status_label(_status_label, false)
	add_child(_status_label)


func get_cable_anchor_pos() -> Vector3:
	return global_position + (global_transform.basis * Vector3(0.0, 0.36, 0.44))


func _process(delta: float) -> void:
	super._process(delta)
	if not visible:
		return
	_pulse_time += delta * (4.2 if GameState.is_power_overloaded() else 2.4)
	if _core_mat != null:
		var pulse := 1.2 + 0.55 * sin(_pulse_time)
		_core_mat.emission_energy_multiplier = pulse
	for i in range(_coil_rings.size()):
		if is_instance_valid(_coil_rings[i]):
			_coil_rings[i].rotation.y += delta * (1.8 if i == 0 else -1.8)


func _refresh_status() -> void:
	var used := GameState.get_power_used_kw()
	var cap := GameState.get_power_capacity_kw()
	var overloaded := GameState.is_power_overloaded()
	if _core_mat != null:
		var c := Color(1.0, 0.28, 0.24) if overloaded else Color(0.15, 0.84, 1.0)
		_core_mat.albedo_color = c
		_core_mat.emission = c
	if _led_mat != null:
		var lc := Color(1.0, 0.28, 0.24) if overloaded else Color(0.25, 0.95, 0.55)
		_led_mat.albedo_color = lc
		_led_mat.emission = lc
	if _status_label != null:
		_status_label.text = "STROM-NETZ\n%d / %d kW%s" % [used, cap, "\nÜBERLAST!" if overloaded else ""]
		_status_label.modulate = Color(1.0, 0.35, 0.30) if overloaded else Color(0.45, 0.92, 1.0)


func get_prompt() -> String:
	var used := GameState.get_power_used_kw()
	var cap := GameState.get_power_capacity_kw()
	if GameState.is_power_overloaded():
		return "[E] Strom-Netz ÜBERLAST (%d / %d kW)!" % [used, cap]
	return "[E] Strom-Generator (%d / %d kW aktiv)" % [used, cap]


func on_interact(_player: Node) -> void:
	var used := GameState.get_power_used_kw()
	var cap := GameState.get_power_capacity_kw()
	if GameState.is_power_overloaded():
		GameState.action_feedback.emit("Strom-Überlast (%d/%d kW)! Mehr Generatoren bauen oder Tisch abstecken [B]." % [used, cap], Color(1.0, 0.4, 0.35), false)
	else:
		GameState.action_feedback.emit("Strom-Netz stabil: %d / %d kW. Im Bau-Modus [B] Tische mit [F] einstecken!" % [used, cap], Color(0.45, 0.92, 1.0), false)
