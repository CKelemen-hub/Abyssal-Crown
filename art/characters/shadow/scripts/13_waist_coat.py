"""Shadow Stage 3c, step 13: layered waist & hip armour (shadow_belt) and
draped jagged split coat tails (shadow_coat, zero subsurf/solidify bloat).

Run on the latest version:
  blender --background art/characters/shadow/blender/shadow_v024.blend \
      --python art/characters/shadow/scripts/13_waist_coat.py

Design reference: art/characters/shadow/reference/stitch_shadow_turnaround.jpg
(FRONT, BACK, SIDE) and stitch_shadow_front/back/left/right.jpg.
- shadow_belt: sculpted waist cinch band, sharp pointed front obsidian belly
  buckle + back lumbar V-buckle, and 2 overlapping angled hip/tasset plates
  per side flaring cleanly over the coat top.
- shadow_coat: 6 draped, flaring split dark-violet coat tail panels (open in
  front, sweeping wide at sides and behind legs) with subtle vertical cloth
  folds and a dramatic jagged tattered hem, built directly as closed ~7 mm
  thick low-poly panels (replaces the 18,624-tri Stage 2 coat block).
- Budgets (shadow-tech.md 1.7):
    shadow_belt: ~1,500 tris
    shadow_coat: ~2,800 tris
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
COAT_COLOR = (0.32, 0.28, 0.40, 1.0)

COAT_CY = 0.004
# Coat silhouette profile: (z, half-width, front-depth, back-depth)
COAT_PROFILE = [
    (1.130, 0.146, 0.095, 0.090),
    (1.040, 0.168, 0.100, 0.112),
    (0.940, 0.194, 0.108, 0.132),
    (0.780, 0.232, 0.132, 0.166),
    (0.600, 0.278, 0.160, 0.208),
    (0.420, 0.326, 0.188, 0.252),
    (0.240, 0.365, 0.210, 0.285),
]


def coat_at(phi_deg, z):
    """Point on coat surface at azimuth phi_deg (0 = front -Y, +90 = left +X, 180 = back +Y)."""
    for (z0, w0, f0, b0), (z1, w1, f1, b1) in zip(COAT_PROFILE[:-1], COAT_PROFILE[1:]):
        if z1 <= z <= z0:
            t = (z0 - z) / (z0 - z1)
            t = t * t * (3.0 - 2.0 * t) if z0 > 0.90 else t
            W = w0 + (w1 - w0) * t
            Df = f0 + (f1 - f0) * t
            Db = b0 + (b1 - b0) * t
            break
    else:
        W, Df, Db = COAT_PROFILE[-1][1:]
    pr = math.radians(phi_deg)
    s, c = math.sin(pr), math.cos(pr)
    D = Df if c >= 0 else Db
    return Vector((W * su.spow(s, 2.2), COAT_CY - D * su.spow(c, 2.2), z))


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


# ------------------------------------------------------------------ waist belt & hip tassets

def build_belt():
    verts, faces = [], []

    # 1. Sculpted waist cinch band (z ~ 1.075 to 1.132, slight V-dip front & back)
    n = 24
    g_out, g_in = [], []
    for k in range(n):
        phi = 360.0 * k / n
        pr = math.radians(phi)
        # Subtle V-dip at front (cos=1) and back (cos=-1)
        dip = 0.024 * (abs(math.cos(pr)) ** 2.2)
        z_bot = 1.078 - dip
        z_top = 1.132 - dip * 0.45
        row_o, row_i = [], []
        for j, frac in enumerate((0.0, 0.5, 1.0)):
            z = z_bot + (z_top - z_bot) * frac
            p = coat_at(phi, min(max(z, 0.90), 1.130))
            rad = Vector((p.x, p.y - COAT_CY, 0.0)).normalized()
            # Raised central belt ridge at frac=0.5
            bulge = 0.008 if j == 1 else 0.004
            p_in = Vector((p.x, p.y, z)) + rad * 0.002
            p_out = Vector((p.x, p.y, z)) + rad * (0.011 + bulge)
            row_o.append(p_out)
            row_i.append(p_in)
        g_out.append(row_o)
        g_in.append(row_i)
    add_solid_grid(verts, faces, g_out, g_in, closed_u=True)

    # 2. Front pointed obsidian belly/buckle crest (diamond chevron plate)
    def add_centre_buckle(center_phi, z_top, z_bot, tip_drop, half_span_deg,
                          ridge_out, edge_out):
        go, gi = [], []
        nu, nv = 5, 3
        for i in range(nu):
            u = i / (nu - 1)
            phi = center_phi + (-half_span_deg + 2.0 * half_span_deg * u)
            c = 1.0 - abs(2.0 * u - 1.0)
            zt = z_top - 0.014 * (1.0 - c)
            zb = z_bot - tip_drop * (c ** 1.25)
            ro, ri = [], []
            for j in range(nv):
                v = j / (nv - 1)  # 0=bot, 1=top
                z = zb + (zt - zb) * v
                p = coat_at(phi, min(max(z, 0.90), 1.130))
                rad = Vector((p.x, p.y - COAT_CY, 0.0)).normalized()
                crest = (c ** 1.3) * (0.55 + 0.45 * math.sin(math.pi * v))
                eu = math.sin(math.pi * u) ** 0.5
                ev = math.sin(math.pi * v) ** 0.5
                h = edge_out + (ridge_out - edge_out) * max(eu * ev * 0.7, crest)
                ro.append(Vector((p.x, p.y, z)) + rad * h)
                ri.append(Vector((p.x, p.y, z)) + rad * (edge_out - 0.004))
            go.append(ro)
            gi.append(ri)
        add_solid_grid(verts, faces, go, gi, closed_u=False)

    # Front belly buckle (dramatic downward obsidian chevron)
    add_centre_buckle(0.0, z_top=1.148, z_bot=1.055, tip_drop=0.092,
                      half_span_deg=28.0, ridge_out=0.029, edge_out=0.016)
    # Back lumbar V-buckle (tighter for scabbard clearance)
    add_centre_buckle(180.0, z_top=1.138, z_bot=1.055, tip_drop=0.068,
                      half_span_deg=26.0, ridge_out=0.020, edge_out=0.012)

    # 3. Layered angled hip/tasset plates (2 overlapping plates per side)
    # Matches stitch_shadow_front.jpg, back.jpg, and left/right.jpg
    tasset_specs = [
        # (phi0, phi1, z_top_front, z_top_back, z_bot_front, z_bot_back, tip_drop, out_base, out_flare)
        (26.0, 118.0, 1.125, 1.110, 0.945, 0.900, 0.085, 0.014, 0.022),  # upper/front-outer hip plate
        (68.0, 162.0, 1.115, 1.105, 0.905, 0.895, 0.075, 0.010, 0.016),  # lower/back-outer hip plate
    ]
    for side in (1, -1):
        for (p0, p1, ztf, ztb, zbf, zbb, drop, ob, ofl) in tasset_specs:
            go, gi = [], []
            nu, nv = 6, 3
            for i in range(nu):
                u = i / (nu - 1)
                phi = p0 + (p1 - p0) * u
                # Pointed leaf/diamond crest peaking around u = 0.45
                c = max(0.0, 1.0 - abs(u - 0.45) / 0.55) ** 1.3
                zt = ztf + (ztb - ztf) * u
                zb = zbf + (zbb - zbf) * u - drop * c
                ro, ri = [], []
                for j in range(nv):
                    v = j / (nv - 1)  # 0 = bottom tip, 1 = top at waist
                    z = zb + (zt - zb) * v
                    p = coat_at(phi, min(max(z, 0.78), 1.130))
                    rad = Vector((p.x, p.y - COAT_CY, 0.0)).normalized()
                    # Flared outward toward lower hem to sit cleanly over coat top
                    flare = ofl * ((1.0 - v) ** 1.1)
                    crest = 0.008 * c * (0.4 + 0.6 * (1.0 - v))
                    po = Vector((p.x, p.y, z)) + rad * (ob + flare + crest)
                    pi = Vector((p.x, p.y, z)) + rad * (ob + flare - 0.006)
                    po.x *= side
                    pi.x *= side
                    ro.append(po)
                    ri.append(pi)
                go.append(ro)
                gi.append(ri)
            if side < 0:
                go = go[::-1]
                gi = gi[::-1]
            add_solid_grid(verts, faces, go, gi, closed_u=False)

    obj = io.mesh_object("shadow_belt", verts, faces, "ARMOUR", smooth=True)
    su.recalc_normals(obj)
    io.set_preview_color(obj, ARMOUR_COLOR)
    return obj


# ------------------------------------------------------------------ draped jagged coat tails

# 6 panels (3 per side: front-flank, outer-side, back), open in front (|phi| < 34 deg)
# Each hem list has sharp jagged flame-torn points matching stitch_shadow_turnaround.jpg
COAT_PANELS = [
    ("front", 34.0, 82.0, 0.000, [
        (0.00, 0.54), (0.18, 0.36), (0.34, 0.48),
        (0.55, 0.30), (0.76, 0.44), (1.00, 0.38),
    ]),
    ("side", 76.0, 132.0, 0.008, [
        (0.00, 0.42), (0.20, 0.25), (0.42, 0.43),
        (0.66, 0.27), (0.84, 0.42), (1.00, 0.36),
    ]),
    ("back", 126.0, 178.0, 0.000, [
        (0.00, 0.40), (0.22, 0.28), (0.46, 0.44),
        (0.70, 0.30), (0.88, 0.43), (1.00, 0.35),
    ]),
]


def hem_height(points, u):
    for (u0, h0), (u1, h1) in zip(points[:-1], points[1:]):
        if u0 <= u <= u1:
            return h0 + (h1 - h0) * (u - u0) / (u1 - u0)
    return points[-1][1]


def build_coat():
    verts, faces = [], []
    nu, nv = 10, 6
    z_top = 1.095
    thick = 0.0075

    for side in (1, -1):
        for p_idx, (_, a0, a1, off, hem) in enumerate(COAT_PANELS):
            go, gi = [], []
            for i in range(nu + 1):
                u = i / nu
                phi = a0 + (a1 - a0) * u
                zh = hem_height(hem, u)
                ro, ri = [], []
                for j in range(nv + 1):
                    v = j / nv  # 0 = waist top, 1 = jagged hem
                    z = z_top + (zh - z_top) * v
                    p = coat_at(phi, z)
                    rad = Vector((p.x, p.y - COAT_CY, 0.0)).normalized()
                    # Gentle natural cloth pleat waves growing toward the hem
                    fold = 0.012 * (v ** 1.4) * math.sin(2.0 * math.pi * u + p_idx * 1.1)
                    # Subtle outward flare on side panels matching dramatic X-silhouette
                    flare = (0.016 if p_idx == 1 else 0.006) * (v ** 1.6)
                    po = p + rad * (off * min(v * 3.0, 1.0) + fold + flare + thick * 0.5)
                    pi = p + rad * (off * min(v * 3.0, 1.0) + fold + flare - thick * 0.5)
                    po.x *= side
                    pi.x *= side
                    ro.append(po)
                    ri.append(pi)
                go.append(ro)
                gi.append(ri)
            if side < 0:
                go = go[::-1]
                gi = gi[::-1]
            add_solid_grid(verts, faces, go, gi, closed_u=False)

    obj = io.mesh_object("shadow_coat", verts, faces, "OUTFIT", smooth=True)
    su.recalc_normals(obj)
    io.set_preview_color(obj, COAT_COLOR)
    return obj


def main():
    io.check_opened_latest(CID)
    belt = build_belt()
    coat = build_coat()
    tc = lambda o: sum(max(len(p.vertices) - 2, 0) for p in o.data.polygons)
    print(f"shadow_belt: {tc(belt)} tris, {len(belt.data.vertices)} verts")
    print(f"shadow_coat: {tc(coat)} tris, {len(coat.data.vertices)} verts")
    io.save_next(CID, __file__, "layered waist/hip tasset armour and draped jagged split coat tails (no subsurf)")


if __name__ == "__main__":
    main()
