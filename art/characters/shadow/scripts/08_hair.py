"""Shadow Stage 3a, step 08: layered hair locks (shadow_hair, shadow_hair_forelock).

Run on the latest version (needs the step 07 shadow_head):
  blender --background art/characters/shadow/blender/shadow_v###.blend \
      --python art/characters/shadow/scripts/08_hair.py
Replaces both hair objects and saves the next version.

Design (shadow.md section 7, DEC-0004 "Hollow Crown"):
- a crown of 7 long blade-like spikes swept up and back (tips 1.93 to 1.97 m),
  rooted on top of the head behind the front layers, with 5 shorter fillers
  between them so the crown reads as one dark mass with points;
- layered back and nape locks pointing down and back with flicked tips;
- short sides: locks over the temples, above and behind the ears, ending
  around the top of the ear so the ears show below them;
- no bangs between the eyes: on his left, one lock falls beside the left eye
  and one sweeps up and back from the parting; on his right one short lock
  sits under the forelock;
- the forelock, its own object (the ash-violet streak is painted on it in
  Stage 4): from a left parting across the forehead to his right, just
  outside the crimson eye's outer corner, ending on the right cheekbone.

Construction
- A thin scalp cap above a designed hairline (fitted to shadow_head) fills
  everything under the locks, so no skin shows between them.
- Each lock is a blade along a cubic curve: flat lens or crescent section
  (6 points), widest about a third of the way, tapering to a sharp tip. A
  clearance pass pushes every ring outside the cap, so roots lie flat on the
  scalp and tuck in; the first ring is buried in the cap (no visible root
  end). No subdivision: what you see is what is exported.
"""

import bpy
import bmesh
import math
import sys
import pathlib

from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

HERE = pathlib.Path(__file__).resolve()
ROOT = HERE.parents[4]
sys.path.insert(0, str(ROOT / "art" / "scripts"))
import blend_io as io  # noqa: E402

CID = "shadow"
HEAD_C = Vector((0.0, 0.015, 1.745))
UP_C = Vector((0.0, 0.020, 1.760))      # centre used for each lock's "outward" direction
HAIR_COLOR = (0.30, 0.31, 0.35, 1.0)
CAP_T = 0.0070                          # scalp cap thickness above the hairline band

# Hairline height by azimuth (0 = front, 90 = his left, 180 = back); symmetric
HAIRLINE = [(0, 1.800), (20, 1.795), (38, 1.779), (52, 1.760), (62, 1.742), (72, 1.732),
            (84, 1.748), (100, 1.750), (115, 1.724), (135, 1.697), (160, 1.676), (180, 1.668)]

# Locks: control points (root, two handles, tip), root width, root thickness,
# curl (section underside: -0.5 lens, +0.3 crescent), twist (deg, root -> tip), rings
L = dict
CROWN = [  # 7 long blade-like spikes, swept up and back
    L(p=[(0.022, -0.040, 1.846), (0.036, -0.022, 1.874), (0.056, 0.004, 1.926), (0.080, 0.045, 1.955)], w=0.080, h=0.028),
    L(p=[(-0.024, -0.038, 1.845), (-0.040, -0.019, 1.871), (-0.063, 0.010, 1.921), (-0.092, 0.052, 1.945)], w=0.080, h=0.028),
    L(p=[(0.000, -0.015, 1.856), (0.002, 0.012, 1.890), (0.004, 0.055, 1.948), (0.006, 0.110, 1.970)], w=0.086, h=0.030),
    L(p=[(0.052, -0.025, 1.828), (0.080, -0.010, 1.856), (0.116, 0.024, 1.889), (0.168, 0.075, 1.905)], w=0.076, h=0.026),
    L(p=[(-0.052, -0.022, 1.828), (-0.082, -0.006, 1.854), (-0.119, 0.029, 1.885), (-0.172, 0.082, 1.898)], w=0.076, h=0.026),
    L(p=[(0.030, 0.050, 1.850), (0.056, 0.090, 1.876), (0.086, 0.146, 1.898), (0.112, 0.215, 1.900)], w=0.080, h=0.028),
    L(p=[(-0.030, 0.052, 1.849), (-0.057, 0.092, 1.873), (-0.089, 0.149, 1.894), (-0.118, 0.220, 1.892)], w=0.080, h=0.028),
]
FILLERS = [  # shorter spikes between the crown spikes
    L(p=[(0.045, -0.050, 1.825), (0.066, -0.040, 1.852), (0.096, -0.013, 1.893), (0.128, 0.020, 1.918)], w=0.066, h=0.024),
    L(p=[(-0.045, -0.048, 1.825), (-0.067, -0.038, 1.850), (-0.099, -0.010, 1.888), (-0.135, 0.028, 1.912)], w=0.066, h=0.024),
    L(p=[(0.055, 0.025, 1.840), (0.086, 0.056, 1.858), (0.121, 0.101, 1.879), (0.160, 0.150, 1.882)], w=0.070, h=0.024),
    L(p=[(-0.055, 0.027, 1.838), (-0.087, 0.058, 1.855), (-0.123, 0.103, 1.875), (-0.163, 0.155, 1.876)], w=0.070, h=0.024),
    L(p=[(0.002, 0.060, 1.852), (0.003, 0.101, 1.878), (0.004, 0.151, 1.904), (0.004, 0.215, 1.925)], w=0.076, h=0.026),
]
BACK = [  # upper back, mid back, nape: down and back with flicked tips
    L(p=[(0.040, 0.085, 1.830), (0.065, 0.130, 1.835), (0.090, 0.170, 1.820), (0.110, 0.205, 1.790)], w=0.070, h=0.024),
    L(p=[(-0.040, 0.085, 1.830), (-0.065, 0.130, 1.835), (-0.090, 0.170, 1.820), (-0.112, 0.204, 1.788)], w=0.070, h=0.024),
    L(p=[(0.000, 0.095, 1.835), (0.000, 0.140, 1.838), (0.002, 0.180, 1.822), (0.004, 0.215, 1.795)], w=0.076, h=0.026),
    L(p=[(0.050, 0.110, 1.790), (0.068, 0.140, 1.775), (0.088, 0.160, 1.748), (0.108, 0.180, 1.715)], w=0.066, h=0.022),
    L(p=[(-0.050, 0.110, 1.790), (-0.068, 0.140, 1.775), (-0.088, 0.160, 1.748), (-0.110, 0.179, 1.713)], w=0.066, h=0.022),
    L(p=[(0.000, 0.120, 1.795), (0.000, 0.150, 1.780), (0.002, 0.168, 1.750), (0.004, 0.185, 1.718)], w=0.070, h=0.022),
    L(p=[(0.045, 0.110, 1.745), (0.055, 0.130, 1.722), (0.064, 0.140, 1.697), (0.075, 0.150, 1.668)], w=0.052, h=0.018),
    L(p=[(-0.045, 0.110, 1.745), (-0.055, 0.130, 1.722), (-0.064, 0.140, 1.697), (-0.077, 0.149, 1.667)], w=0.052, h=0.018),
    L(p=[(0.000, 0.118, 1.750), (0.000, 0.138, 1.725), (0.001, 0.148, 1.695), (0.002, 0.158, 1.664)], w=0.056, h=0.018),
]
SIDES = []
for _s in (1, -1):
    SIDES += [  # temple, above the ear, behind the ear
        L(p=[(_s * 0.066, -0.045, 1.800), (_s * 0.080, -0.035, 1.780), (_s * 0.089, -0.015, 1.750), (_s * 0.094, 0.005, 1.722)], w=0.046, h=0.016, curl=0.1),
        L(p=[(_s * 0.072, 0.000, 1.812), (_s * 0.088, 0.020, 1.790), (_s * 0.098, 0.045, 1.762), (_s * 0.106, 0.070, 1.735)], w=0.056, h=0.018),
        L(p=[(_s * 0.068, 0.055, 1.805), (_s * 0.085, 0.080, 1.780), (_s * 0.095, 0.100, 1.745), (_s * 0.102, 0.118, 1.705)], w=0.056, h=0.018),
    ]
FRONT = [
    # his left of the parting: one falls beside the left eye, one sweeps up and back
    L(p=[(0.040, -0.072, 1.806), (0.060, -0.075, 1.790), (0.076, -0.068, 1.765), (0.086, -0.056, 1.738)], w=0.040, h=0.014, curl=0.2),
    L(p=[(0.048, -0.068, 1.812), (0.072, -0.066, 1.838), (0.098, -0.045, 1.865), (0.122, -0.010, 1.880)], w=0.050, h=0.020),
    # his right, under the forelock
    L(p=[(-0.040, -0.070, 1.808), (-0.062, -0.070, 1.790), (-0.078, -0.060, 1.762), (-0.088, -0.046, 1.735)], w=0.040, h=0.014, curl=0.2),
]
GROUPS = [("crown", CROWN), ("filler", FILLERS), ("back", BACK), ("side", SIDES), ("front", FRONT)]

# Forelock: (azimuth deg, z, gap above the skin, width), from the left parting
# across the forehead to his right; azimuth is measured round the head axis.
FORELOCK = [
    (24, 1.816, 0.0100, 0.030),
    (12, 1.806, 0.0090, 0.033),
    (0, 1.794, 0.0080, 0.033),
    (-14, 1.781, 0.0070, 0.031),
    (-28, 1.767, 0.0065, 0.028),
    (-40, 1.752, 0.0060, 0.024),
    (-50, 1.735, 0.0055, 0.019),
    (-56, 1.718, 0.0050, 0.014),
    (-58, 1.702, 0.0045, 0.008),
]


# ------------------------------------------------------------------ helpers

class Head:
    def __init__(self):
        head = bpy.data.objects["shadow_head"]
        dg = bpy.context.evaluated_depsgraph_get()
        self.bvh = BVHTree.FromObject(head, dg)

    def nearest(self, p):
        q, n, _, d = self.bvh.find_nearest(p)
        sd = d if (p - q).dot(n) >= 0 else -d
        return q, n, sd

    def ray_in(self, origin, direction):
        d = direction.normalized()
        hit, n, _, _ = self.bvh.ray_cast(origin + d * 0.4, -d)
        return hit, n


def interp_table(tab, x):
    x = x % 360
    if x > 180:
        x = 360 - x
    for (a0, v0), (a1, v1) in zip(tab[:-1], tab[1:]):
        if a0 <= x <= a1:
            t = (x - a0) / (a1 - a0)
            t = t * t * (3 - 2 * t)
            return v0 + (v1 - v0) * t
    return tab[-1][1]


def cubic(p, s):
    u = 1 - s
    return u ** 3 * p[0] + 3 * u * u * s * p[1] + 3 * u * s * s * p[2] + s ** 3 * p[3]


# ------------------------------------------------------------------ scalp cap

def build_cap(head):
    nphi, nt = 32, 6
    verts, faces, rings = [], [], []
    tuck = []
    for j in range(nt):
        t = j / nt
        ring = []
        for i in range(nphi):
            phi = 360.0 * i / nphi
            pr = math.radians(phi)
            hz = interp_table(HAIRLINE, phi)
            hp, _ = head.ray_in(Vector((0.0, HEAD_C.y, hz)), Vector((math.sin(pr), -math.cos(pr), 0.0)))
            rel = hp - HEAD_C
            e0 = math.asin(max(-1.0, min(1.0, rel.z / rel.length)))
            e = e0 + (math.radians(86) - e0) * (t ** 0.9)
            d = Vector((math.cos(e) * math.sin(pr), -math.cos(e) * math.cos(pr), math.sin(e)))
            p, n = head.ray_in(HEAD_C, d)
            thick = 0.0025 + (CAP_T - 0.0025) * min(t / 0.25, 1.0)
            ring.append(len(verts))
            verts.append(p + n * thick)
            if j == 0:
                tuck.append(p - n * 0.003)
        rings.append(ring)
    tp, tn = head.ray_in(HEAD_C, Vector((0, 0.05, 1)))
    top = len(verts)
    verts.append(tp + tn * CAP_T)
    t0 = list(range(len(verts), len(verts) + nphi))
    verts.extend(tuck)
    rings.insert(0, t0)
    for j in range(len(rings) - 1):
        for i in range(nphi):
            i2 = (i + 1) % nphi
            faces.append((rings[j][i], rings[j][i2], rings[j + 1][i2], rings[j + 1][i]))
    for i in range(nphi):
        faces.append((rings[-1][i], rings[-1][(i + 1) % nphi], top))
    return verts, faces


# ------------------------------------------------------------------ locks

def section(w, h, curl):
    """6-point blade section in (wide, up) coordinates, ordered round the loop."""
    return [(w, 0.0), (0.42 * w, h), (-0.42 * w, h), (-w, 0.0), (-0.42 * w, curl * h), (0.42 * w, curl * h)]


def clear_path(head, pts, hs, curl):
    """Push rings outside the cap so the lock's underside just sinks into it."""
    out = [p.copy() for p in pts]
    for it in range(3):
        for k, p in enumerate(out):
            q, n, d = head.nearest(p)
            need = 0.003 if k == 0 else 0.75 * CAP_T - curl * hs[k] * 0.9
            if k == 0:
                out[k] = q + n * need
            elif d < need:
                out[k] = p + n * (need - d)
        if it < 2:
            sm = [out[0]] + [out[k] * 0.5 + (out[k - 1] + out[k + 1]) * 0.25
                             for k in range(1, len(out) - 1)] + [out[-1]]
            out = sm
    return out


def build_lock(head, verts, faces, spec):
    ctrl = [Vector(p) for p in spec["p"]]
    n = spec.get("n", 10)
    w0, h0 = spec["w"], spec["h"]
    curl = spec.get("curl", -0.45)
    twist = math.radians(spec.get("twist", 0.0))
    ss = [k / n for k in range(n)]
    ws = [w0 / 2 * (1 - s) ** 0.85 * (1 + 0.30 * math.sin(math.pi * s)) for s in ss]
    hs = [h0 / 2 * max((1 - s) ** 0.7, 0.14) for s in ss]
    pts = [cubic(ctrl, s) for s in ss] + [ctrl[3]]
    pts = clear_path(head, pts, hs + [0.0], curl)
    rings = []
    for k in range(n):
        tan = (pts[k + 1] - pts[k - 1] if k > 0 else pts[1] - pts[0]).normalized()
        up = pts[k] - UP_C
        up = (up - tan * up.dot(tan)).normalized()
        wide = tan.cross(up).normalized()
        if twist:
            rot = Matrix.Rotation(twist * ss[k], 3, tan)
            wide, up = rot @ wide, rot @ up
        ring = []
        for (a, b) in section(ws[k], hs[k] * 2, curl):
            ring.append(len(verts))
            verts.append(pts[k] + wide * a + up * b)
        rings.append(ring)
    tip = len(verts)
    verts.append(pts[-1])
    for r0, r1 in zip(rings[:-1], rings[1:]):
        for q in range(6):
            faces.append((r0[q], r0[(q + 1) % 6], r1[(q + 1) % 6], r1[q]))
    for q in range(6):
        faces.append((rings[-1][q], rings[-1][(q + 1) % 6], tip))
    r = rings[0]
    faces.append((r[3], r[2], r[1], r[0]))
    faces.append((r[0], r[5], r[4], r[3]))


def build_forelock(head):
    pts, nrms, widths = [], [], []
    for az, z, gap, w in FORELOCK:
        a = math.radians(az)
        hit, nrm = head.ray_in(Vector((0.0, HEAD_C.y, z)), Vector((math.sin(a), -math.cos(a), 0.0)))
        pts.append(hit + nrm * gap)
        nrms.append(nrm)
        widths.append(w)
    # resample along a smooth curve through the points (Catmull-Rom), 2 per span
    dense, dn, dw = [], [], []
    m = len(pts)
    for i in range(m - 1):
        p0 = pts[max(i - 1, 0)]
        p1, p2 = pts[i], pts[i + 1]
        p3 = pts[min(i + 2, m - 1)]
        for t in ((0.0, 0.5) if i < m - 2 else (0.0, 0.5, 1.0)):
            t2, t3 = t * t, t * t * t
            p = 0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2
                       + (-p0 + 3 * p1 - 3 * p2 + p3) * t3)
            dense.append(p)
            dn.append((nrms[i] * (1 - t) + nrms[i + 1] * t).normalized())
            dw.append(widths[i] * (1 - t) + widths[i + 1] * t)
    verts, faces, rings = [], [], []
    k_n = len(dense)
    for k in range(k_n):
        tan = (dense[min(k + 1, k_n - 1)] - dense[max(k - 1, 0)]).normalized()
        up = (dn[k] - tan * dn[k].dot(tan)).normalized()
        wide = tan.cross(up).normalized()
        h = 0.0048 * (1 - 0.55 * k / (k_n - 1))
        ring = []
        for (a, b) in section(dw[k] / 2, h, 0.25):
            ring.append(len(verts))
            lift = 0.0018 * (abs(a) / max(dw[k] / 2, 1e-6)) ** 2   # edges curl off the skin
            verts.append(dense[k] + wide * a + up * (b + lift))
        rings.append(ring)
    tip = len(verts)
    verts.append(dense[-1] + (dense[-1] - dense[-2]).normalized() * 0.012)
    for r0, r1 in zip(rings[:-1], rings[1:]):
        for q in range(6):
            faces.append((r0[q], r0[(q + 1) % 6], r1[(q + 1) % 6], r1[q]))
    for q in range(6):
        faces.append((rings[-1][q], rings[-1][(q + 1) % 6], tip))
    r = rings[0]
    faces.append((r[3], r[2], r[1], r[0]))
    faces.append((r[0], r[5], r[4], r[3]))
    return verts, faces


# ------------------------------------------------------------------ main

def finish(obj):
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.update()
    io.set_preview_color(obj, HAIR_COLOR)


def tris(obj):
    return sum(len(p.vertices) - 2 for p in obj.data.polygons)


def main():
    io.check_opened_latest(CID)
    io.remove_object("shadow_hair")
    io.remove_object("shadow_hair_forelock")
    head = Head()
    v, f = build_cap(head)
    print("COUNT cap tris %d" % sum(len(x) - 2 for x in f))
    nlocks = 0
    for name, group in GROUPS:
        f0 = len(f)
        for spec in group:
            build_lock(head, v, f, spec)
            nlocks += 1
        print("COUNT %-7s locks %2d tris %d" % (name, len(group), sum(len(x) - 2 for x in f[f0:])))
    hair = io.mesh_object("shadow_hair", v, f, "HEAD")
    finish(hair)
    fv, ff = build_forelock(head)
    fl = io.mesh_object("shadow_hair_forelock", fv, ff, "HEAD")
    finish(fl)
    print("COUNT locks %d (+ forelock)  hair tris %d  forelock tris %d  total %d" % (
        nlocks, tris(hair), tris(fl), tris(hair) + tris(fl)))
    io.save_next(CID, __file__, "hair: scalp cap, 30 layered locks (7-spike crown), forelock")


if __name__ == "__main__":
    main()
