"""Build Veyrath's Void Katana in Blender 5.3 from Stitch 4-view + infused references.

References:
  - art/characters/shadow/reference/stitch_katana_4view.jpg
  - art/characters/shadow/reference/stitch_katana_infused.jpg

Outputs:
  - art/characters/shadow/weapons/katana_v001.blend
  - art/characters/shadow/weapons/textures/katana_{albedo,emission,roughness}.png
  - art/characters/shadow/weapons/previews/katana_{left,right,top,bottom,hero}.png
  - assets/characters/shadow/katana.glb
"""
import math
import os
import bmesh
import bpy
from mathutils import Vector, Matrix, Euler

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "..", ".."))
OUT_DIR = os.path.join(ROOT, "art", "characters", "shadow", "weapons")
TEX_DIR = os.path.join(OUT_DIR, "textures")
PREV_DIR = os.path.join(OUT_DIR, "previews")
GLB_PATH = os.path.join(ROOT, "assets", "characters", "shadow", "katana.glb")
BLEND_PATH = os.path.join(OUT_DIR, "katana_v001.blend")

os.makedirs(TEX_DIR, exist_ok=True)
os.makedirs(PREV_DIR, exist_ok=True)
os.makedirs(os.path.dirname(GLB_PATH), exist_ok=True)


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def set_smooth(obj: bpy.types.Object) -> None:
    for p in obj.data.polygons:
        p.use_smooth = True


def make_blade_textures() -> tuple[str, str, str]:
    """Generate 1024x512 blade albedo, crimson rune+edge emission, and roughness PNGs."""
    w, h = 1024, 512
    albedo = bpy.data.images.new("katana_blade_albedo", width=w, height=h, alpha=False)
    emissive = bpy.data.images.new("katana_blade_emission", width=w, height=h, alpha=False)
    rough = bpy.data.images.new("katana_blade_roughness", width=w, height=h, alpha=False)

    apix = [0.0] * (w * h * 4)
    epix = [0.0] * (w * h * 4)
    rpix = [0.0] * (w * h * 4)

    for y in range(h):
        v = y / float(h - 1)  # 0 = cutting edge, 1 = spine
        for x in range(w):
            u = x / float(w - 1)  # 0 = habaki base, 1 = tip
            idx = (y * w + x) * 4

            # Brushed dark obsidian steel gradient (darker at spine, slightly metallic near bevel).
            grain = math.sin(u * 95.0 + math.sin(v * 22.0) * 1.4) * 0.012
            steel_v = 0.06 + 0.05 * (1.0 - abs(v - 0.35)) + grain
            r = steel_v * 0.92
            g = steel_v * 0.95
            b = steel_v * 1.15

            # Glowing crimson cutting edge (v near 0.0..0.16, brightest near tip).
            edge_glow = max(0.0, 1.0 - v / 0.16) ** 2.2
            tip_boost = 0.7 + 0.55 * (u ** 1.6)
            edge_e = edge_glow * tip_boost

            # Crimson rune vein along the fuller (v around 0.42..0.58, u from 0.06..0.76).
            rune_e = 0.0
            if 0.06 < u < 0.78 and 0.36 < v < 0.62:
                # Organic calligraphic wave + branching ticks matching stitch_katana_4view.
                center_v = 0.48 + 0.036 * math.sin(u * 36.0) + 0.020 * math.sin(u * 83.0 + 1.2)
                dist = abs(v - center_v)
                line = max(0.0, 1.0 - dist / 0.034) ** 1.5
                # Rune cross-strokes every ~0.045 u
                glyph = max(0.0, math.sin(u * 135.0)) ** 4.0
                branch_dist = abs(v - (center_v + 0.052 * math.sin(u * 67.0)))
                branch = max(0.0, 1.0 - branch_dist / 0.022) ** 1.6 * glyph
                end_fade = min(1.0, (u - 0.06) / 0.06) * min(1.0, (0.78 - u) / 0.08)
                rune_e = min(1.0, (line * 1.05 + branch * 0.95) * end_fade)

            total_e = min(1.0, edge_e * 0.85 + rune_e * 1.15)
            # Blend crimson glow into albedo too so unlit/toon areas read red.
            r = min(1.0, r + total_e * 0.85)
            g = min(1.0, g + total_e * 0.08)
            b = min(1.0, b + total_e * 0.12)

            apix[idx] = r
            apix[idx + 1] = g
            apix[idx + 2] = b
            apix[idx + 3] = 1.0

            epix[idx] = min(1.0, total_e * 1.0)
            epix[idx + 1] = min(1.0, (edge_e * 0.14 + rune_e * 0.18))
            epix[idx + 2] = min(1.0, (edge_e * 0.16 + rune_e * 0.12))
            epix[idx + 3] = 1.0

            rg = 0.28 if v < 0.25 else 0.42
            rpix[idx] = rg
            rpix[idx + 1] = rg
            rpix[idx + 2] = rg
            rpix[idx + 3] = 1.0

    albedo.pixels.foreach_set(apix)
    emissive.pixels.foreach_set(epix)
    rough.pixels.foreach_set(rpix)

    a_path = os.path.join(TEX_DIR, "katana_albedo.png")
    e_path = os.path.join(TEX_DIR, "katana_emission.png")
    r_path = os.path.join(TEX_DIR, "katana_roughness.png")
    for img, p in [(albedo, a_path), (emissive, e_path), (rough, r_path)]:
        img.filepath_raw = p
        img.file_format = "PNG"
        img.save()
    return a_path, e_path, r_path


def make_materials(a_path: str, e_path: str, r_path: str) -> dict[str, bpy.types.Material]:
    mats = {}

    # 1. Blade material (textured dark obsidian + glowing crimson runes & edge).
    m_blade = bpy.data.materials.new("katana_blade")
    m_blade.use_nodes = True
    nt = m_blade.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Metallic"].default_value = 0.82
    bsdf.inputs["Emission Strength"].default_value = 4.2
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    tex_a = nt.nodes.new("ShaderNodeTexImage")
    tex_a.image = bpy.data.images.load(a_path)
    nt.links.new(tex_a.outputs["Color"], bsdf.inputs["Base Color"])

    tex_e = nt.nodes.new("ShaderNodeTexImage")
    tex_e.image = bpy.data.images.load(e_path)
    nt.links.new(tex_e.outputs["Color"], bsdf.inputs["Emission Color"])

    tex_r = nt.nodes.new("ShaderNodeTexImage")
    tex_r.image = bpy.data.images.load(r_path)
    tex_r.image.colorspace_settings.name = "Non-Color"
    nt.links.new(tex_r.outputs["Color"], bsdf.inputs["Roughness"])
    mats["blade"] = m_blade

    # 2. Dark obsidian armor/guard/pommel metal.
    m_obs = bpy.data.materials.new("katana_obsidian")
    m_obs.use_nodes = True
    bsdf_o = m_obs.node_tree.nodes["Principled BSDF"]
    bsdf_o.inputs["Base Color"].default_value = (0.045, 0.048, 0.068, 1.0)
    bsdf_o.inputs["Metallic"].default_value = 0.85
    bsdf_o.inputs["Roughness"].default_value = 0.34
    mats["obsidian"] = m_obs

    # 3. Wrapped dark leather hilt.
    m_hilt = bpy.data.materials.new("katana_hilt")
    m_hilt.use_nodes = True
    bsdf_h = m_hilt.node_tree.nodes["Principled BSDF"]
    bsdf_h.inputs["Base Color"].default_value = (0.032, 0.030, 0.040, 1.0)
    bsdf_h.inputs["Metallic"].default_value = 0.12
    bsdf_h.inputs["Roughness"].default_value = 0.68
    mats["hilt"] = m_hilt

    # 4. Glowing crimson crystal core & pommel gem.
    m_gem = bpy.data.materials.new("katana_gem_emissive")
    m_gem.use_nodes = True
    bsdf_g = m_gem.node_tree.nodes["Principled BSDF"]
    bsdf_g.inputs["Base Color"].default_value = (0.95, 0.08, 0.18, 1.0)
    bsdf_g.inputs["Roughness"].default_value = 0.15
    bsdf_g.inputs["Emission Color"].default_value = (1.0, 0.12, 0.22, 1.0)
    bsdf_g.inputs["Emission Strength"].default_value = 6.5
    mats["gem"] = m_gem

    return mats


def build_blade(mat: bpy.types.Material) -> bpy.types.Object:
    """Curved katana blade with beveled spine, fuller recess, razor edge, and spine notch."""
    mesh = bpy.data.meshes.new("KatanaBlade")
    bm = bmesh.new()
    uv_layer = bm.loops.layers.uv.new("UVMap")

    # Blade starts at y = 0.16 (just past guard) to y = 1.02 (0.86 m blade length).
    # Sori curve rises along +Z; cutting edge is on -Z (convex belly), spine is on +Z.
    segs = 36
    rings = []
    for i in range(segs + 1):
        t = i / float(segs)
        y = 0.15 + t * 0.87
        # Katana upward sweep (+Z increases gently, stronger near tip).
        z_curve = 0.055 * (t ** 2.15)
        # Blade height (edge to spine) tapers smoothly toward kissaki tip.
        if t < 0.84:
            width = 0.044 * (1.0 - 0.16 * t)
        else:
            tip_t = (t - 0.84) / 0.16
            width = 0.044 * (1.0 - 0.16 * 0.84) * max(0.06, 1.0 - tip_t ** 1.35)

        # Signature crescent notch on the spine around t = 0.86 (from stitch_katana_4view!).
        notch = 0.0
        if 0.82 < t < 0.89:
            nt = (t - 0.82) / 0.07
            notch = 0.011 * math.sin(nt * math.pi)

        thick = 0.0085 * (1.0 - 0.55 * (t ** 1.5))
        fuller_in = thick * 0.65

        z_edge = z_curve - width * 0.52
        z_bevel = z_curve - width * 0.22
        z_mid = z_curve + width * 0.12
        z_spine = z_curve + width * 0.48 - notch

        # 6-vertex diamond-beveled katana cross section (CCW around +Y).
        pts = [
            Vector((0.0, y, z_edge)),               # 0: razor edge
            Vector((thick * 0.72, y, z_bevel)),     # 1: right lower bevel
            Vector((fuller_in, y, z_mid)),          # 2: right fuller/ridge
            Vector((thick * 0.55, y, z_spine)),     # 3: right spine
            Vector((-thick * 0.55, y, z_spine)),    # 4: left spine
            Vector((-fuller_in, y, z_mid)),         # 5: left fuller/ridge
            Vector((-thick * 0.72, y, z_bevel)),    # 6: left lower bevel
        ]
        ring = [bm.verts.new(p) for p in pts]
        rings.append((t, ring))

    # Connect rings with quads and assign planar side UVs (u = along blade, v = edge->spine).
    v_coords = [0.0, 0.26, 0.58, 0.96, 0.96, 0.58, 0.26]
    n_ring = 7
    for i in range(segs):
        t0, r0 = rings[i]
        t1, r1 = rings[i + 1]
        for k in range(n_ring):
            kn = (k + 1) % n_ring
            f = bm.faces.new((r0[k], r0[kn], r1[kn], r1[k]))
            uvs = [
                (t0, v_coords[k]),
                (t0, v_coords[kn]),
                (t1, v_coords[kn]),
                (t1, v_coords[k]),
            ]
            for loop, uv in zip(f.loops, uvs):
                loop[uv_layer].uv = uv

    # Clean razor katana kissaki tip aligned smoothly with the spine curve.
    tip_v = bm.verts.new(Vector((0.0, 1.038, 0.059)))
    t_last, r_last = rings[-1]
    for k in range(n_ring):
        kn = (k + 1) % n_ring
        f = bm.faces.new((r_last[k], r_last[kn], tip_v))
        for loop in f.loops:
            loop[uv_layer].uv = (1.0, 0.05)

    # Base cap.
    bm.faces.new(list(reversed(rings[0][1])))

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new("KatanaBlade", mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    set_smooth(obj)
    return obj


def make_curved_spike(name: str, pts: list[tuple[float, float, float, float]], mat: bpy.types.Material) -> bpy.types.Object:
    """Loft a sharp tapered organic talon/spike along (x, y, z, radius) control points."""
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    sides = 6
    rings = []
    for i, (x, y, z, rad) in enumerate(pts):
        p = Vector((x, y, z))
        if i == 0:
            tang = (Vector(pts[1][:3]) - p).normalized()
        elif i == len(pts) - 1:
            tang = (p - Vector(pts[i - 1][:3])).normalized()
        else:
            tang = (Vector(pts[i + 1][:3]) - Vector(pts[i - 1][:3])).normalized()
        up = Vector((0, 0, 1)) if abs(tang.z) < 0.9 else Vector((1, 0, 0))
        side_a = tang.cross(up).normalized()
        side_b = tang.cross(side_a).normalized()
        ring = []
        for s in range(sides):
            ang = 2.0 * math.pi * s / sides
            # Slightly flattened diamond cross-section for dark-fantasy blades/horns.
            rx = math.cos(ang) * rad * 1.15
            ry = math.sin(ang) * rad * 0.72
            ring.append(bm.verts.new(p + side_a * rx + side_b * ry))
        rings.append(ring)

    for i in range(len(rings) - 1):
        r0, r1 = rings[i], rings[i + 1]
        for s in range(sides):
            sn = (s + 1) % sides
            bm.faces.new((r0[s], r0[sn], r1[sn], r1[s]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    set_smooth(obj)
    return obj


def build_guard_and_collar(mats: dict[str, bpy.types.Material]) -> list[bpy.types.Object]:
    """Ornate spiky dark-obsidian guard (tsuba), layered habaki collar, and glowing crimson diamond crystal."""
    objs = []

    # 1. Central sculpted diamond-bezel guard body housing the crystal (y = 0.08..0.19).
    mesh = bpy.data.meshes.new("KatanaGuardCore")
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=1.0)
    for v in bm.verts:
        v.co.x *= 0.018
        v.co.y *= 0.056
        v.co.z *= 0.032
        v.co.y += 0.125
    bm.to_mesh(mesh)
    bm.free()
    core = bpy.data.objects.new("KatanaGuardCore", mesh)
    bpy.context.collection.objects.link(core)
    core.data.materials.append(mats["obsidian"])
    set_smooth(core)
    objs.append(core)

    # 2. Bold faceted glowing crimson diamond crystal core (clearly visible from all 4 views!).
    gmesh = bpy.data.meshes.new("KatanaCrystalCore")
    gbm = bmesh.new()
    bmesh.ops.create_icosphere(gbm, subdivisions=1, radius=1.0)
    for v in gbm.verts:
        v.co.x *= 0.025
        v.co.y *= 0.033
        v.co.z *= 0.024
        v.co.y += 0.125
    gbm.to_mesh(gmesh)
    gbm.free()
    gem = bpy.data.objects.new("KatanaCrystalCore", gmesh)
    bpy.context.collection.objects.link(gem)
    gem.data.materials.append(mats["gem"])
    objs.append(gem)

    # 3. Layered spiky habaki collar gripping the blade base (y = 0.16..0.28).
    collar_pts = [
        (0.0, 0.155, 0.010, 0.024),
        (0.0, 0.210, 0.015, 0.020),
        (0.0, 0.265, 0.018, 0.012),
        (0.0, 0.305, 0.014, 0.003),
    ]
    collar = make_curved_spike("KatanaHabakiCollar", collar_pts, mats["obsidian"])
    collar.scale = (0.72, 1.0, 1.35)
    bpy.context.view_layer.update()
    objs.append(collar)

    # Glowing crimson inset plate inside the collar (matching stitch_katana_infused!).
    inset = make_curved_spike("KatanaCollarGlow", [
        (0.0, 0.172, 0.002, 0.011),
        (0.0, 0.215, 0.004, 0.010),
        (0.0, 0.250, 0.003, 0.003),
    ], mats["gem"])
    inset.scale = (1.1, 1.0, 0.85)
    objs.append(inset)

    # 4. Asymmetric spiky tsuba wing-prongs (flaring along +/-Z for Left/Right and +/-X for Top/Bottom!).
    # Upper-forward & lower-backward dragon-fang talons (Left/Right profile).
    objs.append(make_curved_spike("GuardFang_Top", [
        (0.0, 0.125, 0.022, 0.014),
        (0.0, 0.112, 0.058, 0.010),
        (0.0, 0.095, 0.096, 0.005),
        (0.0, 0.082, 0.118, 0.0015),
    ], mats["obsidian"]))
    objs.append(make_curved_spike("GuardFang_Bot", [
        (0.0, 0.130, -0.022, 0.014),
        (0.0, 0.145, -0.056, 0.010),
        (0.0, 0.165, -0.088, 0.005),
        (0.0, 0.182, -0.106, 0.0015),
    ], mats["obsidian"]))
    objs.append(make_curved_spike("GuardFang_ForeTop", [
        (0.0, 0.145, 0.018, 0.010),
        (0.0, 0.185, 0.044, 0.007),
        (0.0, 0.222, 0.058, 0.002),
    ], mats["obsidian"]))
    # Side cross-guard talons (visible in Top & Bottom views!).
    for sx, tag in [(1.0, "R"), (-1.0, "L")]:
        objs.append(make_curved_spike(f"GuardWing_{tag}", [
            (sx * 0.014, 0.125, 0.0, 0.012),
            (sx * 0.042, 0.115, 0.004, 0.008),
            (sx * 0.068, 0.102, 0.006, 0.004),
            (sx * 0.084, 0.092, 0.004, 0.0015),
        ], mats["obsidian"]))
        objs.append(make_curved_spike(f"GuardSpur_{tag}", [
            (sx * 0.014, 0.138, -0.002, 0.009),
            (sx * 0.036, 0.158, -0.004, 0.005),
            (sx * 0.052, 0.178, -0.004, 0.0015),
        ], mats["obsidian"]))

    return objs


def build_hilt_and_pommel(mats: dict[str, bpy.types.Material]) -> list[bpy.types.Object]:
    """Wrapped leather hilt (y = -0.15..0.09) with spiral metal ribs, crimson pommel band, and spiky pommel."""
    objs = []

    # 1. Ergonomic oval hilt shaft with subtle spiral wrap indentation.
    mesh = bpy.data.meshes.new("KatanaHilt")
    bm = bmesh.new()
    segs = 20
    sides = 14
    rings = []
    for i in range(segs + 1):
        t = i / float(segs)
        y = -0.155 + t * 0.255
        # Slight flare near pommel and guard.
        flare = 1.0 + 0.18 * ((t - 0.5) * 2.0) ** 2
        rx = 0.0135 * flare
        rz = 0.0175 * flare
        ring = []
        for s in range(sides):
            ang = 2.0 * math.pi * s / sides
            # Subtle diamond-wrap ridge along the grip.
            rib = 1.0 + 0.055 * math.sin(t * 28.0 + ang * 2.0)
            ring.append(bm.verts.new(Vector((math.cos(ang) * rx * rib, y, math.sin(ang) * rz * rib))))
        rings.append(ring)

    for i in range(segs):
        r0, r1 = rings[i], rings[i + 1]
        for s in range(sides):
            sn = (s + 1) % sides
            bm.faces.new((r0[s], r0[sn], r1[sn], r1[s]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    hilt = bpy.data.objects.new("KatanaHilt", mesh)
    bpy.context.collection.objects.link(hilt)
    hilt.data.materials.append(mats["hilt"])
    set_smooth(hilt)
    objs.append(hilt)

    # 2. Spiral obsidian metal collars framing the hilt (guard transition & pommel cap).
    for y_pos, sx, sz, name in [(0.082, 0.019, 0.024, "HiltCollar_Front"), (-0.135, 0.019, 0.025, "HiltCollar_Rear")]:
        cm = bpy.data.meshes.new(name)
        cbm = bmesh.new()
        bmesh.ops.create_cone(cbm, cap_ends=True, cap_tris=False, segments=10, radius1=1.0, radius2=0.82, depth=0.032)
        for v in cbm.verts:
            v.co = Vector((v.co.x * sx, v.co.z + y_pos, v.co.y * sz))
        cbm.to_mesh(cm)
        cbm.free()
        co = bpy.data.objects.new(name, cm)
        bpy.context.collection.objects.link(co)
        co.data.materials.append(mats["obsidian"])
        set_smooth(co)
        objs.append(co)

    # 3. Glowing crimson pommel band ring (clearly visible in Left/Right/Top/Bottom!).
    pm = bpy.data.meshes.new("KatanaPommelGlow")
    pbm = bmesh.new()
    bmesh.ops.create_icosphere(pbm, subdivisions=1, radius=1.0)
    for v in pbm.verts:
        v.co = Vector((v.co.x * 0.021, v.co.y * 0.016 - 0.140, v.co.z * 0.026))
    pbm.to_mesh(pm)
    pbm.free()
    pg = bpy.data.objects.new("KatanaPommelGlow", pm)
    bpy.context.collection.objects.link(pg)
    pg.data.materials.append(mats["gem"])
    objs.append(pg)

    # 4. Twin curved spiky pommel prongs flaring backward.
    objs.append(make_curved_spike("PommelProng_Top", [
        (0.0, -0.145, 0.010, 0.012),
        (0.0, -0.175, 0.026, 0.008),
        (0.0, -0.205, 0.034, 0.002),
    ], mats["obsidian"]))
    objs.append(make_curved_spike("PommelProng_Bot", [
        (0.0, -0.145, -0.010, 0.012),
        (0.0, -0.175, -0.022, 0.007),
        (0.0, -0.198, -0.024, 0.002),
    ], mats["obsidian"]))

    return objs


def setup_studio_and_render(root_obj: bpy.types.Object) -> None:
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 640
    scene.render.resolution_percentage = 100
    scene.view_settings.view_transform = "AgX"

    # Dark studio background matching stitch_katana_4view.jpg.
    world = bpy.data.worlds.new("StudioWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.045, 0.052, 0.075, 1.0)
    bg.inputs["Strength"].default_value = 0.7

    # Three-point studio lighting + subtle crimson rim.
    lights = [
        ("KeyLight", "AREA", (1.2, 0.6, 1.4), (0.0, 0.4, 0.0), 120.0, (0.92, 0.95, 1.0)),
        ("FillLight", "AREA", (-1.4, 0.3, -0.8), (0.0, 0.4, 0.0), 55.0, (0.65, 0.75, 1.0)),
        ("RimLight", "AREA", (0.2, 1.2, -1.0), (0.0, 0.4, 0.0), 85.0, (1.0, 0.28, 0.35)),
    ]
    for name, ltype, loc, target, energy, col in lights:
        ld = bpy.data.lights.new(name, type=ltype)
        ld.energy = energy
        ld.color = col
        if ltype == "AREA":
            ld.size = 1.6
        lo = bpy.data.objects.new(name, ld)
        bpy.context.collection.objects.link(lo)
        lo.location = Vector(loc)
        direction = Vector(target) - lo.location
        lo.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()

    cam_data = bpy.data.cameras.new("PreviewCam")
    cam = bpy.data.objects.new("PreviewCam", cam_data)
    bpy.context.collection.objects.link(cam)
    scene.camera = cam

    center = Vector((0.0, 0.42, 0.02))
    views = [
        ("left", "ORTHO", Vector((-1.6, 0.42, 0.02)), center, 1.42),
        ("right", "ORTHO", Vector((1.6, 0.42, 0.02)), center, 1.42),
        ("top", "ORTHO", Vector((0.0, 0.42, 1.6)), center, 1.42),
        ("hero", "PERSP", Vector((-0.78, -0.25, 0.42)), Vector((0.0, 0.36, 0.02)), 38.0),
    ]
    for vname, ctype, loc, tgt, param in views:
        cam_data.type = ctype
        if ctype == "ORTHO":
            cam_data.ortho_scale = param
        else:
            cam_data.lens = param
        cam.location = loc
        direction = tgt - loc
        up = "X" if vname == "top" else "Y"
        cam.rotation_euler = direction.to_track_quat("-Z", up).to_euler()
        scene.render.filepath = os.path.join(PREV_DIR, f"katana_{vname}.png")
        bpy.ops.render.render(write_still=True)


def main() -> None:
    clear_scene()
    a_path, e_path, r_path = make_blade_textures()
    mats = make_materials(a_path, e_path, r_path)

    root = bpy.data.objects.new("VeyrathKatana", None)
    bpy.context.collection.objects.link(root)

    parts = [build_blade(mats["blade"])]
    parts.extend(build_guard_and_collar(mats))
    parts.extend(build_hilt_and_pommel(mats))

    total_tris = 0
    for obj in parts:
        obj.parent = root
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        for p in obj.data.polygons:
            total_tris += max(1, len(p.vertices) - 2)

    print(f"Veyrath Katana built: {len(parts)} parts, {total_tris} tris")

    # Pack textures & save .blend
    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)

    # Export clean GLB (select only katana root & children)
    bpy.ops.object.select_all(action="DESELECT")
    root.select_set(True)
    for obj in parts:
        obj.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=GLB_PATH,
        export_format="GLB",
        use_selection=True,
        export_apply=True,
    )
    print(f"Exported GLB: {GLB_PATH} ({os.path.getsize(GLB_PATH)} bytes)")

    # Render EEVEE previews
    setup_studio_and_render(root)
    print("Previews rendered.")


if __name__ == "__main__":
    main()
