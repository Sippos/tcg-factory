class_name HandBuilder
extends RefCounted

## Builds a stylized floating 3D hand (palm, 4 fingers, thumb, wrist cuff)
## and exposes finger pivots for idle/grip animation.


static func create_hand(
	is_left: bool,
	skin_color: Color = Color(0.92, 0.84, 0.76),
	cuff_color: Color = Color(0.30, 0.78, 1.00),
	scale_factor: float = 1.0
) -> Dictionary:
	var root := Node3D.new()
	root.name = "LeftHand" if is_left else "RightHand"
	root.scale = Vector3.ONE * scale_factor

	var skin_mat := StandardMaterial3D.new()
	skin_mat.albedo_color = skin_color
	skin_mat.roughness = 0.62

	var cuff_mat := StandardMaterial3D.new()
	cuff_mat.albedo_color = cuff_color
	cuff_mat.roughness = 0.50

	# Palm
	var palm := MeshInstance3D.new()
	var palm_box := BoxMesh.new()
	palm_box.size = Vector3(0.088, 0.028, 0.094)
	palm.mesh = palm_box
	palm.set_surface_override_material(0, skin_mat)
	root.add_child(palm)

	# Wrist cuff
	var cuff := MeshInstance3D.new()
	var cuff_box := BoxMesh.new()
	cuff_box.size = Vector3(0.092, 0.034, 0.030)
	cuff.mesh = cuff_box
	cuff.position = Vector3(0.0, 0.0, 0.056)
	cuff.set_surface_override_material(0, cuff_mat)
	root.add_child(cuff)

	# 4 Fingers (index -> pinky)
	var fingers: Array[Node3D] = []
	var side_sign := 1.0 if is_left else -1.0
	var finger_x := [-0.032, -0.011, 0.011, 0.032]
	var finger_len := [0.052, 0.058, 0.054, 0.044]
	for i in range(4):
		var idx := i if not is_left else (3 - i)
		var pivot := Node3D.new()
		pivot.position = Vector3(finger_x[i], 0.002, -0.044)
		root.add_child(pivot)

		var f_mesh := MeshInstance3D.new()
		var f_box := BoxMesh.new()
		var fl: float = finger_len[idx]
		f_box.size = Vector3(0.017, 0.020, fl)
		f_mesh.mesh = f_box
		f_mesh.position = Vector3(0.0, 0.0, -fl * 0.5)
		f_mesh.set_surface_override_material(0, skin_mat)
		pivot.add_child(f_mesh)

		pivot.rotation.x = -0.18
		fingers.append(pivot)

	# Thumb on inner side (+X for left hand, -X for right hand)
	var thumb_pivot := Node3D.new()
	thumb_pivot.position = Vector3(side_sign * 0.044, -0.004, -0.012)
	thumb_pivot.rotation_degrees = Vector3(-10.0, -side_sign * 34.0, side_sign * 18.0)
	root.add_child(thumb_pivot)

	var thumb_mesh := MeshInstance3D.new()
	var t_box := BoxMesh.new()
	t_box.size = Vector3(0.020, 0.021, 0.046)
	thumb_mesh.mesh = t_box
	thumb_mesh.position = Vector3(0.0, 0.0, -0.022)
	thumb_mesh.set_surface_override_material(0, skin_mat)
	thumb_pivot.add_child(thumb_mesh)

	return {
		"root": root,
		"fingers": fingers,
		"thumb": thumb_pivot,
		"skin_mat": skin_mat,
		"cuff_mat": cuff_mat,
	}


static func set_grip(hand: Dictionary, grip: float) -> void:
	var g := clampf(grip, 0.0, 1.0)
	var finger_rot := lerpf(-0.18, -1.10, g)
	var fingers: Array = hand.get("fingers", [])
	for i in range(fingers.size()):
		var f := fingers[i] as Node3D
		if f != null:
			f.rotation.x = finger_rot - float(i) * 0.03
	var thumb := hand.get("thumb", null) as Node3D
	if thumb != null:
		thumb.rotation.x = lerpf(-0.17, -0.62, g)
