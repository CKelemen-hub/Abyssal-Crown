"""Storm Stage 3, step 10: crisp armour & outfit detail on left pauldron, forearm bracer
+ knuckle plates, shin guards, prayer beads + gold spacers + cord, gi lapel trim,
layered waist sash, and martial-arts shoes.

Run on storm_v009.blend:
  blender --background art/characters/storm/blender/storm_v009.blend \
      --python art/characters/storm/scripts/10_s3_armour_outfit_detail.py
Saves storm_v010.blend.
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

CID = "storm"

SHOULDER = Vector((0.188, 0.0, 1.495))
APOSE_DEG = 45.0


def rebuild_pauldron_L():
    """Layered 2-tier left shoulder guard with raised gold rim moldings and center ridge."""
    verts, faces = [], []
    ca, sa = math.cos(math.radians(APOSE_DEG)), math.sin(math.radians(APOSE_DEG))
    along = Vector((ca, 0.0, -sa))
    up = Vector((sa, 0.0, ca))
    fwd = Vector((0.0, -1.0, 0.0))

    tiers = [
        (-0.028, 0.108, 0.102, 0.096, 198.0, 0.036),
        (0.064, 0.198, 0.094, 0.088, 184.0, 0.014),
    ]
    for t0, t1, ru, rf, arc_deg, lift in tiers:
        nu, nv = 12, 6
        grid = []
        for j in range(nv):
            v = j / (nv - 1)
            t = t0 + (t1 - t0) * v
            # Raised rim bevel at upper (v=0) and lower (v=1) borders
            rim = 0.008 if j in (0, nv - 1) else 0.0
            flare = 1.0 + 0.17 * (1.0 - v) ** 2 + 0.11 * (v ** 2)
            c = SHOULDER + along * t + up * (lift * (1.0 - v) ** 1.5)
            row = []
            for i in range(nu):
                u = -0.5 + i / (nu - 1)
                ang = math.radians(u * arc_deg)
                # Subtle central armor ridge along ang == 0
                crest = 0.010 * max(1.0 - abs(2.2 * u), 0.0) ** 1.6
                p = c + up * ((ru * flare + rim + crest) * math.cos(ang)) + fwd * ((rf * flare + rim) * math.sin(ang))
                row.append(p)
            grid.append(su.add_verts(verts, row))
        for a, b in zip(grid[:-1], grid[1:]):
            su.bridge(faces, a, b, closed=False)

    obj = io.mesh_object("storm_pauldron_L", verts, faces, "ARMOUR")
    su.recalc_normals(obj)
    io.add_solidify(obj, 0.010, offset=1.0)
    io.set_preview_color(obj, (0.76, 0.62, 0.34, 1.0))
    return obj


def rebuild_bracer_L():
    """Sculpted forearm vambrace with gold cuff trims, elbow point, and gauntlet knuckle plates."""
    verts, faces = [], []
    ca, sa = math.cos(math.radians(APOSE_DEG)), math.sin(math.radians(APOSE_DEG))
    along = Vector((ca, 0.0, -sa))
    up = Vector((sa, 0.0, ca))
    fwd = Vector((0.0, -1.0, 0.0))

    # Vambrace with raised upper/lower gold cuff bands
    rows = [
        (0.280, 0.060, 0.058, 0.022, 0.005),   # flared elbow point cuff
        (0.305, 0.056, 0.055, 0.014, 0.000),
        (0.355, 0.053, 0.052, 0.008, 0.000),
        (0.430, 0.051, 0.050, 0.005, 0.000),
        (0.515, 0.043, 0.044, 0.003, 0.000),
        (0.575, 0.036, 0.041, 0.001, 0.000),
        (0.596, 0.039, 0.044, 0.002, 0.004),   # raised wrist cuff rim
    ]
    n_u = 14
    rings = []
    for t_, ru, rf, bump_up, rim in rows:
        c = SHOULDER + along * t_
        pts = []
        for k in range(n_u):
            th = 2.0 * math.pi * k / n_u
            cu, cf = math.cos(th), math.sin(th)
            ex_t = -bump_up * max(cu, 0.0) ** 2.0
            crest = 0.006 * max(cu, 0.0) ** 3.0
            p = (c + along * ex_t
                 + up * ((ru + rim + crest) * su.spow(cu, 2.2))
                 + fwd * ((rf + rim) * su.spow(cf, 2.2)))
            pts.append(p)
        rings.append(su.add_verts(verts, pts))
    for a, b in zip(rings[:-1], rings[1:]):
        su.bridge(faces, a, b, closed=True)

    # Armored gauntlet back-of-hand plate + 4 gold knuckle caps over storm_hand_L
    wrist = SHOULDER + along * 0.600
    g_rows = [
        (0.005, 0.034, 0.018),
        (0.045, 0.046, 0.021),
        (0.088, 0.046, 0.018),
    ]
    g_grid = []
    for ds, hw, h_up in g_rows:
        row = []
        for i in range(5):
            u = -1.0 + 2.0 * i / 4.0
            p = wrist + along * ds + fwd * (hw * u) + up * (h_up - 0.004 * (u * u))
            row.append(p)
        g_grid.append(su.add_verts(verts, row))
    for a, b in zip(g_grid[:-1], g_grid[1:]):
        su.bridge(faces, a, b, closed=False)

    obj = io.mesh_object("storm_bracer_L", verts, faces, "ARMOUR")
    su.recalc_normals(obj)
    io.add_solidify(obj, 0.007, offset=1.0)
    io.set_preview_color(obj, (0.78, 0.72, 0.50, 1.0))
    return obj


def rebuild_shin_guards():
    """Beveled shin guards with pointed diamond knee cap and raised vertical center ridge."""
    verts, faces = [], []
    KNEE = (0.104, -0.006, 0.510)
    ANKLE = (0.114, 0.012, 0.085)

    def leg_xy(z):
        t = (KNEE[2] - z) / (KNEE[2] - ANKLE[2])
        return KNEE[0] + (ANKLE[0] - KNEE[0]) * t, KNEE[1] + (ANKLE[1] - KNEE[1]) * t

    rows = [
        (0.535, 0.048, 0.073, 0.008),   # pointed knee diamond top
        (0.500, 0.065, 0.076, 0.010),   # knee rim flare
        (0.455, 0.064, 0.074, 0.006),
        (0.380, 0.061, 0.072, 0.006),
        (0.280, 0.052, 0.064, 0.005),
        (0.172, 0.046, 0.057, 0.006),   # ankle trim rim
    ]
    nu = 9
    for side in (1, -1):
        grid = []
        for ri, (z, hw, df, ridge) in enumerate(rows):
            cx, cy = leg_xy(z)
            cx *= side
            row = []
            for i in range(nu):
                u = -0.5 + i / (nu - 1)
                ang = math.radians(u * 136.0)
                z_peak = 0.022 * (1.0 - abs(2.0 * u)) if ri == 0 else 0.0
                # Raised vertical front shin ridge along u == 0
                rd = ridge * max(1.0 - abs(3.0 * u), 0.0) ** 1.4
                px = cx + side * hw * math.sin(ang)
                py = cy - (df + rd) * math.cos(ang)
                row.append((px, py, z + z_peak))
            grid.append(su.add_verts(verts, row))
        for a, b in zip(grid[:-1], grid[1:]):
            su.bridge(faces, a, b, closed=False)

    obj = io.mesh_object("storm_shin_guards", verts, faces, "ARMOUR")
    su.recalc_normals(obj)
    io.add_solidify(obj, 0.0065, offset=1.0)
    io.set_preview_color(obj, (0.74, 0.60, 0.32, 1.0))
    return obj


def rebuild_beads_with_spacers():
    """12 purple prayer beads + 12 gold spacer discs + connecting cord."""
    bm = bmesh.new()
    n_beads = 12
    bead_r = 0.036
    rx, ry_f, ry_b = 0.205, 0.142, 0.156

    def bead_pos(th):
        sx, co = math.sin(th), math.cos(th)
        ry = ry_f if co >= 0 else ry_b
        bx = rx * su.spow(sx, 2.2)
        by = 0.004 - ry * su.spow(co, 2.2)
        bz = 1.005 - 0.038 * max(co, 0.0) ** 1.6
        return Vector((bx, by, bz))

    for i in range(n_beads):
        th = 2.0 * math.pi * (i + 0.5) / n_beads
        p = bead_pos(th)
        ret = bmesh.ops.create_uvsphere(bm, u_segments=12, v_segments=8, radius=bead_r)
        bmesh.ops.translate(bm, verts=ret["verts"], vec=p)

        # Gold spacer disc between bead i and bead i+1
        th_mid = 2.0 * math.pi * (i + 1.0) / n_beads
        pm = bead_pos(th_mid)
        tan = (bead_pos(th_mid + 0.08) - bead_pos(th_mid - 0.08)).normalized()
        ax_a = Vector((0, 0, 1))
        ax_b = tan.cross(ax_a).normalized()
        ax_a = ax_b.cross(tan).normalized()
        # Small bevelled disc ring
        r_prev = None
        first_r = None
        for ds, rad in ((-0.006, 0.015), (0.0, 0.020), (0.006, 0.015)):
            pts = su.ring(pm + tan * ds, ax_a, ax_b, rad, rad, n=8, ex=2.0)
            rv = [bm.verts.new(pt) for pt in pts]
            if r_prev is None:
                first_r = rv
            else:
                for k in range(8):
                    bm.faces.new((r_prev[k], r_prev[(k + 1) % 8], rv[(k + 1) % 8], rv[k]))
            r_prev = rv
        bm.faces.new(first_r[::-1])
        bm.faces.new(r_prev)

    # Connecting cord loop threading all beads
    n_cord = 36
    cord_rings = []
    for i in range(n_cord):
        th = 2.0 * math.pi * i / n_cord
        p = bead_pos(th)
        tan = (bead_pos(th + 0.05) - bead_pos(th - 0.05)).normalized()
        ax_a = Vector((0, 0, 1))
        ax_b = tan.cross(ax_a).normalized()
        ax_a = ax_b.cross(tan).normalized()
        pts = su.ring(p, ax_a, ax_b, 0.007, 0.007, n=6, ex=2.0)
        cord_rings.append([bm.verts.new(pt) for pt in pts])
    for i in range(n_cord):
        r0, r1 = cord_rings[i], cord_rings[(i + 1) % n_cord]
        for k in range(6):
            bm.faces.new((r0[k], r0[(k + 1) % 6], r1[(k + 1) % 6], r1[k]))

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new("storm_beads")
    bm.to_mesh(me)
    bm.free()
    io.remove_object("storm_beads")
    beads = bpy.data.objects.new("storm_beads", me)
    io.ensure_collection("ACCESSORIES").objects.link(beads)
    for p in me.polygons:
        p.use_smooth = True
    io.set_preview_color(beads, (0.36, 0.24, 0.58, 1.0))
    return beads


def rebuild_sash_and_shoes():
    """Layered wrapped obi sash with folds + detailed martial-arts shoes with sole rim & instep strap."""
    # 1. Layered obi sash
    verts, faces = [], []
    n_u = 24
    s_rows = [
        (0.992, 0.177, 0.108, 0.124, 0.004, 2.3, 0.000),
        (1.028, 0.171, 0.112, 0.119, 0.003, 2.3, 0.005),  # fold ridge
        (1.064, 0.163, 0.108, 0.113, 0.002, 2.3, 0.000),
        (1.100, 0.155, 0.110, 0.105, 0.001, 2.3, 0.005),  # upper fold ridge
        (1.136, 0.149, 0.104, 0.098, 0.000, 2.3, 0.000),
        (1.168, 0.151, 0.105, 0.096, 0.000, 2.3, 0.003),  # top edge trim
    ]
    rings = []
    for z, w, df, db, cy, ex, fold in s_rows:
        pts = []
        for k in range(n_u):
            th = 2.0 * math.pi * k / n_u
            sx, co = math.sin(th), math.cos(th)
            d = df if co >= 0 else db
            pts.append(((w + fold) * su.spow(sx, ex), cy - (d + fold) * su.spow(co, ex), z))
        rings.append(su.add_verts(verts, pts))
    for a, b in zip(rings[:-1], rings[1:]):
        su.bridge(faces, a, b, closed=True)
    sash = io.mesh_object("storm_sash", verts, faces, "OUTFIT")
    su.recalc_normals(sash)
    io.add_solidify(sash, 0.008, offset=1.0)
    io.set_preview_color(sash, (0.28, 0.22, 0.48, 1.0))

    # 2. Detailed martial-arts shoes (grounded at Z = 0.0, sculpted sole welt, instep ridge, flared collar)
    sv, sf = [], []
    BOOT = [
        (0.000, 0.048, -0.158, 0.074, 2.6),   # flat grounded sole
        (0.016, 0.052, -0.170, 0.078, 2.7),   # sculpted sole welt rim
        (0.026, 0.048, -0.162, 0.074, 2.5),   # inset above sole
        (0.052, 0.047, -0.148, 0.072, 2.4),   # vamp
        (0.078, 0.045, -0.098, 0.066, 2.3),   # instep strap ridge
        (0.105, 0.042, -0.068, 0.060, 2.2),   # ankle
        (0.142, 0.046, -0.056, 0.058, 2.2),   # cuff lower
        (0.172, 0.053, -0.064, 0.064, 2.2),   # flared ankle collar top
    ]
    nu = 14
    for side in (1, -1):
        cx = side * 0.114
        rings = []
        for ri, (z, w, yf, yb, ex) in enumerate(BOOT):
            cy = 0.5 * (yf + yb)
            d = 0.5 * (yb - yf)
            pts = []
            for k in range(nu):
                th = 2.0 * math.pi * k / nu
                sx, co = math.sin(th), math.cos(th)
                # Subtle V-flare at front & back of ankle cuff top
                z_off = 0.012 * abs(co) if ri == len(BOOT) - 1 else 0.0
                pts.append((cx + side * w * su.spow(sx, ex), cy - d * su.spow(co, ex), z + z_off))
            rings.append(su.add_verts(sv, pts))
        for a, b in zip(rings[:-1], rings[1:]):
            su.bridge(sf, a, b, closed=True)
        su.cap_ladder(sf, rings[0], flip=True)
        su.cap_ladder(sf, rings[-1], flip=False)

    shoes = io.mesh_object("storm_shoes", sv, sf, "OUTFIT")
    su.recalc_normals(shoes)
    io.set_preview_color(shoes, (0.24, 0.22, 0.22, 1.0))
    return sash, shoes


def main():
    io.check_opened_latest(CID)
    rebuild_pauldron_L()
    rebuild_bracer_L()
    rebuild_shin_guards()
    rebuild_beads_with_spacers()
    rebuild_sash_and_shoes()
    io.save_next(CID, __file__, "S3: beveled pauldron, vambrace+gauntlet, shin guards, beads+spacers+cord, folded sash, detailed shoes")


main()
