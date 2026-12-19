"""The Hollow Sovereign - Step 03: Detail Smooth Pass, Clean UVs, Painterly PNG Textures & Materials.

Opens: art/enemies/hollow_abyss/sovereign/blender/sovereign_v002.blend
Saves: art/enemies/hollow_abyss/sovereign/blender/sovereign_v003.blend
Textures: art/enemies/hollow_abyss/sovereign/textures/*.png
"""

import bpy
import math
import pathlib
import numpy as np

ROOT = pathlib.Path(__file__).resolve().parents[5]
BASE_DIR = ROOT / "art" / "enemies" / "hollow_abyss" / "sovereign"
BLEND_DIR = BASE_DIR / "blender"
TEX_DIR = BASE_DIR / "textures"
TEX_DIR.mkdir(parents=True, exist_ok=True)


def save_png(arr_rgb, path):
    """Save float32 (H, W, 3) or (H, W, 4) array in [0, 1] as PNG via Blender."""
    h, w = arr_rgb.shape[:2]
    if arr_rgb.shape[2] == 3:
        rgba = np.ones((h, w, 4), dtype=np.float32)
        rgba[..., :3] = np.clip(arr_rgb, 0.0, 1.0)
    else:
        rgba = np.clip(arr_rgb, 0.0, 1.0).astype(np.float32)
    img = bpy.data.images.new(path.stem, width=w, height=h, alpha=False)
    img.pixels.foreach_set(rgba[::-1].ravel())
    img.filepath_raw = str(path)
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)
    print("WROTE TEXTURE", path)


def value_noise_2d(h, w, grid_h, grid_w, rng):
    """Smooth bilinear-interpolated periodic value noise (zero checker artifacts)."""
    g = rng.random((grid_h, grid_w), dtype=np.float32)
    ys = np.linspace(0, grid_h, h, endpoint=False)
    xs = np.linspace(0, grid_w, w, endpoint=False)
    y0 = np.floor(ys).astype(np.int32) % grid_h
    x0 = np.floor(xs).astype(np.int32) % grid_w
    y1 = (y0 + 1) % grid_h
    x1 = (x0 + 1) % grid_w
    fy = (ys - np.floor(ys)).astype(np.float32)
    fx = (xs - np.floor(xs)).astype(np.float32)
    # Smoothstep
    fy = fy * fy * (3.0 - 2.0 * fy)
    fx = fx * fx * (3.0 - 2.0 * fx)
    c00 = g[np.ix_(y0, x0)]
    c10 = g[np.ix_(y0, x1)]
    c01 = g[np.ix_(y1, x0)]
    c11 = g[np.ix_(y1, x1)]
    top = c00 * (1.0 - fx[None, :]) + c10 * fx[None, :]
    bot = c01 * (1.0 - fx[None, :]) + c11 * fx[None, :]
    return top * (1.0 - fy[:, None]) + bot * fy[:, None]


def fbm_grid(h, w, seed=1, octaves=4, freq_x=6.0, freq_y=6.0):
    """Smooth painterly multi-octave value-noise FBM in numpy."""
    rng = np.random.default_rng(seed)
    out = np.zeros((h, w), dtype=np.float32)
    amp = 0.55
    gx, gy = max(int(freq_x), 2), max(int(freq_y), 2)
    for _ in range(octaves):
        out += amp * value_noise_2d(h, w, gy, gx, rng)
        gx = min(gx * 2, w // 2)
        gy = min(gy * 2, h // 2)
        amp *= 0.5
    out = (out - out.min()) / max(out.max() - out.min(), 1e-6)
    return out


def generate_textures():
    """Generate painterly dark-fantasy PNG textures for The Hollow Sovereign."""
    paths = {}

    # 1) Dark Obsidian-Slate Armour with weathered silver-teal trim & painterly brushwork
    S = 1024
    n1 = fbm_grid(S, S, seed=11, octaves=5, freq_x=5.0, freq_y=12.0)
    n2 = fbm_grid(S, S, seed=23, octaves=4, freq_x=18.0, freq_y=6.0)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32) / S
    # Painterly metallic sheen gradient + subtle silver-teal trim bands
    trim_band = (np.exp(-((yy - 0.08) * 32.0) ** 2) +
                 np.exp(-((yy - 0.92) * 32.0) ** 2) +
                 0.45 * np.exp(-((xx - 0.5) * 40.0) ** 2))
    trim_band = np.clip(trim_band, 0.0, 1.0)
    base_dark = np.array([0.095, 0.115, 0.155], dtype=np.float32)
    mid_slate = np.array([0.195, 0.235, 0.295], dtype=np.float32)
    silver_teal = np.array([0.48, 0.62, 0.66], dtype=np.float32)
    arm = base_dark * (1.0 - n1[..., None]) + mid_slate * n1[..., None]
    arm += (n2[..., None] - 0.5) * 0.06
    arm = arm * (1.0 - trim_band[..., None] * 0.65) + silver_teal * (trim_band[..., None] * 0.65)
    p_arm = TEX_DIR / "sovereign_armour_albedo.png"
    save_png(arm, p_arm)
    paths["armour"] = p_arm

    # 2) Pale Aristocratic Spectral Skin (ashen-lavender shading, subtle cool shadows)
    n_sk = fbm_grid(S, S, seed=31, octaves=4, freq_x=4.0, freq_y=6.0)
    skin_hi = np.array([0.82, 0.78, 0.81], dtype=np.float32)
    skin_lo = np.array([0.62, 0.57, 0.63], dtype=np.float32)
    skin = skin_lo * (1.0 - n_sk[..., None]) + skin_hi * n_sk[..., None]
    p_skin = TEX_DIR / "sovereign_skin_albedo.png"
    save_png(skin, p_skin)
    paths["skin"] = p_skin

    # 3) Tattered Spectral Dark-Teal Cloak / Coat Tails
    n_cl = fbm_grid(S, S, seed=47, octaves=5, freq_x=14.0, freq_y=4.0)
    cl_top = np.array([0.08, 0.16, 0.19], dtype=np.float32)
    cl_bot = np.array([0.17, 0.36, 0.35], dtype=np.float32)
    grad = np.clip(yy * 0.7 + n_cl * 0.45, 0.0, 1.0)[..., None]
    cloak = cl_top * (1.0 - grad) + cl_bot * grad
    p_cloak = TEX_DIR / "sovereign_cloak_albedo.png"
    save_png(cloak, p_cloak)
    paths["cloak"] = p_cloak

    # 4) Pale Silver-White Hair with vertical painterly strand streaks
    H = 512
    n_hr = fbm_grid(H, H, seed=59, octaves=4, freq_x=28.0, freq_y=3.0)
    hr_lo = np.array([0.62, 0.69, 0.74], dtype=np.float32)
    hr_hi = np.array([0.92, 0.96, 0.98], dtype=np.float32)
    hair = hr_lo * (1.0 - n_hr[..., None]) + hr_hi * n_hr[..., None]
    p_hair = TEX_DIR / "sovereign_hair_albedo.png"
    save_png(hair, p_hair)
    paths["hair"] = p_hair

    # 5) Luminous Spectral Teal-Green Emissive (rich emerald-teal core -> glowing cyan edge)
    n_em = fbm_grid(S, S, seed=71, octaves=5, freq_x=6.0, freq_y=12.0)
    em_deep = np.array([0.04, 0.44, 0.46], dtype=np.float32)
    em_core = np.array([0.36, 0.98, 0.86], dtype=np.float32)
    em = em_deep * (1.0 - n_em[..., None]) + em_core * n_em[..., None]
    p_em = TEX_DIR / "sovereign_emissive.png"
    save_png(em, p_em)
    paths["emissive"] = p_em

    # 6) Painterly Roughness map
    n_rg = fbm_grid(H, H, seed=83, octaves=4, freq_x=10.0, freq_y=10.0)
    rg = 0.28 + 0.36 * n_rg
    p_rg = TEX_DIR / "sovereign_roughness.png"
    save_png(np.repeat(rg[..., None], 3, axis=2), p_rg)
    paths["roughness"] = p_rg

    return paths


def make_pbr_mat(name, base_img=None, base_col=(0.5, 0.5, 0.5, 1.0),
                 metallic=0.0, roughness=0.5, rough_img=None,
                 emissive_img=None, emissive_col=(0.0, 0.0, 0.0, 1.0), emissive_strength=0.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    out.location = (400, 0)
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.location = (100, 0)
    bsdf.inputs["Base Color"].default_value = base_col
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    if base_img is not None:
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.location = (-260, 180)
        tex.image = bpy.data.images.load(str(base_img), check_existing=True)
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])

    if rough_img is not None:
        rtex = nt.nodes.new("ShaderNodeTexImage")
        rtex.location = (-260, -60)
        img = bpy.data.images.load(str(rough_img), check_existing=True)
        img.colorspace_settings.name = "Non-Color"
        rtex.image = img
        nt.links.new(rtex.outputs["Color"], bsdf.inputs["Roughness"])

    if emissive_strength > 0.0:
        bsdf.inputs["Emission Strength"].default_value = emissive_strength
        if emissive_img is not None:
            etex = nt.nodes.new("ShaderNodeTexImage")
            etex.location = (-260, -300)
            etex.image = bpy.data.images.load(str(emissive_img), check_existing=True)
            nt.links.new(etex.outputs["Color"], bsdf.inputs["Emission Color"])
        else:
            bsdf.inputs["Emission Color"].default_value = emissive_col

    return mat


def smart_uv_all():
    """Clean Smart UV Project every mesh object."""
    for o in bpy.data.objects:
        if o.type != "MESH":
            continue
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        if not o.data.uv_layers:
            o.data.uv_layers.new(name="UVMap")
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(angle_limit=math.radians(66.0), island_margin=0.02)
        bpy.ops.object.mode_set(mode="OBJECT")


def apply_subtle_subsurf():
    """Apply 1 level of Catmull-Clark on key organic/silhouette pieces while staying <= 18k tris."""
    smooth_targets = {
        "sovereign_torso",
        "sovereign_head",
        "sovereign_jacket_collar",
        "sovereign_pauldrons",
    }
    for name in smooth_targets:
        o = bpy.data.objects.get(name)
        if not o:
            continue
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        mod = o.modifiers.new("Subsurf", "SUBSURF")
        mod.levels = 1
        mod.render_levels = 1
        bpy.ops.object.modifier_apply(modifier=mod.name)


def main():
    in_blend = BLEND_DIR / "sovereign_v002.blend"
    bpy.ops.wm.open_mainfile(filepath=str(in_blend))

    apply_subtle_subsurf()
    smart_uv_all()
    tex = generate_textures()

    # Create stylized dark-fantasy PBR materials
    m_skin = make_pbr_mat(
        "M_Sovereign_Skin", base_img=tex["skin"], metallic=0.0, roughness=0.62
    )
    m_armour = make_pbr_mat(
        "M_Sovereign_Armour", base_img=tex["armour"], rough_img=tex["roughness"],
        metallic=0.72, roughness=0.34
    )
    m_jacket = make_pbr_mat(
        "M_Sovereign_Jacket", base_img=tex["armour"],
        metallic=0.22, roughness=0.56
    )
    m_cloak = make_pbr_mat(
        "M_Sovereign_Cloak", base_img=tex["cloak"],
        metallic=0.05, roughness=0.72,
        emissive_col=(0.06, 0.25, 0.24, 1.0), emissive_strength=0.18
    )
    m_hair = make_pbr_mat(
        "M_Sovereign_Hair", base_img=tex["hair"],
        metallic=0.05, roughness=0.48
    )
    m_mask = make_pbr_mat(
        "M_Sovereign_Mask", base_col=(0.06, 0.08, 0.11, 1.0),
        metallic=0.65, roughness=0.28
    )
    m_trousers = make_pbr_mat(
        "M_Sovereign_Trousers", base_col=(0.055, 0.070, 0.095, 1.0),
        metallic=0.14, roughness=0.62
    )
    m_emissive_crown = make_pbr_mat(
        "M_Sovereign_SpectralCrown", base_img=tex["emissive"],
        metallic=0.1, roughness=0.22,
        emissive_img=tex["emissive"], emissive_strength=2.4
    )
    m_emissive_eyes = make_pbr_mat(
        "M_Sovereign_Eyes", base_col=(0.25, 1.0, 0.85, 1.0),
        metallic=0.0, roughness=0.15,
        emissive_col=(0.25, 1.0, 0.85, 1.0), emissive_strength=4.5
    )
    m_chest_runes = make_pbr_mat(
        "M_Sovereign_ChestRunes", base_col=(0.07, 0.16, 0.18, 1.0),
        metallic=0.2, roughness=0.35,
        emissive_col=(0.14, 0.92, 0.78, 1.0), emissive_strength=1.8
    )
    m_sword_blade = make_pbr_mat(
        "M_Sovereign_SwordBlade", base_img=tex["emissive"],
        metallic=0.30, roughness=0.20,
        emissive_img=tex["emissive"], emissive_strength=2.1
    )

    assignments = {
        "sovereign_torso": m_skin,
        "sovereign_head": m_skin,
        "sovereign_arm_L": m_jacket,
        "sovereign_arm_R": m_jacket,
        "sovereign_pelvis": m_trousers,
        "sovereign_leg_L": m_trousers,
        "sovereign_leg_R": m_trousers,
        "sovereign_mask": m_mask,
        "sovereign_eyes": m_emissive_eyes,
        "sovereign_hair": m_hair,
        "sovereign_crown": m_emissive_crown,
        "sovereign_jacket_collar": m_jacket,
        "sovereign_spine_crest": m_armour,
        "sovereign_chest_runes": m_chest_runes,
        "sovereign_pauldrons": m_armour,
        "sovereign_gauntlets": m_armour,
        "sovereign_belt_tasset": m_armour,
        "sovereign_cloak_tails": m_cloak,
        "sovereign_spectral_wisps": m_cloak,
        "sovereign_greaves_boots": m_armour,
        "sovereign_sword_hilt": m_armour,
        "sovereign_sword_blade": m_sword_blade,
    }

    for obj_name, mat in assignments.items():
        o = bpy.data.objects.get(obj_name)
        if o:
            o.data.materials.clear()
            o.data.materials.append(mat)

    out_blend = BLEND_DIR / "sovereign_v003.blend"
    bpy.ops.wm.save_as_mainfile(filepath=str(out_blend))

    total_tris = 0
    for o in bpy.data.objects:
        if o.type == "MESH":
            tris = sum(max(len(p.vertices) - 2, 0) for p in o.data.polygons)
            total_tris += tris
    print(f"SAVED {out_blend} | total_tris={total_tris} | materials={len(bpy.data.materials)}")


if __name__ == "__main__":
    main()
