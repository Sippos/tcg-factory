#!/usr/bin/env python3
"""Batch-generate studio reference images (FLUX.1-schnell) and raw 3D meshes (Hunyuan3D-2.1 /shape_generation)."""

import argparse
import os
import shutil
import time
from gradio_client import Client, handle_file

ASSETS = [
    (
        "card_terminal",
        "Stylized industrial trading card archive kiosk machine, dark steel cabinet with glowing amber gold monitor screen and card scanner slot, clean 3/4 studio product shot on plain light gray background, game asset, no text",
    ),
    (
        "paper_rack",
        "Stylized industrial steel paper supply rack table with lower storage shelves and flat top deck, clean 3/4 studio product shot on plain light gray background, game asset, no text",
    ),
    (
        "shipping_crate",
        "Stylized reinforced wooden shipping crate workbench with metal corner brackets and pallet base, clean 3/4 studio product shot on plain light gray background, game asset, no text",
    ),
    (
        "basket",
        "Stylized industrial slotted blue plastic and steel factory catch crate basket, open top rectangular bin, clean 3/4 studio product shot on plain light gray background, game asset, no text",
    ),
    (
        "craft_table",
        "Stylized wooden crafting workbench table with steel legs, flat top and green self-healing cutting mat, clean 3/4 studio product shot on plain light gray background, game asset, no text",
    ),
    (
        "cut_table",
        "Stylized industrial rotary paper trimmer workbench table, steel frame, flat green cutting bed with side ruler rail, clean 3/4 studio product shot on plain light gray background, game asset, no text",
    ),
    (
        "punch_table",
        "Stylized industrial die-cutting press workbench table, heavy steel frame with flat bed and overhead die-cut guide frame, clean 3/4 studio product shot on plain light gray background, game asset, no text",
    ),
    (
        "sort_table",
        "Stylized industrial quality control inspection workbench table, steel frame, flat green mat with overhead magnifying lamp and scanner arch, clean 3/4 studio product shot on plain light gray background, game asset, no text",
    ),
    (
        "booster_table",
        "Stylized industrial booster pack flow-wrapper packaging workbench table, stainless steel top with foil roll holder and heat sealer bar, clean 3/4 studio product shot on plain light gray background, game asset, no text",
    ),
    (
        "holo_table",
        "Stylized industrial hot-foil holo laminating workbench table, dark purple and steel housing with flat bed and foil roller bridge, clean 3/4 studio product shot on plain light gray background, game asset, no text",
    ),
    (
        "grading_table",
        "Stylized industrial ultrasonic acrylic card slab grading press workbench table, dark steel body with cyan inspection pad and side laser housing, clean 3/4 studio product shot on plain light gray background, game asset, no text",
    ),
    (
        "overdrive_lever",
        "Stylized industrial heavy electrical overdrive switch pedestal box with safety orange top plate, chunky metal base, clean 3/4 studio product shot on plain light gray background, game asset, no text",
    ),
    (
        "master_press",
        "Stylized massive industrial hydraulic vault press frame with heavy steel base, twin vertical pillars and top hydraulic cylinder bridge, open center, clean 3/4 studio product shot on plain light gray background, game asset, no text",
    ),
]


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--out-dir", default="/home/sebastian-berger/tcg-factory/tools/blender/raw")
    parser.add_argument("--only", default="", help="Comma-separated subset of asset names")
    args = parser.parse_args()

    os.makedirs(args.out_dir, exist_ok=True)
    only_set = {x.strip() for x in args.only.split(",") if x.strip()} if args.only else None

    flux = None
    hy = None

    for name, prompt in ASSETS:
        if only_set and name not in only_set:
            continue
        ref_path = os.path.join(args.out_dir, f"{name}_ref.png")
        raw_path = os.path.join(args.out_dir, f"{name}_raw.glb")

        if not os.path.exists(ref_path):
            if flux is None:
                print("Connecting to FLUX.1-schnell...")
                flux = Client("black-forest-labs/FLUX.1-schnell", verbose=False)
            print(f"[{name}] Generating reference image...")
            img_res, seed = flux.predict(
                prompt=prompt,
                seed=0,
                randomize_seed=True,
                width=768,
                height=768,
                num_inference_steps=4,
                api_name="/infer",
            )
            src_img = img_res["path"] if isinstance(img_res, dict) else str(img_res)
            shutil.copyfile(src_img, ref_path)
            print(f"[{name}] Saved {ref_path} (seed={seed})")
        else:
            print(f"[{name}] Ref image exists, skipping FLUX.")

        if not os.path.exists(raw_path):
            if hy is None:
                print("Connecting to Hunyuan3D-2.1...")
                hy = Client("tencent/Hunyuan3D-2.1", verbose=False)
            print(f"[{name}] Generating 3D shape via Hunyuan3D-2.1 (/shape_generation)...")
            t0 = time.time()
            res = hy.predict(
                image=handle_file(ref_path),
                mv_image_front=None,
                mv_image_back=None,
                mv_image_left=None,
                mv_image_right=None,
                steps=25,
                guidance_scale=5.0,
                seed=1234,
                octree_resolution=224,
                check_box_rembg=True,
                num_chunks=8000,
                randomize_seed=True,
                api_name="/shape_generation",
            )
            file_out = res[0]
            src_glb = file_out["path"] if isinstance(file_out, dict) else str(file_out)
            shutil.copyfile(src_glb, raw_path)
            print(f"[{name}] Saved {raw_path} in {time.time() - t0:.1f}s ({os.path.getsize(raw_path)} bytes)")
        else:
            print(f"[{name}] Raw GLB exists, skipping Hunyuan3D-2.1.")


if __name__ == "__main__":
    main()
