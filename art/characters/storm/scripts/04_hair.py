"""Storm Stage 2, step 04: swept white hair block and high ponytail (storm_hair, storm_hair_tie).

Run on the latest version:
  blender --background art/characters/storm/blender/storm_v003.blend \
      --python art/characters/storm/scripts/04_hair.py
Saves storm_v004.blend.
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


def build_hair():
    verts, faces = [], []

    # 1. Cranial hair cap (smoothly hugs skull above blindfold and around back)
    cap_rings = [
        # z, w, yf, yb, cy
        (1.705, 0.082, -0.020, 0.125, 0.030),  # nape / behind ears
        (1.735, 0.086, -0.055, 0.129, 0.022),  # mid skull
        (1.768, 0.088, -0.092, 0.132, 0.016),  # brow/temple
        (1.805, 0.086, -0.090, 0.128, 0.016),  # upper forehead
        (1.838, 0.072, -0.068, 0.108, 0.018),  # upper crown
        (1.860, 0.044, -0.032, 0.072, 0.020),  # crown top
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
    # Close crown top
    top_c = su.add_verts(verts, [(0.0, 0.020, 1.870)])[0]
    for k in range(n_u):
        faces.append((rings[-1][k], rings[-1][(k + 1) % n_u], top_c))
    su.cap_ladder(faces, rings[0], flip=True)

    # 2. Center-parted front swept bangs & cheek-framing locks (symmetric L/R)
    for s in (1, -1):
        # Inner forehead parting sweep (frames center forehead & blindfold)
        su.blade(verts, faces, [
            (s * 0.008, -0.075, 1.848),
            (s * 0.042, -0.098, 1.815),
            (s * 0.072, -0.098, 1.755),
            (s * 0.068, -0.078, 1.678),
        ], width=0.044, thick=0.020, up_hint=(s * 0.3, -0.95, 0.0), nseg=8, nring=6, taper_w=0.85)

        # Secondary inner strand dipping lightly over blindfold
        su.blade(verts, faces, [
            (s * 0.006, -0.082, 1.838),
            (s * 0.028, -0.102, 1.790),
            (s * 0.048, -0.104, 1.732),
            (s * 0.056, -0.088, 1.682),
        ], width=0.028, thick=0.015, up_hint=(s * 0.2, -0.98, 0.0), nseg=7, nring=6, taper_w=0.9)

        # Outer sweeping side bangs flaring out past cheeks
        su.blade(verts, faces, [
            (s * 0.025, -0.065, 1.852),
            (s * 0.085, -0.072, 1.812),
            (s * 0.118, -0.048, 1.752),
            (s * 0.132, -0.018, 1.702),
        ], width=0.052, thick=0.022, up_hint=(s * 0.6, -0.8, 0.0), nseg=8, nring=6, taper_w=0.85)

        # Upper temple flare spike (iconic windswept silhouette in front view)
        su.blade(verts, faces, [
            (s * 0.045, -0.030, 1.845),
            (s * 0.102, -0.022, 1.815),
            (s * 0.145, 0.005, 1.785),
            (s * 0.165, 0.022, 1.768),
        ], width=0.042, thick=0.018, up_hint=(s * 0.5, -0.4, 0.7), nseg=7, nring=6, taper_w=0.9)

        # Lower cheek/jaw sideburn lock
        su.blade(verts, faces, [
            (s * 0.065, -0.025, 1.780),
            (s * 0.095, -0.018, 1.732),
            (s * 0.108, -0.010, 1.690),
            (s * 0.098, -0.008, 1.655),
        ], width=0.036, thick=0.016, up_hint=(s * 0.9, -0.3, 0.0), nseg=6, nring=6, taper_w=0.85)

        # Back-side flare lock behind ear
        su.blade(verts, faces, [
            (s * 0.055, 0.045, 1.810),
            (s * 0.096, 0.060, 1.765),
            (s * 0.115, 0.082, 1.715),
            (s * 0.108, 0.095, 1.675),
        ], width=0.040, thick=0.018, up_hint=(s * 0.7, 0.7, 0.0), nseg=6, nring=6, taper_w=0.85)

    # 3. High swept ponytail arching up and back from upper crown
    # Main central ponytail volume
    su.blade(verts, faces, [
        (0.0, 0.112, 1.812),
        (0.0, 0.215, 1.895),
        (0.0, 0.285, 1.775),
        (0.0, 0.305, 1.565),
    ], width=0.105, thick=0.075, up_hint=(0.0, 0.7, 0.7), nseg=10, nring=8, taper_w=0.72, taper_h=0.65)

    # Secondary upper-arching crest lock on ponytail
    su.blade(verts, faces, [
        (0.0, 0.118, 1.825),
        (0.0, 0.230, 1.925),
        (0.0, 0.310, 1.815),
        (0.0, 0.355, 1.635),
    ], width=0.068, thick=0.042, up_hint=(0.0, 0.6, 0.8), nseg=9, nring=6, taper_w=0.85, taper_h=0.75)

    # Left and right flanking ponytail locks for full silhouette from front & back
    for s in (1, -1):
        su.blade(verts, faces, [
            (s * 0.015, 0.115, 1.810),
            (s * 0.055, 0.210, 1.875),
            (s * 0.078, 0.270, 1.745),
            (s * 0.072, 0.275, 1.595),
        ], width=0.058, thick=0.036, up_hint=(s * 0.5, 0.7, 0.5), nseg=9, nring=6, taper_w=0.85)

        # Lower under-lock fanning slightly outward
        su.blade(verts, faces, [
            (s * 0.012, 0.115, 1.798),
            (s * 0.048, 0.195, 1.820),
            (s * 0.065, 0.235, 1.710),
            (s * 0.045, 0.240, 1.615),
        ], width=0.046, thick=0.028, up_hint=(s * 0.4, 0.8, 0.4), nseg=7, nring=6, taper_w=0.85)

    # Small top-knot base crown tuft visible from front view above head
    for s in (-1, 0, 1):
        su.blade(verts, faces, [
            (s * 0.018, 0.055, 1.855),
            (s * 0.028, 0.105, 1.908),
            (s * 0.032, 0.165, 1.905),
            (s * 0.025, 0.215, 1.855),
        ], width=0.036, thick=0.024, up_hint=(0.0, -0.3, 0.95), nseg=6, nring=6, taper_w=0.75)

    obj = io.mesh_object("storm_hair", verts, faces, "HEAD")
    su.recalc_normals(obj)
    io.set_preview_color(obj, (0.88, 0.90, 0.96, 1.0))

    # 4. Blue hair tie band around ponytail base
    tv, tf = [], []
    ctr = Vector((0.0, 0.122, 1.820))
    axis = Vector((0.0, 0.78, 0.62)).normalized()
    ax_a = Vector((1.0, 0.0, 0.0))
    ax_b = axis.cross(ax_a).normalized()
    t_rings = []
    for ds, r in ((-0.016, 0.036), (-0.008, 0.043), (0.008, 0.043), (0.016, 0.036)):
        c = ctr + axis * ds
        t_rings.append(su.add_verts(tv, su.ring(c, ax_a, ax_b, r, r * 0.92, n=12, ex=2.0)))
    for a, b in zip(t_rings[:-1], t_rings[1:]):
        su.bridge(tf, a, b, closed=True)
    su.cap_ladder(tf, t_rings[0], flip=True)
    su.cap_ladder(tf, t_rings[-1], flip=False)
    tie = io.mesh_object("storm_hair_tie", tv, tf, "ACCESSORIES")
    su.recalc_normals(tie)
    io.set_preview_color(tie, (0.18, 0.34, 0.78, 1.0))
    return obj, tie


def main():
    io.check_opened_latest(CID)
    build_hair()
    io.save_next(CID, __file__, "swept white hair, front bangs, flared side locks, high ponytail + blue tie")


main()
