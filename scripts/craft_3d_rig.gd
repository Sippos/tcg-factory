extends Node3D

signal craft_state_updated(state: Dictionary)
signal craft_completed(result: Dictionary)
signal craft_cancelled()

const CW := 0.168
const CH := 0.238
const CT := 0.0055
const CORNER_TAB := 0.030
const IDEAL_CORNER_D := 0.017

var _active: bool = false
var _mode: int = -1 # 0=RAW_SHEET paint, 1=UNCUT_SHEET cut, 2=CARD_STRIP split+trim+corners
var _from_table: bool = false
var _dragging: bool = false
var _completing: bool = false
var _last_local_pos: Vector3 = Vector3.ZERO
var _has_last_pos: bool = false

var _cut_step: int = 0
var _cut_total: int = 1
var _strip_phase: int = 0 # 0=split strip, 1=trim 4 margins, 2=cut 4 corners
var _edges_trimmed: Array[bool] = [false, false, false, false]
var _corners_cut: Array[bool] = [false, false, false, false]
var _corner_scores: Array[float] = [1.0, 1.0, 1.0, 1.0]
var _dev_accum: float = 0.0
var _dev_samples: int = 0
var _accuracy: float = 1.0
var _cut_progress: float = 0.0
var _last_tick: float = 0.0
var _active_card_id: int = 0

var _card_images: Array[Image] = []
var _card_textures: Array[ImageTexture] = []
var _card_progress: Array[float] = [0.0, 0.0, 0.0, 0.0]

var _board: MeshInstance3D
var _board_col: CollisionShape3D
var _work_root: Node3D
var _scraps_root: Node3D
var _phys_scraps: Array[RigidBody3D] = []

# Mode 0: 3D raw sheet + 4 card planes + 4 progress bars
var _raw_sheet_mesh: MeshInstance3D
var _raw_card_meshes: Array[MeshInstance3D] = []
var _raw_prog_bars: Array[MeshInstance3D] = []

# Mode 1: 2 halves of uncut sheet + guide
var _sheet_top: MeshInstance3D
var _sheet_bottom: MeshInstance3D
var _sheet_guide: MeshInstance3D

# Mode 2: strip split -> card blank + 4 margins -> 4 corners + damage notches
var _strip_left: MeshInstance3D
var _strip_right: MeshInstance3D
var _strip_guide: MeshInstance3D

var _card_zoom_root: Node3D
var _card_body: MeshInstance3D
var _margin_meshes: Array[MeshInstance3D] = []
var _margin_guides: Array[MeshInstance3D] = []
var _corner_meshes: Array[MeshInstance3D] = []
var _corner_guides: Array[MeshInstance3D] = []
var _corner_notches: Array[MeshInstance3D] = []

# 3D Tools
var _tool_pencil: Node3D
var _pencil_tip_mat: StandardMaterial3D
var _tool_scissors: Node3D
var _scissor_blade_a: Node3D
var _scissor_blade_b: Node3D
var _snip_phase: float = 0.0
var _signed_dev_accum: float = 0.0
var _cut_start_pt: Vector3 = Vector3.ZERO
var _cut_end_pt: Vector3 = Vector3.ZERO
var _has_cut_start: bool = false
var _corner_notch_states: Array = [0, 0, 0, 0]
var _cut_info: Dictionary = {}


func _ready() -> void:
	visible = false
	_build_rig()


func _build_rig() -> void:
	_board = MeshInstance3D.new()
	var bmesh := BoxMesh.new()
	bmesh.size = Vector3(0.46, 0.012, 0.60)
	_board.mesh = bmesh
	_board.position = Vector3(0.0, -0.008, 0.0)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.18, 0.34, 0.24)
	bmat.roughness = 0.85
	_board.set_surface_override_material(0, bmat)
	add_child(_board)

	var board_body := StaticBody3D.new()
	board_body.position = Vector3(0.0, -0.008, 0.0)
	board_body.collision_layer = 128
	board_body.collision_mask = 0
	_board_col = CollisionShape3D.new()
	var board_shape := BoxShape3D.new()
	board_shape.size = Vector3(0.46, 0.012, 0.60)
	_board_col.shape = board_shape
	_board_col.disabled = true
	board_body.add_child(_board_col)
	add_child(board_body)

	_work_root = Node3D.new()
	add_child(_work_root)

	_scraps_root = Node3D.new()
	add_child(_scraps_root)

	_build_mode0_nodes()
	_build_mode1_nodes()
	_build_mode2_nodes()
	_build_tools()


func _build_mode0_nodes() -> void:
	_raw_sheet_mesh = MeshInstance3D.new()
	var smesh := BoxMesh.new()
	smesh.size = Vector3(0.364, 0.004, 0.518)
	_raw_sheet_mesh.mesh = smesh
	_raw_sheet_mesh.position = Vector3(0.0, 0.004, 0.0)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.95, 0.93, 0.88)
	_raw_sheet_mesh.set_surface_override_material(0, smat)
	_work_root.add_child(_raw_sheet_mesh)

	var offsets := [
		Vector3(-0.0875, 0.008, -0.118),
		Vector3(0.0875, 0.008, -0.118),
		Vector3(-0.0875, 0.008, 0.118),
		Vector3(0.0875, 0.008, 0.118),
	]
	for i in range(4):
		var cm := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(0.144, 0.204)
		cm.mesh = pm
		cm.position = offsets[i]
		var cmat := StandardMaterial3D.new()
		cmat.albedo_color = Color.WHITE
		cmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		cmat.alpha_scissor_threshold = 0.5
		cmat.roughness = 0.85
		cmat.metallic = 0.0
		cm.set_surface_override_material(0, cmat)
		_work_root.add_child(cm)
		_raw_card_meshes.append(cm)

		var pb := MeshInstance3D.new()
		var pbm := BoxMesh.new()
		pbm.size = Vector3(0.13, 0.003, 0.01)
		pb.mesh = pbm
		pb.position = offsets[i] + Vector3(0.0, 0.002, 0.108)
		var pbmat := StandardMaterial3D.new()
		pbmat.albedo_color = Color(0.95, 0.65, 0.2)
		pbmat.emission_enabled = true
		pbmat.emission = Color(0.7, 0.45, 0.1)
		pb.set_surface_override_material(0, pbmat)
		_work_root.add_child(pb)
		_raw_prog_bars.append(pb)


func _build_mode1_nodes() -> void:
	var half_box := BoxMesh.new()
	half_box.size = Vector3(0.364, 0.005, 0.259)

	_sheet_top = MeshInstance3D.new()
	_sheet_top.mesh = half_box
	_sheet_top.position = Vector3(0.0, 0.005, -0.1295)
	_work_root.add_child(_sheet_top)

	_sheet_bottom = MeshInstance3D.new()
	_sheet_bottom.mesh = half_box
	_sheet_bottom.position = Vector3(0.0, 0.005, 0.1295)
	_work_root.add_child(_sheet_bottom)

	_sheet_guide = _make_guide_bar(Vector3(0.38, 0.003, 0.006), Color(0.25, 0.95, 0.48))
	_sheet_guide.position = Vector3(0.0, 0.010, 0.0)
	_work_root.add_child(_sheet_guide)


func _build_mode2_nodes() -> void:
	var card_half := BoxMesh.new()
	card_half.size = Vector3(0.182, 0.005, 0.259)

	_strip_left = MeshInstance3D.new()
	_strip_left.mesh = card_half
	_strip_left.position = Vector3(-0.091, 0.005, 0.0)
	_work_root.add_child(_strip_left)

	_strip_right = MeshInstance3D.new()
	_strip_right.mesh = card_half
	_strip_right.position = Vector3(0.091, 0.005, 0.0)
	_work_root.add_child(_strip_right)

	_strip_guide = _make_guide_bar(Vector3(0.006, 0.003, 0.27), Color(0.25, 0.95, 0.48))
	_strip_guide.position = Vector3(0.0, 0.010, 0.0)
	_work_root.add_child(_strip_guide)

	_card_zoom_root = Node3D.new()
	_work_root.add_child(_card_zoom_root)

	_card_body = MeshInstance3D.new()
	var cbox := BoxMesh.new()
	cbox.size = Vector3(CW, CT, CH)
	_card_body.mesh = cbox
	_card_body.position = Vector3(0.0, 0.006, 0.0)
	_card_zoom_root.add_child(_card_body)

	# 4 outer blank paper margin strips (top, bottom, left, right)
	var mw := 0.016
	var m_sizes := [
		Vector3(CW + mw * 2.0, CT * 0.85, mw),
		Vector3(CW + mw * 2.0, CT * 0.85, mw),
		Vector3(mw, CT * 0.85, CH),
		Vector3(mw, CT * 0.85, CH),
	]
	var m_pos := [
		Vector3(0.0, 0.0055, -CH * 0.5 - mw * 0.5),
		Vector3(0.0, 0.0055, CH * 0.5 + mw * 0.5),
		Vector3(-CW * 0.5 - mw * 0.5, 0.0055, 0.0),
		Vector3(CW * 0.5 + mw * 0.5, 0.0055, 0.0),
	]
	var g_sizes := [
		Vector3(CW + 0.028, 0.003, 0.0045),
		Vector3(CW + 0.028, 0.003, 0.0045),
		Vector3(0.0045, 0.003, CH + 0.016),
		Vector3(0.0045, 0.003, CH + 0.016),
	]
	var g_pos := [
		Vector3(0.0, 0.011, -CH * 0.5),
		Vector3(0.0, 0.011, CH * 0.5),
		Vector3(-CW * 0.5, 0.011, 0.0),
		Vector3(CW * 0.5, 0.011, 0.0),
	]
	for i in range(4):
		var mm := MeshInstance3D.new()
		var mb := BoxMesh.new()
		mb.size = m_sizes[i]
		mm.mesh = mb
		mm.position = m_pos[i]
		var mmat := StandardMaterial3D.new()
		mmat.albedo_color = Color(0.95, 0.93, 0.88)
		mm.set_surface_override_material(0, mmat)
		_card_zoom_root.add_child(mm)
		_margin_meshes.append(mm)

		var mg := _make_guide_bar(g_sizes[i], Color(0.25, 0.95, 0.48))
		mg.position = g_pos[i]
		_card_zoom_root.add_child(mg)
		_margin_guides.append(mg)

	# 4 3D corner tabs + 45-degree guides + damage notches
	var hw := CW * 0.5
	var hh := CH * 0.5
	var corner_defs := [
		{"v": Vector3(-hw, 0.006, -hh), "sx": 1.0, "sz": 1.0}, # TL
		{"v": Vector3(hw, 0.006, -hh), "sx": -1.0, "sz": 1.0}, # TR
		{"v": Vector3(-hw, 0.006, hh), "sx": 1.0, "sz": -1.0}, # BL
		{"v": Vector3(hw, 0.006, hh), "sx": -1.0, "sz": -1.0}, # BR
	]
	for i in range(4):
		var cd: Dictionary = corner_defs[i]
		var v: Vector3 = cd["v"]
		var sx: float = cd["sx"]
		var sz: float = cd["sz"]

		var ctab := MeshInstance3D.new()
		ctab.mesh = _build_corner_prism_mesh(CORNER_TAB, CT * 1.05, sx, sz)
		ctab.position = v
		var cmat := StandardMaterial3D.new()
		cmat.albedo_color = Color(0.93, 0.90, 0.84)
		ctab.set_surface_override_material(0, cmat)
		_card_zoom_root.add_child(ctab)
		_corner_meshes.append(ctab)

		var notch := MeshInstance3D.new()
		notch.mesh = _build_corner_prism_mesh(CORNER_TAB * 1.25, CT * 1.2, sx, sz)
		notch.position = v + Vector3(0.0, 0.0008, 0.0)
		var nmat := StandardMaterial3D.new()
		nmat.albedo_color = Color(0.10, 0.07, 0.07)
		nmat.roughness = 0.95
		notch.set_surface_override_material(0, nmat)
		notch.visible = false
		_card_zoom_root.add_child(notch)
		_corner_notches.append(notch)

		var cg := _make_guide_bar(Vector3(0.044, 0.003, 0.0045), Color(0.25, 0.98, 0.55))
		cg.position = v + Vector3(sx * IDEAL_CORNER_D * 0.5, 0.006, sz * IDEAL_CORNER_D * 0.5)
		cg.rotation_degrees.y = 45.0 if (sx * sz < 0.0) else -45.0
		_card_zoom_root.add_child(cg)
		_corner_guides.append(cg)


func _build_corner_prism_mesh(leg: float, height: float, sx: float, sz: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hy := height * 0.5
	var p0 := Vector3(0.0, 0.0, 0.0)
	var p1 := Vector3(sx * leg, 0.0, 0.0)
	var p2 := Vector3(0.0, 0.0, sz * leg)

	var t0 := p0 + Vector3(0, hy, 0)
	var t1 := p1 + Vector3(0, hy, 0)
	var t2 := p2 + Vector3(0, hy, 0)
	var b0 := p0 - Vector3(0, hy, 0)
	var b1 := p1 - Vector3(0, hy, 0)
	var b2 := p2 - Vector3(0, hy, 0)

	var top_pts := [t0, t1, t2] if (sx * sz > 0.0) else [t0, t2, t1]
	st.add_vertex(top_pts[0]); st.add_vertex(top_pts[1]); st.add_vertex(top_pts[2])

	var bot_pts := [b0, b2, b1] if (sx * sz > 0.0) else [b0, b1, b2]
	st.add_vertex(bot_pts[0]); st.add_vertex(bot_pts[1]); st.add_vertex(bot_pts[2])

	var sides := [[t0, t1, b1, b0], [t1, t2, b2, b1], [t2, t0, b0, b2]]
	for s in sides:
		if sx * sz < 0.0:
			st.add_vertex(s[0]); st.add_vertex(s[3]); st.add_vertex(s[2])
			st.add_vertex(s[0]); st.add_vertex(s[2]); st.add_vertex(s[1])
		else:
			st.add_vertex(s[0]); st.add_vertex(s[1]); st.add_vertex(s[2])
			st.add_vertex(s[0]); st.add_vertex(s[2]); st.add_vertex(s[3])

	st.generate_normals()
	return st.commit()


func _make_guide_bar(size: Vector3, col: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col * 0.85
	m.set_surface_override_material(0, mat)
	return m


func _set_guide_color(m: MeshInstance3D, col: Color) -> void:
	if m == null:
		return
	var mat := m.get_surface_override_material(0) as StandardMaterial3D
	if mat != null:
		mat.albedo_color = col
		mat.emission = col * 0.85


func _build_tools() -> void:
	# 3D Pencil
	_tool_pencil = Node3D.new()
	var shaft := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.008
	cm.bottom_radius = 0.008
	cm.height = 0.14
	shaft.mesh = cm
	shaft.position = Vector3(0.0, 0.085, 0.0)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.88, 0.62, 0.25)
	shaft.set_surface_override_material(0, smat)
	_tool_pencil.add_child(shaft)

	var tip := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.008
	tm.bottom_radius = 0.001
	tm.height = 0.025
	tip.mesh = tm
	tip.position = Vector3(0.0, 0.012, 0.0)
	_pencil_tip_mat = StandardMaterial3D.new()
	_pencil_tip_mat.albedo_color = GameState.motif_color
	tip.set_surface_override_material(0, _pencil_tip_mat)
	_tool_pencil.add_child(tip)
	_tool_pencil.rotation_degrees = Vector3(18.0, 0.0, -16.0)
	_tool_pencil.visible = false
	add_child(_tool_pencil)

	# 3D Scissors
	_tool_scissors = Node3D.new()
	var blade_mat := StandardMaterial3D.new()
	blade_mat.albedo_color = Color(0.85, 0.89, 0.94)
	blade_mat.metallic = 0.75
	blade_mat.roughness = 0.25
	var handle_mat := StandardMaterial3D.new()
	handle_mat.albedo_color = Color(0.88, 0.22, 0.20)

	_scissor_blade_a = Node3D.new()
	var ba := MeshInstance3D.new()
	var bbm := BoxMesh.new()
	bbm.size = Vector3(0.075, 0.004, 0.010)
	ba.mesh = bbm
	ba.position = Vector3(0.032, 0.0, 0.0)
	ba.set_surface_override_material(0, blade_mat)
	_scissor_blade_a.add_child(ba)
	var ha := MeshInstance3D.new()
	var hbm := BoxMesh.new()
	hbm.size = Vector3(0.045, 0.006, 0.014)
	ha.mesh = hbm
	ha.position = Vector3(-0.025, 0.0, 0.0)
	ha.set_surface_override_material(0, handle_mat)
	_scissor_blade_a.add_child(ha)
	_tool_scissors.add_child(_scissor_blade_a)

	_scissor_blade_b = Node3D.new()
	var bb := MeshInstance3D.new()
	bb.mesh = bbm
	bb.position = Vector3(0.032, 0.004, 0.0)
	bb.set_surface_override_material(0, blade_mat)
	_scissor_blade_b.add_child(bb)
	var hb := MeshInstance3D.new()
	hb.mesh = hbm
	hb.position = Vector3(-0.025, 0.004, 0.0)
	hb.set_surface_override_material(0, handle_mat)
	_scissor_blade_b.add_child(hb)
	_tool_scissors.add_child(_scissor_blade_b)

	_tool_scissors.rotation_degrees = Vector3(0.0, 0.0, 22.0)
	_tool_scissors.visible = false
	add_child(_tool_scissors)


func start_craft(from_table: bool) -> bool:
	var hc_info := GameState.get_table_craft_info() if from_table else GameState.get_hand_craft_info()
	if not hc_info.get("possible", false):
		return false
	_active = true
	_from_table = from_table
	_dragging = false
	_completing = false
	_has_last_pos = false
	_cut_step = 0
	_cut_total = maxi(1, GameState.held_count)
	_strip_phase = 0
	_edges_trimmed = [false, false, false, false]
	_corners_cut = [false, false, false, false]
	_corner_scores = [1.0, 1.0, 1.0, 1.0]
	_corner_notch_states = [0, 0, 0, 0]
	_dev_accum = 0.0
	_signed_dev_accum = 0.0
	_dev_samples = 0
	_has_cut_start = false
	_cut_info = {}
	_accuracy = 1.0
	_cut_progress = 0.0
	_last_tick = 0.0
	_active_card_id = GameState.held_card_ids[0] if GameState.held_card_ids.size() > 0 else GameState.active_card_id
	_board.visible = false
	_work_root.scale = Vector3.ONE
	_clear_scraps()

	match GameState.held_type:
		GameState.ItemType.RAW_SHEET:
			_mode = 0
			_init_mode0()
		GameState.ItemType.UNCUT_SHEET:
			_mode = 1
			_init_mode1()
		GameState.ItemType.CARD_STRIP:
			_mode = 2
			_init_mode2()
		_:
			_active = false
			if _board_col != null:
				_board_col.disabled = true
			return false

	if _board_col != null:
		_board_col.disabled = false
	visible = true
	_emit_hud_state()
	return true


func stop_craft() -> void:
	_active = false
	_mode = -1
	_dragging = false
	_completing = false
	if _board_col != null:
		_board_col.disabled = true
	visible = false
	_clear_scraps()


func _hide_all_mode_nodes() -> void:
	_raw_sheet_mesh.visible = false
	for m in _raw_card_meshes: m.visible = false
	for pb in _raw_prog_bars: pb.visible = false
	_sheet_top.visible = false
	_sheet_bottom.visible = false
	_sheet_guide.visible = false
	_strip_left.visible = false
	_strip_right.visible = false
	_strip_guide.visible = false
	_card_zoom_root.visible = false
	_tool_pencil.visible = false
	_tool_scissors.visible = false


func _init_mode0() -> void:
	_hide_all_mode_nodes()
	_raw_sheet_mesh.visible = true
	_tool_pencil.visible = true
	_tool_pencil.position = Vector3(0.0, 0.035, 0.0)
	_card_images.clear()
	_card_textures.clear()
	_card_progress = [0.0, 0.0, 0.0, 0.0]
	for i in range(4):
		var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.98, 0.97, 0.93, 1.0))
		_card_images.append(img)
		var card_img := GameState.build_card_preview_image(img)
		var tex := ImageTexture.create_from_image(card_img)
		_card_textures.append(tex)
		var mat := _raw_card_meshes[i].get_surface_override_material(0) as StandardMaterial3D
		mat.albedo_texture = tex
		_raw_card_meshes[i].visible = true
		_raw_prog_bars[i].visible = true
		_raw_prog_bars[i].scale.x = 0.05


func randomize_all_cards() -> void:
	if not _active or _mode != 0 or _completing:
		return
	for i in range(4):
		GameState.randomize_motif()
		if GameState.motif_image != null:
			_card_images[i].blit_rect(GameState.motif_image, Rect2i(0, 0, 16, 16), Vector2i.ZERO)
			var card_img := GameState.build_card_preview_image(_card_images[i])
			_card_textures[i].update(card_img)
		_card_progress[i] = 1.0
		_raw_prog_bars[i].scale.x = 1.0
	GameState.set_hand_sheet_arts(_card_images)
	GameState.play_step_complete_sfx()
	_completing = true
	_emit_hud_state()
	get_tree().create_timer(0.32).timeout.connect(_finish_craft)


func _init_mode1() -> void:
	_hide_all_mode_nodes()
	_sheet_top.visible = true
	_sheet_bottom.visible = true
	_sheet_top.position = Vector3(0.0, 0.005, -0.125)
	_sheet_bottom.position = Vector3(0.0, 0.005, 0.125)
	_sheet_top.rotation_degrees = Vector3.ZERO
	_sheet_bottom.rotation_degrees = Vector3.ZERO
	_sheet_guide.visible = true
	_set_guide_color(_sheet_guide, Color(0.25, 0.95, 0.48))
	GameState.apply_printed_top(_sheet_top, GameState.get_strip_texture_for(_active_card_id, 0))
	GameState.apply_printed_top(_sheet_bottom, GameState.get_strip_texture_for(_active_card_id, 1))
	_tool_scissors.visible = true
	_tool_scissors.position = Vector3(-0.18, 0.025, 0.0)
	_tool_scissors.rotation_degrees = Vector3(0.0, 0.0, 22.0)


func _init_mode2() -> void:
	_hide_all_mode_nodes()
	_strip_phase = 0
	_cut_progress = 0.0
	_edges_trimmed = [false, false, false, false]
	_corners_cut = [false, false, false, false]
	_corner_scores = [1.0, 1.0, 1.0, 1.0]
	_strip_left.visible = true
	_strip_right.visible = true
	_strip_left.position = Vector3(-0.091, 0.005, 0.0)
	_strip_right.position = Vector3(0.091, 0.005, 0.0)
	_strip_guide.visible = true
	_set_guide_color(_strip_guide, Color(0.25, 0.95, 0.48))
	var stex := GameState.get_strip_texture_for(_active_card_id, _cut_step % 2)
	var left_tex: Texture2D = stex
	var right_tex: Texture2D = stex
	if stex != null:
		var simg := stex.get_image()
		if simg != null and simg.get_width() >= 208:
			var hw_px := simg.get_width() / 2
			var h_px := simg.get_height()
			left_tex = ImageTexture.create_from_image(simg.get_region(Rect2i(0, 0, hw_px, h_px)))
			right_tex = ImageTexture.create_from_image(simg.get_region(Rect2i(hw_px, 0, simg.get_width() - hw_px, h_px)))
	GameState.apply_printed_top(_strip_left, left_tex)
	GameState.apply_printed_top(_strip_right, right_tex)
	_tool_scissors.visible = true
	_tool_scissors.position = Vector3(0.0, 0.025, -0.14)
	_tool_scissors.rotation_degrees = Vector3(0.0, -90.0, 22.0)


func _enter_card_trim_phase() -> void:
	_strip_phase = 1
	_strip_left.visible = false
	_strip_right.visible = false
	_strip_guide.visible = false
	_card_zoom_root.visible = true
	_card_zoom_root.scale = Vector3.ONE
	_card_body.rotation_degrees = Vector3.ZERO
	GameState.apply_printed_top(_card_body, GameState.get_card_texture_for(_active_card_id))
	for i in range(4):
		_margin_meshes[i].visible = true
		_margin_guides[i].visible = true
		_corner_meshes[i].visible = true
		_corner_guides[i].visible = false
		_corner_notches[i].visible = false
	_emit_hud_state()


func _enter_corner_cut_phase() -> void:
	_strip_phase = 2
	for i in range(4):
		_margin_meshes[i].visible = false
		_margin_guides[i].visible = false
		_corner_meshes[i].visible = true
		_corner_guides[i].visible = true
		_set_guide_color(_corner_guides[i], Color(0.25, 0.98, 0.55))
		_corner_notches[i].visible = false
	GameState.play_step_complete_sfx()
	_emit_hud_state()


func _unhandled_input(event: InputEvent) -> void:
	if not _active or _completing:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		if _dragging:
			var hit := _raycast_workplane(event.position)
			if hit.has("pos"):
				_last_local_pos = hit["pos"]
				_has_last_pos = true
				_handle_drag(hit["pos"], 0.04)
		else:
			_has_last_pos = false
	elif event is InputEventScreenTouch:
		_dragging = event.pressed
		if _dragging:
			var hit := _raycast_workplane(event.position)
			if hit.has("pos"):
				_last_local_pos = hit["pos"]
				_has_last_pos = true
				_handle_drag(hit["pos"], 0.04)
		else:
			_has_last_pos = false
	elif event is InputEventMouseMotion or event is InputEventScreenDrag:
		var hit := _raycast_workplane(event.position)
		if hit.has("pos"):
			var p: Vector3 = hit["pos"]
			_update_tool_hover(p)
			_nudge_scraps_near(p)
			if _dragging:
				var dist := p.distance_to(_last_local_pos) if _has_last_pos else 0.01
				_handle_drag(p, clampf(dist * 3.5, 0.015, 0.14))
				_last_local_pos = p
				_has_last_pos = true


func _raycast_workplane(screen_pos: Vector2) -> Dictionary:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return {}
	var ray_orig := cam.project_ray_origin(screen_pos)
	var ray_dir := cam.project_ray_normal(screen_pos)
	var inv := global_transform.affine_inverse()
	var lo := inv * ray_orig
	var ld := (inv.basis * ray_dir).normalized()
	if absf(ld.y) < 0.0001:
		return {}
	var t := (0.012 - lo.y) / ld.y
	if t <= 0.0:
		return {}
	return {"pos": lo + ld * t}


func _update_tool_hover(p: Vector3) -> void:
	var clamped := Vector3(clampf(p.x, -0.24, 0.24), 0.0, clampf(p.z, -0.28, 0.28))
	if _mode == 0:
		_pencil_tip_mat.albedo_color = GameState.motif_color
		_tool_pencil.position = Vector3(clamped.x, 0.009 if _dragging else 0.028, clamped.z)
	elif _mode == 1 or _mode == 2:
		_tool_scissors.position = Vector3(clamped.x, 0.015 if _dragging else 0.030, clamped.z)
		if _dragging:
			_snip_phase += 0.22
			var snip := deg_to_rad(14.0 * absf(sin(_snip_phase)))
			_scissor_blade_a.rotation_degrees.y = rad_to_deg(snip)
			_scissor_blade_b.rotation_degrees.y = -rad_to_deg(snip)


func _handle_drag(p: Vector3, amount: float) -> void:
	if _mode == 0:
		_paint_3d_at(p, amount)
	elif _mode == 1:
		_cut_sheet_3d_at(p)
	elif _mode == 2:
		if _strip_phase == 0:
			_split_strip_3d_at(p)
		elif _strip_phase == 1:
			_trim_margin_3d_at(p)
		elif _strip_phase == 2:
			_cut_corner_3d_at(p)


func _paint_3d_at(p: Vector3, amount: float) -> void:
	var centers := [
		Vector2(-0.085, -0.115),
		Vector2(0.085, -0.115),
		Vector2(-0.085, 0.115),
		Vector2(0.085, 0.115),
	]
	var art_w := 0.112
	var art_h := 0.112
	var changed := false
	for i in range(4):
		var c: Vector2 = centers[i]
		# Art window sits slightly above card center (z - 0.018)
		var dx := p.x - c.x
		var dz := p.z - (c.y - 0.018)
		if absf(dx) <= art_w * 0.52 and absf(dz) <= art_h * 0.52:
			var u := clampf((dx + art_w * 0.5) / art_w, 0.0, 0.999)
			var v := clampf((dz + art_h * 0.5) / art_h, 0.0, 0.999)
			var px := clampi(int(u * 16.0), 0, 15)
			var py := clampi(int(v * 16.0), 0, 15)
			var img := _card_images[i]
			for ox in range(-1, 2):
				for oz in range(-1, 2):
					if absf(ox) + absf(oz) <= 1:
						var tx := clampi(px + ox, 0, 15)
						var ty := clampi(py + oz, 0, 15)
						img.set_pixel(tx, ty, GameState.motif_color)
			_card_textures[i].update(GameState.build_card_preview_image(img))
			var prev_done := _card_progress[i] >= 0.999
			_card_progress[i] = clampf(_card_progress[i] + amount * 2.2, 0.0, 1.0)
			_raw_prog_bars[i].scale.x = maxf(0.05, _card_progress[i])
			if not prev_done and _card_progress[i] >= 0.999:
				var pbmat := _raw_prog_bars[i].get_surface_override_material(0) as StandardMaterial3D
				pbmat.albedo_color = Color(0.25, 0.95, 0.45)
				pbmat.emission = Color(0.15, 0.75, 0.3)
				GameState.play_step_complete_sfx()
			changed = true
	if not changed:
		return
	var total := 0.0
	var done_cnt := 0
	for cp in _card_progress:
		total += cp
		if cp >= 0.999:
			done_cnt += 1
	var avg := total * 0.25
	if avg - _last_tick >= 0.16:
		_last_tick = avg
		GameState.play_tick_sfx(avg)
	_emit_hud_state()
	if done_cnt >= 4:
		_completing = true
		GameState.set_hand_sheet_arts(_card_images)
		GameState.play_step_complete_sfx()
		get_tree().create_timer(0.32).timeout.connect(_finish_craft)


func _cut_sheet_3d_at(p: Vector3) -> void:
	if absf(p.z) > 0.16:
		return
	if not _has_cut_start:
		_cut_start_pt = p
		_has_cut_start = true
	_cut_end_pt = p
	var prog := clampf((p.x + 0.16) / 0.32, 0.0, 1.0)
	if prog > _cut_progress:
		_cut_progress = prog
		_dev_accum += absf(p.z)
		_signed_dev_accum += p.z
		_dev_samples += 1
		var split_gap := _cut_progress * 0.014
		_sheet_top.position.z = -0.1295 - split_gap
		_sheet_bottom.position.z = 0.1295 + split_gap
		var col := Color(0.25, 0.95, 0.48) if absf(p.z) < 0.02 else (Color(1.0, 0.82, 0.22) if absf(p.z) < 0.045 else Color(1.0, 0.3, 0.25))
		_set_guide_color(_sheet_guide, col)
		if _cut_progress - _last_tick >= 0.16:
			_last_tick = _cut_progress
			GameState.play_tick_sfx(_cut_progress)
			var chip := BoxMesh.new()
			chip.size = Vector3(0.014, 0.004, 0.010)
			_spawn_falling_scrap(chip, _work_root.global_transform * Vector3(p.x, 0.015, p.z), Color(0.95, 0.92, 0.85))
		_emit_hud_state()
	if _cut_progress >= 0.96:
		var avg_dev := _dev_accum / float(maxi(1, _dev_samples))
		var avg_signed := _signed_dev_accum / float(maxi(1, _dev_samples))
		var dx := maxf(0.05, _cut_end_pt.x - _cut_start_pt.x)
		var cut_angle_deg := clampf(rad_to_deg(atan2(_cut_end_pt.z - _cut_start_pt.z, dx)), -14.0, 14.0)
		_accuracy = 1.20 if avg_dev < 0.018 else (1.02 if avg_dev < 0.036 else 0.68)
		_cut_info = {
			"offset_y": clampf(avg_signed / 0.11, -0.45, 0.45),
			"skew_deg": cut_angle_deg if avg_dev >= 0.018 else 0.0,
		}
		GameState.play_cut_sfx()
		_sheet_top.visible = false
		_sheet_bottom.visible = false
		_sheet_guide.visible = false
		var skew := clampf(avg_dev * 120.0, 0.0, 6.0) if _accuracy < 0.85 else 0.6
		_spawn_phys_box_piece(Vector3(0.36, 0.005, 0.25), Vector3(0.0, 0.01, -0.125 + avg_signed * 0.4), GameState.get_miscut_strip_texture(_active_card_id, 0, _accuracy, _cut_info), Color(0.95, 0.93, 0.88), Vector3(randf_range(-0.08, 0.08), 0.32, -0.28), Vector3(0.0, skew, 0.0))
		_spawn_phys_box_piece(Vector3(0.36, 0.005, 0.25), Vector3(0.0, 0.01, 0.125 + avg_signed * 0.4), GameState.get_miscut_strip_texture(_active_card_id, 1, _accuracy, _cut_info), Color(0.95, 0.93, 0.88), Vector3(randf_range(-0.08, 0.08), 0.32, 0.28), Vector3(0.0, -skew, 0.0))
		_advance_or_finish_cut()


func _split_strip_3d_at(p: Vector3) -> void:
	if absf(p.x) > 0.16:
		return
	if not _has_cut_start:
		_cut_start_pt = p
		_has_cut_start = true
	_cut_end_pt = p
	var prog := clampf((p.z + 0.11) / 0.22, 0.0, 1.0)
	if prog > _cut_progress:
		_cut_progress = prog
		_dev_accum += absf(p.x)
		_signed_dev_accum += p.x
		_dev_samples += 1
		var split_gap := _cut_progress * 0.014
		_strip_left.position.x = -0.091 - split_gap
		_strip_right.position.x = 0.091 + split_gap
		var col := Color(0.25, 0.95, 0.48) if absf(p.x) < 0.02 else (Color(1.0, 0.82, 0.22) if absf(p.x) < 0.045 else Color(1.0, 0.3, 0.25))
		_set_guide_color(_strip_guide, col)
		if _cut_progress - _last_tick >= 0.18:
			_last_tick = _cut_progress
			GameState.play_tick_sfx(_cut_progress)
			var chip := BoxMesh.new()
			chip.size = Vector3(0.010, 0.004, 0.014)
			_spawn_falling_scrap(chip, _work_root.global_transform * Vector3(p.x, 0.015, p.z), Color(0.95, 0.92, 0.85))
		_emit_hud_state()
	if _cut_progress >= 0.95:
		var avg_signed := _signed_dev_accum / float(maxi(1, _dev_samples))
		var dz := maxf(0.05, _cut_end_pt.z - _cut_start_pt.z)
		var cut_angle_deg := clampf(rad_to_deg(atan2(_cut_end_pt.x - _cut_start_pt.x, dz)), -14.0, 14.0)
		_cut_info["offset_x"] = clampf(avg_signed / 0.09, -0.45, 0.45)
		_cut_info["skew_deg"] = cut_angle_deg if absf(avg_signed) >= 0.015 else 0.0
		GameState.play_cut_sfx()
		_strip_left.visible = false
		_strip_right.visible = false
		_strip_guide.visible = false
		var stex := GameState.get_strip_texture_for(_active_card_id, _cut_step % 2)
		var ltex: Texture2D = stex
		var rtex: Texture2D = stex
		if stex != null:
			var simg := stex.get_image()
			if simg != null and simg.get_width() >= 208:
				var hw_px := simg.get_width() / 2
				var h_px := simg.get_height()
				ltex = ImageTexture.create_from_image(simg.get_region(Rect2i(0, 0, hw_px, h_px)))
				rtex = ImageTexture.create_from_image(simg.get_region(Rect2i(hw_px, 0, simg.get_width() - hw_px, h_px)))
		_spawn_phys_box_piece(Vector3(0.182, 0.005, 0.259), Vector3(-0.091, 0.01, 0.0), ltex, Color(0.95, 0.93, 0.88), Vector3(-0.34, 0.35, randf_range(-0.08, 0.08)), Vector3(0.0, 2.5, 1.5))
		_spawn_phys_box_piece(Vector3(0.182, 0.005, 0.259), Vector3(0.091, 0.01, 0.0), rtex, Color(0.95, 0.93, 0.88), Vector3(0.38, 0.38, randf_range(-0.08, 0.08)), Vector3(0.0, -2.5, -1.5))
		get_tree().create_timer(0.28).timeout.connect(_enter_card_trim_phase)


func _trim_margin_3d_at(p: Vector3) -> void:
	# Convert p into _card_zoom_root local coords
	var lz := p / _card_zoom_root.scale.x
	var hw := CW * 0.5
	var hh := CH * 0.5
	var hit := -1
	if not _edges_trimmed[0] and absf(lz.x) <= hw + 0.03 and absf(lz.z + hh + 0.012) <= 0.026:
		hit = 0
	elif not _edges_trimmed[1] and absf(lz.x) <= hw + 0.03 and absf(lz.z - (hh + 0.012)) <= 0.026:
		hit = 1
	elif not _edges_trimmed[2] and absf(lz.z) <= hh + 0.02 and absf(lz.x + hw + 0.012) <= 0.026:
		hit = 2
	elif not _edges_trimmed[3] and absf(lz.z) <= hh + 0.02 and absf(lz.x - (hw + 0.012)) <= 0.026:
		hit = 3
	if hit == -1:
		return
	_edges_trimmed[hit] = true
	_margin_meshes[hit].visible = false
	_margin_guides[hit].visible = false
	_spawn_falling_scrap(_margin_meshes[hit].mesh, _card_zoom_root.global_transform * _margin_meshes[hit].position, Color(0.95, 0.93, 0.88))
	GameState.play_cut_sfx()
	var done_cnt := 0
	for b in _edges_trimmed:
		if b: done_cnt += 1
	_emit_hud_state()
	if done_cnt >= 4:
		get_tree().create_timer(0.22).timeout.connect(_enter_corner_cut_phase)


func _cut_corner_3d_at(p: Vector3) -> void:
	var lz := p / _card_zoom_root.scale.x
	var hw := CW * 0.5
	var hh := CH * 0.5
	var corners := [
		{"v": Vector2(-hw, -hh), "sx": 1.0, "sz": 1.0},
		{"v": Vector2(hw, -hh), "sx": -1.0, "sz": 1.0},
		{"v": Vector2(-hw, hh), "sx": 1.0, "sz": -1.0},
		{"v": Vector2(hw, hh), "sx": -1.0, "sz": -1.0},
	]
	for ci in range(4):
		if _corners_cut[ci]:
			continue
		var c: Dictionary = corners[ci]
		var v: Vector2 = c["v"]
		var sx: float = c["sx"]
		var sz: float = c["sz"]
		var pt := Vector2(lz.x, lz.z)
		if pt.distance_to(v) <= 0.055:
			# Measure how deep along the 45-degree diagonal from the corner vertex the cut occurred
			var into_x := (pt.x - v.x) * sx
			var into_z := (pt.y - v.y) * sz
			var diag_d := (into_x + into_z) * 0.7071
			var err := diag_d - IDEAL_CORNER_D
			_corners_cut[ci] = true
			_corner_meshes[ci].visible = false
			_corner_guides[ci].visible = false
			_spawn_falling_scrap(_corner_meshes[ci].mesh, _card_zoom_root.global_transform * _corner_meshes[ci].position, Color(0.93, 0.90, 0.84))
			GameState.play_cut_sfx()

			if err > 0.012:
				# Cut TOO DEEP into the 3D card — reveal visible missing/damaged notch!
				_corner_notches[ci].visible = true
				_corner_notch_states[ci] = 2
				_corner_scores[ci] = 0.58
				GameState.play_error_sfx()
				GameState.toast_message.emit("Zu tief geschnitten! Ecke beschädigt!")
			elif err < -0.012:
				# Cut too shallow — rough/stubby corner
				_corner_notch_states[ci] = 1
				_corner_scores[ci] = 0.78
			else:
				# Clean Mint corner!
				_corner_notch_states[ci] = 0
				_corner_scores[ci] = 1.18
				GameState.play_tick_sfx(0.95)
			_emit_hud_state()

			var done_cnt := 0
			for b in _corners_cut:
				if b: done_cnt += 1
			if done_cnt >= 4:
				var sum_c := 0.0
				for sc in _corner_scores:
					sum_c += sc
				var corner_avg := sum_c * 0.25
				var split_dev := _dev_accum / float(maxi(1, _dev_samples))
				var split_mult := 1.08 if split_dev < 0.02 else (0.95 if split_dev < 0.04 else 0.74)
				_accuracy = clampf(corner_avg * split_mult, 0.52, 1.25)
				_cut_info["notches"] = _corner_notch_states.duplicate()
				_advance_or_finish_cut()
			break


func _spawn_phys_box_piece(box_size: Vector3, local_pos: Vector3, tex: Texture2D, col: Color, impulse: Vector3, ang_vel: Vector3) -> void:
	var rb := RigidBody3D.new()
	rb.mass = 0.08
	rb.collision_layer = 0
	rb.collision_mask = 129 if _from_table else 1
	rb.position = local_pos
	var c := CollisionShape3D.new()
	var cs := BoxShape3D.new()
	cs.size = box_size
	c.shape = cs
	rb.add_child(c)
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = box_size
	m.mesh = bm
	GameState.apply_printed_top(m, tex, col)
	rb.add_child(m)
	_scraps_root.add_child(rb)
	rb.apply_central_impulse(global_transform.basis * impulse)
	rb.angular_velocity = ang_vel
	_phys_scraps.append(rb)
	get_tree().create_timer(1.8).timeout.connect(func():
		if is_instance_valid(rb):
			rb.queue_free()
	)


func _spawn_falling_scrap(mesh: Mesh, world_pos: Vector3, col: Color) -> void:
	var rb := RigidBody3D.new()
	rb.mass = 0.04
	rb.collision_layer = 0
	rb.collision_mask = 129 if _from_table else 1
	var c := CollisionShape3D.new()
	var cs := BoxShape3D.new()
	cs.size = Vector3(0.04, 0.008, 0.04)
	c.shape = cs
	rb.add_child(c)
	var m := MeshInstance3D.new()
	m.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	m.set_surface_override_material(0, mat)
	rb.add_child(m)
	_scraps_root.add_child(rb)
	rb.global_position = world_pos
	rb.apply_central_impulse(global_transform.basis * Vector3(randf_range(-0.18, 0.18), randf_range(0.14, 0.30), randf_range(-0.18, 0.18)))
	rb.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))
	_phys_scraps.append(rb)
	get_tree().create_timer(2.2).timeout.connect(func():
		if is_instance_valid(rb):
			rb.queue_free()
	)


func _nudge_scraps_near(local_p: Vector3) -> void:
	var world_p := global_transform * local_p
	for rb in _phys_scraps:
		if not is_instance_valid(rb):
			continue
		var diff := rb.global_position - world_p
		if diff.length() < 0.14:
			var push := diff.normalized() * 0.018 + Vector3(0.0, 0.01, 0.0)
			rb.apply_central_impulse(push)


func _clear_scraps() -> void:
	for rb in _phys_scraps:
		if is_instance_valid(rb):
			rb.queue_free()
	_phys_scraps.clear()


func _process(_delta: float) -> void:
	pass


func _advance_or_finish_cut() -> void:
	if _cut_step + 1 < _cut_total:
		_cut_step += 1
		_cut_progress = 0.0
		_last_tick = 0.0
		if _mode == 1:
			get_tree().create_timer(0.30).timeout.connect(_init_mode1)
		else:
			get_tree().create_timer(0.35).timeout.connect(_init_mode2)
		_emit_hud_state()
	else:
		_completing = true
		if _mode == 2 and _card_zoom_root.visible:
			var tw := create_tween()
			tw.tween_property(_card_zoom_root, "rotation_degrees:y", 18.0, 0.25).set_trans(Tween.TRANS_BACK)
		_emit_hud_state()
		get_tree().create_timer(0.42).timeout.connect(_finish_craft)


func _finish_craft() -> void:
	if not _active:
		return
	var res := GameState.perform_hand_craft(_from_table, _accuracy, _cut_info)
	stop_craft()
	craft_completed.emit(res)


func _emit_hud_state() -> void:
	var title := ""
	var inst := ""
	var prog := 0.0
	var show_colors := (_mode == 0)
	var prefix := "BASTELTISCH: " if _from_table else ""
	if _mode == 0:
		var done_cnt := 0
		var sum_p := 0.0
		for cp in _card_progress:
			sum_p += cp
			if cp >= 0.999: done_cnt += 1
		title = prefix + "3D-PINSEL — ALLE 4 KARTEN BEMALEN"
		inst = "Direkt auf dem 3D-Bogen alle 4 Karten bemalen (%d/4)" % done_cnt
		prog = (sum_p * 0.25) * 100.0
	elif _mode == 1:
		title = prefix + "3D-SCHERE — BOGEN SCHNEIDEN (%d/%d)" % [_cut_step + 1, _cut_total]
		inst = "Schere von LINKS nach RECHTS über die grüne 3D-Linie ziehen!"
		prog = ((float(_cut_step) + _cut_progress) / float(_cut_total)) * 100.0
	elif _mode == 2:
		title = prefix + "3D-SCHERE — KARTE SCHNEIDEN (%d/%d)" % [_cut_step + 1, _cut_total]
		if _strip_phase == 0:
			inst = "1. Streifen mittig von OBEN nach UNTEN durchschneiden!"
			prog = ((float(_cut_step) + _cut_progress * 0.3) / float(_cut_total)) * 100.0
		elif _strip_phase == 1:
			var m_done := 0
			for b in _edges_trimmed:
				if b: m_done += 1
			inst = "2. Die 4 weißen 3D-Papierränder abschneiden (%d/4)!" % m_done
			prog = ((float(_cut_step) + 0.3 + 0.35 * (float(m_done) / 4.0)) / float(_cut_total)) * 100.0
		else:
			var c_done := 0
			for b in _corners_cut:
				if b: c_done += 1
			inst = "3. Alle 4 Ecken der 3D-Karte exakt auf der Linie abschneiden (%d/4)!" % c_done
			prog = ((float(_cut_step) + 0.65 + 0.35 * (float(c_done) / 4.0)) / float(_cut_total)) * 100.0
	craft_state_updated.emit({
		"visible": true,
		"title": title,
		"instruction": inst,
		"progress": prog,
		"show_colors": show_colors,
	})
