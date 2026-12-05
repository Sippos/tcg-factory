#!/usr/bin/env python3
"""Blender headless batch pipeline: normalize, flatten workbeds, multi-zone Cycles PBR bake, low-poly decimate (~1000-1300 tris), and attach articulated pivot parts for Godot."""

import argparse
import math
import os
import sys

import bpy
from mathutils import Vector

# Ensure we can import helpers from prepare_glb_for_godot.py
SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

from prepare_glb_for_godot import (
    clear_scene,
    count_tris,
    create_bake_image,
    decimate_to_target,
    make_bsdf_mat,
)


def bake_high_to_low_named(
    high_obj: bpy.types.Object,
    low_obj: bpy.types.Object,
    tex_size: int,
    prefix: str,
) -> None:
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 12
    scene.cycles.use_denoising = False

    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = low_obj
    low_obj.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66.0), island_margin=0.025)
    bpy.ops.object.mode_set(mode="OBJECT")

    for p in low_obj.data.polygons:
        p.use_smooth = True
    low_obj.data.update()

    low_mat = bpy.data.materials.new(f"{prefix}_BakedPBR")
    low_mat.use_nodes = True
    nt = low_mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    low_obj.data.materials.clear()
    low_obj.data.materials.append(low_mat)

    img_norm = create_bake_image(f"{prefix}_BakeNormal", tex_size, "Non-Color")
    img_ao = create_bake_image(f"{prefix}_BakeAO", tex_size, "Non-Color")
    img_diff = create_bake_image(f"{prefix}_BakeDiffuse", tex_size, "sRGB")
    img_rough = create_bake_image(f"{prefix}_BakeRoughness", tex_size, "Non-Color")
    img_emit = create_bake_image(f"{prefix}_BakeEmit", tex_size, "sRGB")

    bake_node = nt.nodes.new("ShaderNodeTexImage")
    nt.nodes.active = bake_node

    def run_bake(img: bpy.types.Image, bake_type: str, pass_filter: set[str] | None = None) -> None:
        bake_node.image = img
        bpy.ops.object.select_all(action="DESELECT")
        high_obj.select_set(True)
        low_obj.select_set(True)
        bpy.context.view_layer.objects.active = low_obj
        scene.render.bake.use_selected_to_active = True
        scene.render.bake.cage_extrusion = 0.035
        scene.render.bake.max_ray_distance = 0.07
        scene.render.bake.margin = 4
        if pass_filter is not None:
            bpy.ops.object.bake(type=bake_type, pass_filter=pass_filter)
        else:
            bpy.ops.object.bake(type=bake_type)

    run_bake(img_norm, "NORMAL")
    run_bake(img_ao, "AO")
    run_bake(img_diff, "DIFFUSE", {"COLOR"})
    run_bake(img_rough, "ROUGHNESS")
    run_bake(img_emit, "EMIT")

    diff_px = list(img_diff.pixels)
    ao_px = list(img_ao.pixels)
    for i in range(0, len(diff_px), 4):
        ao_val = 0.40 + 0.60 * ao_px[i]
        diff_px[i] = min(1.0, diff_px[i] * ao_val)
        diff_px[i + 1] = min(1.0, diff_px[i + 1] * ao_val)
        diff_px[i + 2] = min(1.0, diff_px[i + 2] * ao_val)
    img_diff.pixels[:] = diff_px
    img_diff.update()

    for im in (img_norm, img_diff, img_rough, img_emit):
        im.pack()

    nt.nodes.remove(bake_node)

    tex_diff = nt.nodes.new("ShaderNodeTexImage")
    tex_diff.image = img_diff
    nt.links.new(tex_diff.outputs["Color"], bsdf.inputs["Base Color"])

    tex_rough = nt.nodes.new("ShaderNodeTexImage")
    tex_rough.image = img_rough
    nt.links.new(tex_rough.outputs["Color"], bsdf.inputs["Roughness"])

    tex_norm = nt.nodes.new("ShaderNodeTexImage")
    tex_norm.image = img_norm
    norm_map = nt.nodes.new("ShaderNodeNormalMap")
    norm_map.inputs["Strength"].default_value = 1.0
    nt.links.new(tex_norm.outputs["Color"], norm_map.inputs["Color"])
    nt.links.new(norm_map.outputs["Normal"], bsdf.inputs["Normal"])

    tex_emit = nt.nodes.new("ShaderNodeTexImage")
    tex_emit.image = img_emit
    nt.links.new(tex_emit.outputs["Color"], bsdf.inputs["Emission Color"])
    bsdf.inputs["Emission Strength"].default_value = 1.35
    bsdf.inputs["Metallic"].default_value = 0.22


def assign_style_materials(obj: bpy.types.Object, style: str, dims: Vector) -> None:
    me = obj.data
    me.materials.clear()
    h = dims.z

    if style == "card_terminal":
        m_body = make_bsdf_mat("SteelDark", (0.14, 0.15, 0.18), 0.42, 0.46, noise_scale=38.0)
        m_bezel = make_bsdf_mat("Bezel", (0.07, 0.08, 0.10), 0.25, 0.55)
        m_amber = make_bsdf_mat("AmberScreen", (0.85, 0.56, 0.12), 0.0, 0.16, (0.98, 0.68, 0.14), 1.1)
        m_feet = make_bsdf_mat("Rubber", (0.04, 0.04, 0.045), 0.0, 0.88)
        for m in (m_body, m_bezel, m_amber, m_feet):
            me.materials.append(m)
        pts = [p.center for p in me.polygons if p.center.z > h * 0.65 and p.normal.y < -0.5]
        ux0 = (min(c.x for c in pts) + 0.045) if pts else -0.18
        ux1 = (max(c.x for c in pts) - 0.045) if pts else 0.18
        uz0 = (min(c.z for c in pts) + 0.065) if pts else h * 0.72
        uz1 = (max(c.z for c in pts) - 0.045) if pts else h * 0.94
        for p in me.polygons:
            c, n = p.center, p.normal
            if c.z < h * 0.05:
                p.material_index = 3
            elif c.z > h * 0.65 and n.y < -0.5 and ux0 <= c.x <= ux1 and uz0 <= c.z <= uz1:
                p.material_index = 2
            elif c.z > h * 0.65:
                p.material_index = 1
            else:
                p.material_index = 0

    elif style == "paper_rack":
        m_steel = make_bsdf_mat("RackSteel", (0.24, 0.28, 0.34), 0.55, 0.42, noise_scale=36.0)
        m_shelf = make_bsdf_mat("ShelfDeck", (0.34, 0.36, 0.40), 0.35, 0.52, noise_scale=28.0)
        m_accent = make_bsdf_mat("RackAccent", (0.82, 0.45, 0.14), 0.15, 0.45)
        for m in (m_steel, m_shelf, m_accent):
            me.materials.append(m)
        for p in me.polygons:
            if p.normal.z > 0.7 and p.center.z > h * 0.25:
                p.material_index = 1
            elif p.center.z > h * 0.88 and abs(p.normal.z) < 0.5:
                p.material_index = 2
            else:
                p.material_index = 0

    elif style == "shipping_crate":
        m_wood = make_bsdf_mat("CrateWood", (0.56, 0.40, 0.22), 0.0, 0.72, noise_scale=24.0, noise_amp=0.05)
        m_iron = make_bsdf_mat("CrateIron", (0.16, 0.18, 0.21), 0.65, 0.42)
        for m in (m_wood, m_iron):
            me.materials.append(m)
        for p in me.polygons:
            c = p.center
            if abs(c.x) > dims.x * 0.42 or abs(c.y) > dims.y * 0.42 or c.z < h * 0.12:
                p.material_index = 1
            else:
                p.material_index = 0

    elif style == "basket":
        m_blue = make_bsdf_mat("BasketBlue", (0.14, 0.44, 0.76), 0.05, 0.50, noise_scale=32.0)
        m_rim = make_bsdf_mat("BasketSteel", (0.24, 0.27, 0.31), 0.55, 0.42)
        for m in (m_blue, m_rim):
            me.materials.append(m)
        for p in me.polygons:
            p.material_index = 1 if p.center.z > h * 0.84 or p.center.z < h * 0.10 else 0

    elif style in ("craft_table", "cut_table", "sort_table"):
        m_frame = make_bsdf_mat("TableFrame", (0.20, 0.22, 0.26), 0.52, 0.44, noise_scale=36.0)
        m_wood = make_bsdf_mat("WoodTop", (0.50, 0.36, 0.22), 0.0, 0.66, noise_scale=24.0, noise_amp=0.04)
        m_mat = make_bsdf_mat("GreenMat", (0.12, 0.42, 0.26), 0.0, 0.68, noise_scale=45.0, noise_amp=0.015)
        m_accent = make_bsdf_mat("AccentOrange", (0.88, 0.42, 0.12), 0.1, 0.42)
        for m in (m_frame, m_wood, m_mat, m_accent):
            me.materials.append(m)
        for p in me.polygons:
            c, n = p.center, p.normal
            if n.z > 0.72 and c.z > h * 0.85 and abs(c.x) < 0.54 and abs(c.y) < 0.38:
                p.material_index = 2
            elif c.z > h * 0.82:
                p.material_index = 1 if style == "craft_table" else 3 if abs(c.x) > 0.58 else 0
            else:
                p.material_index = 0

    elif style == "print_station":
        m_dark = make_bsdf_mat("PrinterFrame", (0.18, 0.20, 0.24), 0.55, 0.40, noise_scale=36.0)
        m_bed = make_bsdf_mat("PrintBed", (0.48, 0.52, 0.56), 0.72, 0.30, noise_scale=48.0)
        m_cyan = make_bsdf_mat("InkCyan", (0.10, 0.68, 0.90), 0.15, 0.30)
        m_orange = make_bsdf_mat("PrinterAccent", (0.88, 0.38, 0.12), 0.15, 0.38)
        for m in (m_dark, m_bed, m_cyan, m_orange):
            me.materials.append(m)
        for p in me.polygons:
            c, n = p.center, p.normal
            if n.z > 0.72 and c.z > h * 0.85 and abs(c.x) < 0.44 and abs(c.y) < 0.36:
                p.material_index = 1
            elif c.z > h * 0.95 and c.x < -0.36 and c.y > 0.25:
                p.material_index = 2
            elif c.z > h * 0.85 and c.x > 0.30 and c.y < -0.35:
                p.material_index = 3
            else:
                p.material_index = 0

    elif style == "jumbo_roll":
        m_steel = make_bsdf_mat("HeavySteel", (0.20, 0.24, 0.30), 0.68, 0.38, noise_scale=34.0)
        m_deck = make_bsdf_mat("FeedDeck", (0.52, 0.56, 0.60), 0.75, 0.28)
        m_orange = make_bsdf_mat("SafetyOrange", (0.90, 0.38, 0.10), 0.15, 0.38)
        for m in (m_steel, m_deck, m_orange):
            me.materials.append(m)
        for p in me.polygons:
            c = p.center
            if c.y < -0.10 and c.z > 0.45 and c.z < 0.66 and abs(c.x) < 0.55:
                p.material_index = 1
            elif c.x > 0.56 and c.z > 0.30 and c.z < 0.64:
                p.material_index = 2
            else:
                p.material_index = 0

    elif style == "offset_press":
        m_cast = make_bsdf_mat("CastPress", (0.16, 0.20, 0.26), 0.62, 0.38, noise_scale=34.0)
        m_steel = make_bsdf_mat("PressSteel", (0.55, 0.59, 0.64), 0.78, 0.28)
        m_cyan = make_bsdf_mat("PressLcd", (0.14, 0.76, 0.96), 0.0, 0.22, (0.16, 0.76, 0.96), 1.0)
        m_cmyk = make_bsdf_mat("CmykTop", (0.86, 0.30, 0.14), 0.20, 0.35)
        for m in (m_cast, m_steel, m_cyan, m_cmyk):
            me.materials.append(m)
        for p in me.polygons:
            c = p.center
            if c.z > 1.16:
                p.material_index = 3
            elif c.y < -0.40 and c.z > 0.56 and c.z < 0.80 and abs(c.x) < 0.24:
                p.material_index = 2
            elif abs(c.x) > 0.52 and c.z > 0.58:
                p.material_index = 1
            else:
                p.material_index = 0

    elif style == "hydraulic_punch":
        m_cast = make_bsdf_mat("HydraCast", (0.16, 0.18, 0.22), 0.65, 0.38, noise_scale=34.0)
        m_bed = make_bsdf_mat("HydraBed", (0.50, 0.54, 0.58), 0.75, 0.28)
        m_yellow = make_bsdf_mat("HydraSafety", (0.90, 0.68, 0.12), 0.12, 0.40)
        for m in (m_cast, m_bed, m_yellow):
            me.materials.append(m)
        for p in me.polygons:
            c, n = p.center, p.normal
            if n.z > 0.70 and c.z > 0.65 and c.z < 0.78 and abs(c.x) < 0.52:
                p.material_index = 1
            elif (abs(c.x) > 0.48 and c.z > 0.70 and c.z < 0.86) or (c.y < -0.38 and c.z > 0.58 and c.z < 0.76):
                p.material_index = 2
            else:
                p.material_index = 0

    elif style == "punch_table":
        m_cast = make_bsdf_mat("CastIron", (0.17, 0.19, 0.23), 0.58, 0.42, noise_scale=38.0)
        m_bed = make_bsdf_mat("MachinedBed", (0.48, 0.52, 0.56), 0.72, 0.30, noise_scale=50.0)
        m_safety = make_bsdf_mat("SafetyYellow", (0.86, 0.66, 0.12), 0.1, 0.42)
        for m in (m_cast, m_bed, m_safety):
            me.materials.append(m)
        for p in me.polygons:
            c, n = p.center, p.normal
            if n.z > 0.72 and c.z > h * 0.85 and abs(c.x) < 0.56 and abs(c.y) < 0.38:
                p.material_index = 1
            elif c.z > h * 0.88 and abs(c.x) > 0.56:
                p.material_index = 2
            else:
                p.material_index = 0

    elif style == "booster_table":
        m_steel = make_bsdf_mat("Stainless", (0.56, 0.60, 0.64), 0.75, 0.32, noise_scale=44.0)
        m_body = make_bsdf_mat("DarkSteel", (0.16, 0.20, 0.26), 0.45, 0.48)
        m_foil = make_bsdf_mat("FoilTeal", (0.14, 0.64, 0.82), 0.65, 0.25)
        for m in (m_steel, m_body, m_foil):
            me.materials.append(m)
        for p in me.polygons:
            c = p.center
            if c.z > h * 0.82:
                p.material_index = 0
            elif c.z > h * 0.45 and abs(c.x) < 0.35:
                p.material_index = 2
            else:
                p.material_index = 1

    elif style == "holo_table":
        m_purple = make_bsdf_mat("HoloHousing", (0.26, 0.16, 0.38), 0.42, 0.38, noise_scale=34.0)
        m_bed = make_bsdf_mat("HoloBed", (0.44, 0.48, 0.54), 0.7, 0.28)
        m_glow = make_bsdf_mat("HoloGlow", (0.68, 0.32, 0.96), 0.2, 0.2, (0.72, 0.35, 1.0), 1.1)
        for m in (m_purple, m_bed, m_glow):
            me.materials.append(m)
        for p in me.polygons:
            c, n = p.center, p.normal
            if n.z > 0.72 and c.z > h * 0.85 and abs(c.x) < 0.55:
                p.material_index = 1
            elif c.z > h * 0.88 and abs(c.y) > 0.32:
                p.material_index = 2
            else:
                p.material_index = 0

    elif style == "grading_table":
        m_dark = make_bsdf_mat("LabSteel", (0.15, 0.19, 0.26), 0.48, 0.40, noise_scale=36.0)
        m_pad = make_bsdf_mat("CyanPad", (0.10, 0.46, 0.56), 0.15, 0.36)
        m_laser = make_bsdf_mat("LaserEmissive", (0.20, 0.85, 1.0), 0.0, 0.2, (0.20, 0.88, 1.0), 1.2)
        for m in (m_dark, m_pad, m_laser):
            me.materials.append(m)
        for p in me.polygons:
            c, n = p.center, p.normal
            if n.z > 0.72 and c.z > h * 0.85 and abs(c.x) < 0.45 and abs(c.y) < 0.35:
                p.material_index = 1
            elif c.z > h * 0.90 and abs(c.x) > 0.45:
                p.material_index = 2
            else:
                p.material_index = 0

    elif style == "overdrive_lever":
        m_base = make_bsdf_mat("PedestalSteel", (0.18, 0.20, 0.24), 0.50, 0.44, noise_scale=36.0)
        m_top = make_bsdf_mat("HazardOrange", (0.88, 0.34, 0.10), 0.15, 0.40)
        m_stripe = make_bsdf_mat("HazardYellow", (0.92, 0.72, 0.12), 0.1, 0.45)
        for m in (m_base, m_top, m_stripe):
            me.materials.append(m)
        for p in me.polygons:
            if p.center.z > h * 0.84:
                p.material_index = 1
            elif p.center.z < h * 0.15:
                p.material_index = 2
            else:
                p.material_index = 0

    elif style == "master_press":
        m_heavy = make_bsdf_mat("VaultSteel", (0.14, 0.16, 0.20), 0.68, 0.34, noise_scale=32.0)
        m_gold = make_bsdf_mat("VaultGold", (0.85, 0.66, 0.22), 0.85, 0.24)
        m_glow = make_bsdf_mat("VaultGlow", (0.20, 0.72, 0.98), 0.1, 0.2, (0.24, 0.76, 1.0), 1.0)
        for m in (m_heavy, m_gold, m_glow):
            me.materials.append(m)
        for p in me.polygons:
            c = p.center
            if c.z > h * 0.84 or (h * 0.34 < c.z < h * 0.40):
                p.material_index = 1
            elif c.z < h * 0.12 and abs(c.x) < 0.35:
                p.material_index = 2
            else:
                p.material_index = 0

    me.update()


def flatten_workbed(obj: bpy.types.Object, target_z: float, half_x: float = 0.62, half_y: float = 0.40) -> None:
    """Flatten central tabletop surface so Godot card stacks & minigame sheets sit flush at target_z."""
    for v in obj.data.vertices:
        if abs(v.co.x) <= half_x and abs(v.co.y) <= half_y and v.co.z > target_z:
            v.co.z = target_z
    obj.data.update()


def add_box_part(name: str, size: tuple[float, float, float], offset: tuple[float, float, float], mat: bpy.types.Material, parent_col=None) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, 0, 0))
    obj = bpy.context.active_object
    obj.name = name
    for v in obj.data.vertices:
        v.co.x = v.co.x * size[0] + offset[0]
        v.co.y = v.co.y * size[1] + offset[1]
        v.co.z = v.co.z * size[2] + offset[2]
    obj.data.update()
    obj.data.materials.append(mat)
    return obj


def join_parts(name: str, objs: list[bpy.types.Object], origin_world: tuple[float, float, float]) -> bpy.types.Object:
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1:
        bpy.ops.object.join()
    joined = bpy.context.active_object
    joined.name = name
    ox, oy, oz = origin_world
    for v in joined.data.vertices:
        v.co.x -= ox
        v.co.y -= oy
        v.co.z -= oz
    joined.location = origin_world
    joined.data.update()
    return joined


def create_articulated_parts(style: str) -> list[bpy.types.Object]:
    """Build crisp, pivot-aligned interactive sub-objects for Godot table animations."""
    parts: list[bpy.types.Object] = []
    m_steel = make_bsdf_mat("PartSteel", (0.62, 0.66, 0.72), 0.78, 0.28)
    m_dark = make_bsdf_mat("PartDark", (0.14, 0.16, 0.20), 0.55, 0.40)
    m_orange = make_bsdf_mat("PartOrange", (0.90, 0.36, 0.10), 0.15, 0.38)
    m_brass = make_bsdf_mat("PartBrass", (0.84, 0.66, 0.22), 0.85, 0.26)
    m_wood = make_bsdf_mat("PartWood", (0.82, 0.62, 0.26), 0.0, 0.55)
    m_cyan = make_bsdf_mat("PartCyan", (0.55, 0.88, 1.0), 0.1, 0.18, (0.25, 0.75, 1.0), 0.4)

    if style == "print_station":
        # PressPlatePart: slim low-profile hinged print frame (underside flat at z=0.83)
        p1 = add_box_part("p1", (0.41, 0.57, 0.016), (0, 0, 0.84), m_dark)
        p2 = add_box_part("p2", (0.44, 0.60, 0.022), (0, 0, 0.845), m_steel)
        p3 = add_box_part("p3", (0.22, 0.04, 0.03), (0, -0.31, 0.86), m_orange)
        parts.append(join_parts("PressPlatePart", [p1, p2, p3], (0.0, 0.0, 0.85)))

        # RollerPart: ergonomic ink brayer
        r1 = add_box_part("r1", (0.045, 0.24, 0.045), (0, 0, 0.87), m_cyan)
        r2 = add_box_part("r2", (0.015, 0.28, 0.015), (0, 0, 0.89), m_steel)
        r3 = add_box_part("r3", (0.03, 0.03, 0.09), (0, 0, 0.94), m_wood)
        parts.append(join_parts("RollerPart", [r1, r2, r3], (0.0, 0.0, 0.87)))

        # AutoMachinePart: sleek twin-rail inkjet gantry
        a1 = add_box_part("a1", (0.86, 0.14, 0.10), (0, 0.04, 1.12), m_dark)
        a2 = add_box_part("a2", (0.07, 0.34, 0.24), (-0.39, 0.04, 0.96), m_steel)
        a3 = add_box_part("a3", (0.07, 0.34, 0.24), (0.39, 0.04, 0.96), m_steel)
        a4 = add_box_part("a4", (0.18, 0.16, 0.10), (0.04, -0.02, 1.06), m_orange)
        parts.append(join_parts("AutoMachinePart", [a1, a2, a3, a4], (0.0, 0.0, 0.85)))

    elif style == "jumbo_roll":
        # RollCylinderPart: large rotating paper roll at (0, 0.12, 0.96)
        m_paper = make_bsdf_mat("PartPaper", (0.96, 0.94, 0.89), 0.0, 0.82)
        bpy.ops.mesh.primitive_cylinder_add(vertices=24, radius=0.33, depth=0.96, location=(0, 0.12, 0.96))
        rc = bpy.context.active_object
        rc.rotation_euler = (0, math.radians(90), 0)
        bpy.ops.object.transform_apply(rotation=True)
        rc.data.materials.append(m_paper)
        bpy.ops.mesh.primitive_cylinder_add(vertices=14, radius=0.07, depth=1.06, location=(0, 0.12, 0.96))
        core = bpy.context.active_object
        core.rotation_euler = (0, math.radians(90), 0)
        bpy.ops.object.transform_apply(rotation=True)
        core.data.materials.append(m_dark)
        parts.append(join_parts("RollCylinderPart", [rc, core], (0.0, 0.12, 0.96)))

    elif style == "offset_press":
        # OffsetCylindersPart: 3 rotating print cylinders at (0, 0, 0.88)
        cy_objs = []
        for idx, (py, pz, rad) in enumerate([(-0.14, 0.82, 0.10), (0.0, 0.92, 0.11), (0.16, 0.86, 0.10)]):
            bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=rad, depth=0.96, location=(0, py, pz))
            co = bpy.context.active_object
            co.rotation_euler = (0, math.radians(90), 0)
            bpy.ops.object.transform_apply(rotation=True)
            co.data.materials.append(m_steel if idx != 1 else m_cyan)
            cy_objs.append(co)
        parts.append(join_parts("OffsetCylindersPart", cy_objs, (0.0, 0.0, 0.88)))

    elif style == "hydraulic_punch":
        # RamHeadPart: heavy hydraulic press ram at (0, 0.04, 1.02)
        h1 = add_box_part("h1", (0.76, 0.42, 0.12), (0, 0.04, 1.00), m_orange)
        h2 = add_box_part("h2", (0.72, 0.38, 0.05), (0, 0.04, 0.92), m_steel)
        h3 = add_box_part("h3", (0.14, 0.14, 0.22), (0, 0.04, 1.15), m_steel)
        parts.append(join_parts("RamHeadPart", [h1, h2, h3], (0.0, 0.04, 1.02)))

    elif style == "cut_table":
        # BladePart: pivot at bottom-center (0, 0, 0.86) -> Godot (0, 0.435, 0)
        p1 = add_box_part("b1", (0.04, 0.16, 0.06), (0, 0, 0.89), m_dark)
        p2 = add_box_part("b2", (0.015, 0.12, 0.04), (0, 0, 0.87), m_steel)
        p3 = add_box_part("b3", (0.07, 0.07, 0.045), (0, 0, 0.94), m_orange)
        parts.append(join_parts("BladePart", [p1, p2, p3], (0.0, 0.0, 0.86)))

        # AutoMachinePart: overhead rotary cutter bridge
        a1 = add_box_part("a1", (0.92, 0.52, 0.16), (0, 0.08, 1.12), m_dark)
        a2 = add_box_part("a2", (0.08, 0.44, 0.24), (-0.42, 0.08, 0.96), m_steel)
        a3 = add_box_part("a3", (0.08, 0.44, 0.24), (0.42, 0.08, 0.96), m_steel)
        a4 = add_box_part("a4", (0.76, 0.10, 0.10), (0, 0.08, 1.00), m_orange)
        parts.append(join_parts("AutoMachinePart", [a1, a2, a3, a4], (0.0, 0.0, 0.85)))

    elif style == "print_station":
        m_dark = make_bsdf_mat("PrinterFrame", (0.18, 0.20, 0.24), 0.55, 0.40, noise_scale=36.0)
        m_bed = make_bsdf_mat("PrintBed", (0.48, 0.52, 0.56), 0.72, 0.30, noise_scale=48.0)
        m_cyan = make_bsdf_mat("InkCyan", (0.10, 0.68, 0.90), 0.15, 0.30)
        m_orange = make_bsdf_mat("PrinterAccent", (0.88, 0.38, 0.12), 0.15, 0.38)
        for m in (m_dark, m_bed, m_cyan, m_orange):
            me.materials.append(m)
        for p in me.polygons:
            c, n = p.center, p.normal
            if n.z > 0.72 and c.z > h * 0.85 and abs(c.x) < 0.44 and abs(c.y) < 0.36:
                p.material_index = 1
            elif c.z > h * 0.95 and c.x < -0.36 and c.y > 0.25:
                p.material_index = 2
            elif c.z > h * 0.85 and c.x > 0.30 and c.y < -0.35:
                p.material_index = 3
            else:
                p.material_index = 0

    elif style == "jumbo_roll":
        m_steel = make_bsdf_mat("HeavySteel", (0.20, 0.24, 0.30), 0.68, 0.38, noise_scale=34.0)
        m_deck = make_bsdf_mat("FeedDeck", (0.52, 0.56, 0.60), 0.75, 0.28)
        m_orange = make_bsdf_mat("SafetyOrange", (0.90, 0.38, 0.10), 0.15, 0.38)
        for m in (m_steel, m_deck, m_orange):
            me.materials.append(m)
        for p in me.polygons:
            c = p.center
            if c.y < -0.10 and c.z > 0.45 and c.z < 0.66 and abs(c.x) < 0.55:
                p.material_index = 1
            elif c.x > 0.56 and c.z > 0.30 and c.z < 0.64:
                p.material_index = 2
            else:
                p.material_index = 0

    elif style == "offset_press":
        m_cast = make_bsdf_mat("CastPress", (0.16, 0.20, 0.26), 0.62, 0.38, noise_scale=34.0)
        m_steel = make_bsdf_mat("PressSteel", (0.55, 0.59, 0.64), 0.78, 0.28)
        m_cyan = make_bsdf_mat("PressLcd", (0.14, 0.76, 0.96), 0.0, 0.22, (0.16, 0.76, 0.96), 1.0)
        m_cmyk = make_bsdf_mat("CmykTop", (0.86, 0.30, 0.14), 0.20, 0.35)
        for m in (m_cast, m_steel, m_cyan, m_cmyk):
            me.materials.append(m)
        for p in me.polygons:
            c = p.center
            if c.z > 1.16:
                p.material_index = 3
            elif c.y < -0.40 and c.z > 0.56 and c.z < 0.80 and abs(c.x) < 0.24:
                p.material_index = 2
            elif abs(c.x) > 0.52 and c.z > 0.58:
                p.material_index = 1
            else:
                p.material_index = 0

    elif style == "hydraulic_punch":
        m_cast = make_bsdf_mat("HydraCast", (0.16, 0.18, 0.22), 0.65, 0.38, noise_scale=34.0)
        m_bed = make_bsdf_mat("HydraBed", (0.50, 0.54, 0.58), 0.75, 0.28)
        m_yellow = make_bsdf_mat("HydraSafety", (0.90, 0.68, 0.12), 0.12, 0.40)
        for m in (m_cast, m_bed, m_yellow):
            me.materials.append(m)
        for p in me.polygons:
            c, n = p.center, p.normal
            if n.z > 0.70 and c.z > 0.65 and c.z < 0.78 and abs(c.x) < 0.52:
                p.material_index = 1
            elif (abs(c.x) > 0.48 and c.z > 0.70 and c.z < 0.86) or (c.y < -0.38 and c.z > 0.58 and c.z < 0.76):
                p.material_index = 2
            else:
                p.material_index = 0

    elif style == "punch_table":
        # PunchHeadPart: die-cut press ram with brass pins, pivot at (0, 0, 1.14)
        p1 = add_box_part("p1", (0.46, 0.32, 0.07), (0, 0, 1.14), m_dark)
        p2 = add_box_part("p2", (0.10, 0.10, 0.12), (0, 0, 1.22), m_brass)
        p3 = add_box_part("p3", (0.04, 0.04, 0.10), (-0.19, 0.12, 1.12), m_steel)
        p4 = add_box_part("p4", (0.04, 0.04, 0.10), (0.19, 0.12, 1.12), m_steel)
        parts.append(join_parts("PunchHeadPart", [p1, p2, p3, p4], (0.0, 0.0, 1.14)))

        # AutoMachinePart: hydraulic die-cut gantry
        a1 = add_box_part("a1", (0.86, 0.50, 0.20), (0, 0.08, 1.18), m_dark)
        a2 = add_box_part("a2", (0.10, 0.40, 0.30), (-0.38, 0.08, 0.98), m_steel)
        a3 = add_box_part("a3", (0.10, 0.40, 0.30), (0.38, 0.08, 0.98), m_steel)
        a4 = add_box_part("a4", (0.24, 0.24, 0.16), (0, 0.08, 1.32), m_brass)
        parts.append(join_parts("AutoMachinePart", [a1, a2, a3, a4], (0.0, 0.0, 0.85)))

    elif style == "craft_table":
        # PencilPart & ScissorsPart
        p1 = add_box_part("p1", (0.032, 0.24, 0.032), (-0.48, -0.22, 0.87), m_wood)
        p2 = add_box_part("p2", (0.025, 0.04, 0.025), (-0.48, -0.09, 0.87), m_dark)
        parts.append(join_parts("PencilPart", [p1, p2], (-0.48, -0.20, 0.87)))

        s1 = add_box_part("s1", (0.04, 0.22, 0.018), (0.48, -0.20, 0.86), m_steel)
        s2 = add_box_part("s2", (0.07, 0.07, 0.02), (0.48, -0.30, 0.86), m_orange)
        parts.append(join_parts("ScissorsPart", [s1, s2], (0.48, -0.20, 0.86)))

    elif style in ("sort_table", "booster_table", "holo_table"):
        accent = m_brass if style == "sort_table" else m_cyan if style == "booster_table" else m_orange
        a1 = add_box_part("a1", (0.82, 0.48, 0.18), (0, 0.06, 1.12), m_dark)
        a2 = add_box_part("a2", (0.08, 0.38, 0.24), (-0.36, 0.06, 0.96), m_steel)
        a3 = add_box_part("a3", (0.08, 0.38, 0.24), (0.36, 0.06, 0.96), m_steel)
        a4 = add_box_part("a4", (0.38, 0.16, 0.08), (0, 0.06, 1.24), accent)
        parts.append(join_parts("AutoMachinePart", [a1, a2, a3, a4], (0.0, 0.0, 0.85)))

    elif style == "grading_table":
        # PressLidPart: acrylic sealing head above (-0.1, 0, 1.04)
        g1 = add_box_part("g1", (0.26, 0.34, 0.03), (-0.1, 0, 1.04), m_cyan)
        g2 = add_box_part("g2", (0.28, 0.06, 0.05), (-0.1, 0.15, 1.05), m_dark)
        parts.append(join_parts("PressLidPart", [g1, g2], (-0.1, 0.0, 1.04)))

    elif style == "overdrive_lever":
        # LeverHandle: pivot at exact axle (0, 0, 0.90) -> Godot (0, 0.90, 0)
        bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=0.025, depth=0.44, location=(0, 0, 1.12))
        shaft = bpy.context.active_object
        shaft.data.materials.append(m_steel)
        bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10, radius=0.065, location=(0, 0, 1.35))
        knob = bpy.context.active_object
        knob.data.materials.append(m_orange)
        parts.append(join_parts("LeverHandle", [shaft, knob], (0.0, 0.0, 0.90)))

    elif style == "master_press":
        # PressHeadPart: hydraulic ram at (0, 0, 1.76)
        h1 = add_box_part("h1", (1.06, 0.56, 0.20), (0, 0, 1.76), m_dark)
        h2 = add_box_part("h2", (0.42, 0.42, 0.14), (0, 0, 1.62), m_brass)
        parts.append(join_parts("PressHeadPart", [h1, h2], (0.0, 0.0, 1.76)))

        # VaultSlabPart: spinning centerpiece slab at (0, 0, 1.02)
        s1 = add_box_part("s1", (0.42, 0.06, 0.58), (0, 0, 1.02), m_brass)
        s2 = add_box_part("s2", (0.32, 0.075, 0.44), (0, 0, 1.02), m_cyan)
        parts.append(join_parts("VaultSlabPart", [s1, s2], (0.0, 0.0, 1.02)))

    return parts


JOBS = [
    # (name, style, target_dims (X, Y, Z), max_tris, flatten_z, rotate_z)
    ("card_terminal", "card_terminal", (0.85, 0.72, 1.35), 1150, 0.0, 0.0),
    ("paper_rack", "paper_rack", (1.46, 0.96, 0.84), 1050, 0.84, 0.0),
    ("shipping_crate", "shipping_crate", (1.44, 0.96, 0.85), 950, 0.85, 0.0),
    ("basket", "basket", (0.68, 0.54, 0.44), 850, 0.0, 0.0),
    ("craft_table", "craft_table", (1.48, 0.98, 0.85), 1050, 0.85, 0.0),
    ("print_station", "print_station", (1.48, 0.98, 0.85), 1150, 0.85, 0.0),
    ("cut_table", "cut_table", (1.48, 0.98, 0.85), 1100, 0.85, 0.0),
    ("punch_table", "punch_table", (1.48, 0.98, 0.85), 1150, 0.85, 0.0),
    ("sort_table", "sort_table", (1.48, 0.98, 0.85), 1100, 0.85, 0.0),
    ("booster_table", "booster_table", (1.48, 0.98, 0.85), 1150, 0.85, 0.0),
    ("holo_table", "holo_table", (1.48, 0.98, 0.85), 1150, 0.85, 0.0),
    ("grading_table", "grading_table", (1.48, 0.98, 0.85), 1100, 0.85, 0.0),
    ("jumbo_roll", "jumbo_roll", (1.46, 0.96, 1.24), 1150, 0.0, 0.0),
    ("offset_press", "offset_press", (1.56, 1.02, 1.24), 1250, 0.0, 0.0),
    ("hydraulic_punch", "hydraulic_punch", (1.52, 1.00, 1.36), 1200, 0.0, 0.0),
    ("overdrive_lever", "overdrive_lever", (0.48, 0.48, 0.88), 850, 0.0, 0.0),
    ("master_press", "master_press", (1.26, 0.96, 1.90), 1250, 0.0, 0.0),
]


def process_one(raw_dir: str, out_dir: str, preview_dir: str, job: tuple) -> None:
    name, style, dims_t, max_tris, flatten_z, rotate_z = job
    raw_path = os.path.join(raw_dir, f"{name}_raw.glb")
    out_path = os.path.join(out_dir, f"{name}.glb")
    if not os.path.exists(raw_path):
        print(f"[{name}] MISSING raw GLB: {raw_path}, skipping.")
        return

    clear_scene()
    bpy.ops.import_scene.gltf(filepath=raw_path)
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    if not meshes:
        raise RuntimeError(f"No meshes in {raw_path}")

    bpy.ops.object.select_all(action="DESELECT")
    for obj in meshes:
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if len(meshes) > 1:
        bpy.context.view_layer.objects.active = meshes[0]
        bpy.ops.object.join()
    high_obj = bpy.context.view_layer.objects.active
    high_obj.name = "HighPoly"

    xs = [v.co.x for v in high_obj.data.vertices]
    ys = [v.co.y for v in high_obj.data.vertices]
    zs = [v.co.z for v in high_obj.data.vertices]
    cur_x = max(max(xs) - min(xs), 1e-4)
    cur_y = max(max(ys) - min(ys), 1e-4)
    cur_z = max(max(zs) - min(zs), 1e-4)
    sx, sy, sz = dims_t[0] / cur_x, dims_t[1] / cur_y, dims_t[2] / cur_z
    center_xy = Vector(((min(xs) + max(xs)) * 0.5, (min(ys) + max(ys)) * 0.5, min(zs)))

    rot_rad = math.radians(rotate_z)
    cos_a, sin_a = math.cos(rot_rad), math.sin(rot_rad)
    for v in high_obj.data.vertices:
        d = v.co - center_xy
        p = Vector((d.x * sx, d.y * sy, d.z * sz))
        v.co = Vector((p.x * cos_a - p.y * sin_a, p.x * sin_a + p.y * cos_a, p.z))
    high_obj.data.update()

    if flatten_z > 0.0:
        flatten_workbed(high_obj, flatten_z)

    dims = Vector(dims_t)
    assign_style_materials(high_obj, style, dims)

    low_obj = high_obj.copy()
    low_obj.data = high_obj.data.copy()
    low_obj.name = "MainMesh"
    bpy.context.scene.collection.objects.link(low_obj)

    decimate_to_target(low_obj, max_tris, 5.0)
    if flatten_z > 0.0:
        flatten_workbed(low_obj, flatten_z)

    bake_high_to_low_named(high_obj, low_obj, 512, name)
    bpy.data.objects.remove(high_obj, do_unlink=True)

    parts = create_articulated_parts(style)
    export_objs = [low_obj] + parts

    os.makedirs(out_dir, exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for o in export_objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = low_obj
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        use_selection=True,
        export_format="GLB",
        export_materials="EXPORT",
        export_image_format="AUTO",
        export_apply=False,
    )
    print(f"[{name}] Exported {out_path} ({count_tris(low_obj)} tris, {len(parts)} articulated parts)")

    if preview_dir:
        os.makedirs(preview_dir, exist_ok=True)
        scene = bpy.context.scene
        scene.render.engine = "BLENDER_EEVEE"
        scene.render.resolution_x = 512
        scene.render.resolution_y = 512
        scene.render.filepath = os.path.join(preview_dir, f"{name}_preview.png")
        world = bpy.data.worlds.new("W")
        scene.world = world
        world.use_nodes = True
        bg = world.node_tree.nodes.get("Background")
        if bg:
            bg.inputs[0].default_value = (0.16, 0.18, 0.22, 1.0)
            bg.inputs[1].default_value = 1.2
        cam_data = bpy.data.cameras.new("Cam")
        cam = bpy.data.objects.new("Cam", cam_data)
        scene.collection.objects.link(cam)
        cam.location = (1.15, -2.15, 1.45)
        direction = Vector((0.0, 0.0, dims_t[2] * 0.5)) - cam.location
        cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
        scene.camera = cam
        sun_data = bpy.data.lights.new("Sun", type="SUN")
        sun_data.energy = 2.8
        sun = bpy.data.objects.new("Sun", sun_data)
        scene.collection.objects.link(sun)
        sun.rotation_euler = (math.radians(45), math.radians(15), math.radians(-30))
        bpy.ops.render.render(write_still=True)


def main() -> None:
    argv = sys.argv
    argv = argv[argv.index("--") + 1 :] if "--" in argv else []
    parser = argparse.ArgumentParser()
    parser.add_argument("--raw-dir", default="/home/sebastian-berger/tcg-factory/tools/blender/raw")
    parser.add_argument("--out-dir", default="/home/sebastian-berger/tcg-factory/assets/models")
    parser.add_argument("--preview-dir", default="/home/sebastian-berger/tcg-factory/tools/blender/previews")
    parser.add_argument("--only", default="")
    args = parser.parse_args(argv)

    only_set = {x.strip() for x in args.only.split(",") if x.strip()} if args.only else None
    for job in JOBS:
        if only_set and job[0] not in only_set:
            continue
        process_one(args.raw_dir, args.out_dir, args.preview_dir, job)


if __name__ == "__main__":
    main()
