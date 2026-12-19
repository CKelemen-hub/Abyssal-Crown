"""Shadow Stage 3c, step 14: armoured thigh/knee/shin greaves
(shadow_leg_armour_L/R) and armoured sabaton boots (shadow_boot_L/R, zero subsurf).

Run on the latest version:
  blender --background art/characters/shadow/blender/shadow_v025.blend \
      --python art/characters/shadow/scripts/14_legs_boots.py

Design reference: art/characters/shadow/reference/stitch_shadow_turnaround.jpg
(FRONT, BACK, SIDE) and stitch_shadow_front/back/left/right.jpg.
- Leg armour is projected outward from the leg axis (HIP -> KNEE -> ANKLE)
  onto shadow_body via BVHTree, guaranteeing zero clipping and zero gaps.
- Thighs: 3 overlapping diagonal obsidian scale plates on outer/front thigh
  (leaving flexible dark trousers at inner thigh/crotch).
- Knees: bold faceted diamond poleyn with sharp upward-pointing crest/horn.
- Shins: sculpted greaves with sharp front ridge wrapping shin & calf down
  into the boot ankle cuff.
- Boots: sleek armoured sabatons with flat sole, overlapping faceted instep
  & pointed obsidian toe-cap (replaces Stage 2 subsurf boot blocks).
- Budgets (shadow-tech.md 1.7):
    Thighs + knees + shins + boots (2): ~3,600 tris total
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
BOOT_COLOR = (0.30, 0.29, 0.36, 1.0)

HIP = (0.095, 0.000, 0.960)
KNEE = (0.100, -0.006, 0.510)
ANKLE = (0.110, 0.012, 0.085)


def lerp(a, b, t):
    return a + (b - a) * t


def leg_axis(side, z):
    if z >= KNEE[2]:
        t = (HIP[2] - z) / (HIP[2] - KNEE[2])
        cx, cy = lerp(HIP[0], KNEE[0], t), lerp(HIP[1], KNEE[1], t)
    else:
        t = (KNEE[2] - z) / (KNEE[2] - ANKLE[2])
        cx, cy = lerp(KNEE[0], ANKLE[0], t), lerp(KNEE[1], ANKLE[1], t)
    return Vector((side * cx, cy, z))


def build_body_bvh():
    dg = bpy.context.evaluated_depsgraph_get()
    body = bpy.data.objects["shadow_body"]
    return BVHTree.FromObject(body, dg)


def leg_surface(bvh, side, z, phi, push=0.0):
    """Raycast OUTWARD from the leg axis at height z and azimuth phi
    (0 = front -Y, +pi/2 = outer side, pi = back +Y, -pi/2 = inner side).
    """
    ctr = leg_axis(side, z)
    d = Vector((side * math.sin(phi), -math.cos(phi), 0.0)).normalized()
    loc, nrm, idx, dist = bvh.ray_cast(ctr, d, 0.16)
    if loc is None:
        loc, nrm, idx, dist = bvh.find_nearest(ctr + d * 0.05)
    if nrm.dot(d) < 0:
        nrm = -nrm
    out_dir = (nrm * 0.45 + d * 0.55).normalized()
    return loc + out_dir * push, out_dir


def add_solid_grid(verts, faces, grid_out, grid_in, closed_u=False):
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
    for i in range(u_count):
        i2 = (i + 1) % nu
        faces.append((oi[i][0], ii[i][0], ii[i2][0], oi[i2][0]))
        faces.append((oi[i2][nv - 1], ii[i2][nv - 1], ii[i][nv - 1], oi[i][nv - 1]))
    if not closed_u:
        for j in range(nv - 1):
            faces.append((oi[0][j + 1], ii[0][j + 1], ii[0][j], oi[0][j]))
            faces.append((oi[nu - 1][j], ii[nu - 1][j], ii[nu - 1][j + 1], oi[nu - 1][j + 1]))


# ------------------------------------------------------------------ leg armour

def add_thigh_scale(verts, faces, bvh, side, z_top, z_bot, tip_drop,
                    phi_in, phi_out, ridge_push, edge_push, nu=7, nv=3):
    """Sculpted diagonal/chevron obsidian thigh plate wrapping front-outer thigh."""
    go, gi = [], []
    for i in range(nu):
        u = i / (nu - 1)
        phi = phi_in + (phi_out - phi_in) * u
        # Peak downward chevron point slightly toward front-outer (u ~ 0.35)
        c = max(0.0, 1.0 - abs(u - 0.35) / 0.65) ** 1.3
        # Slight upward sweep toward outer hip (u=1)
        zt = z_top + 0.032 * u
        zb = z_bot + 0.026 * u - tip_drop * c
        ro, ri = [], []
        for j in range(nv):
            v = j / (nv - 1)  # 0 = bottom, 1 = top
            z = zb + (zt - zb) * v
            eu = math.sin(math.pi * u) ** 0.5
            ev = math.sin(math.pi * v) ** 0.5
            crest = (c ** 1.2) * (0.45 + 0.55 * (1.0 - v))
            h = edge_push + (ridge_push - edge_push) * max(eu * ev * 0.75, crest)
            po, nrm = leg_surface(bvh, side, z, phi, push=h)
            pi = po - nrm * max(h - 0.0028, 0.0030)
            ro.append(po)
            ri.append(pi)
        go.append(ro)
        gi.append(ri)
    if side < 0:
        go = go[::-1]
        gi = gi[::-1]
    add_solid_grid(verts, faces, go, gi, closed_u=False)


def add_knee_guard(verts, faces, bvh, side):
    """Bold diamond-shaped faceted obsidian knee poleyn with sharp upward horn crest."""
    go, gi = [], []
    nu, nv = 7, 4
    phi_span = math.radians(78.0)
    z_mid = 0.512
    for i in range(nu):
        u = i / (nu - 1)
        phi = -phi_span + 2.0 * phi_span * u
        c = 1.0 - abs(2.0 * u - 1.0)  # peaks at front centre (phi=0)
        # Tall upward diamond horn (+8.5 cm at centre) + lower diamond point (-6.5 cm)
        z_top = z_mid + 0.020 + 0.072 * (c ** 1.35)
        z_bot = z_mid - 0.018 - 0.052 * (c ** 1.35)
        ro, ri = [], []
        for j in range(nv):
            v = j / (nv - 1)  # 0 = bottom tip, 1 = top horn tip
            z = z_bot + (z_top - z_bot) * v
            eu = math.sin(math.pi * u) ** 0.55
            ev = math.sin(math.pi * v) ** 0.55
            # Sharp central diamond ridge + proud upward-flaring horn tip
            ridge = (c ** 1.3) * (0.55 + 0.45 * math.sin(math.pi * v))
            horn_flare = 0.016 * (c ** 1.6) * (v ** 1.8)
            h = 0.0085 + 0.0145 * max(eu * ev * 0.7, ridge) + horn_flare
            po, nrm = leg_surface(bvh, side, z, phi, push=h)
            pi = po - nrm * max(h - 0.0040, 0.0050)
            ro.append(po)
            ri.append(pi)
        go.append(ro)
        gi.append(ri)
    if side < 0:
        go = go[::-1]
        gi = gi[::-1]
    add_solid_grid(verts, faces, go, gi, closed_u=False)


def add_greave(verts, faces, bvh, side):
    """Sleek sculpted obsidian shin & calf greave wrapping from below knee (0.475)
    down to the boot ankle cuff (0.115), with a sharp front shin ridge.
    """
    z_rows = [0.115, 0.195, 0.285, 0.375, 0.465]
    nphi = 12
    go, gi = [], []
    for k in range(nphi):
        phi = 2.0 * math.pi * k / nphi  # 0 = front shin, pi = back calf
        c_front = max(0.0, math.cos(phi)) ** 2.4
        c_back = max(0.0, -math.cos(phi)) ** 2.0
        ro, ri = [], []
        for j, z in enumerate(z_rows):
            # Upper rim rises slightly in front under knee guard and dips gently at back knee crease
            z_adj = z
            if j == len(z_rows) - 1:
                z_adj += 0.018 * c_front - 0.022 * c_back
            elif j == 0:
                z_adj -= 0.014 * c_front
            # Sharp vertical shin ridge along front + snug ankle taper
            ridge = 0.0125 * c_front * (0.65 + 0.35 * (j / (len(z_rows) - 1)))
            h_out = 0.0068 + ridge
            po, nrm = leg_surface(bvh, side, z_adj, phi, push=h_out)
            pi = po - nrm * max(h_out - 0.0025, 0.0032)
            ro.append(po)
            ri.append(pi)
        go.append(ro)
        gi.append(ri)
    if side < 0:
        go = go[::-1]
        gi = gi[::-1]
    add_solid_grid(verts, faces, go, gi, closed_u=True)

    # Front sculpted chevron shin plate overlay for crisp obsidian detail
    add_thigh_scale(
        verts, faces, bvh, side,
        z_top=0.435, z_bot=0.280, tip_drop=0.055,
        phi_in=-math.radians(48.0), phi_out=math.radians(52.0),
        ridge_push=0.0215, edge_push=0.0110, nu=5, nv=3
    )


def build_leg_armour(bvh, side):
    verts, faces = [], []
    # 3 overlapping diagonal thigh scale plates (outer & front thigh)
    add_thigh_scale(verts, faces, bvh, side, 0.855, 0.765, 0.042,
                    -math.radians(32.0), math.radians(122.0), 0.0140, 0.0068)
    add_thigh_scale(verts, faces, bvh, side, 0.768, 0.678, 0.042,
                    -math.radians(36.0), math.radians(118.0), 0.0135, 0.0066)
    add_thigh_scale(verts, faces, bvh, side, 0.680, 0.592, 0.040,
                    -math.radians(38.0), math.radians(112.0), 0.0130, 0.0064)
    # Diamond knee guard
    add_knee_guard(verts, faces, bvh, side)
    # Sculpted shin/calf greave
    add_greave(verts, faces, bvh, side)

    name = "shadow_leg_armour_%s" % ("L" if side > 0 else "R")
    obj = io.mesh_object(name, verts, faces, "ARMOUR", smooth=True)
    su.recalc_normals(obj)
    io.set_preview_color(obj, ARMOUR_COLOR)
    return obj


# ------------------------------------------------------------------ armoured sabaton boots

BOOT_SLICES = [
    # (z, y_heel, y_toe, half_w, toe_sharpness)
    (0.000, 0.066, -0.228, 0.048, 1.8),  # flat sole bottom
    (0.022, 0.069, -0.234, 0.051, 1.8),  # sole welt / pointed toe tip
    (0.048, 0.070, -0.205, 0.052, 1.9),  # toe cap slope
    (0.078, 0.065, -0.145, 0.048, 2.0),  # instep
    (0.108, 0.058, -0.076, 0.044, 2.2),  # ankle front
    (0.145, 0.055, -0.052, 0.043, 2.2),  # ankle cuff (tucks cleanly under greave)
]


def build_boot(side):
    verts, faces = [], []
    n = 12
    rings = []
    for (z, yh, yt, w, toe_ex) in BOOT_SLICES:
        cy = 0.5 * (yh + yt)
        half = 0.5 * (yh - yt)
        cx = side * (0.110 + (0.106 - 0.110) * min(z / 0.15, 1.0))
        pts = []
        for k in range(n):
            a = 2.0 * math.pi * k / n
            s, c = math.sin(a), math.cos(a)
            ex = toe_ex if c > 0 else 2.6
            # Subtle pointed front obsidian toe crest
            ridge = 0.008 * max(0.0, c) ** 3.0 if 0.015 < z < 0.095 else 0.0
            pts.append(Vector((cx + w * su.spow(s, 2.2),
                               cy - (half + ridge) * su.spow(c, ex), z)))
        rings.append(su.add_verts(verts, pts))
    for r0, r1 in zip(rings[:-1], rings[1:]):
        su.bridge(faces, r0, r1)
    su.cap_ladder(faces, rings[0], flip=True)
    su.cap_ladder(faces, rings[-1])

    # Armoured sabaton instep & toe-cap overlay plate (gives crisp obsidian silhouette)
    cx_base = side * 0.109
    go, gi = [], []
    plate_z = [
        (0.026, -0.236, 0.022),  # pointed toe tip
        (0.056, -0.190, 0.046),  # mid toe-cap
        (0.088, -0.125, 0.049),  # instep arch
        (0.122, -0.066, 0.046),  # ankle vamp
    ]
    for i in range(5):
        u = i / 4.0
        wf = -1.0 + 2.0 * u  # -1..+1 across foot width
        c = 1.0 - abs(wf)
        ro, ri = [], []
        for j, (pz, py, pw) in enumerate(plate_z):
            x = cx_base + pw * wf * 1.08
            # Slight downward drop along sides of the foot
            z_side = pz - 0.016 * (wf * wf) * (0.5 + 0.5 * (j / 3.0))
            y_side = py + 0.026 * (wf * wf)
            ridge = 0.008 * (c ** 1.4)
            po = Vector((x, y_side - ridge * 0.6, z_side + 0.006 + ridge))
            pi = Vector((x, y_side + 0.002, z_side - 0.002))
            ro.append(po)
            ri.append(pi)
        go.append(ro)
        gi.append(ri)
    add_solid_grid(verts, faces, go, gi, closed_u=False)

    name = "shadow_boot_%s" % ("L" if side > 0 else "R")
    obj = io.mesh_object(name, verts, faces, "OUTFIT", smooth=True)
    su.recalc_normals(obj)
    io.set_preview_color(obj, BOOT_COLOR)
    return obj


def main():
    io.check_opened_latest(CID)
    bvh = build_body_bvh()
    lL = build_leg_armour(bvh, 1)
    lR = build_leg_armour(bvh, -1)
    bL = build_boot(1)
    bR = build_boot(-1)
    tc = lambda o: sum(max(len(p.vertices) - 2, 0) for p in o.data.polygons)
    print(f"shadow_leg_armour_L/R: {tc(lL)} x 2 = {tc(lL) + tc(lR)} tris")
    print(f"shadow_boot_L/R:       {tc(bL)} x 2 = {tc(bL) + tc(bR)} tris")
    io.save_next(CID, __file__, "armoured thigh/knee/shin greaves and sabaton boots (no subsurf)")


if __name__ == "__main__":
    main()
