"""E-2: Build all 15 Hollow Abyss prop models (+ stone_pillar_broken variant)
matching the Stitch R-9 props sheets, export GLBs to assets/models/hollow_abyss/,
and render a 4x4 EEVEE gallery preview.

Contract (docs/technical-standards.md & hollow_abyss_props.gd):
- Metres at scale 1
- Origin at centre of base on ground (z = 0)
- Front facing Blender -Y (arrives as +Z in Godot)
"""
import os
import math
import random
import tempfile
import numpy as np
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

ROOT = r"C:\Users\Raiki\Projects\ShadowStorm"
OUT_DIR = os.path.join(ROOT, "assets", "models", "hollow_abyss")
PREVIEW_DIR = os.path.join(ROOT, "art", "environment", "hollow_abyss", "previews")
TEX_CACHE_DIR = os.path.join(tempfile.gettempdir(), "shadowstorm_hollow_abyss_pbr_cache")
os.makedirs(OUT_DIR, exist_ok=True)
os.makedirs(PREVIEW_DIR, exist_ok=True)
os.makedirs(TEX_CACHE_DIR, exist_ok=True)

TEX_SIZE = 1024

# Source PBR texture library (relative to project ROOT)
TEX_SRC = {
    "dark_rock_albedo":   "assets/environment/pbr/hollow_abyss/dark_rock_albedo.jpg",
    "dark_rock_normal":   "assets/environment/pbr/hollow_abyss/dark_rock_normal.png",
    "dark_rock_rough":    "assets/environment/pbr/hollow_abyss/dark_rock_roughness.png",
    "rock_wall_albedo":   "assets/environment/pbr/hollow_abyss/rock_wall_albedo.jpg",
    "rock_wall_normal":   "assets/environment/pbr/hollow_abyss/rock_wall_normal.png",
    "rock_wall_rough":    "assets/environment/pbr/hollow_abyss/rock_wall_roughness.png",
    "moss_albedo":        "assets/environment/pbr/blossom_pond/forest_moss/forest_moss_diffuse_4k.jpg",
    "moss_normal":        "assets/environment/pbr/blossom_pond/forest_moss/forest_moss_normal_4k.jpg",
    "moss_rough":         "assets/environment/pbr/blossom_pond/forest_moss/forest_moss_roughness_4k.jpg",
    "leather_albedo":     "assets/characters/pbr/natural_leather/natural_leather_diffuse_4k.jpg",
    "leather_normal":     "assets/characters/pbr/natural_leather/natural_leather_normal_4k.jpg",
    "leather_rough":      "assets/characters/pbr/natural_leather/natural_leather_roughness_4k.jpg",
    "linen_albedo":       "assets/characters/pbr/linen_slub/linen_slub_diffuse_4k.jpg",
    "linen_normal":       "assets/characters/pbr/linen_slub/linen_slub_normal_4k.jpg",
    "linen_rough":        "assets/characters/pbr/linen_slub/linen_slub_roughness_4k.jpg",
    "dragon_normal":      "assets/vfx/textures/armored_dragon_scales/armored-dragon-scales_normal-ogl.png",
    "dragon_rough":       "assets/vfx/textures/armored_dragon_scales/armored-dragon-scales_roughness.png",
}

# Prepared 1024px cached texture paths (populated once by prepare_tex_cache)
TEX_READY = {}

# --- Palette (from Stitch R-9 mood board & props sheets) ---
PAL = {
    "wood_dark":    ((0.14, 0.11, 0.16, 1.0), 0.78, 0.0),
    "wood_warm":    ((0.20, 0.17, 0.14, 1.0), 0.76, 0.0),
    "wood_plank":   ((0.16, 0.14, 0.15, 1.0), 0.80, 0.0),
    "iron":         ((0.09, 0.10, 0.13, 1.0), 0.42, 0.72),
    "iron_edge":    ((0.16, 0.18, 0.22, 1.0), 0.38, 0.72),
    "stone":        ((0.17, 0.21, 0.21, 1.0), 0.85, 0.0),
    "stone_dark":   ((0.10, 0.13, 0.15, 1.0), 0.88, 0.0),
    "stone_moss":   ((0.17, 0.24, 0.18, 1.0), 0.86, 0.0),
    "stone_dragon": ((0.16, 0.20, 0.21, 1.0), 0.78, 0.0),
    "bark":         ((0.07, 0.09, 0.10, 1.0), 0.90, 0.0),
    "thorn":        ((0.08, 0.06, 0.11, 1.0), 0.82, 0.0),
    "vine":         ((0.06, 0.11, 0.08, 1.0), 0.84, 0.0),
    "moss":         ((0.12, 0.25, 0.15, 1.0), 0.90, 0.0),
    "book_teal":    ((0.08, 0.22, 0.23, 1.0), 0.72, 0.0),
    "book_plum":    ((0.18, 0.11, 0.22, 1.0), 0.74, 0.0),
    "book_slate":   ((0.16, 0.20, 0.24, 1.0), 0.75, 0.0),
    "wax":          ((0.42, 0.50, 0.50, 1.0), 0.58, 0.0),
    "glow_cyan":    ((0.17, 0.99, 0.98, 1.0), 0.20, 0.0, (0.17, 0.99, 0.98, 1.0), 4.5),
    "glow_page":    ((0.55, 0.99, 0.98, 1.0), 0.25, 0.0, (0.28, 0.98, 0.96, 1.0), 3.4),
    "glow_violet":  ((0.72, 0.33, 0.97, 1.0), 0.20, 0.0, (0.72, 0.33, 0.97, 1.0), 4.2),
}

# PBR texture wiring per material: (albedo_key, normal_key, rough_key, normal_strength)
MAT_PBR = {
    "stone":        ("dark_rock_albedo", "dark_rock_normal", "dark_rock_rough", 0.85),
    "stone_dark":   ("dark_rock_albedo", "dark_rock_normal", "dark_rock_rough", 0.80),
    "stone_moss":   ("rock_wall_albedo", "rock_wall_normal", "rock_wall_rough", 0.95),
    "stone_dragon": ("dark_rock_albedo", "dragon_normal",    "dragon_rough",    1.10),
    "moss":         ("moss_albedo",      "moss_normal",      "moss_rough",      0.90),
    "wood_dark":    ("leather_albedo",   "leather_normal",   "leather_rough",   0.75),
    "wood_warm":    ("leather_albedo",   "leather_normal",   "leather_rough",   0.75),
    "wood_plank":   ("leather_albedo",   "leather_normal",   "leather_rough",   0.80),
    "bark":         ("leather_albedo",   "dark_rock_normal", "leather_rough",   1.05),
    "vine":         ("leather_albedo",   "leather_normal",   "leather_rough",   0.80),
    "thorn":        ("leather_albedo",   "dark_rock_normal", "leather_rough",   0.85),
    "iron":         ("dark_rock_albedo", "dark_rock_normal", "dragon_rough",    0.40),
    "iron_edge":    ("dark_rock_albedo", "dark_rock_normal", "dragon_rough",    0.35),
    "book_teal":    ("leather_albedo",   "leather_normal",   "leather_rough",   0.65),
    "book_plum":    ("leather_albedo",   "leather_normal",   "leather_rough",   0.65),
    "book_slate":   ("linen_albedo",     "linen_normal",     "linen_rough",     0.65),
    "wax":          ("linen_albedo",     "linen_normal",     "linen_rough",     0.20),
}


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def prepare_tex_cache():
    """Create crisp 1024px cached copies of all PBR textures once per run.
    Albedo textures are luminance-lifted to ~0.72 sRGB (linear ~0.48) with gentle
    desaturation (except moss) so ShaderNodeMix MULTIPLY preserves the exact
    Stitch R-9 Hollow Abyss color palette without crushing dark tones.
    """
    clear_scene()
    scene = bpy.context.scene
    for key, rel_path in TEX_SRC.items():
        src_path = os.path.join(ROOT, rel_path)
        if not os.path.isfile(src_path):
            raise FileNotFoundError(f"Missing PBR texture: {src_path}")
        is_normal = key.endswith("_normal")
        is_albedo = key.endswith("_albedo")
        dst_path = os.path.join(TEX_CACHE_DIR, f"{key}_{TEX_SIZE}.jpg")

        img = bpy.data.images.load(src_path, check_existing=False)
        if not is_albedo:
            img.colorspace_settings.name = 'Non-Color'
        if img.size[0] != TEX_SIZE or img.size[1] != TEX_SIZE:
            img.scale(TEX_SIZE, TEX_SIZE)

        if is_albedo:
            # Lift albedo grain so MULTIPLY tint reproduces Stitch R-9 palette accurately
            px = np.array(img.pixels[:], dtype=np.float32).reshape(-1, 4)
            rgb = px[:, :3]
            lum = 0.2126 * rgb[:, 0] + 0.7152 * rgb[:, 1] + 0.0722 * rgb[:, 2]
            mean_lum = max(float(lum.mean()), 0.05)
            # Keep moss greens rich; neutralize warm rock/leather so cool Hollow Abyss tints read cleanly
            if key == "moss_albedo":
                desat = 0.15
            elif key in ("rock_wall_albedo", "dark_rock_albedo"):
                desat = 0.75
            else:
                desat = 0.55
            rgb = rgb * (1.0 - desat) + lum[:, None] * desat
            target_srgb = 0.72
            gain = target_srgb / mean_lum
            rgb = np.clip(rgb * gain, 0.0, 1.0)
            px[:, :3] = rgb
            img.pixels.foreach_set(px.ravel())

        img.filepath_raw = dst_path
        img.file_format = 'JPEG'
        img.save()
        bpy.data.images.remove(img)
        TEX_READY[key] = dst_path
    print(f"[PBR] Prepared {len(TEX_READY)} cached {TEX_SIZE}px textures in {TEX_CACHE_DIR}")


def load_tex(tex_key, non_color=False):
    path = TEX_READY[tex_key]
    img_name = os.path.basename(path)
    if img_name in bpy.data.images:
        img = bpy.data.images[img_name]
    else:
        img = bpy.data.images.load(path, check_existing=True)
        img.name = img_name
    img.colorspace_settings.name = 'Non-Color' if non_color else 'sRGB'
    return img


def get_mat(key):
    if key in bpy.data.materials:
        return bpy.data.materials[key]
    spec = PAL[key]
    mat = bpy.data.materials.new(key)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = spec[0]
    bsdf.inputs["Roughness"].default_value = spec[1]
    bsdf.inputs["Metallic"].default_value = spec[2]
    if len(spec) >= 5:
        bsdf.inputs["Emission Color"].default_value = spec[3]
        bsdf.inputs["Emission Strength"].default_value = spec[4]

    if key in MAT_PBR and TEX_READY:
        albedo_k, normal_k, rough_k, n_strength = MAT_PBR[key]

        # Albedo: Image Texture -> ShaderNodeMix (MULTIPLY) with calibrated Stitch R-9 tint
        tex_col = nt.nodes.new("ShaderNodeTexImage")
        tex_col.image = load_tex(albedo_k, non_color=False)
        tex_col.location = (-600, 320)

        mix = nt.nodes.new("ShaderNodeMix")
        mix.data_type = 'RGBA'
        mix.blend_type = 'MULTIPLY'
        mix.inputs["Factor"].default_value = 1.0
        # Compensate for lifted albedo mean (~0.48 linear) so final color matches PAL[key]
        inv_l = 1.0 / 0.48
        tint = (
            min(1.0, spec[0][0] * inv_l),
            min(1.0, spec[0][1] * inv_l),
            min(1.0, spec[0][2] * inv_l),
            1.0,
        )
        mix.inputs["B"].default_value = tint
        mix.location = (-280, 320)
        nt.links.new(tex_col.outputs["Color"], mix.inputs["A"])
        nt.links.new(mix.outputs["Result"], bsdf.inputs["Base Color"])

        # Roughness: Image Texture (Non-Color) -> Math MULTIPLY (spec[1]) -> Roughness
        tex_r = nt.nodes.new("ShaderNodeTexImage")
        tex_r.image = load_tex(rough_k, non_color=True)
        tex_r.location = (-600, 20)

        math_r = nt.nodes.new("ShaderNodeMath")
        math_r.operation = 'MULTIPLY'
        math_r.use_clamp = True
        math_r.inputs[1].default_value = spec[1]
        math_r.location = (-280, 20)
        nt.links.new(tex_r.outputs["Color"], math_r.inputs[0])
        nt.links.new(math_r.outputs["Value"], bsdf.inputs["Roughness"])

        # Normal: Image Texture (Non-Color) -> Normal Map -> Principled BSDF Normal
        tex_n = nt.nodes.new("ShaderNodeTexImage")
        tex_n.image = load_tex(normal_k, non_color=True)
        tex_n.location = (-600, -280)

        nmap = nt.nodes.new("ShaderNodeNormalMap")
        nmap.inputs["Strength"].default_value = n_strength
        nmap.location = (-280, -280)
        nt.links.new(tex_n.outputs["Color"], nmap.inputs["Color"])
        nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])

    return mat


def project_box_uvs(bm, scale=1.0):
    """Distortion-free world-scale box-projected UVs for every face."""
    uv_layer = bm.loops.layers.uv.verify()
    for face in bm.faces:
        n = face.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for loop in face.loops:
            co = loop.vert.co
            if az >= ax and az >= ay:
                u, v = co.x * scale, co.y * scale
            elif ax >= ay and ax >= az:
                u, v = co.y * scale, co.z * scale
            else:
                u, v = co.x * scale, co.z * scale
            loop[uv_layer].uv = (u, v)


def make_obj(name, bm, mat_key, smooth=False, uv_scale=1.0):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    project_box_uvs(bm, scale=uv_scale)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    if smooth:
        for p in mesh.polygons:
            p.use_smooth = True
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(get_mat(mat_key))
    return obj


def add_box(bm, size, pos=(0, 0, 0), rot=(0, 0, 0), bevel=0.0):
    mat = Matrix.Translation(pos) @ Euler(rot, 'XYZ').to_matrix().to_4x4() @ Matrix.Diagonal((size[0], size[1], size[2], 1.0))
    ret = bmesh.ops.create_cube(bm, size=1.0, matrix=mat)
    if bevel > 0.0:
        verts = ret["verts"]
        edges = list({e for v in verts for e in v.link_edges})
        bmesh.ops.bevel(bm, geom=edges, offset=bevel, segments=1, affect='EDGES', clamp_overlap=True)
    return ret["verts"]


def add_cyl(bm, r_bot, r_top, depth, segs=12, pos=(0, 0, 0), rot=(0, 0, 0), cap=True):
    mat = Matrix.Translation(pos) @ Euler(rot, 'XYZ').to_matrix().to_4x4()
    ret = bmesh.ops.create_cone(
        bm,
        cap_ends=cap,
        cap_tris=False,
        segments=segs,
        radius1=r_bot,
        radius2=r_top,
        depth=depth,
        matrix=mat,
    )
    return ret["verts"]


def add_sphere(bm, radius, pos=(0, 0, 0), scale=(1, 1, 1), segs=10, rings=7, rot=(0, 0, 0)):
    mat = Matrix.Translation(pos) @ Euler(rot, 'XYZ').to_matrix().to_4x4() @ Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0))
    ret = bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=radius, matrix=mat)
    return ret["verts"]


def add_rock(bm, radius, pos=(0, 0, 0), scale=(1, 1, 1), seed=1, rot=(0, 0, 0)):
    rng = random.Random(seed)
    ret = bmesh.ops.create_icosphere(bm, subdivisions=2, radius=radius)
    m = Matrix.Translation(pos) @ Euler(rot, 'XYZ').to_matrix().to_4x4() @ Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0))
    for v in ret["verts"]:
        n = 0.78 + 0.42 * rng.random()
        p = v.co * n
        # Flatten bottom slightly
        if p.z < -radius * 0.4:
            p.z = -radius * 0.4
        v.co = m @ p
    return ret["verts"]


def add_tube(bm, points, r0, r1, sides=6, cap=True):
    pts = [Vector(p) for p in points]
    if len(pts) < 2:
        return
    rings = []
    for i, p in enumerate(pts):
        t = i / (len(pts) - 1)
        r = r0 + (r1 - r0) * t
        if i == 0:
            tang = (pts[1] - pts[0]).normalized()
        elif i == len(pts) - 1:
            tang = (pts[-1] - pts[-2]).normalized()
        else:
            tang = (pts[i + 1] - pts[i - 1]).normalized()
        up = Vector((0, 0, 1)) if abs(tang.z) < 0.9 else Vector((1, 0, 0))
        side_x = tang.cross(up).normalized()
        side_y = tang.cross(side_x).normalized()
        ring = []
        for s in range(sides):
            a = (s / sides) * math.tau
            vco = p + (side_x * math.cos(a) + side_y * math.sin(a)) * r
            ring.append(bm.verts.new(vco))
        rings.append(ring)
    for i in range(len(rings) - 1):
        rA, rB = rings[i], rings[i + 1]
        for s in range(sides):
            sn = (s + 1) % sides
            try:
                bm.faces.new((rA[s], rA[sn], rB[sn], rB[s]))
            except ValueError:
                pass
    if cap and len(rings[0]) >= 3:
        try:
            bm.faces.new(list(reversed(rings[0])))
            bm.faces.new(rings[-1])
        except ValueError:
            pass


# ==============================================================================
# 15 HOLLOW ABYSS PROPS (+ broken pillar variant)
# ==============================================================================

def build_barrel():
    # Iron-banded barrel with violet rune on front (-Y). Height: 0.90 m
    bm_wood = bmesh.new()
    bm_iron = bmesh.new()
    bm_rune = bmesh.new()

    # Bulged stave profile (4 stacked rings)
    profile = [(0.0, 0.28), (0.22, 0.34), (0.45, 0.36), (0.68, 0.34), (0.90, 0.28)]
    for i in range(len(profile) - 1):
        z0, r0 = profile[i]
        z1, r1 = profile[i + 1]
        add_cyl(bm_wood, r0, r1, z1 - z0, segs=16, pos=(0, 0, (z0 + z1) * 0.5), cap=(i == 0 or i == len(profile) - 2))
    # Recessed top lid rim
    add_cyl(bm_wood, 0.25, 0.25, 0.03, segs=16, pos=(0, 0, 0.87))
    # Individual stave relief ribs around barrel
    for k in range(12):
        a = k * (math.tau / 12)
        add_box(bm_wood, (0.04, 0.02, 0.84), pos=(math.sin(a) * 0.34, -math.cos(a) * 0.34, 0.45), rot=(0, 0, a))

    # 4 riveted iron bands
    for z, r in [(0.08, 0.305), (0.30, 0.358), (0.60, 0.358), (0.82, 0.305)]:
        add_cyl(bm_iron, r, r, 0.055, segs=16, pos=(0, 0, z))
        for k in range(8):
            a = k * (math.tau / 8)
            add_sphere(bm_iron, 0.014, pos=(math.sin(a) * (r + 0.008), -math.cos(a) * (r + 0.008), z), segs=6, rings=4)

    # Violet carved rune on front (-Y)
    add_box(bm_rune, (0.025, 0.02, 0.20), pos=(0.0, -0.368, 0.45), rot=(0, math.radians(24), 0))
    add_box(bm_rune, (0.025, 0.02, 0.20), pos=(0.0, -0.368, 0.45), rot=(0, math.radians(-24), 0))
    add_box(bm_rune, (0.10, 0.02, 0.022), pos=(0.0, -0.368, 0.50))

    make_obj("Barrel_Wood", bm_wood, "wood_dark", smooth=True)
    make_obj("Barrel_Iron", bm_iron, "iron", smooth=True)
    make_obj("Barrel_Rune", bm_rune, "glow_violet")


def build_bookshelf():
    # Archive bookshelf: carved frame, 4 shelves of books, cyan candle & glowing scrolls. 2.40 m
    bm_wood = bmesh.new()
    bm_stone = bmesh.new()
    bm_books_teal = bmesh.new()
    bm_books_plum = bmesh.new()
    bm_books_slate = bmesh.new()
    bm_glow = bmesh.new()

    # Back panel & side walls
    add_box(bm_wood, (1.56, 0.07, 2.28), pos=(0, 0.21, 1.18))
    for sx in (-0.75, 0.75):
        add_box(bm_wood, (0.14, 0.52, 2.28), pos=(sx, 0, 1.18), bevel=0.015)
        add_box(bm_stone, (0.18, 0.56, 0.14), pos=(sx, 0, 0.07), bevel=0.015)
    # Base plinth & heavy cornice top
    add_box(bm_stone, (1.76, 0.58, 0.14), pos=(0, 0, 0.07), bevel=0.02)
    add_box(bm_stone, (1.84, 0.62, 0.16), pos=(0, 0, 2.32), bevel=0.025)

    # 4 shelves
    shelf_zs = [0.16, 0.68, 1.22, 1.76]
    rng = random.Random(42)
    book_bms = (bm_books_teal, bm_books_plum, bm_books_slate)
    for row, sz in enumerate(shelf_zs):
        if row > 0:
            add_box(bm_wood, (1.46, 0.46, 0.05), pos=(0, 0.0, sz - 0.025))
        x = -0.64
        while x < 0.60:
            if row == 1 and x > 0.12:
                break
            if row == 2 and -0.05 < x < 0.25:
                x += 0.28
                continue
            w = rng.uniform(0.055, 0.095)
            h = rng.uniform(0.30, 0.42)
            tilt = rng.uniform(-0.08, 0.08)
            bm_b = rng.choice(book_bms)
            add_box(bm_b, (w, 0.30, h), pos=(x + w * 0.5, -0.02, sz + h * 0.5), rot=(0, tilt, 0), bevel=0.008)
            x += w + 0.014

    # Glowing cyan scroll bundle on shelf 2 (right side)
    for px, pz in [(0.26, 0.75), (0.39, 0.75), (0.52, 0.75), (0.33, 0.85), (0.46, 0.85)]:
        add_cyl(bm_glow, 0.048, 0.048, 0.30, segs=8, pos=(px, -0.02, pz), rot=(math.radians(90), 0, 0))
    # Glowing cyan candle on shelf 3
    add_cyl(bm_stone, 0.04, 0.04, 0.14, segs=8, pos=(0.10, -0.05, 1.29))
    add_sphere(bm_glow, 0.055, pos=(0.10, -0.05, 1.42), scale=(0.8, 0.8, 1.7))

    make_obj("Shelf_Wood", bm_wood, "wood_warm", uv_scale=1.1)
    make_obj("Shelf_Stone", bm_stone, "stone_dark", uv_scale=0.9)
    make_obj("Shelf_Books_Teal", bm_books_teal, "book_teal", uv_scale=1.8)
    make_obj("Shelf_Books_Plum", bm_books_plum, "book_plum", uv_scale=1.8)
    make_obj("Shelf_Books_Slate", bm_books_slate, "book_slate", uv_scale=1.8)
    make_obj("Shelf_Glow", bm_glow, "glow_cyan", smooth=True)


def build_lectern():
    # Arcane stone lectern with glowing open book. 1.20 m
    bm_stone = bmesh.new()
    bm_dark = bmesh.new()
    bm_glow = bmesh.new()

    # Stepped base
    add_box(bm_dark, (0.76, 0.64, 0.12), pos=(0, 0, 0.06), bevel=0.02)
    add_box(bm_stone, (0.62, 0.52, 0.10), pos=(0, 0, 0.16), bevel=0.02)
    # Carved hourglass pedestal
    add_cyl(bm_stone, 0.24, 0.16, 0.36, segs=4, pos=(0, 0, 0.39), rot=(0, 0, math.radians(45)))
    add_cyl(bm_stone, 0.16, 0.23, 0.36, segs=4, pos=(0, 0, 0.75), rot=(0, 0, math.radians(45)))
    # Front diamond rune inlay
    add_box(bm_glow, (0.09, 0.03, 0.09), pos=(0, -0.175, 0.56), rot=(0, math.radians(45), 0))
    # Slanted stone desk facing -Y (tilted toward viewer)
    tilt = math.radians(-24)
    add_box(bm_stone, (0.76, 0.56, 0.09), pos=(0, 0, 0.98), rot=(tilt, 0, 0), bevel=0.018)
    # Book cover + open glowing pages
    add_box(bm_dark, (0.64, 0.44, 0.04), pos=(0, -0.01, 1.04), rot=(tilt, 0, 0))
    add_box(bm_glow, (0.28, 0.38, 0.045), pos=(-0.15, -0.02, 1.08), rot=(tilt, math.radians(10), 0), bevel=0.008)
    add_box(bm_glow, (0.28, 0.38, 0.045), pos=(0.15, -0.02, 1.08), rot=(tilt, math.radians(-10), 0), bevel=0.008)

    make_obj("Lectern_Stone", bm_stone, "stone")
    make_obj("Lectern_Dark", bm_dark, "stone_dark")
    make_obj("Lectern_Book", bm_glow, "glow_page")


def build_crate():
    # Rune-sealed supply crate / chest. 0.86 m
    bm_wood = bmesh.new()
    bm_iron = bmesh.new()

    # Main chest body
    add_box(bm_wood, (1.02, 0.66, 0.52), pos=(0, 0, 0.26), bevel=0.02)
    # Slightly arched lid (bevelled box + top plank)
    add_box(bm_wood, (1.08, 0.72, 0.22), pos=(0, 0, 0.63), bevel=0.03)
    add_box(bm_wood, (1.02, 0.56, 0.10), pos=(0, 0, 0.78), bevel=0.025)

    # Heavy iron corner & center straps
    for sx in (-0.48, -0.22, 0.22, 0.48):
        add_box(bm_iron, (0.08, 0.74, 0.82), pos=(sx, 0, 0.42), bevel=0.01)
    # Rim band & front heavy padlock
    add_box(bm_iron, (1.10, 0.74, 0.065), pos=(0, 0, 0.53), bevel=0.01)
    add_box(bm_iron, (0.18, 0.07, 0.24), pos=(0, -0.37, 0.50), bevel=0.015)
    # Side handles
    for sx in (-0.54, 0.54):
        add_box(bm_iron, (0.04, 0.22, 0.05), pos=(sx, 0, 0.34))

    make_obj("Crate_Wood", bm_wood, "wood_plank")
    make_obj("Crate_Iron", bm_iron, "iron")


def build_soul_lantern():
    # Iron soul-lantern stand: 4 splayed legs, pole, ornate 3-branch candelabra with cyan flames. 2.00 m
    bm_iron = bmesh.new()
    bm_wax = bmesh.new()
    bm_glow = bmesh.new()

    # 4 curved splayed feet
    for k in range(4):
        a = math.radians(45 + k * 90)
        dx, dy = math.sin(a), -math.cos(a)
        pts = [
            (dx * 0.04, dy * 0.04, 0.34),
            (dx * 0.18, dy * 0.18, 0.22),
            (dx * 0.32, dy * 0.32, 0.08),
            (dx * 0.38, dy * 0.38, 0.02),
        ]
        add_tube(bm_iron, pts, 0.032, 0.022, sides=6)

    # Central turned pole
    add_cyl(bm_iron, 0.055, 0.036, 1.56, segs=8, pos=(0, 0, 0.84))
    for z, r in [(0.34, 0.075), (1.02, 0.065), (1.50, 0.07)]:
        add_sphere(bm_iron, r, pos=(0, 0, z), scale=(1, 1, 0.65), segs=8, rings=5)

    # Two curved scroll arms (X axis)
    for side in (-1.0, 1.0):
        arm = [
            (0.0, 0.0, 1.46),
            (side * 0.16, 0.0, 1.40),
            (side * 0.30, 0.0, 1.48),
            (side * 0.34, 0.0, 1.62),
        ]
        add_tube(bm_iron, arm, 0.026, 0.020, sides=6)
        # Candle cup + wax + flame
        add_cyl(bm_iron, 0.04, 0.075, 0.06, segs=8, pos=(side * 0.34, 0, 1.64))
        add_cyl(bm_wax, 0.032, 0.030, 0.13, segs=8, pos=(side * 0.34, 0, 1.72))
        add_sphere(bm_glow, 0.055, pos=(side * 0.34, 0, 1.85), scale=(0.8, 0.8, 1.9))

    # Center cup + taller flame
    add_cyl(bm_iron, 0.045, 0.085, 0.07, segs=8, pos=(0, 0, 1.65))
    add_cyl(bm_wax, 0.038, 0.035, 0.16, segs=8, pos=(0, 0, 1.76))
    add_sphere(bm_glow, 0.07, pos=(0, 0, 1.93), scale=(0.85, 0.85, 2.1))

    make_obj("Lantern_Iron", bm_iron, "iron", smooth=True)
    make_obj("Lantern_Wax", bm_wax, "wax", smooth=True)
    make_obj("Lantern_Flame", bm_glow, "glow_cyan", smooth=True)


def build_abyssal_tree():
    # Twisted abyssal tree: gnarled bark, spreading claw roots, cyan glowing veins. 5.00 m
    bm_bark = bmesh.new()
    bm_vein = bmesh.new()

    # Main S-curved trunk
    trunk = [
        (0.0, 0.0, 0.0),
        (0.18, -0.08, 0.9),
        (-0.16, 0.10, 1.9),
        (0.22, -0.05, 3.0),
        (0.05, 0.06, 4.0),
        (0.18, -0.04, 4.9),
    ]
    add_tube(bm_bark, trunk, 0.44, 0.10, sides=8)

    # 7 spreading gnarled roots
    for k in range(7):
        a = k * (math.tau / 7) + 0.25
        dx, dy = math.cos(a), math.sin(a)
        root_pts = [
            (dx * 0.18, dy * 0.18, 0.55),
            (dx * 0.72, dy * 0.72, 0.26),
            (dx * 1.35, dy * 1.35, 0.08),
            (dx * 1.85, dy * 1.85, 0.0),
        ]
        add_tube(bm_bark, root_pts, 0.20, 0.035, sides=6)

    # 6 crooked forked branches
    branches = [
        [(0.12, -0.04, 2.5), (0.85, -0.25, 3.3), (1.55, -0.10, 4.2), (1.95, -0.35, 4.95)],
        [(0.85, -0.25, 3.3), (1.30, 0.35, 3.9), (1.65, 0.65, 4.6)],
        [(-0.05, 0.08, 2.8), (-0.85, 0.20, 3.6), (-1.55, -0.12, 4.4), (-1.85, -0.25, 4.95)],
        [(-0.85, 0.20, 3.6), (-1.20, 0.75, 4.3), (-1.40, 1.05, 4.85)],
        [(0.14, -0.02, 3.3), (0.45, 0.75, 4.1), (0.75, 1.25, 4.9)],
        [(0.08, 0.02, 3.6), (-0.30, -0.70, 4.3), (-0.45, -1.15, 4.9)],
    ]
    for br in branches:
        add_tube(bm_bark, br, 0.14, 0.025, sides=5)

    # Glowing cyan veins winding up the trunk and into two main roots/branches
    vein1 = [
        (0.05, -0.44, 0.12),
        (0.24, -0.36, 0.95),
        (-0.08, -0.20, 1.95),
        (0.26, -0.26, 3.0),
        (0.88, -0.32, 3.35),
        (1.52, -0.18, 4.2),
    ]
    vein2 = [
        (-0.35, -0.25, 0.10),
        (-0.14, -0.34, 1.1),
        (-0.24, -0.15, 2.2),
        (-0.82, 0.06, 3.55),
    ]
    add_tube(bm_vein, vein1, 0.055, 0.015, sides=5)
    add_tube(bm_vein, vein2, 0.045, 0.014, sides=5)

    make_obj("Tree_Bark", bm_bark, "bark", smooth=True)
    make_obj("Tree_Veins", bm_vein, "glow_cyan", smooth=True)


def build_shadow_bush():
    # Thorny shadow bush: tangled black thorn stems + glowing violet leaves. 1.00 m
    bm_thorn = bmesh.new()
    bm_leaf = bmesh.new()

    rng = random.Random(77)
    # Core dark mound
    add_rock(bm_thorn, 0.36, pos=(0, 0, 0.22), scale=(1.2, 1.2, 0.65), seed=7)
    for k in range(14):
        a = k * (math.tau / 14) + rng.uniform(-0.15, 0.15)
        dx, dy = math.cos(a), math.sin(a)
        tw = rng.uniform(-0.35, 0.35)
        tx, ty = math.cos(a + tw), math.sin(a + tw)
        h = rng.uniform(0.75, 1.02)
        r_out = rng.uniform(0.45, 0.72)
        pts = [
            (dx * 0.08, dy * 0.08, 0.04),
            (dx * r_out * 0.5, dy * r_out * 0.5, h * 0.45),
            (tx * r_out * 0.85, ty * r_out * 0.85, h * 0.82),
            (tx * r_out, ty * r_out, h),
        ]
        add_tube(bm_thorn, pts, 0.045, 0.010, sides=5)
        # Violet leaves/buds along upper stem
        for p_idx in (2, 3):
            lp = Vector(pts[p_idx])
            add_sphere(bm_leaf, 0.055, pos=(lp.x, lp.y, lp.z), scale=(1.3, 0.6, 0.8), segs=6, rings=4, rot=(0, 0, a))

    make_obj("Bush_Thorns", bm_thorn, "thorn", smooth=True)
    make_obj("Bush_Leaves", bm_leaf, "glow_violet", smooth=True)


def build_rune_moss():
    # Glowing rune-moss shrub: layered mossy mounds + glowing cyan rune-spores. 0.50 m
    bm_moss = bmesh.new()
    bm_glow = bmesh.new()

    mounds = [
        ((0.0, 0.0, 0.16), (0.62, 0.58, 0.32), 11),
        ((0.36, -0.18, 0.12), (0.42, 0.40, 0.24), 12),
        ((-0.36, 0.12, 0.11), (0.40, 0.38, 0.22), 13),
        ((0.10, 0.32, 0.10), (0.36, 0.34, 0.20), 14),
        ((-0.18, -0.30, 0.09), (0.32, 0.32, 0.18), 15),
    ]
    for pos, scl, sd in mounds:
        add_rock(bm_moss, 0.85, pos=pos, scale=scl, seed=sd)

    # Small glowing cyan mushroom caps & spore dots
    spores = [
        (0.08, -0.14, 0.42, 0.06),
        (-0.22, -0.18, 0.32, 0.05),
        (0.38, -0.22, 0.30, 0.055),
        (0.24, 0.12, 0.36, 0.05),
        (-0.34, 0.16, 0.28, 0.048),
        (0.04, 0.34, 0.26, 0.045),
        (-0.08, 0.04, 0.46, 0.065),
        (0.50, -0.02, 0.20, 0.042),
    ]
    for x, y, z, r in spores:
        add_cyl(bm_moss, r * 0.35, r * 0.25, 0.08, segs=6, pos=(x, y, z - 0.04))
        add_sphere(bm_glow, r, pos=(x, y, z), scale=(1.2, 1.2, 0.7), segs=8, rings=5)

    make_obj("Moss_Body", bm_moss, "moss", smooth=True)
    make_obj("Moss_Spores", bm_glow, "glow_cyan", smooth=True)


def build_vine_archway():
    # Shattered vine archway: stacked weathered blocks, round arch, rubble, creeping vines. 3.60 m
    bm_stone = bmesh.new()
    bm_vine = bmesh.new()
    bm_moss = bmesh.new()

    rng = random.Random(21)
    # Left & right stone piers
    for side in (-1.0, 1.0):
        for k in range(4):
            jog = rng.uniform(-0.04, 0.04)
            w = 0.62 - 0.04 * (k % 2)
            add_box(bm_stone, (w, 0.72, 0.62), pos=(side * 1.18 + jog, 0, 0.31 + k * 0.63), bevel=0.03)
    # 7 arch voussoirs + keystone
    for k in range(7):
        ang = math.radians(180.0 - k * 30.0)
        px = math.cos(ang) * 1.18
        pz = 2.58 + math.sin(ang) * 0.88
        rz = ang - math.pi * 0.5
        h = 0.56 if k == 3 else 0.46
        add_box(bm_stone, (0.60, 0.74, h), pos=(px, 0, pz), rot=(0, -rz, 0), bevel=0.03)

    # Fallen masonry chunks at base
    add_box(bm_stone, (0.52, 0.48, 0.38), pos=(-0.72, -0.62, 0.19), rot=(0.12, 0.22, 0.4), bevel=0.025)
    add_box(bm_stone, (0.44, 0.42, 0.34), pos=(1.55, -0.35, 0.17), rot=(-0.1, -0.15, -0.3), bevel=0.025)

    # Creeping vines
    vine_l = [(-1.55, -0.25, 0.0), (-0.92, -0.38, 0.85), (-1.45, -0.38, 1.75), (-0.95, -0.38, 2.65), (-0.35, -0.40, 3.40), (0.35, -0.38, 3.55)]
    vine_r = [(1.55, -0.25, 0.0), (0.96, -0.38, 0.95), (1.46, -0.38, 1.95), (1.02, -0.38, 2.85)]
    add_tube(bm_vine, vine_l, 0.065, 0.025, sides=5)
    add_tube(bm_vine, vine_r, 0.065, 0.025, sides=5)

    # Moss caps on arch top
    for pos, scl in [((-0.55, -0.05, 3.38), (0.45, 0.35, 0.16)), ((0.45, 0.05, 3.42), (0.42, 0.34, 0.15)), ((-1.20, -0.10, 2.85), (0.32, 0.30, 0.14))]:
        add_rock(bm_moss, 0.8, pos=pos, scale=scl, seed=int(abs(pos[0] * 100)))

    make_obj("Arch_Stone", bm_stone, "stone_moss")
    make_obj("Arch_Vines", bm_vine, "vine", smooth=True)
    make_obj("Arch_Moss", bm_moss, "moss", smooth=True)


def build_waystone():
    # Runic waystone obelisk: stepped plinth, tapered stone, glowing cyan runes on front (-Y), vines. 2.65 m
    bm_stone = bmesh.new()
    bm_vine = bmesh.new()
    bm_glow = bmesh.new()

    add_box(bm_stone, (1.04, 1.04, 0.24), pos=(0, 0, 0.12), bevel=0.03)
    # Tapered 4-sided obelisk shaft + pyramidal tip
    add_cyl(bm_stone, 0.52, 0.34, 2.02, segs=4, pos=(0, 0, 1.24), rot=(0, 0, math.radians(45)))
    add_cyl(bm_stone, 0.34, 0.02, 0.40, segs=4, pos=(0, 0, 2.45), rot=(0, 0, math.radians(45)))

    # Glowing carved runes on front (-Y) face (tilted to match obelisk taper)
    slope = math.radians(-3.6)
    for sx in (-0.11, 0.11):
        add_box(bm_glow, (0.045, 0.025, 1.15), pos=(sx, -0.315, 1.25), rot=(slope, 0, 0))
    for rz, rot_y in [(0.86, 0.4), (1.24, -0.35), (1.62, 0.35)]:
        y_off = -0.335 + (rz - 0.86) * 0.062
        add_box(bm_glow, (0.24, 0.025, 0.04), pos=(0, y_off, rz), rot=(slope, rot_y, 0))

    # Wrapping vines around lower half
    vine = [
        (-0.56, -0.25, 0.05),
        (-0.36, -0.40, 0.42),
        (0.32, -0.39, 0.65),
        (0.42, 0.10, 0.95),
        (-0.22, 0.38, 1.25),
    ]
    add_tube(bm_vine, vine, 0.05, 0.022, sides=5)

    make_obj("Waystone_Stone", bm_stone, "stone_moss")
    make_obj("Waystone_Vines", bm_vine, "vine", smooth=True)
    make_obj("Waystone_Runes", bm_glow, "glow_cyan")


def build_stone_pillar(broken=False):
    # Abyssal stone pillar: runic base, recessed Gothic shaft, capital (or jagged break), spiraling vines. 4.50 m
    bm_stone = bmesh.new()
    bm_dark = bmesh.new()
    bm_vine = bmesh.new()
    bm_glow = bmesh.new()

    total_h = 2.65 if broken else 4.50
    # Stepped base plinth
    add_box(bm_dark, (1.16, 1.16, 0.22), pos=(0, 0, 0.11), bevel=0.025)
    add_box(bm_stone, (1.02, 1.02, 0.42), pos=(0, 0, 0.43), bevel=0.025)
    # Glowing cyan runes on front (-Y) and sides of base
    for rz_deg in (0, 90, 270):
        ang = math.radians(rz_deg)
        px, py = math.sin(ang) * 0.52, -math.cos(ang) * 0.52
        add_box(bm_glow, (0.04, 0.02, 0.22), pos=(px, py, 0.43), rot=(0, 0, ang))
        add_box(bm_glow, (0.16, 0.02, 0.035), pos=(px, py, 0.48), rot=(0, 0.35, ang))
        add_box(bm_glow, (0.14, 0.02, 0.035), pos=(px, py, 0.38), rot=(0, -0.35, ang))

    shaft_top = total_h if broken else (total_h - 0.44)
    shaft_h = shaft_top - 0.64
    # Main shaft + 4 corner pilasters (gives recessed Gothic panel look)
    add_box(bm_dark, (0.72, 0.72, shaft_h), pos=(0, 0, 0.64 + shaft_h * 0.5))
    for sx in (-0.34, 0.34):
        for sy in (-0.34, 0.34):
            add_box(bm_stone, (0.18, 0.18, shaft_h), pos=(sx, sy, 0.64 + shaft_h * 0.5), bevel=0.015)

    if broken:
        # Jagged fractured top chunks
        add_rock(bm_stone, 0.36, pos=(0.14, -0.10, shaft_top + 0.05), scale=(1.1, 0.9, 1.2), seed=31)
        add_rock(bm_stone, 0.28, pos=(-0.18, 0.14, shaft_top - 0.06), scale=(0.9, 1.1, 0.9), seed=32)
    else:
        # Capital
        add_box(bm_stone, (0.96, 0.96, 0.18), pos=(0, 0, total_h - 0.35), bevel=0.02)
        add_box(bm_stone, (1.12, 1.12, 0.26), pos=(0, 0, total_h - 0.13), bevel=0.03)

    # Spiraling thorny vine around shaft
    vine_pts = []
    steps = 12
    turns = shaft_h / 1.25
    for k in range(steps):
        t = k / (steps - 1)
        a = t * turns * math.tau
        vine_pts.append((math.sin(a) * 0.47, -math.cos(a) * 0.47, 0.55 + t * shaft_h * 0.88))
    add_tube(bm_vine, vine_pts, 0.058, 0.026, sides=5)

    make_obj("Pillar_Stone", bm_stone, "stone_moss")
    make_obj("Pillar_Dark", bm_dark, "stone_dark")
    make_obj("Pillar_Vines", bm_vine, "vine", smooth=True)
    make_obj("Pillar_Runes", bm_glow, "glow_cyan")


def build_iron_door():
    # Jagged iron-bound door in stone arch frame. 3.60 m tall, 2.80 m wide
    bm_stone = bmesh.new()
    bm_wood = bmesh.new()
    bm_iron = bmesh.new()
    bm_moss = bmesh.new()

    # Stone arch frame
    for side in (-1.0, 1.0):
        for k in range(4):
            add_box(bm_stone, (0.52, 0.72, 0.66), pos=(side * 1.14, 0, 0.33 + k * 0.67), bevel=0.03)
    for k in range(7):
        ang = math.radians(180.0 - k * 30.0)
        px = math.cos(ang) * 1.14
        pz = 2.66 + math.sin(ang) * 0.66
        add_box(bm_stone, (0.56, 0.74, 0.44), pos=(px, 0, pz), rot=(0, -(ang - math.pi * 0.5), 0), bevel=0.03)

    # Vertical wooden planks
    for i in range(7):
        px = -0.78 + i * 0.26
        h = 3.12 - abs(px) * 0.42
        add_box(bm_wood, (0.24, 0.18, h), pos=(px, -0.02, h * 0.5), bevel=0.012)

    # Jagged iron hinge straps & rivets on front (-Y)
    for z in (0.52, 1.48, 2.38):
        add_box(bm_iron, (1.74, 0.06, 0.14), pos=(0, -0.13, z), bevel=0.01)
        for rx in (-0.70, -0.35, 0.0, 0.35, 0.70):
            add_sphere(bm_iron, 0.028, pos=(rx, -0.165, z), segs=6, rings=4)
    # Iron ring handle on right side
    add_box(bm_iron, (0.18, 0.06, 0.22), pos=(0.56, -0.14, 1.32), bevel=0.015)
    add_cyl(bm_iron, 0.075, 0.075, 0.03, segs=10, pos=(0.56, -0.18, 1.24), rot=(math.radians(90), 0, 0))

    # Moss patches on frame
    add_rock(bm_moss, 0.35, pos=(-0.75, -0.15, 3.25), scale=(1.2, 0.8, 0.5), seed=51)
    add_rock(bm_moss, 0.30, pos=(0.95, -0.15, 2.85), scale=(0.9, 0.8, 0.6), seed=52)

    make_obj("Door_Frame", bm_stone, "stone_moss")
    make_obj("Door_Wood", bm_wood, "wood_warm")
    make_obj("Door_Iron", bm_iron, "iron_edge")
    make_obj("Door_Moss", bm_moss, "moss", smooth=True)


def build_brazier():
    # Glowing cyan brazier: forged iron bowl on buttressed pedestal + glowing ember bed. 1.05 m
    bm_iron = bmesh.new()
    bm_edge = bmesh.new()
    bm_glow = bmesh.new()

    # Octagonal stepped base
    add_cyl(bm_iron, 0.52, 0.44, 0.16, segs=8, pos=(0, 0, 0.08))
    add_cyl(bm_iron, 0.36, 0.30, 0.46, segs=8, pos=(0, 0, 0.39))
    # Flared cauldron bowl
    add_cyl(bm_iron, 0.36, 0.52, 0.34, segs=8, pos=(0, 0, 0.79))
    add_cyl(bm_edge, 0.55, 0.55, 0.08, segs=8, pos=(0, 0, 0.99))
    # 4 vertical iron buttress ribs
    for k in range(4):
        a = math.radians(45 + k * 90)
        dx, dy = math.sin(a), -math.cos(a)
        add_box(bm_edge, (0.10, 0.14, 0.84), pos=(dx * 0.43, dy * 0.43, 0.56), rot=(0, 0, a), bevel=0.015)
    # Glowing cyan soul-coal bed inside bowl
    add_sphere(bm_glow, 0.38, pos=(0, 0, 0.96), scale=(1.0, 1.0, 0.32), segs=10, rings=6)

    make_obj("Brazier_Iron", bm_iron, "iron", smooth=True)
    make_obj("Brazier_Rim", bm_edge, "iron_edge")
    make_obj("Brazier_Embers", bm_glow, "glow_cyan", smooth=True)


def build_dragon_statue():
    # Horned dragon statue crouched on runic plinth, folded wings, facing -Y. 2.60 m
    bm_stone = bmesh.new()
    bm_dark = bmesh.new()
    bm_glow = bmesh.new()

    # Carved plinth
    add_box(bm_dark, (1.44, 1.24, 0.78), pos=(0, 0, 0.39), bevel=0.03)
    add_box(bm_stone, (1.54, 1.34, 0.12), pos=(0, 0, 0.84), bevel=0.025)
    # Cyan rune on plinth front (-Y)
    add_box(bm_glow, (0.32, 0.025, 0.12), pos=(0, -0.625, 0.45))

    # Crouched muscular torso
    add_sphere(bm_stone, 0.44, pos=(0, 0.08, 1.38), scale=(0.88, 1.05, 1.15), segs=12, rings=8, rot=(math.radians(-18), 0, 0))
    # Glowing chest glyph
    add_box(bm_glow, (0.14, 0.03, 0.18), pos=(0, -0.34, 1.44), rot=(math.radians(-14), 0, 0))

    # Haunches, forelegs & claws
    for side in (-1.0, 1.0):
        add_sphere(bm_stone, 0.28, pos=(side * 0.36, 0.24, 1.16), scale=(0.75, 1.15, 1.05), segs=10, rings=6)
        add_cyl(bm_stone, 0.10, 0.12, 0.54, segs=8, pos=(side * 0.25, -0.28, 1.18), rot=(math.radians(8), 0, 0))
        add_box(bm_stone, (0.20, 0.28, 0.10), pos=(side * 0.25, -0.36, 0.94), bevel=0.02)
        # Swept-back folded bat wings
        wing_arm = [
            (side * 0.26, 0.18, 1.56),
            (side * 0.56, 0.34, 2.15),
            (side * 0.72, 0.42, 2.52),
        ]
        add_tube(bm_stone, wing_arm, 0.085, 0.04, sides=6)
        # Wing membrane plate
        add_box(bm_dark, (0.07, 0.78, 1.05), pos=(side * 0.54, 0.30, 1.88), rot=(math.radians(-12), math.radians(side * 20), math.radians(side * -14)), bevel=0.015)

    # Neck, horned dragon head & snout facing -Y
    add_cyl(bm_stone, 0.18, 0.14, 0.42, segs=8, pos=(0, -0.14, 1.82), rot=(math.radians(-22), 0, 0))
    add_sphere(bm_stone, 0.22, pos=(0, -0.26, 2.04), scale=(0.88, 1.15, 0.85), segs=10, rings=6)
    add_box(bm_stone, (0.20, 0.34, 0.16), pos=(0, -0.46, 1.98), bevel=0.03)
    # Glowing cyan eyes
    for side in (-1.0, 1.0):
        add_sphere(bm_glow, 0.032, pos=(side * 0.11, -0.40, 2.08), segs=6, rings=4)
        # Swept back horns
        horn = [
            (side * 0.11, -0.20, 2.16),
            (side * 0.22, -0.02, 2.40),
            (side * 0.26, 0.20, 2.60),
        ]
        add_tube(bm_stone, horn, 0.055, 0.015, sides=6)

    # Curled tail wrapping around plinth back & right side
    tail = [
        (0.0, 0.45, 0.98),
        (0.42, 0.52, 0.96),
        (0.60, 0.18, 0.95),
        (0.54, -0.22, 0.95),
    ]
    add_tube(bm_stone, tail, 0.12, 0.035, sides=6)

    make_obj("Dragon_Stone", bm_stone, "stone_dragon", smooth=True, uv_scale=1.8)
    make_obj("Dragon_Dark", bm_dark, "stone_dark", uv_scale=1.0)
    make_obj("Dragon_Glow", bm_glow, "glow_cyan")


def build_rubble():
    # Cracked rubble cluster: broken arch piece, fallen slabs, faceted rocks, roots, cyan glints. 0.80 m
    bm_stone = bmesh.new()
    bm_vine = bmesh.new()
    bm_glow = bmesh.new()

    rocks = [
        ((-0.48, -0.18, 0.16), (0.52, 0.42, 0.34), 61),
        ((0.46, 0.12, 0.14), (0.48, 0.44, 0.30), 62),
        ((0.02, -0.50, 0.11), (0.36, 0.34, 0.24), 63),
        ((0.20, 0.54, 0.12), (0.40, 0.36, 0.26), 64),
    ]
    for pos, scl, sd in rocks:
        add_rock(bm_stone, 0.72, pos=pos, scale=scl, seed=sd)

    # Broken fallen pillar slab & shattered arch fragment
    add_box(bm_stone, (1.06, 0.38, 0.30), pos=(0.06, 0.02, 0.30), rot=(0.18, -0.45, 0.55), bevel=0.025)
    add_box(bm_stone, (0.36, 0.34, 0.78), pos=(-0.34, 0.32, 0.40), rot=(0.0, 0.32, 0.25), bevel=0.025)

    # Tangled dark roots
    for k in range(3):
        a = math.radians(35 + k * 120)
        dx, dy = math.cos(a), math.sin(a)
        add_tube(bm_vine, [(0, 0, 0.22), (dx * 0.55, dy * 0.55, 0.12), (dx * 1.05, dy * 1.05, 0.02)], 0.05, 0.018, sides=5)

    # Cyan soul-wisp glints
    for pos in [(0.30, -0.38, 0.28), (-0.22, 0.46, 0.34), (0.58, -0.14, 0.18)]:
        add_sphere(bm_glow, 0.045, pos=pos, scale=(0.9, 0.9, 1.5), segs=6, rings=4)

    make_obj("Rubble_Stone", bm_stone, "stone_moss")
    make_obj("Rubble_Vines", bm_vine, "vine", smooth=True)
    make_obj("Rubble_Glints", bm_glow, "glow_cyan", smooth=True)


PROPS = [
    ("barrel", build_barrel),
    ("bookshelf", build_bookshelf),
    ("lectern", build_lectern),
    ("crate", build_crate),
    ("soul_lantern", build_soul_lantern),
    ("abyssal_tree", build_abyssal_tree),
    ("shadow_bush", build_shadow_bush),
    ("rune_moss", build_rune_moss),
    ("vine_archway", build_vine_archway),
    ("waystone", build_waystone),
    ("stone_pillar", lambda: build_stone_pillar(False)),
    ("stone_pillar_broken", lambda: build_stone_pillar(True)),
    ("iron_door", build_iron_door),
    ("brazier", build_brazier),
    ("dragon_statue", build_dragon_statue),
    ("rubble", build_rubble),
]


def export_all():
    stats = []
    for prop_id, fn in PROPS:
        clear_scene()
        fn()
        tris = 0
        max_z = 0.0
        for obj in bpy.context.scene.objects:
            if obj.type == 'MESH':
                tris += sum(len(p.vertices) - 2 for p in obj.data.polygons)
                for corner in obj.bound_box:
                    wc = obj.matrix_world @ Vector(corner)
                    max_z = max(max_z, wc.z)
        out_path = os.path.join(OUT_DIR, f"{prop_id}.glb")
        bpy.ops.export_scene.gltf(
            filepath=out_path,
            export_format='GLB',
            export_apply=True,
            export_texcoords=True,
            export_normals=True,
            export_materials='EXPORT',
        )
        size_kb = os.path.getsize(out_path) / 1024.0
        stats.append((prop_id, tris, max_z, size_kb))
        print(f"[PROP] {prop_id}.glb | tris={tris} | height={max_z:.2f}m | size={size_kb:.1f} KB")
    return stats


def render_gallery():
    clear_scene()
    # Arrange all 16 props in a 4x4 grid facing -Y (staggered rows so back row is unobstructed)
    cols = 4
    spacing_x = 4.6
    spacing_y = 5.4
    for idx, (prop_id, _) in enumerate(PROPS):
        col = idx % cols
        row = idx // cols
        stagger = 1.6 if row == 3 else (0.0 if row % 2 == 0 else -0.4)
        x = (col - 1.5) * spacing_x + stagger
        y = (row - 1.5) * spacing_y
        before = set(bpy.context.scene.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(OUT_DIR, f"{prop_id}.glb"))
        after = set(bpy.context.scene.objects) - before
        slot = bpy.data.objects.new(f"Slot_{prop_id}", None)
        bpy.context.scene.collection.objects.link(slot)
        for o in after:
            if o.parent is None:
                o.parent = slot
        slot.location = (x, y, 0.0)

    # Dark dungeon floor
    bpy.ops.mesh.primitive_plane_add(size=44.0, location=(0.0, 0.0, 0.0))
    plane = bpy.context.active_object
    pmat = bpy.data.materials.new("GalleryFloor")
    pmat.use_nodes = True
    bsdf = pmat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (0.04, 0.06, 0.08, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.88
    plane.data.materials.append(pmat)

    scene = bpy.context.scene
    scene.render.engine = 'BLENDER_EEVEE'
    scene.render.resolution_x = 1600
    scene.render.resolution_y = 1000

    world = bpy.data.worlds.new("GalleryWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    bg.inputs[0].default_value = (0.04, 0.06, 0.08, 1.0)
    bg.inputs[1].default_value = 1.1

    key_data = bpy.data.lights.new("Key", type='SUN')
    key_data.energy = 3.2
    key_data.color = (0.85, 0.94, 1.0)
    key = bpy.data.objects.new("Key", key_data)
    scene.collection.objects.link(key)
    key.rotation_euler = (math.radians(42), math.radians(15), math.radians(-28))

    fill_data = bpy.data.lights.new("Fill", type='AREA')
    fill_data.energy = 700.0
    fill_data.size = 14.0
    fill_data.color = (0.30, 0.85, 0.90)
    fill = bpy.data.objects.new("Fill", fill_data)
    scene.collection.objects.link(fill)
    fill.location = (-8.0, -14.0, 9.0)
    fill.rotation_euler = (Vector((0, 0, 1.5)) - fill.location).to_track_quat('-Z', 'Y').to_euler()

    rim_data = bpy.data.lights.new("Rim", type='AREA')
    rim_data.energy = 600.0
    rim_data.size = 12.0
    rim_data.color = (0.65, 0.78, 1.0)
    rim = bpy.data.objects.new("Rim", rim_data)
    scene.collection.objects.link(rim)
    rim.location = (10.0, 14.0, 10.0)
    rim.rotation_euler = (Vector((0, 0, 1.5)) - rim.location).to_track_quat('-Z', 'Y').to_euler()

    cam_data = bpy.data.cameras.new("Cam")
    cam_data.lens = 36.0
    cam = bpy.data.objects.new("Cam", cam_data)
    scene.collection.objects.link(cam)
    cam.location = Vector((0.0, -23.5, 16.5))
    cam.rotation_euler = (Vector((0.0, 0.0, 1.2)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    scene.camera = cam

    out_png = os.path.join(PREVIEW_DIR, "e2_props_gallery.png")
    scene.render.filepath = out_png
    bpy.ops.render.render(write_still=True)
    print(f"[GALLERY] Rendered {out_png}")


def main():
    prepare_tex_cache()
    export_all()
    render_gallery()


if __name__ == "__main__":
    main()
