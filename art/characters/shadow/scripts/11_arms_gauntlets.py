"""Shadow Stage 3b, step 11: upper-arm guards (shadow_upper_arm_L/R),
forearm bracers with swept-back blade fins (shadow_forearm_L/R), and
armoured gauntlets in neutral A-pose (shadow_gauntlet_L/R).

Run on the latest version:
  blender --background art/characters/shadow/blender/shadow_v###.blend \
      --python art/characters/shadow/scripts/11_arms_gauntlets.py

Design reference: art/characters/shadow/reference/stitch_shadow_turnaround.jpg
(FRONT, BACK, SIDE) and stitch_shadow_front/back/left/right.jpg.
- Upper-arm guards and forearm bracers are raycast OUTWARD from the A-pose
  arm centreline onto the evaluated shadow_body surface (BVHTree), guaranteeing
  zero clipping and zero floating gaps.
- Armoured gauntlets are built symmetrically in neutral A-pose on both L and R
  (per 04_hands.py: Stage 3 builds both gauntlets in neutral pose; Stage 5 rig
  provides the weapon grips). Replaces the Stage 2 shadow_hand_L/R blocks.
- Clean closed low-to-mid-poly geometry, no SUBSURF/SOLIDIFY modifiers left on
  the final objects (cage == evaluated).
- Budgets (shadow-tech.md 1.7):
    Upper-arm + forearm guards & fins (2): ~2,200 tris total
    Armoured gauntlets (2):                ~2,000 tris total
"""

import bpy
import math
import sys
import pathlib

from mathutils import Vector
from mathutils.bvhtree import BVHTree

HERE = pathlib.Path(__file__).resolve()
ROOT = HERE.parents[4]
sys.path.insert(0, str(ROOT / "art" / "scripts"))
import blend_io as io  # noqa: E402
import shape_utils as su  # noqa: E402

CID = "shadow"
ARMOUR_COLOR = (0.34, 0.33, 0.40, 1.0)
GAUNTLET_COLOR = (0.30, 0.29, 0.36, 1.0)

SHOULDER = Vector((0.178, 0.0, 1.497))  # from 02_body.py
APOSE_DEG = 45.0
WRIST_T = 0.60


# ------------------------------------------------------------------ arm frame & BVH

def arm_frame(side):
    """Return (J, along, up, fwd) for the A-pose arm on side (+1=L, -1=R).
    along: shoulder -> wrist
    up:    outer/dorsal side of the arm (pointing up & out)
    fwd:   front (-Y)
    """
    ca, sa = math.cos(math.radians(APOSE_DEG)), math.sin(math.radians(APOSE_DEG))
    J = Vector((side * SHOULDER.x, SHOULDER.y, SHOULDER.z))
    along = Vector((side * ca, 0.0, -sa))
    up = Vector((side * sa, 0.0, ca))
    fwd = Vector((0.0, -1.0, 0.0))
    return J, along, up, fwd


def build_body_bvh():
    dg = bpy.context.evaluated_depsgraph_get()
    body = bpy.data.objects["shadow_body"]
    return BVHTree.FromObject(body, dg)


def arm_surface(bvh, side, t, phi, push=0.0):
    """Find point on shadow_body arm surface at distance t along arm axis and
    angle phi (0 = outer/dorsal 'up', +pi/2 = front '-Y', pi = inner/underside,
    -pi/2 = back '+Y').
    Casts OUTWARD from the arm centreline so it always hits the arm wall cleanly.
    """
    J, along, up, fwd = arm_frame(side)
    # Slight upward centre offset near deltoid (matches 02_body.py)
    du = 0.006 * max(0.0, 1.0 - t / 0.16)
    ctr = J + along * t + up * du
    d = (up * math.cos(phi) + fwd * math.sin(phi)).normalized()
    loc, nrm, idx, dist = bvh.ray_cast(ctr, d, 0.14)
    if loc is None:
        loc, nrm, idx, dist = bvh.find_nearest(ctr + d * 0.04)
    if nrm.dot(d) < 0:
        nrm = -nrm
    out_dir = (nrm * 0.45 + d * 0.55).normalized()
    return loc + out_dir * push, out_dir


def add_solid_grid(verts, faces, grid_out, grid_in, closed_u=False):
    """Build a closed solid shell from matching nu x nv outer & inner grids."""
    nu = len(grid_out)
    nv = len(grid_out[0])
    oi, ii = [], []
    for i in range(nu):
        orow, irow = [], []
        for j in range(nv):
            orow.append(len(verts))
            verts.append(grid_out[i][j])
            irow.append(len(verts))
            verts.append(grid_in[i][j])
        oi.append(orow)
        ii.append(irow)

    u_count = nu if closed_u else nu - 1
    for i in range(u_count):
        i2 = (i + 1) % nu
        for j in range(nv - 1):
            faces.append((oi[i][j], oi[i2][j], oi[i2][j + 1], oi[i][j + 1]))
            faces.append((ii[i][j], ii[i][j + 1], ii[i2][j + 1], ii[i2][j]))
    # Bottom & top rims (j = 0 and j = nv - 1)
    for i in range(u_count):
        i2 = (i + 1) % nu
        faces.append((oi[i][0], ii[i][0], ii[i2][0], oi[i2][0]))
        faces.append((oi[i2][nv - 1], ii[i2][nv - 1], ii[i][nv - 1], oi[i][nv - 1]))
    # Side rims if not closed in u
    if not closed_u:
        for j in range(nv - 1):
            faces.append((oi[0][j + 1], ii[0][j + 1], ii[0][j], oi[0][j]))
            faces.append((oi[nu - 1][j], ii[nu - 1][j], ii[nu - 1][j + 1], oi[nu - 1][j + 1]))


def add_arm_chevron_plate(verts, faces, bvh, side, t0, t1, phi_span,
                          point_drop, ridge_push, edge_push,
                          nu=7, nv=3, phi_center=0.0, back_push=0.0025):
    """Sculpted downward-pointing chevron armour plate wrapped around the arm."""
    g_out, g_in = [], []
    for i in range(nu):
        u = i / (nu - 1)
        phi = phi_center + (-phi_span + 2.0 * phi_span * u)
        # Central ridge peaks at u = 0.5
        c = 1.0 - abs(2.0 * u - 1.0)
        t_start = t0 + 0.010 * (1.0 - c)
        t_end = t1 + point_drop * (c ** 1.35)
        row_o, row_i = [], []
        for j in range(nv):
            v = j / (nv - 1)
            t = t_start + (t_end - t_start) * v
            eu = math.sin(math.pi * u) ** 0.5
            ev = math.sin(math.pi * v) ** 0.5
            crest = (c ** 1.3) * (0.40 + 0.60 * v)
            h = edge_push + (ridge_push - edge_push) * max(eu * ev * 0.75, crest)
            po, nrm = arm_surface(bvh, side, t, phi, push=h)
            pi = po - nrm * max(h - back_push, 0.0025)
            row_o.append(po)
            row_i.append(pi)
        g_out.append(row_o)
        g_in.append(row_i)
    add_solid_grid(verts, faces, g_out, g_in, closed_u=False)


# ------------------------------------------------------------------ upper arm guards

def build_upper_arm(bvh, side):
    verts, faces = [], []

    # 1. Sleek fitted under-plate sleeve wrapping bicep/tricep (t = 0.125 to 0.305)
    t_rows = [0.125, 0.185, 0.245, 0.305]
    nphi = 10
    rings = []
    for t in t_rows:
        r = []
        for k in range(nphi):
            phi = 2.0 * math.pi * k / nphi
            p, _ = arm_surface(bvh, side, t, phi, push=0.0038)
            r.append(len(verts))
            verts.append(p)
        rings.append(r)
    for r0, r1 in zip(rings[:-1], rings[1:]):
        su.bridge(faces, r0, r1, closed=True)

    # 2. Three overlapping sculpted chevron/scale upper-arm plates
    #    (cleanly proud of the 3.8 mm under-sleeve for crisp unbroken plate edges)
    add_arm_chevron_plate(
        verts, faces, bvh, side,
        t0=0.118, t1=0.192, phi_span=math.radians(118.0),
        point_drop=0.024, ridge_push=0.0135, edge_push=0.0072,
        nu=7, nv=3, back_push=0.0036
    )
    add_arm_chevron_plate(
        verts, faces, bvh, side,
        t0=0.175, t1=0.250, phi_span=math.radians(112.0),
        point_drop=0.024, ridge_push=0.0130, edge_push=0.0070,
        nu=7, nv=3, back_push=0.0036
    )
    add_arm_chevron_plate(
        verts, faces, bvh, side,
        t0=0.232, t1=0.296, phi_span=math.radians(102.0),
        point_drop=0.022, ridge_push=0.0125, edge_push=0.0068,
        nu=7, nv=3, back_push=0.0036
    )

    name = "shadow_upper_arm_%s" % ("L" if side > 0 else "R")
    obj = io.mesh_object(name, verts, faces, "ARMOUR", smooth=True)
    su.recalc_normals(obj)
    io.set_preview_color(obj, ARMOUR_COLOR)
    return obj


# ------------------------------------------------------------------ forearm bracers & fins

def add_forearm_fin(verts, faces, bvh, side, t_base, t_tip, lift_tip,
                    width_base, thick_base, phi_off=0.0, nseg=4):
    """Build a sharp swept-back obsidian blade fin rooted on the forearm dorsal ridge,
    sweeping back toward the elbow and flaring outward.
    """
    J, along, up, fwd = arm_frame(side)
    # Direction perpendicular to arm axis at phi_off
    out = (up * math.cos(phi_off) + fwd * math.sin(phi_off)).normalized()
    side_v = along.cross(out).normalized()  # front/back thickness axis of the fin

    # Root sits slightly embedded inside the bracer shell (push=0.005)
    p0, _ = arm_surface(bvh, side, t_base, phi_off, push=0.004)
    p_mid1, _ = arm_surface(bvh, side, t_base + (t_tip - t_base) * 0.35, phi_off, push=0.010)
    p_mid2, _ = arm_surface(bvh, side, t_base + (t_tip - t_base) * 0.72, phi_off, push=0.010)
    p_end, _ = arm_surface(bvh, side, t_tip, phi_off, push=0.010)

    p1 = p_mid1 + out * (lift_tip * 0.38)
    p2 = p_mid2 + out * (lift_tip * 0.78)
    p3 = p_end + out * lift_tip

    rings = []
    nring = 6
    for k in range(nseg):
        s = k / nseg
        p = su.cubic(p0, p1, p2, p3, s)
        tan = su.cubic_tan(p0, p1, p2, p3, s)
        # Blade wide in the (along, out) plane, thin along side_v
        thin = (side_v - tan * side_v.dot(tan)).normalized()
        wide = tan.cross(thin).normalized()
        w = (width_base * 0.5) * ((1.0 - s) ** 0.85)
        h = (thick_base * 0.5) * max((1.0 - s) ** 0.75, 0.14)
        r = []
        for q in range(nring):
            ang = 2.0 * math.pi * q / nring
            ca, sa = math.cos(ang), math.sin(ang)
            r.append(p + wide * (w * math.copysign(abs(ca) ** 0.75, ca))
                     + thin * (h * math.copysign(abs(sa) ** 1.25, sa)))
        rings.append(su.add_verts(verts, r))

    tip = len(verts)
    verts.append(p3)
    for r0, r1 in zip(rings[:-1], rings[1:]):
        su.bridge(faces, r0, r1)
    for q in range(nring):
        faces.append((rings[-1][q], rings[-1][(q + 1) % nring], tip))
    su.cap_ladder(faces, rings[0], flip=True)


def build_forearm(bvh, side):
    verts, faces = [], []

    # 1. Sculpted tapered vambrace tube wrapping forearm from elbow (t=0.335) to wrist (t=0.592)
    t_specs = [
        # (t, base_push, dorsal_crest, flare_elbow)
        (0.335, 0.0070, 0.0075, 0.005),   # elbow rim (flares slightly over elbow)
        (0.390, 0.0068, 0.0090, 0.000),   # upper forearm
        (0.460, 0.0065, 0.0085, 0.000),   # mid forearm
        (0.530, 0.0060, 0.0070, 0.000),   # lower forearm
        (0.592, 0.0058, 0.0050, 0.000),   # wrist cuff rim (meets gauntlet)
    ]
    nphi = 12
    g_out, g_in = [], []
    for k in range(nphi):
        phi = 2.0 * math.pi * k / nphi
        # Dorsal crest around phi = 0
        c_dorsal = max(0.0, math.cos(phi)) ** 2.2
        row_o, row_i = [], []
        for (t, bp, dc, fl) in t_specs:
            # Pointed dorsal elbow lip at t=0.335 and wrist peak at t=0.592
            t_adj = t
            if t < 0.35:
                t_adj -= 0.016 * c_dorsal
            elif t > 0.58:
                t_adj += 0.010 * c_dorsal
            h_out = bp + dc * c_dorsal + fl * c_dorsal
            h_in = 0.0028
            po, nrm = arm_surface(bvh, side, t_adj, phi, push=h_out)
            pi = po - nrm * max(h_out - h_in, 0.0030)
            row_o.append(po)
            row_i.append(pi)
        g_out.append(row_o)
        g_in.append(row_i)
    add_solid_grid(verts, faces, g_out, g_in, closed_u=True)

    # 2. Two sculpted layered chevron plates along the dorsal/outer forearm
    #    (cleanly proud of the vambrace shell so edges are crisp and unbroken)
    add_arm_chevron_plate(
        verts, faces, bvh, side,
        t0=0.345, t1=0.455, phi_span=math.radians(105.0),
        point_drop=0.026, ridge_push=0.0195, edge_push=0.0118,
        nu=7, nv=3, back_push=0.0065
    )
    add_arm_chevron_plate(
        verts, faces, bvh, side,
        t0=0.445, t1=0.555, phi_span=math.radians(95.0),
        point_drop=0.024, ridge_push=0.0175, edge_push=0.0108,
        nu=7, nv=3, back_push=0.0060
    )

    # 3. Three signature swept-back obsidian blade fins along the dorsal ridge
    #    (pointing back toward the elbow and flaring outward — saw-tooth outline)
    # Fin 1: tallest/longest elbow-sweeping fin
    add_forearm_fin(verts, faces, bvh, side,
                    t_base=0.410, t_tip=0.258, lift_tip=0.056,
                    width_base=0.044, thick_base=0.016, phi_off=0.0, nseg=4)
    # Fin 2: mid forearm stepped fin
    add_forearm_fin(verts, faces, bvh, side,
                    t_base=0.490, t_tip=0.358, lift_tip=0.044,
                    width_base=0.036, thick_base=0.014, phi_off=0.0, nseg=4)
    # Fin 3: lower forearm stepped fin
    add_forearm_fin(verts, faces, bvh, side,
                    t_base=0.555, t_tip=0.448, lift_tip=0.030,
                    width_base=0.028, thick_base=0.012, phi_off=0.0, nseg=3)

    name = "shadow_forearm_%s" % ("L" if side > 0 else "R")
    obj = io.mesh_object(name, verts, faces, "ARMOUR", smooth=True)
    su.recalc_normals(obj)
    io.set_preview_color(obj, ARMOUR_COLOR)
    return obj


# ------------------------------------------------------------------ armoured gauntlets

def rot_about(v, axis, ang):
    return (v * math.cos(ang) + axis.cross(v) * math.sin(ang)
            + axis * axis.dot(v) * (1.0 - math.cos(ang)))


def ring_pts(c, side_ax, up_ax, w, h, n=8, ex=2.4):
    pts = []
    for k in range(n):
        a = 2.0 * math.pi * k / n
        cs, sn = math.cos(a), math.sin(a)
        ps = math.copysign(abs(cs) ** (2.0 / ex), cs)
        pu = math.copysign(abs(sn) ** (2.0 / ex), sn)
        pts.append(c + side_ax * (w * ps) + up_ax * (h * pu))
    return pts


def add_gauntlet_finger(verts, faces, base, fa0, fu0, fs0, lens, rad, curl_deg, curl_sign=1.0):
    """Build one articulated armoured finger: inner glove core + 3 overlapping
    sculpted dorsal finger-segment armour plates (proximal, intermediate, distal).
    curl_sign ensures fingers always curl toward -fu (the palm) on both L and R hands.
    """
    fa, fu, fs = fa0.copy(), fu0.copy(), fs0.copy()
    pts = [base]
    frames = [(fa.copy(), fu.copy(), fs.copy())]
    p = base
    for j, L in enumerate(lens):
        ang = math.radians(curl_deg[j]) * curl_sign
        fa = rot_about(fa, fs, -ang)
        fu = rot_about(fu, fs, -ang)
        p = p + fa * L
        pts.append(p)
        frames.append((fa.copy(), fu.copy(), fs.copy()))

    # 1. Inner flexible glove tube (6-sided, clean low-poly)
    rings = []
    n_tube = 6
    for i in range(len(pts)):
        f_a, f_u, f_s = frames[i]
        if 0 < i < len(pts) - 1:
            _, f_u2, f_s2 = frames[i + 1]
            f_u = (f_u + f_u2).normalized()
            f_s = (f_s + f_s2).normalized()
        t = i / (len(pts) - 1)
        r = rad * (1.0 - 0.24 * t)
        rings.append(su.add_verts(verts, ring_pts(pts[i], f_s, f_u, r, r * 0.88, n=n_tube, ex=2.2)))
    # Rounded fingertip
    f_a, f_u, f_s = frames[-1]
    tip_c = pts[-1] + f_a * (rad * 0.55)
    rt = rad * 0.72 * 0.55
    rings.append(su.add_verts(verts, ring_pts(tip_c, f_s, f_u, rt, rt * 0.85, n=n_tube, ex=2.0)))
    for r0, r1 in zip(rings[:-1], rings[1:]):
        su.bridge(faces, r0, r1)
    su.cap_ladder(faces, rings[0], flip=True)
    su.cap_ladder(faces, rings[-1])

    # 2. Three distinct overlapping dorsal finger-segment armour plates (faceted obsidian caps)
    for j in range(3):
        p0, p1 = pts[j], pts[j + 1]
        f_a, f_u, f_s = frames[j + 1]
        seg_dir = (p1 - p0)
        seg_len = seg_dir.length
        seg_dir.normalize()
        r_seg = rad * (1.0 - 0.22 * (j / 3.0))
        # Slight overlap past the joint for armoured articulation
        s0 = p0 - seg_dir * 0.0025
        s1 = p1 + seg_dir * (0.0045 if j == 2 else 0.0025)
        w0 = r_seg * 1.18
        w1 = r_seg * (0.72 if j == 2 else 1.08)
        h_top = r_seg * 1.24
        h_mid = r_seg * 0.96
        h_bot = r_seg * 0.20

        # 5-point arched dorsal cross-section at base (s0) and tip (s1)
        def plate_cross(c_pt, w, ht, hm, hb):
            return [
                c_pt - f_s * w + f_u * hb,
                c_pt - f_s * (w * 0.65) + f_u * hm,
                c_pt + f_u * ht,
                c_pt + f_s * (w * 0.65) + f_u * hm,
                c_pt + f_s * w + f_u * hb,
            ]

        c0 = su.add_verts(verts, plate_cross(s0, w0, h_top, h_mid, h_bot))
        c1 = su.add_verts(verts, plate_cross(s1, w1, h_top * (0.82 if j == 2 else 0.96),
                                             h_mid * (0.75 if j == 2 else 0.95), h_bot))
        # Dorsal facets
        for k in range(4):
            faces.append((c0[k], c0[k + 1], c1[k + 1], c1[k]))
        # Underside closure of the plate
        faces.append((c0[4], c0[0], c1[0], c1[4]))
        # End caps
        faces.append((c0[0], c0[4], c0[3], c0[1]))
        faces.append((c0[1], c0[3], c0[2]))
        faces.append((c1[0], c1[1], c1[3], c1[4]))
        faces.append((c1[1], c1[2], c1[3]))


def build_gauntlet(side):
    """Build a complete neutral A-pose armoured gauntlet on side (+1=L, -1=R)."""
    verts, faces = [], []
    J, along, up, fwd = arm_frame(side)
    thumb_dir = fwd.copy()  # thumb is on the front (-Y) side in A-pose
    wrist = J + along * WRIST_T

    # 1. Armoured palm + wrist cuff (tucks cleanly under forearm bracer at s=-0.018)
    palm_rings_spec = [
        # (s_along, half_w, half_h)
        (-0.020, 0.029, 0.021),  # wrist cuff inside forearm bracer
        (0.000,  0.032, 0.020),  # wrist joint
        (0.032,  0.043, 0.020),  # mid palm
        (0.068,  0.047, 0.018),  # knuckle line
        (0.094,  0.045, 0.014),  # knuckle front edge
    ]
    palm_rings = []
    for (s, hw, hh) in palm_rings_spec:
        c = wrist + along * s
        palm_rings.append(su.add_verts(verts, ring_pts(c, thumb_dir, up, hw, hh, n=10, ex=2.8)))
    for r0, r1 in zip(palm_rings[:-1], palm_rings[1:]):
        su.bridge(faces, r0, r1)
    su.cap_ladder(faces, palm_rings[0], flip=True)
    su.cap_ladder(faces, palm_rings[-1])

    # 2. Sculpted dorsal metacarpal armour plate + pointed knuckle-guard crest
    #    Grid: nu=5 across width (little finger -> thumb), nv=4 along wrist -> knuckles
    g_out, g_in = [], []
    s_vals = [-0.006, 0.028, 0.066, 0.096]
    w_vals = [0.031, 0.042, 0.047, 0.044]
    h_vals = [0.020, 0.021, 0.020, 0.016]
    for i in range(5):
        u = i / 4.0
        w_frac = -1.0 + 2.0 * u  # -1 = little finger, +1 = thumb side
        c_mid = 1.0 - abs(w_frac)
        row_o, row_i = [], []
        for j in range(4):
            v = j / 3.0
            s = s_vals[j]
            # Pointed dorsal rim toward wrist (j=0) and pointed knuckle crest (j=3)
            if j == 0:
                s -= 0.012 * c_mid
            elif j == 3:
                s += 0.008 * c_mid
            x_off = w_vals[j] * w_frac * 1.04
            # Arched dorsal surface + raised central obsidian ridge + raised knuckle bar
            arch = h_vals[j] * (0.65 + 0.35 * (1.0 - w_frac * w_frac))
            ridge = 0.0055 * (c_mid ** 1.3) * (0.4 + 0.6 * math.sin(math.pi * v))
            knuckle_crest = 0.0050 if j == 2 else (0.0025 if j == 3 else 0.0)
            p_in = wrist + along * s + thumb_dir * x_off + up * (arch - 0.002)
            p_out = wrist + along * s + thumb_dir * x_off + up * (arch + 0.0045 + ridge + knuckle_crest)
            row_o.append(p_out)
            row_i.append(p_in)
        g_out.append(row_o)
        g_in.append(row_i)
    add_solid_grid(verts, faces, g_out, g_in, closed_u=False)

    # 3. Four articulated armoured fingers (neutral relaxed curl, matching stitch_shadow_front.jpg)
    fingers = [
        ("index",  +0.030, (0.040, 0.025, 0.021), 0.0092, +5.0),
        ("middle", +0.010, (0.044, 0.028, 0.022), 0.0094, +1.0),
        ("ring",   -0.010, (0.041, 0.026, 0.021), 0.0089, -4.0),
        ("little", -0.029, (0.032, 0.020, 0.018), 0.0080, -9.0),
    ]
    curl_relaxed = (16.0, 24.0, 16.0)
    knuckle = wrist + along * 0.092
    for (_, off, lens, rad, spread) in fingers:
        arch = -0.004 * (abs(off) / 0.03) ** 2
        base = knuckle + thumb_dir * off + up * arch - along * 0.006
        sp = math.radians(spread) * side
        fa = rot_about(along, up, sp)
        fs = rot_about(thumb_dir, up, sp)
        # Curl toward -up (palm): on side=+1 (along x thumb_dir) aligns with +up,
        # on side=-1 it flips, so curl_sign = side keeps both hands symmetric!
        add_gauntlet_finger(verts, faces, base, fa, up, fs, lens, rad, curl_relaxed, curl_sign=float(side))

    # 4. Armoured thumb
    tb = wrist + along * 0.020 + thumb_dir * 0.024 - up * 0.004
    t_fa = (along * 0.78 + thumb_dir * 0.44 - up * 0.24).normalized()
    t_fu = (up - t_fa * t_fa.dot(up)).normalized()
    # Axis perpendicular to (t_fa, t_fu) such that rot_about(t_fa, t_fs, -ang) curls toward -t_fu (palm)
    t_fs = t_fu.cross(t_fa).normalized()
    add_gauntlet_finger(verts, faces, tb, t_fa, t_fu, t_fs,
                        (0.040, 0.030, 0.024), 0.0112, (12.0, 18.0, 14.0), curl_sign=1.0)

    name = "shadow_gauntlet_%s" % ("L" if side > 0 else "R")
    obj = io.mesh_object(name, verts, faces, "ARMOUR", smooth=True)
    su.recalc_normals(obj)
    io.set_preview_color(obj, GAUNTLET_COLOR)

    # Store grip/socket hints for Stage 3c/5 (matching 04_hands.py convention)
    obj["socket_hand"] = list(wrist + along * 0.072 - up * 0.016)
    obj["socket_palm"] = list(wrist + along * 0.055 - up * 0.024)
    if side < 0:
        obj["grip_center"] = list(wrist + along * 0.072 - up * 0.016)
        obj["grip_axis"] = list(-thumb_dir)
        obj["blade_dir"] = list(-along)
        obj["blade_up"] = list(-thumb_dir)
    return obj


def main():
    io.check_opened_latest(CID)
    bvh = build_body_bvh()

    # Remove Stage 2 bare hand blocks (replaced cleanly by full armoured gauntlets)
    io.remove_objects_with_prefix("shadow_hand_")

    uaL = build_upper_arm(bvh, 1)
    uaR = build_upper_arm(bvh, -1)
    faL = build_forearm(bvh, 1)
    faR = build_forearm(bvh, -1)
    gL = build_gauntlet(1)
    gR = build_gauntlet(-1)

    def tc(o):
        return sum(max(len(p.vertices) - 2, 0) for p in o.data.polygons)

    print(f"shadow_upper_arm_L/R: {tc(uaL)} x 2 = {tc(uaL) + tc(uaR)} tris")
    print(f"shadow_forearm_L/R:   {tc(faL)} x 2 = {tc(faL) + tc(faR)} tris")
    print(f"shadow_gauntlet_L/R:  {tc(gL)} x 2 = {tc(gL) + tc(gR)} tris")
    io.save_next(CID, __file__, "upper-arm guards, forearm bracers with fins, and armoured gauntlets")


if __name__ == "__main__":
    main()
