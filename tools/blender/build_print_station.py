import math
import os
import bpy
import bmesh
from mathutils import Vector

OUT_GLB = "/home/sebastian-berger/tcg-factory/assets/models/print_station.glb"
PREVIEW_MANUAL = "/home/sebastian-berger/.gemini/antigravity-cli/brain/babbea96-5760-421a-aa6d-515790e941a3/scratch/print_station_manual.png"
PREVIEW_AUTO = "/home/sebastian-berger/.gemini/antigravity-cli/brain/babbea96-5760-421a-aa6d-515790e941a3/scratch/print_station_auto.png"


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, color, metallic=0.0, roughness=0.5, emission=None, emission_strength=0.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if emission is not None and "Emission Color" in bsdf.inputs:
        bsdf.inputs["Emission Color"].default_value = (*emission, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def add_bevel(obj, width=0.005, segments=2):
    mod = obj.modifiers.new(name="Bevel", type="BEVEL")
    mod.width = width
    mod.segments = segments
    mod.limit_method = "ANGLE"
    mod.angle_limit = math.radians(30)


def make_box(name, size, loc, mat, bevel=0.005, rot=(0, 0, 0), parent=None):
    # size is (sx, sy, sz) in Godot coords: X=width, Y=height, Z=depth
    # Convert to Blender coords: X=sx, Y=sz, Z=sy; loc (gx, gy, gz) -> (gx, -gz, gy)
    mesh = bpy.data.meshes.new(name + "_Mesh")
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bm.to_mesh(mesh)
    bm.free()

    obj.scale = (size[0], size[2], size[1])
    obj.location = (loc[0], -loc[2], loc[1])
    obj.rotation_euler = (rot[0], -rot[2], rot[1])
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)

    if bevel > 0:
        add_bevel(obj, width=bevel, segments=2)
    obj.data.materials.append(mat)
    if parent is not None:
        obj.parent = parent
    return obj


def make_cylinder(name, radius, depth, loc, mat, axis="Y", segments=24, bevel=0.002, rot=(0, 0, 0), parent=None):
    bpy.ops.mesh.primitive_cylinder_add(vertices=segments, radius=radius, depth=depth)
    obj = bpy.context.active_object
    obj.name = name
    if axis == "X":
        obj.rotation_euler = (0, math.radians(90), 0)
    elif axis == "Z":
        obj.rotation_euler = (math.radians(90), 0, 0)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    if rot != (0, 0, 0):
        obj.rotation_euler = (rot[0], -rot[2], rot[1])
    obj.location = (loc[0], -loc[2], loc[1])
    if bevel > 0:
        add_bevel(obj, width=bevel, segments=2)
    obj.data.materials.append(mat)
    if parent is not None:
        obj.parent = parent
    return obj


def join_objects(name, objs, parent=None):
    if not objs:
        return None
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    res = bpy.context.active_object
    res.name = name
    if parent is not None:
        res.parent = parent
    return res


def make_empty(name, loc=(0, 0, 0), parent=None):
    empty = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(empty)
    empty.location = (loc[0], -loc[2], loc[1])
    if parent is not None:
        empty.parent = parent
    return empty


def build():
    clear_scene()

    # Materials: unmistakable modern print-shop / industrial flatbed printer palette
    mat_printer_shell = make_mat("PrinterShell", (0.84, 0.85, 0.87), metallic=0.08, roughness=0.38)
    mat_graphite = make_mat("Graphite", (0.16, 0.17, 0.20), metallic=0.45, roughness=0.45)
    mat_steel_dark = make_mat("SteelDark", (0.24, 0.26, 0.30), metallic=0.75, roughness=0.38)
    mat_steel_mid = make_mat("SteelMid", (0.55, 0.58, 0.62), metallic=0.82, roughness=0.30)
    mat_chrome = make_mat("Chrome", (0.85, 0.88, 0.91), metallic=0.95, roughness=0.14)
    mat_brass = make_mat("Brass", (0.82, 0.64, 0.26), metallic=0.88, roughness=0.26)
    mat_rubber = make_mat("RubberBlack", (0.06, 0.06, 0.07), metallic=0.0, roughness=0.85)
    mat_wood_handle = make_mat("HandleWood", (0.58, 0.35, 0.17), metallic=0.0, roughness=0.50)
    mat_orange = make_mat("SafetyOrange", (0.92, 0.38, 0.08), metallic=0.12, roughness=0.40)
    mat_red = make_mat("StopRed", (0.85, 0.12, 0.12), metallic=0.10, roughness=0.35)
    mat_bed = make_mat("PrintBed", (0.13, 0.14, 0.16), metallic=0.25, roughness=0.55)
    mat_paper = make_mat("PaperReam", (0.95, 0.94, 0.90), metallic=0.0, roughness=0.85)
    mat_lcd = make_mat("LcdScreen", (0.10, 0.72, 0.92), metallic=0.0, roughness=0.20, emission=(0.10, 0.72, 0.92), emission_strength=1.4)
    mat_led_green = make_mat("LedGreen", (0.15, 0.95, 0.40), metallic=0.0, roughness=0.20, emission=(0.15, 0.95, 0.40), emission_strength=2.2)
    mat_roller_rubber = make_mat("RollerRubber", (0.20, 0.45, 0.85), metallic=0.0, roughness=0.42)

    # Vivid CMYK ink tanks
    mat_cyan = make_mat("InkCyan", (0.04, 0.68, 0.92), metallic=0.05, roughness=0.25)
    mat_magenta = make_mat("InkMagenta", (0.90, 0.10, 0.50), metallic=0.05, roughness=0.25)
    mat_yellow = make_mat("InkYellow", (0.96, 0.80, 0.06), metallic=0.05, roughness=0.25)
    mat_black = make_mat("InkBlack", (0.05, 0.05, 0.06), metallic=0.05, roughness=0.25)
    cmyk_mats = [mat_cyan, mat_magenta, mat_yellow, mat_black]

    # -------------------------------------------------------------------------
    # 1. WorkbenchBase (compact industrial printer chassis, top bed at y = 0.425, floor at y = -0.425)
    # -------------------------------------------------------------------------
    wb_parts = []

    # Compact printer stand & cabinet (1.34m x 0.86m instead of bulky 1.50 x 1.00 wood slab)
    # Upper printer chassis deck
    wb_parts.append(make_box("ChassisDeck", (1.32, 0.12, 0.84), (0.0, 0.365, 0.0), mat_printer_shell, bevel=0.010))
    # Dark graphite recessed belt/skirt
    wb_parts.append(make_box("ChassisSkirt", (1.28, 0.05, 0.80), (0.0, 0.285, 0.0), mat_graphite, bevel=0.005))

    # Paper supply drawer cabinet under left/center
    wb_parts.append(make_box("CabinetBody", (0.94, 0.38, 0.72), (-0.12, 0.07, 0.0), mat_graphite, bevel=0.008))
    wb_parts.append(make_box("PaperDrawer1", (0.86, 0.14, 0.03), (-0.12, 0.16, 0.365), mat_printer_shell, bevel=0.004))
    wb_parts.append(make_box("PaperDrawer2", (0.86, 0.14, 0.03), (-0.12, -0.01, 0.365), mat_printer_shell, bevel=0.004))
    wb_parts.append(make_box("DrawerHandle1", (0.22, 0.018, 0.025), (-0.12, 0.17, 0.385), mat_chrome, bevel=0.003))
    wb_parts.append(make_box("DrawerHandle2", (0.22, 0.018, 0.025), (-0.12, 0.00, 0.385), mat_chrome, bevel=0.003))

    # 4 Steel stand legs + locking caster wheels down to y = -0.425
    for lx in (-0.58, 0.58):
        for lz in (-0.36, 0.36):
            wb_parts.append(make_box("Leg", (0.055, 0.64, 0.055), (lx, -0.04, lz), mat_steel_dark, bevel=0.005))
            wb_parts.append(make_cylinder("CasterWheel", 0.038, 0.032, (lx, -0.387, lz), mat_rubber, axis="X", segments=16, bevel=0.003))
            wb_parts.append(make_box("CasterFork", (0.045, 0.045, 0.05), (lx, -0.365, lz), mat_steel_mid, bevel=0.003))

    # Flatbed Printing Platen in center (top at y = 0.425)
    wb_parts.append(make_box("PrintBed", (0.43, 0.014, 0.59), (0.0, 0.425, 0.0), mat_bed, bevel=0.003))
    wb_parts.append(make_box("BedGuideL", (0.018, 0.020, 0.60), (-0.225, 0.430, 0.0), mat_chrome, bevel=0.002))
    wb_parts.append(make_box("BedGuideR", (0.018, 0.020, 0.60), (0.225, 0.430, 0.0), mat_chrome, bevel=0.002))
    for cx in (-0.21, 0.21):
        for cz in (-0.28, 0.28):
            wb_parts.append(make_cylinder("RegPin", 0.007, 0.014, (cx, 0.432, cz), mat_brass, axis="Y", segments=12, bevel=0.001))

    # Left Input Paper Feeder Tray + upright paper-guide backing (unmistakable printer feeder!)
    wb_parts.append(make_box("InputTrayBase", (0.30, 0.012, 0.40), (-0.48, 0.428, 0.16), mat_steel_mid, bevel=0.003))
    wb_parts.append(make_box("FeederBackWall", (0.28, 0.15, 0.025), (-0.48, 0.50, -0.04), mat_graphite, bevel=0.004, rot=(-0.25, 0, 0)))
    wb_parts.append(make_box("FeederGuideL", (0.014, 0.05, 0.38), (-0.625, 0.45, 0.16), mat_printer_shell, bevel=0.002))
    # Feed roller bar above input slot
    wb_parts.append(make_cylinder("FeedRollerBar", 0.016, 0.26, (-0.48, 0.455, -0.02), mat_rubber, axis="X", segments=14, bevel=0.002))

    # CMYK 4-Tank Ink Bay on top-left-back (clearly visible from FPS and 2.5D!)
    wb_parts.append(make_box("InkBayBase", (0.26, 0.025, 0.12), (-0.48, 0.438, -0.32), mat_graphite, bevel=0.004))
    for idx, cmat in enumerate(cmyk_mats):
        tx = -0.57 + idx * 0.06
        wb_parts.append(make_box(f"InkTank_{idx}", (0.044, 0.095, 0.075), (tx, 0.495, -0.32), cmat, bevel=0.004))
        wb_parts.append(make_box(f"InkCap_{idx}", (0.048, 0.016, 0.080), (tx, 0.548, -0.32), mat_graphite, bevel=0.002))

    # Recessed Ink Well at (-0.36, 0.426, -0.18) (matches PrintStation._ink_tray_mesh)
    wb_parts.append(make_box("InkWellBase", (0.19, 0.008, 0.25), (-0.36, 0.424, -0.18), mat_steel_mid, bevel=0.002))
    wb_parts.append(make_box("InkWellF", (0.19, 0.020, 0.012), (-0.36, 0.434, -0.06), mat_graphite, bevel=0.002))
    wb_parts.append(make_box("InkWellB", (0.19, 0.020, 0.012), (-0.36, 0.434, -0.30), mat_graphite, bevel=0.002))
    wb_parts.append(make_box("InkWellL", (0.012, 0.020, 0.25), (-0.45, 0.434, -0.18), mat_graphite, bevel=0.002))
    wb_parts.append(make_box("InkWellR", (0.012, 0.020, 0.25), (-0.27, 0.434, -0.18), mat_graphite, bevel=0.002))

    # Right Output Paper Catcher Tray
    wb_parts.append(make_box("OutputTrayBase", (0.30, 0.012, 0.42), (0.48, 0.428, 0.0), mat_steel_mid, bevel=0.003))
    wb_parts.append(make_box("OutputStop", (0.016, 0.036, 0.42), (0.625, 0.445, 0.0), mat_orange, bevel=0.003))

    # Rear Hinge Mount for Print Frame (low-profile, z = -0.33)
    wb_parts.append(make_box("HingeMount", (0.44, 0.045, 0.08), (0.0, 0.445, -0.34), mat_graphite, bevel=0.004))
    wb_parts.append(make_cylinder("HingeAxle", 0.014, 0.42, (0.0, 0.470, -0.33), mat_chrome, axis="X", segments=14, bevel=0.002))

    # Front-Right Angled Printer Control Console (LCD + Print/Stop buttons!)
    wb_parts.append(make_box("CtrlConsole", (0.28, 0.065, 0.12), (0.46, 0.442, 0.34), mat_graphite, bevel=0.005, rot=(0.35, 0, 0)))
    wb_parts.append(make_box("CtrlLcd", (0.12, 0.012, 0.065), (0.40, 0.478, 0.328), mat_lcd, bevel=0.002, rot=(0.35, 0, 0)))
    wb_parts.append(make_cylinder("BtnPrint", 0.015, 0.016, (0.51, 0.476, 0.34), mat_led_green, axis="Y", segments=14, bevel=0.002, rot=(0.35, 0, 0)))
    wb_parts.append(make_cylinder("BtnStop", 0.015, 0.016, (0.56, 0.476, 0.34), mat_red, axis="Y", segments=14, bevel=0.002, rot=(0.35, 0, 0)))

    join_objects("WorkbenchBase", wb_parts)

    # -------------------------------------------------------------------------
    # 2. PressPlateDetail (slim brushed-aluminum print screen frame, underside flat at y = -0.020)
    # -------------------------------------------------------------------------
    pp_parts = []
    pp_parts.append(make_box("PlatenCore", (0.41, 0.014, 0.57), (0.0, -0.013, 0.0), mat_graphite, bevel=0.002))
    pp_parts.append(make_box("FrameL", (0.022, 0.022, 0.59), (-0.205, -0.008, 0.0), mat_steel_mid, bevel=0.003))
    pp_parts.append(make_box("FrameR", (0.022, 0.022, 0.59), (0.205, -0.008, 0.0), mat_steel_mid, bevel=0.003))
    pp_parts.append(make_box("FrameF", (0.43, 0.022, 0.022), (0.0, -0.008, 0.285), mat_steel_mid, bevel=0.003))
    pp_parts.append(make_box("FrameB", (0.43, 0.022, 0.022), (0.0, -0.008, -0.285), mat_steel_mid, bevel=0.003))
    # Slim handle bar at front (+Z)
    pp_parts.append(make_box("HandleArmL", (0.016, 0.016, 0.065), (-0.09, 0.008, 0.31), mat_chrome, bevel=0.002))
    pp_parts.append(make_box("HandleArmR", (0.016, 0.016, 0.065), (0.09, 0.008, 0.31), mat_chrome, bevel=0.002))
    pp_parts.append(make_cylinder("HandleGrip", 0.013, 0.22, (0.0, 0.012, 0.34), mat_orange, axis="X", segments=14, bevel=0.002))
    join_objects("PressPlateDetail", pp_parts)

    # -------------------------------------------------------------------------
    # 3. RollerDetail (ergonomic ink brayer)
    # -------------------------------------------------------------------------
    roller_root = make_empty("RollerDetail", (0, 0, 0))
    make_cylinder("RollerRubber", 0.026, 0.26, (0.0, 0.0, 0.0), mat_roller_rubber, axis="Z", segments=24, bevel=0.003, parent=roller_root)
    frame_parts = [
        make_cylinder("RollerAxle", 0.006, 0.31, (0.0, 0.0, 0.0), mat_chrome, axis="Z", segments=12, bevel=0.001),
        make_box("ForkArmF", (0.012, 0.048, 0.012), (0.0, 0.024, 0.148), mat_steel_mid, bevel=0.002),
        make_box("ForkArmB", (0.012, 0.048, 0.012), (0.0, 0.024, -0.148), mat_steel_mid, bevel=0.002),
        make_box("ForkBridge", (0.014, 0.012, 0.31), (0.0, 0.046, 0.0), mat_steel_mid, bevel=0.002),
        make_cylinder("HandleNeck", 0.008, 0.04, (-0.012, 0.064, 0.0), mat_chrome, axis="Y", segments=12, bevel=0.001, rot=(0, 0, 0.45)),
        make_cylinder("RollerHandle", 0.014, 0.095, (-0.040, 0.112, 0.0), mat_wood_handle, axis="Y", segments=16, bevel=0.003, rot=(0, 0, 0.55)),
    ]
    join_objects("RollerFrame", frame_parts, parent=roller_root)

    # -------------------------------------------------------------------------
    # 4. AutoPrinterDetail (unmistakable inkjet/flatbed printer gantry + printhead + CMYK carriage)
    # -------------------------------------------------------------------------
    auto_parts = []
    # Twin low-profile gantry pillars on left & right of print bed
    auto_parts.append(make_box("GantryPostL", (0.05, 0.22, 0.24), (-0.26, 0.53, 0.0), mat_graphite, bevel=0.005))
    auto_parts.append(make_box("GantryPostR", (0.05, 0.22, 0.24), (0.26, 0.53, 0.0), mat_graphite, bevel=0.005))
    # Twin shiny chrome carriage rails spanning across the bed
    auto_parts.append(make_cylinder("CarriageRailF", 0.012, 0.54, (0.0, 0.58, 0.06), mat_chrome, axis="X", segments=16, bevel=0.001))
    auto_parts.append(make_cylinder("CarriageRailB", 0.012, 0.54, (0.0, 0.58, -0.06), mat_chrome, axis="X", segments=16, bevel=0.001))
    # Sleek printer bridge hood above the rails (set back slightly so sliding CMYK printhead is visible in front!)
    auto_parts.append(make_box("PrinterBridge", (0.58, 0.055, 0.12), (0.0, 0.65, -0.05), mat_printer_shell, bevel=0.006))
    auto_parts.append(make_box("BridgeAccent", (0.58, 0.020, 0.022), (0.0, 0.642, 0.012), mat_orange, bevel=0.003))
    # Sliding Printhead Carriage with 4 CMYK cartridges mounted visibly on front!
    auto_parts.append(make_box("PrintHeadCarriage", (0.17, 0.10, 0.13), (0.04, 0.56, 0.015), mat_graphite, bevel=0.005))
    for idx, cmat in enumerate(cmyk_mats):
        kx = -0.020 + idx * 0.038
        auto_parts.append(make_box(f"HeadCart_{idx}", (0.028, 0.055, 0.060), (kx, 0.615, 0.055), cmat, bevel=0.002))
    # Paper feed/exit rollers under the bridge
    auto_parts.append(make_cylinder("PrintRoller", 0.024, 0.46, (0.0, 0.48, -0.08), mat_rubber, axis="X", segments=20, bevel=0.002))
    # Status light strip
    auto_parts.append(make_box("BridgeStatusLed", (0.08, 0.012, 0.012), (0.20, 0.672, 0.04), mat_led_green, bevel=0.002))

    join_objects("AutoPrinterDetail", auto_parts)

    # Export GLB
    os.makedirs(os.path.dirname(OUT_GLB), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=OUT_GLB,
        export_format="GLB",
        use_selection=False,
        export_yup=True,
        export_apply=True,
    )
    print("Exported GLB to:", OUT_GLB)

    # Setup lighting & camera for preview renders
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 960
    scene.render.resolution_y = 640

    world = bpy.data.worlds.new("PreviewWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = (0.16, 0.18, 0.22, 1.0)
    bg.inputs["Strength"].default_value = 0.9

    sun_data = bpy.data.lights.new("Sun", type="SUN")
    sun_data.energy = 3.0
    sun_obj = bpy.data.objects.new("Sun", sun_data)
    bpy.context.collection.objects.link(sun_obj)
    sun_obj.rotation_euler = (math.radians(48), math.radians(15), math.radians(-35))

    cam_data = bpy.data.cameras.new("Cam")
    cam_obj = bpy.data.objects.new("Cam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    cam_obj.location = (1.65, -1.75, 1.35)
    direction = Vector((0.0, 0.0, 0.22)) - cam_obj.location
    cam_obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam_obj

    # Preview 1: Manual mode (low -30 deg open frame!)
    bpy.data.objects["PressPlateDetail"].location = (0.0, 0.18, 0.59)
    bpy.data.objects["PressPlateDetail"].rotation_euler = (math.radians(-30), 0, 0)
    bpy.data.objects["RollerDetail"].location = (0.0, 0.16, 0.58)
    bpy.data.objects["AutoPrinterDetail"].hide_render = True
    scene.render.filepath = PREVIEW_MANUAL
    bpy.ops.render.render(write_still=True)

    # Preview 2: Auto-Printer mode
    bpy.data.objects["PressPlateDetail"].hide_render = True
    bpy.data.objects["RollerDetail"].hide_render = True
    bpy.data.objects["AutoPrinterDetail"].hide_render = False
    scene.render.filepath = PREVIEW_AUTO
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    build()
