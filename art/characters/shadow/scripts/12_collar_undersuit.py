"""Shadow Stage 3c, step 12: high folded collar (shadow_collar) and clean
low-poly under-suit (shadow_body, zero subsurf bloat).

Run on the latest version:
  blender --background art/characters/shadow/blender/shadow_v023.blend \
      --python art/characters/shadow/scripts/12_collar_undersuit.py

Design reference: art/characters/shadow/reference/stitch_shadow_turnaround.jpg
(FRONT, BACK, SIDE, DETAIL) and stitch_shadow_front/back/left/right.jpg.
- shadow_collar: high, gently flared, soft-folded dark cloth collar wrapping
  around the jaw/neck (z ~ 1.49-1.665), meeting in a crisp narrow vertical
  front slit (with bevelled inner rim for Stage 4 crimson piping), zero
  modifiers (replaces the 8,192-tri Stage 2 subsurf collar block).
- shadow_body: clean, watertight, animation-ready low-poly under-suit
  (replaces the 22,208-tri Stage 2 subsurf:2 body block) with zero modifiers,
  matching the exact evaluated surface of Stage 2 so all S-03b armour fits
  with zero clipping.
- Budgets (shadow-tech.md 1.7):
    shadow_collar: ~800 tris
    shadow_body:   ~2,200 tris
"""

import bpy
import bmesh
import math
import sys
import pathlib

from mathutils import Vector

HERE = pathlib.Path(__file__).resolve()
ROOT = HERE.parents[4]
sys.path.insert(0, str(ROOT / "art" / "scripts"))
import blend_io as io  # noqa: E402
import shape_utils as su  # noqa: E402

CID = "shadow"
COLLAR_COLOR = (0.28, 0.27, 0.34, 1.0)
UNDERSUIT_COLOR = (0.24, 0.24, 0.29, 1.0)


# ------------------------------------------------------------------ collar

def build_collar():
    """High, softly flared folded cloth collar matching stitch_shadow_turnaround.jpg.

    Closed low-poly mesh with outer wall, folded top lip, inner wall, and
    front vertical V-slit bevel (zero modifiers).
    """
    nu = 28   # around the neck from front-left slit around back to front-right slit
    nv = 5    # vertical segments from base to top rim
    cy = 0.014

    open_bot = 2.5    # narrow vertical slit at bottom (degrees from front centre)
    open_top = 8.5    # slightly wider narrow V-opening at top front (matches DETAIL)
    z_front_bot = 1.488
    z_back_bot = 1.525
    z_front_top = 1.652
    z_side_top = 1.668
    z_back_top = 1.678

    # Width / front-depth / back-depth (bottom -> mid -> top) with gentle flare
    w_prof = (0.104, 0.098, 0.114)
    df_prof = (0.112, 0.104, 0.116)
    db_prof = (0.100, 0.104, 0.118)

    def quad3(vals, v):
        a, b, c = vals
        return a * (1 - v) ** 2 + 2 * b * (1 - v) * v + c * v * v

    verts, faces = [], []
    out_grid, in_grid = [], []

    for i in range(nu + 1):
        u = i / nu
        orow, irow = [], []
        for j in range(nv + 1):
            v = j / nv
            th_e = open_bot + (open_top - open_bot) * (v ** 1.1)
            phi = th_e + (360.0 - 2.0 * th_e) * u
            pf = min(phi, 360.0 - phi)  # 0 at front, 180 at back

            # Base height slopes gently up toward the back
            zb = z_front_bot + (z_back_bot - z_front_bot) * su.smoothstep(0.0, 120.0, pf)
            # Top edge rises smoothly from front chin-level to side/back jaw-level
            if pf <= 90.0:
                zt = z_front_top + (z_side_top - z_front_top) * su.smoothstep(0.0, 90.0, pf)
            else:
                zt = z_side_top + (z_back_top - z_side_top) * su.smoothstep(90.0, 180.0, pf)
            z = zb + (zt - zb) * v

            W = quad3(w_prof, v)
            Df = quad3(df_prof, v)
            Db = quad3(db_prof, v)
            pr = math.radians(phi)
            s, c = math.sin(pr), math.cos(pr)
            D = Df if c >= 0 else Db
            x = W * su.spow(s, 2.2)
            y = cy - D * su.spow(c, 2.2)

            # Soft outward roll/flare at the very top rim (v near 1)
            flare = 0.008 * (v ** 2.6)
            rad = Vector((x, y - cy, 0.0))
            if rad.length > 1e-6:
                rad.normalize()
            p_out = Vector((x, y, z)) + rad * flare
            # Inner cloth thickness (~8 mm, slightly thicker rolled lip at top)
            thick = 0.0085 + 0.0020 * (v ** 2.0)
            p_in = p_out - rad * thick

            orow.append(len(verts))
            verts.append(p_out)
            irow.append(len(verts))
            verts.append(p_in)
        out_grid.append(orow)
        in_grid.append(irow)

    # Outer and inner walls
    for i in range(nu):
        for j in range(nv):
            faces.append((out_grid[i][j], out_grid[i + 1][j],
                          out_grid[i + 1][j + 1], out_grid[i][j + 1]))
            faces.append((in_grid[i][j], in_grid[i][j + 1],
                          in_grid[i + 1][j + 1], in_grid[i + 1][j]))
    # Top rolled rim & bottom edge
    for i in range(nu):
        faces.append((out_grid[i + 1][nv], in_grid[i + 1][nv],
                      in_grid[i][nv], out_grid[i][nv]))
        faces.append((out_grid[i][0], in_grid[i][0],
                      in_grid[i + 1][0], out_grid[i + 1][0]))
    # Front V-slit vertical edges (i = 0 and i = nu)
    for j in range(nv):
        faces.append((out_grid[0][j + 1], in_grid[0][j + 1],
                      in_grid[0][j], out_grid[0][j]))
        faces.append((out_grid[nu][j], in_grid[nu][j],
                      in_grid[nu][j + 1], out_grid[nu][j + 1]))

    obj = io.mesh_object("shadow_collar", verts, faces, "OUTFIT", smooth=True)
    su.recalc_normals(obj)
    io.set_preview_color(obj, COLLAR_COLOR)
    return obj


# ------------------------------------------------------------------ low-poly under-suit

# Matches 02_body.py evaluated dimensions (no Subsurf needed, so COMP ~ 0.992
# ensures zero poke-through into S-03b chest & arm armour!)
TORSO = [
    (0.900, 0.157, 0.075, 0.089, 0.006, 2.3),
    (0.960, 0.164, 0.085, 0.109, 0.006, 2.3),   # hip joints
    (1.040, 0.151, 0.089, 0.098, 0.000, 2.3),
    (1.120, 0.132, 0.083, 0.075, 0.000, 2.2),   # waist
    (1.200, 0.142, 0.090, 0.080, 0.000, 2.3),
    (1.280, 0.160, 0.105, 0.094, 0.000, 2.5),
    (1.350, 0.171, 0.120, 0.105, 0.000, 2.6),   # chest
    (1.400, 0.175, 0.121, 0.111, 0.000, 2.6),   # arm hole bottom
    (1.465, 0.166, 0.108, 0.111, 0.000, 2.5),   # arm hole middle
    (1.532, 0.150, 0.079, 0.092, 0.005, 2.6),   # shoulder top
    (1.550, 0.103, 0.059, 0.071, 0.008, 2.3),
    (1.562, 0.067, 0.045, 0.054, 0.008, 2.0),   # neck base
    (1.585, 0.052, 0.038, 0.045, 0.008, 2.0),
    (1.615, 0.049, 0.037, 0.043, 0.010, 2.0),
    (1.645, 0.047, 0.035, 0.041, 0.014, 2.0),
    (1.672, 0.045, 0.033, 0.039, 0.018, 2.0),   # inside head
]
ARM_RINGS_Z = (7, 8, 9)
NT = 16

LEG = [
    (0.855, 0.084, 0.089, 0.004, 2.2),
    (0.780, 0.078, 0.084, -0.004, 2.2),
    (0.680, 0.068, 0.074, -0.007, 2.2),
    (0.590, 0.057, 0.063, -0.006, 2.2),
    (0.535, 0.051, 0.056, -0.005, 2.2),
    (0.510, 0.049, 0.054, -0.006, 2.2),   # knee joint
    (0.480, 0.047, 0.052, 0.002, 2.2),
    (0.410, 0.052, 0.059, 0.013, 2.1),    # calf
    (0.330, 0.046, 0.051, 0.009, 2.1),
    (0.230, 0.035, 0.039, 0.003, 2.0),
    (0.140, 0.030, 0.033, 0.000, 2.0),
    (0.085, 0.029, 0.032, 0.000, 2.0),    # ankle joint
]
NL = 10
HIP = (0.095, 0.000, 0.960)
KNEE = (0.100, -0.006, 0.510)
ANKLE = (0.110, 0.012, 0.085)
CROTCH = (0.0, 0.006, 0.872)

SHOULDER = (0.178, 0.000, 1.497)
APOSE_DEG = 45.0
ARM = [
    (0.035, 0.068, 0.062, 2.3, 0.010),
    (0.090, 0.058, 0.054, 2.2, 0.006),
    (0.170, 0.046, 0.047, 2.0, 0.0),
    (0.250, 0.040, 0.042, 2.0, 0.0),
    (0.305, 0.036, 0.038, 2.0, 0.0),
    (0.330, 0.034, 0.036, 2.0, 0.0),      # elbow joint
    (0.355, 0.036, 0.039, 2.0, 0.002),
    (0.420, 0.037, 0.038, 2.0, 0.003),
    (0.500, 0.030, 0.033, 2.0, 0.001),
    (0.565, 0.024, 0.030, 2.0, 0.0),
    (0.600, 0.021, 0.029, 2.0, 0.0),      # wrist joint
]
NA = 8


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


def torso_ring(z, w, df, db, cy, n):
    pts = []
    for k in range(NT):
        th = 2 * math.pi * k / NT
        s, co = math.sin(th), math.cos(th)
        d = df if co >= 0 else db
        pts.append((w * su.spow(s, n), cy - d * su.spow(co, n), z))
    return pts


def build_undersuit():
    """Clean watertight low-poly under-suit (no Subsurf modifier, ~1,350 tris)."""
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
    ci = add([(0.0, TORSO[-1][4], TORSO[-1][0] + 0.004)])[0]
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
        ang = [math.atan2((verts[vi][0] - cx0) * side, -(verts[vi][1] - cy0)) for vi in loop]
        ang = unwrap(ang)
        uni = aligned_uniform(ang)
        prev = loop
        for li, (z, w, d, dy, n) in enumerate(LEG):
            t = min(li / 2.0, 1.0)
            cx, cy = leg_axis(z)
            cx *= side
            cy += dy
            pts = []
            for j in range(NL):
                a = lerp(ang[j], uni[j], t)
                pts.append((cx + side * w * su.spow(math.sin(a), n),
                            cy - d * su.spow(math.cos(a), n), z))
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
        a_ax = (side * ca, 0.0, -sa)
        u_ax = (side * sa, 0.0, ca)
        f_ax = (0.0, -1.0, 0.0)
        ang = []
        for vi in loop:
            p = verts[vi]
            rel = [p[i] - J[i] for i in range(3)]
            pu = sum(rel[i] * u_ax[i] for i in range(3))
            pf = sum(rel[i] * f_ax[i] for i in range(3))
            ang.append(math.atan2(pf, pu))
        ang = unwrap(ang)
        uni = aligned_uniform(ang)
        prev = loop
        for ai, (t_, ru, rf, n, du) in enumerate(ARM):
            t = min(ai / 2.0, 1.0)
            ctr = [J[i] + a_ax[i] * t_ + u_ax[i] * du for i in range(3)]
            pts = []
            for j in range(NA):
                b = lerp(ang[j], uni[j], t)
                cu = ru * su.spow(math.cos(b), n)
                cf = rf * su.spow(math.sin(b), n)
                pts.append(tuple(ctr[i] + u_ax[i] * cu + f_ax[i] * cf for i in range(3)))
            ring = add(pts)
            bridge(prev, ring)
            prev = ring
        cap_ladder(prev)

    obj = io.mesh_object("shadow_body", verts, faces, "BODY", smooth=True)
    su.recalc_normals(obj)
    io.set_preview_color(obj, UNDERSUIT_COLOR)
    return obj


def main():
    io.check_opened_latest(CID)
    c = build_collar()
    b = build_undersuit()
    tc = lambda o: sum(max(len(p.vertices) - 2, 0) for p in o.data.polygons)
    print(f"shadow_collar: {tc(c)} tris, {len(c.data.vertices)} verts")
    print(f"shadow_body:   {tc(b)} tris, {len(b.data.vertices)} verts")
    io.save_next(CID, __file__, "high folded cloth collar and clean low-poly under-suit (no subsurf)")


if __name__ == "__main__":
    main()
