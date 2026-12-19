"""Storm Stage 2, step 07: visual-inspection polish pass.

Fixes identified from storm_v006 previews:
1. Blindfold: expand front clearance cleanly over eyes so eyes never clip through.
2. Hair: widen center parting so blue blindfold reads clearly; thicken and unify
   ponytail locks so there are no gaps between strands in side/rear views.
3. Fur collar: replace spiky tufts with a plush sculpted fur roll hugging shoulders.
4. Gi top + lapel: align open right-chest edge flush with the diagonal gold lapel.
5. Tabards & back streamer: soften corners and drape slightly closer to thighs.

Run on storm_v006.blend:
  blender --background art/characters/storm/blender/storm_v006.blend \
      --python art/characters/storm/scripts/07_storm_polish.py
Saves storm_v007.blend.
"""

import bpy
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


def rebuild_blindfold():
    verts, faces = [], []
    n_u = 32
    zs = [1.710, 1.722, 1.737, 1.750]
    rings = []
    for zi, z in enumerate(zs):
        pts = []
        for k in range(n_u):
            th = 2.0 * math.pi * k / n_u
            sx, cy_dir = math.sin(th), math.cos(th)
            w = 0.088
            df = 0.105 if abs(sx) < 0.65 else 0.098
            db = 0.128
            d = df if cy_dir >= 0 else db
            z_off = 0.010 * max(-cy_dir, 0.0)
            bump = 0.003 if zi in (1, 2) else 0.0
            x = (w + bump) * su.spow(sx, 2.35)
            y = 0.015 - (d + bump) * su.spow(cy_dir, 2.35)
            pts.append((x, y, z + z_off))
        rings.append(su.add_verts(verts, pts))
    for a, b in zip(rings[:-1], rings[1:]):
        su.bridge(faces, a, b, closed=True)

    # Trailing knot ties at back
    for side in (-1, 1):
        su.blade(verts, faces, [
            (side * 0.008, 0.132, 1.740),
            (side * 0.022, 0.150, 1.718),
            (side * 0.028, 0.160, 1.682),
            (side * 0.032, 0.162, 1.648),
        ], 0.024, 0.007, (0, 1, 0), nseg=6, nring=6, taper_w=0.45, taper_h=0.4)

    obj = io.mesh_object("storm_blindfold", verts, faces, "ACCESSORIES")
    su.recalc_normals(obj)
    io.add_solidify(obj, 0.004, offset=1.0)
    io.set_preview_color(obj, (0.16, 0.34, 0.80, 1.0))
    return obj


def rebuild_hair():
    verts, faces = [], []
    # Cranial hair cap
    cap_rings = [
        (1.702, 0.084, -0.015, 0.128, 0.030),
        (1.735, 0.088, -0.055, 0.132, 0.022),
        (1.768, 0.090, -0.092, 0.135, 0.016),
        (1.806, 0.088, -0.090, 0.130, 0.016),
        (1.840, 0.074, -0.068, 0.110, 0.018),
        (1.862, 0.046, -0.032, 0.074, 0.020),
    ]
    rings = []
    n_u = 16
    for z, w, yf, yb, cy in cap_rings:
        pts = []
        for k in range(n_u):
            th = 2.0 * math.pi * k / n_u
            sx, co = math.sin(th), math.cos(th)
            d = (cy - yf) if co >= 0 else (yb - cy)
            pts.append((w * su.spow(sx, 2.3), cy - d * su.spow(co, 2.3), z))
        rings.append(su.add_verts(verts, pts))
    for a, b in zip(rings[:-1], rings[1:]):
        su.bridge(faces, a, b, closed=True)
    top_c = su.add_verts(verts, [(0.0, 0.020, 1.872)])[0]
    for k in range(n_u):
        faces.append((rings[-1][k], rings[-1][(k + 1) % n_u], top_c))
    su.cap_ladder(faces, rings[0], flip=True)

    # Wider center-parted bangs so forehead & blue blindfold read cleanly!
    for s in (1, -1):
        # Main forehead parting sweep curving around the temple/outer cheek
        su.blade(verts, faces, [
            (s * 0.010, -0.078, 1.852),
            (s * 0.064, -0.104, 1.816),
            (s * 0.092, -0.092, 1.750),
            (s * 0.078, -0.070, 1.665),
        ], width=0.052, thick=0.024, up_hint=(s * 0.35, -0.94, 0.0), nseg=8, nring=6, taper_w=0.82)

        # Swept outer side-bang flaring outward
        su.blade(verts, faces, [
            (s * 0.024, -0.064, 1.855),
            (s * 0.092, -0.068, 1.815),
            (s * 0.130, -0.042, 1.752),
            (s * 0.145, -0.014, 1.700),
        ], width=0.056, thick=0.024, up_hint=(s * 0.6, -0.8, 0.0), nseg=8, nring=6, taper_w=0.82)

        # Upper windswept temple flare
        su.blade(verts, faces, [
            (s * 0.045, -0.028, 1.848),
            (s * 0.106, -0.018, 1.818),
            (s * 0.150, 0.008, 1.788),
            (s * 0.172, 0.026, 1.772),
        ], width=0.044, thick=0.020, up_hint=(s * 0.5, -0.4, 0.7), nseg=7, nring=6, taper_w=0.88)

        # Cheek/jaw sideburn lock
        su.blade(verts, faces, [
            (s * 0.070, -0.022, 1.782),
            (s * 0.102, -0.015, 1.732),
            (s * 0.112, -0.008, 1.688),
            (s * 0.098, -0.006, 1.650),
        ], width=0.038, thick=0.018, up_hint=(s * 0.9, -0.3, 0.0), nseg=6, nring=6, taper_w=0.85)

        # Rear-side lock behind ear
        su.blade(verts, faces, [
            (s * 0.058, 0.048, 1.812),
            (s * 0.100, 0.062, 1.765),
            (s * 0.118, 0.084, 1.715),
            (s * 0.108, 0.096, 1.672),
        ], width=0.044, thick=0.020, up_hint=(s * 0.7, 0.7, 0.0), nseg=6, nring=6, taper_w=0.85)

    # Lush, cohesive high swept ponytail (thick central core + overlapping flanking locks)
    su.blade(verts, faces, [
        (0.0, 0.115, 1.818),
        (0.0, 0.220, 1.900),
        (0.0, 0.295, 1.765),
        (0.0, 0.305, 1.560),
    ], width=0.135, thick=0.105, up_hint=(0.0, 0.7, 0.7), nseg=10, nring=8, taper_w=0.68, taper_h=0.65)

    su.blade(verts, faces, [
        (0.0, 0.118, 1.828),
        (0.0, 0.228, 1.918),
        (0.0, 0.308, 1.800),
        (0.0, 0.335, 1.620),
    ], width=0.092, thick=0.064, up_hint=(0.0, 0.65, 0.75), nseg=9, nring=8, taper_w=0.78, taper_h=0.70)

    for s in (1, -1):
        su.blade(verts, faces, [
            (s * 0.016, 0.115, 1.815),
            (s * 0.052, 0.212, 1.880),
            (s * 0.072, 0.275, 1.745),
            (s * 0.062, 0.278, 1.590),
        ], width=0.078, thick=0.056, up_hint=(s * 0.45, 0.75, 0.45), nseg=9, nring=6, taper_w=0.78)

        su.blade(verts, faces, [
            (s * 0.012, 0.115, 1.802),
            (s * 0.044, 0.195, 1.835),
            (s * 0.058, 0.245, 1.715),
            (s * 0.042, 0.248, 1.610),
        ], width=0.062, thick=0.044, up_hint=(s * 0.4, 0.8, 0.4), nseg=7, nring=6, taper_w=0.80)

    # Crown top-knot base tuft visible above crown in front view
    su.blade(verts, faces, [
        (0.0, 0.052, 1.856),
        (0.0, 0.105, 1.912),
        (0.0, 0.165, 1.910),
        (0.0, 0.215, 1.860),
    ], width=0.075, thick=0.048, up_hint=(0.0, -0.3, 0.95), nseg=6, nring=8, taper_w=0.65)

    obj = io.mesh_object("storm_hair", verts, faces, "HEAD")
    su.recalc_normals(obj)
    io.set_preview_color(obj, (0.88, 0.90, 0.96, 1.0))
    return obj


def rebuild_fur_collar():
    """Plush, chunky sculpted white fur collar roll hugging the shoulders and back of neck."""
    verts, faces = [], []
    # Continuous plush horseshoe torus around back/sides of neck with soft undulating scalloped lobes
    n_arc = 22
    n_sec = 10
    rings = []
    for i in range(n_arc):
        u = i / (n_arc - 1)
        # Wrap from front-right (-138 deg) around back (180 deg) to front-left (+138 deg)
        # Angle 0 = front (-Y), pi = back (+Y)
        th = math.radians(42 + 276 * u)
        sx, co = math.sin(th), math.cos(th)
        # Taper softly at the two front ends
        end_t = math.sin(math.pi * u) ** 0.55
        # Soft fur-lobe undulation
        lobe = 1.0 + 0.14 * math.sin(u * math.pi * 11.0)
        rx = 0.162 * (0.85 + 0.18 * end_t)
        ry = 0.122 if co < 0 else 0.095
        cx = rx * sx
        cy = 0.015 - ry * co
        cz = 1.548 + 0.022 * end_t + 0.012 * max(-co, 0.0)
        rad_w = (0.042 + 0.018 * end_t) * lobe
        rad_h = (0.036 + 0.020 * end_t) * lobe

        # Local ring tangent & radial outward
        out = Vector((sx, -co, 0.22)).normalized()
        up_v = Vector((0.0, 0.0, 1.0))
        pts = su.ring(Vector((cx, cy, cz)), out, up_v, rad_w, rad_h, n=n_sec, ex=2.1)
        rings.append(su.add_verts(verts, pts))

    for a, b in zip(rings[:-1], rings[1:]):
        su.bridge(faces, a, b, closed=True)
    su.cap_ladder(faces, rings[0], flip=True)
    su.cap_ladder(faces, rings[-1], flip=False)

    fur = io.mesh_object("storm_fur_collar", verts, faces, "OUTFIT")
    su.recalc_normals(fur)
    io.set_preview_color(fur, (0.90, 0.91, 0.95, 1.0))
    return fur


def rebuild_gi_and_lapel():
    """Align gi open front edge flush with the diagonal gold lapel across the chest."""
    verts, faces = [], []
    rows = [
        (1.100, 0.142, 0.096, 0.088, 0.000, 2.3),
        (1.180, 0.154, 0.105, 0.094, 0.000, 2.3),
        (1.265, 0.176, 0.121, 0.108, 0.000, 2.5),
        (1.345, 0.192, 0.137, 0.122, 0.000, 2.6),
        (1.425, 0.196, 0.135, 0.126, 0.000, 2.6),
        (1.500, 0.180, 0.115, 0.116, 0.003, 2.5),
        (1.545, 0.140, 0.079, 0.090, 0.006, 2.3),
    ]
    n_arc = 14
    rings = []
    lapel_pts = []
    for ri, (z, w, df, db, cy, ex) in enumerate(rows):
        t_h = ri / (len(rows) - 1)
        # Front edge runs diagonally from right-waist (-34 deg) to left-collar (+38 deg)
        ang_start = math.radians(-34 + 72 * t_h)
        # Back edge wraps cleanly around left side (+90) and back (+180) to right-back (+235)
        ang_end = math.radians(280 - 45 * t_h)
        pts = []
        for k in range(n_arc):
            th = ang_start + (ang_end - ang_start) * k / (n_arc - 1)
            sx, co = math.sin(th), math.cos(th)
            d = df if co >= 0 else db
            pts.append((w * su.spow(sx, ex), cy - d * su.spow(co, ex), z))
        lapel_pts.append(Vector(pts[0]))
        rings.append(su.add_verts(verts, pts))
    for a, b in zip(rings[:-1], rings[1:]):
        su.bridge(faces, a, b, closed=False)
    gi = io.mesh_object("storm_gi_top", verts, faces, "OUTFIT")
    su.recalc_normals(gi)
    io.add_solidify(gi, 0.008, offset=1.0)
    io.set_preview_color(gi, (0.28, 0.22, 0.48, 1.0))

    # Diagonal gold lapel sitting directly on the gi's front open edge
    lv, lf = [], []
    l_rings = []
    for i, p in enumerate(lapel_pts):
        tan = (lapel_pts[min(i + 1, len(lapel_pts) - 1)] - lapel_pts[max(i - 1, 0)]).normalized()
        nrm = Vector((p.x * 0.45, -1.0, 0.0)).normalized()
        side = tan.cross(nrm).normalized()
        hw = 0.026
        pc = p + nrm * 0.007
        l_rings.append(su.add_verts(lv, [
            pc - side * hw - nrm * 0.006,
            pc + side * hw - nrm * 0.006,
            pc + side * hw + nrm * 0.008,
            pc - side * hw + nrm * 0.008,
        ]))
    for a, b in zip(l_rings[:-1], l_rings[1:]):
        su.bridge(lf, a, b, closed=True)
    su.cap_ladder(lf, l_rings[0], flip=True)
    su.cap_ladder(lf, l_rings[-1], flip=False)
    lapel = io.mesh_object("storm_gi_lapel", lv, lf, "OUTFIT")
    su.recalc_normals(lapel)
    io.set_preview_color(lapel, (0.82, 0.68, 0.36, 1.0))
    return gi, lapel


def rebuild_tabards():
    """Softly draped front tabard and tapered side hip panels."""
    verts, faces = [], []
    f_rows = [
        (1.010, 0.062, -0.118, 0.000),
        (0.860, 0.070, -0.132, 0.000),
        (0.680, 0.074, -0.130, 0.002),
        (0.500, 0.072, -0.120, 0.004),
        (0.365, 0.058, -0.110, 0.006),
        (0.305, 0.012, -0.105, 0.016),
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

    # Tapered, gently curved side hip-panels
    for s in (1, -1):
        s_rows = [
            (1.010, 0.175, 0.078),
            (0.890, 0.212, 0.098),
            (0.760, 0.242, 0.095),
            (0.660, 0.252, 0.038),
        ]
        s_grid = []
        for z, rx, hy in s_rows:
            row = []
            for i in range(5):
                t = -1.0 + 2.0 * i / 4.0
                x = s * (rx - 0.022 * (t * t))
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


def main():
    io.check_opened_latest(CID)
    rebuild_blindfold()
    rebuild_hair()
    rebuild_fur_collar()
    rebuild_gi_and_lapel()
    rebuild_tabards()
    io.save_next(CID, __file__, "polish: blindfold clearance, wider bangs + lush ponytail, plush fur collar, flush gi lapel, draped tabards")


main()
