"""Storm Stage 2, step 03: head, face structure, ears, eyes, blindfold, and hands.

Run on the latest version:
  blender --background art/characters/storm/blender/storm_v002.blend \
      --python art/characters/storm/scripts/03_head_hands.py
Saves storm_v003.blend.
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

# ------------------------------------------------------------------ Head SDF
RAY_ORIGIN = np.array([0.0, 0.015, 1.735])
CUBE_N = 14           # 6 * 14 * 14 = 1176 quads = 2352 tris (on 2400 budget)
FRONT_PACK = 0.58

# Slice keys: z, half-width, front y, back y, centre y, front exp, back exp
SLICES = [
    (1.598, 0.008, -0.052, -0.044, -0.048, 2.0, 2.0),
    (1.603, 0.020, -0.062, -0.032, -0.042, 2.0, 2.0),   # firm chin
    (1.612, 0.032, -0.070, -0.012, -0.030, 1.98, 2.0),
    (1.623, 0.044, -0.075, 0.014, -0.014, 2.0, 2.0),
    (1.636, 0.054, -0.078, 0.044, 0.004, 2.05, 2.2),    # mouth
    (1.650, 0.063, -0.080, 0.068, 0.014, 2.15, 2.5),
    (1.663, 0.068, -0.081, 0.085, 0.018, 2.25, 2.6),    # jaw angle
    (1.677, 0.072, -0.082, 0.096, 0.019, 2.35, 2.4),
    (1.694, 0.075, -0.084, 0.105, 0.018, 2.4, 2.2),     # cheekbones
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

NOSE_RIDGE = ((0.0, -0.082, 1.714), 0.0024, (0.0, -0.092, 1.676), 0.0046, 0.010)
NOSE_TIP = ((0.0, -0.091, 1.673), (0.0070, 0.0056, 0.0049), 0.006)
BROWS = [((s * 0.035, -0.075, 1.750), (0.019, 0.0085, 0.0060), 0.010, s * 0.12) for s in (1, -1)]
SOCKETS = [((s * 0.0335, -0.090, 1.730), (0.0200, 0.0125, 0.0130), 0.005) for s in (1, -1)]
MOUTH = ((0.0, -0.081, 1.638), (0.0125, 0.0042, 0.0012), 0.0015)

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
    # Nose
    p0, r0, p1, r1, kb = NOSE_RIDGE
    f = smin(f, sd_capsule(p, p0, r0, p1, r1), kb)
    c, rad, kb = NOSE_TIP
    f = smin(f, sd_ellipsoid(p, c, rad), kb)
    for c, rad, kb, ry in BROWS:
        f = smin(f, sd_ellipsoid(p, c, rad, ry), kb)
    for c, rad, kb in SOCKETS:
        f = smax(f, -sd_ellipsoid(p, c, rad), kb)
    c, rad, kb = MOUTH
    f = smax(f, -sd_ellipsoid(p, c, rad), kb)
    return f


def cube_sphere_dirs(n):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=2.0)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=n - 1, use_grid_fill=True)
    verts = np.array([v.co[:] for v in bm.verts], dtype=float)
    faces = [tuple(v.index for v in f.verts) for f in bm.faces]
    bm.free()
    dirs = verts / np.linalg.norm(verts, axis=1, keepdims=True)
    # Pack towards -Y (front face)
    y = dirs[:, 1]
    s = np.where(y < 0, 1.0 - (1.0 - FRONT_PACK) * (-y), 1.0)
    dirs = np.stack([dirs[:, 0] * s, dirs[:, 1], dirs[:, 2] * s], axis=1)
    dirs /= np.linalg.norm(dirs, axis=1, keepdims=True)
    return dirs, faces


def build_head():
    dirs, faces = cube_sphere_dirs(CUBE_N)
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


def build_ears():
    objs = []
    for side, suf in ((1, "L"), (-1, "R")):
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=10, v_segments=6, radius=1.0)
        for v in bm.verts:
            x, y, z = v.co
            v.co = (side * (0.076 + 0.010 * x + 0.004 * max(y, 0)),
                    0.018 + 0.016 * y,
                    1.706 + 0.028 * z)
        me = bpy.data.meshes.new("storm_ear_" + suf)
        bm.to_mesh(me)
        bm.free()
        io.remove_object("storm_ear_" + suf)
        o = bpy.data.objects.new("storm_ear_" + suf, me)
        io.ensure_collection("HEAD").objects.link(o)
        for p in me.polygons:
            p.use_smooth = True
        io.set_preview_color(o, (0.86, 0.74, 0.66, 1.0))
        objs.append(o)
    return objs


def build_eyes():
    objs = []
    for side, suf in ((1, "L"), (-1, "R")):
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=12, v_segments=8, radius=0.011)
        for v in bm.verts:
            v.co.x += side * 0.032
            v.co.y += -0.074
            v.co.z += 1.730
        me = bpy.data.meshes.new("storm_eye_" + suf)
        bm.to_mesh(me)
        bm.free()
        io.remove_object("storm_eye_" + suf)
        o = bpy.data.objects.new("storm_eye_" + suf, me)
        io.ensure_collection("HEAD").objects.link(o)
        for p in me.polygons:
            p.use_smooth = True
        io.set_preview_color(o, (0.22, 0.85, 0.92, 1.0))
        objs.append(o)
    return objs


def build_blindfold():
    """Blue cloth blindfold wrapping across eyes and tying at back of head."""
    verts, faces = [], []
    n_u = 32
    zs = [1.714, 1.724, 1.736, 1.747]
    rings = []
    for zi, z in enumerate(zs):
        # Slight upward curve at back of head to sit under the ponytail
        pts = []
        for k in range(n_u):
            th = 2.0 * math.pi * k / n_u
            sx, cy_dir = math.sin(th), math.cos(th)
            # Front is -Y (cos = 1 -> y negative)
            w = 0.084
            df = 0.094 if abs(sx) < 0.5 else 0.090
            db = 0.123
            d = df if cy_dir >= 0 else db
            z_off = 0.008 * max(-cy_dir, 0.0)
            # Slight fold ridge in middle
            bump = 0.0025 if zi in (1, 2) else 0.0
            x = (w + bump) * su.spow(sx, 2.35)
            y = 0.015 - (d + bump) * su.spow(cy_dir, 2.35)
            pts.append((x, y, z + z_off))
        rings.append(su.add_verts(verts, pts))
    for a, b in zip(rings[:-1], rings[1:]):
        su.bridge(faces, a, b, closed=True)

    # Small trailing tie ends at back of head
    for side in (-1, 1):
        p0 = Vector((side * 0.008, 0.128, 1.738))
        p1 = Vector((side * 0.020, 0.145, 1.718))
        p2 = Vector((side * 0.026, 0.155, 1.685))
        p3 = Vector((side * 0.032, 0.158, 1.650))
        su.blade(verts, faces, [p0, p1, p2, p3], 0.022, 0.006, (0, 1, 0),
                 nseg=6, nring=6, taper_w=0.45, taper_h=0.4)

    obj = io.mesh_object("storm_blindfold", verts, faces, "ACCESSORIES")
    su.recalc_normals(obj)
    io.add_solidify(obj, 0.0035, offset=1.0)
    io.set_preview_color(obj, (0.18, 0.34, 0.78, 1.0))
    return obj


# ------------------------------------------------------------------ Hands
SHOULDER = Vector((0.188, 0.0, 1.495))
APOSE_DEG = 45.0
WRIST_T = 0.60

PALM = [(-0.012, 0.052, 0.031), (0.000, 0.058, 0.029), (0.030, 0.080, 0.031),
        (0.065, 0.088, 0.029), (0.092, 0.086, 0.023)]
PALM_LEN = 0.092
FINGERS = [
    ("index", 0.030, (0.041, 0.026, 0.021), 0.0092, 5.0),
    ("middle", 0.009, (0.045, 0.029, 0.022), 0.0094, 1.0),
    ("ring", -0.011, (0.042, 0.027, 0.021), 0.0089, -4.0),
    ("little", -0.030, (0.033, 0.021, 0.018), 0.0080, -9.0),
]
CURL_RELAXED = (16.0, 24.0, 16.0)


def rot_about(v, axis, ang):
    return v * math.cos(ang) + axis.cross(v) * math.sin(ang) + axis * axis.dot(v) * (1 - math.cos(ang))


def build_hand(side_sign):
    verts, faces = [], []
    ca, sa = math.cos(math.radians(APOSE_DEG)), math.sin(math.radians(APOSE_DEG))
    along = Vector((side_sign * ca, 0.0, -sa))
    up = Vector((side_sign * sa, 0.0, ca))
    thumb = Vector((0.0, -1.0, 0.0))
    wrist = Vector((side_sign * SHOULDER.x, SHOULDER.y, SHOULDER.z)) + along * WRIST_T

    prev = None
    first = None
    for s, w, h in PALM:
        c = wrist + along * s
        r = su.add_verts(verts, su.ring(c, thumb, up, w / 2, h / 2, n=10, ex=2.8))
        if prev is None:
            first = r
        else:
            su.bridge(faces, prev, r)
        prev = r
    su.cap_ladder(faces, first, flip=True)
    su.cap_ladder(faces, prev, flip=False)

    # Fingers
    for _, off_t, lens, r0, spr_deg in FINGERS:
        base = wrist + along * (PALM_LEN - 0.004) + thumb * off_t
        d = rot_about(along, up, math.radians(spr_deg * side_sign))
        u_cur = up.copy()
        t_cur = d.cross(u_cur).normalized() * side_sign
        p = base
        r_prev = su.add_verts(verts, su.ring(p, t_cur, u_cur, r0, r0 * 0.92, n=6, ex=2.0))
        su.cap_ladder(faces, r_prev, flip=True)
        rad = r0
        for seg_len, curl_deg in zip(lens, CURL_RELAXED):
            axis = t_cur * side_sign
            d = rot_about(d, axis, math.radians(-curl_deg))
            u_cur = rot_about(u_cur, axis, math.radians(-curl_deg))
            p = p + d * seg_len
            rad *= 0.84
            r_cur = su.add_verts(verts, su.ring(p, t_cur, u_cur, rad, rad * 0.90, n=6, ex=2.0))
            su.bridge(faces, r_prev, r_cur)
            r_prev = r_cur
        su.cap_ladder(faces, r_prev, flip=False)

    # Thumb
    p = wrist + along * 0.025 + thumb * 0.036 - up * 0.008
    d = (along * 0.65 + thumb * 0.65 - up * 0.35).normalized()
    u_cur = up.copy()
    t_cur = d.cross(u_cur).normalized()
    r_prev = su.add_verts(verts, su.ring(p, t_cur, u_cur, 0.0115, 0.0105, n=6, ex=2.0))
    su.cap_ladder(faces, r_prev, flip=True)
    rad = 0.0115
    for seg_len, curl_deg in ((0.036, 12.0), (0.028, 18.0), (0.022, 16.0)):
        d = (d - up * math.sin(math.radians(curl_deg))).normalized()
        p = p + d * seg_len
        rad *= 0.85
        r_cur = su.add_verts(verts, su.ring(p, t_cur, u_cur, rad, rad * 0.92, n=6, ex=2.0))
        su.bridge(faces, r_prev, r_cur)
        r_prev = r_cur
    su.cap_ladder(faces, r_prev, flip=False)

    name = "storm_hand_L" if side_sign > 0 else "storm_hand_R"
    obj = io.mesh_object(name, verts, faces, "BODY")
    su.recalc_normals(obj)
    # Left hand is armored dark/gold gauntlet; right hand is skin (under glowing energy shell)
    if side_sign > 0:
        io.set_preview_color(obj, (0.22, 0.22, 0.26, 1.0))
    else:
        io.set_preview_color(obj, (0.86, 0.74, 0.66, 1.0))
    return obj


def main():
    io.check_opened_latest(CID)
    build_head()
    build_ears()
    build_eyes()
    build_blindfold()
    build_hand(1)
    build_hand(-1)
    io.save_next(CID, __file__, "head/face SDF, ears, eyes, blue blindfold, A-pose hands")


main()
