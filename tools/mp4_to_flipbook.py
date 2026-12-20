"""Extract a 4x4 (16-frame) 2048x2048 RGBA VFX flipbook sprite sheet from an MP4 video.

Uses Blender 5.3's VSE + NumPy to sample 16 evenly spaced frames across the active
window [t_start..t_end], center-crops to square, computes clean radial edge feathering
+ luminance-based alpha (so dark backgrounds drop cleanly to transparent for Godot
additive/alpha-blended VFX!), and writes a single 2048x2048 PNG flipbook atlas.

Usage:
    blender --background --factory-startup --python tools/mp4_to_flipbook.py -- \
        <input.mp4> <output.png> [t_start=0.15] [t_end=0.85] [luma_floor=0.14] [gamma=1.15]
"""
import os
import sys
import tempfile
import bpy
import numpy as np


def main() -> None:
    if "--" not in sys.argv:
        raise SystemExit("Missing -- args")
    args = sys.argv[sys.argv.index("--") + 1:]
    src = os.path.abspath(args[0])
    dst = os.path.abspath(args[1])
    t_start = float(args[2]) if len(args) > 2 else 0.15
    t_end = float(args[3]) if len(args) > 3 else 0.85
    luma_floor = float(args[4]) if len(args) > 4 else 0.14
    gamma = float(args[5]) if len(args) > 5 else 1.15
    os.makedirs(os.path.dirname(dst), exist_ok=True)

    grid = 4
    cell = 512
    atlas_size = grid * cell  # 2048x2048

    scene = bpy.context.scene
    scene.sequence_editor_create()
    se = scene.sequence_editor
    strips = se.strips if hasattr(se, "strips") else se.sequences
    movie = strips.new_movie("Ref", src, channel=1, frame_start=1)
    dur = max(1, int(movie.frame_final_duration))

    # Render square center-cropped frames at 512x512 via Blender VSE.
    scene.render.resolution_x = cell
    scene.render.resolution_y = cell
    scene.render.resolution_percentage = 100
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"

    # Scale strip up so the shorter dimension fills 512px (clean center-crop, no black bars).
    elem = movie.elements[0] if movie.elements else None
    ow = getattr(elem, "orig_width", 1920) or 1920
    oh = getattr(elem, "orig_height", 1080) or 1080
    aspect = float(ow) / float(max(oh, 1))
    if aspect > 1.0:
        movie.transform.scale_x = aspect
        movie.transform.scale_y = 1.0

    # Precompute smooth circular radial vignette mask so cell edges never show hard squares.
    yy, xx = np.mgrid[0:cell, 0:cell].astype(np.float32)
    nx = (xx / (cell - 1.0)) * 2.0 - 1.0
    ny = (yy / (cell - 1.0)) * 2.0 - 1.0
    dist = np.sqrt(nx * nx + ny * ny)
    radial = np.clip((1.0 - dist) / 0.28, 0.0, 1.0)
    radial = radial * radial * (3.0 - 2.0 * radial)

    atlas = np.zeros((atlas_size, atlas_size, 4), dtype=np.float32)
    tmp_dir = tempfile.mkdtemp(prefix="vfx_fb_")
    f_start = max(1, int(dur * t_start))
    f_end = max(f_start + 1, min(dur, int(dur * t_end)))

    for idx in range(grid * grid):
        frac = idx / float(grid * grid - 1)
        frame = int(round(f_start + (f_end - f_start) * frac))
        scene.frame_set(frame)
        tmp_png = os.path.join(tmp_dir, f"f_{idx:02d}.png")
        scene.render.filepath = tmp_png
        bpy.ops.render.render(write_still=True)

        img = bpy.data.images.load(tmp_png, check_existing=False)
        px = np.empty(cell * cell * 4, dtype=np.float32)
        img.pixels.foreach_get(px)
        bpy.data.images.remove(img)
        os.remove(tmp_png)

        arr = px.reshape((cell, cell, 4))
        rgb = np.clip(arr[:, :, :3], 0.0, 1.0)
        # Luminance-keyed alpha: dark studio backgrounds become transparent, bright VFX stay opaque!
        luma = 0.2126 * rgb[:, :, 0] + 0.7152 * rgb[:, :, 1] + 0.0722 * rgb[:, :, 2]
        sat = np.max(rgb, axis=2) - np.min(rgb, axis=2)
        strength = np.maximum(luma, sat * 0.9)
        alpha = np.clip((strength - luma_floor) / max(1.0 - luma_floor, 0.05), 0.0, 1.0)
        alpha = (alpha ** gamma) * radial
        # Boost colour saturation slightly so VFX stay vivid after alpha blending.
        rgb_boost = np.clip((rgb - luma_floor * 0.65) / max(1.0 - luma_floor * 0.65, 0.1), 0.0, 1.0)

        row = idx // grid
        col = idx % grid
        # Blender image pixels are bottom-to-top; place row 0 at top of PNG so UV.y=0..0.25 is row 0!
        y0 = (grid - 1 - row) * cell
        x0 = col * cell
        atlas[y0:y0 + cell, x0:x0 + cell, :3] = rgb_boost
        atlas[y0:y0 + cell, x0:x0 + cell, 3] = alpha

    os.rmdir(tmp_dir)
    out_img = bpy.data.images.new("FlipbookAtlas", width=atlas_size, height=atlas_size, alpha=True)
    out_img.pixels.foreach_set(atlas.ravel())
    out_img.filepath_raw = dst
    out_img.file_format = "PNG"
    out_img.save()
    print(f"Saved 4x4 flipbook: {dst} ({os.path.getsize(dst)} bytes) from {src} frames {f_start}..{f_end}/{dur}")


if __name__ == "__main__":
    main()
