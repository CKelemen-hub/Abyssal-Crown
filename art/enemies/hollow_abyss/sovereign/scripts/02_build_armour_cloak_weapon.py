"""The Hollow Sovereign - Step 02: Armour, High Collar, Jacket, Spine Crest, Chest Runes,
Pauldrons, Gauntlets, Belt & Hip Tasset, Tattered Spectral Cloak, Greaves & Spectral Greatsword.

Opens: art/enemies/hollow_abyss/sovereign/blender/sovereign_v001.blend
Saves: art/enemies/hollow_abyss/sovereign/blender/sovereign_v002.blend
"""

import bpy
import bmesh
import math
import pathlib
from mathutils import Vector, Matrix, Euler

ROOT = pathlib.Path(__file__).resolve().parents[5]
BASE_DIR = ROOT / "art" / "enemies" / "hollow_abyss" / "sovereign"
BLEND_DIR = BASE_DIR / "blender"


def get_or_create_col(name):
    col = bpy.data.collections.get(name)
    if col is None:
        col = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(col)
    return col


def finalize_bmesh(bm, name, col_name, smooth=True):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    if smooth:
        for p in me.polygons:
            p.use_smooth = True
    obj = bpy.data.objects.new(name, me)
    get_or_create_col(col_name).objects.link(obj)
    return obj


def loft_rings(bm, rings, closed_ends=True):
    bm_rings = [[bm.verts.new(Vector(p)) for p in ring] for ring in rings]
    n = len(bm_rings[0])
    for i in range(len(bm_rings) - 1):
        r0, r1 = bm_rings[i], bm_rings[i + 1]
        for j in range(n):
            jn = (j + 1) % n
            try:
                bm.faces.new((r0[j], r0[jn], r1[jn], r1[j]))
            except ValueError:
                pass
    if closed_ends and len(bm_rings) >= 2:
        try:
            bm.faces.new(list(reversed(bm_rings[0])))
        except ValueError:
            pass
        try:
            bm.faces.new(bm_rings[-1])
        except ValueError:
            pass
    return bm_rings


def add_thick_surface(bm, grid, thickness=0.012, outward_ref=None):
    """Turn a 2D grid of Vector points [rows][cols] into a solid double-sided shell."""
    rows = len(grid)
    cols = len(grid[0])
    v_out = []
    v_in = []
    for r in range(rows):
        ro = []
        ri = []
        for c in range(cols):
            p = Vector(grid[r][c])
            # Estimate normal from neighbors
            p_r = Vector(grid[min(r + 1, rows - 1)][c]) - Vector(grid[max(r - 1, 0)][c])
            p_c = Vector(grid[r][min(c + 1, cols - 1)]) - Vector(grid[r][max(c - 1, 0)])
            n = p_c.cross(p_r)
            if n.length < 1e-6:
                n = Vector((0, -1, 0))
            n.normalize()
            if outward_ref is not None:
                if n.dot(p - Vector(outward_ref)) < 0:
                    n = -n
            ro.append(bm.verts.new(p + n * (thickness * 0.5)))
            ri.append(bm.verts.new(p - n * (thickness * 0.5)))
        v_out.append(ro)
        v_in.append(ri)

    for r in range(rows - 1):
        for c in range(cols - 1):
            bm.faces.new((v_out[r][c], v_out[r][c + 1], v_out[r + 1][c + 1], v_out[r + 1][c]))
            bm.faces.new((v_in[r][c + 1], v_in[r][c], v_in[r + 1][c], v_in[r + 1][c + 1]))
    # Border rims
    for c in range(cols - 1):
        bm.faces.new((v_in[0][c], v_in[0][c + 1], v_out[0][c + 1], v_out[0][c]))
        bm.faces.new((v_out[-1][c], v_out[-1][c + 1], v_in[-1][c + 1], v_in[-1][c]))
    for r in range(rows - 1):
        bm.faces.new((v_out[r][0], v_out[r + 1][0], v_in[r + 1][0], v_in[r][0]))
        bm.faces.new((v_in[r][-1], v_in[r + 1][-1], v_out[r + 1][-1], v_out[r][-1]))


def make_ellipse_ring(center, rx, ry, segs=14, rot_euler=None):
    mat = Euler(rot_euler, "XYZ").to_matrix() if rot_euler else Matrix.Identity(3)
    c = Vector(center)
    return [c + mat @ Vector((rx * math.cos(2 * math.pi * i / segs),
                              ry * math.sin(2 * math.pi * i / segs), 0.0)) for i in range(segs)]


def build_cropped_jacket_and_collar():
    """Open-front cropped obsidian jacket + dramatic high flared collar."""
    bm = bmesh.new()

    # 1) Open-front cropped jacket wrapping from back (+Y) around sides to front chest lapels
    # Angle: 0 is +Y (center back), goes +-2.45 rad toward front (-Y) leaving open chest center!
    u_steps = 18
    v_steps = 7
    z_levels = [1.48, 1.54, 1.62, 1.70, 1.78, 1.86, 1.92]
    rx_levels = [0.205, 0.215, 0.238, 0.268, 0.285, 0.295, 0.230]
    ry_levels = [0.145, 0.150, 0.165, 0.178, 0.175, 0.165, 0.135]
    open_angles = [2.42, 2.38, 2.32, 2.28, 2.36, 2.52, 2.65]  # radians from +Y

    grid = []
    for iv in range(v_steps):
        z = z_levels[iv]
        rx, ry = rx_levels[iv], ry_levels[iv]
        max_a = open_angles[iv]
        row = []
        for iu in range(u_steps):
            u = (iu / (u_steps - 1)) * 2.0 - 1.0  # -1..+1
            ang = u * max_a
            x = rx * math.sin(ang)
            y = ry * math.cos(ang) - 0.004
            # Slight downward point at center back hem
            dz = -0.025 * math.exp(-((u * 4.0) ** 2)) if iv == 0 else 0.0
            row.append(Vector((x, y, z + dz)))
        grid.append(row)
    add_thick_surface(bm, grid, thickness=0.018, outward_ref=(0.0, 0.0, 1.70))

    # 2) Dramatic high flared collar rising behind neck and flaring outward past jawline
    c_u = 16
    c_v = 5
    c_grid = []
    for iv in range(c_v):
        v = iv / (c_v - 1)
        row = []
        for iu in range(c_u):
            u = (iu / (c_u - 1)) * 2.0 - 1.0  # -1..+1
            ang = u * 2.28  # wraps from back around sides to front-chest edge
            au = abs(u)
            # Flared cone: wider & taller at upper outer wing tips
            rx = 0.135 + 0.145 * (v ** 1.15) + 0.045 * (v * (au ** 1.4))
            ry = 0.125 + 0.085 * (v ** 1.1)
            z = 1.89 + 0.255 * v + 0.032 * v * (au ** 2.0) - 0.055 * (v * (au ** 3.2))
            x = rx * math.sin(ang)
            y = ry * math.cos(ang) + 0.018 + 0.035 * v
            row.append(Vector((x, y, z)))
        c_grid.append(row)
    add_thick_surface(bm, c_grid, thickness=0.016, outward_ref=(0.0, 0.0, 1.98))

    return finalize_bmesh(bm, "sovereign_jacket_collar", "OUTFIT")


def build_back_spine_crest():
    """Articulated obsidian/bone-steel spine armour running down the center of the back."""
    bm = bmesh.new()
    # 7 overlapping spiked vertebrae plates from Z=1.92 down to Z=1.34
    for i in range(7):
        z = 1.90 - i * 0.088
        y = 0.158 - 0.008 * math.sin(i * 0.5)
        w = 0.052 - 0.003 * abs(i - 2)
        h = 0.058
        d = 0.034
        # Diamond chevron plate protruding backward (+Y)
        pts = [
            Vector((0.0, y + d, z + h * 0.45)),   # top spine tip
            Vector((w,   y - 0.008, z + h * 0.1)), # left wing
            Vector((0.0, y + d * 1.15, z - h * 0.55)),  # bottom hook tip
            Vector((-w,  y - 0.008, z + h * 0.1)), # right wing
        ]
        front_c = Vector((0.0, y - 0.018, z))
        v_ring = [bm.verts.new(p) for p in pts]
        vf = bm.verts.new(front_c)
        vb = bm.verts.new(Vector((0.0, y + d * 1.25, z)))
        for k in range(4):
            nk = (k + 1) % 4
            bm.faces.new((v_ring[k], v_ring[nk], vb))
            bm.faces.new((v_ring[nk], v_ring[k], vf))
    return finalize_bmesh(bm, "sovereign_spine_crest", "ARMOUR", smooth=False)


def build_chest_runes():
    """Glowing/dark spectral branching cracks & chest runes on his exposed pale chest."""
    bm = bmesh.new()

    def add_crack_ribbon(pts, half_w):
        rings = []
        for i, p in enumerate(pts):
            p = Vector(p)
            if i == 0:
                t = (Vector(pts[1]) - p).normalized()
            elif i == len(pts) - 1:
                t = (p - Vector(pts[i - 1])).normalized()
            else:
                t = (Vector(pts[i + 1]) - Vector(pts[i - 1])).normalized()
            nrm = Vector((0.0, -1.0, 0.0))
            side = t.cross(nrm)
            if side.length < 1e-4:
                side = Vector((1, 0, 0))
            side.normalize()
            w = half_w[i]
            rings.append([
                p + side * w + nrm * 0.006,
                p - side * w + nrm * 0.006,
                p - side * w - nrm * 0.004,
                p + side * w - nrm * 0.004,
            ])
        loft_rings(bm, rings, closed_ends=True)

    # Central sternum glowing rift + symmetrical branching pec/rib veins (matching Stitch front view)
    add_crack_ribbon(
        [(0.0, -0.162, 1.83), (0.0, -0.172, 1.75), (0.0, -0.162, 1.66), (0.0, -0.146, 1.56)],
        [0.006, 0.011, 0.008, 0.003],
    )
    for sgn in (-1.0, 1.0):
        # Upper collarbone/pec branch curving outward
        add_crack_ribbon(
            [(sgn * 0.008, -0.170, 1.76), (sgn * 0.048, -0.172, 1.79),
             (sgn * 0.095, -0.158, 1.82), (sgn * 0.125, -0.140, 1.84)],
            [0.008, 0.007, 0.006, 0.002],
        )
        # Lower pec/rib branch curving down-outward
        add_crack_ribbon(
            [(sgn * 0.008, -0.164, 1.71), (sgn * 0.052, -0.164, 1.66),
             (sgn * 0.088, -0.148, 1.60), (sgn * 0.102, -0.132, 1.53)],
            [0.007, 0.007, 0.005, 0.002],
        )

    return finalize_bmesh(bm, "sovereign_chest_runes", "ACCESSORIES", smooth=False)


def build_pauldrons_and_gauntlets():
    """Sharp flared spiked shoulder pauldrons + spiked vambraces/gauntlets on both arms."""
    objs = []

    # 1) Pauldrons (layered angular dark-slate plates flaring past deltoids)
    bm_p = bmesh.new()
    for sgn in (-1.0, 1.0):
        # Upper flared wing plate
        u_s, v_s = 7, 5
        grid = []
        for iv in range(v_s):
            v = iv / (v_s - 1)  # 0 = inner neck/collar side, 1 = sharp outer spiked tip
            row = []
            for iu in range(u_s):
                u = (iu / (u_s - 1)) * 2.0 - 1.0  # -1 = front, +1 = back
                # Arch over deltoid, flaring up & outward to a razor point
                x = sgn * (0.20 + 0.26 * v + 0.04 * (v ** 2) * (1.0 - abs(u)))
                y = u * (0.145 - 0.065 * (v ** 1.4)) + 0.012
                z = 1.945 - 0.065 * (u ** 2) + 0.035 * (v ** 1.6) - 0.085 * v * (u ** 2)
                row.append(Vector((x, y, z)))
            grid.append(row)
        add_thick_surface(bm_p, grid, thickness=0.018, outward_ref=(sgn * 0.24, 0.01, 1.72))

        # Second lower layered deltoid plate tucked underneath
        grid2 = []
        for iv in range(4):
            v = iv / 3.0
            row = []
            for iu in range(7):
                u = (iu / 6.0) * 2.0 - 1.0
                x = sgn * (0.275 + 0.145 * v)
                y = u * (0.125 - 0.035 * v) + 0.015
                z = 1.855 - 0.155 * v - 0.035 * (u ** 2)
                row.append(Vector((x, y, z)))
            grid2.append(row)
        add_thick_surface(bm_p, grid2, thickness=0.015, outward_ref=(sgn * 0.25, 0.01, 1.68))

    objs.append(finalize_bmesh(bm_p, "sovereign_pauldrons", "ARMOUR"))

    # 2) Sleeves (puffed/fitted dark fabric on upper arms) + Ornate Spiked Gauntlets/Vambraces
    bm_g = bmesh.new()
    for sgn in (-1.0, 1.0):
        sh = Vector((sgn * 0.255, 0.010, 1.845))
        el = Vector((sgn * 0.435, 0.022, 1.505))
        wr = Vector((sgn * 0.585, -0.015, 1.185))
        # Gauntlet cuff from just above elbow down to wrist
        stations = [
            (el.lerp(sh, 0.12), 0.084, 0.082),  # elbow flare rim
            (el,                0.082, 0.078),  # elbow guard
            (el.lerp(wr, 0.30), 0.082, 0.078),  # upper vambrace
            (el.lerp(wr, 0.68), 0.068, 0.064),  # mid vambrace
            (wr,                0.058, 0.052),  # wrist cuff
            (wr + (wr - el).normalized() * 0.075, 0.056, 0.038),  # backhand plate
        ]
        rings = []
        for idx, (pos, rx, ry) in enumerate(stations):
            t = (stations[min(idx + 1, len(stations) - 1)][0] - stations[max(idx - 1, 0)][0]).normalized()
            sx = Vector((0, 1, 0)).cross(t).normalized()
            sy = t.cross(sx).normalized()
            rings.append([pos + sx * (rx * math.cos(2 * math.pi * i / 12)) +
                          sy * (ry * math.sin(2 * math.pi * i / 12)) for i in range(12)])
        loft_rings(bm_g, rings, closed_ends=True)

        # Sharp upward-pointing elbow fin/spike (signature silhouette from Stitch!)
        fin_base = el + Vector((sgn * 0.065, 0.025, 0.025))
        fin_rings = [
            make_ellipse_ring(fin_base, 0.022, 0.032, 6),
            make_ellipse_ring(fin_base + Vector((sgn * 0.035, 0.022, 0.085)), 0.016, 0.022, 6),
            make_ellipse_ring(fin_base + Vector((sgn * 0.060, 0.030, 0.165)), 0.003, 0.004, 6),
        ]
        loft_rings(bm_g, fin_rings, closed_ends=True)

    objs.append(finalize_bmesh(bm_g, "sovereign_gauntlets", "ARMOUR"))
    return objs


def build_belt_tasset_and_cloak():
    """Waist belt, asymmetric layered right-hip tasset, tattered spectral coat tails & shoulder wisps."""
    objs = []

    # 1) Layered waist belt + right-hip asymmetric layered tasset (sgn = -1 is character's right)
    bm_b = bmesh.new()
    belt_rings = [
        make_ellipse_ring((0.0, -0.004, 1.27), 0.215, 0.152, 20),
        make_ellipse_ring((0.0, -0.005, 1.33), 0.212, 0.148, 20),
        make_ellipse_ring((0.0, -0.006, 1.39), 0.200, 0.142, 20),
    ]
    loft_rings(bm_b, belt_rings, closed_ends=True)

    # Asymmetric layered hip tasset on his RIGHT hip (X < 0, wraps front-right to side-right)
    for layer in range(3):
        z_top = 1.36 - layer * 0.075
        z_bot = z_top - 0.165
        rad_boost = 0.022 + layer * 0.012
        grid = []
        for iv in range(4):
            v = iv / 3.0
            row = []
            for iu in range(7):
                u = iu / 6.0  # 0 = front center-right, 1 = back right
                ang = -0.35 - u * 1.95  # radians on right side (-X)
                rx = 0.215 + rad_boost + 0.045 * v
                ry = 0.155 + rad_boost + 0.025 * v
                # Pointed diagonal drop on outer front-right corner
                drop = 0.065 * math.sin(u * math.pi) * v
                x = rx * math.sin(ang)
                y = -ry * math.cos(ang)
                z = z_top + (z_bot - z_top) * v - drop
                row.append(Vector((x, y, z)))
            grid.append(row)
        add_thick_surface(bm_b, grid, thickness=0.015, outward_ref=(0.0, 0.0, 1.20))

    objs.append(finalize_bmesh(bm_b, "sovereign_belt_tasset", "ARMOUR"))

    # 1b) Dark obsidian-trouser pelvis shorts covering Z=1.10..1.34 cleanly under belt
    bm_pel = bmesh.new()
    pel_rings = [
        make_ellipse_ring((0.0,  0.004, 1.12), 0.168, 0.128, 18),
        make_ellipse_ring((0.0,  0.002, 1.19), 0.205, 0.146, 18),
        make_ellipse_ring((0.0,  0.000, 1.26), 0.214, 0.150, 18),
        make_ellipse_ring((0.0, -0.002, 1.33), 0.206, 0.144, 18),
    ]
    loft_rings(bm_pel, pel_rings, closed_ends=True)
    objs.append(finalize_bmesh(bm_pel, "sovereign_pelvis", "OUTFIT"))

    # 2) Tattered Spectral Coat Tails / Skirt (wrapping back and sides, jagged ragged lower hem)
    bm_c = bmesh.new()
    u_steps = 25
    v_steps = 9
    grid = []
    # Jagged tatter pattern along bottom edge (matching Stitch back view!)
    tatter_depths = [
        0.12, 0.04, 0.16, 0.06, 0.02, 0.18, 0.08, 0.00, 0.14, 0.05,
        0.20, 0.09, 0.00, 0.11, 0.21, 0.07, 0.02, 0.15, 0.06, 0.00,
        0.17, 0.05, 0.13, 0.04, 0.15,
    ]
    for iv in range(v_steps):
        v = iv / (v_steps - 1)  # 0 = waist (1.31 m), 1 = jagged hem (~0.48 - 0.68 m)
        row = []
        for iu in range(u_steps):
            u = (iu / (u_steps - 1)) * 2.0 - 1.0  # -1 (right-front) through 0 (back) to +1 (left-front)
            ang = u * 2.18  # radians from +Y (center back), open in front so legs & thighs read clearly
            tatter = tatter_depths[iu]
            # Flare gracefully outward as it hangs down
            rx = 0.218 + 0.215 * (v ** 1.15)
            ry = 0.158 + 0.195 * (v ** 1.15)
            # Subtle vertical cloth pleats
            pleat = 0.018 * (v ** 1.2) * math.sin(iu * 1.45)
            x = (rx + pleat) * math.sin(ang)
            y = (ry + pleat) * math.cos(ang) + 0.020 * v
            z_end = 0.50 + tatter + 0.12 * (abs(u) ** 1.8)
            z = 1.31 + (z_end - 1.31) * v
            row.append(Vector((x, y, z)))
        grid.append(row)
    add_thick_surface(bm_c, grid, thickness=0.012, outward_ref=(0.0, 0.0, 0.90))
    objs.append(finalize_bmesh(bm_c, "sovereign_cloak_tails", "OUTFIT"))

    # 3) Graceful S-Curved Spectral Cloak Ribbons flowing from back collar/shoulders
    bm_w = bmesh.new()
    for sgn in (-1.0, 1.0):
        # Upper sweeping dark-teal spectral scarf curving smoothly behind shoulders
        r1_pts = [
            (sgn * 0.15, 0.14, 1.88),
            (sgn * 0.28, 0.24, 1.92),
            (sgn * 0.44, 0.34, 1.88),
            (sgn * 0.58, 0.40, 1.80),
            (sgn * 0.66, 0.44, 1.68),
            (sgn * 0.60, 0.48, 1.54),
        ]
        r1_w = [0.036, 0.056, 0.062, 0.052, 0.032, 0.004]
        # Lower flowing spectral drape curling behind elbows
        r2_pts = [
            (sgn * 0.14, 0.15, 1.80),
            (sgn * 0.28, 0.26, 1.66),
            (sgn * 0.42, 0.34, 1.48),
            (sgn * 0.50, 0.36, 1.28),
            (sgn * 0.46, 0.34, 1.08),
            (sgn * 0.38, 0.30, 0.92),
        ]
        r2_w = [0.032, 0.048, 0.052, 0.042, 0.024, 0.004]

        for pts, ws in ((r1_pts, r1_w), (r2_pts, r2_w)):
            rings = []
            for i, p in enumerate(pts):
                p = Vector(p)
                t = (Vector(pts[min(i + 1, len(pts) - 1)]) - Vector(pts[max(i - 1, 0)])).normalized()
                up = Vector((0, 0, 1))
                side = t.cross(up)
                if side.length < 1e-4:
                    side = Vector((1, 0, 0))
                side.normalize()
                nrm = side.cross(t).normalized()
                w = ws[i]
                th = 0.006
                rings.append([
                    p + nrm * w,
                    p + side * th,
                    p - nrm * w,
                    p - side * th,
                ])
            loft_rings(bm_w, rings, closed_ends=True)

    objs.append(finalize_bmesh(bm_w, "sovereign_spectral_wisps", "OUTFIT"))
    return objs


def build_greaves_and_boots():
    """Sharp diamond knee guards, tall obsidian greaves & pointed armoured sabatons (feet at Z=0.0)."""
    bm = bmesh.new()
    for sgn in (-1.0, 1.0):
        # 1) Full armoured greave wrapping calf/shin from Z=0.76 down to Z=0.10
        profile = [
            (0.76, sgn * 0.154, -0.012, 0.088, 0.094),
            (0.68, sgn * 0.158, -0.014, 0.092, 0.098),
            (0.54, sgn * 0.168,  0.008, 0.094, 0.100),
            (0.36, sgn * 0.178,  0.010, 0.078, 0.082),
            (0.18, sgn * 0.188,  0.006, 0.068, 0.072),
            (0.09, sgn * 0.190,  0.004, 0.064, 0.070),
        ]
        rings = [make_ellipse_ring((cx, cy, z), rx, ry, 14) for z, cx, cy, rx, ry in profile]
        loft_rings(bm, rings, closed_ends=True)

        # 2) Sharp diamond knee guard protruding forward (-Y) at Z=0.72
        kc = Vector((sgn * 0.156, -0.106, 0.725))
        k_pts = [
            kc + Vector((0.0,  0.012,  0.115)),  # tall upper knee point
            kc + Vector((0.068, 0.032, 0.010)),  # side L
            kc + Vector((0.0,  0.008, -0.095)),  # lower shin crest point
            kc + Vector((-0.068, 0.032, 0.010)), # side R
        ]
        k_front = bm.verts.new(kc + Vector((0.0, -0.034, 0.010)))
        k_back = bm.verts.new(kc + Vector((0.0,  0.036, 0.010)))
        kv = [bm.verts.new(p) for p in k_pts]
        for i in range(4):
            ni = (i + 1) % 4
            bm.faces.new((kv[i], kv[ni], k_front))
            bm.faces.new((kv[ni], kv[i], k_back))

        # 3) Pointed armoured sabaton / boot resting cleanly on Z = 0.00
        cx = sgn * 0.190
        # Loft from heel (+Y=0.075) forward to pointed armoured toe (-Y=-0.215)
        boot_stations = [
            # (y, z_bot, z_top, half_w)
            ( 0.080, 0.000, 0.115, 0.052),  # heel back
            ( 0.020, 0.000, 0.125, 0.062),  # ankle/arch
            (-0.065, 0.000, 0.095, 0.064),  # mid-foot
            (-0.145, 0.000, 0.062, 0.052),  # forefoot
            (-0.215, 0.004, 0.026, 0.014),  # sharp armoured toe tip
        ]
        b_rings = []
        for y, zb, zt, hw in boot_stations:
            zm = (zb + zt) * 0.5
            b_rings.append([
                Vector((cx - hw,       y, zb)),
                Vector((cx + hw,       y, zb)),
                Vector((cx + hw * 0.9, y, zm)),
                Vector((cx,            y, zt)),
                Vector((cx - hw * 0.9, y, zm)),
            ])
        loft_rings(bm, b_rings, closed_ends=True)

    return finalize_bmesh(bm, "sovereign_greaves_boots", "ARMOUR")


def build_spectral_greatsword():
    """Signature massive glowing spectral teal-green greatsword held in his right hand.

    Right hand grip is around (-0.585, -0.02, 1.13).
    Blade extends downward-outward & slightly forward so the full iconic crescent guard
    and 1.85 m spectral blade read dramatically in front, 3/4, and top-down game views!
    """
    bm_blade = bmesh.new()
    bm_hilt = bmesh.new()

    grip = Vector((-0.585, -0.045, 1.135))
    # Sword axis: angled outward (-X) and forward (-Y) so full blade reads cleanly above floor (Z > 0.04)
    axis = Vector((-0.26, -0.22, -0.940)).normalized()
    # Blade flat faces somewhat forward/outward so broad profile is visible from front & game cam
    side_w = Vector((0.88, -0.45, -0.12)).normalized()
    side_w = (side_w - axis * side_w.dot(axis)).normalized()
    thick_n = axis.cross(side_w).normalized()

    def pt(along, across, depth):
        return grip + axis * along + side_w * across + thick_n * depth

    # 1) Hilt grip + tall diamond pommel spire (above hand, along = -0.34 to +0.10)
    hilt_stations = [
        (-0.36, 0.004, 0.004),  # pommel sharp tip
        (-0.27, 0.038, 0.022),  # pommel diamond flare
        (-0.19, 0.020, 0.018),  # pommel base
        (-0.08, 0.022, 0.020),  # grip upper
        ( 0.02, 0.022, 0.020),  # grip hand center
        ( 0.12, 0.026, 0.024),  # grip lower into guard
    ]
    h_rings = []
    for along, w, d in hilt_stations:
        h_rings.append([
            pt(along,  w, 0),
            pt(along,  0, d),
            pt(along, -w, 0),
            pt(along,  0, -d),
        ])
    loft_rings(bm_hilt, h_rings, closed_ends=True)

    # 2) Iconic Broad Double-Crescent Winged Crossguard (bold axe-crescent blades matching Stitch!)
    hub_stations = [
        (0.06, 0.052, 0.028),
        (0.16, 0.095, 0.034),
        (0.26, 0.072, 0.026),
    ]
    hub_rings = [[pt(a, w, 0), pt(a, 0, d), pt(a, -w, 0), pt(a, 0, -d)] for a, w, d in hub_stations]
    loft_rings(bm_blade, hub_rings, closed_ends=True)

    # Broad swept crescent axe-wings left & right of hilt
    for sgn in (-1.0, 1.0):
        # Bold curved crescent blade: sweeps from upper point (-0.18) around wide belly (+0.16) to lower point (+0.44)
        crescent_profile = [
            # (along_outer, across_outer, along_inner, across_inner, depth)
            (-0.18, sgn * 0.16, -0.17, sgn * 0.15, 0.004),  # sharp upper crescent horn tip
            (-0.06, sgn * 0.24,  0.00, sgn * 0.13, 0.016),  # upper crescent flare
            ( 0.08, sgn * 0.27,  0.10, sgn * 0.07, 0.024),  # wide mid-upper guard wing
            ( 0.18, sgn * 0.23,  0.18, sgn * 0.06, 0.026),  # guard waist into hub
            ( 0.30, sgn * 0.25,  0.26, sgn * 0.10, 0.020),  # lower crescent flare
            ( 0.44, sgn * 0.16,  0.43, sgn * 0.15, 0.004),  # sharp lower crescent horn tip
        ]
        c_rings = []
        for ao, co, ai, ci, d in crescent_profile:
            am, cm = (ao + ai) * 0.5, (co + ci) * 0.5
            c_rings.append([
                pt(ao, co, 0.0),   # sharp outer curved blade edge
                pt(am, cm, d),     # bevel front ridge
                pt(ai, ci, 0.0),   # inner concave edge
                pt(am, cm, -d),    # bevel back ridge
            ])
        loft_rings(bm_blade, c_rings, closed_ends=True)

    # 3) Sleek Massive Glowing Spectral Greatsword Blade (along=0.22..1.16 m)
    blade_stations = [
        (0.20, 0.064, 0.024),
        (0.32, 0.092, 0.026),  # ornate ricasso flare
        (0.44, 0.068, 0.022),  # sleek notched waist
        (0.60, 0.076, 0.022),  # tapered mid-blade
        (0.80, 0.064, 0.018),
        (0.98, 0.046, 0.014),
        (1.09, 0.024, 0.008),
        (1.16, 0.003, 0.003),  # razor tip (cleanly above floor!)
    ]
    bl_rings = []
    for a, w, d in blade_stations:
        bl_rings.append([
            pt(a,  w, 0.0),      # sharp edge L
            pt(a,  w * 0.35, d), # bevel ridge front-L
            pt(a, -w * 0.35, d), # bevel ridge front-R
            pt(a, -w, 0.0),      # sharp edge R
            pt(a, -w * 0.35, -d),# bevel ridge back-R
            pt(a,  w * 0.35, -d),# bevel ridge back-L
        ])
    loft_rings(bm_blade, bl_rings, closed_ends=True)

    o_hilt = finalize_bmesh(bm_hilt, "sovereign_sword_hilt", "WEAPONS", smooth=False)
    o_blade = finalize_bmesh(bm_blade, "sovereign_sword_blade", "WEAPONS", smooth=False)
    return o_hilt, o_blade


def main():
    in_blend = BLEND_DIR / "sovereign_v001.blend"
    bpy.ops.wm.open_mainfile(filepath=str(in_blend))

    build_cropped_jacket_and_collar()
    build_back_spine_crest()
    build_chest_runes()
    build_pauldrons_and_gauntlets()
    build_belt_tasset_and_cloak()
    build_greaves_and_boots()
    build_spectral_greatsword()

    # Apply all transforms so every mesh has identity location/rotation/scale
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    out_blend = BLEND_DIR / "sovereign_v002.blend"
    bpy.ops.wm.save_as_mainfile(filepath=str(out_blend))

    total_tris = 0
    z_min, z_max = 1e9, -1e9
    for o in bpy.data.objects:
        if o.type == "MESH":
            tris = sum(max(len(p.vertices) - 2, 0) for p in o.data.polygons)
            total_tris += tris
            for v in o.data.vertices:
                z_min = min(z_min, v.co.z)
                z_max = max(z_max, v.co.z)
            print(f"  {o.name:28s}: {tris:5d} tris")
    print(f"SAVED {out_blend} | total_tris={total_tris} | height={z_max - z_min:.3f} m (z={z_min:.3f}..{z_max:.3f})")


if __name__ == "__main__":
    main()
