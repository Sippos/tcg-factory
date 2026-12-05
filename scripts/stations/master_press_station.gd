extends "res://scripts/station_base.gd"

var _slab_pivot: Node3D
var _slab_mat: StandardMaterial3D
var _press_head: MeshInstance3D
var _status_lbl: Label3D
var _is_pressing: bool = false
var _spin_t: float = 0.0


func _ready() -> void:
	station_name = "1-of-1 Master-Presse"
	_build_geometry()
	super._ready()
	var model := apply_glb_model("res://assets/models/master_press.glb", 0.0, ["GrayboxBase", "GrayboxPillar0", "GrayboxPillar1"])
	if model != null:
		attach_glb_part(model, "PressHeadPart", _press_head, false)
		var slab_part := model.get_node_or_null("VaultSlabPart") as MeshInstance3D
		if slab_part != null and slab_part.mesh != null and _slab_pivot != null:
			for ch in _slab_pivot.get_children():
				if ch is MeshInstance3D:
					(ch as MeshInstance3D).mesh = slab_part.mesh
					(ch as MeshInstance3D).material_override = _slab_mat
			slab_part.visible = false
	GameState.state_changed.connect(_refresh_visuals)
	_refresh_visuals()


func _build_geometry() -> void:
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.25, 1.35, 1.05)
	col.shape = shape
	col.position = Vector3(0, 0.675, 0)
	add_child(col)

	var metal_mat := StandardMaterial3D.new()
	metal_mat.albedo_color = Color(0.18, 0.20, 0.24)
	metal_mat.metallic = 0.65
	metal_mat.roughness = 0.35

	var base := MeshInstance3D.new()
	base.name = "GrayboxBase"
	var base_mesh := BoxMesh.new()
	base_mesh.size = Vector3(1.2, 0.68, 0.96)
	base.mesh = base_mesh
	base.position = Vector3(0, 0.34, 0)
	base.material_override = metal_mat
	add_child(base)

	var p_idx := 0
	for sx in [-0.48, 0.48]:
		var pillar := MeshInstance3D.new()
		pillar.name = "GrayboxPillar%d" % p_idx
		p_idx += 1
		var pm := BoxMesh.new()
		pm.size = Vector3(0.12, 1.15, 0.14)
		pillar.mesh = pm
		pillar.position = Vector3(sx, 1.25, 0)
		pillar.material_override = metal_mat
		add_child(pillar)

	_press_head = MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(1.12, 0.22, 0.62)
	_press_head.mesh = hm
	_press_head.position = Vector3(0, 1.76, 0)
	_press_head.material_override = metal_mat
	add_child(_press_head)

	_slab_pivot = Node3D.new()
	_slab_pivot.position = Vector3(0, 1.02, 0)
	add_child(_slab_pivot)

	var slab := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.42, 0.58, 0.06)
	slab.mesh = sm
	_slab_mat = StandardMaterial3D.new()
	_slab_mat.albedo_color = Color(0.45, 0.38, 0.24)
	_slab_mat.metallic = 0.5
	_slab_mat.roughness = 0.25
	_slab_mat.emission_enabled = true
	_slab_mat.emission = Color(0.25, 0.65, 0.95)
	_slab_mat.emission_energy_multiplier = 0.25
	slab.material_override = _slab_mat
	_slab_pivot.add_child(slab)

	_status_lbl = Label3D.new()
	_status_lbl.position = Vector3(0, 2.05, 0)
	add_child(_status_lbl)
	configure_status_label(_status_lbl)


func _process(delta: float) -> void:
	if _slab_pivot == null:
		return
	var ready := GameState.can_prestige()
	_spin_t += delta * (1.8 if ready else 0.45)
	_slab_pivot.rotation.y = _spin_t
	_slab_pivot.position.y = 1.02 + sin(_spin_t * 1.4) * (0.06 if ready else 0.025)


func _get_charge_progress() -> float:
	var card_p := float(GameState.total_cards_sold) / 120.0
	var cash_p := GameState.money / 1500.0
	return clampf(maxf(card_p, cash_p), 0.0, 1.0)


func _refresh_visuals() -> void:
	var prog := _get_charge_progress()
	var ready := GameState.can_prestige()
	if _slab_mat != null:
		if ready:
			_slab_mat.albedo_color = Color(1.0, 0.84, 0.22)
			_slab_mat.emission = Color(1.0, 0.78, 0.18)
			_slab_mat.emission_energy_multiplier = 2.2
		else:
			_slab_mat.albedo_color = Color(0.35 + prog * 0.45, 0.38 + prog * 0.42, 0.42)
			_slab_mat.emission = Color(0.18, 0.72, 0.98)
			_slab_mat.emission_energy_multiplier = 0.2 + prog * 1.1
	var stars := GameState.get_prestige_stars_preview() if ready else 0
	set_status_alert(_status_lbl, ready, "★ EDITION #%d BEREIT (+%d★)" % [GameState.edition_number + 1, stars], Color(1.0, 0.88, 0.28))


func get_prompt() -> String:
	if GameState.can_prestige():
		var stars := GameState.get_prestige_stars_preview()
		return "[E / Klick] EDITION #%d PRESSEN! (+%d ★)" % [GameState.edition_number + 1, stars]
	var prog := int(_get_charge_progress() * 100.0)
	return "1-of-1 Master-Presse (%d%% — 120 Karten oder 1500 € für Edition #%d)" % [prog, GameState.edition_number + 1]


func on_interact(_player_ref) -> void:
	if _is_pressing:
		return
	if not GameState.can_prestige():
		GameState.play_error_sfx()
		pulse_feedback(Color(0.35, 0.75, 1.0))
		var left_cards := maxi(0, 120 - GameState.total_cards_sold)
		var left_cash := maxf(0.0, 1500.0 - GameState.money)
		GameState.toast_message.emit("Master-Presse lädt noch: noch %d Karten oder %.0f €!" % [left_cards, left_cash])
		return
	_is_pressing = true
	GameState.play_punch_sfx()
	pulse_feedback(Color(1.0, 0.84, 0.22))
	var tw := create_tween()
	tw.tween_property(_press_head, "position:y", 1.18, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		GameState.perform_prestige()
	)
	tw.tween_property(_press_head, "position:y", 1.76, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		_is_pressing = false
	)
