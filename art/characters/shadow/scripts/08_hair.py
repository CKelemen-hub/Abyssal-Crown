"""Shadow Stage 3a, step 08: layered hair locks (shadow_hair, shadow_hair_forelock).

Run on the latest version (needs the step 07 shadow_head):
  blender --background art/characters/shadow/blender/shadow_v###.blend \
      --python art/characters/shadow/scripts/08_hair.py
Replaces both hair objects and saves the next version.

Design: the Stitch model picture (DEC-0005;
reference/stitch_shadow_storm_dungeon_crawler_shadow_ingame_model.jpg), the
same hair as concept_stitch.png (shadow-tech.md section 1.1, part 1):
- a big black spiky mass: 9 large spikes fanning up and out from the crown and
  swept back (front-view tip positions measured on the picture, tallest at
  1.978 m), 3 shorter fillers between them;
- smaller spikes pointing out over the ears, side locks down to the jaw in
  front of, over and behind the ears (the ears are hidden, as in the picture);
- a curtain of pointed bangs over the forehead down to the brows;
- one long lock falling between the eyes to just below the nose bridge,
  rooted on his left and ending at the centre: shadow_hair_forelock, its own
  object so it can get a small bone chain in Stage 5;
- the back is not shown in the picture: layered locks pointing down and back
  with flicked tips, in the same spiky language.

Construction
- A thin scalp cap above a designed hairline (fitted to shadow_head) fills
  everything under the locks, so no skin shows between them.
- Each lock is a blade along a cubic curve: flat lens or crescent section
  (6 points), widest about a third of the way, tapering to a sharp tip. A
  clearance pass pushes every ring outside the cap (and off the face for the
  bangs), so roots lie flat on the scalp and tuck in; the first ring is buried
  in the cap (no visible root end). No subdivision: what you see is exported.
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

# Locks: p = control points (root, two handles, tip), w = root width,
# h = root thickness, curl = section underside (-0.45 lens .. +0.3 crescent),
# twist (deg, root -> tip), n = rings, lift = extra clearance near the root
# (layers a lock over the roots under it). +X is his left, -Y his front.
L = dict
CROWN = [  # 9 large spikes fanning up and out, swept back
    L(p=[(-0.050, -0.020, 1.838), (-0.085, -0.008, 1.858), (-0.130, 0.018, 1.875), (-0.188, 0.048, 1.885)], w=0.078, h=0.026),  # his right, low and out
    L(p=[(-0.036, -0.032, 1.848), (-0.060, -0.020, 1.880), (-0.098, 0.008, 1.920), (-0.148, 0.042, 1.952)], w=0.080, h=0.027),  # his right, up and out
    L(p=[(-0.012, -0.030, 1.856), (-0.020, -0.012, 1.900), (-0.036, 0.020, 1.950), (-0.058, 0.062, 1.978)], w=0.085, h=0.029),  # tallest, right of centre
    L(p=[(0.014, -0.012, 1.860), (0.018, 0.012, 1.900), (0.024, 0.048, 1.946), (0.032, 0.094, 1.968)], w=0.084, h=0.029),       # top, left of centre
    L(p=[(0.036, -0.026, 1.850), (0.056, -0.012, 1.880), (0.080, 0.018, 1.918), (0.108, 0.058, 1.945)], w=0.080, h=0.027),      # his left, up and out
    L(p=[(0.056, -0.004, 1.834), (0.085, 0.010, 1.852), (0.120, 0.035, 1.852), (0.158, 0.068, 1.840)], w=0.074, h=0.025),             # his left, out
    L(p=[(-0.042, 0.045, 1.850), (-0.070, 0.085, 1.872), (-0.102, 0.128, 1.890), (-0.140, 0.172, 1.902)], w=0.080, h=0.027),          # back right
    L(p=[(0.042, 0.048, 1.850), (0.068, 0.088, 1.870), (0.098, 0.132, 1.886), (0.134, 0.178, 1.898)], w=0.080, h=0.027),              # back left
    L(p=[(0.000, 0.055, 1.856), (0.002, 0.098, 1.880), (0.004, 0.146, 1.910), (0.006, 0.202, 1.940)], w=0.082, h=0.028),              # back centre
]
FILLERS = [  # shorter spikes at the front of the crown, rising from under the bangs
    L(p=[(0.002, -0.034, 1.852), (0.004, -0.024, 1.878), (0.008, -0.004, 1.908), (0.012, 0.030, 1.928)], w=0.070, h=0.024),
    L(p=[(-0.028, -0.034, 1.848), (-0.044, -0.026, 1.872), (-0.070, -0.004, 1.902), (-0.105, 0.025, 1.922)], w=0.066, h=0.023),
    L(p=[(0.030, -0.032, 1.848), (0.048, -0.024, 1.870), (0.074, -0.002, 1.897), (0.102, 0.027, 1.915)], w=0.066, h=0.023),
]
BACK = [  # upper back, mid back, nape: down and back with flicked tips
    L(p=[(0.040, 0.088, 1.832), (0.064, 0.130, 1.835), (0.090, 0.170, 1.818), (0.112, 0.205, 1.788)], w=0.070, h=0.024, n=9),
    L(p=[(-0.040, 0.088, 1.832), (-0.064, 0.130, 1.835), (-0.090, 0.170, 1.818), (-0.114, 0.204, 1.786)], w=0.070, h=0.024, n=9),
    L(p=[(0.000, 0.098, 1.836), (0.000, 0.142, 1.838), (0.002, 0.182, 1.820), (0.004, 0.214, 1.792)], w=0.074, h=0.025, n=9),
    L(p=[(0.050, 0.112, 1.790), (0.068, 0.142, 1.774), (0.090, 0.162, 1.746), (0.112, 0.182, 1.712)], w=0.066, h=0.022, n=9),
    L(p=[(-0.050, 0.112, 1.790), (-0.068, 0.142, 1.774), (-0.090, 0.162, 1.746), (-0.114, 0.181, 1.710)], w=0.066, h=0.022, n=9),
    L(p=[(0.040, 0.112, 1.748), (0.050, 0.132, 1.724), (0.060, 0.143, 1.698), (0.072, 0.152, 1.668)], w=0.056, h=0.018, n=8),
    L(p=[(-0.040, 0.112, 1.748), (-0.050, 0.132, 1.724), (-0.060, 0.143, 1.698), (-0.074, 0.151, 1.667)], w=0.056, h=0.018, n=8),
    L(p=[(0.000, 0.120, 1.760), (0.000, 0.142, 1.735), (0.001, 0.152, 1.703), (0.002, 0.160, 1.668)], w=0.060, h=0.019, n=8),
]
SIDES = []
for _s in (1, -1):
    SIDES += [
        # smaller spike pointing out over the ear
        L(p=[(_s * 0.070, 0.005, 1.812), (_s * 0.095, 0.018, 1.800), (_s * 0.130, 0.035, 1.790), (_s * 0.175, 0.052, 1.795)], w=0.056, h=0.020),
        # side lock down to the jaw, in front of the ear
        L(p=[(_s * 0.068, -0.040, 1.800), (_s * 0.084, -0.032, 1.770), (_s * 0.095, -0.020, 1.712), (_s * 0.100, -0.012, 1.655)], w=0.052, h=0.012, curl=0.25, n=10),
        # over the ear, down to the jaw (hides the ear, as in the picture)
        L(p=[(_s * 0.070, 0.010, 1.805), (_s * 0.088, 0.016, 1.775), (_s * 0.101, 0.020, 1.725), (_s * 0.105, 0.026, 1.665)], w=0.072, h=0.013, curl=0.25, n=10),
        # behind the ear, down
        L(p=[(_s * 0.066, 0.075, 1.795), (_s * 0.084, 0.098, 1.765), (_s * 0.096, 0.115, 1.725), (_s * 0.102, 0.125, 1.672)], w=0.056, h=0.015, curl=0.1, n=9),
    ]
BANGS = [  # pointed curtain over the forehead, flowing from the top of the head down to the brows
    L(p=[(-0.006, -0.028, 1.853), (-0.012, -0.088, 1.832), (-0.026, -0.100, 1.775), (-0.036, -0.094, 1.738)], w=0.056, h=0.009, curl=0.3, n=10, lift=0.010),  # right eye, inner
    L(p=[(-0.030, -0.024, 1.850), (-0.044, -0.080, 1.830), (-0.060, -0.090, 1.778), (-0.070, -0.082, 1.748)], w=0.050, h=0.009, curl=0.3, n=10, lift=0.007),  # right eye, outer
    L(p=[(-0.050, -0.018, 1.840), (-0.070, -0.068, 1.812), (-0.084, -0.070, 1.745), (-0.090, -0.058, 1.698)], w=0.046, h=0.009, curl=0.3, n=10, lift=0.004),  # right temple, to the cheek
    L(p=[(0.040, -0.026, 1.852), (0.044, -0.086, 1.830), (0.040, -0.098, 1.776), (0.034, -0.093, 1.742)], w=0.052, h=0.009, curl=0.3, n=10, lift=0.010),       # left eye, inner
    L(p=[(0.058, -0.020, 1.846), (0.068, -0.076, 1.822), (0.074, -0.084, 1.774), (0.076, -0.077, 1.752)], w=0.046, h=0.009, curl=0.3, n=10, lift=0.007),       # left eye, outer
    L(p=[(0.068, -0.012, 1.836), (0.084, -0.060, 1.805), (0.092, -0.060, 1.745), (0.094, -0.050, 1.708)], w=0.042, h=0.009, curl=0.3, n=10, lift=0.004),       # left temple
]
GROUPS = [("crown", CROWN), ("filler", FILLERS), ("back", BACK), ("side", SIDES), ("bangs", BANGS)]

# The long lock between the eyes: from his left, ending at the centre just
# below the nose bridge (about 1.703 m)
FORELOCK = L(p=[(0.022, -0.030, 1.854), (0.022, -0.096, 1.818), (0.010, -0.104, 1.752), (-0.003, -0.099, 1.703)],
             w=0.040, h=0.011, curl=0.25, n=12, lift=0.014)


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


def clear_path(head, pts, hs, curl, lift=0.0):
    """Push rings outside the cap so the lock's underside just sinks into it.

    lift adds clearance near the root (fading out by 40 % of the length), so a
    lock rides over the roots of the locks under it."""
    out = [p.copy() for p in pts]
    m = len(out) - 1
    for it in range(3):
        for k, p in enumerate(out):
            q, n, d = head.nearest(p)
            extra = lift * max(0.0, 1.0 - (k / m) / 0.4)
            need = 0.003 if k == 0 else 0.75 * CAP_T - curl * hs[k] * 0.9 + extra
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
    pts = clear_path(head, pts, hs + [0.0], curl, spec.get("lift", 0.0))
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
    fv, ff = [], []
    build_lock(head, fv, ff, FORELOCK)
    fl = io.mesh_object("shadow_hair_forelock", fv, ff, "HEAD")
    finish(fl)
    print("COUNT locks %d + long lock  hair tris %d  forelock tris %d  total %d" % (
        nlocks, tris(hair), tris(fl), tris(hair) + tris(fl)))
    io.save_next(CID, __file__, "Stitch hair: scalp cap, 9-spike crown, bangs, sides, back, long lock")


if __name__ == "__main__":
    main()
