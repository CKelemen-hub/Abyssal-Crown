"""Spirit Companion (Seren) Stage 4, step 18: clean non-overlapping UVs, painterly anime
textures, and Principled BSDF materials with emissive & translucent spirit slots.

Run on spirit_v008.blend:
  blender --background art/characters/storm/blender/spirit_v008.blend \
      --python art/characters/storm/scripts/18_s4_spirit_uv_materials.py
Saves art/characters/storm/blender/spirit_v009.blend and writes textures into
art/characters/storm/textures/.
"""

import bpy
import math
import sys
import pathlib

import numpy as np

HERE = pathlib.Path(__file__).resolve()
ROOT = HERE.parents[4]
sys.path.insert(0, str(ROOT / "art" / "scripts"))
sys.path.insert(0, str(HERE.parent))
import spirit_io as sio  # noqa: E402

TEX_DIR = ROOT / "art" / "characters" / "storm" / "textures"
TEX_DIR.mkdir(parents=True, exist_ok=True)


def save_rgba_png(arr, path):
    h, w = arr.shape[:2]
    img = bpy.data.images.new(path.name, width=w, height=h, alpha=True)
    img.pixels[:] = np.clip(arr[::-1], 0.0, 1.0).astype(np.float32).ravel()
    img.filepath_raw = str(path)
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)
    print("WROTE TEXTURE", path, "%dx%d" % (w, h))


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


def paint_tile(base_rgb, accent_rgb, h, w, seed=1, stripes=0.0, border_rgb=None, noise_amp=0.07):
    n = fbm_noise(h, w, seed=seed, scale=7.0)
    yy = np.linspace(0.0, 1.0, h, dtype=np.float32)[:, None]
    xx = np.linspace(0.0, 1.0, w, dtype=np.float32)[None, :]
    grad = 0.86 + 0.22 * yy + noise_amp * n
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
        edge = (yy < 0.08) | (yy > 0.92) | (xx < 0.06) | (xx > 0.94)
        rgb = np.where(edge[..., None], b[None, None, :], rgb)
    rgba = np.ones((h, w, 4), dtype=np.float32)
    rgba[..., :3] = np.clip(rgb, 0.0, 1.0)
    return rgba


def generate_textures():
    # 1. spirit_body_col.png (1024x1024, 3x3 atlas = 9 tiles of ~341 px)
    atlas = np.ones((1024, 1024, 4), dtype=np.float32)
    splits = [0, 341, 682, 1024]
    tiles = {
        (0, 0): ((0.88, 0.78, 0.74), (0.96, 0.88, 0.85), 71, 0.0, None),            # luminous pale skin
        (1, 0): ((0.14, 0.16, 0.28), (0.24, 0.28, 0.44), 72, 3.0, (0.82, 0.68, 0.34)),  # halter bodice (deep indigo + gold)
        (2, 0): ((0.15, 0.17, 0.26), (0.26, 0.30, 0.42), 73, 4.0, (0.76, 0.64, 0.34)),  # bracers (indigo-slate + gold)
        (0, 1): ((0.14, 0.16, 0.28), (0.24, 0.26, 0.40), 74, 5.0, (0.84, 0.70, 0.36)),  # skirt & coat-tails (indigo + gold border)
        (1, 1): ((0.76, 0.60, 0.24), (0.96, 0.82, 0.44), 75, 2.0, (0.18, 0.20, 0.30)),  # ear ornament (antique gold + dark)
        (2, 1): ((0.14, 0.16, 0.24), (0.24, 0.28, 0.38), 76, 2.0, None),            # hair tie & lashes
        (0, 2): ((0.84, 0.88, 0.96), (0.97, 0.98, 1.00), 77, 8.0, None),            # fox ears (white silver)
        (1, 2): ((0.88, 0.78, 0.74), (0.96, 0.88, 0.85), 78, 0.0, None),            # hands
        (2, 2): ((0.88, 0.78, 0.74), (0.96, 0.88, 0.85), 79, 0.0, None),            # head skin
    }
    for (col, row), (c0, c1, sd, st, brd) in tiles.items():
        y0, y1 = splits[row], splits[row + 1]
        x0, x1 = splits[col], splits[col + 1]
        atlas[y0:y1, x0:x1] = paint_tile(c0, c1, y1 - y0, x1 - x0, seed=sd, stripes=st, border_rgb=brd)
    save_rgba_png(atlas, TEX_DIR / "spirit_body_col.png")

    # 2. spirit_hair_col.png (512x512): silver-white top fading softly into glowing cyan-tinted tips
    h, w = 512, 512
    n = fbm_noise(h, w, seed=81, scale=9.0)
    yy = np.linspace(0.0, 1.0, h, dtype=np.float32)[:, None]
    xx = np.linspace(0.0, 1.0, w, dtype=np.float32)[None, :]
    strand = 0.5 + 0.5 * np.sin((xx * 18.0 + 0.2 * n) * 2.0 * math.pi)
    top_c = np.array([0.86, 0.90, 0.97], dtype=np.float32)
    tip_c = np.array([0.52, 0.92, 0.98], dtype=np.float32)
    t = np.clip(yy * 0.75 + 0.15 * strand + 0.08 * n, 0.0, 1.0)
    hair = np.ones((h, w, 4), dtype=np.float32)
    hair[..., :3] = top_c[None, None, :] * (1.0 - t[..., None]) + tip_c[None, None, :] * t[..., None]
    save_rgba_png(hair, TEX_DIR / "spirit_hair_col.png")

    # 3. spirit_emissive_col.png + spirit_emissive_mask.png (256x256): glowing cyan eyes & back wing mark
    em_col = paint_tile((0.22, 0.92, 1.00), (0.82, 0.99, 1.00), 256, 256, seed=85, noise_amp=0.05)
    em_msk = np.ones((256, 256, 4), dtype=np.float32)
    save_rgba_png(em_col, TEX_DIR / "spirit_emissive_col.png")
    save_rgba_png(em_msk, TEX_DIR / "spirit_emissive_mask.png")

    # 4. spirit_energy_col.png + spirit_energy_mask.png (512x512): translucent turquoise spirit tail & wind ribbons
    h, w = 512, 512
    n = fbm_noise(h, w, seed=91, scale=8.0)
    yy = np.linspace(0.0, 1.0, h, dtype=np.float32)[:, None]
    xx = np.linspace(0.0, 1.0, w, dtype=np.float32)[None, :]
    swirl = 0.5 + 0.5 * np.sin((xx * 10.0 + yy * 4.0 + 0.4 * n) * 2.0 * math.pi)
    c_deep = np.array([0.16, 0.74, 0.88], dtype=np.float32)
    c_glow = np.array([0.74, 0.98, 1.00], dtype=np.float32)
    ecol = np.ones((h, w, 4), dtype=np.float32)
    t = np.clip(0.35 + 0.45 * swirl + 0.15 * n, 0.0, 1.0)
    ecol[..., :3] = c_deep[None, None, :] * (1.0 - t[..., None]) + c_glow[None, None, :] * t[..., None]
    save_rgba_png(ecol, TEX_DIR / "spirit_energy_col.png")

    emsk = np.ones((h, w, 4), dtype=np.float32)
    emsk[..., :3] = np.clip(0.45 + 0.55 * swirl[..., None], 0.0, 1.0)
    save_rgba_png(emsk, TEX_DIR / "spirit_energy_mask.png")


def smart_uv_pack_to_rect(obj, u0, v0, u1, v1, pad=0.03):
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
    uv_layer = obj.data.uv_layers.active.data
    du, dv = (u1 - u0), (v1 - v0)
    pu, pv = du * pad, dv * pad
    for loop_uv in uv_layer:
        u, v = loop_uv.uv
        loop_uv.uv = (u0 + pu + u * (du - 2 * pu), v0 + pv + v * (dv - 2 * pv))


def make_pbr_mat(name, col_path, mask_path=None, roughness=0.50, metallic=0.0,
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
    generate_textures()

    m_body = make_pbr_mat("M_storm_spirit_body", TEX_DIR / "spirit_body_col.png",
                          roughness=0.48, metallic=0.14, emission_strength=0.12)
    m_hair = make_pbr_mat("M_storm_spirit_hair", TEX_DIR / "spirit_hair_col.png",
                          roughness=0.40, emission_strength=0.22)
    m_emissive = make_pbr_mat("M_storm_spirit_emissive", TEX_DIR / "spirit_emissive_col.png",
                              TEX_DIR / "spirit_emissive_mask.png", roughness=0.2, emission_strength=2.8)
    m_energy = make_pbr_mat("M_storm_spirit_energy", TEX_DIR / "spirit_energy_col.png",
                            TEX_DIR / "spirit_energy_mask.png", roughness=0.25,
                            emission_strength=1.8, alpha=0.78)

    def tile_rect(col, row):
        s = 1.0 / 3.0
        return (col * s, 1.0 - (row + 1) * s, (col + 1) * s, 1.0 - row * s)

    mapping = {
        "storm_spirit_body": (m_body, tile_rect(0, 0)),
        "storm_spirit_bodice": (m_body, tile_rect(1, 0)),
        "storm_spirit_bracers": (m_body, tile_rect(2, 0)),
        "storm_spirit_skirt_belt": (m_body, tile_rect(0, 1)),
        "storm_spirit_ear_ornament": (m_body, tile_rect(1, 1)),
        "storm_spirit_hair_tie": (m_body, tile_rect(2, 1)),
        "storm_spirit_lashes": (m_body, tile_rect(2, 1)),
        "storm_spirit_ears": (m_body, tile_rect(0, 2)),
        "storm_spirit_hand_L": (m_body, tile_rect(1, 2)),
        "storm_spirit_hand_R": (m_body, tile_rect(1, 2)),
        "storm_spirit_head": (m_body, tile_rect(2, 2)),
        "storm_spirit_hair": (m_hair, (0.0, 0.0, 1.0, 1.0)),
        "storm_spirit_eye_L": (m_emissive, (0.0, 0.0, 0.5, 0.5)),
        "storm_spirit_eye_R": (m_emissive, (0.5, 0.0, 1.0, 0.5)),
        "storm_spirit_back_mark": (m_emissive, (0.0, 0.5, 1.0, 1.0)),
        "storm_spirit_tail": (m_energy, (0.0, 0.0, 0.5, 1.0)),
        "storm_spirit_ribbons": (m_energy, (0.5, 0.0, 1.0, 1.0)),
    }

    for name, (mat, rect) in mapping.items():
        obj = bpy.data.objects.get(name)
        if obj is None:
            print("WARNING: missing object", name)
            continue
        smart_uv_pack_to_rect(obj, *rect)
        assign_material(obj, mat)

    sio.save_spirit_next(__file__, "S4: clean non-overlapping UVs, painterly Seren textures, 4 PBR/emissive/translucent materials")


main()
