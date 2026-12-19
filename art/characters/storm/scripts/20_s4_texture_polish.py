"""Stage 4 texture polish: remove rectangular UV-border stripes from Smart-UV atlas tiles
for 100% seamless painterly surfaces on both Storm and Seren, and tune Seren's hair
to silver-white with soft cyan-tinted tips.

Run standalone:
  blender --background --factory-startup --python art/characters/storm/scripts/20_s4_texture_polish.py
"""

import bpy
import math
import pathlib
import numpy as np

ROOT = pathlib.Path(__file__).resolve().parents[4]
TEX_DIR = ROOT / "art" / "characters" / "storm" / "textures"


def save_rgba_png(arr, path):
    h, w = arr.shape[:2]
    img = bpy.data.images.new(path.name, width=w, height=h, alpha=True)
    img.pixels[:] = np.clip(arr[::-1], 0.0, 1.0).astype(np.float32).ravel()
    img.filepath_raw = str(path)
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)
    print("POLISHED TEXTURE", path, "%dx%d" % (w, h))


def fbm_noise(h, w, seed=42, scale=7.0):
    rng = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    u = xx / max(w, 1) * scale
    v = yy / max(h, 1) * scale
    out = np.zeros((h, w), dtype=np.float32)
    amp, freq = 0.55, 1.0
    for _ in range(4):
        ph1, ph2 = rng.uniform(0, 2 * math.pi, 2)
        ang = rng.uniform(0, math.pi)
        uu = u * math.cos(ang) + v * math.sin(ang)
        vv = -u * math.sin(ang) + v * math.cos(ang)
        out += amp * np.sin(uu * freq * 2.1 + ph1) * np.cos(vv * freq * 1.7 + ph2)
        amp *= 0.5
        freq *= 2.05
    return np.clip(out, -1.0, 1.0)


def paint_tile(base_rgb, accent_rgb, h, w, seed=1, stripes=0.0, noise_amp=0.07):
    n = fbm_noise(h, w, seed=seed, scale=7.0)
    yy = np.linspace(0.0, 1.0, h, dtype=np.float32)[:, None]
    xx = np.linspace(0.0, 1.0, w, dtype=np.float32)[None, :]
    grad = 0.88 + 0.20 * yy + noise_amp * n
    base = np.array(base_rgb, dtype=np.float32)
    acc = np.array(accent_rgb, dtype=np.float32)
    mix_t = np.clip(0.35 * yy + 0.25 * n + 0.25, 0.0, 1.0)
    if stripes > 0.0:
        s = 0.5 + 0.5 * np.sin((xx * stripes + 0.15 * n) * 2.0 * math.pi)
        mix_t = np.clip(mix_t * 0.65 + s * 0.35, 0.0, 1.0)
    rgb = base[None, None, :] * (1.0 - mix_t[..., None]) + acc[None, None, :] * mix_t[..., None]
    rgb *= grad[..., None]
    rgba = np.ones((h, w, 4), dtype=np.float32)
    rgba[..., :3] = np.clip(rgb, 0.0, 1.0)
    return rgba


def main():
    # 1. Seamless storm_outfit_col.png (2048x2048, 4x4 atlas)
    atlas = np.ones((2048, 2048, 4), dtype=np.float32)
    tiles = {
        (0, 0): ((0.12, 0.28, 0.72), (0.24, 0.50, 0.92), 31, 6.0),   # blindfold
        (1, 0): ((0.20, 0.16, 0.38), (0.34, 0.26, 0.58), 32, 3.0),   # gi top
        (2, 0): ((0.76, 0.60, 0.26), (0.95, 0.82, 0.46), 33, 2.0),   # gi lapel (antique gold)
        (3, 0): ((0.78, 0.82, 0.88), (0.96, 0.97, 1.00), 34, 12.0),  # fur collar
        (0, 1): ((0.10, 0.11, 0.16), (0.20, 0.22, 0.28), 35, 2.0),   # neck collar
        (1, 1): ((0.18, 0.22, 0.30), (0.28, 0.34, 0.44), 36, 2.0),   # back capelet
        (2, 1): ((0.86, 0.85, 0.80), (0.96, 0.95, 0.90), 37, 2.0),   # back streamer
        (3, 1): ((0.24, 0.18, 0.44), (0.38, 0.28, 0.64), 38, 5.0),   # waist sash
        (0, 2): ((0.30, 0.18, 0.52), (0.52, 0.34, 0.76), 39, 0.0),   # prayer beads
        (1, 2): ((0.86, 0.85, 0.80), (0.96, 0.95, 0.90), 40, 2.0),   # tabards
        (2, 2): ((0.14, 0.15, 0.26), (0.24, 0.24, 0.40), 41, 4.0),   # trousers
        (3, 2): ((0.16, 0.15, 0.18), (0.28, 0.26, 0.28), 42, 2.0),   # shoes
        (0, 3): ((0.14, 0.18, 0.30), (0.24, 0.30, 0.46), 43, 3.0),   # left sleeve
        (1, 3): ((0.70, 0.54, 0.22), (0.95, 0.80, 0.42), 44, 3.0),   # pauldron (antique gold)
        (2, 3): ((0.74, 0.72, 0.62), (0.95, 0.88, 0.64), 45, 3.0),   # bracer & gauntlet (silver-gold)
        (3, 3): ((0.68, 0.54, 0.26), (0.90, 0.76, 0.42), 46, 3.0),   # shin guards & chains (bronze-gold)
    }
    for (col, row), (c0, c1, sd, st) in tiles.items():
        atlas[row * 512:(row + 1) * 512, col * 512:(col + 1) * 512] = paint_tile(c0, c1, 512, 512, seed=sd, stripes=st)
    save_rgba_png(atlas, TEX_DIR / "storm_outfit_col.png")

    # 2. Seamless spirit_body_col.png (1024x1024, 3x3 atlas)
    satlas = np.ones((1024, 1024, 4), dtype=np.float32)
    splits = [0, 341, 682, 1024]
    stiles = {
        (0, 0): ((0.88, 0.78, 0.74), (0.96, 0.88, 0.85), 71, 0.0),   # luminous pale skin
        (1, 0): ((0.14, 0.16, 0.28), (0.24, 0.28, 0.44), 72, 3.0),   # halter bodice
        (2, 0): ((0.15, 0.17, 0.26), (0.26, 0.30, 0.42), 73, 4.0),   # bracers
        (0, 1): ((0.14, 0.16, 0.28), (0.24, 0.26, 0.40), 74, 5.0),   # skirt & coat-tails
        (1, 1): ((0.76, 0.60, 0.24), (0.96, 0.82, 0.44), 75, 2.0),   # gold ear ornament
        (2, 1): ((0.14, 0.16, 0.24), (0.24, 0.28, 0.38), 76, 2.0),   # hair tie & lashes
        (0, 2): ((0.86, 0.90, 0.97), (0.98, 0.99, 1.00), 77, 8.0),   # fox ears
        (1, 2): ((0.88, 0.78, 0.74), (0.96, 0.88, 0.85), 78, 0.0),   # hands
        (2, 2): ((0.88, 0.78, 0.74), (0.96, 0.88, 0.85), 79, 0.0),   # head skin
    }
    for (col, row), (c0, c1, sd, st) in stiles.items():
        y0, y1 = splits[row], splits[row + 1]
        x0, x1 = splits[col], splits[col + 1]
        satlas[y0:y1, x0:x1] = paint_tile(c0, c1, y1 - y0, x1 - x0, seed=sd, stripes=st)
    save_rgba_png(satlas, TEX_DIR / "spirit_body_col.png")

    # 3. Silver-white Seren hair with gentle cyan-tinted sheen
    h, w = 512, 512
    n = fbm_noise(h, w, seed=81, scale=9.0)
    yy = np.linspace(0.0, 1.0, h, dtype=np.float32)[:, None]
    xx = np.linspace(0.0, 1.0, w, dtype=np.float32)[None, :]
    strand = 0.5 + 0.5 * np.sin((xx * 18.0 + 0.2 * n) * 2.0 * math.pi)
    top_c = np.array([0.88, 0.91, 0.97], dtype=np.float32)
    tip_c = np.array([0.70, 0.94, 0.99], dtype=np.float32)
    t = np.clip(yy * 0.55 + 0.15 * strand + 0.08 * n, 0.0, 1.0)
    hair = np.ones((h, w, 4), dtype=np.float32)
    hair[..., :3] = top_c[None, None, :] * (1.0 - t[..., None]) + tip_c[None, None, :] * t[..., None]
    save_rgba_png(hair, TEX_DIR / "spirit_hair_col.png")


main()
