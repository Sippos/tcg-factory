#!/usr/bin/env python3
"""Generate a studio reference image (FLUX.1-schnell) and convert it to a textured GLB (TRELLIS or Hunyuan3D-2)."""

import argparse
import os
import shutil
from gradio_client import Client, handle_file


def generate_image(prompt: str, ref_path: str) -> None:
    print("Step 1/2: Generating reference image via FLUX.1-schnell...")
    flux = Client("black-forest-labs/FLUX.1-schnell", verbose=False)
    img_res, seed = flux.predict(
        prompt=prompt,
        seed=0,
        randomize_seed=True,
        width=1024,
        height=1024,
        num_inference_steps=4,
        api_name="/infer",
    )
    src_img = img_res["path"] if isinstance(img_res, dict) else str(img_res)
    shutil.copyfile(src_img, ref_path)
    print(f"Saved reference image (seed={seed}): {ref_path}")


def run_trellis(ref_path: str, raw_glb_path: str, texture_size: int = 1024, mesh_simplify: float = 0.92) -> None:
    print("Step 2/2: Converting image -> textured GLB via trellis-community/TRELLIS...")
    client = Client("trellis-community/TRELLIS", verbose=False)
    try:
        client.predict(api_name="/start_session")
    except Exception:
        pass
    pre = client.predict(image=handle_file(ref_path), api_name="/preprocess_image")
    pre_path = pre["path"] if isinstance(pre, dict) else str(pre)
    res = client.predict(
        image=handle_file(pre_path),
        multiimages=[],
        seed=0,
        ss_guidance_strength=7.5,
        ss_sampling_steps=12,
        slat_guidance_strength=3.0,
        slat_sampling_steps=12,
        multiimage_algo="stochastic",
        mesh_simplify=mesh_simplify,
        texture_size=texture_size,
        api_name="/generate_and_extract_glb",
    )
    print("TRELLIS output:", res)
    chosen = None
    for candidate in (res[2], res[1]):
        p = candidate["path"] if isinstance(candidate, dict) else candidate
        if isinstance(p, str) and p.lower().endswith(".glb") and os.path.exists(p):
            chosen = p
            break
    if not chosen:
        raise RuntimeError(f"No .glb found in TRELLIS output: {res}")
    shutil.copyfile(chosen, raw_glb_path)


def run_hunyuan2(ref_path: str, raw_glb_path: str, steps: int = 15, octree: int = 192) -> None:
    print("Step 2/2: Converting image -> textured GLB via tencent/Hunyuan3D-2...")
    hy = Client("tencent/Hunyuan3D-2", verbose=False)
    res = hy.predict(
        caption=None,
        image=handle_file(ref_path),
        mv_image_front=None,
        mv_image_back=None,
        mv_image_left=None,
        mv_image_right=None,
        steps=steps,
        guidance_scale=5.0,
        seed=1234,
        octree_resolution=octree,
        check_box_rembg=True,
        num_chunks=8000,
        randomize_seed=True,
        api_name="/generation_all",
    )
    print("Hunyuan3D-2 output:", res[0], res[1], res[3])
    chosen = None
    for candidate in (res[1], res[0]):
        if isinstance(candidate, str) and candidate.lower().endswith(".glb") and os.path.exists(candidate):
            chosen = candidate
            break
    if not chosen:
        raise RuntimeError(f"No .glb found in Hunyuan3D-2 output: {res}")
    shutil.copyfile(chosen, raw_glb_path)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--prompt", default="", help="Image generation prompt")
    parser.add_argument("--out-dir", required=True, help="Output directory")
    parser.add_argument("--name", required=True, help="Base filename without extension")
    parser.add_argument("--image", default="", help="Optional existing reference image path")
    parser.add_argument("--backend", choices=["trellis", "hunyuan2"], default="trellis")
    args = parser.parse_args()

    os.makedirs(args.out_dir, exist_ok=True)
    ref_path = os.path.join(args.out_dir, f"{args.name}_ref.png")
    raw_glb_path = os.path.join(args.out_dir, f"{args.name}_raw.glb")

    if args.image and os.path.exists(args.image):
        if os.path.abspath(args.image) != os.path.abspath(ref_path):
            shutil.copyfile(args.image, ref_path)
        print(f"Using existing reference image: {ref_path}")
    else:
        if not args.prompt:
            raise ValueError("Provide --prompt or --image")
        generate_image(args.prompt, ref_path)

    if args.backend == "trellis":
        run_trellis(ref_path, raw_glb_path)
    else:
        run_hunyuan2(ref_path, raw_glb_path)

    print(f"Saved raw GLB: {raw_glb_path} ({os.path.getsize(raw_glb_path)} bytes)")


if __name__ == "__main__":
    main()
