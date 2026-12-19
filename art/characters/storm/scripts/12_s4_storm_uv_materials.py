"""Storm Stage 4, step 12: clean non-overlapping UVs, painterly anime textures,
and Principled BSDF materials with emissive slots.

Run on storm_v011.blend:
  blender --background art/characters/storm/blender/storm_v011.blend \
      --python art/characters/storm/scripts/12_s4_storm_uv_materials.py
Saves storm_v012.blend and writes textures into art/characters/storm/textures/.
"""

import bpy
import bmesh
import math
import sys
import pathlib

import numpy as np

HERE = pathlib.Path(__file__).resolve()
ROOT = HERE.parents[4]
sys.path.insert(0, str(ROOT / "art" / "scripts"))
import blend_io as io  # noqa: E402

CID = "storm"
TEX_DIR = ROOT / "art" / "characters" / "storm" / "textures"
TEX_DIR.mkdir(parents=True, exist_ok=True)


# ------------------------------------------------------------------ Painterly texture helpers

def save_rgba_png(arr, path):
    """Save float32 RGBA (H, W, 4) in [0, 1] to PNG via Blender image API."""
    h, w = arr.shape[:2]
    img = bpy.data.images.new(path.name, width=w, height=h, alpha=True)
    # Blender image pixels are bottom-to-top
    img.pixels[:] = np.clip(arr[::-1], 0.0, 1.0).astype(np.float32).ravel()
    img.filepath_raw = str(path)
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)
    print("WROTE TEXTURE", path, "%dx%d" % (w, h))


def fbm_noise(h, w, seed=42, scale=8.0):
    """Deterministic smooth painterly brush-stroke noise in [-1, 1]."""
    rng = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    u = xx / max(w, 1) * scale
    v = yy / max(h, 1) * scale
    out = np.zeros((h, w), dtype=np.float32)
    amp = 0.55
    freq = 1.0
    for _ in range(4):
        ph1, ph2 = rng.uniform(0, 2 * math.pi, 2)
        ang = rng.uniform(0, math.pi)
        uu = u * math.cos(ang) + v * math.sin(ang)
        vv = -u * math.sin(ang) + v * math.cos(ang)
        out += amp * np.sin(uu * freq * 2.1 + ph1) * np.cos(vv * freq * 1.7 + ph2)
        amp *= 0.5
        freq *= 2.05
    return np.clip(out, -1.0, 1.0)


def paint_tile(base_rgb, accent_rgb, h, w, seed=1, stripes=0.0, border_rgb=None, noise_amp=0.08):
    """Paint a painterly anime swatch tile with brush strokes, vertical gradient & optional trim."""
    n = fbm_noise(h, w, seed=seed, scale=7.0)
    yy = np.linspace(0.0, 1.0, h, dtype=np.float32)[:, None]
    xx = np.linspace(0.0, 1.0, w, dtype=np.float32)[None, :]
    grad = 0.85 + 0.25 * yy + noise_amp * n
    base = np.array(base_rgb, dtype=np.float32)
    acc = np.array(accent_rgb, dtype=np.float32)
    mix_t = np.clip(0.35 * yy + 0.25 * n + 0.25, 0.0, 1.0)
    if stripes > 0.0:
        s = 0.5 + 0.5 * np.sin((xx * stripes + 0.15 * n) * 2.0 * math.pi)
        mix_t = np.clip(mix_t * 0.65 + s * 0.35, 0.0, 1.0)
    rgb = base[None, None, :] * (1.0 - mix_t[..., None]) + acc[None, None, :] * mix_t[..., None]
    rgb *= grad[..., None]
    if border_rgb is not None:
        b = np.array(border_rgb, dtype=np.float32)
        edge = (yy < 0.09) | (yy > 0.91) | (xx < 0.07) | (xx > 0.93)
        rgb = np.where(edge[..., None], b[None, None, :], rgb)
    rgba = np.ones((h, w, 4), dtype=np.float32)
    rgba[..., :3] = np.clip(rgb, 0.0, 1.0)
    return rgba


def generate_textures():
    # 1. storm_skin_col.png (1024x1024)
    skin = paint_tile((0.84, 0.68, 0.58), (0.93, 0.80, 0.72), 1024, 1024, seed=11, noise_amp=0.05)
    save_rgba_png(skin, TEX_DIR / "storm_skin_col.png")

    # 2. storm_hair_col.png (512x512) - left half silver-white hair streaks, right half blue hair tie
    hair = np.ones((512, 512, 4), dtype=np.float32)
    hair[:, :384] = paint_tile((0.76, 0.80, 0.90), (0.95, 0.96, 1.00), 512, 384, seed=22, stripes=14.0, noise_amp=0.06)
    hair[:, 384:] = paint_tile((0.12, 0.26, 0.68), (0.24, 0.46, 0.88), 512, 128, seed=23, stripes=4.0, noise_amp=0.06)
    save_rgba_png(hair, TEX_DIR / "storm_hair_col.png")

    # 3. storm_outfit_col.png (2048x2048, 4x4 atlas = 16 tiles of 512x512)
    atlas = np.ones((2048, 2048, 4), dtype=np.float32)
    tiles = {
        (0, 0): ((0.12, 0.28, 0.72), (0.24, 0.50, 0.92), 31, 6.0, None),            # blindfold (deep cobalt blue cloth)
        (1, 0): ((0.20, 0.16, 0.38), (0.34, 0.26, 0.58), 32, 3.0, None),            # gi top (storm violet-navy)
        (2, 0): ((0.76, 0.60, 0.26), (0.95, 0.82, 0.46), 33, 2.0, (0.92, 0.90, 0.84)),  # gi lapel (antique gold + cream)
        (3, 0): ((0.78, 0.82, 0.88), (0.96, 0.97, 1.00), 34, 12.0, None),           # fur collar (plush silver-white)
        (0, 1): ((0.10, 0.11, 0.16), (0.20, 0.22, 0.28), 35, 2.0, None),            # neck collar (charcoal leather)
        (1, 1): ((0.18, 0.22, 0.30), (0.28, 0.34, 0.44), 36, 2.0, (0.76, 0.62, 0.30)),  # back capelet (slate + gold edge)
        (2, 1): ((0.86, 0.85, 0.80), (0.96, 0.95, 0.90), 37, 2.0, (0.82, 0.66, 0.30)),  # back streamer (cream + gold)
        (3, 1): ((0.24, 0.18, 0.44), (0.38, 0.28, 0.64), 38, 5.0, None),            # waist sash (dusky violet)
        (0, 2): ((0.30, 0.18, 0.52), (0.52, 0.34, 0.76), 39, 0.0, None),            # prayer beads (violet-purple)
        (1, 2): ((0.86, 0.85, 0.80), (0.96, 0.95, 0.90), 40, 2.0, (0.82, 0.66, 0.30)),  # tabards (cream + gold trim)
        (2, 2): ((0.14, 0.15, 0.26), (0.24, 0.24, 0.40), 41, 4.0, (0.74, 0.58, 0.28)),  # trousers (navy-violet + gold motif)
        (3, 2): ((0.16, 0.15, 0.18), (0.28, 0.26, 0.28), 42, 2.0, (0.76, 0.62, 0.30)),  # shoes (dark slate + gold trim)
        (0, 3): ((0.14, 0.18, 0.30), (0.24, 0.30, 0.46), 43, 3.0, None),            # left sleeve (deep storm navy)
        (1, 3): ((0.68, 0.52, 0.22), (0.94, 0.78, 0.40), 44, 3.0, (0.20, 0.24, 0.34)),  # pauldron (antique gold + slate)
        (2, 3): ((0.72, 0.70, 0.62), (0.94, 0.86, 0.62), 45, 3.0, (0.82, 0.66, 0.30)),  # bracer & gauntlet (silver-gold)
        (3, 3): ((0.64, 0.52, 0.26), (0.88, 0.74, 0.42), 46, 3.0, (0.22, 0.24, 0.30)),  # shin guards & neck chains
    }
    for (col, row), (c0, c1, sd, st, brd) in tiles.items():
        y0, y1 = row * 512, (row + 1) * 512
        x0, x1 = col * 512, (col + 1) * 512
        atlas[y0:y1, x0:x1] = paint_tile(c0, c1, 512, 512, seed=sd, stripes=st, border_rgb=brd)
    save_rgba_png(atlas, TEX_DIR / "storm_outfit_col.png")

    # 4. storm_emissive_col.png + storm_emissive_mask.png (512x512) - cyan-white glowing eyes
    em_col = paint_tile((0.20, 0.90, 1.00), (0.85, 0.98, 1.00), 512, 512, seed=51, noise_amp=0.04)
    em_msk = np.ones((512, 512, 4), dtype=np.float32)
    save_rgba_png(em_col, TEX_DIR / "storm_emissive_col.png")
    save_rgba_png(em_msk, TEX_DIR / "storm_emissive_mask.png")

    # 5. storm_energy_col.png + storm_energy_mask.png (1024x1024)
    # Deep electric blue base with glowing turquoise-cyan dragon-scale diamond lattice!
    h, w = 1024, 1024
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    u = xx / w * 18.0
    v = yy / h * 18.0
    # Diamond dragon-scale lattice seams
    d1 = np.abs(((u + v) % 1.0) - 0.5) * 2.0
    d2 = np.abs(((u - v) % 1.0) - 0.5) * 2.0
    seam = np.clip(1.0 - np.minimum(d1, d2) * 5.2, 0.0, 1.0)
    n = fbm_noise(h, w, seed=61, scale=6.0)
    deep_blue = np.array([0.08, 0.28, 0.72], dtype=np.float32)
    turq = np.array([0.12, 0.86, 0.98], dtype=np.float32)
    hot_cyan = np.array([0.78, 0.99, 1.00], dtype=np.float32)
    col = np.ones((h, w, 4), dtype=np.float32)
    mix_b = np.clip(0.45 + 0.25 * n, 0.0, 1.0)
    base_e = deep_blue[None, None, :] * (1.0 - mix_b[..., None]) + turq[None, None, :] * mix_b[..., None]
    col[..., :3] = base_e * (1.0 - seam[..., None]) + hot_cyan[None, None, :] * seam[..., None]
    save_rgba_png(col, TEX_DIR / "storm_energy_col.png")

    # Emissive mask: R = scale lines, G = overall hand/energy core, B = bright fin accents
    msk = np.ones((h, w, 4), dtype=np.float32)
    msk[..., 0] = np.clip(0.35 + 0.65 * seam, 0.0, 1.0)
    msk[..., 1] = np.clip(0.55 + 0.35 * (0.5 + 0.5 * n), 0.0, 1.0)
    msk[..., 2] = np.clip(0.40 + 0.60 * seam, 0.0, 1.0)
    save_rgba_png(msk, TEX_DIR / "storm_energy_mask.png")


# ------------------------------------------------------------------ UV unwrapping & atlas packing

def smart_uv_pack_to_rect(obj, u0, v0, u1, v1, pad=0.03):
    """Create clean non-overlapping UVs via Blender Smart UV Project and remap into [u0..u1, v0..v1]."""
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    if not obj.data.uv_layers:
        obj.data.uv_layers.new(name="UVMap")
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66.0), island_margin=0.02, scale_to_bounds=True)
    bpy.ops.object.mode_set(mode="OBJECT")
    obj.select_set(False)

    # Remap UV coordinates cleanly inside the padded tile rectangle
    uv_layer = obj.data.uv_layers.active.data
    du = (u1 - u0)
    dv = (v1 - v0)
    pu = du * pad
    pv = dv * pad
    for loop_uv in uv_layer:
        u, v = loop_uv.uv
        loop_uv.uv = (u0 + pu + u * (du - 2 * pu), v0 + pv + v * (dv - 2 * pv))


# ------------------------------------------------------------------ Materials

def make_pbr_mat(name, col_path, mask_path=None, roughness=0.55, metallic=0.0,
                 emission_strength=0.0, alpha=1.0):
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(str(col_path), check_existing=True)
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if alpha < 0.999:
        bsdf.inputs["Alpha"].default_value = alpha
        if hasattr(mat, "blend_method"):
            mat.blend_method = "BLEND"

    if emission_strength > 0.0:
        if mask_path is not None:
            mtex = nt.nodes.new("ShaderNodeTexImage")
            mtex.image = bpy.data.images.load(str(mask_path), check_existing=True)
            mtex.image.colorspace_settings.name = "Non-Color"
            # Multiply colour by mask for selective emissive seams
            mix = nt.nodes.new("ShaderNodeMix")
            mix.data_type = "RGBA"
            mix.blend_type = "MULTIPLY"
            mix.inputs["Factor"].default_value = 1.0
            nt.links.new(tex.outputs["Color"], mix.inputs["A"])
            nt.links.new(mtex.outputs["Color"], mix.inputs["B"])
            nt.links.new(mix.outputs["Result"], bsdf.inputs["Emission Color"])
        else:
            nt.links.new(tex.outputs["Color"], bsdf.inputs["Emission Color"])
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def assign_material(obj, mat):
    obj.data.materials.clear()
    obj.data.materials.append(mat)
    for p in obj.data.polygons:
        p.material_index = 0


def main():
    io.check_opened_latest(CID)
    generate_textures()

    m_skin = make_pbr_mat("M_storm_skin", TEX_DIR / "storm_skin_col.png", roughness=0.58)
    m_hair = make_pbr_mat("M_storm_hair", TEX_DIR / "storm_hair_col.png", roughness=0.45)
    m_outfit = make_pbr_mat("M_storm_outfit", TEX_DIR / "storm_outfit_col.png", roughness=0.48, metallic=0.18)
    m_emissive = make_pbr_mat("M_storm_emissive", TEX_DIR / "storm_emissive_col.png",
                              TEX_DIR / "storm_emissive_mask.png", roughness=0.2, emission_strength=2.6)
    m_energy = make_pbr_mat("M_storm_energy", TEX_DIR / "storm_energy_col.png",
                            TEX_DIR / "storm_energy_mask.png", roughness=0.22,
                            emission_strength=2.2, alpha=0.86)

    # Note: atlas row 0 in numpy (top of PNG) maps to UV v = [0.75, 1.0] in Blender!
    def tile_rect(col, row):
        return (col * 0.25, 1.0 - (row + 1) * 0.25, (col + 1) * 0.25, 1.0 - row * 0.25)

    # Map every object to its material & non-overlapping UV region
    mapping = {
        # Skin
        "storm_body": (m_skin, (0.0, 0.0, 0.5, 1.0)),
        "storm_head": (m_skin, (0.5, 0.5, 1.0, 1.0)),
        "storm_ear_L": (m_skin, (0.5, 0.25, 0.75, 0.5)),
        "storm_ear_R": (m_skin, (0.75, 0.25, 1.0, 0.5)),
        "storm_hand_R": (m_skin, (0.5, 0.0, 1.0, 0.25)),
        # Hair
        "storm_hair": (m_hair, (0.0, 0.0, 0.75, 1.0)),
        "storm_hair_tie": (m_hair, (0.75, 0.0, 1.0, 1.0)),
        # Emissive eyes
        "storm_eye_L": (m_emissive, (0.0, 0.0, 0.5, 1.0)),
        "storm_eye_R": (m_emissive, (0.5, 0.0, 1.0, 1.0)),
        # Dragon-scale right arm energy shell
        "storm_arm_shell": (m_energy, (0.0, 0.0, 1.0, 1.0)),
        # Outfit 4x4 atlas
        "storm_blindfold": (m_outfit, tile_rect(0, 0)),
        "storm_gi_top": (m_outfit, tile_rect(1, 0)),
        "storm_gi_lapel": (m_outfit, tile_rect(2, 0)),
        "storm_fur_collar": (m_outfit, tile_rect(3, 0)),
        "storm_neck_collar": (m_outfit, tile_rect(0, 1)),
        "storm_back_capelet": (m_outfit, tile_rect(1, 1)),
        "storm_back_streamer": (m_outfit, tile_rect(2, 1)),
        "storm_sash": (m_outfit, tile_rect(3, 1)),
        "storm_beads": (m_outfit, tile_rect(0, 2)),
        "storm_tabards": (m_outfit, tile_rect(1, 2)),
        "storm_trousers": (m_outfit, tile_rect(2, 2)),
        "storm_shoes": (m_outfit, tile_rect(3, 2)),
        "storm_sleeve_L": (m_outfit, tile_rect(0, 3)),
        "storm_pauldron_L": (m_outfit, tile_rect(1, 3)),
        "storm_bracer_L": (m_outfit, tile_rect(2, 3)),
        "storm_hand_L": (m_outfit, tile_rect(2, 3)),
        "storm_shin_guards": (m_outfit, tile_rect(3, 3)),
        "storm_neck_chains": (m_outfit, tile_rect(3, 3)),
    }

    for name, (mat, rect) in mapping.items():
        obj = bpy.data.objects.get(name)
        if obj is None:
            print("WARNING: missing object", name)
            continue
        smart_uv_pack_to_rect(obj, *rect)
        assign_material(obj, mat)

    io.save_next(CID, __file__, "S4: clean non-overlapping UVs, painterly anime textures, 5 PBR/emissive materials")


main()
