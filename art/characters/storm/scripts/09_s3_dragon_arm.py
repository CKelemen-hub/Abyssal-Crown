"""Storm Stage 3, step 09: detailed dragon-scale plates, shoulder crest, and dorsal fins
on storm_arm_shell (right arm).

Run on storm_v008.blend:
  blender --background art/characters/storm/blender/storm_v008.blend \
      --python art/characters/storm/scripts/09_s3_dragon_arm.py
Saves storm_v009.blend.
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


def add_scale_plate(verts, faces, center, along, normal, tangent, length, width, thick, lift=0.006):
    """Add a single sculpted overlapping diamond/chevron dragon-scale plate."""
    # 5-point base loop raised to a central ridge crest (solid closed wedge)
    p_back = center - along * (length * 0.45)
    p_l = center + tangent * (width * 0.5) - along * (length * 0.05) + normal * (thick * 0.35)
    p_r = center - tangent * (width * 0.5) - along * (length * 0.05) + normal * (thick * 0.35)
    p_tip = center + along * (length * 0.65) + normal * (thick + lift)
    p_mid_top = center + along * (length * 0.15) + normal * (thick * 1.15 + lift * 0.5)
    p_mid_bot = center + along * (length * 0.10) - normal * 0.002

    idx = su.add_verts(verts, [p_back, p_l, p_tip, p_r, p_mid_top, p_mid_bot])
    b, l, t, r, mt, mb = idx
    # Top faceted scale faces (4 tris forming crisp diamond ridge)
    faces.append((b, l, mt))
    faces.append((l, t, mt))
    faces.append((t, r, mt))
    faces.append((r, b, mt))
    # Underside closure
    faces.append((b, mb, l))
    faces.append((l, mb, t))
    faces.append((t, mb, r))
    faces.append((r, mb, b))


def build_dragon_arm_shell():
    verts, faces = [], []
    side = -1
    ca, sa = math.cos(math.radians(APOSE_DEG)), math.sin(math.radians(APOSE_DEG))
    along = Vector((side * ca, 0.0, -sa))
    up = Vector((side * sa, 0.0, ca))
    fwd = Vector((0.0, -1.0, 0.0))
    J = Vector((side * SHOULDER.x, SHOULDER.y, SHOULDER.z))

    # 1. Contoured energy sheath hugging the right arm from deltoid to knuckles
    SHELL = [
        (-0.010, 0.088, 0.082, 2.3, 0.015),
        (0.030, 0.084, 0.078, 2.3, 0.012),
        (0.090, 0.074, 0.068, 2.2, 0.008),
        (0.168, 0.060, 0.060, 2.1, 0.002),
        (0.250, 0.052, 0.054, 2.0, 0.000),
        (0.330, 0.047, 0.049, 2.0, 0.000),
        (0.422, 0.051, 0.052, 2.1, 0.004),
        (0.510, 0.041, 0.044, 2.0, 0.002),
        (0.595, 0.032, 0.040, 2.1, 0.000),
        (0.665, 0.022, 0.050, 2.6, 0.000),
        (0.718, 0.014, 0.044, 2.6, -0.004),
    ]
    n_u = 14
    rings = []
    for t_, ru, rf, ex, du in SHELL:
        c = J + along * t_ + up * du
        rings.append(su.add_verts(verts, su.ring(c, up, fwd, ru, rf, n=n_u, ex=ex)))
    for a, b in zip(rings[:-1], rings[1:]):
        su.bridge(faces, a, b, closed=True)
    su.cap_ladder(faces, rings[0], flip=True)
    su.cap_ladder(faces, rings[-1], flip=False)

    # 2. Overlapping sculpted dragon-scale chevron plates spiralling along shoulder, upper arm, and forearm
    scale_rows = [
        # (t, ru, rf, du, n_scales, ang_start_deg, ang_end_deg, s_len, s_w, s_thick)
        (0.025, 0.085, 0.079, 0.012, 5, -95.0,  95.0, 0.064, 0.044, 0.012),
        (0.080, 0.075, 0.069, 0.008, 5, -100.0, 100.0, 0.058, 0.040, 0.011),
        (0.145, 0.063, 0.062, 0.004, 4, -85.0,  85.0, 0.052, 0.036, 0.010),
        (0.215, 0.055, 0.056, 0.001, 4, -80.0,  80.0, 0.048, 0.034, 0.009),
        (0.365, 0.049, 0.051, 0.002, 4, -85.0,  85.0, 0.050, 0.034, 0.009),
        (0.435, 0.049, 0.050, 0.003, 4, -80.0,  80.0, 0.046, 0.032, 0.008),
        (0.505, 0.041, 0.044, 0.002, 3, -65.0,  65.0, 0.042, 0.028, 0.007),
    ]
    for ri, (t_, ru, rf, du, ns, a0, a1, sl, sw, st) in enumerate(scale_rows):
        c = J + along * t_ + up * du
        for i in range(ns):
            u = i / max(ns - 1, 1)
            ang = math.radians(a0 + (a1 - a0) * u)
            cu, cf = math.cos(ang), math.sin(ang)
            pos = c + up * (ru * cu) + fwd * (rf * cf)
            nrm = (up * cu + fwd * cf).normalized()
            tan = along.cross(nrm).normalized()
            add_scale_plate(verts, faces, pos, along, nrm, tan, sl, sw, st, lift=0.005)

    # 3. Sculpted dragon shoulder crest & twin swept-back shoulder horn-fins
    # Main sweeping dragon horn/fin rising from top of right shoulder
    su.blade(verts, faces, [
        J + along * -0.02 + up * 0.070,
        J + along *  0.02 + up * 0.132,
        J + along *  0.09 + up * 0.138,
        J + along *  0.17 + up * 0.105,
    ], width=0.056, thick=0.024, up_hint=fwd, nseg=8, nring=6, taper_w=0.82)

    # Secondary upper shoulder energy fin flaring slightly back
    su.blade(verts, faces, [
        J + along * -0.01 + up * 0.068 - fwd * 0.022,
        J + along *  0.04 + up * 0.112 - fwd * 0.034,
        J + along *  0.11 + up * 0.116 - fwd * 0.030,
        J + along *  0.18 + up * 0.088 - fwd * 0.018,
    ], width=0.040, thick=0.018, up_hint=fwd, nseg=7, nring=6, taper_w=0.85)

    # Coiled energy ridge wrapping across upper right pec (connects arm to torso visually)
    su.blade(verts, faces, [
        Vector((-0.185, -0.055, 1.505)),
        Vector((-0.140, -0.118, 1.465)),
        Vector((-0.095, -0.135, 1.400)),
        Vector((-0.072, -0.132, 1.335)),
    ], width=0.038, thick=0.016, up_hint=(0, -1, 0), nseg=7, nring=6, taper_w=0.85)

    # 4. Crisp triple dorsal energy fins along the outer elbow and forearm
    forearm_fins = [
        # (t_start, t_peak, t_end, h_peak, w, th)
        (0.27, 0.35, 0.43, 0.086, 0.036, 0.014),
        (0.38, 0.46, 0.54, 0.082, 0.034, 0.014),
        (0.49, 0.57, 0.65, 0.076, 0.028, 0.012),
    ]
    for t0, tp, t1, hp, w, th in forearm_fins:
        su.blade(verts, faces, [
            J + along * t0 + up * 0.042,
            J + along * ((t0 + tp) * 0.5) + up * (hp * 0.92),
            J + along * tp + up * hp,
            J + along * t1 + up * (hp * 0.72),
        ], width=w, thick=th, up_hint=fwd, nseg=6, nring=6, taper_w=0.88)

    # Wrist flame wisps curling upward off the glowing right hand
    for df in (-0.018, 0.018):
        su.blade(verts, faces, [
            J + along * 0.59 + up * 0.028 + fwd * df,
            J + along * 0.64 + up * 0.068 + fwd * (df * 1.4),
            J + along * 0.69 + up * 0.086 + fwd * (df * 1.1),
            J + along * 0.74 + up * 0.102 + fwd * (df * 0.5),
        ], width=0.022, thick=0.010, up_hint=fwd, nseg=6, nring=6, taper_w=0.92)

    obj = io.mesh_object("storm_arm_shell", verts, faces, "ARMOUR")
    su.recalc_normals(obj)
    io.set_preview_color(obj, (0.14, 0.90, 0.96, 1.0))
    return obj


def main():
    io.check_opened_latest(CID)
    build_dragon_arm_shell()
    io.save_next(CID, __file__, "S3: sculpted dragon-scale plates, shoulder crest, pec coil, and triple dorsal fins on storm_arm_shell")


main()
