"""Storm Stage 2, step 05: gi top, fur collar, back capelet/streamer, sash, prayer beads,
tabards, baggy martial-arts trousers, and shoes.

Run on the latest version:
  blender --background art/characters/storm/blender/storm_v004.blend \
      --python art/characters/storm/scripts/05_outfit.py
Saves storm_v005.blend.
"""

import bpy
import bmesh
import math
import sys
import pathlib

from mathutils import Vector

HERE = pathlib.Path(__file__).resolve()
ROOT = HERE.parents[4]
sys.path.insert(0, str(ROOT / "art" / "scripts"))
import blend_io as io  # noqa: E402
import shape_utils as su  # noqa: E402

CID = "storm"

SHOULDER = Vector((0.188, 0.0, 1.495))
APOSE_DEG = 45.0


def build_neck_collar():
    """High dark turtleneck neck collar dipping to a V on upper chest."""
    verts, faces = [], []
    n_u = 16
    rows = [
        # z, w, df, db, cy, v_drop_front
        (1.520, 0.095, 0.092, 0.088, 0.006, 0.055),
        (1.555, 0.074, 0.058, 0.064, 0.008, 0.012),
        (1.585, 0.060, 0.047, 0.053, 0.008, 0.000),
        (1.612, 0.056, 0.044, 0.050, 0.010, 0.000),
    ]
    rings = []
    for z, w, df, db, cy, vdrop in rows:
        pts = []
        for k in range(n_u):
            th = 2.0 * math.pi * k / n_u
            sx, co = math.sin(th), math.cos(th)
            d = df if co >= 0 else db
            zd = z - vdrop * max(co, 0.0) ** 2.2
            pts.append((w * su.spow(sx, 2.1), cy - d * su.spow(co, 2.1), zd))
        rings.append(su.add_verts(verts, pts))
    for a, b in zip(rings[:-1], rings[1:]):
        su.bridge(faces, a, b, closed=True)
    obj = io.mesh_object("storm_neck_collar", verts, faces, "OUTFIT")
    su.recalc_normals(obj)
    io.add_solidify(obj, 0.004, offset=1.0)
    io.set_preview_color(obj, (0.14, 0.14, 0.18, 1.0))
    return obj


def build_fur_collar_and_back():
    """White fur shoulder collar, dark back capelet, and long white back streamer."""
    # 1. White fur collar: ring of sculpted plump fur tufts around neck/shoulders
    verts, faces = [], []
    n_tufts = 14
    for i in range(n_tufts):
        # Wrap from front-right (-130 deg) around back (180 deg) to front-left (+130 deg)
        # Angle 0 = front (-Y), pi = back (+Y)
        ang = math.radians(-145 + 290 * i / (n_tufts - 1))
        # Skip direct front throat gap
        if abs(ang) < math.radians(48):
            continue
        sx, cy_dir = math.sin(ang), math.cos(ang)
        r_x = 0.155
        r_y = 0.115
        bx = r_x * sx
        by = 0.015 - r_y * cy_dir
        bz = 1.545 + 0.015 * max(-cy_dir, 0.0)
        # Fur tuft sweeps up and outward
        out = Vector((sx * 0.95, -cy_dir * 0.75, 0.65)).normalized()
        p0 = Vector((bx * 0.72, by * 0.75, bz - 0.025))
        p1 = Vector((bx * 0.95, by * 0.95, bz + 0.025))
        p2 = p1 + out * 0.055
        p3 = p2 + out * 0.045 + Vector((0, 0, 0.018))
        su.blade(verts, faces, [p0, p1, p2, p3], width=0.068, thick=0.044,
                 up_hint=(0, 0, 1), nseg=5, nring=6, taper_w=0.65, taper_h=0.6)

    # Inner base bolster connecting the fur collar around the shoulders
    n_u = 16
    b_rings = []
    for z, w, d_b, d_f in ((1.515, 0.162, 0.125, 0.075), (1.555, 0.178, 0.138, 0.072), (1.592, 0.150, 0.122, 0.055)):
        pts = []
        for k in range(n_u):
            # Half-ring around back & sides: -135 deg to +135 deg around +Y
            th = math.radians(45 + 270 * k / (n_u - 1))
            sx, co = math.sin(th), math.cos(th)
            d = d_f if co >= 0 else d_b
            pts.append((w * sx, 0.015 - d * co, z))
        b_rings.append(su.add_verts(verts, pts))
    for a, b in zip(b_rings[:-1], b_rings[1:]):
        su.bridge(faces, a, b, closed=False)

    fur = io.mesh_object("storm_fur_collar", verts, faces, "OUTFIT")
    su.recalc_normals(fur)
    io.set_preview_color(fur, (0.86, 0.88, 0.92, 1.0))

    # 2. Dark slate back hood/capelet sitting below the fur collar on upper back
    cv, cf = [], []
    rows = [
        # z, half_w, y_center, curve_y
        (1.535, 0.175, 0.128, -0.045),
        (1.465, 0.165, 0.135, -0.035),
        (1.385, 0.115, 0.138, -0.018),
        (1.315, 0.028, 0.135, -0.004),
    ]
    nu = 7
    grid = []
    for z, hw, yc, cy in rows:
        row = []
        for i in range(nu):
            t = -1.0 + 2.0 * i / (nu - 1)
            row.append((hw * t, yc + cy * (t * t), z))
        grid.append(su.add_verts(cv, row))
    for a, b in zip(grid[:-1], grid[1:]):
        su.bridge(cf, a, b, closed=False)
    cape = io.mesh_object("storm_back_capelet", cv, cf, "OUTFIT")
    su.recalc_normals(cape)
    io.add_solidify(cape, 0.008, offset=1.0)
    io.set_preview_color(cape, (0.24, 0.28, 0.34, 1.0))

    # 3. Long white-and-gold back streamer hanging from capelet tip down past hips
    sv, sf = [], []
    s_rows = [
        # z, half_w, y, x_drift
        (1.335, 0.036, 0.138, 0.000),
        (1.200, 0.046, 0.145, 0.002),
        (1.040, 0.058, 0.168, 0.005),   # clears beads & glutes
        (0.860, 0.072, 0.178, 0.008),
        (0.680, 0.082, 0.175, 0.010),
        (0.520, 0.068, 0.168, 0.012),
        (0.415, 0.012, 0.162, 0.014),   # pointed hem
    ]
    s_grid = []
    for z, hw, yc, xd in s_rows:
        row = []
        for i in range(5):
            t = -1.0 + 2.0 * i / 4.0
            row.append((xd + hw * t, yc - 0.010 * (t * t), z))
        s_grid.append(su.add_verts(sv, row))
    for a, b in zip(s_grid[:-1], s_grid[1:]):
        su.bridge(sf, a, b, closed=False)
    streamer = io.mesh_object("storm_back_streamer", sv, sf, "OUTFIT")
    su.recalc_normals(streamer)
    io.add_solidify(streamer, 0.006, offset=1.0)
    io.set_preview_color(streamer, (0.90, 0.89, 0.85, 1.0))
    return fur, cape, streamer


def build_gi_top():
    """Asymmetric purple martial-arts gi top (open on right chest), diagonal lapel, left sleeve."""
    verts, faces = [], []
    n_u = 16
    # Covers torso from waist (1.10) up to left shoulder (1.53), diagonally cut open on right chest
    rows = [
        (1.100, 0.142, 0.095, 0.088, 0.000, 2.3),
        (1.180, 0.154, 0.104, 0.094, 0.000, 2.3),
        (1.265, 0.176, 0.120, 0.108, 0.000, 2.5),
        (1.345, 0.192, 0.136, 0.122, 0.000, 2.6),
        (1.425, 0.196, 0.134, 0.126, 0.000, 2.6),
        (1.500, 0.180, 0.114, 0.116, 0.003, 2.5),
        (1.545, 0.140, 0.078, 0.090, 0.006, 2.3),
    ]
    # Build open wrap: from front-right diagonal edge around left side (+X) and back (+Y)
    # to right-back edge (leaving right pec & right shoulder bare for dragon-scale arm)
    n_arc = 14
    rings = []
    for ri, (z, w, df, db, cy, ex) in enumerate(rows):
        t_h = ri / (len(rows) - 1)
        # Front edge sweeps from x ~ -0.05 at waist to x ~ +0.06 at collarbone (open right chest)
        ang_start = math.radians(-22 + 52 * t_h)
        # Back edge wraps around +X (90 deg) and +Y (180 deg) to right back (~235 deg at top, ~295 at waist)
        ang_end = math.radians(305 - 70 * t_h)
        pts = []
        for k in range(n_arc):
            th = ang_start + (ang_end - ang_start) * k / (n_arc - 1)
            sx, co = math.sin(th), math.cos(th)
            d = df if co >= 0 else db
            pts.append((w * su.spow(sx, ex), cy - d * su.spow(co, ex), z))
        rings.append(su.add_verts(verts, pts))
    for a, b in zip(rings[:-1], rings[1:]):
        su.bridge(faces, a, b, closed=False)
    gi = io.mesh_object("storm_gi_top", verts, faces, "OUTFIT")
    su.recalc_normals(gi)
    io.add_solidify(gi, 0.008, offset=1.0)
    io.set_preview_color(gi, (0.28, 0.22, 0.48, 1.0))

    # Broad gold-and-cream diagonal lapel band along the front open edge
    lv, lf = [], []
    l_pts = [
        Vector((0.088, -0.092, 1.535)),
        Vector((0.065, -0.132, 1.430)),
        Vector((0.020, -0.145, 1.320)),
        Vector((-0.032, -0.128, 1.210)),
        Vector((-0.072, -0.108, 1.115)),
    ]
    l_rings = []
    for i, p in enumerate(l_pts):
        tan = (l_pts[min(i + 1, len(l_pts) - 1)] - l_pts[max(i - 1, 0)]).normalized()
        nrm = Vector((p.x * 0.4, -1.0, 0.0)).normalized()
        side = tan.cross(nrm).normalized()
        hw = 0.028 if i < 4 else 0.022
        l_rings.append(su.add_verts(lv, [
            p - side * hw - nrm * 0.005,
            p + side * hw - nrm * 0.005,
            p + side * hw + nrm * 0.010,
            p - side * hw + nrm * 0.010,
        ]))
    for a, b in zip(l_rings[:-1], l_rings[1:]):
        su.bridge(lf, a, b, closed=True)
    su.cap_ladder(lf, l_rings[0], flip=True)
    su.cap_ladder(lf, l_rings[-1], flip=False)
    lapel = io.mesh_object("storm_gi_lapel", lv, lf, "OUTFIT")
    su.recalc_normals(lapel)
    io.set_preview_color(lapel, (0.82, 0.68, 0.36, 1.0))

    # Fitted dark navy left sleeve (along left upper arm from shoulder to elbow)
    sv, sf = [], []
    ca, sa = math.cos(math.radians(APOSE_DEG)), math.sin(math.radians(APOSE_DEG))
    along = Vector((ca, 0.0, -sa))
    up = Vector((sa, 0.0, ca))
    fwd = Vector((0.0, -1.0, 0.0))
    s_rings = []
    for t_, ru, rf in ((0.06, 0.076, 0.070), (0.14, 0.064, 0.060), (0.24, 0.052, 0.052), (0.33, 0.046, 0.046)):
        c = SHOULDER + along * t_
        s_rings.append(su.add_verts(sv, su.ring(c, up, fwd, ru, rf, n=12, ex=2.1)))
    for a, b in zip(s_rings[:-1], s_rings[1:]):
        su.bridge(sf, a, b, closed=True)
    sleeve = io.mesh_object("storm_sleeve_L", sv, sf, "OUTFIT")
    su.recalc_normals(sleeve)
    io.add_solidify(sleeve, 0.005, offset=1.0)
    io.set_preview_color(sleeve, (0.18, 0.22, 0.34, 1.0))
    return gi, lapel, sleeve


def build_sash_and_beads():
    """Wide purple waist obi/sash and 12 large purple prayer beads around the hips."""
    verts, faces = [], []
    n_u = 20
    s_rows = [
        (0.995, 0.175, 0.106, 0.122, 0.004, 2.3),
        (1.050, 0.164, 0.108, 0.114, 0.002, 2.3),
        (1.115, 0.148, 0.104, 0.098, 0.000, 2.3),
        (1.162, 0.150, 0.103, 0.095, 0.000, 2.3),
    ]
    rings = []
    for z, w, df, db, cy, ex in s_rows:
        pts = []
        for k in range(n_u):
            th = 2.0 * math.pi * k / n_u
            sx, co = math.sin(th), math.cos(th)
            d = df if co >= 0 else db
            pts.append((w * su.spow(sx, ex), cy - d * su.spow(co, ex), z))
        rings.append(su.add_verts(verts, pts))
    for a, b in zip(rings[:-1], rings[1:]):
        su.bridge(faces, a, b, closed=True)
    sash = io.mesh_object("storm_sash", verts, faces, "OUTFIT")
    su.recalc_normals(sash)
    io.add_solidify(sash, 0.008, offset=1.0)
    io.set_preview_color(sash, (0.28, 0.22, 0.48, 1.0))

    # 12 large round purple prayer beads ringing the waist/hips, dipping slightly at front
    bm = bmesh.new()
    n_beads = 12
    bead_r = 0.036
    rx, ry_f, ry_b = 0.205, 0.142, 0.156
    for i in range(n_beads):
        th = 2.0 * math.pi * (i + 0.5) / n_beads
        sx, co = math.sin(th), math.cos(th)
        ry = ry_f if co >= 0 else ry_b
        bx = rx * su.spow(sx, 2.2)
        by = 0.004 - ry * su.spow(co, 2.2)
        bz = 1.005 - 0.038 * max(co, 0.0) ** 1.6
        ret = bmesh.ops.create_uvsphere(bm, u_segments=12, v_segments=8, radius=bead_r)
        bmesh.ops.translate(bm, verts=ret["verts"], vec=(bx, by, bz))

    me = bpy.data.meshes.new("storm_beads")
    bm.to_mesh(me)
    bm.free()
    io.remove_object("storm_beads")
    beads = bpy.data.objects.new("storm_beads", me)
    io.ensure_collection("ACCESSORIES").objects.link(beads)
    for p in me.polygons:
        p.use_smooth = True
    io.set_preview_color(beads, (0.36, 0.24, 0.58, 1.0))
    return sash, beads


def build_tabards():
    """Long narrow cream-white front tabard and two flared side hip panels."""
    verts, faces = [], []
    # Front tabard hanging from under the beads down to mid-shin
    f_rows = [
        # z, half_w, y, x_shift
        (1.010, 0.064, -0.122, 0.000),
        (0.860, 0.072, -0.138, 0.000),
        (0.680, 0.078, -0.140, 0.002),
        (0.500, 0.076, -0.136, 0.004),
        (0.365, 0.062, -0.130, 0.006),
        (0.305, 0.014, -0.126, 0.018),  # asymmetric pointed tip
    ]
    f_grid = []
    for z, hw, yc, xs in f_rows:
        row = []
        for i in range(5):
            t = -1.0 + 2.0 * i / 4.0
            row.append((xs + hw * t, yc + 0.012 * (t * t), z))
        f_grid.append(su.add_verts(verts, row))
    for a, b in zip(f_grid[:-1], f_grid[1:]):
        su.bridge(faces, a, b, closed=False)

    # Flared side hip-panels (L and R) draping outward over the baggy thighs
    for s in (1, -1):
        s_rows = [
            (1.010, 0.175, 0.085),
            (0.890, 0.215, 0.110),
            (0.760, 0.252, 0.125),
            (0.655, 0.268, 0.065),
        ]
        s_grid = []
        for z, rx, hy in s_rows:
            row = []
            for i in range(5):
                t = -1.0 + 2.0 * i / 4.0
                # Curve around outer hip
                x = s * (rx - 0.025 * (t * t))
                y = 0.005 + hy * t
                row.append((x, y, z))
            s_grid.append(su.add_verts(verts, row))
        for a, b in zip(s_grid[:-1], s_grid[1:]):
            su.bridge(faces, a, b, closed=False)

    obj = io.mesh_object("storm_tabards", verts, faces, "OUTFIT")
    su.recalc_normals(obj)
    io.add_solidify(obj, 0.006, offset=1.0)
    io.set_preview_color(obj, (0.90, 0.89, 0.84, 1.0))
    return obj


def build_trousers_and_shoes():
    """Baggy bloused martial-arts trousers tapering below knees + sleek dark shoes."""
    verts, faces = [], []
    HIP = (0.096, 0.000, 0.960)
    KNEE = (0.104, -0.006, 0.510)
    ANKLE = (0.114, 0.012, 0.085)

    def leg_xy(z):
        if z >= KNEE[2]:
            t = (HIP[2] - z) / (HIP[2] - KNEE[2])
            return HIP[0] + (KNEE[0] - HIP[0]) * t, HIP[1] + (KNEE[1] - HIP[1]) * t
        t = (KNEE[2] - z) / (KNEE[2] - ANKLE[2])
        return KNEE[0] + (ANKLE[0] - KNEE[0]) * t, KNEE[1] + (ANKLE[1] - KNEE[1]) * t

    # Bloused thigh silhouette -> tight tuck below knee -> fitted shin wraps
    PANT = [
        (0.950, 0.102, 0.110, 0.004, 2.2),
        (0.840, 0.116, 0.118, 0.002, 2.2),
        (0.720, 0.124, 0.122, -0.002, 2.2),   # full baggy martial-arts blouse
        (0.615, 0.114, 0.112, -0.004, 2.2),
        (0.555, 0.090, 0.092, -0.005, 2.2),   # cinch overhang above knee wrap
        (0.515, 0.059, 0.064, -0.005, 2.2),   # knee wrap top
        (0.470, 0.056, 0.060, 0.002, 2.2),
        (0.400, 0.062, 0.068, 0.013, 2.1),    # fitted calf
        (0.310, 0.054, 0.058, 0.009, 2.1),
        (0.210, 0.043, 0.046, 0.003, 2.0),
        (0.130, 0.039, 0.042, 0.000, 2.0),    # tucked into boot cuff
    ]
    n_u = 14
    for side in (1, -1):
        rings = []
        for z, w, d, dy, ex in PANT:
            cx, cy = leg_xy(z)
            cx *= side
            cy += dy
            pts = []
            for k in range(n_u):
                th = 2.0 * math.pi * k / n_u
                sx, co = math.sin(th), math.cos(th)
                # Keep inner thigh from clipping across x = 0
                px = cx + side * w * su.spow(sx, ex)
                if side == 1:
                    px = max(px, 0.006)
                else:
                    px = min(px, -0.006)
                py = cy - d * su.spow(co, ex)
                pts.append((px, py, z))
            rings.append(su.add_verts(verts, pts))
        for a, b in zip(rings[:-1], rings[1:]):
            su.bridge(faces, a, b, closed=True)
        su.cap_ladder(faces, rings[0], flip=True)
        su.cap_ladder(faces, rings[-1], flip=False)

    trousers = io.mesh_object("storm_trousers", verts, faces, "OUTFIT")
    su.recalc_normals(trousers)
    io.set_preview_color(trousers, (0.20, 0.20, 0.32, 1.0))

    # Martial-arts boots/shoes (grounded at z = 0.000)
    sv, sf = [], []
    BOOT = [
        # z, w, y_front, y_back, ex
        (0.000, 0.046, -0.155, 0.072, 2.6),   # flat sole
        (0.018, 0.049, -0.165, 0.076, 2.6),   # sole rim
        (0.048, 0.047, -0.152, 0.072, 2.4),   # vamp / instep
        (0.085, 0.042, -0.085, 0.062, 2.2),   # ankle
        (0.130, 0.044, -0.052, 0.056, 2.2),   # lower cuff
        (0.165, 0.049, -0.058, 0.060, 2.2),   # flared ankle cuff top
    ]
    nu = 12
    for side in (1, -1):
        cx = side * 0.114
        rings = []
        for z, w, yf, yb, ex in BOOT:
            cy = 0.5 * (yf + yb)
            d = 0.5 * (yb - yf)
            pts = []
            for k in range(nu):
                th = 2.0 * math.pi * k / nu
                sx, co = math.sin(th), math.cos(th)
                pts.append((cx + side * w * su.spow(sx, ex), cy - d * su.spow(co, ex), z))
            rings.append(su.add_verts(sv, pts))
        for a, b in zip(rings[:-1], rings[1:]):
            su.bridge(sf, a, b, closed=True)
        su.cap_ladder(sf, rings[0], flip=True)
        su.cap_ladder(sf, rings[-1], flip=False)

    shoes = io.mesh_object("storm_shoes", sv, sf, "OUTFIT")
    su.recalc_normals(shoes)
    io.set_preview_color(shoes, (0.24, 0.22, 0.22, 1.0))
    return trousers, shoes


def main():
    io.check_opened_latest(CID)
    build_neck_collar()
    build_fur_collar_and_back()
    build_gi_top()
    build_sash_and_beads()
    build_tabards()
    build_trousers_and_shoes()
    io.save_next(CID, __file__, "gi top, lapel, fur collar, back streamer, sash, 12 beads, tabards, trousers, shoes")


main()
