#!/usr/bin/env python3
"""Render transparent 128x128 2D PNG sprites of all machine GLBs for Building & Upgrade HUD UI."""

import math
import os
import sys

import bpy
from mathutils import Vector

MODELS_DIR = "/home/sebastian-berger/tcg-factory/assets/models"
OUT_DIR = "/home/sebastian-berger/tcg-factory/assets/sprites/machines"

# Map HUD machine/icon names -> GLB filename (without .glb)
SPRITE_TARGETS = [
    "craft_table",
    "print_station",
    "cut_table",
    "punch_table",
    "sort_table",
    "grading_table",
    "holo_table",
    "booster_table",
    "basket",
    "jumbo_roll",
    "offset_press",
    "hydraulic_punch",
    "paper_rack",
    "shipping_crate",
    "terminal_station",
    "card_terminal",
    "overdrive_lever",
    "master_press",
]


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def compute_world_bounds(meshes: list[bpy.types.Object]) -> tuple[Vector, Vector]:
    min_v = Vector((1e9, 1e9, 1e9))
    max_v = Vector((-1e9, -1e9, -1e9))
    for obj in meshes:
        mw = obj.matrix_world
        for corner in obj.bound_box:
            wc = mw @ Vector(corner)
            min_v.x = min(min_v.x, wc.x)
            min_v.y = min(min_v.y, wc.y)
            min_v.z = min(min_v.z, wc.z)
            max_v.x = max(max_v.x, wc.x)
            max_v.y = max(max_v.y, wc.y)
            max_v.z = max(max_v.z, wc.z)
    return min_v, max_v


def render_glb_sprite(name: str) -> None:
    glb_path = os.path.join(MODELS_DIR, f"{name}.glb")
    if not os.path.exists(glb_path):
        print(f"[Sprite] Missing {glb_path}, skipping")
        return

    clear_scene()
    bpy.ops.import_scene.gltf(filepath=glb_path)
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    if not meshes:
        return

    # Hide AutoMachinePart on starter tables so the sprite clearly shows the manual bench
    for o in meshes:
        if o.name == "AutoMachinePart" or o.name.startswith("AutoMachinePart."):
            o.hide_render = True

    visible_meshes = [o for o in meshes if not o.hide_render]
    min_v, max_v = compute_world_bounds(visible_meshes)
    center = (min_v + max_v) * 0.5
    size = max_v - min_v
    radius = max(size.x, size.y, size.z, 0.4)

    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 128
    scene.render.resolution_y = 128
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"

    world = bpy.data.worlds.new("SpriteWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = (0.32, 0.36, 0.42, 1.0)
        bg.inputs[1].default_value = 1.35

    # Studio 3/4 isometric-style camera framing
    cam_data = bpy.data.cameras.new("SpriteCam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = radius * 1.48
    cam = bpy.data.objects.new("SpriteCam", cam_data)
    scene.collection.objects.link(cam)
    cam.location = center + Vector((radius * 1.45, -radius * 1.65, radius * 1.25))
    direction = center - cam.location
    cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam

    # Key + fill sun lights for crisp silhouette readability at 48-64px UI size
    key_data = bpy.data.lights.new("KeySun", type="SUN")
    key_data.energy = 3.2
    key = bpy.data.objects.new("KeySun", key_data)
    scene.collection.objects.link(key)
    key.rotation_euler = (math.radians(46), math.radians(18), math.radians(-32))

    fill_data = bpy.data.lights.new("FillSun", type="SUN")
    fill_data.energy = 1.1
    fill = bpy.data.objects.new("FillSun", fill_data)
    scene.collection.objects.link(fill)
    fill.rotation_euler = (math.radians(60), math.radians(-30), math.radians(135))

    os.makedirs(OUT_DIR, exist_ok=True)
    out_png = os.path.join(OUT_DIR, f"{name}.png")
    scene.render.filepath = out_png
    bpy.ops.render.render(write_still=True)
    print(f"[Sprite] Rendered {out_png}")


def main() -> None:
    for name in SPRITE_TARGETS:
        render_glb_sprite(name)


if __name__ == "__main__":
    main()
