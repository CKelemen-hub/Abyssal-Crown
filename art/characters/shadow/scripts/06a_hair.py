"""Shadow Stage 2, step 06a: hair silhouette block (shadow_hair, shadow_hair_forelock).

Run on the latest version (needs shadow_head):
  blender --background art/characters/shadow/blender/shadow_v###.blend \
      --python art/characters/shadow/scripts/06a_hair.py
Replaces the hair objects and saves the next version.

Design (shadow.md section 7, DEC-0004 "Hollow Crown"):
- a crown of 7 long blade-like spikes swept up and back; tips at about 1.95 m
  (highest 1.97); the top-down camera sees a dark crown
- short sides that show the ear tips; no curtain of bangs between the eyes
- one long forelock from a left parting, sweeping across the forehead to his
  right and ending at the right cheekbone, beside the crimson eye, not over it
  (the ash-violet streak is painted in Stage 4)

Built as simple shapes for the silhouette review: a scalp cap fitted to the
head above a designed hairline (ray-cast onto shadow_head, pushed out), the
spikes and a few short filler locks as tapered blades along curved paths, and
the forelock as a tapered ribbon that keeps a small gap above the skin. Stage 3
replaces this with 25 to 35 layered locks.
"""

import bpy
import bmesh
import math
import sys
import pathlib

from mathutils import Vector
from mathutils.bvhtree import BVHTree

HERE = pathlib.Path(__file__).resolve()
ROOT = HERE.parents[4]
sys.path.insert(0, str(ROOT / "art" / "scripts"))
import blend_io as io  # noqa: E402

CID = "shadow"
HEAD_C = Vector((0.0, 0.015, 1.745))
HAIR_COLOR = (0.30, 0.31, 0.35, 1.0)

# Hairline height on the head, by azimuth (0 = front, 90 = his left side, 180 = back)
HAIRLINE = [(0, 1.809), (20, 1.803), (38, 1.785), (52, 1.762), (62, 1.735), (70, 1.716),
            (78, 1.722), (88, 1.752), (100, 1.752), (115, 1.722), (135, 1.690),
            (160, 1.670), (180, 1.664)]

# Locks: four control points (cubic curve from the root, along the scalp, then
# lifting off to the tip), root width, root thickness. +X is his left.
SPIKES = [
    # the crown: 7 long blade-like locks (front L, front R, top, side L, side R, back L, back R)
    ((0.022, -0.062, 1.812), (0.032, -0.062, 1.866), (0.046, -0.036, 1.926), (0.070, 0.010, 1.952), 0.084, 0.036),
    ((-0.026, -0.060, 1.812), (-0.038, -0.059, 1.862), (-0.053, -0.031, 1.918), (-0.086, 0.015, 1.940), 0.084, 0.036),
    ((0.000, -0.034, 1.855), (0.000, -0.010, 1.905), (0.003, 0.032, 1.950), (0.006, 0.088, 1.968), 0.090, 0.038),
    ((0.060, -0.022, 1.800), (0.086, -0.012, 1.845), (0.115, 0.020, 1.878), (0.160, 0.074, 1.886), 0.080, 0.034),
    ((-0.060, -0.018, 1.800), (-0.087, -0.008, 1.842), (-0.118, 0.025, 1.873), (-0.164, 0.080, 1.878), 0.080, 0.034),
    ((0.038, 0.056, 1.846), (0.058, 0.098, 1.874), (0.082, 0.146, 1.884), (0.104, 0.204, 1.872), 0.084, 0.036),
    ((-0.038, 0.058, 1.844), (-0.059, 0.100, 1.871), (-0.085, 0.148, 1.879), (-0.109, 0.206, 1.864), 0.084, 0.036),
]
FILLERS = [
    ((0.000, 0.070, 1.852), (0.000, 0.128, 1.836), (0.000, 0.156, 1.778), (0.000, 0.180, 1.722), 0.088, 0.034),  # back, flowing down
    ((0.046, 0.080, 1.832), (0.072, 0.124, 1.804), (0.088, 0.146, 1.752), (0.102, 0.166, 1.702), 0.076, 0.030),  # back mid L
    ((-0.046, 0.080, 1.832), (-0.072, 0.124, 1.804), (-0.088, 0.146, 1.752), (-0.104, 0.165, 1.700), 0.076, 0.030),
    ((0.064, 0.044, 1.820), (0.092, 0.080, 1.835), (0.118, 0.115, 1.842), (0.148, 0.148, 1.838), 0.072, 0.030),  # upper back L
    ((-0.064, 0.046, 1.818), (-0.093, 0.082, 1.832), (-0.120, 0.117, 1.838), (-0.151, 0.150, 1.832), 0.072, 0.030),
    ((0.050, 0.098, 1.775), (0.068, 0.135, 1.760), (0.088, 0.160, 1.738), (0.104, 0.182, 1.715), 0.064, 0.026),  # back low L
    ((-0.050, 0.098, 1.775), (-0.068, 0.135, 1.760), (-0.088, 0.160, 1.738), (-0.106, 0.182, 1.713), 0.064, 0.026),
    ((0.000, 0.110, 1.752), (0.000, 0.136, 1.722), (0.000, 0.150, 1.694), (0.002, 0.154, 1.666), 0.060, 0.024),  # nape C
    ((0.046, 0.104, 1.742), (0.056, 0.126, 1.715), (0.064, 0.136, 1.690), (0.071, 0.140, 1.668), 0.048, 0.020),  # nape L
    ((-0.046, 0.104, 1.742), (-0.056, 0.126, 1.715), (-0.064, 0.136, 1.690), (-0.073, 0.139, 1.668), 0.048, 0.020),
    ((0.070, 0.060, 1.780), (0.093, 0.078, 1.760), (0.106, 0.096, 1.735), (0.112, 0.114, 1.708), 0.052, 0.020),  # behind ear L
    ((-0.070, 0.060, 1.780), (-0.093, 0.078, 1.760), (-0.106, 0.096, 1.735), (-0.112, 0.114, 1.708), 0.052, 0.020),
    ((0.050, -0.050, 1.800), (0.072, -0.050, 1.830), (0.100, -0.030, 1.856), (0.130, 0.004, 1.866), 0.056, 0.022),  # temple L
    ((-0.052, -0.048, 1.800), (-0.074, -0.048, 1.828), (-0.103, -0.028, 1.853), (-0.134, 0.007, 1.860), 0.056, 0.022),
]

# Forelock: (x, z) targets on the face, gap above the skin, width; from the
# left parting to the right cheekbone
FORELOCK = [
    ((0.040, 1.822), 0.016, 0.030),
    ((0.024, 1.808), 0.011, 0.031),
    ((0.000, 1.792), 0.009, 0.030),
    ((-0.024, 1.775), 0.008, 0.028),
    ((-0.044, 1.758), 0.007, 0.025),
    ((-0.056, 1.738), 0.006, 0.021),
    ((-0.061, 1.719), 0.005, 0.015),
    ((-0.061, 1.702), 0.004, 0.008),
]


def interp_table(tab, x):
    x = x % 360
    if x > 180:
        x = 360 - x  # symmetric
    for (a0, v0), (a1, v1) in zip(tab[:-1], tab[1:]):
        if a0 <= x <= a1:
            t = (x - a0) / (a1 - a0)
            t = t * t * (3 - 2 * t)
            return v0 + (v1 - v0) * t
    return tab[-1][1]


def head_bvh():
    head = bpy.data.objects["shadow_head"]
    dg = bpy.context.evaluated_depsgraph_get()
    return BVHTree.FromObject(head, dg)


def surface_along(bvh, origin, direction):
    """First hit from outside, casting back towards the origin."""
    d = direction.normalized()
    start = origin + d * 0.5
    hit, nrm, _, _ = bvh.ray_cast(start, -d)
    return hit, nrm


def build_cap(bvh):
    nphi, nt = 36, 9
    verts, faces = [], []
    rings = []
    tuck = []
    for j in range(nt):
        t = j / nt
        ring = []
        for i in range(nphi):
            phi = 360.0 * i / nphi
            pr = math.radians(phi)
            hz = interp_table(HAIRLINE, phi)
            # hairline point: horizontal ray at height hz
            o = Vector((0.0, HEAD_C.y, hz))
            hdir = Vector((math.sin(pr), -math.cos(pr), 0.0))
            hp, _ = surface_along(bvh, o, hdir)
            rel = hp - HEAD_C
            e0 = math.asin(max(-1, min(1, rel.z / rel.length)))
            e = e0 + (math.radians(84) - e0) * (t ** 0.85)
            d = Vector((math.cos(e) * math.sin(pr), -math.cos(e) * math.cos(pr), math.sin(e)))
            p, n = surface_along(bvh, HEAD_C, d)
            # thickness: thin at the hairline, fuller on top and at the back
            back = 0.5 - 0.5 * math.cos(pr)          # 0 front .. 1 back
            thick = 0.005 + (0.019 + 0.008 * back) * min(t / 0.35, 1.0) ** 0.8
            ring.append(len(verts))
            verts.append(p + d * thick)
            if j == 0:
                tuck.append(p - d * 0.004)   # hidden inside the head: closes the rim
        rings.append(ring)
    top = len(verts)
    tp, _ = surface_along(bvh, HEAD_C, Vector((0, 0.05, 1)))
    verts.append(tp + Vector((0, 0, 0.024)))
    t0 = list(range(len(verts), len(verts) + nphi))
    verts.extend(tuck)
    rings.insert(0, t0)
    for j in range(nt):
        for i in range(nphi):
            a, b = rings[j][i], rings[j][(i + 1) % nphi]
            c, d_ = rings[j + 1][(i + 1) % nphi], rings[j + 1][i]
            faces.append((a, b, c, d_))
    for i in range(nphi):
        faces.append((rings[-1][i], rings[-1][(i + 1) % nphi], top))
    return verts, faces


def blade(verts, faces, p0, p1, p2, p3, width, thick, nseg=11, nring=8):
    p0, p1, p2, p3 = Vector(p0), Vector(p1), Vector(p2), Vector(p3)
    rings = []
    for k in range(nseg):
        s = k / nseg
        u = 1 - s
        p = u ** 3 * p0 + 3 * u * u * s * p1 + 3 * u * s * s * p2 + s ** 3 * p3
        tan = (3 * u * u * (p1 - p0) + 6 * u * s * (p2 - p1) + 3 * s * s * (p3 - p2)).normalized()
        radial = (p - HEAD_C)
        radial = (radial - tan * radial.dot(tan)).normalized()
        wide = tan.cross(radial).normalized()
        taper = (1 - s) ** 0.75 * (1.0 + 0.15 * math.sin(math.pi * min(s * 2.0, 1.0)))
        w, h = width / 2 * taper, thick / 2 * max((1 - s) ** 0.5, 0.12)
        ring = []
        for q in range(nring):
            a = 2 * math.pi * q / nring
            ca, sa = math.cos(a), math.sin(a)
            # lens: sharp along the wide axis
            pw = math.copysign(abs(ca) ** 0.8, ca)
            ph = math.copysign(abs(sa) ** 1.3, sa)
            ring.append(len(verts))
            verts.append(p + wide * (w * pw) + radial * (h * ph))
        rings.append(ring)
    tip = len(verts)
    verts.append(p3)
    for r0, r1 in zip(rings[:-1], rings[1:]):
        for q in range(nring):
            faces.append((r0[q], r0[(q + 1) % nring], r1[(q + 1) % nring], r1[q]))
    for q in range(nring):
        faces.append((rings[-1][q], rings[-1][(q + 1) % nring], tip))
    r = rings[0]
    for i in range(nring // 2 - 1):
        faces.append((r[i], r[i + 1], r[nring - 2 - i], r[nring - 1 - i])[::-1])


def build_forelock(bvh):
    pts, nrms, widths = [], [], []
    for (x, z), gap, w in FORELOCK:
        o = Vector((x, -0.4, z))
        hit, nrm, _, _ = bvh.ray_cast(o, Vector((0, 1, 0)))
        if hit is None:
            hit, nrm = Vector((x, -0.08, z)), Vector((0, -1, 0))
        pts.append(hit + nrm * gap)
        nrms.append(nrm)
        widths.append(w)
    verts, faces = [], []
    rings = []
    n = len(pts)
    nring = 8
    for k in range(n):
        if k == 0:
            tan = (pts[1] - pts[0]).normalized()
        elif k == n - 1:
            tan = (pts[-1] - pts[-2]).normalized()
        else:
            tan = (pts[k + 1] - pts[k - 1]).normalized()
        nr = (nrms[k] - tan * nrms[k].dot(tan)).normalized()
        wide = tan.cross(nr).normalized()
        w = widths[k] / 2
        h = 0.0042 * (1 - 0.6 * k / (n - 1))
        ring = []
        for q in range(nring):
            a = 2 * math.pi * q / nring
            ca, sa = math.cos(a), math.sin(a)
            pw = math.copysign(abs(ca) ** 0.8, ca)
            ph = math.copysign(abs(sa) ** 1.3, sa)
            ring.append(len(verts))
            # a slight curl: the edges lift away from the skin
            lift = 0.0025 * abs(ca)
            verts.append(pts[k] + wide * (w * pw) + nr * (h * ph + lift))
        rings.append(ring)
    # pointed tip, continuing a little past the last point
    tip = len(verts)
    verts.append(pts[-1] + (pts[-1] - pts[-2]).normalized() * 0.012)
    for r0, r1 in zip(rings[:-1], rings[1:]):
        for q in range(nring):
            faces.append((r0[q], r0[(q + 1) % nring], r1[(q + 1) % nring], r1[q]))
    for q in range(nring):
        faces.append((rings[-1][q], rings[-1][(q + 1) % nring], tip))
    r = rings[0]
    for i in range(nring // 2 - 1):
        faces.append((r[i], r[i + 1], r[nring - 2 - i], r[nring - 1 - i])[::-1])
    return verts, faces


def finish(obj, subsurf=1):
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(obj.data)
    bm.free()
    if subsurf:
        io.add_subsurf(obj, subsurf)
    io.set_preview_color(obj, HAIR_COLOR)


def main():
    io.check_opened_latest(CID)
    bvh = head_bvh()
    cv, cf = build_cap(bvh)
    v, f = list(cv), list(cf)
    for spec in SPIKES + FILLERS:
        blade(v, f, *spec)
    hair = io.mesh_object("shadow_hair", v, f, "HEAD")
    finish(hair)
    fv, ff = build_forelock(bvh)
    fl = io.mesh_object("shadow_hair_forelock", fv, ff, "HEAD")
    finish(fl)
    print("hair verts", len(hair.data.vertices), "forelock verts", len(fl.data.vertices))
    io.save_next(CID, __file__, "hair block: scalp cap, 7-spike crown, fillers, forelock")


if __name__ == "__main__":
    main()
