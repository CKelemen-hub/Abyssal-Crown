"""Spirit Companion (Seren) Stage 3, step 15: refined anime female head/face, upper-lash arcs,
sculpted fox/spirit ears with ear-ribbon ornament, and enriched flowing hair + ponytail.

Run on spirit_v005.blend:
  blender --background art/characters/storm/blender/spirit_v005.blend \
      --python art/characters/storm/scripts/15_s3_spirit_head_ears_hair.py
Saves art/characters/storm/blender/spirit_v006.blend.
"""

import bpy
import bmesh
import math
import sys
import pathlib

import numpy as np
from mathutils import Vector

HERE = pathlib.Path(__file__).resolve()
ROOT = HERE.parents[4]
sys.path.insert(0, str(ROOT / "art" / "scripts"))
sys.path.insert(0, str(HERE.parent))
import blend_io as io  # noqa: E402
import shape_utils as su  # noqa: E402
import spirit_io as sio  # noqa: E402

# ------------------------------------------------------------------ Refined Female Head SDF
RAY_ORIGIN = np.array([0.0, 0.012, 1.625])
CUBE_N = 14   # 6 * 14 * 14 = 1176 quads = 2352 tris (on Seren's 2200 head budget)
FRONT_PACK = 0.54

SLICES = [
    (1.505, 0.006, -0.047, -0.040, -0.043, 2.0, 2.0),
    (1.512, 0.016, -0.057, -0.026, -0.038, 1.9, 2.0),   # delicate anime chin
    (1.524, 0.028, -0.065, -0.006, -0.024, 1.9, 2.0),
    (1.538, 0.042, -0.071, 0.020, -0.008, 1.95, 2.1),
    (1.554, 0.052, -0.074, 0.048, 0.006, 2.05, 2.2),    # mouth
    (1.572, 0.060, -0.076, 0.070, 0.014, 2.15, 2.4),    # soft jaw
    (1.594, 0.066, -0.079, 0.088, 0.016, 2.3, 2.3),     # cheeks
    (1.622, 0.071, -0.081, 0.100, 0.014, 2.4, 2.2),     # eye line
    (1.652, 0.073, -0.081, 0.104, 0.014, 2.4, 2.2),     # forehead
    (1.685, 0.070, -0.072, 0.100, 0.015, 2.3, 2.2),
    (1.712, 0.058, -0.054, 0.084, 0.018, 2.2, 2.2),
    (1.732, 0.040, -0.028, 0.060, 0.018, 2.1, 2.1),
    (1.744, 0.018, -0.002, 0.034, 0.018, 2.0, 2.0),
    (1.748, 0.002, 0.014, 0.020, 0.018, 2.0, 2.0),
]
SL = np.array(SLICES)


def pchip(xk, yk, x):
    xk, yk = np.asarray(xk, float), np.asarray(yk, float)
    h = np.diff(xk)
    d = np.diff(yk) / h
    m = np.zeros_like(yk)
    for i in range(1, len(yk) - 1):
        if d[i - 1] * d[i] > 0:
            w1, w2 = 2 * h[i] + h[i - 1], h[i] + 2 * h[i - 1]
            m[i] = (w1 + w2) / (w1 / d[i - 1] + w2 / d[i])
    m[0], m[-1] = d[0], d[-1]
    x = np.clip(x, xk[0], xk[-1])
    i = np.clip(np.searchsorted(xk, x) - 1, 0, len(h) - 1)
    t = (x - xk[i]) / h[i]
    return ((2 * t ** 3 - 3 * t ** 2 + 1) * yk[i]
            + (t ** 3 - 2 * t ** 2 + t) * h[i] * m[i]
            + (-2 * t ** 3 + 3 * t ** 2) * yk[i + 1]
            + (t ** 3 - t ** 2) * h[i] * m[i + 1])


def smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
    return b + (a - b) * h - k * h * (1 - h)


def smax(a, b, k):
    return -smin(-a, -b, k)


def sd_ellipsoid(p, c, r):
    q = p - np.asarray(c)
    r = np.asarray(r)
    k0 = np.linalg.norm(q / r, axis=1)
    k1 = np.linalg.norm(q / (r * r), axis=1)
    return k0 * (k0 - 1.0) / np.maximum(k1, 1e-9)


def sd_capsule(p, a, ra, b, rb):
    a, b = np.asarray(a), np.asarray(b)
    pa, ba = p - a, b - a
    h = np.clip((pa @ ba) / (ba @ ba), 0.0, 1.0)
    return np.linalg.norm(pa - np.outer(h, ba), axis=1) - (ra + (rb - ra) * h)


def field(p):
    z = p[:, 2]
    w = pchip(SL[:, 0], SL[:, 1], z)
    yf = pchip(SL[:, 0], SL[:, 2], z)
    yb = pchip(SL[:, 0], SL[:, 3], z)
    cy = pchip(SL[:, 0], SL[:, 4], z)
    nf = pchip(SL[:, 0], SL[:, 5], z)
    nb = pchip(SL[:, 0], SL[:, 6], z)
    dx, dy = p[:, 0], p[:, 1] - cy
    r = np.hypot(dx, dy)
    phi_s = np.where(r > 1e-9, dx / np.maximum(r, 1e-9), 0.0)
    phi_c = np.where(r > 1e-9, -dy / np.maximum(r, 1e-9), 1.0)
    front = phi_c >= 0
    D = np.maximum(np.where(front, cy - yf, yb - cy), 1e-6)
    W = np.maximum(w, 1e-6)
    n = np.where(front, nf, nb)
    R = (np.abs(phi_s / W) ** n + np.abs(phi_c / D) ** n) ** (-1.0 / n)
    f = np.where((z < SL[0, 0]) | (z > SL[-1, 0]), 0.05, r - R)
    # Delicate nose + soft anime lips
    f = smin(f, sd_capsule(p, (0.0, -0.078, 1.610), 0.0020, (0.0, -0.088, 1.576), 0.0038), 0.008)
    f = smin(f, sd_ellipsoid(p, (0.0, -0.087, 1.574), (0.0052, 0.0044, 0.0038)), 0.005)
    for s in (1, -1):
        f = smax(f, -sd_ellipsoid(p, (s * 0.029, -0.084, 1.618), (0.0185, 0.0115, 0.0125)), 0.005)
    f = smin(f, sd_ellipsoid(p, (0.0, -0.077, 1.550), (0.011, 0.0040, 0.0028)), 0.0035)
    f = smin(f, sd_ellipsoid(p, (0.0, -0.077, 1.542), (0.010, 0.0042, 0.0032)), 0.0035)
    f = smax(f, -sd_ellipsoid(p, (0.0, -0.080, 1.546), (0.012, 0.0048, 0.0011)), 0.0014)
    return f


def rebuild_head_eyes_lashes():
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=2.0)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=CUBE_N - 1, use_grid_fill=True)
    verts = np.array([v.co[:] for v in bm.verts], dtype=float)
    faces = [tuple(v.index for v in f.verts) for f in bm.faces]
    bm.free()
    dirs = verts / np.linalg.norm(verts, axis=1, keepdims=True)
    y = dirs[:, 1]
    s = np.where(y < 0, 1.0 - (1.0 - FRONT_PACK) * (-y), 1.0)
    dirs = np.stack([dirs[:, 0] * s, dirs[:, 1], dirs[:, 2] * s], axis=1)
    dirs /= np.linalg.norm(dirs, axis=1, keepdims=True)
    lo = np.full(len(dirs), 0.01)
    hi = np.full(len(dirs), 0.20)
    for _ in range(26):
        mid = 0.5 * (lo + hi)
        pts = RAY_ORIGIN + dirs * mid[:, None]
        inside = field(pts) < 0.0
        lo = np.where(inside, mid, lo)
        hi = np.where(inside, hi, mid)
    pts = RAY_ORIGIN + dirs * (0.5 * (lo + hi))[:, None]
    head = io.mesh_object("storm_spirit_head", pts.tolist(), faces, "HEAD")
    su.recalc_normals(head)
    io.set_preview_color(head, (0.90, 0.80, 0.74, 1.0))

    # Crisp sculpted upper-lash arcs framing the serene eyes
    lv, lf = [], []
    for side in (1, -1):
        su.blade(lv, lf, [
            (side * 0.015, -0.080, 1.622),
            (side * 0.026, -0.082, 1.628),
            (side * 0.038, -0.077, 1.626),
            (side * 0.047, -0.070, 1.622),
        ], width=0.0055, thick=0.0040, up_hint=(0, -1, 0), nseg=5, nring=4, taper_w=0.55)
    lashes = io.mesh_object("storm_spirit_lashes", lv, lf, "HEAD")
    su.recalc_normals(lashes)
    io.set_preview_color(lashes, (0.14, 0.16, 0.22, 1.0))
    return head, lashes


def rebuild_ears_and_ornament():
    """Sculpted pointed fox/spirit ears + iconic dark-and-gold ear ornament on right ear."""
    ev, ef = [], []
    for side in (1, -1):
        # Outer sculpted fox ear silhouette
        su.blade(ev, ef, [
            (side * 0.040, 0.006, 1.702),
            (side * 0.070, 0.002, 1.778),
            (side * 0.096, 0.005, 1.848),
            (side * 0.112, 0.010, 1.898),
        ], width=0.070, thick=0.028, up_hint=(0.0, -1.0, 0.0), nseg=8, nring=6, taper_w=0.88, taper_h=0.72)
        # Inner ear tuft Accent
        su.blade(ev, ef, [
            (side * 0.048, -0.008, 1.718),
            (side * 0.068, -0.010, 1.762),
            (side * 0.082, -0.006, 1.805),
            (side * 0.092, -0.002, 1.838),
        ], width=0.024, thick=0.010, up_hint=(0.0, -1.0, 0.0), nseg=5, nring=4, taper_w=0.9)

    ears = io.mesh_object("storm_spirit_ears", ev, ef, "HEAD")
    su.recalc_normals(ears)
    io.set_preview_color(ears, (0.90, 0.92, 0.97, 1.0))

    # Iconic dark-and-gold ribbon/hair ornament pinned at the base of her right ear (-X)
    ov, of = [], []
    # Central brooch clasp
    c_rings = []
    for ds, r in ((-0.006, 0.012), (0.0, 0.018), (0.006, 0.012)):
        c = Vector((-0.056, -0.024 + ds * 0.6, 1.745))
        c_rings.append(su.add_verts(ov, su.ring(c, Vector((1, 0, 0)), Vector((0, 0, 1)), r, r * 0.85, n=8, ex=2.2)))
    for a, b in zip(c_rings[:-1], c_rings[1:]):
        su.bridge(of, a, b, closed=True)
    su.cap_ladder(of, c_rings[0], flip=True)
    su.cap_ladder(of, c_rings[-1], flip=False)

    # Twin swept ornament blades/ribbons flaring from the clasp
    su.blade(ov, of, [
        (-0.056, -0.022, 1.745),
        (-0.085, -0.032, 1.775),
        (-0.108, -0.025, 1.800),
        (-0.125, -0.015, 1.815),
    ], width=0.022, thick=0.007, up_hint=(0, -1, 0), nseg=5, nring=4, taper_w=0.8)
    su.blade(ov, of, [
        (-0.056, -0.022, 1.740),
        (-0.092, -0.034, 1.725),
        (-0.118, -0.028, 1.695),
        (-0.130, -0.018, 1.662),
    ], width=0.020, thick=0.006, up_hint=(0, -1, 0), nseg=5, nring=4, taper_w=0.8)

    orn = io.mesh_object("storm_spirit_ear_ornament", ov, of, "ACCESSORIES")
    su.recalc_normals(orn)
    io.set_preview_color(orn, (0.76, 0.62, 0.34, 1.0))
    return ears, orn


def rebuild_hair():
    """Enriched silver-white hair with fine layered bangs and sweeping multi-strand high ponytail."""
    verts, faces = [], []
    cap_rings = [
        (1.565, 0.073, -0.015, 0.113, 0.028),
        (1.600, 0.077, -0.045, 0.117, 0.022),
        (1.640, 0.080, -0.083, 0.119, 0.015),
        (1.682, 0.077, -0.081, 0.115, 0.015),
        (1.720, 0.065, -0.060, 0.096, 0.017),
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

    # Fine center bang lock
    su.blade(verts, faces, [
        (0.000, -0.068, 1.735),
        (0.004, -0.091, 1.692),
        (0.008, -0.093, 1.652),
        (0.010, -0.086, 1.622),
    ], width=0.030, thick=0.014, up_hint=(0.0, -1.0, 0.0), nseg=6, nring=6, taper_w=0.9)

    for s in (1, -1):
        su.blade(verts, faces, [
            (s * 0.008, -0.066, 1.736),
            (s * 0.048, -0.093, 1.700),
            (s * 0.079, -0.082, 1.635),
            (s * 0.072, -0.060, 1.545),
        ], width=0.046, thick=0.020, up_hint=(s * 0.35, -0.94, 0.0), nseg=7, nring=6, taper_w=0.82)

        su.blade(verts, faces, [
            (s * 0.032, -0.045, 1.725),
            (s * 0.082, -0.048, 1.670),
            (s * 0.096, -0.035, 1.585),
            (s * 0.082, -0.020, 1.500),
        ], width=0.044, thick=0.020, up_hint=(s * 0.7, -0.7, 0.0), nseg=7, nring=6, taper_w=0.82)

        # Delicate secondary cheek wisp
        su.blade(verts, faces, [
            (s * 0.048, -0.032, 1.695),
            (s * 0.092, -0.028, 1.635),
            (s * 0.105, -0.015, 1.565),
            (s * 0.098, -0.005, 1.515),
        ], width=0.024, thick=0.012, up_hint=(s * 0.85, -0.5, 0.0), nseg=6, nring=6, taper_w=0.9)

        su.blade(verts, faces, [
            (s * 0.045, 0.055, 1.665),
            (s * 0.072, 0.078, 1.605),
            (s * 0.078, 0.088, 1.545),
            (s * 0.062, 0.085, 1.495),
        ], width=0.040, thick=0.018, up_hint=(s * 0.5, 0.85, 0.0), nseg=6, nring=6, taper_w=0.85)

    # Sweeping long high ponytail (5 layered flowing locks)
    su.blade(verts, faces, [
        (-0.015, 0.095, 1.735),
        (-0.115, 0.165, 1.948),
        (-0.268, 0.218, 1.520),
        (-0.195, 0.175, 0.940),
    ], width=0.168, thick=0.115, up_hint=(-0.3, 0.9, 0.2), nseg=12, nring=8, taper_w=0.68, taper_h=0.65)

    su.blade(verts, faces, [
        (-0.020, 0.100, 1.742),
        (-0.148, 0.185, 1.970),
        (-0.342, 0.242, 1.560),
        (-0.278, 0.195, 1.020),
    ], width=0.118, thick=0.076, up_hint=(-0.5, 0.8, 0.2), nseg=12, nring=8, taper_w=0.78, taper_h=0.70)

    su.blade(verts, faces, [
        (-0.005, 0.105, 1.730),
        (-0.075, 0.180, 1.912),
        (-0.188, 0.238, 1.480),
        (-0.125, 0.190, 0.975),
    ], width=0.116, thick=0.072, up_hint=(0.0, 0.95, 0.2), nseg=11, nring=8, taper_w=0.78, taper_h=0.70)

    su.blade(verts, faces, [
        (-0.018, 0.098, 1.735),
        (-0.132, 0.170, 1.922),
        (-0.298, 0.205, 1.380),
        (-0.332, 0.155, 0.870),
    ], width=0.084, thick=0.050, up_hint=(-0.4, 0.85, 0.2), nseg=10, nring=6, taper_w=0.85)

    # Extra outer wind-swept cyan tip wisp curling outward from ponytail
    su.blade(verts, faces, [
        (-0.022, 0.102, 1.740),
        (-0.165, 0.195, 1.955),
        (-0.375, 0.235, 1.480),
        (-0.395, 0.165, 1.080),
    ], width=0.062, thick=0.036, up_hint=(-0.6, 0.75, 0.2), nseg=10, nring=6, taper_w=0.90)

    obj = io.mesh_object("storm_spirit_hair", verts, faces, "HEAD")
    su.recalc_normals(obj)
    io.set_preview_color(obj, (0.86, 0.93, 0.98, 1.0))
    return obj


def main():
    rebuild_head_eyes_lashes()
    rebuild_ears_and_ornament()
    rebuild_hair()
    sio.save_spirit_next(__file__, "S3: refined Seren face/lashes, sculpted fox ears + ear ornament, enriched flowing ponytail")


main()
