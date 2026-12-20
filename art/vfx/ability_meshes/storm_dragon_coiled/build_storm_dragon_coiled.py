import os
import math
import bpy
import bmesh
from mathutils import Vector

# ==============================================================================
# Paths
# ==============================================================================
WORK_DIR = r"C:\Users\Raiki\Projects\ShadowStorm\art\vfx\ability_meshes\storm_dragon_coiled"
PREVIEW_DIR = os.path.join(WORK_DIR, "previews")
BLEND_PATH = os.path.join(WORK_DIR, "storm_dragon_coiled.blend")
GLB_PATH = r"C:\Users\Raiki\Projects\ShadowStorm\assets\models\vfx\storm_dragon_coiled.glb"

os.makedirs(PREVIEW_DIR, exist_ok=True)
os.makedirs(os.path.dirname(GLB_PATH), exist_ok=True)


# ==============================================================================
# Clean Scene
# ==============================================================================
def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


# ==============================================================================
# Math Helpers (Catmull-Rom Spline Sampling)
# ==============================================================================
def sample_catmull_rom(ctrl_pts, n_samples):
    """Evaluates a smooth centripetal/uniform Catmull-Rom spline through ctrl_pts."""
    m = len(ctrl_pts)
    if m < 2:
        return list(ctrl_pts)
    # Pad endpoints
    ext = [ctrl_pts[0] + (ctrl_pts[0] - ctrl_pts[1])] + list(ctrl_pts) + [ctrl_pts[-1] + (ctrl_pts[-1] - ctrl_pts[-2])]
    n_segs = m - 1
    out = []
    for k in range(n_samples):
        u = (k / float(max(1, n_samples - 1))) * n_segs
        seg = min(int(u), n_segs - 1)
        t = u - seg
        p0, p1, p2, p3 = ext[seg], ext[seg + 1], ext[seg + 2], ext[seg + 3]
        t2 = t * t
        t3 = t2 * t
        pt = 0.5 * (
            (2.0 * p1)
            + (-p0 + p2) * t
            + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
            + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
        )
        out.append(pt)
    return out


def interp_list(vals, n_samples):
    """Linearly interpolates a list of scalar radii to n_samples."""
    m = len(vals)
    if m == 1:
        return [vals[0]] * n_samples
    out = []
    for k in range(n_samples):
        u = (k / float(max(1, n_samples - 1))) * (m - 1)
        i0 = min(int(u), m - 2)
        frac = u - i0
        out.append(vals[i0] * (1.0 - frac) + vals[i0 + 1] * frac)
    return out


# ==============================================================================
# Spiral Spine Mathematics (Blender Z-up -> glTF/Godot Y-up)
# ==============================================================================
TURNS = 1.35
THETA_HEAD = -0.16 * math.pi  # Front-right in top-down view, heading up-right


def spine_pos(t: float) -> Vector:
    """
    t = 0.0 -> head/neck base at Z ~ 3.20 m
    t = 1.0 -> tail tip at Z ~ 0.40 m
    Coiled radius ~2.60 m (diameter ~5.2 m), 1.35-turn upward spiral centered at (0,0,0).
    """
    theta = THETA_HEAD - t * TURNS * 2.0 * math.pi
    head_flare = 0.24 * max(0.0, 1.0 - t / 0.09) ** 2
    r = 2.62 + 0.14 * math.sin(t * 3.0 * math.pi) - 0.18 * t + head_flare
    z = 3.20 - 2.80 * (t ** 0.96) + 0.12 * math.sin(t * 4.0 * math.pi) * (1.0 - 0.5 * t)
    return Vector((r * math.cos(theta), r * math.sin(theta), z))


def spine_frame(t: float):
    """
    Returns (pos, T_fwd, N_up, B_right):
      - T_fwd points toward the head (direction of travel, -d(pos)/dt)
      - N_up points dorsal (+Z tilted outward ~30 deg for top-down dorsal mane readability)
      - B_right = T_fwd x N_up (points outward from the coil)
    """
    eps = 0.0015
    p0 = spine_pos(max(0.0, t - eps))
    p1 = spine_pos(min(1.0, t + eps))
    t_fwd = (p0 - p1).normalized()

    p = spine_pos(t)
    rad_out = Vector((p.x, p.y, 0.0))
    rad_out = rad_out.normalized() if rad_out.length > 1e-5 else Vector((1.0, 0.0, 0.0))

    up_hint = (Vector((0.0, 0.0, 0.84)) + rad_out * 0.52).normalized()
    n_up = (up_hint - t_fwd * up_hint.dot(t_fwd)).normalized()
    b_right = t_fwd.cross(n_up).normalized()
    n_up = b_right.cross(t_fwd).normalized()
    return p, t_fwd, n_up, b_right


def body_radius(t: float) -> float:
    """Muscular chest/shoulders (~0.48 m) tapering smoothly to whip tail (~0.08 m)."""
    if t < 0.08:
        s = t / 0.08
        smooth = s * s * (3.0 - 2.0 * s)
        return 0.35 + 0.13 * smooth
    elif t < 0.22:
        s = (t - 0.08) / 0.14
        return 0.48 - 0.03 * s
    else:
        s = (t - 0.22) / 0.78
        return 0.45 * ((1.0 - s) ** 0.78) + 0.08 * (s ** 0.78)


# ==============================================================================
# BMesh Lofting & Sculpted Flame Blade Helpers
# ==============================================================================
def add_lofted_tube(bm, uv_layer, rings, ring_u, mat_index=0, cap_start=True, cap_end=True,
                    uv_v_scale=1.0, smooth=True):
    n_rings = len(rings)
    m = len(rings[0])
    vert_rings = [[bm.verts.new(pt) for pt in ring] for ring in rings]

    for i in range(n_rings - 1):
        u0 = ring_u[i]
        u1 = ring_u[i + 1]
        r0 = vert_rings[i]
        r1 = vert_rings[i + 1]
        for j in range(m):
            jn = (j + 1) % m
            v0 = (j / m) * uv_v_scale
            v1 = ((j + 1) / m) * uv_v_scale
            try:
                f = bm.faces.new((r0[j], r0[jn], r1[jn], r1[j]))
                f.material_index = mat_index
                f.smooth = smooth
                f.loops[0][uv_layer].uv = (u0, v0)
                f.loops[1][uv_layer].uv = (u0, v1)
                f.loops[2][uv_layer].uv = (u1, v1)
                f.loops[3][uv_layer].uv = (u1, v0)
            except ValueError:
                pass

    if cap_start and m >= 3:
        center = sum(rings[0], Vector()) / m
        vc = bm.verts.new(center)
        r0 = vert_rings[0]
        u0 = ring_u[0]
        for j in range(m):
            jn = (j + 1) % m
            try:
                f = bm.faces.new((vc, r0[jn], r0[j]))
                f.material_index = mat_index
                f.smooth = smooth
                f.loops[0][uv_layer].uv = (u0, 0.5 * uv_v_scale)
                f.loops[1][uv_layer].uv = (u0, ((j + 1) / m) * uv_v_scale)
                f.loops[2][uv_layer].uv = (u0, (j / m) * uv_v_scale)
            except ValueError:
                pass

    if cap_end and m >= 3:
        center = sum(rings[-1], Vector()) / m
        vc = bm.verts.new(center)
        r_last = vert_rings[-1]
        u_last = ring_u[-1]
        for j in range(m):
            jn = (j + 1) % m
            try:
                f = bm.faces.new((vc, r_last[j], r_last[jn]))
                f.material_index = mat_index
                f.smooth = smooth
                f.loops[0][uv_layer].uv = (u_last, 0.5 * uv_v_scale)
                f.loops[1][uv_layer].uv = (u_last, (j / m) * uv_v_scale)
                f.loops[2][uv_layer].uv = (u_last, ((j + 1) / m) * uv_v_scale)
            except ValueError:
                pass


def add_flame_spike(bm, uv_layer, root, dir_vec, up_vec, side_vec,
                    length, base_width, base_thick, curl_up=0.28, curl_side=0.0,
                    s_wave=0.08, steps=5, u_base=0.0, u_span=0.10, mat_index=1):
    """
    Sculpted 3D stylized anime flame lock / fin blade with graceful S-curve sweep
    and diamond 4-sided cross section tapering to a sharp whipped tip.
    """
    d = dir_vec.normalized()
    u = (up_vec - d * up_vec.dot(d))
    u = u.normalized() if u.length > 1e-4 else Vector((0.0, 0.0, 1.0))
    s = d.cross(u).normalized()
    u = s.cross(d).normalized()

    rings = []
    ring_u = []
    for i in range(steps):
        frac = i / float(steps)
        # Flowing S-curve flame centerline
        c_up = curl_up * (frac ** 1.65) + s_wave * math.sin(frac * math.pi)
        c_sd = curl_side * (frac ** 1.55)
        p = root + d * (length * frac) + u * (length * c_up) + s * (length * c_sd)

        # Full, lush blade profile that swells slightly near base then whips to a sharp tip
        profile = math.sin((1.0 - frac * 0.88) * math.pi * 0.5) * (1.0 - 0.12 * frac)
        w = base_width * profile
        th = base_thick * (1.0 - frac * 0.85)

        ring = [
            p + u * (w * 0.78),
            p + s * (th * 0.58),
            p - u * (w * 0.36),
            p - s * (th * 0.58),
        ]
        rings.append(ring)
        ring_u.append(u_base + frac * u_span)

    tip = root + d * length + u * (length * curl_up) + s * (length * curl_side)
    tip_v = bm.verts.new(tip)

    vert_rings = [[bm.verts.new(pt) for pt in ring] for ring in rings]
    m = 4
    for i in range(steps - 1):
        u0 = ring_u[i]
        u1 = ring_u[i + 1]
        r0 = vert_rings[i]
        r1 = vert_rings[i + 1]
        for j in range(m):
            jn = (j + 1) % m
            try:
                f = bm.faces.new((r0[j], r0[jn], r1[jn], r1[j]))
                f.material_index = mat_index
                f.smooth = True
                f.loops[0][uv_layer].uv = (u0, j / m)
                f.loops[1][uv_layer].uv = (u0, (j + 1) / m)
                f.loops[2][uv_layer].uv = (u1, (j + 1) / m)
                f.loops[3][uv_layer].uv = (u1, j / m)
            except ValueError:
                pass

    r_last = vert_rings[-1]
    u_last = ring_u[-1]
    u_tip = u_base + u_span
    for j in range(m):
        jn = (j + 1) % m
        try:
            f = bm.faces.new((r_last[j], r_last[jn], tip_v))
            f.material_index = mat_index
            f.smooth = True
            f.loops[0][uv_layer].uv = (u_last, j / m)
            f.loops[1][uv_layer].uv = (u_last, (j + 1) / m)
            f.loops[2][uv_layer].uv = (u_tip, (j + 0.5) / m)
        except ValueError:
            pass


def add_curved_tube(bm, uv_layer, points, radii, radial_segs=6, u_start=0.0, u_end=0.2,
                    mat_index=0, cap_start=False, cap_end=True, oval_aspect=1.0):
    n = len(points)
    rings = []
    ring_u = []

    prev_up = Vector((0.0, 0.0, 1.0))
    for i in range(n):
        if i == 0:
            tang = (points[1] - points[0]).normalized()
        elif i == n - 1:
            tang = (points[-1] - points[-2]).normalized()
        else:
            tang = (points[i + 1] - points[i - 1]).normalized()

        up = prev_up - tang * prev_up.dot(tang)
        if up.length < 1e-4:
            alt = Vector((1.0, 0.0, 0.0)) if abs(tang.x) < 0.8 else Vector((0.0, 1.0, 0.0))
            up = (alt - tang * alt.dot(tang)).normalized()
        else:
            up.normalize()
        side = tang.cross(up).normalized()
        up = side.cross(tang).normalized()
        prev_up = up

        r = radii[i]
        ring = []
        for j in range(radial_segs):
            ang = (j / radial_segs) * 2.0 * math.pi
            pt = points[i] + side * (math.cos(ang) * r) + up * (math.sin(ang) * r * oval_aspect)
            ring.append(pt)
        rings.append(ring)
        ring_u.append(u_start + (i / max(1, n - 1)) * (u_end - u_start))

    add_lofted_tube(bm, uv_layer, rings, ring_u, mat_index=mat_index,
                    cap_start=cap_start, cap_end=cap_end)


# ==============================================================================
# 1. Build Coiled Sinuous Body
# ==============================================================================
def build_body(bm, uv_layer):
    n_len = 58
    n_rad = 12
    rings = []
    ring_u = []

    for i in range(n_len):
        t = i / float(n_len - 1)
        pos, t_fwd, n_up, b_right = spine_frame(t)
        rad = body_radius(t)

        ring = []
        for j in range(n_rad):
            ang = (j / n_rad) * 2.0 * math.pi
            ca = math.cos(ang)
            sa = math.sin(ang)

            rx = rad * 0.96
            ry = rad * 1.07
            dorsal_crest = 0.14 * rad * (max(0.0, sa) ** 3)
            belly_flat = -0.07 * rad * (max(0.0, -sa) ** 2)
            muscle = 1.0 + 0.028 * math.sin(t * 24.0 * math.pi)

            pt = (pos
                  + b_right * (ca * rx * muscle)
                  + n_up * (sa * ry * muscle + dorsal_crest + belly_flat))
            ring.append(pt)

        rings.append(ring)
        ring_u.append(t)

    add_lofted_tube(bm, uv_layer, rings, ring_u, mat_index=0, cap_start=True, cap_end=True)


# ==============================================================================
# 2. Build Sculpted Roaring Dragon Head, Branched Antlers, Smooth Whiskers & Mane
# ==============================================================================
def build_head_assembly(bm, uv_layer):
    pos0, t_fwd, n_up, b_right = spine_frame(0.0)
    # Pitch head slightly upward & outward for dramatic roaring silhouette
    fwd = (t_fwd + n_up * 0.16 + b_right * 0.18).normalized()
    up = (n_up - fwd * n_up.dot(fwd)).normalized()
    right = fwd.cross(up).normalized()
    up = right.cross(fwd).normalized()

    origin = pos0 - fwd * 0.14

    def hpt(x_fwd, y_right, z_up):
        return origin + fwd * x_fwd + right * y_right + up * z_up

    # --- 2A. Sculpted Upper Cranium & Fierce Eastern Dragon Snout ---
    # (x, width, h_top, h_bot, brow_ridge, nostril_flare, nose_lift, u_val)
    snout_slices = [
        (0.00, 0.36, 0.35, -0.26, 0.00, 0.00,  0.00, 0.020),  # Neck join
        (0.20, 0.45, 0.43, -0.20, 0.06, 0.00,  0.00, 0.016),  # Broad jaw hinge / cheeks
        (0.42, 0.46, 0.46, -0.08, 0.22, 0.00,  0.02, 0.012),  # Fierce angular brow ridge
        (0.66, 0.34, 0.33, -0.02, 0.12, 0.00,  0.01, 0.009),  # Recessed eye socket / snout bridge
        (0.94, 0.25, 0.24,  0.00, 0.02, 0.02,  0.01, 0.006),  # Sleek tapered snout bridge
        (1.22, 0.27, 0.26,  0.00, 0.00, 0.14,  0.05, 0.003),  # Flared nostril bosses
        (1.42, 0.18, 0.21,  0.03, 0.00, 0.12,  0.10, 0.001),  # Upturned dragon nose crest
        (1.56, 0.06, 0.09,  0.05, 0.00, 0.01,  0.09, 0.000),  # Crisp tapered snout tip
    ]
    m_rad = 14
    rings = []
    ring_u = []
    for (x, w, h_top, h_bot, brow, nost, lift, uval) in snout_slices:
        ring = []
        for j in range(m_rad):
            ang = (j / m_rad) * 2.0 * math.pi
            ca = math.cos(ang)
            sa = math.sin(ang)

            y = ca * w
            if sa >= 0.0:
                z = sa * h_top + lift
                ridge_mask = math.exp(-((abs(ca) - 0.62) ** 2) / 0.11) * max(0.0, sa)
                z += (brow + nost) * ridge_mask
                y += math.copysign((brow * 0.36 + nost * 0.52) * ridge_mask, ca)
                center_mask = math.exp(-(ca ** 2) / 0.08) * sa
                z -= (brow * 0.24) * center_mask
            else:
                z = -abs(sa) * abs(h_bot) + lift * 0.5
                lip_mask = math.exp(-((abs(ca) - 0.85) ** 2) / 0.09)
                y += math.copysign(0.045 * lip_mask, ca)

            ring.append(hpt(x, y, z))
        rings.append(ring)
        ring_u.append(uval)

    add_lofted_tube(bm, uv_layer, rings, ring_u, mat_index=0, cap_start=True, cap_end=True)

    # --- 2B. Wide-Open Roaring Lower Jaw (~44 deg open) ---
    jaw_hinge = hpt(0.28, 0.0, -0.15)
    jaw_ang = math.radians(-44.0)
    j_fwd = (fwd * math.cos(jaw_ang) + up * math.sin(jaw_ang)).normalized()
    j_up = (up * math.cos(jaw_ang) - fwd * math.sin(jaw_ang)).normalized()

    def jpt(x_f, y_r, z_u):
        return jaw_hinge + j_fwd * x_f + right * y_r + j_up * z_u

    jaw_slices = [
        (0.00, 0.29,  0.07, -0.15, 0.020),
        (0.28, 0.26,  0.06, -0.16, 0.015),
        (0.60, 0.22,  0.05, -0.15, 0.010),
        (0.92, 0.17,  0.06, -0.13, 0.005),
        (1.16, 0.11,  0.08, -0.09, 0.002),
        (1.28, 0.05,  0.05, -0.04, 0.000),
    ]
    j_rings = []
    j_u = []
    jm = 10
    for (x, w, ht, hb, uv) in jaw_slices:
        ring = []
        for j in range(jm):
            ang = (j / jm) * 2.0 * math.pi
            ca = math.cos(ang)
            sa = math.sin(ang)
            y = ca * w
            z = sa * ht if sa >= 0 else sa * abs(hb)
            ring.append(jpt(x, y, z))
        j_rings.append(ring)
        j_u.append(uv)
    add_lofted_tube(bm, uv_layer, j_rings, j_u, mat_index=0, cap_start=True, cap_end=True)

    # Flowing chin beard flame tuft (swept cleanly back under chin)
    for b_idx, (bx, bs, blen) in enumerate([(0.82, 0.0, 0.56), (0.64, 0.11, 0.42), (0.64, -0.11, 0.42)]):
        add_flame_spike(
            bm, uv_layer,
            root=jpt(bx, bs, -0.10),
            dir_vec=(-j_fwd * 0.72 - j_up * 0.65 + right * (bs * 1.4)).normalized(),
            up_vec=j_fwd, side_vec=right,
            length=blen, base_width=0.12, base_thick=0.07,
            curl_up=-0.20, steps=4, u_base=0.01, u_span=0.05, mat_index=1
        )

    # --- 2C. Fierce Glowing Eyes (under brow ridge) ---
    for side in (-1.0, 1.0):
        eye_ctrl = [
            hpt(0.46, side * 0.34, 0.25),
            hpt(0.56, side * 0.36, 0.23),
            hpt(0.68, side * 0.32, 0.20),
        ]
        eye_pts = sample_catmull_rom(eye_ctrl, 5)
        add_curved_tube(bm, uv_layer, eye_pts, [0.018, 0.062, 0.070, 0.048, 0.014],
                        radial_segs=6, u_start=0.0, u_end=0.02, mat_index=1,
                        cap_start=True, cap_end=True)

    # --- 2D. Bold Sharp Upper & Lower Fangs ---
    for side in (-1.0, 1.0):
        # Hero upper canine fang
        add_flame_spike(
            bm, uv_layer,
            root=hpt(1.18, side * 0.17, 0.01),
            dir_vec=(-up * 0.90 - fwd * 0.28 + right * (side * 0.12)).normalized(),
            up_vec=fwd, side_vec=right,
            length=0.28, base_width=0.052, base_thick=0.046,
            curl_up=-0.22, s_wave=0.0, steps=3, u_base=0.0, u_span=0.02, mat_index=1
        )
        # Secondary upper fang
        add_flame_spike(
            bm, uv_layer,
            root=hpt(0.88, side * 0.20, -0.01),
            dir_vec=(-up * 0.92 - fwd * 0.22).normalized(),
            up_vec=fwd, side_vec=right,
            length=0.18, base_width=0.040, base_thick=0.036,
            curl_up=-0.14, s_wave=0.0, steps=3, u_base=0.0, u_span=0.02, mat_index=1
        )
        # Hero lower canine fang
        add_flame_spike(
            bm, uv_layer,
            root=jpt(0.96, side * 0.12, 0.04),
            dir_vec=(j_up * 0.92 + j_fwd * 0.25 + right * (side * 0.10)).normalized(),
            up_vec=j_fwd, side_vec=right,
            length=0.25, base_width=0.046, base_thick=0.042,
            curl_up=-0.18, s_wave=0.0, steps=3, u_base=0.0, u_span=0.02, mat_index=1
        )
        # Secondary lower fang
        add_flame_spike(
            bm, uv_layer,
            root=jpt(0.68, side * 0.16, 0.03),
            dir_vec=(j_up * 0.94 + j_fwd * 0.18).normalized(),
            up_vec=j_fwd, side_vec=right,
            length=0.16, base_width=0.036, base_thick=0.032,
            curl_up=-0.12, s_wave=0.0, steps=3, u_base=0.0, u_span=0.02, mat_index=1
        )

    # --- 2E. Pair of Branched Swept-Back Dragon Antlers (Smooth Catmull-Rom, Dark Indigo/Cyan) ---
    for side in (-1.0, 1.0):
        beam_ctrl = [
            hpt(0.36, side * 0.20, 0.40),
            hpt(0.06, side * 0.34, 0.60),
            hpt(-0.34, side * 0.46, 0.76),
            hpt(-0.82, side * 0.48, 0.84),
            hpt(-1.32, side * 0.36, 0.92),
            hpt(-1.68, side * 0.20, 1.04),
        ]
        beam_pts = sample_catmull_rom(beam_ctrl, 11)
        beam_r = interp_list([0.090, 0.075, 0.060, 0.048, 0.030, 0.010], 11)
        add_curved_tube(bm, uv_layer, beam_pts, beam_r, radial_segs=7,
                        u_start=0.0, u_end=0.18, mat_index=2, cap_start=True, cap_end=True)

        # Lower branch tine
        tine1_ctrl = [
            beam_pts[4],
            hpt(-0.52, side * 0.62, 0.96),
            hpt(-0.78, side * 0.70, 1.18),
            hpt(-0.98, side * 0.64, 1.38),
        ]
        tine1_pts = sample_catmull_rom(tine1_ctrl, 7)
        tine1_r = interp_list([0.052, 0.038, 0.024, 0.008], 7)
        add_curved_tube(bm, uv_layer, tine1_pts, tine1_r, radial_segs=6,
                        u_start=0.05, u_end=0.16, mat_index=2, cap_start=False, cap_end=True)

        # Upper branch tine
        tine2_ctrl = [
            beam_pts[6],
            hpt(-0.96, side * 0.54, 1.04),
            hpt(-1.24, side * 0.50, 1.24),
        ]
        tine2_pts = sample_catmull_rom(tine2_ctrl, 6)
        tine2_r = interp_list([0.042, 0.026, 0.008], 6)
        add_curved_tube(bm, uv_layer, tine2_pts, tine2_r, radial_segs=6,
                        u_start=0.08, u_end=0.18, mat_index=2, cap_start=False, cap_end=True)

    # --- 2F. Pair of Silky Smooth Flowing Eastern Dragon Whiskers (Catmull-Rom 16 samples!) ---
    for side in (-1.0, 1.0):
        # Primary long sweeping lower whisker (~2.3 m silky ribbon)
        w1_ctrl = [
            hpt(1.16, side * 0.24, 0.08),
            hpt(1.26, side * 0.46, 0.02),
            hpt(0.96, side * 0.74, -0.14),
            hpt(0.46, side * 0.92, -0.34),
            hpt(-0.16, side * 0.90, -0.44),
            hpt(-0.82, side * 0.72, -0.38),
            hpt(-1.42, side * 0.46, -0.20),
            hpt(-1.90, side * 0.28, -0.02),
        ]
        w1_pts = sample_catmull_rom(w1_ctrl, 16)
        w1_r = interp_list([0.044, 0.038, 0.033, 0.028, 0.024, 0.019, 0.013, 0.007], 16)
        add_curved_tube(bm, uv_layer, w1_pts, w1_r, radial_segs=5,
                        u_start=0.0, u_end=0.22, mat_index=1, cap_start=True, cap_end=True)

        # Secondary upper brow/snout streamer (~1.3 m)
        w2_ctrl = [
            hpt(1.06, side * 0.22, 0.18),
            hpt(0.96, side * 0.48, 0.34),
            hpt(0.56, side * 0.70, 0.48),
            hpt(0.02, side * 0.74, 0.52),
            hpt(-0.56, side * 0.62, 0.46),
        ]
        w2_pts = sample_catmull_rom(w2_ctrl, 11)
        w2_r = interp_list([0.032, 0.028, 0.022, 0.015, 0.007], 11)
        add_curved_tube(bm, uv_layer, w2_pts, w2_r, radial_segs=5,
                        u_start=0.0, u_end=0.14, mat_index=1, cap_start=True, cap_end=True)

    # --- 2G. Lush Layered Flame-Mane Spikes (19 sculpted curved locks swept cleanly backward) ---
    # Tier 1: 12 radial locks behind cheeks/brow/jaw (hugging neck cleanly on underside!)
    n_t1 = 12
    for i in range(n_t1):
        ang = (i / n_t1) * 2.0 * math.pi
        ca = math.cos(ang)
        sa = math.sin(ang)
        # Anchor behind jaw hinge so open roaring mouth stays 100% crisp and unobstructed
        x_root = 0.16 - 0.12 * max(0.0, -sa)
        root = hpt(x_root, ca * (0.34 + 0.05 * abs(ca)), sa * 0.30 + 0.06)

        out_dir = (right * ca + up * sa).normalized()
        if sa < -0.25:
            # Lower throat/jaw locks sweep tightly backward along the neck instead of hanging straight down
            dir_v = (-fwd * 0.94 + right * (ca * 0.26) + up * (sa * 0.18)).normalized()
            length = 0.62 + 0.14 * abs(ca)
            bw = 0.15
        else:
            dir_v = (-fwd * 0.86 + out_dir * 0.48).normalized()
            length = 0.92 + 0.34 * max(0.0, sa) + 0.20 * abs(ca) + 0.08 * math.sin(i * 2.1)
            bw = 0.21 + 0.06 * max(0.0, sa)

        side_v = dir_v.cross(out_dir)
        side_v = side_v.normalized() if side_v.length > 1e-4 else right
        up_v = side_v.cross(dir_v).normalized()

        bt = 0.11 + 0.03 * abs(ca)
        add_flame_spike(
            bm, uv_layer,
            root=root, dir_vec=dir_v, up_vec=up_v, side_vec=side_v,
            length=length, base_width=bw, base_thick=bt,
            curl_up=0.22 + 0.06 * math.sin(i * 1.7) if sa >= -0.25 else 0.10,
            curl_side=0.07 * ca,
            s_wave=0.09, steps=5, u_base=0.01, u_span=0.10, mat_index=1
        )

    # Tier 2: 7 lush longer neck-collar flame plumes behind Tier 1
    p_nk, t_nk, u_nk, r_nk = spine_frame(0.05)
    for i in range(7):
        ang = (i / 7.0) * math.pi * 1.5 - math.pi * 0.25  # upper & side collar arc
        ca = math.cos(ang)
        sa = math.sin(ang)
        out_dir = (r_nk * ca + u_nk * sa).normalized()
        root = p_nk + out_dir * 0.36
        dir_v = (-t_nk * 0.90 + out_dir * 0.42).normalized()
        side_v = dir_v.cross(out_dir)
        side_v = side_v.normalized() if side_v.length > 1e-4 else r_nk
        up_v = side_v.cross(dir_v).normalized()

        length = 1.10 + 0.26 * max(0.0, sa) + 0.14 * abs(ca)
        add_flame_spike(
            bm, uv_layer,
            root=root, dir_vec=dir_v, up_vec=up_v, side_vec=side_v,
            length=length, base_width=0.24, base_thick=0.13,
            curl_up=0.28, curl_side=0.06 * ca,
            s_wave=0.10, steps=5, u_base=0.04, u_span=0.12, mat_index=1
        )


# ==============================================================================
# 3. Build Continuous Sweeping Dorsal Flame-Fin Spine + Tail-Tip Flame Plumes
# ==============================================================================
def build_dorsal_and_tail_fins(bm, uv_layer):
    # 32 overlapping, swept-back jagged flame-fin blades running seamlessly neck -> tail
    n_fins = 32
    for i in range(n_fins):
        frac = i / float(n_fins - 1)
        t = 0.04 + frac * 0.92
        pos, t_fwd, n_up, b_right = spine_frame(t)
        rad = body_radius(t)

        # Deeply seated on dorsal ridge so continuous with zero gaps
        root = pos + n_up * (rad * 0.84)

        lean = 0.14 * math.sin(i * 1.8)
        # Sweep strongly back along -t_fwd and flare outward/upward along n_up
        dir_v = (-t_fwd * 0.84 + n_up * 0.50 + b_right * lean).normalized()
        side_v = b_right
        up_v = side_v.cross(dir_v).normalized()

        scale = 1.0 - 0.54 * (frac ** 0.82)
        rhythm = 1.0 + 0.20 * math.sin(i * 2.3)
        length = (1.08 * scale) * rhythm
        bw = (0.27 * scale) * (0.92 + 0.14 * math.cos(i * 1.6))
        bt = 0.11 * scale

        add_flame_spike(
            bm, uv_layer,
            root=root, dir_vec=dir_v, up_vec=up_v, side_vec=side_v,
            length=length, base_width=bw, base_thick=bt,
            curl_up=0.30, curl_side=0.07 * math.sin(i * 1.4),
            s_wave=0.10, steps=4, u_base=t, u_span=0.07, mat_index=1
        )

    # Flaring fan of 7 sweeping tail-tip flame plumes at t = 0.98
    p_tail, t_tail, u_tail, r_tail = spine_frame(0.985)
    fan_configs = [
        (0.0,   10.0, 1.35, 0.28, 0.11),   # Hero central tail flame plume
        (22.0,  16.0, 1.12, 0.22, 0.09),
        (-22.0, 16.0, 1.12, 0.22, 0.09),
        (42.0,   4.0, 0.90, 0.18, 0.08),
        (-42.0,  4.0, 0.90, 0.18, 0.08),
        (16.0, -14.0, 0.84, 0.17, 0.08),
        (-16.0,-14.0, 0.84, 0.17, 0.08),
    ]
    for idx, (yaw_d, pitch_d, flen, fw, fth) in enumerate(fan_configs):
        yr = math.radians(yaw_d)
        pr = math.radians(pitch_d)
        dir_v = (-t_tail * math.cos(yr) * math.cos(pr)
                 + r_tail * math.sin(yr)
                 + u_tail * math.sin(pr)).normalized()
        side_v = dir_v.cross(u_tail)
        side_v = side_v.normalized() if side_v.length > 1e-4 else r_tail
        up_v = side_v.cross(dir_v).normalized()

        root = p_tail + t_tail * 0.08
        add_flame_spike(
            bm, uv_layer,
            root=root, dir_vec=dir_v, up_vec=up_v, side_vec=side_v,
            length=flen, base_width=fw, base_thick=fth,
            curl_up=0.26 + 0.06 * (idx % 2),
            curl_side=0.10 * math.sin(yr),
            s_wave=0.10, steps=5, u_base=0.92, u_span=0.08, mat_index=1
        )


# ==============================================================================
# 4. Build 4 Muscular Anatomical Clawed Limbs (Smooth Splines + Hooked Claws + Elbow Tufts)
# ==============================================================================
def build_single_limb(bm, uv_layer, t_attach, side_sign, is_foreleg=True):
    """
    side_sign: +1.0 = outer side of coil, -1.0 = inner side of coil.
    Uses smooth Catmull-Rom splines so elbows/knees bend organically with muscular taper!
    """
    pos, t_fwd, n_up, b_right = spine_frame(t_attach)
    rad = body_radius(t_attach)
    s = side_sign

    # Deeply embedded shoulder/hip root
    p_root = pos + b_right * (s * rad * 0.35) - n_up * (rad * 0.30)

    if is_foreleg:
        if s > 0:  # Outer foreleg: sweeping dynamically outward & forward-downward (hero pose!)
            p_shld = pos + b_right * (rad * 0.85) - n_up * (rad * 0.42) + t_fwd * 0.08
            p_elbw = p_shld + b_right * 0.42 - t_fwd * 0.48 - n_up * 0.24
            p_wrst = p_elbw + b_right * 0.48 + t_fwd * 0.42 - n_up * 0.24
            p_paw  = p_wrst + b_right * 0.20 + t_fwd * 0.24 - n_up * 0.08
        else:  # Inner foreleg: reaching dynamically forward & slightly inward-down
            p_shld = pos - b_right * (rad * 0.80) - n_up * (rad * 0.45) + t_fwd * 0.14
            p_elbw = p_shld - b_right * 0.36 - t_fwd * 0.38 - n_up * 0.28
            p_wrst = p_elbw - b_right * 0.28 + t_fwd * 0.52 - n_up * 0.22
            p_paw  = p_wrst - b_right * 0.14 + t_fwd * 0.24 - n_up * 0.08
        ctrl_r = [0.26, 0.22, 0.16, 0.11, 0.14]
    else:
        if s > 0:  # Outer hindleg: powerful swept-back lunge outward
            p_shld = pos + b_right * (rad * 0.80) - n_up * (rad * 0.38) - t_fwd * 0.06
            p_elbw = p_shld + b_right * 0.44 - t_fwd * 0.46 - n_up * 0.20
            p_wrst = p_elbw + b_right * 0.44 + t_fwd * 0.22 - n_up * 0.24
            p_paw  = p_wrst + b_right * 0.20 + t_fwd * 0.16 - n_up * 0.08
        else:  # Inner hindleg
            p_shld = pos - b_right * (rad * 0.76) - n_up * (rad * 0.40) - t_fwd * 0.06
            p_elbw = p_shld - b_right * 0.36 - t_fwd * 0.38 - n_up * 0.24
            p_wrst = p_elbw - b_right * 0.26 + t_fwd * 0.26 - n_up * 0.22
            p_paw  = p_wrst - b_right * 0.14 + t_fwd * 0.16 - n_up * 0.08
        ctrl_r = [0.24, 0.20, 0.14, 0.10, 0.13]

    ctrl_pts = [p_root, p_shld, p_elbw, p_wrst, p_paw]
    smooth_pts = sample_catmull_rom(ctrl_pts, 11)
    # Anatomical muscle bulge along upper arm/thigh & forearm/calf, pinched slightly at wrist
    smooth_r = [
        ctrl_r[0],
        ctrl_r[0] * 0.96,
        ctrl_r[1] * 1.04,  # shoulder/thigh bulge
        ctrl_r[1] * 0.92,
        ctrl_r[2] * 0.94,  # elbow/knee
        ctrl_r[2] * 1.02,  # forearm/calf muscle
        ctrl_r[2] * 0.86,
        ctrl_r[3] * 0.95,  # slim wrist/ankle
        ctrl_r[3] * 1.05,
        ctrl_r[4] * 1.05,  # flared dragon palm
        ctrl_r[4] * 0.80,
    ]
    add_curved_tube(bm, uv_layer, smooth_pts, smooth_r, radial_segs=8,
                    u_start=t_attach, u_end=min(0.98, t_attach + 0.14),
                    mat_index=0, cap_start=True, cap_end=True, oval_aspect=1.08)

    # Paw frame
    paw_fwd = (smooth_pts[-1] - smooth_pts[-3]).normalized()
    paw_up = (n_up - paw_fwd * n_up.dot(paw_fwd)).normalized()
    paw_side = paw_fwd.cross(paw_up).normalized()

    # 4 Bold Splayed Hooked Dragon Claws
    claw_angles = [-46.0, -14.0, 18.0, 52.0]
    claw_lengths = [0.34, 0.44, 0.42, 0.30]
    for ang_d, clen in zip(claw_angles, claw_lengths):
        ar = math.radians(ang_d)
        c_dir = (paw_fwd * math.cos(ar) + paw_side * math.sin(ar) - paw_up * 0.12).normalized()
        c_root = smooth_pts[-2] + paw_side * (math.sin(ar) * 0.09) + paw_fwd * 0.06
        c_side = c_dir.cross(paw_up)
        c_side = c_side.normalized() if c_side.length > 1e-4 else paw_side
        c_up = c_side.cross(c_dir).normalized()
        add_flame_spike(
            bm, uv_layer,
            root=c_root, dir_vec=c_dir, up_vec=c_up, side_vec=c_side,
            length=clen, base_width=0.068, base_thick=0.056,
            curl_up=-0.46, s_wave=0.08, steps=4,
            u_base=t_attach + 0.12, u_span=0.04, mat_index=1
        )

    # 3 Lush Swept-Back Elbow Flame Tufts (anchored right on the smooth elbow curve!)
    elbow_pt = smooth_pts[5]
    elbw_back = (smooth_pts[4] - smooth_pts[7]).normalized()
    elbw_out = (smooth_pts[5] - smooth_pts[2]).normalized()
    tuft_base_dir = (elbw_back * 0.62 + elbw_out * 0.45 - t_fwd * 0.45).normalized()
    tuft_side = tuft_base_dir.cross(n_up)
    tuft_side = tuft_side.normalized() if tuft_side.length > 1e-4 else b_right
    tuft_up = tuft_side.cross(tuft_base_dir).normalized()

    tuft_specs = [
        (0.0,   0.0,  0.68, 0.15, 0.08),
        (20.0,  16.0, 0.54, 0.12, 0.07),
        (-20.0,-12.0, 0.50, 0.11, 0.07),
    ]
    for yaw_d, pit_d, tlen, tw, tth in tuft_specs:
        yr = math.radians(yaw_d)
        pr = math.radians(pit_d)
        td = (tuft_base_dir * math.cos(yr) + tuft_side * math.sin(yr) + tuft_up * math.sin(pr)).normalized()
        add_flame_spike(
            bm, uv_layer,
            root=elbow_pt - td * 0.06,
            dir_vec=td, up_vec=tuft_up, side_vec=tuft_side,
            length=tlen, base_width=tw, base_thick=tth,
            curl_up=0.26, s_wave=0.08, steps=4,
            u_base=t_attach + 0.05, u_span=0.07, mat_index=1
        )


def build_all_limbs(bm, uv_layer):
    build_single_limb(bm, uv_layer, t_attach=0.16, side_sign=+1.0, is_foreleg=True)
    build_single_limb(bm, uv_layer, t_attach=0.19, side_sign=-1.0, is_foreleg=True)
    build_single_limb(bm, uv_layer, t_attach=0.55, side_sign=+1.0, is_foreleg=False)
    build_single_limb(bm, uv_layer, t_attach=0.58, side_sign=-1.0, is_foreleg=False)


# ==============================================================================
# Materials (Rich Translucent Turquoise/Cyan Fresnel Spirit Preview)
# ==============================================================================
def create_materials():
    mats = []

    # 0: Spirit Body (Deep translucent teal-cyan core, vibrant glowing aqua Fresnel rim)
    m_body = bpy.data.materials.new("Mat_SpiritBody")
    m_body.use_nodes = True
    nt = m_body.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Base Color"].default_value = (0.01, 0.36, 0.48, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.20

    lw = nt.nodes.new("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = 0.42

    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.12
    ramp.color_ramp.elements[0].color = (0.002, 0.18, 0.34, 1.0)   # Rich deep storm-teal core
    e1 = ramp.color_ramp.elements.new(0.56)
    e1.color = (0.00, 0.78, 0.84, 1.0)                              # Electric turquoise mid
    ramp.color_ramp.elements[1].position = 0.92
    ramp.color_ramp.elements[1].color = (0.35, 1.0, 0.95, 1.0)      # Bright aqua Fresnel rim

    # UV-driven scale pattern for preview readability (verifies UV.x/UV.y flow!)
    uv_node = nt.nodes.new("ShaderNodeTexCoord")
    mapping = nt.nodes.new("ShaderNodeMapping")
    mapping.inputs["Scale"].default_value = (18.0, 6.0, 1.0)
    nt.links.new(uv_node.outputs["UV"], mapping.inputs["Vector"])

    vor = nt.nodes.new("ShaderNodeTexVoronoi")
    vor.inputs["Scale"].default_value = 2.6
    nt.links.new(mapping.outputs["Vector"], vor.inputs["Vector"])

    scale_ramp = nt.nodes.new("ShaderNodeValToRGB")
    scale_ramp.color_ramp.elements[0].position = 0.25
    scale_ramp.color_ramp.elements[0].color = (0.0, 0.0, 0.0, 1.0)
    scale_ramp.color_ramp.elements[1].position = 0.78
    scale_ramp.color_ramp.elements[1].color = (0.18, 0.82, 0.85, 1.0)
    nt.links.new(vor.outputs["Distance"], scale_ramp.inputs["Fac"])

    mix_col = nt.nodes.new("ShaderNodeMix")
    mix_col.data_type = 'RGBA'
    mix_col.blend_type = 'ADD'
    mix_col.inputs["Factor"].default_value = 0.45
    nt.links.new(lw.outputs["Facing"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], mix_col.inputs[6])
    nt.links.new(scale_ramp.outputs["Color"], mix_col.inputs[7])

    nt.links.new(mix_col.outputs[2], bsdf.inputs["Emission Color"])
    bsdf.inputs["Emission Strength"].default_value = 1.35

    alpha_ramp = nt.nodes.new("ShaderNodeValToRGB")
    alpha_ramp.color_ramp.elements[0].position = 0.0
    alpha_ramp.color_ramp.elements[0].color = (0.58, 0.58, 0.58, 1.0)
    alpha_ramp.color_ramp.elements[1].position = 0.75
    alpha_ramp.color_ramp.elements[1].color = (0.98, 0.98, 0.98, 1.0)
    nt.links.new(lw.outputs["Facing"], alpha_ramp.inputs["Fac"])
    nt.links.new(alpha_ramp.outputs["Color"], bsdf.inputs["Alpha"])

    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    if hasattr(m_body, "blend_method"):
        m_body.blend_method = 'BLEND'
    mats.append(m_body)

    # 1: Flame Mane / Dorsal Spikes / Whiskers / Claws (Luminous bright turquoise -> ice-white tips)
    m_mane = bpy.data.materials.new("Mat_FlameMane")
    m_mane.use_nodes = True
    nt = m_mane.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Base Color"].default_value = (0.15, 0.85, 0.90, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.18
    lw = nt.nodes.new("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = 0.35
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.14
    ramp.color_ramp.elements[0].color = (0.04, 0.68, 0.80, 1.0)
    e1 = ramp.color_ramp.elements.new(0.62)
    e1.color = (0.28, 0.96, 0.95, 1.0)
    ramp.color_ramp.elements[1].position = 0.94
    ramp.color_ramp.elements[1].color = (0.78, 1.0, 0.98, 1.0)
    nt.links.new(lw.outputs["Facing"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bsdf.inputs["Emission Color"])
    bsdf.inputs["Emission Strength"].default_value = 1.55
    bsdf.inputs["Alpha"].default_value = 0.90
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    if hasattr(m_mane, "blend_method"):
        m_mane.blend_method = 'BLEND'
    mats.append(m_mane)

    # 2: Deep Storm-Indigo / Electric Blue Dragon Antlers
    m_antler = bpy.data.materials.new("Mat_IndigoAntler")
    m_antler.use_nodes = True
    nt = m_antler.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Base Color"].default_value = (0.08, 0.08, 0.42, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.22
    lw = nt.nodes.new("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = 0.38
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.15
    ramp.color_ramp.elements[0].color = (0.08, 0.08, 0.46, 1.0)
    ramp.color_ramp.elements[1].position = 0.88
    ramp.color_ramp.elements[1].color = (0.24, 0.56, 1.0, 1.0)
    nt.links.new(lw.outputs["Facing"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bsdf.inputs["Emission Color"])
    bsdf.inputs["Emission Strength"].default_value = 1.4
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    mats.append(m_antler)

    return mats


# ==============================================================================
# Build Complete Mesh Object
# ==============================================================================
def build_dragon_mesh():
    bm = bmesh.new()
    uv_layer = bm.loops.layers.uv.new("UVMap")

    build_body(bm, uv_layer)
    build_head_assembly(bm, uv_layer)
    build_dorsal_and_tail_fins(bm, uv_layer)
    build_all_limbs(bm, uv_layer)

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    mesh = bpy.data.meshes.new("StormDragonCoiledMesh")
    bm.to_mesh(mesh)
    bm.free()

    mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
    mesh.update()

    obj = bpy.data.objects.new("StormDragonCoiled", mesh)
    bpy.context.collection.objects.link(obj)

    mats = create_materials()
    for m in mats:
        obj.data.materials.append(m)

    tri_count = sum(len(p.vertices) - 2 for p in mesh.polygons)
    print(f"[StormDragonCoiled] Vertices: {len(mesh.vertices)}, Polygons: {len(mesh.polygons)}, Triangles: {tri_count}")
    return obj, tri_count


# ==============================================================================
# Lighting, Cameras & EEVEE Preview Rendering
# ==============================================================================
def setup_preview_scene(dragon_obj):
    scene = bpy.context.scene

    for eng in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
        try:
            scene.render.engine = eng
            break
        except Exception:
            pass

    scene.render.resolution_x = 1024
    scene.render.resolution_y = 1024
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = 'PNG'
    if hasattr(scene.eevee, "taa_render_samples"):
        scene.eevee.taa_render_samples = 32

    world = bpy.data.worlds.new("StormWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.012, 0.020, 0.038, 1.0)
        bg.inputs["Strength"].default_value = 1.0

    # Subtle ground disc at Z = 0 for spatial reference (excluded from GLB)
    bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=4.2, depth=0.04, location=(0, 0, -0.02))
    ground = bpy.context.active_object
    ground.name = "_PreviewGround"
    gmat = bpy.data.materials.new("_GroundMat")
    gmat.use_nodes = True
    gbsdf = gmat.node_tree.nodes.get("Principled BSDF")
    gbsdf.inputs["Base Color"].default_value = (0.015, 0.028, 0.045, 1.0)
    gbsdf.inputs["Roughness"].default_value = 0.65
    ground.data.materials.append(gmat)

    def add_light(name, ltype, loc, energy, color, size=3.0):
        ldata = bpy.data.lights.new(name, type=ltype)
        ldata.energy = energy
        ldata.color = color
        if ltype == 'AREA':
            ldata.size = size
        lobj = bpy.data.objects.new(name, ldata)
        lobj.location = loc
        direction = Vector((0.0, 0.0, 1.8)) - Vector(loc)
        lobj.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()
        bpy.context.collection.objects.link(lobj)
        return lobj

    add_light("_KeyLight", 'AREA', (6.5, -5.5, 8.0), 380.0, (0.65, 0.95, 1.0), size=4.0)
    add_light("_RimLight", 'AREA', (-6.0, 6.0, 6.0), 420.0, (0.20, 0.80, 1.0), size=4.0)
    add_light("_CoreGlow", 'POINT', (0.0, 0.0, 1.8), 160.0, (0.08, 0.90, 0.92))

    def render_cam(name, loc, target, lens, out_path):
        cdata = bpy.data.cameras.new(name)
        cdata.lens = lens
        cobj = bpy.data.objects.new(name, cdata)
        cobj.location = loc
        direction = Vector(target) - Vector(loc)
        cobj.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()
        bpy.context.collection.objects.link(cobj)
        scene.camera = cobj
        scene.render.filepath = out_path
        bpy.ops.render.render(write_still=True)
        return cobj

    # 1. 3/4 Hero view (full coiled dragon framed cleanly with roaring head prominent)
    render_cam(
        "_CamHero34",
        loc=(7.8, -7.2, 4.6),
        target=(0.1, -0.1, 1.8),
        lens=40.0,
        out_path=os.path.join(PREVIEW_DIR, "hero_34.png")
    )

    # 2. Top-Down Gameplay view: Godot (0, 15, 10) -> (0, 1.5, 0) == Blender (0, -10, 15) -> (0, 0, 1.5)
    render_cam(
        "_CamTopGame",
        loc=(0.0, -10.0, 15.0),
        target=(0.0, 0.0, 1.5),
        lens=50.0,
        out_path=os.path.join(PREVIEW_DIR, "top_game.png")
    )


# ==============================================================================
# Export GLB (Only Dragon Mesh, Applied Transforms, Y-up)
# ==============================================================================
def export_dragon_glb(dragon_obj):
    bpy.ops.object.select_all(action='DESELECT')
    dragon_obj.select_set(True)
    bpy.context.view_layer.objects.active = dragon_obj

    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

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
    size_kb = os.path.getsize(GLB_PATH) / 1024.0
    print(f"[Export] Saved GLB: {GLB_PATH} ({size_kb:.1f} KB)")


def main():
    clear_scene()
    dragon_obj, tri_count = build_dragon_mesh()
    setup_preview_scene(dragon_obj)

    bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)
    print(f"[Save] Saved .blend: {BLEND_PATH}")

    export_dragon_glb(dragon_obj)
    print(f"[Done] Triangles={tri_count}")


if __name__ == "__main__":
    main()
