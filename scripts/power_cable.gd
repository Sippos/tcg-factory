extends Node3D

var source_station: Node3D = null
var target_station: Node3D = null
var cost_paid: float = 25.0

var _cable_root: Node3D = null
var _pulse_bead: MeshInstance3D = null
var _cable_mat: StandardMaterial3D = null
var _bead_mat: StandardMaterial3D = null
var _collider_body: StaticBody3D = null
var _points: Array[Vector3] = []
var _pulse_t: float = 0.0


func setup(src: Node3D, dst: Node3D, p_cost: float = 25.0) -> void:
	source_station = src
	target_station = dst
	cost_paid = p_cost
	if is_inside_tree():
		rebuild_mesh()


func _ready() -> void:
	_cable_root = Node3D.new()
	_cable_root.name = "CableSegments"
	add_child(_cable_root)

	_cable_mat = StandardMaterial3D.new()
	_cable_mat.albedo_color = Color(0.10, 0.13, 0.17)
	_cable_mat.roughness = 0.55

	_bead_mat = StandardMaterial3D.new()
	_bead_mat.albedo_color = Color(0.20, 0.90, 1.0)
	_bead_mat.emission_enabled = true
	_bead_mat.emission = Color(0.18, 0.86, 1.0)
	_bead_mat.emission_energy_multiplier = 2.0

	_pulse_bead = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.042
	_pulse_bead.mesh = sm
	_pulse_bead.set_surface_override_material(0, _bead_mat)
	add_child(_pulse_bead)

	_collider_body = StaticBody3D.new()
	_collider_body.set_meta("power_cable", self)
	add_child(_collider_body)

	rebuild_mesh()


func rebuild_mesh() -> void:
	if _cable_root == null or source_station == null or target_station == null:
		return
	for ch in _cable_root.get_children():
		ch.queue_free()
	if _collider_body != null:
		for ch in _collider_body.get_children():
			ch.queue_free()

	var p_start := _get_source_anchor()
	var p_end := _get_target_anchor()
	var floor_y := 0.035

	# Route neatly down to the floor power lane, across orthogonally, and up into the table socket
	var f_start := Vector3(p_start.x, floor_y, p_start.z)
	var f_end := Vector3(p_end.x, floor_y, p_end.z)
	var mid := Vector3(f_end.x, floor_y, f_start.z)

	_points = [p_start, f_start]
	if f_start.distance_to(mid) > 0.06:
		_points.append(mid)
	_points.append(f_end)
	_points.append(p_end)

	var stripe_mat := StandardMaterial3D.new()
	stripe_mat.albedo_color = Color(0.15, 0.78, 0.95)
	stripe_mat.emission_enabled = true
	stripe_mat.emission = Color(0.12, 0.70, 0.92)
	stripe_mat.emission_energy_multiplier = 0.9

	for i in range(_points.size() - 1):
		var a := _points[i]
		var b := _points[i + 1]
		var dist := a.distance_to(b)
		if dist < 0.02:
			continue
		var seg := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.028
		cyl.bottom_radius = 0.028
		cyl.height = dist
		seg.mesh = cyl
		seg.set_surface_override_material(0, _cable_mat)
		_cable_root.add_child(seg)
		seg.global_position = (a + b) * 0.5
		_orient_cylinder_along(seg, b - a)

		# Thin glowing stripe along floor segments
		if i >= 1 and i <= _points.size() - 3:
			var stripe := MeshInstance3D.new()
			var scyl := CylinderMesh.new()
			scyl.top_radius = 0.012
			scyl.bottom_radius = 0.012
			scyl.height = dist
			stripe.mesh = scyl
			stripe.set_surface_override_material(0, stripe_mat)
			_cable_root.add_child(stripe)
			stripe.global_position = (a + b) * 0.5 + Vector3(0.0, 0.022, 0.0)
			_orient_cylinder_along(stripe, b - a)

		# Clickable collision box on floor segments for Build Mode [X]/[Q] unplugging
		if _collider_body != null and dist > 0.12:
			var col := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(0.16, 0.14, dist)
			col.shape = box
			_collider_body.add_child(col)
			col.global_position = (a + b) * 0.5
			if absf((b - a).normalized().y) < 0.98:
				col.look_at(b, Vector3.UP)


func _orient_cylinder_along(node: Node3D, dir: Vector3) -> void:
	var n := dir.normalized()
	if n.length_squared() < 0.001:
		return
	if absf(n.y) > 0.999:
		node.rotation_degrees = Vector3(0, 0, 0) if n.y > 0 else Vector3(180, 0, 0)
		return
	var right := Vector3.UP.cross(n).normalized()
	var fwd := right.cross(n).normalized()
	node.global_transform = Transform3D(Basis(right, n, fwd), node.global_position)


func _get_source_anchor() -> Vector3:
	if source_station != null and source_station.has_method("get_cable_anchor_pos"):
		return source_station.get_cable_anchor_pos()
	if source_station != null:
		return source_station.global_position + Vector3(0.0, 0.35, 0.0)
	return Vector3.ZERO


func _get_target_anchor() -> Vector3:
	if target_station != null and target_station.has_method("get_power_socket_pos"):
		return target_station.get_power_socket_pos()
	if target_station != null:
		return target_station.global_position + Vector3(-0.42, 0.15, 0.0)
	return Vector3.ZERO


func _process(delta: float) -> void:
	if source_station == null or target_station == null or not is_instance_valid(source_station) or not is_instance_valid(target_station):
		return
	var overloaded := GameState.is_power_overloaded()
	if _bead_mat != null:
		var c := Color(1.0, 0.25, 0.22) if overloaded else Color(0.20, 0.90, 1.0)
		_bead_mat.albedo_color = c
		_bead_mat.emission = c
	if _points.size() < 2 or _pulse_bead == null:
		return
	_pulse_t = fmod(_pulse_t + delta * (0.45 if overloaded else 1.25), 1.0)
	_pulse_bead.global_position = _sample_polyline(_pulse_t)


func _sample_polyline(t: float) -> Vector3:
	var total := 0.0
	var lens: Array[float] = []
	for i in range(_points.size() - 1):
		var l := _points[i].distance_to(_points[i + 1])
		lens.append(l)
		total += l
	if total <= 0.001:
		return _points[0]
	var target := t * total
	var acc := 0.0
	for i in range(lens.size()):
		if acc + lens[i] >= target or i == lens.size() - 1:
			var local_t := (target - acc) / maxf(0.001, lens[i])
			return _points[i].lerp(_points[i + 1], clampf(local_t, 0.0, 1.0))
		acc += lens[i]
	return _points[-1]
