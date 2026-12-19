"""Shadow Stage 2, step 03: head and face structure (shadow_head, shadow_ear_L/R).

Run on the latest version:
  blender --background art/characters/shadow/blender/shadow_v###.blend \
      --python art/characters/shadow/scripts/03_head.py
Replaces the head objects and saves the next version.

Method
- The head is described as a field: negative inside, positive outside.
  1. Horizontal slices: at each height a rounded profile with its own width,
     front, back and front pointedness (a V-shaped jaw low down, a broad flat
     front at the forehead). Values between key heights are interpolated
     smoothly (monotone cubic).
  2. Small feature shapes blended in with smooth unions: nose ridge and tip,
     nostril wings, brow ridge, cheekbones; eye sockets and the mouth line are
     carved with smooth subtractions.
- A cube-sphere (all quads, no poles) is projected onto that surface along rays
  from a point inside the head. Directions are packed towards the face so the
  front gets more detail than the back of the skull, which the hair covers.
- Ears are separate simple shapes for Stage 2; Stage 3 rebuilds the face with
  proper loops around the eyes and mouth (needed for the blink shape keys) and
  joins the ears, using this head as the shape to match.

Heights follow shadow-tech.md section 1.5 (crown 1.85, eye line 1.73, chin
1.60, skull 0.16 x 0.20) except the nose base (1.668) and mouth (1.636), moved
down after measuring the concept's face crop: there the nose base sits at about
74% of the head height and the mouth at 87%.
"""

import bpy
import bmesh
import math
import sys
import pathlib

import numpy as np

HERE = pathlib.Path(__file__).resolve()
ROOT = HERE.parents[4]
sys.path.insert(0, str(ROOT / "art" / "scripts"))
import blend_io as io  # noqa: E402

CID = "shadow"

RAY_ORIGIN = np.array([0.0, 0.015, 1.735])
CUBE_N = 30           # quads along each cube-face edge
FRONT_PACK = 0.55     # < 1 packs directions towards the face

# Slice keys: z, half-width, front y, back y, centre y, front exponent, back exponent
SLICES = [
    (1.597, 0.008, -0.052, -0.044, -0.048, 2.0, 2.0),
    (1.602, 0.019, -0.061, -0.032, -0.042, 2.0, 2.0),   # chin
    (1.610, 0.030, -0.069, -0.012, -0.030, 1.95, 2.0),
    (1.621, 0.041, -0.074, 0.014, -0.014, 1.95, 2.0),
    (1.634, 0.052, -0.077, 0.044, 0.004, 2.0, 2.2),     # mouth
    (1.648, 0.061, -0.079, 0.068, 0.014, 2.1, 2.5),
    (1.661, 0.0665, -0.080, 0.085, 0.018, 2.2, 2.6),    # jaw angle
    (1.675, 0.070, -0.081, 0.096, 0.019, 2.3, 2.4),
    (1.692, 0.073, -0.083, 0.104, 0.018, 2.4, 2.2),     # cheekbones
    (1.712, 0.0755, -0.085, 0.111, 0.016, 2.45, 2.2),
    (1.735, 0.078, -0.085, 0.116, 0.015, 2.45, 2.2),    # eyes, temples
    (1.760, 0.0795, -0.086, 0.119, 0.015, 2.45, 2.2),   # brow
    (1.790, 0.079, -0.082, 0.117, 0.015, 2.4, 2.2),
    (1.815, 0.0725, -0.071, 0.105, 0.017, 2.3, 2.2),
    (1.833, 0.060, -0.052, 0.087, 0.020, 2.2, 2.2),
    (1.844, 0.045, -0.032, 0.066, 0.020, 2.1, 2.1),
    (1.850, 0.030, -0.016, 0.048, 0.020, 2.0, 2.0),
    (1.853, 0.014, 0.002, 0.034, 0.020, 2.0, 2.0),
    (1.8545, 0.002, 0.016, 0.022, 0.020, 2.0, 2.0),
]

# Feature shapes. Capsules: (p0, r0, p1, r1, blend). Ellipsoids: (centre, radii, blend).
NOSE_RIDGE = ((0.0, -0.0812, 1.712), 0.0022, (0.0, -0.0905, 1.6745), 0.0044, 0.010)
NOSE_TIP = ((0.0, -0.0897, 1.6715), (0.0068, 0.0055, 0.0048), 0.006)
BROWS = [((s * 0.035, -0.0745, 1.7495), (0.019, 0.0085, 0.0060), 0.010, s * 0.14) for s in (1, -1)]
CHEEKS = []  # cheekbones come from the slice shape (separate blobs read as lumps)
SOCKETS = [((s * 0.0335, -0.0893, 1.7290), (0.0200, 0.0125, 0.0130), 0.005) for s in (1, -1)]
MOUTH = ((0.0, -0.0800, 1.6365), (0.0110, 0.0040, 0.0011), 0.0015)


# ------------------------------------------------------------------- helpers

def pchip(xk, yk, x):
    """Monotone cubic interpolation (Fritsch-Carlson), clamped at the ends."""
    xk = np.asarray(xk, float)
    yk = np.asarray(yk, float)
    h = np.diff(xk)
    d = np.diff(yk) / h
    m = np.zeros_like(yk)
    for i in range(1, len(yk) - 1):
        if d[i - 1] * d[i] <= 0:
            m[i] = 0.0
        else:
            w1, w2 = 2 * h[i] + h[i - 1], h[i] + 2 * h[i - 1]
            m[i] = (w1 + w2) / (w1 / d[i - 1] + w2 / d[i])
    m[0], m[-1] = d[0], d[-1]
    x = np.clip(x, xk[0], xk[-1])
    i = np.clip(np.searchsorted(xk, x) - 1, 0, len(h) - 1)
    t = (x - xk[i]) / h[i]
    h00 = 2 * t ** 3 - 3 * t ** 2 + 1
    h10 = t ** 3 - 2 * t ** 2 + t
    h01 = -2 * t ** 3 + 3 * t ** 2
    h11 = t ** 3 - t ** 2
    return h00 * yk[i] + h10 * h[i] * m[i] + h01 * yk[i + 1] + h11 * h[i] * m[i + 1]


def smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
    return b + (a - b) * h - k * h * (1 - h)


def smax(a, b, k):
    return -smin(-a, -b, k)


def sd_ellipsoid(p, c, r, rot_y=0.0):
    q = p - np.asarray(c)
    if rot_y:
        cr, sr = math.cos(rot_y), math.sin(rot_y)
        x = q[:, 0] * cr - q[:, 2] * sr
        z = q[:, 0] * sr + q[:, 2] * cr
        q = np.stack([x, q[:, 1], z], axis=1)
    r = np.asarray(r)
    k0 = np.linalg.norm(q / r, axis=1)
    k1 = np.linalg.norm(q / (r * r), axis=1)
    return k0 * (k0 - 1.0) / np.maximum(k1, 1e-9)


def sd_capsule(p, a, ra, b, rb):
    a, b = np.asarray(a), np.asarray(b)
    pa, ba = p - a, b - a
    h = np.clip((pa @ ba) / (ba @ ba), 0.0, 1.0)
    return np.linalg.norm(pa - np.outer(h, ba), axis=1) - (ra + (rb - ra) * h)


SL = np.array(SLICES)


def field(p):
    z = p[:, 2]
    w = pchip(SL[:, 0], SL[:, 1], z)
    yf = pchip(SL[:, 0], SL[:, 2], z)
    yb = pchip(SL[:, 0], SL[:, 3], z)
    cy = pchip(SL[:, 0], SL[:, 4], z)
    nf = pchip(SL[:, 0], SL[:, 5], z)
    nb = pchip(SL[:, 0], SL[:, 6], z)
    dx = p[:, 0]
    dy = p[:, 1] - cy
    r = np.hypot(dx, dy)
    phi_s = np.where(r > 1e-9, dx / np.maximum(r, 1e-9), 0.0)   # sin of angle from front
    phi_c = np.where(r > 1e-9, -dy / np.maximum(r, 1e-9), 1.0)  # cos of angle from front
    front = phi_c >= 0
    D = np.where(front, cy - yf, yb - cy)
    n = np.where(front, nf, nb)
    W = np.maximum(w, 1e-6)
    D = np.maximum(D, 1e-6)
    R = (np.abs(phi_s / W) ** n + np.abs(phi_c / D) ** n) ** (-1.0 / n)
    f = r - R
    outside = (z < SL[0, 0]) | (z > SL[-1, 0])
    f = np.where(outside, 0.05, f)

    a, ra, b, rb, k = NOSE_RIDGE
    f = smin(f, sd_capsule(p, a, ra, b, rb), k)
    c, rr, k = NOSE_TIP
    f = smin(f, sd_ellipsoid(p, c, rr), k)
    for c, rr, k, rot in BROWS:
        f = smin(f, sd_ellipsoid(p, c, rr, rot), k)
    for c, rr, k in CHEEKS:
        f = smin(f, sd_ellipsoid(p, c, rr), k)
    for c, rr, k in SOCKETS:
        f = smax(f, -sd_ellipsoid(p, c, rr), k)
    c, rr, k = MOUTH
    f = smax(f, -sd_ellipsoid(p, c, rr), k)
    return f


def cube_sphere(n):
    """All-quad cube sphere with equal-angle spacing; returns unit dirs and faces."""
    s = np.tan(np.linspace(-1, 1, n + 1) * math.pi / 4)
    X, Y, Z = np.eye(3)
    frames = [(X, Y, Z), (-X, Z, Y), (Y, Z, X), (-Y, X, Z), (Z, X, Y), (-Z, Y, X)]
    key_to_idx, pts, faces = {}, [], []
    for nrm, e1, e2 in frames:
        idx = np.zeros((n + 1, n + 1), int)
        for i in range(n + 1):
            for j in range(n + 1):
                q = nrm + e1 * s[i] + e2 * s[j]
                key = tuple(np.round(q, 7))
                if key not in key_to_idx:
                    key_to_idx[key] = len(pts)
                    pts.append(q)
                idx[i, j] = key_to_idx[key]
        for i in range(n):
            for j in range(n):
                faces.append((idx[i, j], idx[i + 1, j], idx[i + 1, j + 1], idx[i, j + 1]))
    d = np.array(pts)
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    return d, faces


def pack_front(d, k):
    """Move directions towards -Y (the face): density there rises by 1/k."""
    fwd = np.array([0.0, -1.0, 0.0])
    c = np.clip(d @ fwd, -1, 1)
    a = np.arccos(c)
    t = a / math.pi
    a2 = math.pi * t * (k + (1 - k) * t)
    perp = d - np.outer(c, fwd)
    pn = np.linalg.norm(perp, axis=1, keepdims=True)
    perp = np.where(pn > 1e-9, perp / np.maximum(pn, 1e-9), np.array([1.0, 0, 0]))
    return np.outer(np.cos(a2), fwd) + perp * np.sin(a2)[:, None]


def project(dirs, o, tmax=0.25, iters=48):
    lo = np.zeros(len(dirs))
    hi = np.full(len(dirs), tmax)
    assert field(o[None, :])[0] < 0, "ray origin must be inside the head"
    for _ in range(iters):
        mid = (lo + hi) / 2
        f = field(o + dirs * mid[:, None])
        inside = f < 0
        lo = np.where(inside, mid, lo)
        hi = np.where(inside, hi, mid)
    return o + dirs * ((lo + hi) / 2)[:, None]


def build_head():
    d, faces = cube_sphere(CUBE_N)
    d = pack_front(d, FRONT_PACK)
    verts = project(d, RAY_ORIGIN)
    obj = io.mesh_object("shadow_head", verts.tolist(), faces, "HEAD")
    return obj


def build_ear(side):
    """Simple ear: a flattened, egg-shaped disc with a shallow bowl, tilted back."""
    nu, nv = 16, 6
    H, Dp, T = 0.062, 0.031, 0.011   # height, depth, thickness
    verts, faces = [], []
    rings = []
    for iv in range(nv + 1):
        rr = iv / nv  # 0 = centre, 1 = rim
        ring = []
        for iu in range(nu):
            a = 2 * math.pi * iu / nu
            ca, sa = math.cos(a), math.sin(a)
            # egg shape: the top (sa > 0) is wider than the lobe
            depth = Dp / 2 * (1.0 + 0.18 * sa)
            y = depth * ca * rr
            z = H / 2 * sa * rr
            ring.append((y, z, rr))
        rings.append(ring)
    # outer face (bowl) and inner face, joined at the rim
    def thick(rr, outer):
        bowl = -0.004 * (1 - rr ** 2) if outer else 0.0
        return (T / 2 * math.sqrt(max(1 - rr ** 4, 0)) + bowl) * (1 if outer else -1)
    idx_outer, idx_inner = [], []
    for iv, ring in enumerate(rings):
        ro, ri = [], []
        for (y, z, rr) in ring:
            ro.append(len(verts)); verts.append((thick(rr, True), y, z))
        for (y, z, rr) in ring:
            ri.append(len(verts)); verts.append((thick(rr, False), y, z))
        idx_outer.append(ro); idx_inner.append(ri)
    for iv in range(nv):
        for iu in range(nu):
            j = (iu + 1) % nu
            faces.append((idx_outer[iv][iu], idx_outer[iv][j], idx_outer[iv + 1][j], idx_outer[iv + 1][iu]))
            faces.append((idx_inner[iv][iu], idx_inner[iv + 1][iu], idx_inner[iv + 1][j], idx_inner[iv][j]))
    # rim: join outer and inner last rings
    for iu in range(nu):
        j = (iu + 1) % nu
        faces.append((idx_outer[nv][iu], idx_inner[nv][iu], idx_inner[nv][j], idx_outer[nv][j]))
    # place: local x = outward normal, y = front/back, z = up
    tilt_back = math.radians(14)    # top leans back
    flare = math.radians(22)        # back edge stands off the head
    out = []
    for (x, y, z) in verts:
        # lean the top back
        y2 = y * math.cos(tilt_back) + z * math.sin(tilt_back)
        z2 = -y * math.sin(tilt_back) + z * math.cos(tilt_back)
        # flare: rotate about the vertical axis so the back edge sticks out
        x3 = x * math.cos(flare) + y2 * math.sin(flare)
        y3 = -x * math.sin(flare) + y2 * math.cos(flare)
        out.append((side * (x3 + 0.075), y3 + 0.022, z2 + 1.702))
    obj = io.mesh_object("shadow_ear_%s" % ("L" if side > 0 else "R"), out, faces, "HEAD")
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(obj.data)
    bm.free()
    io.add_subsurf(obj, 1)
    return obj


def main():
    io.check_opened_latest(CID)
    h = build_head()
    build_ear(1)
    build_ear(-1)
    print("head verts", len(h.data.vertices), "faces", len(h.data.polygons))
    io.save_next(CID, __file__, "head structure (slice field + features), simple ears")


if __name__ == "__main__":
    main()
