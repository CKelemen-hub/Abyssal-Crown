"""Spirit Companion (Seren) Stage 3, step 16: detailed halter bodice with collar brooch
& sweetheart trim, ornate belt with V-buckle & hip bead trim, crisp pleated skirt &
gold-trimmed split coat-tails, bracer straps, fluted spirit tail, and 6 smooth wind ribbons.

Run on spirit_v006.blend:
  blender --background art/characters/storm/blender/spirit_v006.blend \
      --python art/characters/storm/scripts/16_s3_spirit_outfit_tail_ribbons.py
Saves art/characters/storm/blender/spirit_v007.blend.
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
sys.path.insert(0, str(HERE.parent))
import blend_io as io  # noqa: E402
import shape_utils as su  # noqa: E402
import spirit_io as sio  # noqa: E402

SHOULDER = Vector((0.142, 0.000, 1.408))
APOSE_DEG = 52.0


def rebuild_bodice():
    """Detailed halter bodice with raised sweetheart bust contour and collar brooch."""
    verts, faces = [], []
    n_u = 16
    c_rings = []
    for z, w, df, db, cy in ((1.452, 0.066, 0.052, 0.056, 0.006),
                             (1.468, 0.058, 0.048, 0.051, 0.007),
                             (1.484, 0.052, 0.044, 0.048, 0.007)):
        pts = []
        for k in range(n_u):
            th = 2.0 * math.pi * k / n_u
            sx, co = math.sin(th), math.cos(th)
            d = df if co >= 0 else db
            pts.append((w * su.spow(sx, 2.0), cy - d * su.spow(co, 2.0), z))
        c_rings.append(su.add_verts(verts, pts))
    for a, b in zip(c_rings[:-1], c_rings[1:]):
        su.bridge(faces, a, b, closed=True)

    # Front halter-collar turquoise gem/brooch medallion
    b_rings = []
    for ds, r in ((-0.004, 0.009), (0.0, 0.013), (0.004, 0.008)):
        c = Vector((0.0, -0.053 - ds, 1.466))
        b_rings.append(su.add_verts(verts, su.ring(c, Vector((1, 0, 0)), Vector((0, 0, 1)), r, r, n=8, ex=2.2)))
    for a, b in zip(b_rings[:-1], b_rings[1:]):
        su.bridge(faces, a, b, closed=True)
    su.cap_ladder(faces, b_rings[0], flip=True)
    su.cap_ladder(faces, b_rings[-1], flip=False)

    # Bodice with crisp sweetheart trim ridge & open upper back
    rows = [
        (1.030, 0.138, 0.092, 0.096, 0.000, 178.0, 0.000),
        (1.115, 0.114, 0.084, 0.082, 0.000, 176.0, 0.000),
        (1.190, 0.130, 0.095, 0.088, 0.000, 118.0, 0.000),
        (1.265, 0.145, 0.123, 0.094, 0.000, 96.0,  0.005),  # bust contour ridge
        (1.345, 0.126, 0.105, 0.092, 0.000, 62.0,  0.004),  # sweetheart trim line
        (1.448, 0.062, 0.056, 0.056, 0.005, 48.0,  0.000),
    ]
    n_arc = 16
    bod_rings = []
    for z, w, df, db, cy, half_deg, trim in rows:
        pts = []
        for k in range(n_arc):
            u = -1.0 + 2.0 * k / (n_arc - 1)
            th = math.radians(u * half_deg)
            sx, co = math.sin(th), math.cos(th)
            d = df if co >= 0 else db
            pts.append(((w + trim) * su.spow(sx, 2.2), cy - (d + trim) * su.spow(co, 2.2), z))
        bod_rings.append(su.add_verts(verts, pts))
    for a, b in zip(bod_rings[:-1], bod_rings[1:]):
        su.bridge(faces, a, b, closed=False)

    bodice = io.mesh_object("storm_spirit_bodice", verts, faces, "OUTFIT")
    su.recalc_normals(bodice)
    io.add_solidify(bodice, 0.005, offset=1.0)
    io.set_preview_color(bodice, (0.18, 0.20, 0.30, 1.0))
    return bodice


def rebuild_bracers():
    """Detailed forearm bracers with raised strap bands + right upper-arm ring."""
    verts, faces = [], []
    ca, sa = math.cos(math.radians(APOSE_DEG)), math.sin(math.radians(APOSE_DEG))
    fwd = Vector((0.0, -1.0, 0.0))

    for side in (1, -1):
        along = Vector((side * ca, 0.0, -sa))
        up = Vector((side * sa, 0.0, ca))
        J = Vector((side * SHOULDER.x, SHOULDER.y, SHOULDER.z))
        rings = []
        for t_, ru, rf in (
            (0.300, 0.038, 0.038),   # upper strap cuff
            (0.320, 0.035, 0.035),
            (0.400, 0.035, 0.035),
            (0.420, 0.037, 0.037),   # mid strap band
            (0.440, 0.032, 0.032),
            (0.515, 0.026, 0.029),
            (0.548, 0.027, 0.031),   # wrist cuff
        ):
            c = J + along * t_
            rings.append(su.add_verts(verts, su.ring(c, up, fwd, ru, rf, n=10, ex=2.1)))
        for a, b in zip(rings[:-1], rings[1:]):
            su.bridge(faces, a, b, closed=True)

    # Sculpted right upper-arm filigree band
    along = Vector((-ca, 0.0, -sa))
    up = Vector((-sa, 0.0, ca))
    J = Vector((-SHOULDER.x, SHOULDER.y, SHOULDER.z))
    arings = []
    for t_, ru, rf in ((0.125, 0.044, 0.044), (0.148, 0.048, 0.048), (0.170, 0.042, 0.042)):
        arings.append(su.add_verts(verts, su.ring(J + along * t_, up, fwd, ru, rf, n=10, ex=2.0)))
    for a, b in zip(arings[:-1], arings[1:]):
        su.bridge(faces, a, b, closed=True)

    obj = io.mesh_object("storm_spirit_bracers", verts, faces, "ARMOUR")
    su.recalc_normals(obj)
    io.add_solidify(obj, 0.005, offset=1.0)
    io.set_preview_color(obj, (0.20, 0.22, 0.30, 1.0))
    return obj


def rebuild_skirt_belt_and_trim():
    """Ornate belt with V-buckle, pleated skirt, gold-trimmed split coat-tails, and hip trim beads."""
    verts, faces = [], []
    n_u = 24

    # Ornate waist belt with raised V-buckle peak
    belt_rows = [
        (0.992, 0.165, 0.103, 0.116, 0.003, 0.004),
        (1.036, 0.155, 0.101, 0.110, 0.002, 0.000),
        (1.078, 0.145, 0.098, 0.100, 0.000, 0.004),
    ]
    b_rings = []
    for z, w, df, db, cy, rim in belt_rows:
        pts = []
        for k in range(n_u):
            th = 2.0 * math.pi * k / n_u
            sx, co = math.sin(th), math.cos(th)
            d = df if co >= 0 else db
            zd = z - 0.020 * max(co, 0.0) ** 3.0
            buckle = 0.010 * max(co, 0.0) ** 6.0
            pts.append(((w + rim) * su.spow(sx, 2.2), cy - (d + rim + buckle) * su.spow(co, 2.2), zd))
        b_rings.append(su.add_verts(verts, pts))
    for a, b in zip(b_rings[:-1], b_rings[1:]):
        su.bridge(faces, a, b, closed=True)

    # Crisp pleated short skirt
    s_rows = [
        (1.005, 0.158, 0.096, 0.110, 0.003, 0.000),
        (0.935, 0.182, 0.117, 0.127, 0.003, 0.008),
        (0.855, 0.212, 0.138, 0.148, 0.003, 0.012),
    ]
    n_sk = 28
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

    # Split flaring dark coat-tails with crisp beveled border edges tapering to sharp points
    for side in (1, -1):
        p_rows = [
            (1.000, 0.172, 0.122, 65.0, 174.0),
            (0.840, 0.230, 0.156, 72.0, 172.0),
            (0.660, 0.298, 0.186, 82.0, 162.0),
            (0.480, 0.358, 0.200, 96.0, 144.0),
            (0.335, 0.398, 0.195, 118.0, 122.0),
        ]
        grid = []
        for z, rx, ry, a0, a1 in p_rows:
            row = []
            for i in range(6):
                t = i / 5.0
                th = math.radians(a0 + (a1 - a0) * t)
                sx, co = math.sin(th), math.cos(th)
                row.append((side * rx * sx, 0.005 - ry * co, z))
            grid.append(su.add_verts(verts, row))
        for a, b in zip(grid[:-1], grid[1:]):
            su.bridge(faces, a, b, closed=False)

    obj = io.mesh_object("storm_spirit_skirt_belt", verts, faces, "OUTFIT")
    su.recalc_normals(obj)
    io.add_solidify(obj, 0.006, offset=1.0)
    io.set_preview_color(obj, (0.20, 0.22, 0.32, 1.0))
    return obj


def rebuild_tail_and_ribbons():
    """Smooth ethereal S-curved spirit wisp tail with wind flutes + 6 graceful flowing wind ribbons."""
    tv, tf = [], []
    TAIL = [
        (0.920,  0.000, 0.005, 0.145, 0.105),
        (0.840,  0.000, 0.005, 0.160, 0.115),
        (0.740, -0.010, 0.010, 0.158, 0.114),
        (0.620, -0.026, 0.020, 0.140, 0.102),
        (0.500, -0.046, 0.032, 0.114, 0.084),
        (0.380, -0.054, 0.048, 0.086, 0.066),
        (0.265, -0.040, 0.064, 0.058, 0.046),
        (0.165, -0.012, 0.075, 0.034, 0.028),
        (0.080,  0.025, 0.082, 0.012, 0.012),
    ]
    n_u = 20
    rings = []
    for z, cx, cy, rx, ry in TAIL:
        pts = []
        for k in range(n_u):
            th = 2.0 * math.pi * k / n_u
            sx, co = math.sin(th), math.cos(th)
            # Graceful swirling wind-flute spiral along the spirit tail
            rip = 1.0 + 0.09 * math.sin(4.0 * th + z * 8.5)
            pts.append((cx + rx * rip * sx, cy - ry * rip * co, z))
        rings.append(su.add_verts(tv, pts))
    for a, b in zip(rings[:-1], rings[1:]):
        su.bridge(tf, a, b, closed=True)
    su.cap_ladder(tf, rings[0], flip=True)
    tip = su.add_verts(tv, [(0.048, 0.085, 0.045)])[0]
    for k in range(n_u):
        tf.append((rings[-1][k], rings[-1][(k + 1) % n_u], tip))

    tail = io.mesh_object("storm_spirit_tail", tv, tf, "OUTFIT")
    su.recalc_normals(tail)
    io.set_preview_color(tail, (0.48, 0.94, 0.96, 1.0))

    # 6 ultra-smooth flowing wind ribbons rooted cleanly under the skirt hem
    rv, rf = [], []
    ribbons = [
        [(-0.11, -0.05, 0.88), (-0.31, -0.15, 0.72), (-0.44, -0.04, 0.45), (-0.28, 0.08, 0.18)],
        [(0.11, -0.05, 0.88), (0.31, -0.15, 0.72), (0.44, -0.04, 0.45), (0.28, 0.08, 0.18)],
        [(-0.07, -0.08, 0.88), (-0.20, -0.16, 0.62), (-0.19, -0.10, 0.31), (-0.06, 0.00, 0.11)],
        [(0.07, -0.08, 0.88), (0.20, -0.16, 0.62), (0.19, -0.10, 0.31), (0.06, 0.00, 0.11)],
        [(-0.08, 0.08, 0.86), (-0.25, 0.22, 0.60), (-0.33, 0.27, 0.33), (-0.16, 0.20, 0.13)],
        [(0.08, 0.08, 0.86), (0.25, 0.22, 0.60), (0.33, 0.27, 0.33), (0.16, 0.20, 0.13)],
    ]
    for pts4 in ribbons:
        su.blade(rv, rf, pts4, width=0.056, thick=0.013, up_hint=(0.0, -0.7, 0.7),
                 nseg=12, nring=6, taper_w=0.82, taper_h=0.7)

    rib = io.mesh_object("storm_spirit_ribbons", rv, rf, "ACCESSORIES")
    su.recalc_normals(rib)
    io.set_preview_color(rib, (0.34, 0.90, 0.96, 1.0))
    return tail, rib


def main():
    rebuild_bodice()
    rebuild_bracers()
    rebuild_skirt_belt_and_trim()
    rebuild_tail_and_ribbons()
    sio.save_spirit_next(__file__, "S3: detailed Seren bodice+brooch, bracer straps, ornate belt/skirt/coat-tails, fluted spirit tail, 6 smooth ribbons")


main()
