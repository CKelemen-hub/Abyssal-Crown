"""Spirit Companion (Seren) Stage 2, step 12: silver-white hair, bangs, and long sweeping high ponytail.

Run on spirit_v002.blend:
  blender --background art/characters/storm/blender/spirit_v002.blend \
      --python art/characters/storm/scripts/12_spirit_hair.py
Saves art/characters/storm/blender/spirit_v003.blend.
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


def build_hair():
    verts, faces = [], []

    # 1. Smooth cranial hair cap
    cap_rings = [
        (1.565, 0.072, -0.015, 0.112, 0.028),
        (1.600, 0.076, -0.045, 0.116, 0.022),
        (1.640, 0.079, -0.082, 0.118, 0.015),
        (1.682, 0.076, -0.080, 0.114, 0.015),
        (1.720, 0.064, -0.060, 0.095, 0.017),
        (1.745, 0.038, -0.028, 0.062, 0.018),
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
    top_c = su.add_verts(verts, [(0.0, 0.018, 1.756)])[0]
    for k in range(n_u):
        faces.append((rings[-1][k], rings[-1][(k + 1) % n_u], top_c))
    su.cap_ladder(faces, rings[0], flip=True)

    # 2. Soft anime front bangs & cheek-framing side locks
    # Center delicate bang lock dipping slightly between brows
    su.blade(verts, faces, [
        (0.000, -0.068, 1.735),
        (0.004, -0.090, 1.692),
        (0.008, -0.092, 1.652),
        (0.010, -0.086, 1.622),
    ], width=0.032, thick=0.015, up_hint=(0.0, -1.0, 0.0), nseg=6, nring=6, taper_w=0.9)

    for s in (1, -1):
        # Swept forehead side bang
        su.blade(verts, faces, [
            (s * 0.008, -0.066, 1.736),
            (s * 0.048, -0.092, 1.700),
            (s * 0.078, -0.082, 1.635),
            (s * 0.072, -0.060, 1.545),
        ], width=0.046, thick=0.020, up_hint=(s * 0.35, -0.94, 0.0), nseg=7, nring=6, taper_w=0.82)

        # Longer cheek-framing side lock down past jaw
        su.blade(verts, faces, [
            (s * 0.032, -0.045, 1.725),
            (s * 0.080, -0.048, 1.670),
            (s * 0.094, -0.035, 1.585),
            (s * 0.082, -0.022, 1.505),
        ], width=0.044, thick=0.020, up_hint=(s * 0.7, -0.7, 0.0), nseg=7, nring=6, taper_w=0.82)

        # Short nape lock behind ears
        su.blade(verts, faces, [
            (s * 0.045, 0.055, 1.665),
            (s * 0.072, 0.078, 1.605),
            (s * 0.078, 0.088, 1.545),
            (s * 0.062, 0.085, 1.495),
        ], width=0.040, thick=0.018, up_hint=(s * 0.5, 0.85, 0.0), nseg=6, nring=6, taper_w=0.85)

    # 3. Iconic voluminous long high ponytail sweeping dramatically down her right/back side (-X, +Y)
    # Main lush central ponytail body
    su.blade(verts, faces, [
        (-0.015, 0.095, 1.735),
        (-0.115, 0.165, 1.945),
        (-0.265, 0.215, 1.520),
        (-0.195, 0.175, 0.960),
    ], width=0.165, thick=0.115, up_hint=(-0.3, 0.9, 0.2), nseg=12, nring=8, taper_w=0.68, taper_h=0.65)

    # Outer cascading cyan-tinted sweeping lock
    su.blade(verts, faces, [
        (-0.020, 0.100, 1.742),
        (-0.145, 0.185, 1.965),
        (-0.335, 0.240, 1.560),
        (-0.275, 0.195, 1.040),
    ], width=0.115, thick=0.075, up_hint=(-0.5, 0.8, 0.2), nseg=12, nring=8, taper_w=0.78, taper_h=0.70)

    # Inner back-flowing ponytail lock
    su.blade(verts, faces, [
        (-0.005, 0.105, 1.730),
        (-0.075, 0.180, 1.910),
        (-0.185, 0.235, 1.480),
        (-0.125, 0.190, 0.990),
    ], width=0.115, thick=0.072, up_hint=(0.0, 0.95, 0.2), nseg=11, nring=8, taper_w=0.78, taper_h=0.70)

    # Secondary wispy trailing tail lock curling at bottom
    su.blade(verts, faces, [
        (-0.018, 0.098, 1.735),
        (-0.130, 0.170, 1.920),
        (-0.290, 0.205, 1.380),
        (-0.320, 0.155, 0.890),
    ], width=0.085, thick=0.052, up_hint=(-0.4, 0.85, 0.2), nseg=10, nring=6, taper_w=0.85)

    obj = io.mesh_object("storm_spirit_hair", verts, faces, "HEAD")
    su.recalc_normals(obj)
    io.set_preview_color(obj, (0.86, 0.93, 0.98, 1.0))

    # Small dark ponytail tie
    tv, tf = [], []
    ctr = Vector((-0.020, 0.102, 1.742))
    axis = Vector((-0.45, 0.45, 0.77)).normalized()
    ax_a = Vector((0.0, 1.0, 0.0)).cross(axis).normalized()
    ax_b = axis.cross(ax_a).normalized()
    t_rings = []
    for ds, r in ((-0.012, 0.032), (0.0, 0.038), (0.012, 0.032)):
        t_rings.append(su.add_verts(tv, su.ring(ctr + axis * ds, ax_a, ax_b, r, r * 0.9, n=10, ex=2.0)))
    for a, b in zip(t_rings[:-1], t_rings[1:]):
        su.bridge(tf, a, b, closed=True)
    su.cap_ladder(tf, t_rings[0], flip=True)
    su.cap_ladder(tf, t_rings[-1], flip=False)
    tie = io.mesh_object("storm_spirit_hair_tie", tv, tf, "ACCESSORIES")
    su.recalc_normals(tie)
    io.set_preview_color(tie, (0.20, 0.22, 0.30, 1.0))
    return obj, tie


def main():
    build_hair()
    sio.save_spirit_next(__file__, "Seren silver-white hair, soft bangs, and voluminous sweeping high ponytail")


main()
