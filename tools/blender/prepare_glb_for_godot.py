#!/usr/bin/env python3
"""Blender headless script: normalize, planar+collapse decimate, high-to-low bake, preview, and export GLB for Godot."""

import argparse
import math
import os
import sys

import bpy
from mathutils import Vector


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def parse_args() -> argparse.Namespace:
    argv = sys.argv
    if "--" in argv:
        argv = argv[argv.index("--") + 1 :]
    else:
        argv = []
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", required=True)
    parser.add_argument("--output", required=True)
    parser.add_argument("--preview", default="")
    parser.add_argument("--target-height", type=float, default=1.35)
    parser.add_argument("--max-tris", type=int, default=1200)
    parser.add_argument("--planar-angle", type=float, default=5.0, help="Planar decimate angle limit in degrees")
    parser.add_argument("--rotate-z", type=float, default=0.0, help="Rotate around Z in degrees before export")
    parser.add_argument("--base-color", default="0.16,0.18,0.22", help="Fallback RGB if untextured")
    parser.add_argument("--bake", action="store_true", help="Run high-to-low Normal/AO/Albedo/Roughness/Emit bake")
    parser.add_argument("--tex-size", type=int, default=512, help="Baked texture resolution")
    parser.add_argument("--style", default="terminal", choices=["generic", "terminal"])
    return parser.parse_args(argv)


def count_tris(obj: bpy.types.Object) -> int:
    return sum(max(0, len(p.vertices) - 2) for p in obj.data.polygons)


def make_bsdf_mat(
    name: str,
    color: tuple[float, float, float],
    metallic: float = 0.0,
    roughness: float = 0.5,
    emit_color: tuple[float, float, float] | None = None,
    emit_strength: float = 0.0,
    noise_scale: float = 0.0,
    noise_amp: float = 0.03,
) -> bpy.types.Material:
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    if not bsdf:
        return mat

    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if emit_color is not None and emit_strength > 0.0:
        bsdf.inputs["Emission Color"].default_value = (*emit_color, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emit_strength

    if noise_scale > 0.0:
        tex_coord = nt.nodes.new("ShaderNodeTexCoord")
        noise = nt.nodes.new("ShaderNodeTexNoise")
        noise.inputs["Scale"].default_value = noise_scale
        noise.inputs["Detail"].default_value = 6.0
        noise.inputs["Roughness"].default_value = 0.65
        nt.links.new(tex_coord.outputs["Object"], noise.inputs["Vector"])

        ramp = nt.nodes.new("ShaderNodeValToRGB")
        ramp.color_ramp.elements[0].position = 0.25
        ramp.color_ramp.elements[0].color = (
            max(0.0, color[0] - noise_amp),
            max(0.0, color[1] - noise_amp),
            max(0.0, color[2] - noise_amp),
            1.0,
        )
        ramp.color_ramp.elements[1].position = 0.75
        ramp.color_ramp.elements[1].color = (
            min(1.0, color[0] + noise_amp),
            min(1.0, color[1] + noise_amp),
            min(1.0, color[2] + noise_amp),
            1.0,
        )
        nt.links.new(noise.outputs["Fac"], ramp.inputs["Fac"])
        nt.links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
    else:
        bsdf.inputs["Base Color"].default_value = (*color, 1.0)

    return mat


def assign_terminal_materials(obj: bpy.types.Object, height: float) -> None:
    """Assign crisp multi-zone materials to HighPoly polygons based on position and normal."""
    me = obj.data
    me.materials.clear()

    mat_steel = make_bsdf_mat("SteelBody", (0.14, 0.16, 0.19), metallic=0.38, roughness=0.46, noise_scale=42.0, noise_amp=0.025)
    mat_panel = make_bsdf_mat("PanelDark", (0.09, 0.10, 0.12), metallic=0.25, roughness=0.55, noise_scale=30.0, noise_amp=0.015)
    mat_rubber = make_bsdf_mat("RubberFeet", (0.035, 0.035, 0.04), metallic=0.0, roughness=0.88)
    mat_screen = make_bsdf_mat(
        "MonitorScreen",
        (0.02, 0.36, 0.74),
        metallic=0.0,
        roughness=0.14,
        emit_color=(0.04, 0.52, 0.92),
        emit_strength=0.85,
    )
    mat_console = make_bsdf_mat(
        "ConsoleScreen",
        (0.03, 0.44, 0.68),
        metallic=0.0,
        roughness=0.18,
        emit_color=(0.05, 0.58, 0.85),
        emit_strength=0.75,
    )
    mat_led = make_bsdf_mat(
        "StatusLED",
        (0.10, 0.92, 0.32),
        metallic=0.0,
        roughness=0.2,
        emit_color=(0.15, 1.0, 0.35),
        emit_strength=1.8,
    )

    for m in (mat_steel, mat_panel, mat_rubber, mat_screen, mat_console, mat_led):
        me.materials.append(m)

    # Measure upper monitor front-facing polys (facing -Y) to inset bezel cleanly
    upper_z_min = height * 0.67
    upper_pts = [
        p.center
        for p in me.polygons
        if p.center.z > upper_z_min and p.normal.y < -0.55
    ]
    if upper_pts:
        ux0 = min(c.x for c in upper_pts) + 0.050
        ux1 = max(c.x for c in upper_pts) - 0.050
        uz0 = min(c.z for c in upper_pts) + 0.085
        uz1 = max(c.z for c in upper_pts) - 0.045
    else:
        ux0, ux1, uz0, uz1 = -0.20, 0.20, height * 0.72, height * 0.95

    # Measure angled lower console polys (slanted toward -X/+Z on the left-front side)
    con_z_min = height * 0.49
    con_z_max = height * 0.64
    con_pts = [
        p.center
        for p in me.polygons
        if con_z_min <= p.center.z <= con_z_max and p.normal.x < -0.35 and p.normal.z > 0.35
    ]
    if con_pts:
        cy0 = min(c.y for c in con_pts) + 0.045
        cy1 = max(c.y for c in con_pts) - 0.075
        cz0 = min(c.z for c in con_pts) + 0.025
        cz1 = max(c.z for c in con_pts) - 0.025
    else:
        cy0, cy1, cz0, cz1 = -0.18, 0.08, height * 0.52, height * 0.61

    for p in me.polygons:
        c = p.center
        n = p.normal
        if c.z < height * 0.055:
            p.material_index = 2  # RubberFeet
        elif c.z > upper_z_min and n.y < -0.55 and ux0 <= c.x <= ux1 and uz0 <= c.z <= uz1:
            p.material_index = 3  # MonitorScreen
        elif con_z_min <= c.z <= con_z_max and n.x < -0.35 and n.z > 0.35 and cy0 <= c.y <= cy1 and cz0 <= c.z <= cz1:
            p.material_index = 4  # ConsoleScreen
        elif c.z > upper_z_min:
            p.material_index = 1  # Dark monitor bezel/back
        elif n.y < -0.6 and ((c.x - 0.11) ** 2 + (c.z - height * 0.46) ** 2) < (0.012 ** 2):
            p.material_index = 5  # Tiny StatusLED dot
        else:
            p.material_index = 0  # SteelBody

    me.update()


def decimate_to_target(obj: bpy.types.Object, target_tris: int, planar_angle_deg: float) -> None:
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)

    # Pass 1: Planar decimate collapses coplanar flat surfaces cleanly
    if planar_angle_deg > 0.0:
        planar = obj.modifiers.new(name="PlanarDecimate", type="DECIMATE")
        planar.decimate_type = "DISSOLVE"
        planar.angle_limit = math.radians(planar_angle_deg)
        planar.use_dissolve_boundaries = False
        bpy.ops.object.modifier_apply(modifier=planar.name)

    cur_tris = count_tris(obj)
    print(f"After planar decimate ({planar_angle_deg} deg): {cur_tris} tris")

    # Pass 2: Collapse decimate down to target_tris
    if cur_tris > target_tris:
        ratio = max(0.002, target_tris / float(cur_tris))
        col = obj.modifiers.new(name="CollapseDecimate", type="DECIMATE")
        col.decimate_type = "COLLAPSE"
        col.ratio = ratio
        col.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier=col.name)

    # Ensure all faces are triangulated cleanly before baking/export
    tri = obj.modifiers.new(name="Triangulate", type="TRIANGULATE")
    bpy.ops.object.modifier_apply(modifier=tri.name)

    obj.select_set(False)
    print(f"Final low-poly tri count: {count_tris(obj)} tris")


def create_bake_image(name: str, size: int, colorspace: str = "sRGB") -> bpy.types.Image:
    img = bpy.data.images.new(name, width=size, height=size, alpha=False)
    img.colorspace_settings.name = colorspace
    return img


def bake_high_to_low(
    high_obj: bpy.types.Object,
    low_obj: bpy.types.Object,
    tex_size: int,
) -> None:
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 16
    scene.cycles.use_denoising = False

    # Create target material & UV-unwrapped LowPoly
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = low_obj
    low_obj.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66.0), island_margin=0.025)
    bpy.ops.object.mode_set(mode="OBJECT")

    # Smooth shade low-poly so tangent normal map carries high-poly bevels cleanly
    for p in low_obj.data.polygons:
        p.use_smooth = True
    low_obj.data.update()

    low_mat = bpy.data.materials.new("BakedPBR")
    low_mat.use_nodes = True
    nt = low_mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    low_obj.data.materials.clear()
    low_obj.data.materials.append(low_mat)

    img_norm = create_bake_image("BakeNormal", tex_size, "Non-Color")
    img_ao = create_bake_image("BakeAO", tex_size, "Non-Color")
    img_diff = create_bake_image("BakeDiffuse", tex_size, "sRGB")
    img_rough = create_bake_image("BakeRoughness", tex_size, "Non-Color")
    img_emit = create_bake_image("BakeEmit", tex_size, "sRGB")

    bake_node = nt.nodes.new("ShaderNodeTexImage")
    nt.nodes.active = bake_node

    def run_bake(img: bpy.types.Image, bake_type: str, pass_filter: set[str] | None = None) -> None:
        bake_node.image = img
        bpy.ops.object.select_all(action="DESELECT")
        high_obj.select_set(True)
        low_obj.select_set(True)
        bpy.context.view_layer.objects.active = low_obj

        scene.render.bake.use_selected_to_active = True
        scene.render.bake.cage_extrusion = 0.03
        scene.render.bake.max_ray_distance = 0.06
        scene.render.bake.margin = 4
        if pass_filter is not None:
            bpy.ops.object.bake(type=bake_type, pass_filter=pass_filter)
        else:
            bpy.ops.object.bake(type=bake_type)

    print("Baking Normal map...")
    run_bake(img_norm, "NORMAL")
    print("Baking AO map...")
    run_bake(img_ao, "AO")
    print("Baking Diffuse color...")
    run_bake(img_diff, "DIFFUSE", {"COLOR"})
    print("Baking Roughness...")
    run_bake(img_rough, "ROUGHNESS")
    print("Baking Emission...")
    run_bake(img_emit, "EMIT")

    # Combine Diffuse * (0.38 + 0.62 * AO) directly into img_diff pixels for clean single-texture albedo
    diff_px = list(img_diff.pixels)
    ao_px = list(img_ao.pixels)
    for i in range(0, len(diff_px), 4):
        ao_val = 0.38 + 0.62 * ao_px[i]
        diff_px[i] = min(1.0, diff_px[i] * ao_val)
        diff_px[i + 1] = min(1.0, diff_px[i + 1] * ao_val)
        diff_px[i + 2] = min(1.0, diff_px[i + 2] * ao_val)
    img_diff.pixels[:] = diff_px
    img_diff.update()

    # Pack baked images into .blend/.glb
    for im in (img_norm, img_diff, img_rough, img_emit):
        im.pack()

    # Wire final PBR shader on LowPoly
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
    bsdf.inputs["Emission Strength"].default_value = 1.4
    bsdf.inputs["Metallic"].default_value = 0.25


def main() -> None:
    args = parse_args()
    clear_scene()

    bpy.ops.import_scene.gltf(filepath=args.input)
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    if not meshes:
        raise RuntimeError(f"No mesh objects found in {args.input}")

    # Apply transforms and join into one HighPoly mesh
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
    bpy.ops.object.select_all(action="DESELECT")

    # Normalize bottom-center to origin, scale to target_height, rotate around Z
    xs = [v.co.x for v in high_obj.data.vertices]
    ys = [v.co.y for v in high_obj.data.vertices]
    zs = [v.co.z for v in high_obj.data.vertices]
    cur_h = max(max(zs) - min(zs), 1e-4)
    scale = args.target_height / cur_h
    center_xy = Vector(((min(xs) + max(xs)) * 0.5, (min(ys) + max(ys)) * 0.5, min(zs)))

    rot_rad = math.radians(args.rotate_z)
    cos_a = math.cos(rot_rad)
    sin_a = math.sin(rot_rad)
    for v in high_obj.data.vertices:
        p = (v.co - center_xy) * scale
        v.co = Vector((p.x * cos_a - p.y * sin_a, p.x * sin_a + p.y * cos_a, p.z))
    high_obj.data.update()

    print(f"Normalized HighPoly: {count_tris(high_obj)} tris")

    if args.bake:
        if args.style == "terminal":
            assign_terminal_materials(high_obj, args.target_height)
        else:
            rgb = [float(x) for x in args.base_color.split(",")]
            mat = make_bsdf_mat("GenericPBR", (rgb[0], rgb[1], rgb[2]), metallic=0.35, roughness=0.45, noise_scale=30.0)
            high_obj.data.materials.clear()
            high_obj.data.materials.append(mat)

        # Duplicate HighPoly -> LowPoly
        low_obj = high_obj.copy()
        low_obj.data = high_obj.data.copy()
        low_obj.name = "TerminalLowPoly"
        bpy.context.scene.collection.objects.link(low_obj)

        decimate_to_target(low_obj, args.max_tris, args.planar_angle)
        bake_high_to_low(high_obj, low_obj, args.tex_size)

        # Remove HighPoly before export
        bpy.data.objects.remove(high_obj, do_unlink=True)
        export_obj = low_obj
    else:
        if not high_obj.data.materials:
            rgb = [float(x) for x in args.base_color.split(",")]
            high_obj.data.materials.append(make_bsdf_mat("GraphiteSteel", (rgb[0], rgb[1], rgb[2]), metallic=0.42, roughness=0.45))
        decimate_to_target(high_obj, args.max_tris, args.planar_angle)
        export_obj = high_obj

    # Export clean GLB
    os.makedirs(os.path.dirname(args.output), exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    export_obj.select_set(True)
    bpy.context.view_layer.objects.active = export_obj
    bpy.ops.export_scene.gltf(
        filepath=args.output,
        use_selection=True,
        export_format="GLB",
        export_materials="EXPORT",
        export_image_format="AUTO",
        export_apply=True,
    )
    print(f"Exported Godot GLB: {args.output}")

    # Optional preview render
    if args.preview:
        scene = bpy.context.scene
        scene.render.engine = "BLENDER_EEVEE"
        scene.render.resolution_x = 640
        scene.render.resolution_y = 640
        scene.render.filepath = args.preview

        world = bpy.data.worlds.new("PreviewWorld")
        scene.world = world
        world.use_nodes = True
        bg = world.node_tree.nodes.get("Background")
        if bg:
            bg.inputs[0].default_value = (0.16, 0.18, 0.22, 1.0)
            bg.inputs[1].default_value = 1.2

        cam_data = bpy.data.cameras.new("Cam")
        cam = bpy.data.objects.new("Cam", cam_data)
        scene.collection.objects.link(cam)
        cam.location = (0.85, -2.05, 1.15)
        direction = Vector((0.0, 0.0, args.target_height * 0.48)) - cam.location
        cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
        scene.camera = cam

        sun_data = bpy.data.lights.new("Sun", type="SUN")
        sun_data.energy = 2.8
        sun = bpy.data.objects.new("Sun", sun_data)
        scene.collection.objects.link(sun)
        sun.rotation_euler = (math.radians(45), math.radians(15), math.radians(-30))

        bpy.ops.render.render(write_still=True)
        print(f"Rendered preview: {args.preview}")


if __name__ == "__main__":
    main()
