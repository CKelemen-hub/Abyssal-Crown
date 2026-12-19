"""Generate painterly dark-fantasy 1024x1024 textures for the Hollow Abyss
(Sunken Obsidian Sanctum, 2-Lane Corridor, Sunken Archive, Spectral Cathedral)
matching the Hades-style painterly look of R-7 Stitch concepts.

Run via Blender's Python:
  blender --background --factory-startup --python art/environment/hollow_abyss/gen_textures.py
"""
import os
import math
import numpy as np
import bpy

OUT_DIR = r"C:\Users\Raiki\Projects\ShadowStorm\assets\environment\hollow_abyss\textures"
os.makedirs(OUT_DIR, exist_ok=True)


def save_png(arr_rgb: np.ndarray, filename: str) -> None:
    """Save HxWx3 float32 [0..1] array as PNG via bpy.data.images."""
    h, w, _ = arr_rgb.shape
    rgba = np.ones((h, w, 4), dtype=np.float32)
    rgba[:, :, :3] = np.clip(arr_rgb, 0.0, 1.0)
    # Blender images are bottom-to-top
    flat = np.flipud(rgba).ravel()
    img = bpy.data.images.new(filename, width=w, height=h, alpha=False)
    img.pixels.foreach_set(flat)
    img.filepath_raw = os.path.join(OUT_DIR, filename)
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)
    print(f"Saved {filename} ({w}x{h})")


def tileable_noise(h: int, w: int, freq: int, seed: int) -> np.ndarray:
    """Smooth tileable 2D value noise in [0..1]."""
    rng = np.random.default_rng(seed)
    grid = rng.random((freq, freq), dtype=np.float32)
    ys = np.linspace(0, freq, h, endpoint=False, dtype=np.float32)
    xs = np.linspace(0, freq, w, endpoint=False, dtype=np.float32)
    yi = np.floor(ys).astype(np.int32) % freq
    xi = np.floor(xs).astype(np.int32) % freq
    yf = ys - np.floor(ys)
    xf = xs - np.floor(xs)
    # Quintic smoothstep
    u = xf * xf * (3.0 - 2.0 * xf)
    v = yf * yf * (3.0 - 2.0 * yf)
    yi1 = (yi + 1) % freq
    xi1 = (xi + 1) % freq
    c00 = grid[np.ix_(yi, xi)]
    c10 = grid[np.ix_(yi, xi1)]
    c01 = grid[np.ix_(yi1, xi)]
    c11 = grid[np.ix_(yi1, xi1)]
    top = c00 * (1.0 - u[None, :]) + c10 * u[None, :]
    bot = c01 * (1.0 - u[None, :]) + c11 * u[None, :]
    return top * (1.0 - v[:, None]) + bot * v[:, None]


def fbm(h: int, w: int, freqs, weights, seed: int) -> np.ndarray:
    out = np.zeros((h, w), dtype=np.float32)
    tot = sum(weights)
    for idx, (f, wt) in enumerate(zip(freqs, weights)):
        out += tileable_noise(h, w, f, seed + idx * 31) * wt
    return out / tot


def voronoi_stones(h: int, w: int, cells_x: int, cells_y: int, seed: int, jitter: float = 0.32):
    """Tileable irregular flagstone cells: returns (edge_dist, cell_id_norm, bevel_grad_y)."""
    rng = np.random.default_rng(seed)
    pts_x = (np.arange(cells_x)[None, :] + 0.5 + rng.uniform(-jitter, jitter, (cells_y, cells_x))) / cells_x
    pts_y = (np.arange(cells_y)[:, None] + 0.5 + rng.uniform(-jitter, jitter, (cells_y, cells_x))) / cells_y

    y = np.linspace(0.0, 1.0, h, endpoint=False, dtype=np.float32)[:, None]
    x = np.linspace(0.0, 1.0, w, endpoint=False, dtype=np.float32)[None, :]

    d1 = np.full((h, w), 99.0, dtype=np.float32)
    d2 = np.full((h, w), 99.0, dtype=np.float32)
    best_id = np.zeros((h, w), dtype=np.float32)
    best_dy = np.zeros((h, w), dtype=np.float32)

    cell_vals = rng.random((cells_y, cells_x), dtype=np.float32)
    for cy in range(cells_y):
        for cx in range(cells_x):
            dx = x - pts_x[cy, cx]
            dx -= np.round(dx)
            dy = y - pts_y[cy, cx]
            dy -= np.round(dy)
            # Slightly brick-like aspect
            dist = np.sqrt((dx * cells_x) ** 2 + (dy * cells_y) ** 2)
            closer = dist < d1
            d2 = np.where(closer, d1, np.minimum(d2, dist))
            d1 = np.where(closer, dist, d1)
            best_id = np.where(closer, cell_vals[cy, cx], best_id)
            best_dy = np.where(closer, dy * cells_y, best_dy)

    edge = d2 - d1
    return edge, best_id, best_dy


def gen_flagstone() -> None:
    S = 1024
    edge, cid, dy = voronoi_stones(S, S, 6, 6, seed=101, jitter=0.34)
    n_warp = fbm(S, S, [8, 16, 32], [0.5, 0.35, 0.15], seed=202)
    edge_w = edge + (n_warp - 0.5) * 0.09

    # Crisp ink-black mortar crevices + painterly bevels
    mortar = np.clip((0.085 - edge_w) / 0.045, 0.0, 1.0)
    bevel_hi = np.clip((0.18 - edge_w) / 0.10, 0.0, 1.0) * (1.0 - mortar) * np.clip(-dy * 1.4 + 0.5, 0.0, 1.0)
    bevel_lo = np.clip((0.18 - edge_w) / 0.10, 0.0, 1.0) * (1.0 - mortar) * np.clip(dy * 1.4 + 0.5, 0.0, 1.0)

    brush = fbm(S, S, [6, 14, 28, 64], [0.35, 0.3, 0.2, 0.15], seed=303)
    cracks = np.abs(fbm(S, S, [10, 22, 48], [0.45, 0.35, 0.2], seed=404) - 0.5)
    crack_line = np.clip((0.024 - cracks) / 0.015, 0.0, 1.0) * (1.0 - mortar) * 0.65

    # Base cool obsidian-teal dungeon stone palette (from stitch_sanctum / stitch_2_lanes)
    col_a = np.array([0.16, 0.22, 0.23], dtype=np.float32)
    col_b = np.array([0.23, 0.30, 0.30], dtype=np.float32)
    stone = col_a[None, None, :] * (1.0 - cid[:, :, None]) + col_b[None, None, :] * cid[:, :, None]
    stone *= (0.78 + 0.36 * brush[:, :, None])
    # Top-edge painterly teal highlight, bottom-edge dark shadow
    stone += bevel_hi[:, :, None] * np.array([0.11, 0.17, 0.16], dtype=np.float32)
    stone -= bevel_lo[:, :, None] * np.array([0.07, 0.09, 0.09], dtype=np.float32)

    # Moss creeping out of mortar joints
    moss_n = fbm(S, S, [4, 10, 24], [0.5, 0.3, 0.2], seed=505)
    moss_mask = np.clip((moss_n - 0.42) * 2.4, 0.0, 1.0) * np.clip((0.24 - edge_w) / 0.18, 0.0, 1.0)
    moss_col = np.array([0.13, 0.27, 0.20], dtype=np.float32) * (0.75 + 0.45 * brush[:, :, None])
    stone = stone * (1.0 - moss_mask[:, :, None] * 0.78) + moss_col * (moss_mask[:, :, None] * 0.78)

    # Ink crevices & fine stone cracks
    ink = np.array([0.025, 0.038, 0.042], dtype=np.float32)
    dark_mask = np.clip(mortar + crack_line, 0.0, 1.0)
    out = stone * (1.0 - dark_mask[:, :, None]) + ink[None, None, :] * dark_mask[:, :, None]
    save_png(out, "abyss_flagstone_albedo.png")


def gen_moss_ground() -> None:
    S = 1024
    n1 = fbm(S, S, [4, 8, 16, 40], [0.4, 0.3, 0.2, 0.1], seed=601)
    n2 = fbm(S, S, [6, 18, 48], [0.45, 0.35, 0.2], seed=602)
    edge, cid, _ = voronoi_stones(S, S, 8, 8, seed=603, jitter=0.4)

    soil = np.array([0.08, 0.12, 0.11], dtype=np.float32)
    moss_dark = np.array([0.10, 0.21, 0.16], dtype=np.float32)
    moss_bright = np.array([0.18, 0.31, 0.22], dtype=np.float32)
    t1 = np.clip((n1 - 0.25) / 0.55, 0.0, 1.0)[:, :, None]
    t2 = np.clip((n2 - 0.48) / 0.35, 0.0, 1.0)[:, :, None]
    col = soil * (1.0 - t1) + moss_dark * t1
    col = col * (1.0 - t2 * 0.7) + moss_bright * (t2 * 0.7)

    # Embedded weathered stone chips
    pebble = (cid > 0.78).astype(np.float32) * np.clip((edge - 0.08) / 0.06, 0.0, 1.0)
    pebble_col = np.array([0.20, 0.26, 0.26], dtype=np.float32) * (0.8 + 0.3 * n2[:, :, None])
    col = col * (1.0 - pebble[:, :, None] * 0.85) + pebble_col * (pebble[:, :, None] * 0.85)
    save_png(col, "abyss_moss_ground_albedo.png")


def gen_wall_masonry() -> None:
    S = 1024
    y = np.linspace(0.0, 1.0, S, endpoint=False, dtype=np.float32)[:, None]
    x = np.linspace(0.0, 1.0, S, endpoint=False, dtype=np.float32)[None, :]
    rows = 8
    cols = 4
    row_i = np.floor(y * rows).astype(np.int32)
    x_off = (x * cols + (row_i % 2) * 0.5) % cols
    col_i = np.floor(x_off).astype(np.int32)
    fy = (y * rows) % 1.0
    fx = x_off % 1.0

    rng = np.random.default_rng(701)
    tone = rng.random((rows, cols), dtype=np.float32)[row_i, col_i]
    brush = fbm(S, S, [6, 16, 40], [0.45, 0.35, 0.2], seed=702)
    warp = (brush - 0.5) * 0.035

    h_seam = np.minimum(fy + warp, 1.0 - (fy + warp))
    v_seam = np.minimum(fx + warp, 1.0 - (fx + warp))
    mortar = np.clip((0.055 - np.minimum(h_seam, v_seam * 0.6)) / 0.025, 0.0, 1.0)
    top_hi = np.clip((0.16 - fy) / 0.12, 0.0, 1.0) * (1.0 - mortar)

    c_dark = np.array([0.13, 0.18, 0.20], dtype=np.float32)
    c_light = np.array([0.22, 0.29, 0.31], dtype=np.float32)
    stone = c_dark * (1.0 - tone[:, :, None]) + c_light * tone[:, :, None]
    stone *= (0.78 + 0.35 * brush[:, :, None])
    stone += top_hi[:, :, None] * np.array([0.09, 0.14, 0.14], dtype=np.float32)

    # Vertical moss streaks from top
    moss = np.clip((fbm(S, S, [4, 12, 28], [0.5, 0.3, 0.2], seed=703) - 0.48) * 2.5, 0.0, 1.0)
    stone = stone * (1.0 - moss[:, :, None] * 0.55) + np.array([0.12, 0.25, 0.19], dtype=np.float32) * (moss[:, :, None] * 0.55)

    ink = np.array([0.025, 0.035, 0.04], dtype=np.float32)
    out = stone * (1.0 - mortar[:, :, None]) + ink * mortar[:, :, None]
    save_png(out, "abyss_wall_masonry_albedo.png")


def gen_bookshelf() -> None:
    S = 1024
    y = np.linspace(0.0, 1.0, S, endpoint=False, dtype=np.float32)[:, None]
    x = np.linspace(0.0, 1.0, S, endpoint=False, dtype=np.float32)[None, :]
    grain = fbm(S, S, [8, 24, 64], [0.4, 0.35, 0.25], seed=801)
    wood = np.array([0.12, 0.09, 0.075], dtype=np.float32) * (0.75 + 0.45 * grain[:, :, None])
    out = wood.copy()

    # 5 horizontal shelves packed with dark-fantasy tomes
    rng = np.random.default_rng(802)
    palette = [
        np.array([0.24, 0.13, 0.11], dtype=np.float32),
        np.array([0.13, 0.22, 0.24], dtype=np.float32),
        np.array([0.20, 0.14, 0.26], dtype=np.float32),
        np.array([0.26, 0.21, 0.14], dtype=np.float32),
        np.array([0.14, 0.18, 0.15], dtype=np.float32),
    ]
    shelf_h = S // 5
    for s in range(5):
        y0 = s * shelf_h + 18
        y1 = (s + 1) * shelf_h - 14
        # Dark recess behind books
        out[y0:y1, 16:S - 16] *= 0.35
        bx = 22
        while bx < S - 42:
            bw = int(rng.integers(24, 48))
            bh = int(rng.integers(int((y1 - y0) * 0.62), int((y1 - y0) * 0.94)))
            col = palette[int(rng.integers(0, len(palette)))] * rng.uniform(0.75, 1.2)
            by0 = y1 - bh
            out[by0:y1, bx:bx + bw - 3] = col * (0.8 + 0.3 * grain[by0:y1, bx:bx + bw - 3, None])
            # Ink spine border + gold/teal band
            out[by0:by0 + 4, bx:bx + bw - 3] = np.array([0.03, 0.03, 0.04], dtype=np.float32)
            band_y = by0 + int(bh * 0.22)
            band_col = np.array([0.24, 0.82, 0.78], dtype=np.float32) if rng.random() < 0.22 else np.array([0.55, 0.44, 0.24], dtype=np.float32)
            out[band_y:band_y + 6, bx + 2:bx + bw - 5] = band_col
            bx += bw
    save_png(out, "abyss_bookshelf_albedo.png")


def gen_root_bark() -> None:
    S = 512
    # Stretched vertical grain for gnarled dead roots
    n_long = fbm(S, S, [4, 10, 24], [0.5, 0.3, 0.2], seed=901)
    y = np.linspace(0.0, 1.0, S, endpoint=False, dtype=np.float32)[:, None]
    x = np.linspace(0.0, 1.0, S, endpoint=False, dtype=np.float32)[None, :]
    ridges = np.sin((x * 14.0 + n_long * 2.2) * math.tau) * 0.5 + 0.5
    bark_dark = np.array([0.07, 0.06, 0.055], dtype=np.float32)
    bark_hi = np.array([0.19, 0.17, 0.14], dtype=np.float32)
    out = bark_dark * (1.0 - ridges[:, :, None]) + bark_hi * ridges[:, :, None]
    out *= (0.78 + 0.38 * n_long[:, :, None])
    save_png(out, "abyss_root_bark_albedo.png")


if __name__ == "__main__":
    gen_flagstone()
    gen_moss_ground()
    gen_wall_masonry()
    gen_bookshelf()
    gen_root_bark()
    print("ALL HOLLOW ABYSS TEXTURES GENERATED.")
