"""Storm Stage 3, step 08: detailed head/face, sculpted ears, layered blindfold with knot,
refined swept hair + ponytail locks, and layered silver neck chains.

Run on storm_v007.blend:
  blender --background art/characters/storm/blender/storm_v007.blend \
      --python art/characters/storm/scripts/08_s3_head_hair_blindfold.py
Saves storm_v008.blend.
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
import blend_io as io  # noqa: E402
import shape_utils as su  # noqa: E402

CID = "storm"

# ------------------------------------------------------------------ Refined Head SDF
RAY_ORIGIN = np.array([0.0, 0.015, 1.735])
CUBE_N = 15   # 6 * 15 * 15 = 1350 quads = 2700 tris
FRONT_PACK = 0.56

SLICES = [
    (1.597, 0.007, -0.053, -0.044, -0.048, 2.0, 2.0),
    (1.602, 0.019, -0.064, -0.032, -0.042, 1.95, 2.0),  # firm sculpted chin
    (1.612, 0.031, -0.072, -0.012, -0.030, 1.95, 2.0),
    (1.623, 0.043, -0.076, 0.014, -0.014, 2.0, 2.0),
    (1.636, 0.053, -0.079, 0.044, 0.004, 2.05, 2.2),    # mouth
    (1.650, 0.062, -0.081, 0.068, 0.014, 2.15, 2.5),
    (1.663, 0.068, -0.082, 0.085, 0.018, 2.25, 2.6),    # jaw angle
    (1.677, 0.072, -0.083, 0.096, 0.019, 2.35, 2.4),
    (1.694, 0.075, -0.085, 0.105, 0.018, 2.4, 2.2),     # cheekbones
    (1.714, 0.077, -0.086, 0.112, 0.016, 2.45, 2.2),
    (1.735, 0.079, -0.086, 0.117, 0.015, 2.45, 2.2),    # eye line
    (1.760, 0.080, -0.087, 0.120, 0.015, 2.45, 2.2),    # brow
    (1.790, 0.079, -0.082, 0.118, 0.015, 2.4, 2.2),
    (1.815, 0.072, -0.071, 0.106, 0.017, 2.3, 2.2),
    (1.833, 0.060, -0.052, 0.088, 0.020, 2.2, 2.2),
    (1.844, 0.045, -0.032, 0.066, 0.020, 2.1, 2.1),
    (1.850, 0.030, -0.016, 0.048, 0.020, 2.0, 2.0),
    (1.853, 0.014, 0.002, 0.034, 0.020, 2.0, 2.0),
    (1.855, 0.002, 0.016, 0.022, 0.020, 2.0, 2.0),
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


def sd_ellipsoid(p, c, r, rot_y=0.0):
    q = p - np.asarray(c)
    if rot_y:
        cr, sr = math.cos(rot_y), math.sin(rot_y)
        q = np.stack([q[:, 0] * cr - q[:, 2] * sr, q[:, 1], q[:, 0] * sr + q[:, 2] * cr], axis=1)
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
    # Crisp straight anime nose bridge, tip, and nostril wings
    f = smin(f, sd_capsule(p, (0.0, -0.083, 1.716), 0.0024, (0.0, -0.095, 1.675), 0.0046), 0.009)
    f = smin(f, sd_ellipsoid(p, (0.0, -0.094, 1.672), (0.0068, 0.0055, 0.0046)), 0.005)
    for s in (1, -1):
        f = smin(f, sd_ellipsoid(p, (s * 0.0075, -0.087, 1.671), (0.0045, 0.0042, 0.0036)), 0.004)
        f = smin(f, sd_ellipsoid(p, (s * 0.035, -0.076, 1.751), (0.019, 0.0085, 0.0060), s * 0.12), 0.009)
        f = smax(f, -sd_ellipsoid(p, (s * 0.0335, -0.090, 1.730), (0.020, 0.0125, 0.0130)), 0.005)
    # Defined upper & lower lips + mouth crease
    f = smin(f, sd_ellipsoid(p, (0.0, -0.082, 1.643), (0.014, 0.0048, 0.0034)), 0.004)
    f = smin(f, sd_ellipsoid(p, (0.0, -0.082, 1.633), (0.013, 0.0052, 0.0038)), 0.004)
    f = smax(f, -sd_ellipsoid(p, (0.0, -0.086, 1.638), (0.015, 0.0055, 0.0013)), 0.0015)
    return f


def rebuild_head():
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
    hi = np.full(len(dirs), 0.22)
    for _ in range(28):
        mid = 0.5 * (lo + hi)
        pts = RAY_ORIGIN + dirs * mid[:, None]
        inside = field(pts) < 0.0
        lo = np.where(inside, mid, lo)
        hi = np.where(inside, hi, mid)
    pts = RAY_ORIGIN + dirs * (0.5 * (lo + hi))[:, None]
    obj = io.mesh_object("storm_head", pts.tolist(), faces, "HEAD")
    su.recalc_normals(obj)
    io.set_preview_color(obj, (0.86, 0.74, 0.66, 1.0))
    return obj


def rebuild_blindfold():
    """Detailed wrapped cloth blindfold with layered folds, back knot, and twin trailing tails."""
    verts, faces = [], []
    n_u = 36
    # 6 vertical rings with subtle diagonal wrap-fold ridges
    zs = [1.709, 1.717, 1.726, 1.735, 1.744, 1.752]
    rings = []
    for zi, z in enumerate(zs):
        pts = []
        for k in range(n_u):
            th = 2.0 * math.pi * k / n_u
            sx, cy_dir = math.sin(th), math.cos(th)
            w = 0.089
            df = 0.106 if abs(sx) < 0.65 else 0.099
            db = 0.129
            d = df if cy_dir >= 0 else db
            z_off = 0.010 * max(-cy_dir, 0.0)
            # Layered cloth fold ripples across front and sides
            fold = 0.0028 * math.sin(zi * 2.1 + sx * 2.4)
            edge_taper = 0.0025 if zi in (1, 2, 3, 4) else 0.0
            x = (w + edge_taper + fold) * su.spow(sx, 2.35)
            y = 0.015 - (d + edge_taper + fold) * su.spow(cy_dir, 2.35)
            pts.append((x, y, z + z_off))
        rings.append(su.add_verts(verts, pts))
    for a, b in zip(rings[:-1], rings[1:]):
        su.bridge(faces, a, b, closed=True)

    # Sculpted cloth knot at back of head
    k_rings = []
    for ds, r in ((-0.014, 0.008), (-0.006, 0.017), (0.006, 0.017), (0.014, 0.008)):
        c = Vector((0.0, 0.146 + ds * 0.4, 1.742 + ds * 0.2))
        k_rings.append(su.add_verts(verts, su.ring(c, Vector((1, 0, 0)), Vector((0, 0, 1)), r * 1.15, r, n=8, ex=2.2)))
    for a, b in zip(k_rings[:-1], k_rings[1:]):
        su.bridge(faces, a, b, closed=True)
    su.cap_ladder(faces, k_rings[0], flip=True)
    su.cap_ladder(faces, k_rings[-1], flip=False)

    # Twin flowing tie ribbons hanging from the back knot
    for side in (-1, 1):
        su.blade(verts, faces, [
            (side * 0.010, 0.142, 1.738),
            (side * 0.026, 0.162, 1.705),
            (side * 0.036, 0.172, 1.662),
            (side * 0.042, 0.170, 1.622),
        ], 0.025, 0.007, (0, 1, 0), nseg=7, nring=6, taper_w=0.42, taper_h=0.45)

    obj = io.mesh_object("storm_blindfold", verts, faces, "ACCESSORIES")
    su.recalc_normals(obj)
    io.add_solidify(obj, 0.0038, offset=1.0)
    io.set_preview_color(obj, (0.16, 0.34, 0.80, 1.0))
    return obj


def rebuild_hair():
    """Refined swept white hair with layered face-framing wisps and lush multi-strand ponytail."""
    verts, faces = [], []
    # Cranial hair cap
    cap_rings = [
        (1.700, 0.084, -0.015, 0.129, 0.030),
        (1.735, 0.089, -0.055, 0.133, 0.022),
        (1.768, 0.091, -0.093, 0.136, 0.016),
        (1.806, 0.089, -0.091, 0.131, 0.016),
        (1.840, 0.075, -0.068, 0.111, 0.018),
        (1.862, 0.046, -0.032, 0.074, 0.020),
    ]
    rings = []
    n_u = 18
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

    # Layered bangs, wispy cheek locks, and windswept temple flares
    for s in (1, -1):
        # Main forehead parting sweep (keeps blue blindfold cleanly visible!)
        su.blade(verts, faces, [
            (s * 0.010, -0.078, 1.852),
            (s * 0.064, -0.105, 1.816),
            (s * 0.094, -0.093, 1.750),
            (s * 0.080, -0.070, 1.662),
        ], width=0.052, thick=0.024, up_hint=(s * 0.35, -0.94, 0.0), nseg=8, nring=6, taper_w=0.82)

        # Delicate fine inner wisp brushing the outer edge of the blindfold
        su.blade(verts, faces, [
            (s * 0.016, -0.084, 1.844),
            (s * 0.052, -0.108, 1.796),
            (s * 0.070, -0.106, 1.735),
            (s * 0.064, -0.088, 1.672),
        ], width=0.022, thick=0.010, up_hint=(s * 0.3, -0.95, 0.0), nseg=7, nring=6, taper_w=0.92)

        # Swept outer side-bang flaring outward
        su.blade(verts, faces, [
            (s * 0.024, -0.064, 1.855),
            (s * 0.094, -0.068, 1.815),
            (s * 0.132, -0.042, 1.752),
            (s * 0.150, -0.012, 1.698),
        ], width=0.056, thick=0.024, up_hint=(s * 0.6, -0.8, 0.0), nseg=8, nring=6, taper_w=0.82)

        # Upper windswept temple flare
        su.blade(verts, faces, [
            (s * 0.045, -0.028, 1.848),
            (s * 0.108, -0.018, 1.818),
            (s * 0.154, 0.008, 1.788),
            (s * 0.178, 0.028, 1.772),
        ], width=0.044, thick=0.020, up_hint=(s * 0.5, -0.4, 0.7), nseg=7, nring=6, taper_w=0.88)

        # Lower cheek/jaw sideburn lock + secondary wisp
        su.blade(verts, faces, [
            (s * 0.070, -0.022, 1.782),
            (s * 0.102, -0.015, 1.732),
            (s * 0.114, -0.008, 1.688),
            (s * 0.098, -0.006, 1.648),
        ], width=0.038, thick=0.018, up_hint=(s * 0.9, -0.3, 0.0), nseg=6, nring=6, taper_w=0.85)

        # Rear-side lock behind ear
        su.blade(verts, faces, [
            (s * 0.058, 0.048, 1.812),
            (s * 0.102, 0.062, 1.765),
            (s * 0.120, 0.084, 1.715),
            (s * 0.110, 0.096, 1.668),
        ], width=0.044, thick=0.020, up_hint=(s * 0.7, 0.7, 0.0), nseg=6, nring=6, taper_w=0.85)

    # Lush high swept ponytail (thick central core + layered flowing strands)
    su.blade(verts, faces, [
        (0.0, 0.115, 1.818),
        (0.0, 0.224, 1.906),
        (0.0, 0.302, 1.765),
        (0.0, 0.312, 1.545),
    ], width=0.140, thick=0.108, up_hint=(0.0, 0.7, 0.7), nseg=11, nring=8, taper_w=0.68, taper_h=0.65)

    su.blade(verts, faces, [
        (0.0, 0.118, 1.828),
        (0.0, 0.234, 1.926),
        (0.0, 0.318, 1.805),
        (0.0, 0.348, 1.610),
    ], width=0.096, thick=0.066, up_hint=(0.0, 0.65, 0.75), nseg=10, nring=8, taper_w=0.78, taper_h=0.70)

    for s in (1, -1):
        su.blade(verts, faces, [
            (s * 0.016, 0.115, 1.815),
            (s * 0.054, 0.214, 1.884),
            (s * 0.076, 0.278, 1.745),
            (s * 0.064, 0.282, 1.580),
        ], width=0.080, thick=0.056, up_hint=(s * 0.45, 0.75, 0.45), nseg=9, nring=6, taper_w=0.78)

        su.blade(verts, faces, [
            (s * 0.012, 0.115, 1.802),
            (s * 0.046, 0.198, 1.838),
            (s * 0.060, 0.248, 1.715),
            (s * 0.044, 0.252, 1.605),
        ], width=0.064, thick=0.044, up_hint=(s * 0.4, 0.8, 0.4), nseg=8, nring=6, taper_w=0.80)

    # Crown top-knot base ridge locks
    for s, w in ((0, 0.074), (1, 0.036), (-1, 0.036)):
        su.blade(verts, faces, [
            (s * 0.022, 0.052, 1.856),
            (s * 0.028, 0.105, 1.915 - abs(s) * 0.008),
            (s * 0.030, 0.168, 1.912 - abs(s) * 0.008),
            (s * 0.024, 0.220, 1.862),
        ], width=w, thick=0.034, up_hint=(0.0, -0.3, 0.95), nseg=7, nring=6, taper_w=0.68)

    obj = io.mesh_object("storm_hair", verts, faces, "HEAD")
    su.recalc_normals(obj)
    io.set_preview_color(obj, (0.88, 0.90, 0.96, 1.0))
    return obj


def build_neck_chains():
    """Three layered silver necklace chains draping across the dark neck collar (Susanomodel.zip, dragonmancer_face_close_up)."""
    verts, faces = [], []
    # Three draped catenary arcs across front of neck/upper sternum
    chains = [
        # (z_side, z_mid_drop, rx, y_front, rad)
        (1.572, 1.545, 0.068, -0.058, 0.0038),
        (1.564, 1.522, 0.076, -0.072, 0.0040),
        (1.552, 1.494, 0.088, -0.092, 0.0042),
    ]
    n_seg = 16
    for zs, zm, rx, yf, rad in chains:
        pts_c = []
        for i in range(n_seg + 1):
            u = -1.0 + 2.0 * i / n_seg
            th = math.radians(u * 82.0)
            x = rx * math.sin(th)
            y = 0.008 + (yf - 0.008) * math.cos(th)
            z = zs - (zs - zm) * (math.cos(th) ** 1.4)
            pts_c.append(Vector((x, y, z)))
        c_rings = []
        for i, p in enumerate(pts_c):
            tan = (pts_c[min(i + 1, n_seg)] - pts_c[max(i - 1, 0)]).normalized()
            up_v = Vector((0, 0, 1))
            out = tan.cross(up_v).normalized()
            up_v = out.cross(tan).normalized()
            c_rings.append(su.add_verts(verts, su.ring(p, out, up_v, rad, rad, n=6, ex=2.0)))
        for a, b in zip(c_rings[:-1], c_rings[1:]):
            su.bridge(faces, a, b, closed=True)
        su.cap_ladder(faces, c_rings[0], flip=True)
        su.cap_ladder(faces, c_rings[-1], flip=False)

    obj = io.mesh_object("storm_neck_chains", verts, faces, "ACCESSORIES")
    su.recalc_normals(obj)
    io.set_preview_color(obj, (0.76, 0.80, 0.86, 1.0))
    return obj


def main():
    io.check_opened_latest(CID)
    rebuild_head()
    rebuild_blindfold()
    rebuild_hair()
    build_neck_chains()
    io.save_next(CID, __file__, "S3: refined head/face SDF, layered blindfold+knot, lush hair, 3 silver neck chains")


main()
