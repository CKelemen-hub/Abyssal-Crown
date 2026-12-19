"""Spirit Companion (Seren) Stage 2, step 11: floating slender female body, hands,
head/face structure, eyes, and pointed fox/spirit ears.

Run on spirit_v001.blend:
  blender --background art/characters/storm/blender/spirit_v001.blend \
      --python art/characters/storm/scripts/11_spirit_body_head.py
Saves art/characters/storm/blender/spirit_v002.blend.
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

COMP = {16: 1.022, 8: 1.085}

# Graceful slender female upper body tapering cleanly at lower pelvis into spirit wisp
TORSO = [
    (0.840, 0.115, 0.068, 0.082, 0.004, 2.1),   # tapers into spirit tail base
    (0.920, 0.146, 0.080, 0.098, 0.004, 2.2),   # hips
    (0.990, 0.142, 0.082, 0.095, 0.002, 2.2),
    (1.060, 0.116, 0.074, 0.078, 0.000, 2.1),
    (1.125, 0.098, 0.068, 0.066, 0.000, 2.1),   # slender waist
    (1.195, 0.114, 0.078, 0.072, 0.000, 2.2),   # ribs
    (1.265, 0.130, 0.106, 0.082, 0.000, 2.3),   # bust / chest
    (1.325, 0.138, 0.092, 0.086, 0.000, 2.3),   # arm hole bottom
    (1.380, 0.136, 0.078, 0.084, 0.002, 2.3),   # arm hole middle
    (1.432, 0.122, 0.060, 0.072, 0.005, 2.3),   # arm hole top / shoulders
    (1.452, 0.078, 0.048, 0.056, 0.006, 2.1),
    (1.466, 0.048, 0.038, 0.044, 0.006, 2.0),   # slender neck base
    (1.494, 0.041, 0.033, 0.038, 0.007, 2.0),
    (1.524, 0.039, 0.032, 0.037, 0.010, 2.0),
    (1.555, 0.037, 0.030, 0.035, 0.014, 2.0),   # inside head
]
ARM_RINGS_Z = (7, 8, 9)
NT = 16

SHOULDER = Vector((0.142, 0.000, 1.408))
APOSE_DEG = 52.0  # graceful downward-angled floating A-pose matching turnaround
ARM = [
    (0.025, 0.048, 0.045, 2.1, 0.006),
    (0.080, 0.042, 0.040, 2.0, 0.003),
    (0.155, 0.035, 0.036, 2.0, 0.000),
    (0.230, 0.031, 0.032, 2.0, 0.000),
    (0.295, 0.028, 0.029, 2.0, 0.000),   # elbow
    (0.375, 0.030, 0.030, 2.0, 0.001),   # slender forearm
    (0.455, 0.024, 0.026, 2.0, 0.000),
    (0.525, 0.019, 0.024, 2.0, 0.000),   # wrist
]
NA = 8


def spow(t, n):
    return math.copysign(abs(t) ** (2.0 / n), t)


def torso_ring(z, w, df, db, cy, n):
    c = COMP[NT]
    pts = []
    for k in range(NT):
        th = 2 * math.pi * k / NT
        s, co = math.sin(th), math.cos(th)
        d = df if co >= 0 else db
        pts.append((w * c * spow(s, n), cy - d * c * spow(co, n), z))
    return pts


def unwrap(angles):
    out = [angles[0]]
    for a in angles[1:]:
        while a < out[-1]:
            a += 2 * math.pi
        out.append(a)
    return out


def aligned_uniform(angles):
    n = len(angles)
    base = sum(a - 2 * math.pi * j / n for j, a in enumerate(angles)) / n
    return [base + 2 * math.pi * j / n for j in range(n)]


def lerp(a, b, t):
    return a + (b - a) * t


def build_body():
    verts, faces = [], []

    def add(pts):
        i0 = len(verts)
        verts.extend(pts)
        return list(range(i0, i0 + len(pts)))

    def bridge(r0, r1, skip=()):
        n = len(r0)
        for k in range(n):
            if k in skip:
                continue
            faces.append((r0[k], r0[(k + 1) % n], r1[(k + 1) % n], r1[k]))

    def cap_ladder(r, flip=False):
        n = len(r)
        for i in range(n // 2 - 1):
            q = (r[i], r[i + 1], r[n - 2 - i], r[n - 1 - i])
            faces.append(q[::-1] if flip else q)

    rings = [add(torso_ring(*row)) for row in TORSO]
    za, zb, zc = ARM_RINGS_Z
    for r in range(len(rings) - 1):
        skip = {3, 4, 11, 12} if r in (za, zb) else set()
        bridge(rings[r], rings[r + 1], skip)

    # Cap neck top and lower pelvis base
    top = rings[-1]
    ci_t = add([(0.0, TORSO[-1][4], TORSO[-1][0] + 0.004)])[0]
    for k in range(NT):
        faces.append((top[k], top[(k + 1) % NT], ci_t))
    bot = rings[0]
    ci_b = add([(0.0, TORSO[0][4], TORSO[0][0] - 0.025)])[0]
    for k in range(NT):
        faces.append((bot[(k + 1) % NT], bot[k], ci_b))

    # Slender arms
    ca, sa = math.cos(math.radians(APOSE_DEG)), math.sin(math.radians(APOSE_DEG))
    for side in (1, -1):
        ks = (3, 4, 5) if side == 1 else (13, 12, 11)
        ra, rb, rc = rings[za], rings[zb], rings[zc]
        loop = [ra[ks[0]], ra[ks[1]], ra[ks[2]], rb[ks[2]], rc[ks[2]], rc[ks[1]], rc[ks[0]], rb[ks[0]]]
        J = (side * SHOULDER.x, SHOULDER.y, SHOULDER.z)
        a = (side * ca, 0.0, -sa)
        u = (side * sa, 0.0, ca)
        f = (0.0, -1.0, 0.0)
        ang = []
        for vi in loop:
            p = verts[vi]
            rel = [p[i] - J[i] for i in range(3)]
            pu = sum(rel[i] * u[i] for i in range(3))
            pf = sum(rel[i] * f[i] for i in range(3))
            ang.append(math.atan2(pf, pu))
        ang = unwrap(ang)
        uni = aligned_uniform(ang)
        prev = loop
        for ai, (t_, ru, rf, n, du) in enumerate(ARM):
            t = min(ai / 2.0, 1.0)
            c = COMP[NA]
            ctr = [J[i] + a[i] * t_ + u[i] * du for i in range(3)]
            pts = []
            for j in range(NA):
                b = lerp(ang[j], uni[j], t)
                cu = ru * c * spow(math.cos(b), n)
                cf = rf * c * spow(math.sin(b), n)
                pts.append(tuple(ctr[i] + u[i] * cu + f[i] * cf for i in range(3)))
            ring = add(pts)
            bridge(prev, ring)
            prev = ring
        cap_ladder(prev)

    obj = io.mesh_object("storm_spirit_body", verts, faces, "BODY")
    su.recalc_normals(obj)
    io.add_subsurf(obj, 1)
    io.set_preview_color(obj, (0.90, 0.80, 0.74, 1.0))
    return obj


def rot_about(v, axis, ang):
    return v * math.cos(ang) + axis.cross(v) * math.sin(ang) + axis * axis.dot(v) * (1 - math.cos(ang))


def build_hand(side_sign):
    verts, faces = [], []
    ca, sa = math.cos(math.radians(APOSE_DEG)), math.sin(math.radians(APOSE_DEG))
    along = Vector((side_sign * ca, 0.0, -sa))
    up = Vector((side_sign * sa, 0.0, ca))
    thumb = Vector((0.0, -1.0, 0.0))
    wrist = Vector((side_sign * SHOULDER.x, SHOULDER.y, SHOULDER.z)) + along * 0.525

    palm = [(-0.010, 0.042, 0.023), (0.000, 0.048, 0.022), (0.026, 0.064, 0.023),
            (0.056, 0.070, 0.021), (0.078, 0.068, 0.018)]
    prev = first = None
    for s, w, h in palm:
        c = wrist + along * s
        r = su.add_verts(verts, su.ring(c, thumb, up, w / 2, h / 2, n=8, ex=2.6))
        if prev is None:
            first = r
        else:
            su.bridge(faces, prev, r)
        prev = r
    su.cap_ladder(faces, first, flip=True)
    su.cap_ladder(faces, prev, flip=False)

    fingers = [
        (0.024, (0.036, 0.022, 0.018), 0.0074, 6.0),
        (0.008, (0.040, 0.025, 0.019), 0.0076, 1.5),
        (-0.008, (0.037, 0.023, 0.018), 0.0072, -3.5),
        (-0.024, (0.028, 0.018, 0.015), 0.0064, -9.0),
    ]
    for off_t, lens, r0, spr_deg in fingers:
        base = wrist + along * 0.074 + thumb * off_t
        d = rot_about(along, up, math.radians(spr_deg * side_sign))
        u_cur = up.copy()
        t_cur = d.cross(u_cur).normalized() * side_sign
        p = base
        r_prev = su.add_verts(verts, su.ring(p, t_cur, u_cur, r0, r0 * 0.9, n=6, ex=2.0))
        su.cap_ladder(faces, r_prev, flip=True)
        rad = r0
        for seg_len, curl_deg in zip(lens, (10.0, 14.0, 10.0)):
            axis = t_cur * side_sign
            d = rot_about(d, axis, math.radians(-curl_deg))
            u_cur = rot_about(u_cur, axis, math.radians(-curl_deg))
            p = p + d * seg_len
            rad *= 0.84
            r_cur = su.add_verts(verts, su.ring(p, t_cur, u_cur, rad, rad * 0.9, n=6, ex=2.0))
            su.bridge(faces, r_prev, r_cur)
            r_prev = r_cur
        su.cap_ladder(faces, r_prev, flip=False)

    # Thumb
    p = wrist + along * 0.022 + thumb * 0.030 - up * 0.006
    d = (along * 0.65 + thumb * 0.68 - up * 0.30).normalized()
    u_cur = up.copy()
    t_cur = d.cross(u_cur).normalized()
    r_prev = su.add_verts(verts, su.ring(p, t_cur, u_cur, 0.0092, 0.0085, n=6, ex=2.0))
    su.cap_ladder(faces, r_prev, flip=True)
    rad = 0.0092
    for seg_len in (0.030, 0.024, 0.018):
        p = p + d * seg_len
        rad *= 0.85
        r_cur = su.add_verts(verts, su.ring(p, t_cur, u_cur, rad, rad * 0.9, n=6, ex=2.0))
        su.bridge(faces, r_prev, r_cur)
        r_prev = r_cur
    su.cap_ladder(faces, r_prev, flip=False)

    name = "storm_spirit_hand_L" if side_sign > 0 else "storm_spirit_hand_R"
    obj = io.mesh_object(name, verts, faces, "BODY")
    su.recalc_normals(obj)
    io.set_preview_color(obj, (0.90, 0.80, 0.74, 1.0))
    return obj


# ------------------------------------------------------------------ Head SDF (delicate female anime head)
RAY_ORIGIN = np.array([0.0, 0.012, 1.625])
CUBE_N = 12   # 6 * 12 * 12 = 864 quads = 1728 tris
FRONT_PACK = 0.56

SLICES = [
    (1.505, 0.006, -0.046, -0.040, -0.043, 2.0, 2.0),
    (1.512, 0.016, -0.056, -0.026, -0.038, 1.9, 2.0),   # delicate chin
    (1.524, 0.028, -0.064, -0.006, -0.024, 1.9, 2.0),
    (1.538, 0.042, -0.070, 0.020, -0.008, 1.95, 2.1),
    (1.554, 0.052, -0.073, 0.048, 0.006, 2.05, 2.2),    # mouth
    (1.572, 0.060, -0.075, 0.070, 0.014, 2.15, 2.4),    # soft jaw
    (1.594, 0.066, -0.078, 0.088, 0.016, 2.3, 2.3),     # cheeks
    (1.622, 0.071, -0.080, 0.100, 0.014, 2.4, 2.2),     # eye line
    (1.652, 0.073, -0.080, 0.104, 0.014, 2.4, 2.2),     # forehead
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
    # Delicate nose
    f = smin(f, sd_capsule(p, (0.0, -0.077, 1.610), 0.0020, (0.0, -0.086, 1.576), 0.0038), 0.009)
    f = smin(f, sd_ellipsoid(p, (0.0, -0.085, 1.574), (0.0055, 0.0045, 0.0040)), 0.005)
    for s in (1, -1):
        f = smax(f, -sd_ellipsoid(p, (s * 0.029, -0.083, 1.618), (0.018, 0.011, 0.012)), 0.005)
    f = smax(f, -sd_ellipsoid(p, (0.0, -0.075, 1.546), (0.010, 0.0035, 0.0010)), 0.0015)
    return f


def build_head_and_features():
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

    # Eyes
    for side, suf in ((1, "L"), (-1, "R")):
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=10, v_segments=8, radius=0.0105)
        for v in bm.verts:
            v.co.x += side * 0.028
            v.co.y += -0.068
            v.co.z += 1.618
        me = bpy.data.meshes.new("storm_spirit_eye_" + suf)
        bm.to_mesh(me)
        bm.free()
        io.remove_object("storm_spirit_eye_" + suf)
        o = bpy.data.objects.new("storm_spirit_eye_" + suf, me)
        io.ensure_collection("HEAD").objects.link(o)
        for p in me.polygons:
            p.use_smooth = True
        io.set_preview_color(o, (0.20, 0.24, 0.30, 1.0))

    # Upright pointed fox/spirit ears on top of the head (iconic silhouette in Seren turnaround!)
    ev, ef = [], []
    for side in (1, -1):
        su.blade(ev, ef, [
            (side * 0.042, 0.005, 1.705),
            (side * 0.068, 0.002, 1.775),
            (side * 0.092, 0.004, 1.842),
            (side * 0.106, 0.008, 1.890),
        ], width=0.064, thick=0.026, up_hint=(0.0, -1.0, 0.0), nseg=7, nring=6, taper_w=0.88, taper_h=0.7)
    ears = io.mesh_object("storm_spirit_ears", ev, ef, "HEAD")
    su.recalc_normals(ears)
    io.set_preview_color(ears, (0.90, 0.92, 0.97, 1.0))
    return head, ears


def main():
    build_body()
    build_hand(1)
    build_hand(-1)
    build_head_and_features()
    sio.save_spirit_next(__file__, "Seren base floating body, hands, female head/face, eyes, pointed fox ears")


main()
