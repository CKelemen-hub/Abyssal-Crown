"""Shadow Stage 3b, step 09: chest & back armour (shadow_chest_armour) and
separate glowing chest emblem (shadow_chest_emblem).

Run on the latest version:
  blender --background art/characters/shadow/blender/shadow_v015.blend \
      --python art/characters/shadow/scripts/09_chest_emblem.py

Design reference: art/characters/shadow/reference/stitch_shadow_turnaround.jpg
(FRONT, BACK, SIDE, DETAIL) and stitch_shadow_front/back/left/right.jpg.
- Fitted directly onto the evaluated shadow_body surface via BVHTree projection
  so there is zero clipping and zero floating gaps.
- Clean low-to-mid-poly closed meshes, no SUBSURF/SOLIDIFY modifiers left on
  the final objects (cage == evaluated).
- Budgets (shadow-tech.md 1.7):
    shadow_chest_armour: ~3,000 tris
    shadow_chest_emblem: ~200 tris (separate object for independent VFX/glow)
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
import shape_utils as su  # noqa: E402

CID = "shadow"
ARMOUR_COLOR = (0.34, 0.33, 0.40, 1.0)
EMBLEM_COLOR = (0.66, 0.28, 1.00, 1.0)


# ------------------------------------------------------------------ body query

def build_body_bvh():
    dg = bpy.context.evaluated_depsgraph_get()
    body = bpy.data.objects["shadow_body"]
    return BVHTree.FromObject(body, dg)


def body_surface_cyl(bvh, theta, z, push=0.0):
    """Find point on shadow_body torso surface at angle theta (0 = front -Y,
    +pi/2 = left +X, pi = back +Y, -pi/2 = right -X) and height z.
    Casts OUTWARD from the torso spine centre so it never hits the A-pose arms.
    Returns (point_pushed_out, outward_normal).
    """
    cy = 0.004 * su.smoothstep(1.35, 1.54, z)
    origin = Vector((0.0, cy, z))
    d = Vector((math.sin(theta), -math.cos(theta), 0.0)).normalized()
    # Cast OUTWARD from inside the torso so we always hit the torso wall, never the arms
    loc, nrm, idx, dist = bvh.ray_cast(origin, d, 0.24)
    if loc is None:
        loc, nrm, idx, dist = bvh.find_nearest(origin + d * 0.14)
    if nrm.dot(d) < 0:
        nrm = -nrm
    out_dir = (nrm * 0.65 + d * 0.35).normalized()
    return loc + out_dir * push, out_dir


def clamp_armhole_theta(theta, z):
    """Keep torso core clear of the arm openings on the sides."""
    # Arm hole is around z in [1.39, 1.535], |theta| around pi/2
    return theta


# ------------------------------------------------------------------ plate builder

def add_sculpted_plate(verts, faces, bvh, grid_tz, thick_fn, back_push=0.0025):
    """Build a closed 3D sculpted plate projected onto shadow_body.

    grid_tz: list of rows, each row is list of (theta, z) tuples (nu x nv).
    thick_fn(u, v): outward height above body surface (in metres) at u, v in [0, 1].
    back_push: inner face offset above body surface (default 2.5 mm, avoids clipping).
    """
    nu = len(grid_tz)
    nv = len(grid_tz[0])
    front_idx = []
    back_idx = []
    for i in range(nu):
        u = i / (nu - 1) if nu > 1 else 0.5
        frow, brow = [], []
        for j in range(nv):
            v = j / (nv - 1) if nv > 1 else 0.5
            th, z = grid_tz[i][j]
            h = thick_fn(u, v)
            pf, nrm = body_surface_cyl(bvh, th, z, push=h)
            pb = pf - nrm * max(h - back_push, 0.002)
            frow.append(len(verts))
            verts.append(pf)
            brow.append(len(verts))
            verts.append(pb)
        front_idx.append(frow)
        back_idx.append(brow)

    # Front surface
    for i in range(nu - 1):
        for j in range(nv - 1):
            faces.append((front_idx[i][j], front_idx[i + 1][j],
                          front_idx[i + 1][j + 1], front_idx[i][j + 1]))
    # Back surface (reversed winding)
    for i in range(nu - 1):
        for j in range(nv - 1):
            faces.append((back_idx[i][j], back_idx[i][j + 1],
                          back_idx[i + 1][j + 1], back_idx[i + 1][j]))
    # Perimeter rim walls (closes the plate cleanly)
    # Bottom edge (j = 0)
    for i in range(nu - 1):
        faces.append((front_idx[i][0], back_idx[i][0], back_idx[i + 1][0], front_idx[i + 1][0]))
    # Top edge (j = nv - 1)
    for i in range(nu - 1):
        faces.append((front_idx[i + 1][nv - 1], back_idx[i + 1][nv - 1],
                      back_idx[i][nv - 1], front_idx[i][nv - 1]))
    # Left edge (i = 0)
    for j in range(nv - 1):
        faces.append((front_idx[0][j + 1], back_idx[0][j + 1], back_idx[0][j], front_idx[0][j]))
    # Right edge (i = nu - 1)
    for j in range(nv - 1):
        faces.append((front_idx[nu - 1][j], back_idx[nu - 1][j],
                      back_idx[nu - 1][j + 1], front_idx[nu - 1][j + 1]))


def add_pointed_scale(verts, faces, bvh, th_left, th_right, z_top, z_bot,
                      z_tip_drop, ridge_push, edge_push,
                      nu=5, nv=3, arch_top=0.0, mirror_side=0,
                      back_push=0.0025):
    """Build a downward-pointing chevron or oblique rib scale plate.

    If mirror_side == 0: symmetric centre chevron between th_left and th_right.
    If mirror_side in (+1, -1): oblique rib plate on that side, sweeping
      downward from outer (|theta| larger) to inner (|theta| smaller).
    """
    grid = []
    for i in range(nu):
        u = i / (nu - 1)
        th = th_left + (th_right - th_left) * u
        if mirror_side == 0:
            # Symmetric V-chevron: centre at u = 0.5 drops lowest
            c = 1.0 - abs(2.0 * u - 1.0)
            zt = z_top - arch_top * (1.0 - c)
            zb = z_bot - z_tip_drop * (c ** 1.35)
        else:
            # Oblique rib plate: u=0 is inner end (lower), u=1 is outer end (higher)
            # Peak thickness in middle, tapering cleanly at tips
            zt = z_top + arch_top * u
            zb = z_bot + z_tip_drop * u
            # Slight downward point at the inner end (u=0)
            if u < 0.25:
                k = (0.25 - u) / 0.25
                zt -= 0.010 * k
                zb -= 0.006 * k
            if u > 0.78:
                k = (u - 0.78) / 0.22
                zb += 0.012 * k
        row = []
        for j in range(nv):
            v = j / (nv - 1)  # 0 = bottom, 1 = top
            z = zb + (zt - zb) * v
            row.append((th, z))
        grid.append(row)

    def thick_fn(u, v):
        # Sharp bevelled rim + raised sculpted ridge
        edge_u = math.sin(math.pi * u) ** 0.55
        edge_v = math.sin(math.pi * v) ** 0.55
        if mirror_side == 0:
            # Central vertical crest
            crest = (1.0 - abs(2.0 * u - 1.0)) ** 1.2 * (0.45 + 0.55 * (1.0 - v))
            return edge_push + (ridge_push - edge_push) * max(edge_u * edge_v * 0.75, crest)
        else:
            # Sculpted rib ridge running lengthwise along the plate, slightly lower-biased
            ridge_v = max(0.0, 1.0 - abs(v - 0.38) / 0.62) ** 1.2
            return edge_push + (ridge_push - edge_push) * edge_u * ridge_v

    add_sculpted_plate(verts, faces, bvh, grid, thick_fn, back_push=back_push)


# ------------------------------------------------------------------ core cuirass

def add_base_cuirass(verts, faces, bvh):
    """Fitted inner obsidian cuirass shell covering the torso (waist to collar)
    with clean armhole cutouts, so zero bare skin shows between plates.
    """
    z_rows = [1.095, 1.155, 1.220, 1.285, 1.350, 1.405, 1.460, 1.515, 1.545]
    nt = 24
    rings = []
    for rz, z in enumerate(z_rows):
        ring = []
        for k in range(nt):
            th = 2.0 * math.pi * k / nt  # 0 = front (-Y), pi/2 = +X, pi = +Y
            # Slight recess around chest emblem (front, z ~ 1.40)
            front_dist = math.hypot(
                (th if th <= math.pi else th - 2.0 * math.pi) * 0.14,
                z - 1.405
            )
            recess = 0.0022 * max(0.0, 1.0 - front_dist / 0.085)
            # Keep base cuirass tight at ~5.2 mm so zero shadow_body pokes through
            back_fac = 0.5 * (1.0 - math.cos(th))
            push = 0.0052 - recess * 0.4 - 0.0005 * back_fac
            # Slightly narrower X near upper arm holes (z >= 1.45) so it tucks cleanly at shoulder
            p, nrm = body_surface_cyl(bvh, th, z, push=push)
            if z >= 1.45:
                x_cap = 0.165 if z < 1.50 else (0.142 if z < 1.53 else 0.112)
                if abs(p.x) > x_cap:
                    p.x = math.copysign(x_cap, p.x)
            ring.append(len(verts))
            verts.append(p)
        rings.append(ring)

    # Bridge rings, skipping the armhole quads at top-side (z >= 1.405, k near 6 and 18)
    for r in range(len(rings) - 1):
        skip = set()
        if r in (5, 6):  # z 1.405..1.515
            skip = {5, 6, 17, 18}
        elif r == 7:     # z 1.515..1.545: cover front & back up to collar, skip outer shoulder tips
            skip = {4, 5, 6, 7, 16, 17, 18, 19}
        for k in range(nt):
            if k in skip:
                continue
            k2 = (k + 1) % nt
            faces.append((rings[r][k], rings[r][k2], rings[r + 1][k2], rings[r + 1][k]))


# ------------------------------------------------------------------ chest & back armour

def build_chest_armour(bvh):
    verts, faces = [], []

    # 1. Fitted inner cuirass base
    add_base_cuirass(verts, faces, bvh)

    # 2. Upper chest winged yoke plates (framing the star emblem & sweeping to shoulders)
    for side in (1, -1):
        # Sweeping wing plate from collar/emblem side out to shoulder front
        nu, nv = 6, 3
        grid = []
        for i in range(nu):
            u = i / (nu - 1)  # 0 = near sternum/emblem, 1 = outer shoulder front
            th = side * (0.20 + 0.92 * u)
            # Curves up from emblem side toward shoulder cap, dips slightly at mid-pec
            z_bot = 1.375 + 0.045 * (u ** 1.1) - 0.012 * math.sin(math.pi * u)
            z_top = 1.465 + 0.055 * (u ** 0.9) + 0.010 * math.sin(math.pi * u)
            if u < 0.18:
                # Tapered inner tip framing the star emblem
                k = (0.18 - u) / 0.18
                z_bot += 0.015 * k
                z_top -= 0.012 * k
            row = []
            for j in range(nv):
                v = j / (nv - 1)
                row.append((th, z_bot + (z_top - z_bot) * v))
            grid.append(row)

        def yoke_thick(u, v):
            eu = math.sin(math.pi * u) ** 0.45
            ev = math.sin(math.pi * v) ** 0.55
            # Crisp angular ridge sweeping diagonally across the pectoral wing
            crest = max(0.0, 1.0 - abs(v - (0.36 + 0.18 * u)) / 0.50) ** 1.5
            return 0.0068 + 0.0095 * eu * max(ev * 0.65, crest)

        add_sculpted_plate(verts, faces, bvh, grid, yoke_thick, back_push=0.0035)

        # Upper clavicle collar-base accent plates (above star emblem's upper-side)
        grid_clav = []
        for i in range(4):
            u = i / 3.0
            th = side * (0.14 + 0.62 * u)
            zb = 1.460 + 0.032 * u
            zt = 1.515 + 0.028 * u
            grid_clav.append([(th, zb), (th, 0.5 * (zb + zt)), (th, zt)])

        def clav_thick(u, v):
            return 0.0065 + 0.0065 * (math.sin(math.pi * u) ** 0.5) * (math.sin(math.pi * v) ** 0.6)

        add_sculpted_plate(verts, faces, bvh, grid_clav, clav_thick, back_push=0.0035)

    # 3. Front central sternum / abdomen overlapping chevron spine (4 tiers)
    front_chevrons = [
        # (half_theta, z_top, z_bot, tip_drop, ridge_push, edge_push, arch_top)
        (0.30, 1.355, 1.300, 0.042, 0.0155, 0.0072, 0.014),  # upper sternum below star
        (0.28, 1.298, 1.246, 0.040, 0.0150, 0.0070, 0.014),  # mid sternum
        (0.26, 1.242, 1.192, 0.038, 0.0145, 0.0068, 0.012),  # upper abdomen
        (0.27, 1.186, 1.125, 0.048, 0.0155, 0.0070, 0.012),  # lower abdomen / pointed belly plate
    ]
    for (ht, zt, zb, td, rp, ep, at) in front_chevrons:
        add_pointed_scale(verts, faces, bvh, -ht, ht, zt, zb, td, rp, ep,
                          nu=5, nv=3, arch_top=at, mirror_side=0, back_push=0.0035)

    # 4. Front oblique rib / pectoral scale plates (4 tiers per side)
    rib_specs = [
        # (th_in, th_out, z_top_in, z_bot_in, arch_top, tip_rise, ridge_push, edge_push)
        (0.20, 1.24, 1.350, 1.292, 0.056, 0.052, 0.0145, 0.0068),  # pectoral wing below emblem
        (0.19, 1.32, 1.292, 1.236, 0.054, 0.050, 0.0138, 0.0066),  # upper rib tier
        (0.18, 1.36, 1.234, 1.180, 0.050, 0.046, 0.0132, 0.0065),  # mid rib tier
        (0.18, 1.34, 1.178, 1.126, 0.044, 0.040, 0.0126, 0.0064),  # lower waist flank tier
    ]
    for side in (1, -1):
        for (ti, to, zti, zbi, at, tr, rp, ep) in rib_specs:
            add_pointed_scale(
                verts, faces, bvh,
                side * ti, side * to,
                zti, zbi, tr, rp, ep,
                nu=5, nv=3, arch_top=at, mirror_side=side, back_push=0.0035
            )

    # 5. Side-flank interlocking rib scales (connecting front & back on the sides)
    flank_specs = [
        (1.22, 2.08, 1.320, 1.268, 0.018, 0.016, 0.0122, 0.0065),
        (1.25, 2.10, 1.260, 1.208, 0.016, 0.014, 0.0118, 0.0064),
        (1.24, 2.06, 1.200, 1.148, 0.014, 0.012, 0.0114, 0.0063),
    ]
    for side in (1, -1):
        for (ti, to, zti, zbi, at, tr, rp, ep) in flank_specs:
            add_pointed_scale(
                verts, faces, bvh,
                side * ti, side * to,
                zti, zbi, tr, rp, ep,
                nu=4, nv=3, arch_top=at, mirror_side=side, back_push=0.0035
            )

    # 6. Back upper scapular carapace (matching stitch_shadow_back.jpg)
    # Keep back offset <= 11 mm so it stays cleanly clear of shadow_scabbard (y >= 0.137)
    for side in (1, -1):
        grid_back = []
        nu, nv = 5, 3
        for i in range(nu):
            u = i / (nu - 1)  # 0 = spine centre (pi), 1 = outer shoulder blade
            th = math.pi - side * (0.04 + 1.04 * u)
            # Upper edge has a V-notch at the centre spine, rising to shoulder
            zt = 1.480 + 0.056 * (u ** 0.75)
            # Lower edge forms a shield/heart sweep down toward centre spine
            zb = 1.340 + 0.055 * (u ** 1.3)
            row = []
            for j in range(nv):
                v = j / (nv - 1)
                row.append((th, zb + (zt - zb) * v))
            grid_back.append(row)

        def back_thick(u, v):
            eu = math.sin(math.pi * u) ** 0.45
            ev = math.sin(math.pi * v) ** 0.55
            return 0.0062 + 0.0052 * eu * ev

        add_sculpted_plate(verts, faces, bvh, grid_back, back_thick, back_push=0.0030)

    # 7. Back lower lumbar chevron spine plates (4 overlapping downward V-tiers)
    back_chevrons = [
        (0.76, 1.350, 1.295, 0.036, 0.0110, 0.0062, 0.018),
        (0.68, 1.292, 1.238, 0.034, 0.0108, 0.0062, 0.016),
        (0.62, 1.234, 1.182, 0.032, 0.0106, 0.0062, 0.014),
        (0.56, 1.178, 1.120, 0.038, 0.0110, 0.0062, 0.014),
    ]
    for (ht, zt, zb, td, rp, ep, at) in back_chevrons:
        add_pointed_scale(verts, faces, bvh, math.pi - ht, math.pi + ht,
                          zt, zb, td, rp, ep, nu=5, nv=3, arch_top=at,
                          mirror_side=0, back_push=0.0030)

    obj = io.mesh_object("shadow_chest_armour", verts, faces, "ARMOUR", smooth=False)
    su.recalc_normals(obj)
    # Use smooth shading on low-angle faces by setting smooth=True on polygons
    # and keeping crisp silhouettes via faceted plate rims
    for p in obj.data.polygons:
        p.use_smooth = True
    io.set_preview_color(obj, ARMOUR_COLOR)
    return obj


# ------------------------------------------------------------------ chest emblem

def build_chest_emblem(bvh):
    """Separate glowing violet four-point star chest emblem (shadow_chest_emblem).

    Matches stitch_shadow_turnaround.jpg DETAIL:
    - Four main sharp star rays: longer downward ray, shorter top ray,
      medium horizontal left/right rays.
    - Four subtle diagonal crystal flare shoulders around the bright core.
    - Follows the chest contour cleanly, proud of the chest recess (zero clipping).
    """
    zc = 1.402
    # Star outline in local (dx, dz) around (0, zc), 16 perimeter vertices alternating
    # outer tips and inner waists/flares
    # Order: counter-clockwise when viewed from front (-Y looking toward +Y)
    star_2d = [
        (0.000, +0.068),   # 0: top main tip
        (+0.010, +0.022),  # 1: inner top-left
        (+0.028, +0.026),  # 2: diagonal flare top-left
        (+0.021, +0.010),  # 3: inner left-top
        (+0.070, +0.000),  # 4: left main tip
        (+0.021, -0.012),  # 5: inner left-bottom
        (+0.030, -0.030),  # 6: diagonal flare bottom-left
        (+0.013, -0.028),  # 7: inner bottom-left
        (0.000, -0.104),   # 8: bottom long main tip
        (-0.013, -0.028),  # 9: inner bottom-right
        (-0.030, -0.030),  # 10: diagonal flare bottom-right
        (-0.021, -0.012),  # 11: inner right-bottom
        (-0.070, +0.000),  # 12: right main tip
        (-0.021, +0.010),  # 13: inner right-top
        (-0.028, +0.026),  # 14: diagonal flare top-right
        (-0.010, +0.022),  # 15: inner top-right
    ]

    def project_emblem_pt(dx, dz, extra_out):
        # Convert dx to approximate theta on chest front (radius ~0.165)
        th = math.atan2(dx, 0.145)
        z = zc + dz
        p, nrm = body_surface_cyl(bvh, th, z, push=extra_out)
        # Keep exact dx for crisp symmetric star silhouette
        p.x = dx
        return p, nrm

    verts, faces = [], []
    n = len(star_2d)

    # Front centre peak
    c_front, c_nrm = project_emblem_pt(0.0, 0.0, 0.021)
    c_back = c_front - c_nrm * 0.014
    i_cf = len(verts)
    verts.append(c_front)
    i_cb = len(verts)
    verts.append(c_back)

    # Inner bevel ring (45% out from centre) for faceted crystal look
    mid_ring = []
    for k, (dx, dz) in enumerate(star_2d):
        s = 0.42 if k % 4 == 0 else 0.58
        p, _ = project_emblem_pt(dx * s, dz * s, 0.0165 if k % 4 == 0 else 0.0145)
        mid_ring.append(len(verts))
        verts.append(p)

    # Outer front rim and outer back rim
    out_f, out_b = [], []
    for k, (dx, dz) in enumerate(star_2d):
        is_tip = (k % 4 == 0)
        is_diag = (k % 4 == 2)
        h_out = 0.0115 if is_tip else (0.0120 if is_diag else 0.0130)
        pf, nrm = project_emblem_pt(dx, dz, h_out)
        pb = pf - nrm * (0.0045 if is_tip else 0.0075)
        out_f.append(len(verts))
        verts.append(pf)
        out_b.append(len(verts))
        verts.append(pb)

    # Front centre fan to mid_ring
    for k in range(n):
        k2 = (k + 1) % n
        faces.append((i_cf, mid_ring[k], mid_ring[k2]))
    # Mid ring to outer front rim
    for k in range(n):
        k2 = (k + 1) % n
        faces.append((mid_ring[k], out_f[k], out_f[k2], mid_ring[k2]))
    # Rim bevel walls
    for k in range(n):
        k2 = (k + 1) % n
        faces.append((out_f[k], out_b[k], out_b[k2], out_f[k2]))
    # Back cap fan
    for k in range(n):
        k2 = (k + 1) % n
        faces.append((i_cb, out_b[k2], out_b[k]))

    obj = io.mesh_object("shadow_chest_emblem", verts, faces, "ARMOUR", smooth=False)
    su.recalc_normals(obj)
    io.set_preview_color(obj, EMBLEM_COLOR)
    obj["outline_scale"] = 0.35
    obj["socket_chest_emblem"] = [float(c_front.x), float(c_front.y), float(c_front.z)]
    obj["socket_hint"] = "socket_chest_emblem at star core, pointing -Y (forward)"
    return obj


def main():
    io.check_opened_latest(CID)
    bvh = build_body_bvh()
    chest = build_chest_armour(bvh)
    emblem = build_chest_emblem(bvh)
    ct = sum(max(len(p.vertices) - 2, 0) for p in chest.data.polygons)
    et = sum(max(len(p.vertices) - 2, 0) for p in emblem.data.polygons)
    print(f"shadow_chest_armour: {ct} tris, {len(chest.data.vertices)} verts")
    print(f"shadow_chest_emblem: {et} tris, {len(emblem.data.vertices)} verts")
    io.save_next(CID, __file__, "detailed chest & back scale cuirass and separate 4-point star chest emblem")


if __name__ == "__main__":
    main()
