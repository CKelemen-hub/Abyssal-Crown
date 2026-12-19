"""Spirit Companion (Seren) Stage 2, step 13: halter bodice, open-back spirit mark,
forearm bracers, ornate belt & split flaring coat-tails, translucent spirit wisp tail,
and long swirling wind ribbons.

Run on spirit_v003.blend:
  blender --background art/characters/storm/blender/spirit_v003.blend \
      --python art/characters/storm/scripts/13_spirit_outfit_ribbons.py
Saves art/characters/storm/blender/spirit_v004.blend.
"""

import bpy
import math
import sys
import pathlib

from mathutils import Vector

HERE = pathlib.Path(__file__).resolve()
ROOT = HERE.parents[4]
sys.path.insert(0, str(ROOT / "art" / "scripts"))
sys.path.insert(0, str(HERE.parent))
import blend_io as io  # noqa: E402
import shape_utils as su  # noqa: E402
import spirit_io as sio  # noqa: E402

SHOULDER = Vector((0.142, 0.000, 1.408))
APOSE_DEG = 52.0


def build_bodice_and_mark():
    """Halter-neck sleeveless dark navy bodice with open upper back + glowing back wing mark."""
    verts, faces = [], []
    # Lower corset (closed around waist/lower back) -> upper front halter panel (open back)
    # 1. Halter collar around neck
    n_u = 14
    c_rings = []
    for z, w, df, db, cy in ((1.452, 0.062, 0.048, 0.052, 0.006), (1.482, 0.049, 0.041, 0.045, 0.007)):
        pts = []
        for k in range(n_u):
            th = 2.0 * math.pi * k / n_u
            sx, co = math.sin(th), math.cos(th)
            d = df if co >= 0 else db
            pts.append((w * su.spow(sx, 2.0), cy - d * su.spow(co, 2.0), z))
        c_rings.append(su.add_verts(verts, pts))
    su.bridge(faces, c_rings[0], c_rings[1], closed=True)

    # 2. Bodice front & sides (open at upper back above waist)
    rows = [
        # z, w, df, db, cy, half_arc_deg (180 = full closed, <180 = open back)
        (1.030, 0.130, 0.086, 0.090, 0.000, 178.0),
        (1.115, 0.106, 0.077, 0.075, 0.000, 176.0),   # waist
        (1.190, 0.122, 0.088, 0.080, 0.000, 118.0),   # open back cut starts
        (1.265, 0.136, 0.115, 0.086, 0.000, 96.0),    # bust
        (1.345, 0.118, 0.096, 0.084, 0.000, 62.0),    # halter taper
        (1.448, 0.056, 0.052, 0.052, 0.005, 48.0),    # joins collar front
    ]
    n_arc = 14
    b_rings = []
    for z, w, df, db, cy, half_deg in rows:
        pts = []
        for k in range(n_arc):
            u = -1.0 + 2.0 * k / (n_arc - 1)
            th = math.radians(u * half_deg)
            sx, co = math.sin(th), math.cos(th)
            d = df if co >= 0 else db
            pts.append((w * su.spow(sx, 2.2), cy - d * su.spow(co, 2.2), z))
        b_rings.append(su.add_verts(verts, pts))
    for a, b in zip(b_rings[:-1], b_rings[1:]):
        su.bridge(faces, a, b, closed=False)

    bodice = io.mesh_object("storm_spirit_bodice", verts, faces, "OUTFIT")
    su.recalc_normals(bodice)
    io.add_solidify(bodice, 0.005, offset=1.0)
    io.set_preview_color(bodice, (0.18, 0.20, 0.30, 1.0))

    # 3. Glowing cyan wing mark on upper back between shoulder blades
    mv, mf = [], []
    for s in (1, -1):
        su.blade(mv, mf, [
            (s * 0.006, 0.092, 1.320),
            (s * 0.032, 0.096, 1.345),
            (s * 0.064, 0.092, 1.375),
            (s * 0.088, 0.084, 1.398),
        ], width=0.022, thick=0.005, up_hint=(0, 1, 0), nseg=5, nring=4, taper_w=0.8)
        su.blade(mv, mf, [
            (s * 0.008, 0.092, 1.312),
            (s * 0.028, 0.095, 1.322),
            (s * 0.052, 0.092, 1.340),
            (s * 0.072, 0.086, 1.352),
        ], width=0.016, thick=0.004, up_hint=(0, 1, 0), nseg=4, nring=4, taper_w=0.85)
    mark = io.mesh_object("storm_spirit_back_mark", mv, mf, "ACCESSORIES")
    su.recalc_normals(mark)
    io.set_preview_color(mark, (0.28, 0.94, 0.98, 1.0))
    return bodice, mark


def build_bracers():
    """Dark forearm bracers on both arms + decorative armband on right upper arm."""
    verts, faces = [], []
    ca, sa = math.cos(math.radians(APOSE_DEG)), math.sin(math.radians(APOSE_DEG))
    fwd = Vector((0.0, -1.0, 0.0))

    for side in (1, -1):
        along = Vector((side * ca, 0.0, -sa))
        up = Vector((side * sa, 0.0, ca))
        J = Vector((side * SHOULDER.x, SHOULDER.y, SHOULDER.z))
        rings = []
        for t_, ru, rf in ((0.305, 0.035, 0.035), (0.400, 0.034, 0.034), (0.505, 0.026, 0.029), (0.545, 0.024, 0.028)):
            c = J + along * t_
            rings.append(su.add_verts(verts, su.ring(c, up, fwd, ru, rf, n=10, ex=2.1)))
        for a, b in zip(rings[:-1], rings[1:]):
            su.bridge(faces, a, b, closed=True)

    # Decorative right upper-arm band (side = -1)
    along = Vector((-ca, 0.0, -sa))
    up = Vector((-sa, 0.0, ca))
    J = Vector((-SHOULDER.x, SHOULDER.y, SHOULDER.z))
    arings = []
    for t_, ru, rf in ((0.130, 0.044, 0.044), (0.165, 0.042, 0.042)):
        arings.append(su.add_verts(verts, su.ring(J + along * t_, up, fwd, ru, rf, n=10, ex=2.0)))
    su.bridge(faces, arings[0], arings[1], closed=True)

    obj = io.mesh_object("storm_spirit_bracers", verts, faces, "ARMOUR")
    su.recalc_normals(obj)
    io.add_solidify(obj, 0.005, offset=1.0)
    io.set_preview_color(obj, (0.20, 0.22, 0.30, 1.0))
    return obj


def build_skirt_and_belt():
    """Ornate waist belt, short pleated skirt, and long split flaring dark coat-tails."""
    verts, faces = [], []
    n_u = 20

    # 1. Waist belt
    belt_rows = [
        (0.995, 0.156, 0.095, 0.110, 0.003),
        (1.040, 0.146, 0.094, 0.104, 0.002),
        (1.075, 0.136, 0.090, 0.094, 0.000),
    ]
    b_rings = []
    for z, w, df, db, cy in belt_rows:
        pts = []
        for k in range(n_u):
            th = 2.0 * math.pi * k / n_u
            sx, co = math.sin(th), math.cos(th)
            d = df if co >= 0 else db
            # Subtle V dip at front buckle
            zd = z - 0.016 * max(co, 0.0) ** 3.0
            pts.append((w * su.spow(sx, 2.2), cy - d * su.spow(co, 2.2), zd))
        b_rings.append(su.add_verts(verts, pts))
    for a, b in zip(b_rings[:-1], b_rings[1:]):
        su.bridge(faces, a, b, closed=True)

    # 2. Short pleated skirt flaring gently around hips
    s_rows = [
        (1.005, 0.152, 0.092, 0.106, 0.003, 0.000),
        (0.935, 0.175, 0.112, 0.122, 0.003, 0.006),
        (0.855, 0.205, 0.132, 0.142, 0.003, 0.010),
    ]
    n_sk = 24
    sk_rings = []
    for z, w, df, db, cy, pleat in s_rows:
        pts = []
        for k in range(n_sk):
            th = 2.0 * math.pi * k / n_sk
            sx, co = math.sin(th), math.cos(th)
            d = df if co >= 0 else db
            pl = 1.0 + pleat * 3.0 * (1 if k % 2 == 0 else -1)
            pts.append((w * pl * su.spow(sx, 2.2), cy - d * pl * su.spow(co, 2.2), z))
        sk_rings.append(su.add_verts(verts, pts))
    for a, b in zip(sk_rings[:-1], sk_rings[1:]):
        su.bridge(faces, a, b, closed=True)

    # 3. Long split flaring dark coat-tails (L and R sweeping side/back panels)
    for side in (1, -1):
        # Sweeps from hip/back outward and down to pointed tips at Z = 0.34
        p_rows = [
            # z, r_inner, r_outer, y_front, y_back
            (1.000, 0.135, 0.168, -0.025, 0.112),
            (0.840, 0.165, 0.235, -0.015, 0.140),
            (0.660, 0.185, 0.305, 0.005, 0.175),
            (0.480, 0.235, 0.365, 0.025, 0.195),
            (0.340, 0.330, 0.395, 0.055, 0.180),   # pointed flared tip
        ]
        grid = []
        for z, ri, ro, yf, yb in p_rows:
            row = []
            for i in range(5):
                t = i / 4.0  # 0 = front/outer edge, 1 = back/inner edge
                ang = math.radians(15 + 150 * t)  # wraps from side-front to back
                x = side * (ro * (1.0 - 0.35 * t) + ri * (0.35 * t))
                y = yf + (yb - yf) * t
                row.append((x, y, z))
            grid.append(su.add_verts(verts, row))
        for a, b in zip(grid[:-1], grid[1:]):
            su.bridge(faces, a, b, closed=False)

    obj = io.mesh_object("storm_spirit_skirt_belt", verts, faces, "OUTFIT")
    su.recalc_normals(obj)
    io.add_solidify(obj, 0.006, offset=1.0)
    io.set_preview_color(obj, (0.20, 0.22, 0.32, 1.0))
    return obj


def build_spirit_tail_and_ribbons():
    """Translucent glowing cyan spirit wisp tail + long swirling wind/silk ribbons."""
    # 1. Main flowing ethereal spirit wisp tail below the skirt
    tv, tf = [], []
    TAIL = [
        # z, cx, cy, rx, ry
        (0.920,  0.000, 0.005, 0.145, 0.105),
        (0.820,  0.000, 0.005, 0.160, 0.115),
        (0.700, -0.012, 0.012, 0.155, 0.112),
        (0.560, -0.032, 0.025, 0.128, 0.095),
        (0.420, -0.052, 0.042, 0.096, 0.074),
        (0.280, -0.045, 0.062, 0.065, 0.052),
        (0.165, -0.015, 0.075, 0.036, 0.030),
        (0.080,  0.025, 0.082, 0.012, 0.012),
    ]
    n_u = 16
    rings = []
    for z, cx, cy, rx, ry in TAIL:
        pts = []
        for k in range(n_u):
            th = 2.0 * math.pi * k / n_u
            sx, co = math.sin(th), math.cos(th)
            # Subtle organic wind ripple
            rip = 1.0 + 0.08 * math.sin(3.0 * th + z * 6.0)
            pts.append((cx + rx * rip * sx, cy - ry * rip * co, z))
        rings.append(su.add_verts(tv, pts))
    for a, b in zip(rings[:-1], rings[1:]):
        su.bridge(tf, a, b, closed=True)
    su.cap_ladder(tf, rings[0], flip=True)
    tip = su.add_verts(tv, [(0.045, 0.085, 0.050)])[0]
    for k in range(n_u):
        tf.append((rings[-1][k], rings[-1][(k + 1) % n_u], tip))

    tail = io.mesh_object("storm_spirit_tail", tv, tf, "OUTFIT")
    su.recalc_normals(tail)
    io.set_preview_color(tail, (0.48, 0.94, 0.96, 1.0))

    # 2. Long swirling wind/silk ribbon tendrils curving around her lower body & waist
    rv, rf = [], []
    ribbons = [
        # Right-side sweeping upward/outward wind ribbon
        [(-0.14, 0.02, 0.86), (-0.34, -0.06, 0.72), (-0.44, 0.06, 0.48), (-0.28, 0.14, 0.24)],
        # Left-side sweeping outward wind ribbon
        [(0.14, 0.02, 0.86), (0.34, -0.05, 0.70), (0.42, 0.08, 0.45), (0.24, 0.16, 0.22)],
        # Lower front-right curling wisp tendril
        [(-0.08, -0.05, 0.72), (-0.24, -0.14, 0.52), (-0.20, -0.08, 0.26), (-0.06, 0.02, 0.10)],
        # Lower front-left curling wisp tendril
        [(0.08, -0.05, 0.72), (0.25, -0.13, 0.50), (0.22, -0.04, 0.24), (0.09, 0.05, 0.12)],
        # Upper-right wind streamer curling behind arm
        [(-0.12, 0.08, 0.96), (-0.36, 0.12, 0.88), (-0.48, 0.02, 0.68), (-0.42, -0.06, 0.46)],
        # Upper-left wind streamer curling behind arm
        [(0.12, 0.08, 0.96), (0.35, 0.12, 0.86), (0.46, 0.02, 0.66), (0.38, -0.06, 0.44)],
    ]
    for pts4 in ribbons:
        su.blade(rv, rf, pts4, width=0.058, thick=0.014, up_hint=(0.0, -0.7, 0.7),
                 nseg=10, nring=6, taper_w=0.82, taper_h=0.7)

    rib = io.mesh_object("storm_spirit_ribbons", rv, rf, "ACCESSORIES")
    su.recalc_normals(rib)
    io.set_preview_color(rib, (0.34, 0.90, 0.96, 1.0))
    return tail, rib


def main():
    build_bodice_and_mark()
    build_bracers()
    build_skirt_and_belt()
    build_spirit_tail_and_ribbons()
    sio.save_spirit_next(__file__, "Seren bodice, back wing mark, bracers, belt/skirt/coat-tails, glowing spirit tail, wind ribbons")


main()
