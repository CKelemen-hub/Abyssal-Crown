"""Shadow Stage 2, step 02: lofted base body (shadow_body).

Run on the latest version:
  blender --background art/characters/shadow/blender/shadow_v###.blend \
      --python art/characters/shadow/scripts/02_body.py
Replaces shadow_body if present and saves the next version.

Method (shadow-tech.md 1.6): a ring of points at each landmark height, joined
into one all-quad mesh, smoothed with a subdivision modifier.
- torso: 16 points per ring; legs: 10 (they share the crotch); arms: 8, joined
  to a hole in the torso side
- edge rings sit exactly on the joints (hip, knee, ankle, shoulder, elbow,
  wrist) so the body bends cleanly once rigged
- symmetric across X; A-pose (arms 45 degrees down), facing -Y
The feet end inside the boots (step 06) and the wrists inside the hands (04).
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

CID = "shadow"

# Subdivision shrinks a coarse ring; scale the cage out to compensate.
COMP = {16: 1.025, 10: 1.06, 8: 1.09}

# Torso rings: z, half-width, front depth, back depth, centre y, exponent
TORSO = [
    (0.900, 0.158, 0.076, 0.090, 0.006, 2.3),
    (0.960, 0.165, 0.086, 0.110, 0.006, 2.3),   # hip joints, buttocks
    (1.040, 0.152, 0.090, 0.099, 0.000, 2.3),
    (1.120, 0.133, 0.084, 0.076, 0.000, 2.2),   # waist
    (1.200, 0.143, 0.091, 0.081, 0.000, 2.3),
    (1.280, 0.161, 0.106, 0.095, 0.000, 2.5),
    (1.350, 0.173, 0.122, 0.107, 0.000, 2.6),   # chest
    (1.400, 0.177, 0.123, 0.113, 0.000, 2.6),   # arm hole bottom (armpit, lats)
    (1.465, 0.168, 0.110, 0.113, 0.000, 2.5),   # arm hole middle
    (1.532, 0.152, 0.080, 0.094, 0.005, 2.6),   # arm hole top (shoulder top)
    (1.550, 0.104, 0.060, 0.072, 0.008, 2.3),
    (1.562, 0.068, 0.046, 0.055, 0.008, 2.0),   # neck base
    (1.585, 0.053, 0.039, 0.046, 0.008, 2.0),
    (1.615, 0.050, 0.038, 0.044, 0.010, 2.0),
    (1.645, 0.048, 0.036, 0.042, 0.014, 2.0),
    (1.672, 0.046, 0.034, 0.040, 0.018, 2.0),   # ends inside the head
]
ARM_RINGS_Z = (7, 8, 9)  # torso ring indices that frame the arm hole
NT = 16

# Legs: z, half-width, half-depth, dy (relative to the leg axis), exponent
LEG = [
    (0.855, 0.085, 0.090, 0.004, 2.2),
    (0.780, 0.079, 0.085, -0.004, 2.2),
    (0.680, 0.069, 0.075, -0.007, 2.2),
    (0.590, 0.058, 0.064, -0.006, 2.2),
    (0.535, 0.052, 0.057, -0.005, 2.2),
    (0.510, 0.050, 0.055, -0.006, 2.2),   # knee joint
    (0.480, 0.048, 0.053, 0.002, 2.2),
    (0.410, 0.053, 0.060, 0.013, 2.1),    # calf
    (0.330, 0.047, 0.052, 0.009, 2.1),
    (0.230, 0.036, 0.040, 0.003, 2.0),
    (0.140, 0.031, 0.034, 0.000, 2.0),
    (0.085, 0.030, 0.033, 0.000, 2.0),    # ankle joint
    (0.045, 0.030, 0.034, 0.000, 2.0),    # inside the boot
]
NL = 10
HIP = (0.095, 0.000, 0.960)
KNEE = (0.100, -0.006, 0.510)
ANKLE = (0.110, 0.012, 0.085)
CROTCH = (0.0, 0.006, 0.872)

# Arms: distance from the shoulder joint, radius up/down, radius front/back,
# exponent, offset of the ring centre towards the top of the arm
SHOULDER = (0.178, 0.000, 1.497)
APOSE_DEG = 45.0
ARM = [
    (0.035, 0.070, 0.064, 2.3, 0.010),   # deltoid cap
    (0.090, 0.060, 0.056, 2.2, 0.006),
    (0.170, 0.047, 0.048, 2.0, 0.0),   # biceps
    (0.250, 0.041, 0.043, 2.0, 0.0),
    (0.305, 0.037, 0.039, 2.0, 0.0),
    (0.330, 0.035, 0.037, 2.0, 0.0),   # elbow joint
    (0.355, 0.037, 0.040, 2.0, 0.002),
    (0.420, 0.038, 0.039, 2.0, 0.003),   # forearm
    (0.500, 0.031, 0.034, 2.0, 0.001),
    (0.565, 0.025, 0.031, 2.0, 0.0),
    (0.600, 0.022, 0.030, 2.0, 0.0),   # wrist joint (end, capped inside the hand)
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
    """Evenly spaced angles with the smallest offset from the given ones."""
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

    # ---------------- torso
    rings = [add(torso_ring(*row)) for row in TORSO]
    za, zb, zc = ARM_RINGS_Z
    # arm holes: left side k = 3..5, right side k = 11..13
    for r in range(len(rings) - 1):
        skip = set()
        if r in (za, zb):
            skip = {3, 4, 11, 12}
        bridge(rings[r], rings[r + 1], skip)
    # neck top: fan cap (hidden inside the head)
    top = rings[-1]
    cz = TORSO[-1][0] + 0.004
    ci = add([(0.0, TORSO[-1][4], cz)])[0]
    for k in range(NT):
        faces.append((top[k], top[(k + 1) % NT], ci))

    # ---------------- legs (share the crotch)
    r0 = rings[0]
    crotch = add([CROTCH])[0]
    for side in (1, -1):
        if side == 1:
            loop = [r0[k] for k in range(0, 9)] + [crotch]
        else:
            loop = [r0[k % NT] for k in [0, 15, 14, 13, 12, 11, 10, 9, 8]] + [crotch]
        cx0, cy0 = leg_axis(LEG[0][0])
        cx0 *= side
        ang = []
        for vi in loop:
            x, y, _ = verts[vi]
            ang.append(math.atan2((x - cx0) * side, -(y - cy0)))
        ang = unwrap(ang)
        uni = aligned_uniform(ang)
        prev = loop
        for li, (z, w, d, dy, n) in enumerate(LEG):
            t = min(li / 2.0, 1.0)
            cx, cy = leg_axis(z)
            cx *= side
            cy += dy
            c = COMP[NL]
            pts = []
            for j in range(NL):
                a = lerp(ang[j], uni[j], t)
                pts.append((cx + side * w * c * spow(math.sin(a), n),
                            cy - d * c * spow(math.cos(a), n), z))
            ring = add(pts)
            bridge(prev, ring)
            prev = ring
        cap_ladder(prev)

    # ---------------- arms (joined to the torso holes)
    ca, sa = math.cos(math.radians(APOSE_DEG)), math.sin(math.radians(APOSE_DEG))
    for side in (1, -1):
        ks = (3, 4, 5) if side == 1 else (13, 12, 11)
        ra, rb, rc = rings[za], rings[zb], rings[zc]
        loop = [ra[ks[0]], ra[ks[1]], ra[ks[2]], rb[ks[2]], rc[ks[2]], rc[ks[1]], rc[ks[0]], rb[ks[0]]]
        J = (side * SHOULDER[0], SHOULDER[1], SHOULDER[2])
        a = (side * ca, 0.0, -sa)          # along the arm
        u = (side * sa, 0.0, ca)           # up/out side of the arm
        f = (0.0, -1.0, 0.0)               # front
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

    obj = io.mesh_object("shadow_body", verts, faces, "BODY")
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.update()
    io.add_subsurf(obj, 2)
    return obj


def main():
    io.check_opened_latest(CID)
    obj = build()
    print("body verts", len(obj.data.vertices), "faces", len(obj.data.polygons))
    io.save_next(CID, __file__, "lofted base body, A-pose, subdivision 2")


main()
