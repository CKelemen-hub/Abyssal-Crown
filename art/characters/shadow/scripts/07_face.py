"""Shadow Stage 3a, step 07: clean low-poly face.

Replaces shadow_head, shadow_eye_L/R and shadow_ear_L/R, adds shadow_lash_L/R,
and saves the next version.

Run on the latest version:
  blender --background art/characters/shadow/blender/shadow_v###.blend \
      --python art/characters/shadow/scripts/07_face.py

Method
- Shape: the Stage 2 "slice field" (03_head.py) re-tuned: broader, flatter
  face front so the eyes can sit wider and larger as in the concept, a narrow
  V jaw with a small pointed chin, a short straight nose, a brow ridge that
  dips towards the nose (slight frown). No sockets or mouth carved in the
  field: the eye and mouth areas are placed explicitly (below).
- Topology: a latitude/longitude quad grid of rays from a point inside the
  head, projected onto the field (38 columns, denser at the face; 30 rows,
  denser from chin to brow). Two blocks of the grid are re-mapped into
  concentric loops:
    * each eye: a 10 x 6 cell block -> 3 rings: socket edge (projected), lid
      crease (24 vertices), lid margin (16 vertices, the edge of the eye
      opening), plus a tucked inner ring that gives the lid its thickness.
      Upper and lower lid each have 7 vertices between the corners, so
      blink_L / blink_R / eyes_narrow shape keys can close them (Stage 5).
    * the mouth: an 8 x 4 cell block -> lip outline ring and a closed mouth
      line (5 vertices between the corners), small, flat, slightly down-turned.
  No subdivision: the exported mesh is what you see (counts in the log).
- Eyes: lens patches that follow the face surface a little behind it with a
  slight dome; their outline reaches past the opening so no gap shows. The
  lens centre (custom property socket_eye) is the iris centre: Stage 4 paints
  the red right iris and the pale violet ringed left iris (Stitch picture,
  DEC-0005) with a planar projection along the eye's forward axis.
- Lashes: one thin dark wedge along each upper lid with a short sharp flick
  past the outer corner (the brows are painted in Stage 4).
- Ears: small stylised ears (helix rim, bowl), separate islands sunk into the
  head; joined at export.

Landmarks kept from shadow-tech.md 1.5 / Stage 2: crown 1.85, eye line 1.729,
nose base about 1.668, mouth 1.640, chin 1.60, skull 0.16 x 0.20.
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

CID = "shadow"
O = np.array([0.0, 0.015, 1.735])      # ray origin inside the head

# Slice keys: z, half-width, front y, back y, centre y, front exponent, back exponent
SLICES = [
    (1.597, 0.008, -0.057, -0.047, -0.052, 2.0, 2.0),
    (1.602, 0.016, -0.068, -0.040, -0.052, 1.7, 2.0),    # chin
    (1.610, 0.027, -0.0735, -0.026, -0.040, 1.7, 2.0),
    (1.621, 0.038, -0.0770, -0.006, -0.027, 1.75, 2.0),
    (1.634, 0.048, -0.0790, 0.020, -0.011, 1.9, 2.1),    # mouth
    (1.648, 0.057, -0.0795, 0.050, 0.005, 2.15, 2.4),
    (1.661, 0.0640, -0.0805, 0.080, 0.014, 2.4, 2.6),    # jaw angle
    (1.675, 0.0695, -0.0815, 0.096, 0.018, 2.6, 2.4),
    (1.692, 0.0735, -0.0825, 0.104, 0.018, 2.8, 2.2),    # cheekbones
    (1.712, 0.0760, -0.0840, 0.111, 0.016, 3.0, 2.2),
    (1.735, 0.0780, -0.0850, 0.116, 0.015, 3.1, 2.2),    # eyes, temples
    (1.760, 0.0795, -0.0855, 0.119, 0.015, 3.0, 2.2),    # brow
    (1.790, 0.0790, -0.0820, 0.117, 0.015, 2.7, 2.2),
    (1.815, 0.0725, -0.0710, 0.105, 0.017, 2.4, 2.2),
    (1.833, 0.0600, -0.0520, 0.087, 0.020, 2.2, 2.2),
    (1.844, 0.0450, -0.0320, 0.066, 0.020, 2.1, 2.1),
    (1.850, 0.0300, -0.0160, 0.048, 0.020, 2.0, 2.0),
    (1.853, 0.0140, 0.0020, 0.034, 0.020, 2.0, 2.0),
    (1.8545, 0.002, 0.0160, 0.022, 0.020, 2.0, 2.0),
]
SL = np.array(SLICES)

# Nose: ridge capsule (p0, r0, p1, r1, blend) and tip ellipsoid (centre, radii, blend)
NOSE_RIDGE = ((0.0, -0.0822, 1.703), 0.0014, (0.0, -0.0890, 1.6745), 0.0030, 0.007)
NOSE_TIP = ((0.0, -0.0880, 1.6705), (0.0060, 0.0042, 0.0038), 0.005)
# Brow ridge: (x, z, radius) at the inner and outer end, protrusion, blend
BROW = ((0.011, 1.7435, 0.0036), (0.063, 1.7615, 0.0048), 0.0030, 0.006)

# Eye (left eye; the right one is mirrored). Local frame: u along the eye
# (inner corner -, outer +), v up.
EYE_X, EYE_Z = 0.040, 1.729
HW = 0.018                       # half the eye width
CIN, COUT = -0.0018, 0.0012      # corner heights relative to the centre
# lid height, peak position, roundness on the inner and on the outer side
# (a third value blends the inner side towards a straight line: a flat, slanted lid)
# DEC-0005 (follow the Stitch picture): opening about 0.4 of the eye width, as
# drawn, so the left eye's concentric rings have room (v013 had 0.32).
AU, PEAK_U, POW_U = 0.0088, 0.74, (1.0, 0.55, 0.7)
AL, PEAK_L, POW_L = 0.0058, 0.45, (1.2, 0.9)
CREASE = dict(up=0.0038, lo=0.0038, inner=0.0032, outer=0.0045, lift_out=0.0015)
RECESS = 0.0012                  # lens centre behind the face surface
DOME = 0.0010                    # extra depth at the lens edge
MARGIN_FWD = 0.0008              # lid margin in front of the lens
UPPER_BULGE = 0.0005             # upper lid crease in front of the face surface
YAW_K = 0.85                     # how much of the face's turn the eye frame follows

# Mouth
MZ, MW, MDOWN = 1.6400, 0.0115, 0.0012
LIP_U, LIP_L, LIP_OUT = 0.0032, 0.0040, 0.0045

# Grid
COLS_HALF = [0.0, 5.0, 9.6, 14.2, 18.8, 23.4, 28.0, 32.6, 37.2, 41.8, 46.4, 51.0,
             60.0, 70.0, 82.0, 96.0, 112.0, 130.0, 152.0, 180.0]
ROWS = [-76, -66, -60, -55, -51, -48, -45, -42, -39, -35, -31, -27, -22.5, -19,
        -15, -11, -7, -3, 1, 5, 9, 13, 17, 22, 28, 35, 44, 54, 65, 77]
EYE_BLOCK = (1, 14, 10, 6)       # first half-column, first row, n cells, m cells
MOUTH_BLOCK = (4, 8, 4)          # first row, n cells (centred), m cells

SKIN = (0.80, 0.77, 0.75, 1.0)
EYE_COLOR = (0.60, 0.63, 0.70, 1.0)
LASH_COLOR = (0.10, 0.10, 0.13, 1.0)


# ------------------------------------------------------------------ the field

def pchip(xk, yk, x):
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


def field_slices(p):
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
    phi_s = np.where(r > 1e-9, dx / np.maximum(r, 1e-9), 0.0)
    phi_c = np.where(r > 1e-9, -dy / np.maximum(r, 1e-9), 1.0)
    front = phi_c >= 0
    D = np.where(front, cy - yf, yb - cy)
    n = np.where(front, nf, nb)
    W = np.maximum(w, 1e-6)
    D = np.maximum(D, 1e-6)
    R = (np.abs(phi_s / W) ** n + np.abs(phi_c / D) ** n) ** (-1.0 / n)
    f = r - R
    outside = (z < SL[0, 0]) | (z > SL[-1, 0])
    return np.where(outside, 0.05, f)


def surface_y(fn, x, z, y0=-0.3, y1=0.05):
    """Front surface y at (x, z): bisection along +Y."""
    lo, hi = y0, y1
    for _ in range(50):
        mid = (lo + hi) / 2
        if fn(np.array([[x, mid, z]]))[0] > 0:
            lo = mid
        else:
            hi = mid
    return (lo + hi) / 2


_BROW_CAPS = []


def build_brow_caps():
    (x0, z0, r0), (x1, z1, r1), prot, k = BROW
    caps = []
    for s in (1, -1):
        y0 = surface_y(field_slices, s * x0, z0) + r0 - prot
        y1 = surface_y(field_slices, s * x1, z1) + r1 - prot
        caps.append(((s * x0, y0, z0), r0, (s * x1, y1, z1), r1, k))
    return caps


def field(p):
    f = field_slices(p)
    a, ra, b, rb, k = NOSE_RIDGE
    f = smin(f, sd_capsule(p, a, ra, b, rb), k)
    c, rr, k = NOSE_TIP
    f = smin(f, sd_ellipsoid(p, c, rr), k)
    for a, ra, b, rb, k in _BROW_CAPS:
        f = smin(f, sd_capsule(p, a, ra, b, rb), k)
    return f


def project_rays(dirs, o=O, tmax=0.25, iters=48):
    lo = np.zeros(len(dirs))
    hi = np.full(len(dirs), tmax)
    for _ in range(iters):
        mid = (lo + hi) / 2
        inside = field(o + dirs * mid[:, None]) < 0
        lo = np.where(inside, mid, lo)
        hi = np.where(inside, hi, mid)
    return o + dirs * ((lo + hi) / 2)[:, None]


def project_line(p_out, d_in, tmax=0.12, iters=48):
    """Surface point on the segment p_out -> p_out + d_in * tmax (p_out outside)."""
    p_out = np.asarray(p_out, float)
    d_in = np.asarray(d_in, float)
    lo, hi = 0.0, tmax
    for _ in range(iters):
        mid = (lo + hi) / 2
        if field((p_out + d_in * mid)[None, :])[0] > 0:
            lo = mid
        else:
            hi = mid
    return p_out + d_in * (lo + hi) / 2


def field_normal(p, e=1e-4):
    p = np.asarray(p, float)
    g = np.zeros(3)
    for i in range(3):
        d = np.zeros(3)
        d[i] = e
        g[i] = field((p + d)[None, :])[0] - field((p - d)[None, :])[0]
    return g / np.linalg.norm(g)


# ------------------------------------------------------------------ eye frame

def lidshape(s, peak, pw):
    """0 at both corners, 1 at s = peak; pw = exponent, or (inner, outer)."""
    s = min(max(s, 0.0), 1.0)
    if not isinstance(pw, (tuple, list)):
        pw = (pw, pw)
    if s <= peak:
        x = s / peak
        lin = pw[2] if len(pw) > 2 else 0.0
        return lin * x + (1 - lin) * math.sin(math.pi / 2 * x) ** pw[0]
    return math.sin(math.pi / 2 * (1 - s) / (1 - peak)) ** pw[1]


class EyeFrame:
    """Left-eye frame: centre on the face surface, N forward, U outward, V up."""

    def __init__(self):
        y_s = surface_y(field, EYE_X, EYE_Z)
        self.S = np.array([EYE_X, y_s, EYE_Z])
        n = field_normal(self.S)
        yaw = math.atan2(n[0], -n[1]) * YAW_K
        self.yaw = yaw
        self.N = np.array([math.sin(yaw), -math.cos(yaw), 0.0])
        self.U = np.array([math.cos(yaw), math.sin(yaw), 0.0])
        self.V = np.array([0.0, 0.0, 1.0])

    def face_point(self, u, v):
        q = self.S + u * self.U + v * self.V + 0.05 * self.N
        return project_line(q, -self.N, 0.12)

    def lens_point(self, u, v):
        r2 = (u / HW) ** 2 + (v / 0.009) ** 2
        return self.face_point(u, v) - (RECESS + DOME * min(r2, 2.5)) * self.N


def margin_uv(s, upper):
    u = -HW + 2 * HW * s
    base = CIN + (COUT - CIN) * s
    if upper:
        return u, base + AU * lidshape(s, PEAK_U, POW_U)
    return u, base - AL * lidshape(s, PEAK_L, POW_L)


def crease_uv(s, upper):
    c = CREASE
    u = -HW - c["inner"] + (2 * HW + c["inner"] + c["outer"]) * s
    base = CIN + (COUT + c["lift_out"] - CIN) * s
    if upper:
        return u, base + (AU + c["up"]) * lidshape(s, 0.55, POW_U)
    return u, base - (AL + c["lo"]) * lidshape(s, 0.45, POW_L)


def block_param(i, j, n, m):
    """Ring index k and position s (0 inner side .. 1 outer side) in a cell block."""
    k = min(i, n - i, j, m - j)
    if k == 0:
        return 0, None, None
    hm = m / 2
    up = j >= hm
    jj = j if up else m - j
    L = (hm - k) + (n - 2 * k) + (hm - k)
    if i == k:
        a = jj - hm
    elif i == n - k:
        a = (hm - k) + (n - 2 * k) + (m - k - jj)
    else:
        a = (hm - k) + (i - k)
    return k, a / L, up


# ------------------------------------------------------------------ head mesh

def ray_dir(theta_deg, phi_deg):
    t, p = math.radians(theta_deg), math.radians(phi_deg)
    return np.array([math.cos(p) * math.sin(t), -math.cos(p) * math.cos(t), math.sin(p)])


def build_head():
    nc, nr = len(COLS_HALF), len(ROWS)
    dirs = np.array([ray_dir(COLS_HALF[c], ROWS[r]) for c in range(nc) for r in range(nr)])
    P = project_rays(dirs).reshape(nc, nr, 3)
    P[0, :, 0] = 0.0
    P[-1, :, 0] = 0.0
    deleted = set()
    ef = EyeFrame()
    print("eye frame yaw %.1f deg, surface y %.4f" % (math.degrees(ef.yaw), ef.S[1]))

    # eye block (left half)
    c0, r0, n, m = EYE_BLOCK
    ring2_uv = {}
    for c in range(c0, c0 + n + 1):
        for r in range(r0, r0 + m + 1):
            i, j = c - c0, r - r0
            k, s, up = block_param(i, j, n, m)
            if k == 0:
                continue
            if k >= 3:
                deleted.add((c, r))
                continue
            if k == 2:
                u, v = margin_uv(s, up)
                corner = abs(2 * s - 1) ** 4
                P[c, r] = ef.lens_point(u, v) + (MARGIN_FWD + 0.0006 * corner) * ef.N
                ring2_uv[(c, r)] = (u, v)
            else:
                u, v = crease_uv(s, up)
                p = ef.face_point(u, v)
                lens = ef.lens_point(u, v)
                ahead = float((p - lens) @ ef.N)
                need = 0.0025 if up else 0.0018
                if ahead < need:
                    p = p + (need - ahead) * ef.N
                if up:
                    p = p + UPPER_BULGE * ef.N
                P[c, r] = p

    # mouth block (left half: columns 0..4 are cells i = 4..8)
    mr0, mn, mm = MOUTH_BLOCK
    half = mn // 2
    for c in range(0, half + 1):
        for r in range(mr0, mr0 + mm + 1):
            i, j = c + half, r - mr0
            k, s, up = block_param(i, j, mn, mm)
            if k == 0:
                continue
            q = 2 * s - 1
            if k == 2:      # the closed mouth line
                x = MW * q
                z = MZ - MDOWN * q * q
                back = 0.0012 + 0.0004 * q * q
            else:           # lip outline
                x = (MW + LIP_OUT) * q
                zc = MZ - (MDOWN + 0.0003) * q * q
                lip = (1 - q * q) ** 0.7
                z = zc + (LIP_U * lip if up else -LIP_L * lip)
                back = 0.0 if up else 0.0006
                if abs(q) > 0.999:
                    back = 0.0008
            y = surface_y(field, x, z) + back
            P[c, r] = (x, y, z)
    P[0, :, 0] = 0.0

    # assemble the full mesh: full column fc -> half column and sign
    NF = 2 * (nc - 1)

    def half_of(fc):
        return (fc, 1.0) if fc <= nc - 1 else (NF - fc, -1.0)

    verts, index = [], {}
    for fc in range(NF):
        hc, sg = half_of(fc)
        for r in range(nr):
            if (hc, r) in deleted:
                continue
            p = P[hc, r].copy()
            p[0] *= sg
            index[(fc, r)] = len(verts)
            verts.append(tuple(p))
    bot = project_rays(np.array([[0.0, 0.0, -1.0]]))[0]
    top = project_rays(np.array([[0.0, 0.0, 1.0]]))[0]
    ib, it = len(verts), len(verts) + 1
    verts += [tuple(bot), tuple(top)]

    def cell_half(fc):
        return fc if fc < nc - 1 else NF - 1 - fc

    faces = []
    for fc in range(NF):
        fc2 = (fc + 1) % NF
        hcell = cell_half(fc)
        for r in range(nr - 1):
            if r0 + 2 <= r < r0 + 4 and c0 + 2 <= hcell < c0 + 8:
                continue   # eye opening
            faces.append((index[(fc, r)], index[(fc2, r)], index[(fc2, r + 1)], index[(fc, r + 1)]))
        faces.append((ib, index[(fc2, 0)], index[(fc, 0)]))
        faces.append((index[(fc, nr - 1)], index[(fc2, nr - 1)], it))

    # tucked inner lid ring (lid thickness) for both eyes
    order = ([(c0 + 2 + t, r0 + 4) for t in range(7)] + [(c0 + 8, r0 + 3)]
             + [(c0 + 8 - t, r0 + 2) for t in range(7)] + [(c0 + 2, r0 + 3)])
    for sg in (1.0, -1.0):
        ring, inner = [], []
        for (hc, r) in order:
            fc = hc if sg > 0 else NF - hc
            ring.append(index[(fc, r)])
            u, v = ring2_uv[(hc, r)]
            p = ef.lens_point(u * 0.965, v * 0.86) - 0.0004 * ef.N
            p[0] *= sg
            inner.append(len(verts))
            verts.append(tuple(p))
        for a in range(len(ring)):
            b = (a + 1) % len(ring)
            faces.append((ring[a], ring[b], inner[b], inner[a]))

    obj = io.mesh_object("shadow_head", verts, faces, "HEAD")
    fix_normals(obj)
    io.set_preview_color(obj, SKIN)
    return obj, ef


def fix_normals(obj):
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.update()


# ------------------------------------------------------------------ eyes, lashes

def mirror_pts(pts, sg):
    return [(sg * p[0], p[1], p[2]) for p in pts]


def build_eye(ef, sg):
    ns, nt, E = 12, 6, 0.0030
    pts = []
    for a in range(ns + 1):
        s = a / ns
        u = -(HW + E) + 2 * (HW + E) * s
        sm = min(max((u + HW) / (2 * HW), 0.0), 1.0)
        base = CIN + (COUT - CIN) * sm
        taper = math.sin(math.pi * s) ** 0.5
        vu = base + (AU * lidshape(sm, PEAK_U, POW_U) + 0.0030) * taper
        vl = base - (AL * lidshape(sm, PEAK_L, POW_L) + 0.0030) * taper
        for b in range(nt + 1):
            v = vl + (vu - vl) * b / nt
            pts.append(tuple(ef.lens_point(u, v)))
    faces = []
    for a in range(ns):
        for b in range(nt):
            i0 = a * (nt + 1) + b
            i1 = (a + 1) * (nt + 1) + b
            faces.append((i0, i0 + 1, i1 + 1, i1) if sg > 0 else (i0, i1, i1 + 1, i0 + 1))
    name = "shadow_eye_%s" % ("L" if sg > 0 else "R")
    obj = io.mesh_object(name, mirror_pts(pts, sg), faces, "HEAD")
    obj.data.update()
    mid = obj.data.polygons[len(faces) // 2]
    if mid.normal.y > 0:
        for p in obj.data.polygons:
            p.flip()
    io.set_preview_color(obj, EYE_COLOR)
    c = ef.lens_point(0.0, 0.0)
    obj["socket_eye"] = [sg * c[0], c[1], c[2]]
    obj["socket_hint"] = "socket_eye_%s at the lens centre (socket_eye), pointing forward" % (
        "L" if sg > 0 else "R")
    return obj


def build_lash(ef, sg):
    """Thin wedge on the upper lid margin with a short flick past the outer corner."""
    samples = [0.08, 0.18, 0.28, 0.38, 0.48, 0.58, 0.68, 0.78, 0.88, 1.0]
    heights = [0.0006, 0.0013, 0.0019, 0.0024, 0.0028, 0.0031, 0.0033, 0.0033, 0.0031, 0.0027]
    fwd = 0.0022
    rings = []
    for s, h in zip(samples, heights):
        u, v = margin_uv(s, True)
        cu, cv = crease_uv(s, True)
        base = ef.lens_point(u, v) + MARGIN_FWD * ef.N
        crease = ef.face_point(cu, cv)
        dvec = crease - base
        dl = np.linalg.norm(dvec)
        up = dvec / dl
        lid_top = base + dvec * min(h / dl, 0.9)
        rings.append([base - 0.0004 * ef.N,
                      base + fwd * ef.N - 0.0003 * up,
                      base + fwd * ef.N + h * up,
                      lid_top - 0.0002 * ef.N])
    # flick: two points past the outer corner, lying on the skin, pointing out and a little down
    u1, v1 = margin_uv(1.0, True)
    for t, h in ((0.5, 0.0018), (1.0, 0.0)):
        u = u1 + 0.0075 * t
        v = v1 - 0.0012 * t
        p = ef.face_point(u, v) + 0.0003 * ef.N
        up = ef.V
        if h > 0:
            rings.append([p - 0.0003 * ef.N, p + 0.0014 * ef.N - 0.0002 * up,
                          p + 0.0014 * ef.N + h * up, p + h * up - 0.0002 * ef.N])
        else:
            tip = p + 0.0004 * ef.N
    verts, faces = [], []
    idx = []
    for rg in rings:
        idx.append(list(range(len(verts), len(verts) + 4)))
        verts += [tuple(q) for q in rg]
    it = len(verts)
    verts.append(tuple(tip))
    for a, b in zip(idx[:-1], idx[1:]):
        for q in range(4):
            faces.append((a[q], a[(q + 1) % 4], b[(q + 1) % 4], b[q]))
    for q in range(4):
        faces.append((idx[-1][q], idx[-1][(q + 1) % 4], it))
    faces.append(tuple(idx[0][::-1]))
    name = "shadow_lash_%s" % ("L" if sg > 0 else "R")
    obj = io.mesh_object(name, mirror_pts(verts, sg), faces, "HEAD")
    fix_normals(obj)
    io.set_preview_color(obj, LASH_COLOR)
    obj["outline_scale"] = 0.4
    return obj


# ------------------------------------------------------------------ ears

def build_ear(sg):
    nu = 12
    H, Dp = 0.0275, 0.0155     # half height, half depth

    def outline(scale, dy=0.0, dz=0.0):
        pts = []
        for q in range(nu):
            a = 2 * math.pi * q / nu
            ca, sa = math.cos(a), math.sin(a)
            y = Dp * ca * (1.0 + 0.16 * sa) * scale + dy
            z = H * sa * scale + dz
            pts.append((y, z))
        return pts

    def crest(q):
        """1 where the helix rim rolls over (top and back), 0 at the front-bottom."""
        a = math.degrees(2 * math.pi * q / nu) % 360   # 0 back, 90 top, 180 front, 270 lobe
        if a <= 165 or a >= 300:
            return 1.0
        if a < 200:
            return 1.0 - (a - 165) / 35.0
        if a > 270:
            return (a - 270) / 30.0
        return 0.0

    w = [crest(q) for q in range(nu)]
    rings = [
        (outline(1.00), [0.0] * nu),                                       # rim edge
        (outline(0.84, 0.0010, 0.0010), [0.0032 * k - 0.0006 * (1 - k) for k in w]),  # helix crest
        (outline(0.64, 0.0010, 0.0004), [0.0006 * k - 0.0014 * (1 - k) for k in w]),  # inside the helix
        (outline(0.36, -0.0024, -0.0042), [-0.0015] * nu),                 # bowl
    ]
    back = (outline(0.80, 0.0010), -0.0045)
    verts, faces, ids = [], [], []
    for pts, xs in rings:
        ids.append(list(range(len(verts), len(verts) + nu)))
        verts += [(x, y, z) for (y, z), x in zip(pts, xs)]
    cf = len(verts)
    verts.append((-0.0024, -0.0030, -0.0052))
    bid = list(range(len(verts), len(verts) + nu))
    verts += [(back[1], y, z) for (y, z) in back[0]]
    cb = len(verts)
    verts.append((-0.0100, 0.0010, 0.0))
    for a, b in zip(ids[:-1], ids[1:]):
        for q in range(nu):
            q2 = (q + 1) % nu
            faces.append((a[q], a[q2], b[q2], b[q]))
    for q in range(nu):
        q2 = (q + 1) % nu
        faces.append((ids[-1][q], ids[-1][q2], cf))
        faces.append((ids[0][q2], ids[0][q], bid[q], bid[q2]))
        faces.append((bid[q2], bid[q], cb))
    tilt, flare = math.radians(14), math.radians(15)
    x_att = None
    lo, hi = 0.03, 0.12
    for _ in range(40):
        mid = (lo + hi) / 2
        if field(np.array([[mid, 0.022, 1.703]]))[0] < 0:
            lo = mid
        else:
            hi = mid
    x_att = (lo + hi) / 2
    out = []
    for (x, y, z) in verts:
        y2 = y * math.cos(tilt) + z * math.sin(tilt)
        z2 = -y * math.sin(tilt) + z * math.cos(tilt)
        x3 = x * math.cos(flare) + y2 * math.sin(flare)
        y3 = -x * math.sin(flare) + y2 * math.cos(flare)
        out.append((sg * (x3 + x_att + 0.0035), y3 + 0.024, z2 + 1.704))
    obj = io.mesh_object("shadow_ear_%s" % ("L" if sg > 0 else "R"), out, faces, "HEAD")
    fix_normals(obj)
    io.set_preview_color(obj, SKIN)
    return obj


# ------------------------------------------------------------------ main

def tris(obj):
    return sum(len(p.vertices) - 2 for p in obj.data.polygons)


def check_mesh(obj):
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    nm = sum(1 for e in bm.edges if not e.is_manifold)
    bnd = sum(1 for e in bm.edges if e.is_boundary)
    small = sum(1 for f in bm.faces if f.calc_area() < 1e-8)
    bm.free()
    return nm, bnd, small


def main():
    global _BROW_CAPS
    io.check_opened_latest(CID)
    for name in ("shadow_head", "shadow_eye_L", "shadow_eye_R", "shadow_ear_L", "shadow_ear_R",
                 "shadow_lash_L", "shadow_lash_R"):
        io.remove_object(name)
    _BROW_CAPS = build_brow_caps()
    head, ef = build_head()
    made = [head]
    for sg in (1.0, -1.0):
        made += [build_eye(ef, sg), build_lash(ef, sg), build_ear(sg)]
    total = 0
    for o in made:
        t = tris(o)
        total += t
        print("COUNT %-16s tris %5d  nonmanifold/boundary/tiny %s" % (o.name, t, check_mesh(o)))
    print("COUNT face total %d" % total)
    io.save_next(CID, __file__, "clean low-poly face: eye and mouth loops, lens eyes, lashes, ears")


if __name__ == "__main__":
    main()
