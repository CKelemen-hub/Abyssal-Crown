"""Storm Stage 2, step 06: left pauldron, left forearm bracer, shin guards,
and glowing dragon-scale right arm energy shell (storm_arm_shell).

Run on the latest version:
  blender --background art/characters/storm/blender/storm_v005.blend \
      --python art/characters/storm/scripts/06_armour_dragon_arm.py
Saves storm_v006.blend.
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

CID = "storm"

SHOULDER = Vector((0.188, 0.0, 1.495))
APOSE_DEG = 45.0


def build_pauldron_L():
    """Layered dark-navy & gold left shoulder guard with flared upper rim."""
    verts, faces = [], []
    ca, sa = math.cos(math.radians(APOSE_DEG)), math.sin(math.radians(APOSE_DEG))
    along = Vector((ca, 0.0, -sa))
    up = Vector((sa, 0.0, ca))
    fwd = Vector((0.0, -1.0, 0.0))

    # Two overlapping curved armor tiers draping over the left deltoid
    tiers = [
        # (t_start, t_end, r_u, r_f, arc_deg, lift_top)
        (-0.025, 0.105, 0.100, 0.094, 195.0, 0.032),   # upper flared tier
        (0.065, 0.195, 0.092, 0.086, 180.0, 0.012),    # lower overlapping tier
    ]
    for t0, t1, ru, rf, arc_deg, lift in tiers:
        nu = 10
        nv = 5
        grid = []
        for j in range(nv):
            v = j / (nv - 1)
            t = t0 + (t1 - t0) * v
            # Flare outward at upper inner lip and lower outer rim
            flare = 1.0 + 0.16 * (1.0 - v) ** 2 + 0.10 * (v ** 2)
            c = SHOULDER + along * t + up * (lift * (1.0 - v) ** 1.5)
            row = []
            for i in range(nu):
                u = -0.5 + i / (nu - 1)
                ang = math.radians(u * arc_deg)
                # ang = 0 is straight up/out along 'up'
                p = c + up * (ru * flare * math.cos(ang)) + fwd * (rf * flare * math.sin(ang))
                row.append(p)
            grid.append(su.add_verts(verts, row))
        for a, b in zip(grid[:-1], grid[1:]):
            su.bridge(faces, a, b, closed=False)

    obj = io.mesh_object("storm_pauldron_L", verts, faces, "ARMOUR")
    su.recalc_normals(obj)
    io.add_solidify(obj, 0.010, offset=1.0)
    io.set_preview_color(obj, (0.76, 0.62, 0.34, 1.0))
    return obj


def build_bracer_L():
    """Sculpted silver-and-gold left forearm bracer with flared elbow point."""
    verts, faces = [], []
    ca, sa = math.cos(math.radians(APOSE_DEG)), math.sin(math.radians(APOSE_DEG))
    along = Vector((ca, 0.0, -sa))
    up = Vector((sa, 0.0, ca))
    fwd = Vector((0.0, -1.0, 0.0))

    # Wraps forearm from elbow (t = 0.29) to wrist (t = 0.595)
    rows = [
        (0.285, 0.056, 0.054, 0.016),   # flared elbow point on outer/up side
        (0.345, 0.052, 0.052, 0.008),
        (0.425, 0.050, 0.049, 0.004),
        (0.510, 0.042, 0.043, 0.002),
        (0.592, 0.034, 0.039, 0.000),   # wrist cuff
    ]
    n_u = 12
    rings = []
    for t_, ru, rf, bump_up in rows:
        c = SHOULDER + along * t_
        pts = []
        for k in range(n_u):
            th = 2.0 * math.pi * k / n_u
            cu, cf = math.cos(th), math.sin(th)
            # Outer/top elbow point extension
            ex_t = -bump_up * max(cu, 0.0) ** 2.0
            p = (c + along * ex_t
                 + up * (ru * su.spow(cu, 2.2))
                 + fwd * (rf * su.spow(cf, 2.2)))
            pts.append(p)
        rings.append(su.add_verts(verts, pts))
    for a, b in zip(rings[:-1], rings[1:]):
        su.bridge(faces, a, b, closed=True)

    obj = io.mesh_object("storm_bracer_L", verts, faces, "ARMOUR")
    su.recalc_normals(obj)
    io.add_solidify(obj, 0.007, offset=1.0)
    io.set_preview_color(obj, (0.78, 0.72, 0.52, 1.0))
    return obj


def build_shin_guards():
    """Sleek bronze/gold-trimmed shin guard plates down the front of each shin."""
    verts, faces = [], []
    KNEE = (0.104, -0.006, 0.510)
    ANKLE = (0.114, 0.012, 0.085)

    def leg_xy(z):
        t = (KNEE[2] - z) / (KNEE[2] - ANKLE[2])
        return KNEE[0] + (ANKLE[0] - KNEE[0]) * t, KNEE[1] + (ANKLE[1] - KNEE[1]) * t

    rows = [
        (0.528, 0.054, 0.070),   # pointed knee cap top
        (0.495, 0.062, 0.072),
        (0.410, 0.062, 0.072),
        (0.300, 0.052, 0.064),
        (0.175, 0.044, 0.054),
    ]
    nu = 7
    for side in (1, -1):
        grid = []
        for ri, (z, hw, df) in enumerate(rows):
            cx, cy = leg_xy(z)
            cx *= side
            row = []
            for i in range(nu):
                u = -0.5 + i / (nu - 1)
                ang = math.radians(u * 130.0)
                # Pointed knee cap peak in front center
                z_peak = 0.018 * (1.0 - abs(2.0 * u)) if ri == 0 else 0.0
                px = cx + side * hw * math.sin(ang)
                py = cy - df * math.cos(ang)
                row.append((px, py, z + z_peak))
            grid.append(su.add_verts(verts, row))
        for a, b in zip(grid[:-1], grid[1:]):
            su.bridge(faces, a, b, closed=False)

    obj = io.mesh_object("storm_shin_guards", verts, faces, "ARMOUR")
    su.recalc_normals(obj)
    io.add_solidify(obj, 0.006, offset=1.0)
    io.set_preview_color(obj, (0.72, 0.58, 0.32, 1.0))
    return obj


def build_dragon_arm_shell():
    """Glowing turquoise/cyan dragon-scale energy shell over the right arm and shoulder.

    Separate mesh sitting ~7 mm outside storm_body's right arm (side = -1),
    plus sculpted shoulder energy crest and subtle forearm scale-fin ridges.
    """
    verts, faces = [], []
    side = -1
    ca, sa = math.cos(math.radians(APOSE_DEG)), math.sin(math.radians(APOSE_DEG))
    along = Vector((side * ca, 0.0, -sa))
    up = Vector((side * sa, 0.0, ca))
    fwd = Vector((0.0, -1.0, 0.0))
    J = Vector((side * SHOULDER.x, SHOULDER.y, SHOULDER.z))

    # 1. Main energy sleeve sheathing the right arm from deltoid to hand back
    SHELL = [
        (0.015, 0.084, 0.078, 2.3, 0.012),
        (0.085, 0.074, 0.068, 2.2, 0.008),
        (0.168, 0.060, 0.060, 2.1, 0.002),
        (0.250, 0.052, 0.054, 2.0, 0.000),
        (0.330, 0.046, 0.048, 2.0, 0.000),   # elbow
        (0.422, 0.050, 0.051, 2.1, 0.004),   # forearm
        (0.510, 0.041, 0.044, 2.0, 0.002),
        (0.595, 0.032, 0.040, 2.1, 0.000),   # wrist
        (0.665, 0.022, 0.050, 2.6, 0.000),   # glowing hand aura sheath
        (0.715, 0.014, 0.044, 2.6, -0.004),  # knuckle ridge
    ]
    n_u = 12
    rings = []
    for t_, ru, rf, ex, du in SHELL:
        c = J + along * t_ + up * du
        rings.append(su.add_verts(verts, su.ring(c, up, fwd, ru, rf, n=n_u, ex=ex)))
    for a, b in zip(rings[:-1], rings[1:]):
        su.bridge(faces, a, b, closed=True)
    su.cap_ladder(faces, rings[0], flip=True)
    su.cap_ladder(faces, rings[-1], flip=False)

    # 2. Dragon-scale shoulder energy crest & swept flame-fin accents along outer arm
    # Shoulder crest sweeping slightly upward/outward on right deltoid
    su.blade(verts, faces, [
        J + along * 0.00 + up * 0.075,
        J + along * 0.04 + up * 0.115,
        J + along * 0.10 + up * 0.110,
        J + along * 0.16 + up * 0.088,
    ], width=0.058, thick=0.024, up_hint=fwd, nseg=6, nring=6, taper_w=0.8)

    # Forearm swept energy fin ridge (gives unmistakable dragon-arm silhouette)
    su.blade(verts, faces, [
        J + along * 0.34 + up * 0.042,
        J + along * 0.43 + up * 0.072,
        J + along * 0.51 + up * 0.062,
        J + along * 0.57 + up * 0.044,
    ], width=0.040, thick=0.016, up_hint=fwd, nseg=6, nring=6, taper_w=0.85)

    # Energy flame wisps curling off the right wrist/hand (subtle silhouette accents)
    su.blade(verts, faces, [
        J + along * 0.58 + up * 0.032 + fwd * 0.015,
        J + along * 0.63 + up * 0.068 + fwd * 0.025,
        J + along * 0.68 + up * 0.082 + fwd * 0.010,
        J + along * 0.72 + up * 0.095 - fwd * 0.005,
    ], width=0.026, thick=0.012, up_hint=fwd, nseg=5, nring=6, taper_w=0.9)

    obj = io.mesh_object("storm_arm_shell", verts, faces, "ARMOUR")
    su.recalc_normals(obj)
    io.set_preview_color(obj, (0.14, 0.90, 0.96, 1.0))
    return obj


def main():
    io.check_opened_latest(CID)
    build_pauldron_L()
    build_bracer_L()
    build_shin_guards()
    build_dragon_arm_shell()
    io.save_next(CID, __file__, "left pauldron, left bracer, shin guards, glowing dragon-scale right arm shell")


main()
