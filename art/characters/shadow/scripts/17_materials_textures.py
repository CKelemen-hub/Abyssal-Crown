"""Shadow Stage 4, step 17: painterly dark-fantasy anime textures, materials &
separate emissive slots for Shadow (Vesper Kael).

Run on the latest version:
  blender --background art/characters/shadow/blender/shadow_v029.blend \
      --python art/characters/shadow/scripts/17_materials_textures.py

Saves textures to art/characters/shadow/textures/ and saves shadow_v030.blend.

Design references:
- art/characters/shadow/reference/stitch_shadow_turnaround.jpg (DEC-0005)
- art/characters/shadow/reference/stitch_dagger_4view.jpg & stitch_dagger_infused.jpg

Materials created:
- M_shadow_skin       : pale cool skin + painted frowning anime brows & subtle shading
- M_shadow_lash       : crisp ink-black lashes (#090B10)
- M_shadow_hair       : deep dark-black hair with cool blue-slate sheen
- M_shadow_eye_R      : separate emissive glowing crimson red right eye (#E11D48)
- M_shadow_eye_L      : separate emissive glowing pale violet left eye w/ concentric rings
- M_shadow_emblem     : separate emissive glowing violet 4-point star (#9E52FF)
- M_shadow_armour     : deep obsidian metallic armour (#0B0E15) + edge wear + subtle violet seams
- M_shadow_undersuit  : matte dark charcoal under-suit cloth (#14161F)
- M_shadow_collar     : dark folded cloth + Blood Crimson piping (#E11D48)
- M_shadow_coat       : obsidian-slate outer cloth + deep violet/teal inner lining
- M_shadow_weapons    : obsidian blades + wrapped grip + glowing violet edge/rune accents
"""

import bpy
import math
import sys
import pathlib
import numpy as np

HERE = pathlib.Path(__file__).resolve()
ROOT = HERE.parents[4]
sys.path.insert(0, str(ROOT / "art" / "scripts"))
import blend_io as io  # noqa: E402

CID = "shadow"
TEX_DIR = ROOT / "art" / "characters" / CID / "textures"
TEX_DIR.mkdir(parents=True, exist_ok=True)


# ------------------------------------------------------------------ image helpers

def hex_rgb(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], dtype=np.float32)


def smoothstep(e0, e1, x):
    t = np.clip((x - e0) / np.maximum(e1 - e0, 1e-6), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def value_noise(w, h, scale_x, scale_y, seed=0):
    """Smooth tileable painterly noise in [0, 1]."""
    rng = np.random.default_rng(seed)
    gw, gh = max(2, int(scale_x)), max(2, int(scale_y))
    grid = rng.random((gh, gw), dtype=np.float32)
    ys = np.linspace(0, gh, h, endpoint=False)
    xs = np.linspace(0, gw, w, endpoint=False)
    y0 = np.floor(ys).astype(int) % gh
    x0 = np.floor(xs).astype(int) % gw
    y1 = (y0 + 1) % gh
    x1 = (x0 + 1) % gw
    fy = (ys - np.floor(ys)).astype(np.float32)
    fx = (xs - np.floor(xs)).astype(np.float32)
    fy = fy * fy * (3.0 - 2.0 * fy)
    fx = fx * fx * (3.0 - 2.0 * fx)
    v00 = grid[np.ix_(y0, x0)]
    v10 = grid[np.ix_(y0, x1)]
    v01 = grid[np.ix_(y1, x0)]
    v11 = grid[np.ix_(y1, x1)]
    top = v00 * (1.0 - fx[None, :]) + v10 * fx[None, :]
    bot = v01 * (1.0 - fx[None, :]) + v11 * fx[None, :]
    return top * (1.0 - fy[:, None]) + bot * fy[:, None]


def fbm(w, h, sx, sy, seed=0):
    n = (0.55 * value_noise(w, h, sx, sy, seed)
         + 0.30 * value_noise(w, h, sx * 2, sy * 2, seed + 17)
         + 0.15 * value_noise(w, h, sx * 4, sy * 4, seed + 53))
    return n


def save_png(arr_rgb, filename, colorspace="sRGB"):
    """Save (H, W, 3) float32 [0..1] array (row 0 = v=0 bottom) to PNG and load into Blender."""
    h, w, _ = arr_rgb.shape
    path = TEX_DIR / filename
    rgba = np.ones((h, w, 4), dtype=np.float32)
    rgba[..., :3] = np.clip(arr_rgb, 0.0, 1.0)
    old = bpy.data.images.get(filename)
    if old:
        bpy.data.images.remove(old)
    img = bpy.data.images.new(filename, width=w, height=h, alpha=False)
    img.pixels.foreach_set(rgba.ravel())
    img.filepath_raw = str(path)
    img.file_format = "PNG"
    img.save()
    img.reload()
    img.colorspace_settings.name = colorspace
    print(f"TEX {filename:28s} {w}x{h} -> {path.name}")
    return img


# ------------------------------------------------------------------ texture generators

def gen_skin_texture():
    """1024x1024 pale cool anime skin with sharp frowning brows, subtle eye/nose/lip shading."""
    w, h = 1024, 1024
    u = np.linspace(0.0, 1.0, w, dtype=np.float32)[None, :]
    v = np.linspace(0.0, 1.0, h, dtype=np.float32)[:, None]

    base = hex_rgb("#D8BEB5")
    shadow = hex_rgb("#A98A92")
    blush = hex_rgb("#C49698")
    brow_col = hex_rgb("#0D0F16")
    lip_col = hex_rgb("#9E6E74")

    noise = fbm(w, h, 14, 14, seed=11)
    img = np.ones((h, w, 3), dtype=np.float32) * base[None, None, :]
    # Subtle painterly brush variation
    img += (noise[..., None] - 0.5) * 0.035

    # Cool cheek/jaw/neck ambient shading
    jaw_sh = smoothstep(0.32, 0.05, v) * 0.30
    side_sh = smoothstep(0.10, 0.24, np.abs(u - 0.5)) * 0.22
    img = img * (1.0 - jaw_sh[..., None]) + shadow[None, None, :] * jaw_sh[..., None]
    img = img * (1.0 - side_sh[..., None]) + shadow[None, None, :] * side_sh[..., None]

    # Subtle eye-socket shadow around both eyes (u ~ 0.5 +- 0.066, v ~ 0.515)
    for sgn in (-1.0, 1.0):
        eu = 0.5 + sgn * 0.066
        ev = 0.518
        d_eye = np.sqrt(((u - eu) / 0.052) ** 2 + ((v - ev) / 0.048) ** 2)
        sock = (1.0 - smoothstep(0.45, 1.25, d_eye)) * 0.26
        img = img * (1.0 - sock[..., None]) + shadow[None, None, :] * sock[..., None]

    # Sharp frowning anime eyebrows (sloping down toward nose bridge)
    for sgn in (-1.0, 1.0):
        du = (u - 0.5) * sgn  # positive going outward from nose
        in_u = (du >= 0.020) & (du <= 0.102)
        t = np.clip((du - 0.020) / 0.082, 0.0, 1.0)
        # Frowning brow curve: low inner corner (0.558), rising to outer arch (0.602)
        v_center = 0.558 + 0.044 * (t ** 0.85) - 0.008 * (t ** 3.0)
        half_th = 0.011 * (1.0 - 0.55 * (t ** 1.6)) * smoothstep(0.0, 0.12, t)
        dist_v = np.abs(v - v_center)
        brow_mask = np.where(in_u, 1.0 - smoothstep(half_th * 0.45, half_th, dist_v), 0.0)
        img = img * (1.0 - brow_mask[..., None]) + brow_col[None, None, :] * brow_mask[..., None]

    # Subtle nose bridge highlight & underside nose shadow (u=0.5, v~0.305)
    d_nose = np.sqrt(((u - 0.5) / 0.018) ** 2 + ((v - 0.302) / 0.024) ** 2)
    nose_sh = (1.0 - smoothstep(0.3, 1.1, d_nose)) * 0.25
    img = img * (1.0 - nose_sh[..., None]) + shadow[None, None, :] * nose_sh[..., None]

    # Subtle flat anime mouth line (u=0.5 +- 0.028, v~0.182)
    d_mouth = np.sqrt(((u - 0.5) / 0.028) ** 2 + ((v - 0.182) / 0.006) ** 2)
    m_mask = (1.0 - smoothstep(0.35, 1.0, d_mouth)) * 0.55
    img = img * (1.0 - m_mask[..., None]) + lip_col[None, None, :] * m_mask[..., None]

    # Subtle under-lip chin dimple shadow
    d_chin = np.sqrt(((u - 0.5) / 0.020) ** 2 + ((v - 0.145) / 0.015) ** 2)
    c_sh = (1.0 - smoothstep(0.2, 1.0, d_chin)) * 0.18
    img = img * (1.0 - c_sh[..., None]) + blush[None, None, :] * c_sh[..., None]

    return save_png(img, "shadow_skin_albedo.png")


def gen_hair_texture():
    """512x512 dark-black anime hair with painterly strand grain & subtle blue-slate sheen."""
    w, h = 512, 512
    v = np.linspace(0.0, 1.0, h, dtype=np.float32)[:, None]
    strands = fbm(w, h, 36, 4, seed=23)
    fine = value_noise(w, h, 96, 8, seed=29)

    root_col = hex_rgb("#090B11")
    mid_col = hex_rgb("#11141F")
    sheen_col = hex_rgb("#2A3048")

    grad = smoothstep(0.0, 0.85, v)
    img = root_col[None, None, :] * (1.0 - grad[..., None]) + mid_col[None, None, :] * grad[..., None]
    # Vertical painterly strand highlights
    hl = np.clip((strands * 0.7 + fine * 0.3 - 0.45) * 1.6, 0.0, 1.0) * (0.35 + 0.65 * np.sin(math.pi * v))
    img = img * (1.0 - hl[..., None] * 0.45) + sheen_col[None, None, :] * (hl[..., None] * 0.45)
    return save_png(img, "shadow_hair_albedo.png")


def gen_eye_right_textures():
    """512x512 RIGHT eye: glowing crimson red iris (#E11D48 / #FF2A55) + emissive map."""
    w, h = 512, 512
    u = np.linspace(0.0, 1.0, w, dtype=np.float32)[None, :]
    v = np.linspace(0.0, 1.0, h, dtype=np.float32)[:, None]
    dx = u - 0.5
    dy = v - 0.5
    r = np.sqrt(dx * dx + dy * dy)
    ang = np.arctan2(dy, dx)

    sclera = hex_rgb("#D6D9E6")
    sclera_top = hex_rgb("#9DA2B8")
    limbal = hex_rgb("#1A050D")
    iris_dark = hex_rgb("#9E0B2D")
    iris_mid = hex_rgb("#E11D48")
    iris_glow = hex_rgb("#FF4569")
    pupil_col = hex_rgb("#0A0307")

    # Sclera with top eyelid shadow
    top_sh = smoothstep(0.42, 0.72, v)
    alb = sclera[None, None, :] * (1.0 - 0.32 * top_sh[..., None]) + sclera_top[None, None, :] * (0.32 * top_sh[..., None])
    emi = np.zeros((h, w, 3), dtype=np.float32)

    # Iris radial rays
    rays = 0.5 + 0.5 * np.sin(ang * 24.0 + 0.6 * np.sin(ang * 7.0))
    iris_mask = 1.0 - smoothstep(0.285, 0.315, r)
    limbal_ring = smoothstep(0.240, 0.285, r) * iris_mask
    lower_glow = np.clip((0.52 - v) * 2.8, 0.0, 1.0) * (1.0 - smoothstep(0.12, 0.27, r))

    iris_c = (iris_mid[None, None, :] * (0.75 + 0.25 * rays[..., None])
              + iris_glow[None, None, :] * (0.55 * lower_glow[..., None]))
    iris_c = iris_c * (1.0 - 0.65 * limbal_ring[..., None]) + limbal[None, None, :] * (0.65 * limbal_ring[..., None])
    # Top shadow across upper iris
    iris_c = iris_c * (1.0 - 0.35 * smoothstep(0.50, 0.72, v)[..., None]) + iris_dark[None, None, :] * (0.35 * smoothstep(0.50, 0.72, v)[..., None])

    alb = alb * (1.0 - iris_mask[..., None]) + iris_c * iris_mask[..., None]
    emi = iris_c * (iris_mask * (1.0 - 0.7 * limbal_ring))[..., None]

    # Pupil
    pupil_mask = 1.0 - smoothstep(0.088, 0.105, r)
    alb = alb * (1.0 - pupil_mask[..., None]) + pupil_col[None, None, :] * pupil_mask[..., None]
    emi = emi * (1.0 - pupil_mask[..., None])

    # Crisp anime white specular catchlight
    d_hl = np.sqrt((u - 0.42) ** 2 + (v - 0.58) ** 2)
    hl = 1.0 - smoothstep(0.028, 0.042, d_hl)
    alb = np.clip(alb + hl[..., None] * 0.95, 0.0, 1.0)
    emi = np.clip(emi + hl[..., None] * 0.85, 0.0, 1.0)

    return save_png(alb, "shadow_eye_R_albedo.png"), save_png(emi, "shadow_eye_R_emissive.png")


def gen_eye_left_textures():
    """512x512 LEFT eye: glowing pale violet with crisp concentric rings (DEC-0005)."""
    w, h = 512, 512
    u = np.linspace(0.0, 1.0, w, dtype=np.float32)[None, :]
    v = np.linspace(0.0, 1.0, h, dtype=np.float32)[:, None]
    dx = u - 0.5
    dy = v - 0.5
    r = np.sqrt(dx * dx + dy * dy)

    sclera = hex_rgb("#D0D4E2")
    sclera_top = hex_rgb("#8D93AB")
    violet_pale = hex_rgb("#AE85FF")
    violet_mid = hex_rgb("#7C3AED")
    ring_dark = hex_rgb("#1A0930")

    top_sh = smoothstep(0.42, 0.72, v)
    alb = sclera[None, None, :] * (1.0 - 0.30 * top_sh[..., None]) + sclera_top[None, None, :] * (0.30 * top_sh[..., None])

    iris_mask = 1.0 - smoothstep(0.295, 0.325, r)
    rad_grad = smoothstep(0.05, 0.30, r)
    iris_c = violet_pale[None, None, :] * (1.0 - 0.55 * rad_grad[..., None]) + violet_mid[None, None, :] * (0.55 * rad_grad[..., None])

    # Concentric dark-violet rings at r = 0.105, 0.195, 0.285 + tiny central pupil dot
    rings = np.zeros((h, w), dtype=np.float32)
    for rr, thick in ((0.105, 0.013), (0.195, 0.013), (0.285, 0.016)):
        rings = np.maximum(rings, 1.0 - smoothstep(thick * 0.45, thick, np.abs(r - rr)))
    center_dot = 1.0 - smoothstep(0.032, 0.046, r)
    rings = np.maximum(rings, center_dot) * iris_mask

    iris_c = iris_c * (1.0 - 0.88 * rings[..., None]) + ring_dark[None, None, :] * (0.88 * rings[..., None])
    alb = alb * (1.0 - iris_mask[..., None]) + iris_c * iris_mask[..., None]
    emi = iris_c * (iris_mask * (1.0 - 0.75 * rings))[..., None]

    # Crisp anime white specular catchlight
    d_hl = np.sqrt((u - 0.43) ** 2 + (v - 0.58) ** 2)
    hl = 1.0 - smoothstep(0.025, 0.038, d_hl)
    alb = np.clip(alb + hl[..., None] * 0.90, 0.0, 1.0)
    emi = np.clip(emi + hl[..., None] * 0.80, 0.0, 1.0)

    return save_png(alb, "shadow_eye_L_albedo.png"), save_png(emi, "shadow_eye_L_emissive.png")


def gen_emblem_textures():
    """512x512 glowing violet 4-point star emblem (#9E52FF with white-hot core)."""
    w, h = 512, 512
    u = np.linspace(0.0, 1.0, w, dtype=np.float32)[None, :]
    v = np.linspace(0.0, 1.0, h, dtype=np.float32)[:, None]
    dx = (u - 0.5) * 2.0
    dy = (v - 0.5) * 2.0
    r = np.sqrt(dx * dx + dy * dy)

    core = hex_rgb("#F8F0FF")
    mid = hex_rgb("#B675FF")
    outer = hex_rgb("#7C3AED")

    t1 = smoothstep(0.0, 0.36, r)
    t2 = smoothstep(0.28, 0.85, r)
    c = core[None, None, :] * (1.0 - t1[..., None]) + mid[None, None, :] * t1[..., None]
    c = c * (1.0 - t2[..., None]) + outer[None, None, :] * t2[..., None]
    return save_png(c, "shadow_emblem_albedo.png"), save_png(c, "shadow_emblem_emissive.png")


def gen_armour_textures():
    """2048x2048 painterly obsidian armour albedo + 1024x1024 subtle violet energy seam mask."""
    w, h = 2048, 2048
    n1 = fbm(w, h, 18, 18, seed=41)
    n2 = fbm(w, h, 48, 12, seed=47)  # directional brush strokes

    obs_dark = hex_rgb("#0B0E15")
    obs_mid = hex_rgb("#181A27")
    obs_hi = hex_rgb("#2E2846")

    t = np.clip(n1 * 0.6 + n2 * 0.4, 0.0, 1.0)
    alb = obs_dark[None, None, :] * (1.0 - t[..., None]) + obs_mid[None, None, :] * t[..., None]
    # Subtle painterly violet-slate metallic highlights
    hi_m = smoothstep(0.58, 0.85, t) * 0.55
    alb = alb * (1.0 - hi_m[..., None]) + obs_hi[None, None, :] * hi_m[..., None]

    # 1024x1024 subtle glowing violet seam accent (restrained so emblem & eyes lead)
    ew, eh = 1024, 1024
    vn = fbm(ew, eh, 12, 12, seed=61)
    vein = np.exp(-((vn - 0.50) / 0.011) ** 2) * 0.35
    violet = hex_rgb("#8B46FF")
    emi = violet[None, None, :] * vein[..., None]

    return save_png(alb, "shadow_armour_albedo.png"), save_png(emi, "shadow_armour_emissive.png")


def gen_collar_texture():
    """1024x1024 dark folded cloth with crisp Blood Crimson (#E11D48) piping along
    the top rim (v > 0.91) and front vertical V-slit edges (u < 0.028 or u > 0.972).
    """
    w, h = 1024, 1024
    u = np.linspace(0.0, 1.0, w, dtype=np.float32)[None, :]
    v = np.linspace(0.0, 1.0, h, dtype=np.float32)[:, None]

    cloth_dark = hex_rgb("#0E1018")
    cloth_mid = hex_rgb("#171724")
    crimson = hex_rgb("#C8163E")

    weave = fbm(w, h, 42, 42, seed=71)
    grad = smoothstep(0.0, 1.0, v)
    img = cloth_dark[None, None, :] * (1.0 - 0.5 * grad[..., None]) + cloth_mid[None, None, :] * (0.5 * grad[..., None])
    img = img + (weave[..., None] - 0.5) * 0.03

    # Crisp, slender crimson piping along front V-slit opening and subtle top rim edge
    top_pipe = smoothstep(0.968, 0.985, v) * 0.75
    slit_pipe = np.maximum(1.0 - smoothstep(0.008, 0.016, u), smoothstep(0.984, 0.992, u))
    pipe = np.clip(np.maximum(top_pipe, slit_pipe), 0.0, 1.0)
    img = img * (1.0 - pipe[..., None]) + crimson[None, None, :] * pipe[..., None]

    return save_png(img, "shadow_collar_albedo.png")


def gen_coat_texture():
    """1024x1024 split coat tails:
    u < 0.50 = outer obsidian-slate cloth with subtle tattered violet hem fade,
    u >= 0.50 = inner deep void-violet lining (#2E1A5E) with subtle teal hem sheen (#14B8A6).
    """
    w, h = 1024, 1024
    u = np.linspace(0.0, 1.0, w, dtype=np.float32)[None, :]
    v = np.linspace(0.0, 1.0, h, dtype=np.float32)[:, None]

    outer_top = hex_rgb("#131520")
    outer_hem = hex_rgb("#261B3B")
    inner_top = hex_rgb("#2A1752")
    inner_mid = hex_rgb("#432182")
    teal_sheen = hex_rgb("#14B8A6")

    drape = fbm(w, h, 28, 8, seed=83)
    hem_t = smoothstep(0.55, 0.98, v)

    outer_c = outer_top[None, None, :] * (1.0 - hem_t[..., None]) + outer_hem[None, None, :] * hem_t[..., None]
    outer_c = outer_c + (drape[..., None] - 0.5) * 0.04

    inner_c = inner_top[None, None, :] * (1.0 - hem_t[..., None]) + inner_mid[None, None, :] * hem_t[..., None]
    # Subtle teal/violet sheen along inner lower hem
    teal_m = smoothstep(0.76, 0.98, v) * 0.30 * (0.5 + 0.5 * drape)
    inner_c = inner_c * (1.0 - teal_m[..., None]) + teal_sheen[None, None, :] * teal_m[..., None]

    is_inner = (u >= 0.50).astype(np.float32)[..., None]
    img = outer_c * (1.0 - is_inner) + inner_c * is_inner
    return save_png(img, "shadow_coat_albedo.png")


def gen_weapons_textures():
    """1024x1024 obsidian blades & wrapped grips + 512x512 glowing violet edge/rune emission."""
    w, h = 1024, 1024
    u = np.linspace(0.0, 1.0, w, dtype=np.float32)[None, :]
    v = np.linspace(0.0, 1.0, h, dtype=np.float32)[:, None]

    obs = hex_rgb("#12141E")
    steel_hi = hex_rgb("#35324B")
    grip_col = hex_rgb("#1A1822")
    violet = hex_rgb("#9E52FF")
    violet_hot = hex_rgb("#E8D6FF")

    metal_n = fbm(w, h, 16, 32, seed=97)
    alb = obs[None, None, :] * (1.0 - 0.55 * metal_n[..., None]) + steel_hi[None, None, :] * (0.55 * metal_n[..., None])

    # Grip leather wrap bands for v < 0.24
    grip_mask = 1.0 - smoothstep(0.22, 0.25, v)
    bands = 0.5 + 0.5 * np.sin(v * 140.0 + u * 8.0)
    grip_c = grip_col[None, None, :] * (0.75 + 0.35 * bands[..., None])
    alb = alb * (1.0 - grip_mask[..., None]) + grip_c * grip_mask[..., None]

    # Sharp metallic edge bevel highlight along cutting edge (u > 0.78, blade v > 0.26)
    blade_mask = smoothstep(0.24, 0.28, v)
    edge_hi = smoothstep(0.76, 0.96, u) * blade_mask
    alb = alb * (1.0 - 0.55 * edge_hi[..., None]) + violet[None, None, :] * (0.55 * edge_hi[..., None])

    # 512x512 emission map: glowing violet cutting edge + glowing fuller vein (u ~ 0.55)
    ew, eh = 512, 512
    eu = np.linspace(0.0, 1.0, ew, dtype=np.float32)[None, :]
    ev = np.linspace(0.0, 1.0, eh, dtype=np.float32)[:, None]
    bm = smoothstep(0.25, 0.30, ev)
    edge_glow = smoothstep(0.80, 0.98, eu) * bm
    fuller_glow = np.exp(-((eu - 0.56) / 0.042) ** 2) * bm * (1.0 - smoothstep(0.82, 0.96, ev))
    glow = np.clip(edge_glow * 0.95 + fuller_glow * 0.80, 0.0, 1.0)
    emi = (violet[None, None, :] * glow[..., None]
           + violet_hot[None, None, :] * (np.clip(glow - 0.55, 0.0, 1.0) * 1.4)[..., None])

    return save_png(alb, "shadow_weapons_albedo.png"), save_png(emi, "shadow_weapons_emissive.png")


# ------------------------------------------------------------------ material builders

def make_mat(name, albedo_img=None, base_color=(0.1, 0.1, 0.12, 1.0),
             emissive_img=None, emission_strength=0.0,
             metallic=0.0, roughness=0.55, edge_wear_col=None):
    old = bpy.data.materials.get(name)
    if old:
        bpy.data.materials.remove(old)
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    out.location = (500, 0)
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.location = (180, 0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    if albedo_img is not None:
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = albedo_img
        tex.location = (-450, 120)
        if edge_wear_col is not None:
            # Subtle procedural edge wear highlight from geometry Pointiness
            geom = nt.nodes.new("ShaderNodeNewGeometry")
            geom.location = (-680, 320)
            ramp = nt.nodes.new("ShaderNodeValToRGB")
            ramp.location = (-440, 320)
            ramp.color_ramp.elements[0].position = 0.51
            ramp.color_ramp.elements[0].color = (0.0, 0.0, 0.0, 1.0)
            ramp.color_ramp.elements[1].position = 0.62
            ramp.color_ramp.elements[1].color = (0.45, 0.45, 0.45, 1.0)
            nt.links.new(geom.outputs["Pointiness"], ramp.inputs["Fac"])

            mix = nt.nodes.new("ShaderNodeMix")
            mix.data_type = "RGBA"
            mix.location = (-120, 180)
            mix.inputs["B"].default_value = (*edge_wear_col, 1.0)
            nt.links.new(ramp.outputs["Color"], mix.inputs["Factor"])
            nt.links.new(tex.outputs["Color"], mix.inputs["A"])
            nt.links.new(mix.outputs["Result"], bsdf.inputs["Base Color"])
        else:
            nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    else:
        bsdf.inputs["Base Color"].default_value = base_color

    if emissive_img is not None and emission_strength > 0.0:
        etex = nt.nodes.new("ShaderNodeTexImage")
        etex.image = emissive_img
        etex.location = (-260, -180)
        nt.links.new(etex.outputs["Color"], bsdf.inputs["Emission Color"])
        bsdf.inputs["Emission Strength"].default_value = emission_strength

    return mat


def assign_mat(obj_name, mat):
    obj = bpy.data.objects.get(obj_name)
    if obj is None or obj.type != "MESH":
        print(f"WARNING: object {obj_name} not found")
        return
    obj.data.materials.clear()
    obj.data.materials.append(mat)


def main():
    io.check_opened_latest(CID)

    # 1. Generate painterly PNG textures
    skin_img = gen_skin_texture()
    hair_img = gen_hair_texture()
    eye_r_alb, eye_r_emi = gen_eye_right_textures()
    eye_l_alb, eye_l_emi = gen_eye_left_textures()
    emb_alb, emb_emi = gen_emblem_textures()
    arm_alb, arm_emi = gen_armour_textures()
    collar_img = gen_collar_texture()
    coat_img = gen_coat_texture()
    weap_alb, weap_emi = gen_weapons_textures()

    # 2. Build material slots
    m_skin = make_mat("M_shadow_skin", albedo_img=skin_img, metallic=0.0, roughness=0.68)
    m_lash = make_mat("M_shadow_lash", base_color=(0.015, 0.016, 0.024, 1.0), metallic=0.0, roughness=0.75)
    m_hair = make_mat("M_shadow_hair", albedo_img=hair_img, metallic=0.02, roughness=0.58)
    m_eye_r = make_mat("M_shadow_eye_R", albedo_img=eye_r_alb, emissive_img=eye_r_emi,
                       emission_strength=2.6, metallic=0.0, roughness=0.12)
    m_eye_l = make_mat("M_shadow_eye_L", albedo_img=eye_l_alb, emissive_img=eye_l_emi,
                       emission_strength=2.4, metallic=0.0, roughness=0.12)
    m_emblem = make_mat("M_shadow_emblem", albedo_img=emb_alb, emissive_img=emb_emi,
                        emission_strength=5.2, metallic=0.1, roughness=0.15)
    m_armour = make_mat("M_shadow_armour", albedo_img=arm_alb, emissive_img=arm_emi,
                        emission_strength=0.45, metallic=0.58, roughness=0.34,
                        edge_wear_col=(0.28, 0.23, 0.45))
    m_undersuit = make_mat("M_shadow_undersuit", base_color=(0.024, 0.025, 0.036, 1.0),
                           metallic=0.0, roughness=0.86)
    m_collar = make_mat("M_shadow_collar", albedo_img=collar_img, metallic=0.0, roughness=0.78)
    m_coat = make_mat("M_shadow_coat", albedo_img=coat_img, metallic=0.02, roughness=0.76)
    m_weapons = make_mat("M_shadow_weapons", albedo_img=weap_alb, emissive_img=weap_emi,
                         emission_strength=2.6, metallic=0.72, roughness=0.28,
                         edge_wear_col=(0.36, 0.28, 0.56))

    # 3. Assign materials cleanly
    for n in ("shadow_head", "shadow_ear_L", "shadow_ear_R"):
        assign_mat(n, m_skin)
    for n in ("shadow_lash_L", "shadow_lash_R"):
        assign_mat(n, m_lash)
    for n in ("shadow_hair", "shadow_hair_forelock"):
        assign_mat(n, m_hair)
    assign_mat("shadow_eye_R", m_eye_r)
    assign_mat("shadow_eye_L", m_eye_l)
    assign_mat("shadow_chest_emblem", m_emblem)
    assign_mat("shadow_body", m_undersuit)
    assign_mat("shadow_collar", m_collar)
    assign_mat("shadow_coat", m_coat)
    for n in (
        "shadow_chest_armour", "shadow_pauldron_L", "shadow_pauldron_R",
        "shadow_upper_arm_L", "shadow_upper_arm_R", "shadow_forearm_L", "shadow_forearm_R",
        "shadow_gauntlet_L", "shadow_gauntlet_R", "shadow_belt",
        "shadow_leg_armour_L", "shadow_leg_armour_R", "shadow_boot_L", "shadow_boot_R",
    ):
        assign_mat(n, m_armour)
    for n in ("shadow_dagger_L", "shadow_dagger_R", "shadow_katana", "shadow_scabbard"):
        assign_mat(n, m_weapons)

    print("Assigned all Stage 4 painterly materials & emissive slots.")
    io.save_next(CID, __file__, "Stage 4 painterly textures, dark-fantasy materials, and separate emissive slots")


if __name__ == "__main__":
    main()
