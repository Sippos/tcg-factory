#!/usr/bin/env python3
"""Generate detailed, beveled high-poly Blender source meshes (*_raw.glb) for all remaining TCG Factory 3D objects."""

import math
import os
import sys

import bpy
from mathutils import Vector

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

from prepare_glb_for_godot import clear_scene


def add_bevel_box(
    size: tuple[float, float, float],
    loc: tuple[float, float, float],
    rot_deg: tuple[float, float, float] = (0.0, 0.0, 0.0),
    bevel_w: float = 0.012,
    segments: int = 2,
) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, 0, 0))
    obj = bpy.context.active_object
    obj.scale = size
    bpy.ops.object.transform_apply(scale=True)
    if bevel_w > 0.0:
        bev = obj.modifiers.new("Bevel", "BEVEL")
        bev.width = bevel_w
        bev.segments = segments
        bev.limit_method = "ANGLE"
        bpy.ops.object.modifier_apply(modifier=bev.name)
    obj.rotation_euler = tuple(math.radians(a) for a in rot_deg)
    obj.location = loc
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return obj


def add_cyl(
    radius: float,
    depth: float,
    loc: tuple[float, float, float],
    rot_deg: tuple[float, float, float] = (0.0, 0.0, 0.0),
    verts: int = 20,
) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=depth, location=(0, 0, 0))
    obj = bpy.context.active_object
    obj.rotation_euler = tuple(math.radians(a) for a in rot_deg)
    obj.location = loc
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return obj


def join_and_export(objs: list[bpy.types.Object], out_path: str) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1:
        bpy.ops.object.join()
    res = bpy.context.active_object
    res.name = "HighPolySource"
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        use_selection=True,
        export_format="GLB",
        export_materials="NONE",
        export_apply=True,
    )
    print(f"Generated high-poly source: {out_path}")


def build_workbench_frame(w: float = 1.46, d: float = 0.96, h: float = 0.85, top_thick: float = 0.065) -> list[bpy.types.Object]:
    objs = []
    # Top slab (top surface at z = h)
    objs.append(add_bevel_box((w, d, top_thick), (0, 0, h - top_thick * 0.5), bevel_w=0.012))
    # Apron rails under top
    objs.append(add_bevel_box((w - 0.14, d - 0.14, 0.07), (0, 0, h - top_thick - 0.035), bevel_w=0.008))
    # 4 legs + rubber leveling feet
    leg_h = h - top_thick - 0.03
    for sx in (-w * 0.5 + 0.09, w * 0.5 - 0.09):
        for sy in (-d * 0.5 + 0.09, d * 0.5 - 0.09):
            objs.append(add_bevel_box((0.065, 0.065, leg_h), (sx, sy, 0.03 + leg_h * 0.5), bevel_w=0.008))
            objs.append(add_cyl(0.045, 0.03, (sx, sy, 0.015), verts=14))
    # Lower crossbars
    for sx in (-w * 0.5 + 0.09, w * 0.5 - 0.09):
        objs.append(add_bevel_box((0.04, d - 0.18, 0.04), (sx, 0, 0.18), bevel_w=0.005))
    objs.append(add_bevel_box((w - 0.18, 0.04, 0.04), (0, d * 0.5 - 0.09, 0.18), bevel_w=0.005))
    return objs


def build_card_terminal(out_path: str) -> None:
    clear_scene()
    objs = []
    # Base plinth + feet
    for sx in (-0.32, 0.32):
        for sy in (-0.26, 0.26):
            objs.append(add_cyl(0.045, 0.04, (sx, sy, 0.02), verts=14))
    objs.append(add_bevel_box((0.78, 0.64, 0.08), (0, 0, 0.08), bevel_w=0.015))
    # Lower cabinet body
    objs.append(add_bevel_box((0.70, 0.56, 0.66), (0, 0.02, 0.45), bevel_w=0.018))
    # Angled card scanner console shelf
    objs.append(add_bevel_box((0.68, 0.34, 0.10), (0, -0.18, 0.78), rot_deg=(18, 0, 0), bevel_w=0.012))
    # Card scanner slot housing
    objs.append(add_bevel_box((0.24, 0.14, 0.06), (0.16, -0.22, 0.85), rot_deg=(18, 0, 0), bevel_w=0.008))
    # Monitor neck
    objs.append(add_bevel_box((0.26, 0.22, 0.22), (0, 0.08, 0.88), bevel_w=0.012))
    # Upper monitor hood (facing -Y)
    objs.append(add_bevel_box((0.74, 0.42, 0.48), (0, -0.02, 1.12), rot_deg=(-8, 0, 0), bevel_w=0.020))
    # Recessed screen backing
    objs.append(add_bevel_box((0.62, 0.06, 0.36), (0, -0.22, 1.12), rot_deg=(-8, 0, 0), bevel_w=0.008))
    join_and_export(objs, out_path)


def build_paper_rack(out_path: str) -> None:
    clear_scene()
    objs = build_workbench_frame(1.46, 0.96, 0.84, 0.05)
    # Middle shelf + paper ream stacks on shelf
    objs.append(add_bevel_box((1.34, 0.84, 0.035), (0, 0, 0.24), bevel_w=0.006))
    for rx in (-0.36, 0.0, 0.36):
        objs.append(add_bevel_box((0.28, 0.38, 0.14), (rx, -0.08, 0.33), bevel_w=0.006))
    # Side guard rails on top
    for sx in (-0.70, 0.70):
        objs.append(add_bevel_box((0.04, 0.92, 0.06), (sx, 0, 0.85), bevel_w=0.006))
    objs.append(add_bevel_box((1.44, 0.04, 0.06), (0, 0.46, 0.85), bevel_w=0.006))
    join_and_export(objs, out_path)


def build_shipping_crate(out_path: str) -> None:
    clear_scene()
    objs = []
    # Pallet skids
    for sy in (-0.36, 0.0, 0.36):
        objs.append(add_bevel_box((1.40, 0.14, 0.09), (0, sy, 0.045), bevel_w=0.008))
    # Main wooden crate body
    objs.append(add_bevel_box((1.36, 0.88, 0.70), (0, 0, 0.44), bevel_w=0.015))
    # Top lid (top at z = 0.85)
    objs.append(add_bevel_box((1.44, 0.96, 0.06), (0, 0, 0.82), bevel_w=0.012))
    # Corner vertical battens
    for sx in (-0.65, 0.65):
        for sy in (-0.41, 0.41):
            objs.append(add_bevel_box((0.10, 0.10, 0.74), (sx, sy, 0.46), bevel_w=0.008))
    # Side horizontal slats
    for sz in (0.24, 0.48, 0.68):
        objs.append(add_bevel_box((1.40, 0.92, 0.05), (0, 0, sz), bevel_w=0.006))
    join_and_export(objs, out_path)


def build_basket(out_path: str) -> None:
    clear_scene()
    objs = []
    # Base plate
    objs.append(add_bevel_box((0.64, 0.50, 0.045), (0, 0, 0.0225), bevel_w=0.008))
    # 4 corner posts
    for sx in (-0.30, 0.30):
        for sy in (-0.23, 0.23):
            objs.append(add_bevel_box((0.055, 0.055, 0.40), (sx, sy, 0.22), bevel_w=0.008))
    # Slatted walls (front/back/left/right)
    for sz in (0.12, 0.25, 0.39):
        for sy in (-0.24, 0.24):
            objs.append(add_bevel_box((0.64, 0.032, 0.065), (0, sy, sz), bevel_w=0.006))
        for sx in (-0.31, 0.31):
            objs.append(add_bevel_box((0.032, 0.50, 0.065), (sx, 0, sz), bevel_w=0.006))
    # Top reinforced rim
    for sy in (-0.24, 0.24):
        objs.append(add_bevel_box((0.68, 0.05, 0.045), (0, sy, 0.42), bevel_w=0.008))
    for sx in (-0.31, 0.31):
        objs.append(add_bevel_box((0.05, 0.54, 0.045), (sx, 0, 0.42), bevel_w=0.008))
    join_and_export(objs, out_path)


def build_craft_table(out_path: str) -> None:
    clear_scene()
    objs = build_workbench_frame(1.48, 0.98, 0.84, 0.065)
    # Under-table tool drawer + handle
    objs.append(add_bevel_box((0.54, 0.48, 0.13), (-0.34, -0.18, 0.70), bevel_w=0.010))
    objs.append(add_bevel_box((0.14, 0.03, 0.025), (-0.34, -0.44, 0.70), bevel_w=0.005))
    # Raised green cutting mat (top at z = 0.85)
    objs.append(add_bevel_box((0.96, 0.72, 0.014), (0, 0, 0.843), bevel_w=0.004))
    join_and_export(objs, out_path)


def build_cut_table(out_path: str) -> None:
    clear_scene()
    objs = build_workbench_frame(1.48, 0.98, 0.85, 0.07)
    # Side ruler / alignment rails outside the workbed
    objs.append(add_bevel_box((0.07, 0.86, 0.04), (-0.66, 0, 0.86), bevel_w=0.006))
    objs.append(add_bevel_box((0.07, 0.86, 0.04), (0.66, 0, 0.86), bevel_w=0.006))
    # Back paper stop bar
    objs.append(add_bevel_box((1.30, 0.05, 0.045), (0, 0.43, 0.865), bevel_w=0.006))
    # Front measurement dial
    objs.append(add_cyl(0.055, 0.05, (0.48, -0.49, 0.78), rot_deg=(90, 0, 0), verts=16))
    join_and_export(objs, out_path)


def build_punch_table(out_path: str) -> None:
    clear_scene()
    objs = build_workbench_frame(1.48, 0.98, 0.85, 0.08)
    # Heavy rear guide columns (outside workbed y=0.43)
    for sx in (-0.36, 0.36):
        objs.append(add_cyl(0.042, 0.46, (sx, 0.42, 1.06), verts=16))
    # Rear bridge yoke
    objs.append(add_bevel_box((0.88, 0.14, 0.10), (0, 0.42, 1.26), bevel_w=0.012))
    # Side yellow safety bumpers
    for sx in (-0.68, 0.68):
        objs.append(add_bevel_box((0.08, 0.86, 0.05), (sx, 0, 0.86), bevel_w=0.008))
    join_and_export(objs, out_path)


def build_sort_table(out_path: str) -> None:
    clear_scene()
    objs = build_workbench_frame(1.48, 0.98, 0.85, 0.065)
    # Rear inspection lamp / scanner arch (at y=0.44, clear of bed)
    for sx in (-0.34, 0.34):
        objs.append(add_bevel_box((0.06, 0.06, 0.38), (sx, 0.43, 1.02), bevel_w=0.008))
    objs.append(add_bevel_box((0.76, 0.12, 0.07), (0, 0.39, 1.20), rot_deg=(15, 0, 0), bevel_w=0.010))
    # Side tray rims
    objs.append(add_bevel_box((0.04, 0.84, 0.04), (-0.68, 0, 0.86), bevel_w=0.005))
    objs.append(add_bevel_box((0.04, 0.84, 0.04), (0.68, 0, 0.86), bevel_w=0.005))
    join_and_export(objs, out_path)


def build_booster_table(out_path: str) -> None:
    clear_scene()
    objs = build_workbench_frame(1.48, 0.98, 0.85, 0.07)
    # Rear foil-roll dispenser posts + horizontal foil roll
    for sx in (-0.34, 0.34):
        objs.append(add_bevel_box((0.06, 0.08, 0.32), (sx, 0.42, 1.00), bevel_w=0.008))
    objs.append(add_cyl(0.075, 0.64, (0, 0.42, 1.08), rot_deg=(0, 90, 0), verts=18))
    # Front digital sealer control box
    objs.append(add_bevel_box((0.36, 0.08, 0.14), (0, -0.49, 0.72), bevel_w=0.010))
    join_and_export(objs, out_path)


def build_holo_table(out_path: str) -> None:
    clear_scene()
    objs = build_workbench_frame(1.48, 0.98, 0.85, 0.07)
    # Side laminator towers + glowing UV roller bar at back
    for sx in (-0.64, 0.64):
        objs.append(add_bevel_box((0.12, 0.24, 0.28), (sx, 0.34, 0.98), bevel_w=0.012))
    objs.append(add_cyl(0.055, 1.20, (0, 0.36, 1.02), rot_deg=(0, 90, 0), verts=18))
    objs.append(add_bevel_box((1.24, 0.10, 0.06), (0, 0.36, 1.12), bevel_w=0.008))
    join_and_export(objs, out_path)


def build_grading_table(out_path: str) -> None:
    clear_scene()
    objs = build_workbench_frame(1.48, 0.98, 0.85, 0.07)
    # Rear hinge & laser scanner bridge
    objs.append(add_bevel_box((0.52, 0.12, 0.24), (-0.10, 0.40, 0.96), bevel_w=0.010))
    # Side laser emitter housing
    objs.append(add_bevel_box((0.10, 0.36, 0.12), (-0.66, 0.0, 0.90), bevel_w=0.010))
    objs.append(add_bevel_box((0.10, 0.36, 0.12), (0.66, 0.0, 0.90), bevel_w=0.010))
    # Front caliper display
    objs.append(add_bevel_box((0.30, 0.06, 0.11), (-0.10, -0.49, 0.74), bevel_w=0.008))
    join_and_export(objs, out_path)


def build_overdrive_lever(out_path: str) -> None:
    clear_scene()
    objs = []
    # Stepped heavy base
    objs.append(add_bevel_box((0.52, 0.52, 0.09), (0, 0, 0.045), bevel_w=0.012))
    # Main pedestal column
    objs.append(add_bevel_box((0.42, 0.42, 0.74), (0, 0, 0.45), bevel_w=0.018))
    # Top hazard plate (top at z = 0.88)
    objs.append(add_bevel_box((0.46, 0.46, 0.06), (0, 0, 0.85), bevel_w=0.010))
    # Side conduit & front switch badge
    objs.append(add_cyl(0.03, 0.56, (0.23, 0, 0.42), verts=12))
    objs.append(add_bevel_box((0.26, 0.04, 0.16), (0, -0.22, 0.58), bevel_w=0.006))
    join_and_export(objs, out_path)


def build_master_press(out_path: str) -> None:
    clear_scene()
    objs = []
    # Heavy stepped vault base
    objs.append(add_bevel_box((1.30, 1.00, 0.14), (0, 0, 0.07), bevel_w=0.018))
    objs.append(add_bevel_box((1.16, 0.90, 0.54), (0, 0, 0.41), bevel_w=0.020))
    # Twin thick vertical pillars
    for sx in (-0.48, 0.48):
        objs.append(add_bevel_box((0.16, 0.22, 1.18), (sx, 0, 1.26), bevel_w=0.016))
        objs.append(add_bevel_box((0.20, 0.26, 0.09), (sx, 0, 0.72), bevel_w=0.010))
    # Top hydraulic crown + center cylinder
    objs.append(add_bevel_box((1.24, 0.58, 0.16), (0, 0, 1.82), bevel_w=0.018))
    objs.append(add_cyl(0.14, 0.20, (0, 0, 1.90), verts=18))
    join_and_export(objs, out_path)


def build_print_station(out_path: str) -> None:
    clear_scene()
    objs = build_workbench_frame(1.48, 0.98, 0.85, 0.065)
    # Lower supply shelf with paper ream
    objs.append(add_bevel_box((1.24, 0.74, 0.03), (0.0, 0.0, 0.20), bevel_w=0.005))
    objs.append(add_bevel_box((0.36, 0.44, 0.09), (-0.28, 0.0, 0.26), bevel_w=0.004))
    # Left ink well rim & rear hinge mount (clear of central workbed |x|<0.42)
    objs.append(add_bevel_box((0.20, 0.26, 0.025), (-0.50, 0.12, 0.86), bevel_w=0.004))
    objs.append(add_bevel_box((0.44, 0.07, 0.045), (0.0, 0.40, 0.87), bevel_w=0.005))
    # Rear-left 4 compact CMYK ink bottles
    for idx in range(4):
        bx = -0.58 + idx * 0.055
        objs.append(add_cyl(0.020, 0.085, (bx, 0.38, 0.89), verts=12))
    # Front-right compact printer control pad
    objs.append(add_bevel_box((0.24, 0.08, 0.07), (0.46, -0.46, 0.82), rot_deg=(24, 0, 0), bevel_w=0.006))
    join_and_export(objs, out_path)


def build_jumbo_roll(out_path: str) -> None:
    clear_scene()
    objs = []
    # Heavy steel base frame + 4 leveling feet
    for sx in (-0.60, 0.60):
        for sy in (-0.40, 0.40):
            objs.append(add_cyl(0.05, 0.04, (sx, sy, 0.02), verts=14))
    objs.append(add_bevel_box((1.42, 0.92, 0.09), (0.0, 0.0, 0.085), bevel_w=0.012))
    # Twin A-frame side uprights + bearing housings
    for sx in (-0.58, 0.58):
        objs.append(add_bevel_box((0.12, 0.62, 0.48), (sx, 0.08, 0.36), bevel_w=0.012))
        objs.append(add_bevel_box((0.11, 0.28, 0.54), (sx, 0.12, 0.74), bevel_w=0.012))
        objs.append(add_cyl(0.09, 0.14, (sx, 0.12, 0.96), rot_deg=(0, 90, 0), verts=16))
    # Rear crossbeam & tension bar
    objs.append(add_bevel_box((1.24, 0.10, 0.12), (0.0, 0.34, 0.56), bevel_w=0.010))
    objs.append(add_cyl(0.035, 1.08, (0.0, -0.14, 0.66), rot_deg=(0, 90, 0), verts=16))
    # Front sheet delivery chute / feed deck
    objs.append(add_bevel_box((1.06, 0.38, 0.06), (0.0, -0.26, 0.54), rot_deg=(12, 0, 0), bevel_w=0.008))
    # Side motor & control box
    objs.append(add_bevel_box((0.16, 0.26, 0.24), (0.68, -0.14, 0.46), bevel_w=0.010))
    join_and_export(objs, out_path)


def build_offset_press(out_path: str) -> None:
    clear_scene()
    objs = []
    # Heavy cast-iron base plinth + cabinet
    objs.append(add_bevel_box((1.54, 0.98, 0.12), (0.0, 0.0, 0.06), bevel_w=0.014))
    objs.append(add_bevel_box((1.38, 0.86, 0.48), (0.0, 0.0, 0.36), bevel_w=0.016))
    # Twin heavy side frames
    for sx in (-0.58, 0.58):
        objs.append(add_bevel_box((0.12, 0.84, 0.64), (sx, 0.0, 0.86), bevel_w=0.014))
        objs.append(add_cyl(0.11, 0.15, (sx, -0.12, 0.88), rot_deg=(0, 90, 0), verts=16))
        objs.append(add_cyl(0.11, 0.15, (sx, 0.16, 0.94), rot_deg=(0, 90, 0), verts=16))
    # Top bridge & 4 CMYK ink reservoir tanks
    objs.append(add_bevel_box((1.28, 0.26, 0.12), (0.0, 0.26, 1.14), bevel_w=0.012))
    for idx in range(4):
        tx = -0.36 + idx * 0.24
        objs.append(add_bevel_box((0.16, 0.18, 0.14), (tx, 0.26, 1.24), bevel_w=0.008))
    # Left feed tray & right delivery deck
    objs.append(add_bevel_box((0.36, 0.64, 0.05), (-0.70, 0.0, 0.68), rot_deg=(0, 14, 0), bevel_w=0.008))
    objs.append(add_bevel_box((0.38, 0.64, 0.05), (0.70, 0.0, 0.62), bevel_w=0.008))
    # Front operator console
    objs.append(add_bevel_box((0.46, 0.14, 0.18), (0.0, -0.46, 0.68), rot_deg=(26, 0, 0), bevel_w=0.010))
    join_and_export(objs, out_path)


def build_hydraulic_punch(out_path: str) -> None:
    clear_scene()
    objs = []
    # Heavy base & hydraulic reservoir body
    objs.append(add_bevel_box((1.50, 0.98, 0.14), (0.0, 0.0, 0.07), bevel_w=0.016))
    objs.append(add_bevel_box((1.30, 0.84, 0.54), (0.0, 0.0, 0.41), bevel_w=0.016))
    # Steel die-bed at z = 0.72
    objs.append(add_bevel_box((1.16, 0.78, 0.06), (0.0, 0.0, 0.71), bevel_w=0.008))
    # Twin H-frame vertical columns
    for sx in (-0.56, 0.56):
        objs.append(add_bevel_box((0.14, 0.28, 0.68), (sx, 0.04, 1.02), bevel_w=0.014))
        objs.append(add_bevel_box((0.06, 0.76, 0.08), (sx, 0.0, 0.78), bevel_w=0.006))
    # Top hydraulic crown beam + central piston housing
    objs.append(add_bevel_box((1.34, 0.46, 0.16), (0.0, 0.04, 1.32), bevel_w=0.014))
    objs.append(add_cyl(0.14, 0.22, (0.0, 0.04, 1.42), verts=18))
    # Front dual-button safety bar
    objs.append(add_bevel_box((0.56, 0.10, 0.10), (0.0, -0.44, 0.66), bevel_w=0.008))
    join_and_export(objs, out_path)


BUILDERS = {
    "card_terminal": build_card_terminal,
    "paper_rack": build_paper_rack,
    "shipping_crate": build_shipping_crate,
    "basket": build_basket,
    "craft_table": build_craft_table,
    "print_station": build_print_station,
    "cut_table": build_cut_table,
    "punch_table": build_punch_table,
    "sort_table": build_sort_table,
    "booster_table": build_booster_table,
    "holo_table": build_holo_table,
    "grading_table": build_grading_table,
    "jumbo_roll": build_jumbo_roll,
    "offset_press": build_offset_press,
    "hydraulic_punch": build_hydraulic_punch,
    "overdrive_lever": build_overdrive_lever,
    "master_press": build_master_press,
}


def main() -> None:
    raw_dir = "/home/sebastian-berger/tcg-factory/tools/blender/raw"
    for name, fn in BUILDERS.items():
        fn(os.path.join(raw_dir, f"{name}_raw.glb"))


if __name__ == "__main__":
    main()
