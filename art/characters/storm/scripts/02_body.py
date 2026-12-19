"""Storm Stage 2, step 02: athletic martial-artist base body (storm_body).

Run on the latest version:
  blender --background art/characters/storm/blender/storm_v001.blend \
      --python art/characters/storm/scripts/02_body.py
Replaces storm_body if present and saves storm_v002.blend.

Conventions:
- facing -Y, +X is character's left, Z up, 1.85 m crown to sole
- A-pose: arms 45 deg down
- all-quad lofted torso (16-pt), legs (10-pt), arms (8-pt) with subsurf level 1
  for clean silhouette within Storm's 28k triangle budget
- athletic lean-muscular proportions: broad shoulders, defined chest/pecs,
  narrow waist, muscular forearms and calves
"""

import bpy
import bmesh
import math
import sys
import pathlib

HERE = pathlib.Path(__file__).resolve()
ROOT = HERE.parents[4]
sys.path.insert(0, str(ROOT / "art" / "scripts"))
import blend_io as io  # noqa: E402

CID = "storm"

COMP = {16: 1.022, 10: 1.055, 8: 1.085}

# Torso rings: z, half-width, front depth, back depth, centre y, exponent
# Athletic martial-artist build: defined pecs, narrow waist, broad lats/shoulders
TORSO = [
    (0.900, 0.160, 0.078, 0.094, 0.006, 2.3),
    (0.960, 0.168, 0.088, 0.112, 0.006, 2.3),   # hips / glutes
    (1.040, 0.152, 0.090, 0.098, 0.000, 2.3),
    (1.120, 0.132, 0.085, 0.076, 0.000, 2.2),   # narrow athletic waist
    (1.200, 0.146, 0.094, 0.083, 0.000, 2.3),   # lower ribs / abs
    (1.280, 0.168, 0.112, 0.098, 0.000, 2.6),   # lower pecs / lats
    (1.350, 0.184, 0.129, 0.112, 0.000, 2.7),   # chest / pecs
    (1.400, 0.188, 0.128, 0.118, 0.000, 2.6),   # arm hole bottom (armpit, lats)
    (1.465, 0.178, 0.114, 0.116, 0.000, 2.5),   # arm hole middle
    (1.532, 0.160, 0.082, 0.096, 0.005, 2.6),   # arm hole top (traps/shoulder)
    (1.552, 0.108, 0.062, 0.074, 0.008, 2.3),
    (1.564, 0.068, 0.048, 0.056, 0.008, 2.0),   # neck base
    (1.588, 0.055, 0.041, 0.047, 0.008, 2.0),
    (1.616, 0.052, 0.039, 0.045, 0.010, 2.0),
    (1.646, 0.049, 0.037, 0.043, 0.014, 2.0),
    (1.674, 0.046, 0.035, 0.040, 0.018, 2.0),   # inside head
]
ARM_RINGS_Z = (7, 8, 9)
NT = 16

# Legs: z, half-width, half-depth, dy, exponent
LEG = [
    (0.855, 0.088, 0.092, 0.004, 2.2),
    (0.780, 0.083, 0.088, -0.004, 2.2),
    (0.680, 0.073, 0.078, -0.007, 2.2),
    (0.590, 0.060, 0.066, -0.006, 2.2),
    (0.535, 0.053, 0.058, -0.005, 2.2),
    (0.510, 0.051, 0.056, -0.006, 2.2),   # knee joint
    (0.480, 0.049, 0.054, 0.002, 2.2),
    (0.410, 0.056, 0.063, 0.014, 2.1),    # athletic calf
    (0.330, 0.049, 0.054, 0.010, 2.1),
    (0.230, 0.037, 0.041, 0.003, 2.0),
    (0.140, 0.032, 0.035, 0.000, 2.0),
    (0.085, 0.031, 0.034, 0.000, 2.0),    # ankle joint
    (0.045, 0.031, 0.035, 0.000, 2.0),    # inside shoe
]
NL = 10
HIP = (0.096, 0.000, 0.960)
KNEE = (0.104, -0.006, 0.510)
ANKLE = (0.114, 0.012, 0.085)
CROTCH = (0.0, 0.006, 0.875)

# Arms: distance from shoulder joint, radius up/down, radius front/back, exponent, du
SHOULDER = (0.188, 0.000, 1.495)
APOSE_DEG = 45.0
ARM = [
    (0.035, 0.074, 0.068, 2.3, 0.010),   # sculpted deltoid cap
    (0.092, 0.064, 0.059, 2.2, 0.006),
    (0.170, 0.051, 0.052, 2.0, 0.001),   # biceps/triceps
    (0.250, 0.044, 0.046, 2.0, 0.000),
    (0.305, 0.039, 0.041, 2.0, 0.000),
    (0.330, 0.037, 0.039, 2.0, 0.000),   # elbow joint
    (0.358, 0.040, 0.043, 2.0, 0.002),
    (0.422, 0.041, 0.042, 2.0, 0.003),   # muscular forearm
    (0.500, 0.033, 0.036, 2.0, 0.001),
    (0.565, 0.026, 0.032, 2.0, 0.000),
    (0.600, 0.023, 0.031, 2.0, 0.000),   # wrist joint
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
        # subtle sternum/pec cleft at chest height
        cleft = 0.0
        if 1.27 <= z <= 1.38 and co > 0.85:
            cleft = 0.006 * (co - 0.85) / 0.15
        pts.append((w * c * spow(s, n), cy - (d - cleft) * c * spow(co, n), z))
    return pts


def lerp(a, b, t):
    return a + (b - a) * t


def leg_axis(z):
    if z >= KNEE[2]:
        t = (HIP[2] - z) / (HIP[2] - KNEE[2])
        return lerp(HIP[0], KNEE[0], t), lerp(HIP[1], KNEE[1], t)
    t = (KNEE[2] - z) / (KNEE[2] - ANKLE[2])
    return lerp(KNEE[0], ANKLE[0], t), lerp(KNEE[1], ANKLE[1], t)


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


def build():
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

    def cap_ladder(r):
        n = len(r)
        for i in range(n // 2 - 1):
            faces.append((r[i], r[i + 1], r[n - 2 - i], r[n - 1 - i]))

    # Torso
    rings = [add(torso_ring(*row)) for row in TORSO]
    za, zb, zc = ARM_RINGS_Z
    for r in range(len(rings) - 1):
        skip = {3, 4, 11, 12} if r in (za, zb) else set()
        bridge(rings[r], rings[r + 1], skip)
    top = rings[-1]
    cz = TORSO[-1][0] + 0.004
    ci = add([(0.0, TORSO[-1][4], cz)])[0]
    for k in range(NT):
        faces.append((top[k], top[(k + 1) % NT], ci))

    # Legs
    r0 = rings[0]
    crotch = add([CROTCH])[0]
    for side in (1, -1):
        if side == 1:
            loop = [r0[k] for k in range(0, 9)] + [crotch]
        else:
            loop = [r0[k % NT] for k in [0, 15, 14, 13, 12, 11, 10, 9, 8]] + [crotch]
        cx0, cy0 = leg_axis(LEG[0][0])
        cx0 *= side
        ang = unwrap([math.atan2((verts[vi][0] - cx0) * side, -(verts[vi][1] - cy0)) for vi in loop])
        uni = aligned_uniform(ang)
        prev = loop
        for li, (z, w, d, dy, n) in enumerate(LEG):
            t = min(li / 2.0, 1.0)
            cx, cy = leg_axis(z)
            cx *= side
            cy += dy
            c = COMP[NL]
            pts = [(cx + side * w * c * spow(math.sin(lerp(ang[j], uni[j], t)), n),
                    cy - d * c * spow(math.cos(lerp(ang[j], uni[j], t)), n), z)
                   for j in range(NL)]
            ring = add(pts)
            bridge(prev, ring)
            prev = ring
        cap_ladder(prev)

    # Arms
    ca, sa = math.cos(math.radians(APOSE_DEG)), math.sin(math.radians(APOSE_DEG))
    for side in (1, -1):
        ks = (3, 4, 5) if side == 1 else (13, 12, 11)
        ra, rb, rc = rings[za], rings[zb], rings[zc]
        loop = [ra[ks[0]], ra[ks[1]], ra[ks[2]], rb[ks[2]], rc[ks[2]], rc[ks[1]], rc[ks[0]], rb[ks[0]]]
        J = (side * SHOULDER[0], SHOULDER[1], SHOULDER[2])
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

    obj = io.mesh_object("storm_body", verts, faces, "BODY")
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.update()
    io.add_subsurf(obj, 1)
    io.set_preview_color(obj, (0.86, 0.74, 0.66, 1.0))
    return obj


def main():
    io.check_opened_latest(CID)
    obj = build()
    print("storm_body verts", len(obj.data.vertices), "faces", len(obj.data.polygons))
    io.save_next(CID, __file__, "athletic martial-artist base body, A-pose, subsurf 1")


main()
