"""Spirit Companion (Seren) Stage 2, step 14: visual-inspection polish pass.

Fixes identified from spirit_v004 previews:
1. Bodice: add clean +6 mm surface clearance so upper chest edges never clip body.
2. Coat-tails: widen rear drape and taper cleanly to sharp pointed tips at Z = 0.34 m.
3. Wind ribbons: root all 6 ribbons cleanly under the skirt hem (no exposed tube ends)
   and sweep them in graceful non-clipping S-curves around the glowing spirit tail.

Run on spirit_v004.blend:
  blender --background art/characters/storm/blender/spirit_v004.blend \
      --python art/characters/storm/scripts/14_spirit_polish.py
Saves art/characters/storm/blender/spirit_v005.blend.
"""

import bpy
import math
import sys
import pathlib

HERE = pathlib.Path(__file__).resolve()
ROOT = HERE.parents[4]
sys.path.insert(0, str(ROOT / "art" / "scripts"))
sys.path.insert(0, str(HERE.parent))
import blend_io as io  # noqa: E402
import shape_utils as su  # noqa: E402
import spirit_io as sio  # noqa: E402


def rebuild_bodice():
    verts, faces = [], []
    # Halter collar
    n_u = 14
    c_rings = []
    for z, w, df, db, cy in ((1.452, 0.066, 0.052, 0.056, 0.006), (1.482, 0.052, 0.044, 0.048, 0.007)):
        pts = []
        for k in range(n_u):
            th = 2.0 * math.pi * k / n_u
            sx, co = math.sin(th), math.cos(th)
            d = df if co >= 0 else db
            pts.append((w * su.spow(sx, 2.0), cy - d * su.spow(co, 2.0), z))
        c_rings.append(su.add_verts(verts, pts))
    su.bridge(faces, c_rings[0], c_rings[1], closed=True)

    # Bodice with clean +6 mm clearance over storm_spirit_body
    rows = [
        (1.030, 0.138, 0.092, 0.096, 0.000, 178.0),
        (1.115, 0.114, 0.084, 0.082, 0.000, 176.0),
        (1.190, 0.130, 0.095, 0.088, 0.000, 118.0),
        (1.265, 0.145, 0.122, 0.094, 0.000, 96.0),
        (1.345, 0.126, 0.104, 0.092, 0.000, 62.0),
        (1.448, 0.062, 0.056, 0.056, 0.005, 48.0),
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
    return bodice


def rebuild_skirt_and_belt():
    verts, faces = [], []
    n_u = 20

    # Waist belt
    belt_rows = [
        (0.995, 0.162, 0.100, 0.114, 0.003),
        (1.040, 0.152, 0.099, 0.108, 0.002),
        (1.075, 0.142, 0.095, 0.098, 0.000),
    ]
    b_rings = []
    for z, w, df, db, cy in belt_rows:
        pts = []
        for k in range(n_u):
            th = 2.0 * math.pi * k / n_u
            sx, co = math.sin(th), math.cos(th)
            d = df if co >= 0 else db
            zd = z - 0.016 * max(co, 0.0) ** 3.0
            pts.append((w * su.spow(sx, 2.2), cy - d * su.spow(co, 2.2), zd))
        b_rings.append(su.add_verts(verts, pts))
    for a, b in zip(b_rings[:-1], b_rings[1:]):
        su.bridge(faces, a, b, closed=True)

    # Short pleated skirt
    s_rows = [
        (1.005, 0.158, 0.096, 0.110, 0.003, 0.000),
        (0.935, 0.180, 0.116, 0.126, 0.003, 0.005),
        (0.855, 0.210, 0.136, 0.146, 0.003, 0.008),
    ]
    n_sk = 24
    sk_rings = []
    for z, w, df, db, cy, pleat in s_rows:
        pts = []
        for k in range(n_sk):
            th = 2.0 * math.pi * k / n_sk
            sx, co = math.sin(th), math.cos(th)
            d = df if co >= 0 else db
            pl = 1.0 + pleat * 2.5 * (1 if k % 2 == 0 else -1)
            pts.append((w * pl * su.spow(sx, 2.2), cy - d * pl * su.spow(co, 2.2), z))
        sk_rings.append(su.add_verts(verts, pts))
    for a, b in zip(sk_rings[:-1], sk_rings[1:]):
        su.bridge(faces, a, b, closed=True)

    # Full, gracefully flaring split dark coat-tails tapering to sharp points at Z = 0.34
    for side in (1, -1):
        # Angular wrap from side (+65 deg) around back (+172 deg) tapering to a pointed tip
        p_rows = [
            # z, rx, ry, ang0_deg, ang1_deg
            (1.000, 0.172, 0.122, 65.0, 174.0),
            (0.840, 0.228, 0.155, 72.0, 172.0),
            (0.660, 0.295, 0.185, 82.0, 162.0),
            (0.480, 0.355, 0.200, 96.0, 144.0),
            (0.340, 0.395, 0.195, 118.0, 122.0),   # crisp pointed tip!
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


def rebuild_ribbons():
    """Six flowing wind/silk ribbons rooted cleanly beneath the skirt hem with zero coat-tail clipping."""
    rv, rf = [], []
    ribbons = [
        # Outer right sweeping S-curve ribbon (emerges cleanly in front of coat-tail)
        [(-0.11, -0.05, 0.88), (-0.30, -0.14, 0.72), (-0.42, -0.04, 0.46), (-0.28, 0.08, 0.20)],
        # Outer left sweeping S-curve ribbon
        [(0.11, -0.05, 0.88), (0.30, -0.14, 0.72), (0.42, -0.04, 0.46), (0.28, 0.08, 0.20)],
        # Inner front-right curling wisp ribbon rooted under front skirt hem
        [(-0.07, -0.08, 0.88), (-0.20, -0.16, 0.62), (-0.19, -0.10, 0.32), (-0.06, 0.00, 0.12)],
        # Inner front-left curling wisp ribbon
        [(0.07, -0.08, 0.88), (0.20, -0.16, 0.62), (0.19, -0.10, 0.32), (0.06, 0.00, 0.12)],
        # Rear-right trailing wind ribbon emerging below back split
        [(-0.08, 0.08, 0.86), (-0.24, 0.22, 0.60), (-0.32, 0.26, 0.34), (-0.16, 0.20, 0.14)],
        # Rear-left trailing wind ribbon
        [(0.08, 0.08, 0.86), (0.24, 0.22, 0.60), (0.32, 0.26, 0.34), (0.16, 0.20, 0.14)],
    ]
    for pts4 in ribbons:
        su.blade(rv, rf, pts4, width=0.056, thick=0.013, up_hint=(0.0, -0.7, 0.7),
                 nseg=10, nring=6, taper_w=0.82, taper_h=0.7)

    rib = io.mesh_object("storm_spirit_ribbons", rv, rf, "ACCESSORIES")
    su.recalc_normals(rib)
    io.set_preview_color(rib, (0.34, 0.90, 0.96, 1.0))
    return rib


def main():
    rebuild_bodice()
    rebuild_skirt_and_belt()
    rebuild_ribbons()
    sio.save_spirit_next(__file__, "polish: bodice clearance, pointed flaring coat-tails, clean skirt-rooted ribbons")


main()
