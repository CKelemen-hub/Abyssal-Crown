"""Shadow Stage 3b, step 10: detailed layered spiked shoulder pauldrons
(shadow_pauldron_L, shadow_pauldron_R).

Run on the latest version:
  blender --background art/characters/shadow/blender/shadow_v###.blend \
      --python art/characters/shadow/scripts/10_shoulders.py

Replaces the Stage 2 shoulder blocks (shadow_pauldron_L/R and
shadow_pauldron_spike_L/R) with clean, closed low-to-mid-poly sculpted
armour pauldrons (no SUBSURF/SOLIDIFY modifiers; cage == evaluated).

Design reference: art/characters/shadow/reference/stitch_shadow_turnaround.jpg
(FRONT, BACK, SIDE, DETAIL) and stitch_shadow_front/back/left/right.jpg.
- 3 overlapping sculpted curved lames with central dorsal crest and pointed
  obsidian rims.
- Bold upward-and-outward curved wing-spike rising from the top lame
  (tip ~|x|=0.305, z=1.655, clear of collar and head).
- Crisp inner collar-side corner ridge visible in front & back views.
- Budget (shadow-tech.md 1.7): ~2,000 tris total (~1,000 per side).
"""

import bpy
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
ARMOUR_COLOR = (0.34, 0.33, 0.40, 1.0)

SHOULDER = Vector((0.178, 0.0, 1.497))  # joint from 02_body.py
AXIS_DEG = 32.0                         # blends shoulder line into 45-deg A-pose arm


def add_solid_grid_plate(verts, faces, grid_outer, grid_inner):
    """Create a closed solid plate from matching nu x nv outer and inner grids."""
    nu = len(grid_outer)
    nv = len(grid_outer[0])
    out_idx, in_idx = [], []
    for i in range(nu):
        orow, irow = [], []
        for j in range(nv):
            orow.append(len(verts))
            verts.append(grid_outer[i][j])
            irow.append(len(verts))
            verts.append(grid_inner[i][j])
        out_idx.append(orow)
        in_idx.append(irow)

    # Outer faces
    for i in range(nu - 1):
        for j in range(nv - 1):
            faces.append((out_idx[i][j], out_idx[i + 1][j],
                          out_idx[i + 1][j + 1], out_idx[i][j + 1]))
    # Inner faces (reversed)
    for i in range(nu - 1):
        for j in range(nv - 1):
            faces.append((in_idx[i][j], in_idx[i][j + 1],
                          in_idx[i + 1][j + 1], in_idx[i + 1][j]))
    # Rim walls
    for i in range(nu - 1):
        faces.append((out_idx[i][0], in_idx[i][0], in_idx[i + 1][0], out_idx[i + 1][0]))
        faces.append((out_idx[i + 1][nv - 1], in_idx[i + 1][nv - 1],
                      in_idx[i][nv - 1], out_idx[i][nv - 1]))
    for j in range(nv - 1):
        faces.append((out_idx[0][j + 1], in_idx[0][j + 1], in_idx[0][j], out_idx[0][j]))
        faces.append((out_idx[nu - 1][j], in_idx[nu - 1][j],
                      in_idx[nu - 1][j + 1], out_idx[nu - 1][j + 1]))


def add_pauldron_lame(verts, faces, side, t0, t1, r_in, r_out, psi_max,
                      thick_mid, thick_edge, crest_height, point_drop,
                      side_flare=0.0, inner_rise=0.0, ni=10, nj=4):
    """Build one sculpted overlapping curved pauldron lame wrapped around the
    shoulder/deltoid axis.
    """
    ca, sa = math.cos(math.radians(AXIS_DEG)), math.sin(math.radians(AXIS_DEG))
    a = Vector((side * ca, 0.0, -sa))    # outward & down along upper arm
    up = Vector((side * sa, 0.0, ca))    # top/dorsal normal of shoulder
    fwd = Vector((0.0, -1.0, 0.0))       # front (-Y)
    J = Vector((side * SHOULDER.x, SHOULDER.y, SHOULDER.z))

    grid_out, grid_in = [], []
    for i in range(ni + 1):
        u = i / ni  # 0..1 from back (-psi_max) to front (+psi_max)
        psi = -psi_max + 2.0 * psi_max * u
        pr = math.radians(psi)
        # Central ridge factor (peaks sharply at psi = 0)
        c_ridge = max(0.0, 1.0 - abs(psi) / 38.0) ** 1.4
        # Secondary shoulder-corner points around psi = +/-52 deg
        c_side = max(
            max(0.0, 1.0 - abs(abs(psi) - 54.0) / 24.0) ** 1.5,
            0.0
        )
        # Lower edge dips into a sharp central chevron point + subtle side points
        t_end = t1 + point_drop * c_ridge + (point_drop * 0.35) * c_side
        # Upper edge rises slightly near inner crest (for top lame collar corner)
        t_start = t0 - inner_rise * (max(0.0, 1.0 - abs(psi) / 50.0) ** 1.3)

        rad_dir = (up * math.cos(pr) + fwd * math.sin(pr)).normalized()
        row_o, row_i = [], []
        for j in range(nj + 1):
            v = j / nj  # 0 = inner/upper rim, 1 = outer/lower rim
            t = t_start + (t_end - t_start) * v
            # Smooth domed radius profile along t
            R = r_in + (r_out - r_in) * (v ** 0.85)
            # Slight arch in middle of lame so it feels forged, not cylindrical
            R += 0.006 * math.sin(math.pi * v)
            # Raised central spine crest + outer edge flare
            R += crest_height * c_ridge * (0.35 + 0.65 * v)
            R += side_flare * c_ridge * (v ** 2.2)
            # Slightly tighter front/back so side view hugs the deltoid cleanly
            depth_trim = 0.008 * (math.sin(pr) ** 2)
            R -= depth_trim

            # Thickness: thicker at crest & middle, bevelled at edges
            eu = math.sin(math.pi * u) ** 0.45
            ev = math.sin(math.pi * v) ** 0.45
            th = thick_edge + (thick_mid - thick_edge) * max(eu * ev, c_ridge * 0.7)

            p_in = J + a * t + rad_dir * R
            p_out = p_in + rad_dir * th
            # Subtle upward curl at inner collar-side corner of Lame 1
            if inner_rise > 0.0 and v < 0.35:
                lift = inner_rise * 0.75 * ((0.35 - v) / 0.35) ** 1.4 * (0.4 + 0.6 * c_ridge)
                p_out = p_out + Vector((0.0, 0.0, lift))
                p_in = p_in + Vector((0.0, 0.0, lift * 0.85))

            row_o.append(p_out)
            row_i.append(p_in)
        grid_out.append(row_o)
        grid_in.append(row_i)

    add_solid_grid_plate(verts, faces, grid_out, grid_in)


def add_curved_spike(verts, faces, side, pts4, width, thick, nseg=6, nring=6):
    """Build a crisp faceted curved blade spike (low-poly diamond/lens cross-section)."""
    p0, p1, p2, p3 = [Vector((side * p[0], p[1], p[2])) for p in pts4]
    rings = []
    for k in range(nseg):
        s = k / nseg
        p = su.cubic(p0, p1, p2, p3, s)
        tan = su.cubic_tan(p0, p1, p2, p3, s)
        # Front/back is the thin thickness direction (Y) so the spike reads broad from front/back
        thin = Vector((0.0, -1.0, 0.0))
        thin = (thin - tan * thin.dot(tan)).normalized()
        wide = tan.cross(thin).normalized()
        w = (width * 0.5) * ((1.0 - s) ** 0.85)
        h = (thick * 0.5) * max((1.0 - s) ** 0.75, 0.14)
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


def build_pauldron(side):
    verts, faces = [], []

    # Lame 1 (top main cap): covers shoulder top from collar side out over deltoid
    add_pauldron_lame(
        verts, faces, side,
        t0=-0.056, t1=0.044,
        r_in=0.068, r_out=0.094,
        psi_max=96.0,
        thick_mid=0.0115, thick_edge=0.0050,
        crest_height=0.013, point_drop=0.024,
        side_flare=0.008, inner_rise=0.020,
        ni=10, nj=4,
    )

    # Lame 2 (mid deltoid shell): overlaps under Lame 1, steps cleanly down
    add_pauldron_lame(
        verts, faces, side,
        t0=0.016, t1=0.094,
        r_in=0.080, r_out=0.086,
        psi_max=88.0,
        thick_mid=0.0105, thick_edge=0.0045,
        crest_height=0.011, point_drop=0.022,
        side_flare=0.010, inner_rise=0.0,
        ni=10, nj=3,
    )

    # Lame 3 (lower deltoid shell): overlaps under Lame 2, tapers toward bicep guard
    add_pauldron_lame(
        verts, faces, side,
        t0=0.064, t1=0.142,
        r_in=0.072, r_out=0.072,
        psi_max=80.0,
        thick_mid=0.0095, thick_edge=0.0042,
        crest_height=0.009, point_drop=0.020,
        side_flare=0.006, inner_rise=0.0,
        ni=8, nj=3,
    )

    # Main dramatic sweeping upward wing-spike (rooted inside Lame 1's outer crest)
    # Matches stitch_shadow_front.jpg & stitch_shadow_back.jpg silhouette
    main_spike_pts = [
        (0.200, 0.000, 1.548),
        (0.244, 0.000, 1.568),
        (0.282, 0.002, 1.608),
        (0.308, 0.004, 1.660),
    ]
    add_curved_spike(verts, faces, side, main_spike_pts, width=0.064, thick=0.026, nseg=6, nring=6)

    # Secondary smaller stepped outer winglet on Lame 2 (adds layered obsidian silhouette)
    sub_spike_pts = [
        (0.245, 0.000, 1.495),
        (0.278, 0.000, 1.498),
        (0.304, 0.001, 1.512),
        (0.324, 0.002, 1.532),
    ]
    add_curved_spike(verts, faces, side, sub_spike_pts, width=0.036, thick=0.018, nseg=4, nring=6)

    name = "shadow_pauldron_%s" % ("L" if side > 0 else "R")
    obj = io.mesh_object(name, verts, faces, "ARMOUR", smooth=True)
    su.recalc_normals(obj)
    io.set_preview_color(obj, ARMOUR_COLOR)
    return obj


def main():
    io.check_opened_latest(CID)
    # Cleanly remove Stage 2 pauldron and pauldron_spike blocks
    io.remove_objects_with_prefix("shadow_pauldron")
    pL = build_pauldron(1)
    pR = build_pauldron(-1)
    tL = sum(max(len(p.vertices) - 2, 0) for p in pL.data.polygons)
    tR = sum(max(len(p.vertices) - 2, 0) for p in pR.data.polygons)
    print(f"shadow_pauldron_L: {tL} tris, {len(pL.data.vertices)} verts")
    print(f"shadow_pauldron_R: {tR} tris, {len(pR.data.vertices)} verts")
    io.save_next(CID, __file__, "detailed layered spiked shoulder pauldrons replacing Stage 2 blocks")


if __name__ == "__main__":
    main()
