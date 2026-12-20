import os
import math
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

# ==============================================================================
# Configuration & Paths
# ==============================================================================
WORK_DIR = r"C:\Users\Raiki\Projects\ShadowStorm\art\vfx\ability_meshes\storm_dragon_head"
PREVIEW_DIR = os.path.join(WORK_DIR, "previews")
BLEND_PATH = os.path.join(WORK_DIR, "storm_dragon_head.blend")
GLB_PATH = r"C:\Users\Raiki\Projects\ShadowStorm\assets\models\vfx\storm_dragon_head.glb"

os.makedirs(PREVIEW_DIR, exist_ok=True)
os.makedirs(os.path.dirname(GLB_PATH), exist_ok=True)

# Global flow range in Blender Y (+Y = Godot -Z forward/snout, -Y = Godot +Z back/mane)
Y_FRONT = 0.58
Y_BACK = -1.06


def y_to_u(y_val: float) -> float:
    """Map Blender Y coordinate to front-to-back UV.x in [0, 1]."""
    u = (Y_FRONT - y_val) / (Y_FRONT - Y_BACK)
    return max(0.0, min(1.0, u))


# ==============================================================================
# Scene Reset
# ==============================================================================
def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


# ==============================================================================
# BMesh Lofting Utilities
# ==============================================================================
def add_lofted_tube(
    bm,
    uv_layer,
    rings,
    close_start=True,
    close_end=True,
    u_mode="global_y",
    v_scale=1.0,
    flip_normals=False,
):
    """
    Create a lofted tube from a list of rings (each ring is a list of Vector points
    with identical count). Assigns clean UVs (UV.x front-to-back, UV.y around).
    """
    n_rings = len(rings)
    n_seg = len(rings[0])
    vert_rings = []

    for ring in rings:
        v_ring = [bm.verts.new(p) for p in ring]
        vert_rings.append(v_ring)

    ring_u = []
    for r_idx, ring in enumerate(rings):
        if u_mode == "global_y":
            avg_y = sum(p.y for p in ring) / len(ring)
            ring_u.append(y_to_u(avg_y))
        else:
            ring_u.append(r_idx / max(1, n_rings - 1))

    created_faces = []

    for r in range(n_rings - 1):
        r0 = vert_rings[r]
        r1 = vert_rings[r + 1]
        u0 = ring_u[r]
        u1 = ring_u[r + 1]
        for s in range(n_seg):
            s_next = (s + 1) % n_seg
            v0 = (s / n_seg) * v_scale
            v1 = ((s + 1) / n_seg) * v_scale
            verts = (r0[s], r0[s_next], r1[s_next], r1[s])
            if flip_normals:
                verts = (r0[s], r1[s], r1[s_next], r0[s_next])
            try:
                f = bm.faces.new(verts)
                f.smooth = True
                if not flip_normals:
                    uvs = [(u0, v0), (u0, v1), (u1, v1), (u1, v0)]
                else:
                    uvs = [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]
                for loop, uv in zip(f.loops, uvs):
                    loop[uv_layer].uv = uv
                created_faces.append(f)
            except ValueError:
                pass

    if close_start:
        center = sum(rings[0], Vector()) / n_seg
        vc = bm.verts.new(center)
        u_c = ring_u[0]
        r0 = vert_rings[0]
        for s in range(n_seg):
            s_next = (s + 1) % n_seg
            v0 = (s / n_seg) * v_scale
            v1 = ((s + 1) / n_seg) * v_scale
            verts = (vc, r0[s_next], r0[s]) if not flip_normals else (vc, r0[s], r0[s_next])
            try:
                f = bm.faces.new(verts)
                f.smooth = True
                uvs = [(u_c, 0.5 * (v0 + v1)), (u_c, v1), (u_c, v0)] if not flip_normals else [(u_c, 0.5 * (v0 + v1)), (u_c, v0), (u_c, v1)]
                for loop, uv in zip(f.loops, uvs):
                    loop[uv_layer].uv = uv
                created_faces.append(f)
            except ValueError:
                pass

    if close_end:
        center = sum(rings[-1], Vector()) / n_seg
        vc = bm.verts.new(center)
        u_c = ring_u[-1]
        r_last = vert_rings[-1]
        for s in range(n_seg):
            s_next = (s + 1) % n_seg
            v0 = (s / n_seg) * v_scale
            v1 = ((s + 1) / n_seg) * v_scale
            verts = (vc, r_last[s], r_last[s_next]) if not flip_normals else (vc, r_last[s_next], r_last[s])
            try:
                f = bm.faces.new(verts)
                f.smooth = True
                uvs = [(u_c, 0.5 * (v0 + v1)), (u_c, v0), (u_c, v1)] if not flip_normals else [(u_c, 0.5 * (v0 + v1)), (u_c, v1), (u_c, v0)]
                for loop, uv in zip(f.loops, uvs):
                    loop[uv_layer].uv = uv
                created_faces.append(f)
            except ValueError:
                pass

    return created_faces


def build_curve_frames(points):
    """Compute smooth parallel-transport frames (tangent, normal, binormal) along a 3D polyline."""
    n = len(points)
    tangents = []
    for i in range(n):
        if i == 0:
            t = points[1] - points[0]
        elif i == n - 1:
            t = points[-1] - points[-2]
        else:
            t = points[i + 1] - points[i - 1]
        if t.length < 1e-6:
            t = Vector((0, -1, 0))
        else:
            t.normalize()
        tangents.append(t)

    up = Vector((0, 0, 1))
    if abs(tangents[0].dot(up)) > 0.92:
        up = Vector((1, 0, 0))
    binorm = tangents[0].cross(up).normalized()
    norm = binorm.cross(tangents[0]).normalized()

    frames = [(tangents[0], norm, binorm)]
    for i in range(1, n):
        t_prev = tangents[i - 1]
        t_cur = tangents[i]
        axis = t_prev.cross(t_cur)
        if axis.length > 1e-6:
            angle = math.acos(max(-1.0, min(1.0, t_prev.dot(t_cur))))
            rot = Matrix.Rotation(angle, 3, axis.normalized())
            norm = (rot @ norm).normalized()
        binorm = t_cur.cross(norm).normalized()
        norm = binorm.cross(t_cur).normalized()
        frames.append((t_cur, norm, binorm))
    return frames


def sample_cubic_bezier(p0, p1, p2, p3, n_pts):
    """Smooth cubic Bezier sampling."""
    pts = []
    for i in range(n_pts):
        t = i / (n_pts - 1)
        mt = 1.0 - t
        p = (mt ** 3) * p0 + 3.0 * (mt ** 2) * t * p1 + 3.0 * mt * (t ** 2) * p2 + (t ** 3) * p3
        pts.append(p)
    return pts


def add_swept_ribbon_plume(
    bm,
    uv_layer,
    points,
    width_profile,
    thick_profile,
    roll_angles=None,
    n_seg=6,
    ridge_sharpness=0.45,
):
    """
    Build a sculpted flame-mane plume along `points` with a crisp diamond/blade cross-section
    (great for stylized anime Fresnel highlights), tapering cleanly at BOTH root (embedded) and tip.
    """
    frames = build_curve_frames(points)
    rings = []

    for i, (p, (t, norm, binorm)) in enumerate(zip(points, frames)):
        w = width_profile[i]
        th = thick_profile[i]
        roll = roll_angles[i] if roll_angles else 0.0
        if abs(roll) > 1e-5:
            rot = Matrix.Rotation(roll, 3, t)
            n_vec = rot @ norm
            b_vec = rot @ binorm
        else:
            n_vec = norm
            b_vec = binorm

        ring = []
        for s in range(n_seg):
            ang = 2.0 * math.pi * s / n_seg
            ca = math.cos(ang)
            sa = math.sin(ang)
            ca_s = math.copysign(abs(ca) ** (1.0 - ridge_sharpness * 0.4), ca)
            sa_s = math.copysign(abs(sa) ** (1.0 + ridge_sharpness * 0.5), sa)
            local = b_vec * (ca_s * w) + n_vec * (sa_s * th)
            ring.append(p + local)
        rings.append(ring)

    add_lofted_tube(bm, uv_layer, rings, close_start=True, close_end=True, u_mode="global_y")


def add_swept_tube(bm, uv_layer, points, radii, n_seg=6, close_start=True, close_end=True):
    """Build a smooth cylindrical/tapered tube (for antlers, whiskers, fangs)."""
    frames = build_curve_frames(points)
    rings = []
    for p, r, (t, norm, binorm) in zip(points, radii, frames):
        ring = []
        for s in range(n_seg):
            ang = 2.0 * math.pi * s / n_seg
            local = binorm * (math.cos(ang) * r) + norm * (math.sin(ang) * r)
            ring.append(p + local)
        rings.append(ring)
    add_lofted_tube(bm, uv_layer, rings, close_start=close_start, close_end=close_end, u_mode="global_y")


# ==============================================================================
# 1. Upper Skull & Elongated Dragon Snout
# ==============================================================================
def build_upper_skull_and_snout(bm, uv_layer):
    """
    Sculpted Eastern dragon upper skull + elongated snout along +Y (Godot -Z),
    with fierce overhanging angular brow ridges, recessed slanted eye sockets,
    raised nostril bridge, snarling upper lip, and hollowed palate for the open maw.
    """
    # (y, half_width, top_z, bot_z, brow_flare, eye_indent, cheek_flare, palate_arch, nose_ridge, lip_curl)
    slices = [
        (-0.42, 0.175, 0.230, -0.025, 0.000, 0.000, 0.020, 0.010, 0.012, 0.000),  # rear cranium
        (-0.28, 0.220, 0.275, -0.030, 0.020, 0.000, 0.055, 0.020, 0.018, 0.005),  # mid cranium
        (-0.14, 0.235, 0.280, -0.015, 0.055, 0.015, 0.075, 0.045, 0.022, 0.015),  # temple / rear brow
        (-0.02, 0.215, 0.265,  0.012, 0.105, 0.045, 0.055, 0.068, 0.028, 0.025),  # fierce brow peak + eye socket
        ( 0.10, 0.182, 0.220,  0.028, 0.085, 0.042, 0.025, 0.072, 0.028, 0.035),  # front brow / eye front
        ( 0.22, 0.148, 0.168,  0.032, 0.022, 0.005, 0.000, 0.065, 0.032, 0.042),  # sleek snout bridge
        ( 0.35, 0.136, 0.162,  0.036, 0.005, 0.000, 0.000, 0.055, 0.038, 0.048),  # snout mid-front
        ( 0.46, 0.148, 0.198,  0.052, 0.025, 0.000, 0.000, 0.040, 0.055, 0.055),  # raised flared nostril bridge
        ( 0.54, 0.112, 0.172,  0.062, 0.008, 0.000, 0.000, 0.020, 0.038, 0.032),  # upturned snout tip
        ( 0.58, 0.052, 0.128,  0.078, 0.000, 0.000, 0.000, 0.005, 0.010, 0.010),  # snout nose end
    ]

    n_seg = 16
    rings = []

    for (y, hw, tz, bz, brow, eye_in, cheek, palate, nridge, lip) in slices:
        cz = 0.5 * (tz + bz)
        hz = 0.5 * (tz - bz)
        ring = []
        for s in range(n_seg):
            ang = 2.0 * math.pi * s / n_seg
            sx = math.sin(ang)
            cz_a = math.cos(ang)

            x = sx * hw
            z = cz + cz_a * hz

            # Sharp central dorsal snout/crest ridge
            if cz_a > 0.60:
                ridge_w = (cz_a - 0.60) / 0.40
                z += nridge * (ridge_w ** 1.7)

            # Bold overhanging angular brow ridges
            brow_mask = math.exp(-((abs(sx) - 0.70) ** 2) / 0.07) * math.exp(-((cz_a - 0.60) ** 2) / 0.09)
            x += math.copysign(brow * 0.60 * brow_mask, sx)
            z += brow * 0.90 * brow_mask

            # Recessed slanted eye socket just beneath brow
            eye_mask = math.exp(-((abs(sx) - 0.93) ** 2) / 0.05) * math.exp(-((cz_a - 0.12) ** 2) / 0.09)
            x -= math.copysign(eye_in * 0.90 * eye_mask, sx)
            z -= eye_in * 0.12 * eye_mask

            # Cheek bone flare
            cheek_mask = math.exp(-((abs(sx) - 0.95) ** 2) / 0.08) * math.exp(-((cz_a + 0.35) ** 2) / 0.12)
            x += math.copysign(cheek * cheek_mask, sx)

            # Snarling upper lip flare
            lip_mask = math.exp(-((abs(sx) - 0.80) ** 2) / 0.10) * math.exp(-((cz_a + 0.62) ** 2) / 0.09)
            x += math.copysign(lip * 0.55 * lip_mask, sx)
            z -= lip * 0.45 * lip_mask

            # Hollowed upper palate arch
            if cz_a < -0.52:
                pal_w = (-cz_a - 0.52) / 0.48
                z += palate * (pal_w ** 1.35)

            ring.append(Vector((x, y, z)))
        rings.append(ring)

    add_lofted_tube(bm, uv_layer, rings, close_start=True, close_end=True, u_mode="global_y")


# ==============================================================================
# 2. Glowing Slanted Dragon Eyes (2x)
# ==============================================================================
def build_eyes(bm, uv_layer):
    for side in (-1.0, 1.0):
        # Fierce slanted anime dragon eye nestled cleanly beneath the brow ridge
        center = Vector((side * 0.162, 0.060, 0.148))
        rot = Euler((math.radians(-24), math.radians(side * 10), math.radians(side * -24)), 'XYZ').to_matrix()
        n_rings = 5
        n_seg = 8
        rings = []
        length = 0.128
        rx = 0.028
        rz = 0.022
        for i in range(n_rings):
            t = i / (n_rings - 1)
            profile = math.sin(t * math.pi) ** 0.85
            y_loc = (t - 0.5) * length
            ring = []
            for s in range(n_seg):
                ang = 2.0 * math.pi * s / n_seg
                local = Vector((math.cos(ang) * rx * profile, y_loc, math.sin(ang) * rz * profile))
                ring.append(center + rot @ local)
            rings.append(ring)
        add_lofted_tube(bm, uv_layer, rings, close_start=True, close_end=True, u_mode="global_y")


# ==============================================================================
# 3. Wide-Open Roaring Lower Jaw (~35 deg downward hinge)
# ==============================================================================
def build_lower_jaw(bm, uv_layer):
    """
    Hinged wide open (~35 deg downward) from the jaw joint so the energy beam
    blasts cleanly straight out of (0, 0, 0) along +Y (Godot -Z).
    """
    hinge = Vector((0.0, -0.17, -0.02))
    jaw_pitch = math.radians(-35.0)
    rot_x = Matrix.Rotation(jaw_pitch, 3, 'X')

    jaw_slices = [
        (-0.10, 0.165,  0.042, -0.092, 0.040, 0.008),  # muscular jaw angle
        ( 0.04, 0.172,  0.045, -0.095, 0.058, 0.012),
        ( 0.16, 0.148,  0.038, -0.088, 0.062, 0.018),
        ( 0.28, 0.125,  0.032, -0.080, 0.052, 0.022),
        ( 0.40, 0.106,  0.030, -0.076, 0.038, 0.028),
        ( 0.52, 0.090,  0.034, -0.080, 0.022, 0.038),  # bold dragon chin
        ( 0.61, 0.062,  0.038, -0.056, 0.008, 0.026),  # upturned chin tip
        ( 0.66, 0.026,  0.026, -0.024, 0.000, 0.005),
    ]

    n_seg = 12
    rings = []
    for (ly, hw, tz, bz, trough, keel) in jaw_slices:
        cz = 0.5 * (tz + bz)
        hz = 0.5 * (tz - bz)
        ring = []
        for s in range(n_seg):
            ang = 2.0 * math.pi * s / n_seg
            sx = math.sin(ang)
            cz_a = math.cos(ang)
            x = sx * hw
            z = cz + cz_a * hz

            if cz_a > 0.50:
                tw = (cz_a - 0.50) / 0.50
                z -= trough * (tw ** 1.3)

            if cz_a < -0.58:
                kw = (-cz_a - 0.58) / 0.42
                z -= keel * (kw ** 1.5)

            ring.append(hinge + rot_x @ Vector((x, ly, z)))
        rings.append(ring)

    add_lofted_tube(bm, uv_layer, rings, close_start=True, close_end=True, u_mode="global_y")


# ==============================================================================
# 4. Inner Throat / Spirit-Neck Core
# ==============================================================================
def build_neck_throat(bm, uv_layer):
    slices = [
        (-0.14, 0.195,  0.225, -0.125),
        (-0.28, 0.225,  0.245, -0.155),
        (-0.44, 0.210,  0.220, -0.145),
        (-0.60, 0.155,  0.170, -0.105),
        (-0.76, 0.085,  0.110, -0.045),
        (-0.90, 0.025,  0.050,  0.010),
    ]
    n_seg = 12
    rings = []
    for (y, hw, tz, bz) in slices:
        cz = 0.5 * (tz + bz)
        hz = 0.5 * (tz - bz)
        ring = []
        for s in range(n_seg):
            ang = 2.0 * math.pi * s / n_seg
            ring.append(Vector((math.sin(ang) * hw, y, cz + math.cos(ang) * hz)))
        rings.append(ring)
    add_lofted_tube(bm, uv_layer, rings, close_start=True, close_end=True, u_mode="global_y")


# ==============================================================================
# 5. Sharp Upper & Lower Fangs
# ==============================================================================
def add_fang(bm, uv_layer, base, tip, bend_vec, base_r):
    p0 = base
    p1 = base.lerp(tip, 0.45) + bend_vec * 0.6
    p2 = base.lerp(tip, 0.80) + bend_vec * 0.35
    p3 = tip
    add_swept_tube(
        bm, uv_layer,
        [p0, p1, p2, p3],
        [base_r, base_r * 0.72, base_r * 0.35, 0.002],
        n_seg=5,
        close_start=True,
        close_end=True,
    )


def build_fangs(bm, uv_layer):
    for side in (-1.0, 1.0):
        # Prominent upper canine fang
        add_fang(
            bm, uv_layer,
            base=Vector((side * 0.110, 0.39, 0.050)),
            tip=Vector((side * 0.100, 0.38, -0.078)),
            bend_vec=Vector((side * 0.012, 0.022, 0.0)),
            base_r=0.023,
        )
        # Front upper incisor fang
        add_fang(
            bm, uv_layer,
            base=Vector((side * 0.052, 0.50, 0.066)),
            tip=Vector((side * 0.048, 0.505, -0.014)),
            bend_vec=Vector((0.0, 0.012, 0.0)),
            base_r=0.015,
        )
        # Mid upper tooth
        add_fang(
            bm, uv_layer,
            base=Vector((side * 0.124, 0.25, 0.038)),
            tip=Vector((side * 0.116, 0.24, -0.036)),
            bend_vec=Vector((side * 0.008, 0.010, 0.0)),
            base_r=0.016,
        )
        # Rear upper tooth
        add_fang(
            bm, uv_layer,
            base=Vector((side * 0.135, 0.13, 0.028)),
            tip=Vector((side * 0.128, 0.12, -0.030)),
            bend_vec=Vector((side * 0.005, 0.008, 0.0)),
            base_r=0.014,
        )

        # Prominent lower canine fang
        add_fang(
            bm, uv_layer,
            base=Vector((side * 0.078, 0.29, -0.320)),
            tip=Vector((side * 0.072, 0.32, -0.205)),
            bend_vec=Vector((side * 0.010, 0.022, 0.0)),
            base_r=0.020,
        )
        # Mid lower tooth
        add_fang(
            bm, uv_layer,
            base=Vector((side * 0.102, 0.16, -0.235)),
            tip=Vector((side * 0.098, 0.18, -0.158)),
            bend_vec=Vector((side * 0.006, 0.012, 0.0)),
            base_r=0.014,
        )
        # Rear lower tooth
        add_fang(
            bm, uv_layer,
            base=Vector((side * 0.122, 0.05, -0.160)),
            tip=Vector((side * 0.118, 0.07, -0.100)),
            bend_vec=Vector((side * 0.004, 0.008, 0.0)),
            base_r=0.013,
        )


# ==============================================================================
# 6. Dramatic Branched Swept-Back Dragon Antlers (2x, bold & silky smooth)
# ==============================================================================
def build_antlers(bm, uv_layer):
    for side in (-1.0, 1.0):
        # Main sweeping antler beam arching proudly above the crown mane
        main_pts = sample_cubic_bezier(
            Vector((side * 0.115, -0.02, 0.205)),
            Vector((side * 0.200, -0.24, 0.375)),
            Vector((side * 0.305, -0.60, 0.445)),
            Vector((side * 0.360, -0.96, 0.585)),
            n_pts=9,
        )
        main_r = [0.044 * ((1.0 - i / 8.0) ** 0.72) + 0.004 for i in range(9)]
        main_r[-1] = 0.004
        add_swept_tube(bm, uv_layer, main_pts, main_r, n_seg=6)

        # Upper-inner branch tine sweeping boldly up & back
        tine1_pts = sample_cubic_bezier(
            main_pts[3],
            Vector((side * 0.220, -0.44, 0.490)),
            Vector((side * 0.215, -0.58, 0.575)),
            Vector((side * 0.235, -0.72, 0.625)),
            n_pts=6,
        )
        tine1_r = [0.026 * ((1.0 - i / 5.0) ** 0.75) + 0.003 for i in range(6)]
        tine1_r[-1] = 0.003
        add_swept_tube(bm, uv_layer, tine1_pts, tine1_r, n_seg=5)

        # Outer-rear fork tine flaring gracefully outward
        tine2_pts = sample_cubic_bezier(
            main_pts[5],
            Vector((side * 0.365, -0.64, 0.465)),
            Vector((side * 0.425, -0.74, 0.495)),
            Vector((side * 0.465, -0.84, 0.540)),
            n_pts=5,
        )
        tine2_r = [0.020 * ((1.0 - i / 4.0) ** 0.75) + 0.003 for i in range(5)]
        tine2_r[-1] = 0.003
        add_swept_tube(bm, uv_layer, tine2_pts, tine2_r, n_seg=5)


# ==============================================================================
# 7. Long Undulating Dragon Whiskers (2x, silky 13-point Bezier wave)
# ==============================================================================
def build_whiskers(bm, uv_layer):
    for side in (-1.0, 1.0):
        base_pts = sample_cubic_bezier(
            Vector((side * 0.112,  0.42,  0.075)),
            Vector((side * 0.360,  0.26, -0.050)),
            Vector((side * 0.530, -0.26, -0.045)),
            Vector((side * 0.445, -0.90,  0.065)),
            n_pts=13,
        )
        # Add graceful organic S-undulation
        pts = []
        for i, p in enumerate(base_pts):
            t = i / 12.0
            wave_z = math.sin(t * math.pi * 2.2) * 0.048 * (t ** 0.7)
            wave_x = math.sin(t * math.pi * 1.5) * 0.025 * (t ** 0.8) * side
            pts.append(p + Vector((wave_x, 0.0, wave_z)))
        radii = [0.020 * ((1.0 - i / 12.0) ** 0.65) + 0.003 for i in range(13)]
        radii[-1] = 0.003
        add_swept_tube(bm, uv_layer, pts, radii, n_seg=5)


# ==============================================================================
# 8. Lush Swept-Back Flame-Mane Plumes (22 layered locks, seamlessly rooted!)
# ==============================================================================
def sample_plume_curve(root, mid_ctrl, tip, n_pts=9, wave_amp=0.0, wave_axis=Vector((0, 0, 1))):
    pts = []
    for i in range(n_pts):
        t = i / (n_pts - 1)
        mt = 1.0 - t
        p = (mt * mt) * root + (2.0 * mt * t) * mid_ctrl + (t * t) * tip
        wave = math.sin(t * math.pi * 1.6) * wave_amp * (t ** 0.85)
        pts.append(p + wave_axis * wave)
    return pts


def build_mane_plumes(bm, uv_layer):
    """
    22 bold, lush, layered flame-mane locks fanning backward around the crown,
    cheeks, and lower jaw like rushing wind & turquoise fire.
    Roots taper smoothly into the skull/jaw/neck so ZERO blunt edges stick out!
    """
    def make_plume(root, mid, tip, w_base, th_base, roll=0.0, wave_amp=0.028, wave_axis=Vector((0, 0, 1))):
        pts = sample_plume_curve(root, mid, tip, n_pts=9, wave_amp=wave_amp, wave_axis=wave_axis)
        t_vals = [i / 8.0 for i in range(9)]
        # Smooth organic flame-lock silhouette:
        # Tapered root (0.42x) embedded in skull -> swells to 1.05x at t=0.22 -> tapers to razor tip
        def env(t):
            if t < 0.22:
                k = t / 0.22
                return 0.42 + 0.63 * math.sin(k * math.pi * 0.5)
            else:
                k = (t - 0.22) / 0.78
                return 1.05 * ((1.0 - k) ** 0.92)

        w_prof = [w_base * env(t) + 0.002 for t in t_vals]
        th_prof = [th_base * env(t) + 0.002 for t in t_vals]
        w_prof[-1] = 0.002
        th_prof[-1] = 0.002
        rolls = [roll * (0.35 + 0.65 * t) for t in t_vals]
        add_swept_ribbon_plume(bm, uv_layer, pts, w_prof, th_prof, roll_angles=rolls, n_seg=6, ridge_sharpness=0.48)

    # --- A. CROWN & DORSAL CREST PLUMES (6 locks) ---
    # 1. Central heroic crown plume (embedded deep in forehead)
    make_plume(
        root=Vector((0.0, -0.02, 0.20)),
        mid=Vector((0.0, -0.50, 0.40)),
        tip=Vector((0.0, -1.04, 0.42)),
        w_base=0.095, th_base=0.055, roll=0.0, wave_amp=0.036,
    )
    # 2. Central rear dorsal neck flame
    make_plume(
        root=Vector((0.0, -0.26, 0.17)),
        mid=Vector((0.0, -0.66, 0.27)),
        tip=Vector((0.0, -1.06, 0.22)),
        w_base=0.088, th_base=0.050, roll=0.0, wave_amp=0.026,
    )
    # 3-4. Upper-inner crown flames (pair)
    for side in (-1.0, 1.0):
        make_plume(
            root=Vector((side * 0.06, -0.06, 0.19)),
            mid=Vector((side * 0.19, -0.52, 0.35)),
            tip=Vector((side * 0.24, -1.01, 0.34)),
            w_base=0.088, th_base=0.048, roll=side * -0.25, wave_amp=0.032,
        )
    # 5-6. Upper-outer brow-crest sweepers (pair, framing antlers)
    for side in (-1.0, 1.0):
        make_plume(
            root=Vector((side * 0.12, -0.02, 0.17)),
            mid=Vector((side * 0.35, -0.44, 0.27)),
            tip=Vector((side * 0.45, -0.92, 0.23)),
            w_base=0.092, th_base=0.048, roll=side * -0.45, wave_amp=0.032,
            wave_axis=Vector((side * 0.4, 0.0, 0.9)).normalized(),
        )

    # --- B. CHEEK & SIDE FLARE PLUMES (10 locks = 5 per side) ---
    for side in (-1.0, 1.0):
        # 7-8. Upper cheek primary flare (widest arrowhead silhouette!)
        make_plume(
            root=Vector((side * 0.13, -0.04, 0.10)),
            mid=Vector((side * 0.45, -0.42, 0.15)),
            tip=Vector((side * 0.56, -0.88, 0.12)),
            w_base=0.098, th_base=0.048, roll=side * -0.75, wave_amp=0.036,
            wave_axis=Vector((side * 0.7, 0.0, 0.7)).normalized(),
        )
        # 9-10. Mid cheek roaring wind-lock
        make_plume(
            root=Vector((side * 0.12, -0.02, 0.02)),
            mid=Vector((side * 0.47, -0.36, 0.01)),
            tip=Vector((side * 0.55, -0.80, -0.04)),
            w_base=0.096, th_base=0.046, roll=side * -1.05, wave_amp=0.034,
            wave_axis=Vector((side * 0.9, 0.0, 0.3)).normalized(),
        )
        # 11-12. Rear cheek layered plume
        make_plume(
            root=Vector((side * 0.13, -0.22, 0.07)),
            mid=Vector((side * 0.38, -0.62, 0.09)),
            tip=Vector((side * 0.42, -1.03, 0.06)),
            w_base=0.088, th_base=0.045, roll=side * -0.65, wave_amp=0.028,
        )
        # 13-14. Lower cheek / jaw-hinge sweeper
        make_plume(
            root=Vector((side * 0.11, -0.08, -0.06)),
            mid=Vector((side * 0.39, -0.42, -0.13)),
            tip=Vector((side * 0.45, -0.84, -0.17)),
            w_base=0.086, th_base=0.044, roll=side * -1.25, wave_amp=0.028,
            wave_axis=Vector((side * 0.8, 0.0, -0.4)).normalized(),
        )
        # 15-16. Forward cheek ruff lock (flares sleekly from below eye/jaw corner)
        make_plume(
            root=Vector((side * 0.09,  0.03, 0.03)),
            mid=Vector((side * 0.34, -0.20, 0.01)),
            tip=Vector((side * 0.44, -0.56, -0.05)),
            w_base=0.072, th_base=0.036, roll=side * -0.95, wave_amp=0.024,
            wave_axis=Vector((side * 0.9, 0.0, 0.2)).normalized(),
        )

    # --- C. JAW & CHIN BEARD PLUMES (6 locks) ---
    # 17. Central roaring chin beard flame (embedded cleanly into underside of chin)
    make_plume(
        root=Vector((0.0,  0.22, -0.31)),
        mid=Vector((0.0, -0.18, -0.42)),
        tip=Vector((0.0, -0.74, -0.34)),
        w_base=0.074, th_base=0.038, roll=0.0, wave_amp=0.026,
        wave_axis=Vector((0.0, 0.0, -1.0)),
    )
    # 18. Central lower throat trailing plume
    make_plume(
        root=Vector((0.0, -0.12, -0.12)),
        mid=Vector((0.0, -0.54, -0.22)),
        tip=Vector((0.0, -0.96, -0.18)),
        w_base=0.082, th_base=0.042, roll=0.0, wave_amp=0.024,
        wave_axis=Vector((0.0, 0.0, -1.0)),
    )
    # 19-20. Chin side-beard flames (pair, embedded inside jaw mandible)
    for side in (-1.0, 1.0):
        make_plume(
            root=Vector((side * 0.04,  0.14, -0.25)),
            mid=Vector((side * 0.23, -0.22, -0.34)),
            tip=Vector((side * 0.30, -0.68, -0.28)),
            w_base=0.068, th_base=0.036, roll=side * 0.35, wave_amp=0.025,
            wave_axis=Vector((side * 0.5, 0.0, -0.8)).normalized(),
        )
    # 21-22. Lower jaw trailing plumes (pair)
    for side in (-1.0, 1.0):
        make_plume(
            root=Vector((side * 0.10, -0.12, -0.13)),
            mid=Vector((side * 0.28, -0.52, -0.24)),
            tip=Vector((side * 0.32, -0.92, -0.22)),
            w_base=0.078, th_base=0.040, roll=side * 0.50, wave_amp=0.024,
            wave_axis=Vector((side * 0.4, 0.0, -0.9)).normalized(),
        )


# ==============================================================================
# Build Complete Dragon Head Mesh
# ==============================================================================
def build_dragon_head_object():
    bm = bmesh.new()
    uv_layer = bm.loops.layers.uv.new("UVMap")

    build_upper_skull_and_snout(bm, uv_layer)
    build_eyes(bm, uv_layer)
    build_lower_jaw(bm, uv_layer)
    build_neck_throat(bm, uv_layer)
    build_fangs(bm, uv_layer)
    build_antlers(bm, uv_layer)
    build_whiskers(bm, uv_layer)
    build_mane_plumes(bm, uv_layer)

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    mesh = bpy.data.meshes.new("StormDragonHeadMesh")
    bm.to_mesh(mesh)
    bm.free()

    mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
    mesh.update()

    obj = bpy.data.objects.new("StormDragonHead", mesh)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)

    tri_count = sum(len(p.vertices) - 2 for p in mesh.polygons)
    bbox = [Vector(c) for c in obj.bound_box]
    xs = [v.x for v in bbox]
    ys = [v.y for v in bbox]
    zs = [v.z for v in bbox]
    print(f"[StormDragonHead] Verts: {len(mesh.vertices)}, Polys: {len(mesh.polygons)}, Tris: {tri_count}")
    print(
        f"[StormDragonHead] Bounds (Blender XYZ): "
        f"X=[{min(xs):.3f}, {max(xs):.3f}] (W={max(xs)-min(xs):.3f}m), "
        f"Y=[{min(ys):.3f}, {max(ys):.3f}] (L={max(ys)-min(ys):.3f}m), "
        f"Z=[{min(zs):.3f}, {max(zs):.3f}] (H={max(zs)-min(zs):.3f}m)"
    )
    return obj, tri_count


# ==============================================================================
# Glowing Turquoise Fresnel Material (Balanced Contrast for EEVEE Preview)
# ==============================================================================
def create_spirit_preview_material():
    mat = bpy.data.materials.new("StormDragonSpiritMat")
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    out.location = (650, 0)

    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.location = (280, 0)
    bsdf.inputs["Roughness"].default_value = 0.25
    bsdf.inputs["Metallic"].default_value = 0.08

    # Rich deep teal core -> glowing turquoise rim -> crisp electric aqua edge
    lw = nt.nodes.new("ShaderNodeLayerWeight")
    lw.location = (-480, 140)
    lw.inputs["Blend"].default_value = 0.30

    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.location = (-220, 140)
    ramp.color_ramp.elements[0].position = 0.12
    ramp.color_ramp.elements[0].color = (0.008, 0.14, 0.24, 1.0)
    e_mid = ramp.color_ramp.elements.new(0.55)
    e_mid.color = (0.04, 0.62, 0.74, 1.0)
    ramp.color_ramp.elements[1].position = 0.88
    ramp.color_ramp.elements[1].color = (0.58, 1.0, 0.98, 1.0)

    # Subtle scale-wave pattern driven by UV to verify clean front-to-back UV.x
    uv_node = nt.nodes.new("ShaderNodeTexCoord")
    uv_node.location = (-680, -180)
    wave = nt.nodes.new("ShaderNodeTexWave")
    wave.location = (-360, -180)
    wave.wave_type = 'BANDS'
    wave.bands_direction = 'X'
    wave.inputs["Scale"].default_value = 8.0
    wave.inputs["Distortion"].default_value = 2.0
    wave.inputs["Detail"].default_value = 1.5

    # Mix subtle cyan scale shimmer into emission only
    scale_tint = nt.nodes.new("ShaderNodeMix")
    scale_tint.data_type = 'RGBA'
    scale_tint.blend_type = 'MULTIPLY'
    scale_tint.location = (-100, -160)
    scale_tint.inputs["Factor"].default_value = 1.0
    scale_tint.inputs["B"].default_value = (0.08, 0.85, 0.92, 1.0)

    mix_em = nt.nodes.new("ShaderNodeMix")
    mix_em.data_type = 'RGBA'
    mix_em.blend_type = 'ADD'
    mix_em.location = (60, 80)
    mix_em.inputs["Factor"].default_value = 0.14

    nt.links.new(lw.outputs["Facing"], ramp.inputs["Fac"])
    nt.links.new(uv_node.outputs["UV"], wave.inputs["Vector"])
    nt.links.new(wave.outputs["Color"], scale_tint.inputs["A"])
    nt.links.new(ramp.outputs["Color"], mix_em.inputs["A"])
    nt.links.new(scale_tint.outputs["Result"], mix_em.inputs["B"])

    nt.links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(mix_em.outputs["Result"], bsdf.inputs["Emission Color"])
    bsdf.inputs["Emission Strength"].default_value = 1.05

    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return mat


# ==============================================================================
# EEVEE Preview Rendering
# ==============================================================================
def setup_preview_studio():
    scene = bpy.context.scene
    scene.render.engine = 'BLENDER_EEVEE'
    scene.render.resolution_x = 1024
    scene.render.resolution_y = 1024
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = 'PNG'
    scene.view_settings.view_transform = 'AgX'
    try:
        scene.view_settings.look = 'AgX - Medium High Contrast'
    except Exception:
        pass

    world = bpy.data.worlds.new("PreviewWorld")
    scene.world = world
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.012, 0.018, 0.030, 1.0)
        bg.inputs["Strength"].default_value = 0.45

    key_data = bpy.data.lights.new("KeyLight", type='AREA')
    key_data.energy = 85.0
    key_data.color = (0.65, 0.96, 1.0)
    key_data.size = 2.0
    key_obj = bpy.data.objects.new("KeyLight", key_data)
    bpy.context.collection.objects.link(key_obj)
    key_obj.location = (1.6, 1.8, 1.8)
    key_obj.rotation_euler = (Vector((0, -0.15, 0.05)) - key_obj.location).to_track_quat('-Z', 'Y').to_euler()

    rim_data = bpy.data.lights.new("RimLight", type='AREA')
    rim_data.energy = 140.0
    rim_data.color = (0.18, 0.68, 1.0)
    rim_data.size = 1.8
    rim_obj = bpy.data.objects.new("RimLight", rim_data)
    bpy.context.collection.objects.link(rim_obj)
    rim_obj.location = (-1.8, -1.6, 1.2)
    rim_obj.rotation_euler = (Vector((0, -0.15, 0.05)) - rim_obj.location).to_track_quat('-Z', 'Y').to_euler()

    maw_data = bpy.data.lights.new("MawGlow", type='POINT')
    maw_data.energy = 30.0
    maw_data.color = (0.25, 1.0, 0.95)
    maw_data.shadow_soft_size = 0.12
    maw_obj = bpy.data.objects.new("MawGlow", maw_data)
    bpy.context.collection.objects.link(maw_obj)
    maw_obj.location = (0.0, 0.12, -0.05)

    cam_data = bpy.data.cameras.new("PreviewCam")
    cam_data.lens = 50.0
    cam_obj = bpy.data.objects.new("PreviewCam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    scene.camera = cam_obj

    return cam_obj


def render_view(cam_obj, location, target, filename):
    cam_obj.location = Vector(location)
    direction = Vector(target) - cam_obj.location
    cam_obj.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()
    bpy.context.scene.render.filepath = os.path.join(PREVIEW_DIR, filename)
    bpy.ops.render.render(write_still=True)


# ==============================================================================
# Export Clean GLB
# ==============================================================================
def export_clean_glb(dragon_obj):
    bpy.ops.object.select_all(action='DESELECT')
    dragon_obj.select_set(True)
    bpy.context.view_layer.objects.active = dragon_obj

    bpy.ops.export_scene.gltf(
        filepath=GLB_PATH,
        export_format='GLB',
        use_selection=True,
        export_yup=True,
        export_apply=True,
        export_texcoords=True,
        export_normals=True,
        export_materials='EXPORT',
    )
    size_bytes = os.path.getsize(GLB_PATH)
    print(f"[StormDragonHead] Exported GLB: {GLB_PATH} ({size_bytes:,} bytes)")


# ==============================================================================
# Main
# ==============================================================================
def main():
    reset_scene()
    dragon_obj, tri_count = build_dragon_head_object()

    mat = create_spirit_preview_material()
    dragon_obj.data.materials.append(mat)

    cam_obj = setup_preview_studio()

    bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)
    print(f"[StormDragonHead] Saved .blend: {BLEND_PATH}")

    # 1. Hero 3/4 view
    render_view(cam_obj, location=(1.70, 1.55, 0.68), target=(0.0, -0.22, 0.08), filename="hero_34.png")
    # 2. Side profile view
    render_view(cam_obj, location=(2.45, -0.22, 0.08), target=(0.0, -0.22, 0.08), filename="side.png")
    # 3. Top-down gameplay view
    render_view(cam_obj, location=(0.0, -0.95, 2.40), target=(0.0, -0.22, 0.0), filename="top_game.png")

    export_clean_glb(dragon_obj)


if __name__ == "__main__":
    main()
