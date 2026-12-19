"""The Hollow Sovereign - Step 01: Base Body, Head, Mask, Eyes, Pale Hair & Spectral Crown.

Height: ~2.45 m tall (feet at Z=0.0, crown peak ~2.46 m), neutral A-pose facing -Y.
Saves: art/enemies/hollow_abyss/sovereign/blender/sovereign_v001.blend
"""

import bpy
import bmesh
import math
import pathlib
from mathutils import Vector, Matrix, Euler

ROOT = pathlib.Path(__file__).resolve().parents[5]
BASE_DIR = ROOT / "art" / "enemies" / "hollow_abyss" / "sovereign"
BLEND_DIR = BASE_DIR / "blender"
BLEND_DIR.mkdir(parents=True, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    scene.unit_settings.scale_length = 1.0


def get_or_create_col(name):
    col = bpy.data.collections.get(name)
    if col is None:
        col = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(col)
    return col


def link_obj(obj, col_name):
    col = get_or_create_col(col_name)
    col.objects.link(obj)
    return obj


def set_smooth(mesh):
    for p in mesh.polygons:
        p.use_smooth = True


def finalize_bmesh(bm, name, col_name, smooth=True):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    if smooth:
        set_smooth(me)
    obj = bpy.data.objects.new(name, me)
    link_obj(obj, col_name)
    return obj


def loft_rings(bm, rings, closed_ends=True):
    """Loft a list of vertex-position rings (each same length) into quads."""
    bm_rings = []
    for ring in rings:
        bm_rings.append([bm.verts.new(p) for p in ring])
    n = len(bm_rings[0])
    for i in range(len(bm_rings) - 1):
        r0, r1 = bm_rings[i], bm_rings[i + 1]
        for j in range(n):
            jn = (j + 1) % n
            try:
                bm.faces.new((r0[j], r0[jn], r1[jn], r1[j]))
            except ValueError:
                pass
    if closed_ends and len(bm_rings) >= 2:
        try:
            bm.faces.new(list(reversed(bm_rings[0])))
        except ValueError:
            pass
        try:
            bm.faces.new(bm_rings[-1])
        except ValueError:
            pass
    return bm_rings


def make_ellipse_ring(center, rx, ry, segs=16, rot_euler=None, front_flatten=0.0, back_flatten=0.0):
    """Ring in XY plane (or rotated) where -Y is front, +Y is back."""
    pts = []
    mat = Euler(rot_euler, "XYZ").to_matrix() if rot_euler else Matrix.Identity(3)
    c = Vector(center)
    for i in range(segs):
        a = 2.0 * math.pi * i / segs
        x = rx * math.cos(a)
        y = ry * math.sin(a)
        if y < 0 and front_flatten > 0:
            y *= (1.0 - front_flatten * (-math.sin(a)))
        if y > 0 and back_flatten > 0:
            y *= (1.0 - back_flatten * (math.sin(a)))
        p = c + mat @ Vector((x, y, 0.0))
        pts.append(p)
    return pts


def build_torso_and_neck():
    """Heroic tall lean-muscular torso from pelvis (1.16 m) to neck top (2.06 m)."""
    bm = bmesh.new()
    segs = 20
    # (z, rx, ry, y_off, pec_bulge, ab_indent)
    profile = [
        (1.16, 0.165, 0.125,  0.005, 0.0, 0.0),   # pelvis base
        (1.24, 0.205, 0.140,  0.000, 0.0, 0.0),   # hips
        (1.34, 0.195, 0.132, -0.005, 0.0, 0.0),   # upper hip
        (1.44, 0.175, 0.122, -0.008, 0.0, 0.008), # narrow athletic waist
        (1.54, 0.188, 0.130, -0.010, 0.0, 0.010), # upper abs
        (1.64, 0.220, 0.148, -0.012, 0.014, 0.0), # lower pecs / ribs
        (1.74, 0.258, 0.162, -0.014, 0.022, 0.0), # full chest / pecs
        (1.84, 0.278, 0.155, -0.008, 0.010, 0.0), # upper chest / clavicle
        (1.91, 0.210, 0.125,  0.004, 0.0, 0.0),   # trapezius slope
        (1.96, 0.092, 0.088,  0.006, 0.0, 0.0),   # neck base
        (2.03, 0.080, 0.080,  0.002, 0.0, 0.0),   # mid neck
        (2.09, 0.078, 0.082,  0.000, 0.0, 0.0),   # neck into skull
    ]
    rings = []
    for z, rx, ry, y_off, pec, ab in profile:
        ring = []
        for i in range(segs):
            a = 2.0 * math.pi * i / segs
            ca, sa = math.cos(a), math.sin(a)
            x = rx * ca
            y = ry * sa + y_off
            # Sculpt front sternum groove & pectorals (-Y is front, sa < 0)
            if sa < -0.15:
                front_w = -sa
                if pec > 0:
                    # Two pectoral mounds left/right of sternum
                    pec_wave = math.sin(min(abs(ca) * 2.4, math.pi))
                    y -= pec * front_w * pec_wave
                    if abs(ca) < 0.22:
                        y += 0.009 * front_w  # sternum line
                if ab > 0:
                    if abs(ca) < 0.15:
                        y += 0.006 * front_w  # linea alba
                    elif abs(ca) < 0.55:
                        y -= ab * front_w     # rectus abdominis
            # Slight spine groove at back (+Y)
            if sa > 0.65 and abs(ca) < 0.25 and z < 1.92:
                y -= 0.010 * (sa - 0.65)
            ring.append(Vector((x, y, z)))
        rings.append(ring)
    loft_rings(bm, rings, closed_ends=True)
    return finalize_bmesh(bm, "sovereign_torso", "BODY")


def build_arms_and_hands():
    """Build neutral A-pose arms (angled ~24 deg down-outward) + clawed hands."""
    objs = []
    for side, sgn in (("L", 1.0), ("R", -1.0)):
        bm = bmesh.new()
        segs = 12
        # Arm axis from shoulder (sgn*0.26, 0.01, 1.85) down-out to wrist (sgn*0.60, -0.02, 1.18)
        sh = Vector((sgn * 0.255, 0.010, 1.845))
        el = Vector((sgn * 0.435, 0.022, 1.505))
        wr = Vector((sgn * 0.585, -0.015, 1.185))

        stations = [
            (sh.lerp(el, 0.00), 0.095, 0.092),  # deltoid cap
            (sh.lerp(el, 0.18), 0.088, 0.084),  # upper delt
            (sh.lerp(el, 0.45), 0.074, 0.072),  # bicep
            (sh.lerp(el, 0.78), 0.068, 0.066),  # lower bicep
            (el,                0.064, 0.062),  # elbow
            (el.lerp(wr, 0.28), 0.068, 0.064),  # upper forearm
            (el.lerp(wr, 0.65), 0.056, 0.054),  # mid forearm
            (wr,                0.046, 0.042),  # wrist
        ]
        rings = []
        for idx, (pos, rx, ry) in enumerate(stations):
            if idx < len(stations) - 1:
                tangent = (stations[idx + 1][0] - pos).normalized()
            else:
                tangent = (pos - stations[idx - 1][0]).normalized()
            up_ref = Vector((0, 1, 0))
            side_x = up_ref.cross(tangent).normalized()
            side_y = tangent.cross(side_x).normalized()
            ring = []
            for i in range(segs):
                a = 2.0 * math.pi * i / segs
                p = pos + side_x * (rx * math.cos(a)) + side_y * (ry * math.sin(a))
                ring.append(p)
            rings.append(ring)
        loft_rings(bm, rings, closed_ends=True)

        # Palm + 4 stylized clawed fingers + thumb (curled slightly for grip on R, menace on L)
        hand_dir = (wr - el).normalized()
        palm_c = wr + hand_dir * 0.065
        # Build palm box-loft
        p_rings = [
            make_ellipse_ring(wr + hand_dir * 0.01, 0.044, 0.026, 10, (0, sgn * 0.35, 0)),
            make_ellipse_ring(wr + hand_dir * 0.055, 0.052, 0.028, 10, (0, sgn * 0.35, 0)),
            make_ellipse_ring(wr + hand_dir * 0.105, 0.048, 0.024, 10, (0, sgn * 0.35, 0)),
        ]
        loft_rings(bm, p_rings, closed_ends=True)

        # Fingers (4 fingers + thumb)
        finger_specs = [
            (-0.032, -0.028, 0.088, 0.012),  # index
            (-0.010, -0.008, 0.098, 0.012),  # middle
            ( 0.012,  0.012, 0.092, 0.011),  # ring
            ( 0.032,  0.030, 0.076, 0.010),  # pinky
        ]
        for fy, _unused, flen, frad in finger_specs:
            base = wr + hand_dir * 0.105 + Vector((0.0, fy, 0.0))
            curl = 0.65 if side == "R" else 0.38
            mid = base + Vector((sgn * 0.010 - sgn * 0.025 * curl, fy * 0.1, -flen * 0.52))
            tip = mid + Vector((-sgn * 0.042 * curl, 0.0, -flen * 0.48))
            f_rings = [
                make_ellipse_ring(base, frad, frad, 6),
                make_ellipse_ring(mid, frad * 0.82, frad * 0.82, 6),
                make_ellipse_ring(tip, frad * 0.25, frad * 0.25, 6),
            ]
            loft_rings(bm, f_rings, closed_ends=True)

        # Thumb
        t_base = wr + hand_dir * 0.055 + Vector((-sgn * 0.020, -0.032, -0.010))
        t_mid = t_base + Vector((-sgn * 0.028, -0.028, -0.038))
        t_tip = t_mid + Vector((-sgn * 0.012, -0.014, -0.038))
        loft_rings(bm, [
            make_ellipse_ring(t_base, 0.015, 0.015, 6),
            make_ellipse_ring(t_mid, 0.012, 0.012, 6),
            make_ellipse_ring(t_tip, 0.005, 0.005, 6),
        ], closed_ends=True)

        objs.append(finalize_bmesh(bm, f"sovereign_arm_{side}", "BODY"))
    return objs


def build_legs():
    """Build tall powerful legs from pelvis (1.22 m) down to ankles (0.10 m)."""
    objs = []
    for side, sgn in (("L", 1.0), ("R", -1.0)):
        bm = bmesh.new()
        segs = 14
        # Slight heroic A-stance: hips at +-0.125, feet at +-0.19
        profile = [
            (1.24, sgn * 0.118,  0.000, 0.112, 0.118),  # upper thigh
            (1.08, sgn * 0.132, -0.006, 0.104, 0.110),  # mid thigh
            (0.90, sgn * 0.145, -0.008, 0.090, 0.094),  # lower thigh
            (0.72, sgn * 0.156, -0.005, 0.076, 0.080),  # knee
            (0.56, sgn * 0.166,  0.010, 0.082, 0.088),  # calf bulge
            (0.36, sgn * 0.178,  0.012, 0.068, 0.072),  # lower shin
            (0.16, sgn * 0.188,  0.006, 0.056, 0.060),  # ankle
            (0.06, sgn * 0.190,  0.004, 0.054, 0.064),  # heel base
        ]
        rings = []
        for z, cx, cy, rx, ry in profile:
            rings.append(make_ellipse_ring((cx, cy, z), rx, ry, segs))
        loft_rings(bm, rings, closed_ends=True)
        objs.append(finalize_bmesh(bm, f"sovereign_leg_{side}", "BODY"))
    return objs


def build_head_and_face():
    """Aristocratic sharp-jawed stylized anime dark-fantasy head (2.02 - 2.31 m)."""
    bm = bmesh.new()
    segs = 20
    # (z, rx, ry, y_off, chin_sharp)
    profile = [
        (2.015, 0.042, 0.048, -0.025, 0.65),  # chin tip
        (2.045, 0.068, 0.082, -0.018, 0.35),  # jawline
        (2.085, 0.084, 0.098, -0.012, 0.15),  # mouth / lower cheek
        (2.125, 0.092, 0.106, -0.008, 0.08),  # cheekbones / nose
        (2.165, 0.094, 0.108, -0.005, 0.00),  # eyes / brow
        (2.215, 0.096, 0.112,  0.000, 0.00),  # forehead
        (2.265, 0.088, 0.104,  0.005, 0.00),  # upper cranium
        (2.298, 0.056, 0.066,  0.008, 0.00),  # skull top
        (2.312, 0.018, 0.022,  0.008, 0.00),  # crown cap
    ]
    rings = []
    for z, rx, ry, y_off, sharp in profile:
        ring = []
        for i in range(segs):
            a = 2.0 * math.pi * i / segs
            ca, sa = math.cos(a), math.sin(a)
            x = rx * ca
            y = ry * sa + y_off
            # Pointed chin / V-jaw at front (-Y)
            if sa < 0 and sharp > 0:
                y -= 0.024 * sharp * ((-sa) ** 2.2)
                x *= (1.0 - 0.18 * sharp * (-sa))
            # Subtle nose bridge protrusion
            if 2.11 <= z <= 2.16 and sa < -0.85:
                y -= 0.018 * ((-sa - 0.85) / 0.15)
            ring.append(Vector((x, y, z)))
        rings.append(ring)
    loft_rings(bm, rings, closed_ends=True)
    return finalize_bmesh(bm, "sovereign_head", "HEAD")


def build_mask_and_eyes():
    """Dark obsidian masquerade half-mask across eyes + glowing spectral teal eyes."""
    # 1) Mask: curved thin-shell plate wrapping across forehead/eyes/cheeks with thorn points
    bm = bmesh.new()
    u_steps = 16
    v_steps = 5
    grid_front = []
    grid_back = []
    thickness = 0.010

    for iv in range(v_steps):
        v = iv / (v_steps - 1)  # 0 = bottom edge, 1 = top edge
        row_f = []
        row_b = []
        for iu in range(u_steps):
            u = (iu / (u_steps - 1)) * 2.0 - 1.0  # -1 (right) to +1 (left)
            ang = u * 1.12  # wrap angle across front of face
            # Contoured mask height: dips at nose bridge (u=0), flares up at outer temples (|u|~0.85)
            au = abs(u)
            z_bot = 2.126 - 0.014 * math.exp(-((au * 3.5) ** 2)) + 0.018 * (au ** 1.6)
            z_top = 2.182 - 0.012 * math.exp(-((au * 4.0) ** 2)) + 0.032 * (au ** 1.8)
            if 0.25 < au < 0.55:
                z_top += 0.010 * math.sin((au - 0.25) / 0.30 * math.pi)  # brow peak
            z = z_bot + (z_top - z_bot) * v
            r_x = 0.098 + 0.008 * (au ** 2)
            r_y = 0.114
            x = r_x * math.sin(ang)
            y = -r_y * math.cos(ang) - 0.005
            # Slight nose ridge peak
            if au < 0.15:
                y -= 0.012 * (1.0 - au / 0.15)
            nrm = Vector((math.sin(ang), -math.cos(ang), 0.0)).normalized()
            row_f.append(bm.verts.new(Vector((x, y, z)) + nrm * thickness))
            row_b.append(bm.verts.new(Vector((x, y, z))))
        grid_front.append(row_f)
        grid_back.append(row_b)

    for iv in range(v_steps - 1):
        for iu in range(u_steps - 1):
            bm.faces.new((grid_front[iv][iu], grid_front[iv][iu + 1],
                          grid_front[iv + 1][iu + 1], grid_front[iv + 1][iu]))
            bm.faces.new((grid_back[iv][iu + 1], grid_back[iv][iu],
                          grid_back[iv + 1][iu], grid_back[iv + 1][iu + 1]))
    # Rim edges
    for iu in range(u_steps - 1):
        bm.faces.new((grid_back[0][iu], grid_back[0][iu + 1], grid_front[0][iu + 1], grid_front[0][iu]))
        bm.faces.new((grid_front[-1][iu], grid_front[-1][iu + 1], grid_back[-1][iu + 1], grid_back[-1][iu]))
    for iv in range(v_steps - 1):
        bm.faces.new((grid_front[iv][0], grid_front[iv + 1][0], grid_back[iv + 1][0], grid_back[iv][0]))
        bm.faces.new((grid_back[iv][-1], grid_back[iv + 1][-1], grid_front[iv + 1][-1], grid_front[iv][-1]))

    mask_obj = finalize_bmesh(bm, "sovereign_mask", "HEAD")

    # 2) Glowing spectral teal-green eyes (almond-shaped glowing lenses sitting cleanly proud of mask)
    bm_e = bmesh.new()
    for sgn in (-1.0, 1.0):
        c = Vector((sgn * 0.038, -0.123, 2.158))
        # Sharp predatory glowing eyes
        e_pts = [
            c + Vector((-sgn * 0.022,  0.005, -0.004)),
            c + Vector(( 0.000,       -0.005,  0.010)),
            c + Vector(( sgn * 0.024,  0.006,  0.005)),
            c + Vector(( 0.002,       -0.004, -0.009)),
        ]
        # Extrude slightly inward for solid mesh
        v_f = [bm_e.verts.new(p) for p in e_pts]
        v_b = [bm_e.verts.new(p + Vector((0.0, 0.010, 0.0))) for p in e_pts]
        bm_e.faces.new(v_f if sgn > 0 else list(reversed(v_f)))
        bm_e.faces.new(list(reversed(v_b)) if sgn > 0 else v_b)
        for i in range(4):
            ni = (i + 1) % 4
            bm_e.faces.new((v_f[i], v_f[ni], v_b[ni], v_b[i]))
    eyes_obj = finalize_bmesh(bm_e, "sovereign_eyes", "HEAD", smooth=False)
    return mask_obj, eyes_obj


def add_hair_strand(bm, pts, widths, thicknesses):
    """Add a sculpted 4-sided tapered hair lock along 3D curve pts."""
    rings = []
    for i, p in enumerate(pts):
        p = Vector(p)
        if i == 0:
            t = (Vector(pts[1]) - p).normalized()
        elif i == len(pts) - 1:
            t = (p - Vector(pts[i - 1])).normalized()
        else:
            t = (Vector(pts[i + 1]) - Vector(pts[i - 1])).normalized()
        # Radial outward from head center (0, 0, 2.18)
        out = (p - Vector((0.0, 0.0, 2.18))).normalized()
        side = t.cross(out)
        if side.length < 1e-4:
            side = Vector((1, 0, 0))
        side.normalize()
        nrm = side.cross(t).normalized()
        w, th = widths[i], thicknesses[i]
        ring = [
            p + side * w,
            p + nrm * th,
            p - side * w,
            p - nrm * th * 0.6,
        ]
        rings.append(ring)
    loft_rings(bm, rings, closed_ends=True)


def build_hair():
    """Messy pale white-silver anime hair: swept bangs, side locks, back volume + high top-knot bun."""
    bm = bmesh.new()

    # Hair skull cap volume
    cap_rings = [
        make_ellipse_ring((0.0, 0.015, 2.16), 0.104, 0.118, 16),
        make_ellipse_ring((0.0, 0.012, 2.22), 0.112, 0.126, 16),
        make_ellipse_ring((0.0, 0.014, 2.28), 0.098, 0.114, 16),
        make_ellipse_ring((0.0, 0.015, 2.32), 0.054, 0.064, 16),
    ]
    loft_rings(bm, cap_rings, closed_ends=True)

    # Swept messy bangs & side locks framing the mask (parted cleanly so mask & glowing eyes read clearly!)
    locks = [
        # Center-left & center-right forehead bangs swept outward past eyes
        ([(0.00, -0.06, 2.30), (0.055, -0.122, 2.24), (0.095, -0.125, 2.16), (0.105, -0.105, 2.08)],
         [0.032, 0.028, 0.020, 0.004], [0.020, 0.016, 0.011, 0.003]),
        ([(0.00, -0.06, 2.30), (-0.055, -0.122, 2.24), (-0.095, -0.125, 2.16), (-0.105, -0.105, 2.08)],
         [0.032, 0.028, 0.020, 0.004], [0.020, 0.016, 0.011, 0.003]),
        # Short center forehead spike ending cleanly above brow/mask
        ([(0.00, -0.08, 2.29), (0.005, -0.128, 2.24), (0.000, -0.126, 2.20)],
         [0.022, 0.016, 0.003], [0.014, 0.010, 0.003]),
    ]
    # Symmetric side & swept-out spiky locks (matching Stitch turnaround silhouette!)
    for sgn in (-1.0, 1.0):
        # Upper wild flared cheek/temple spike
        locks.append((
            [(sgn * 0.06, -0.04, 2.28), (sgn * 0.115, -0.08, 2.22),
             (sgn * 0.155, -0.065, 2.16), (sgn * 0.175, -0.035, 2.12)],
            [0.038, 0.036, 0.024, 0.004], [0.022, 0.020, 0.014, 0.003]
        ))
        # Mid cheek-framing lock curving down near jaw
        locks.append((
            [(sgn * 0.08, -0.02, 2.24), (sgn * 0.125, -0.045, 2.15),
             (sgn * 0.130, -0.030, 2.07), (sgn * 0.105, -0.020, 2.02)],
            [0.036, 0.032, 0.022, 0.004], [0.022, 0.018, 0.012, 0.003]
        ))
        # Lower side-rear spiky flare
        locks.append((
            [(sgn * 0.08, 0.04, 2.22), (sgn * 0.135, 0.04, 2.14),
             (sgn * 0.155, 0.055, 2.07), (sgn * 0.140, 0.065, 2.02)],
            [0.038, 0.032, 0.022, 0.004], [0.022, 0.018, 0.012, 0.003]
        ))
        # Back-side flowing locks
        locks.append((
            [(sgn * 0.05, 0.09, 2.24), (sgn * 0.09, 0.125, 2.15),
             (sgn * 0.10, 0.135, 2.06), (sgn * 0.07, 0.125, 2.00)],
            [0.042, 0.038, 0.026, 0.005], [0.024, 0.020, 0.014, 0.004]
        ))
    # Center back hair locks
    locks.append((
        [(0.0, 0.10, 2.24), (0.0, 0.138, 2.14), (0.0, 0.145, 2.05), (0.0, 0.135, 1.98)],
        [0.052, 0.046, 0.032, 0.006], [0.026, 0.022, 0.016, 0.004]
    ))

    for pts, ws, ths in locks:
        add_hair_strand(bm, pts, ws, ths)

    # High messy tied top-knot bun at upper rear of crown (Z ~ 2.30 to 2.43 m)
    # Hair tie band
    tie_rings = [
        make_ellipse_ring((0.0, 0.075, 2.315), 0.040, 0.040, 12, (-0.55, 0.0, 0.0)),
        make_ellipse_ring((0.0, 0.095, 2.338), 0.036, 0.036, 12, (-0.55, 0.0, 0.0)),
    ]
    loft_rings(bm, tie_rings, closed_ends=True)

    # Fluffy top-knot bun + trailing messy ponytail tufts
    bun_rings = [
        make_ellipse_ring((0.0, 0.095, 2.340), 0.034, 0.034, 12, (-0.55, 0.0, 0.0)),
        make_ellipse_ring((0.0, 0.122, 2.382), 0.064, 0.058, 12, (-0.55, 0.0, 0.0)),
        make_ellipse_ring((0.0, 0.145, 2.418), 0.052, 0.046, 12, (-0.55, 0.0, 0.0)),
        make_ellipse_ring((0.0, 0.162, 2.438), 0.018, 0.016, 12, (-0.55, 0.0, 0.0)),
    ]
    loft_rings(bm, bun_rings, closed_ends=True)

    # 3 spiky ponytail tail tufts flicking out of top-knot
    tufts = [
        ([(0.0, 0.12, 2.39), (0.02, 0.17, 2.42), (0.03, 0.21, 2.40)], [0.030, 0.022, 0.004], [0.018, 0.012, 0.003]),
        ([(-0.02, 0.12, 2.38), (-0.04, 0.17, 2.40), (-0.05, 0.20, 2.36)], [0.026, 0.018, 0.004], [0.016, 0.010, 0.003]),
        ([(0.01, 0.11, 2.40), (0.00, 0.14, 2.44), (-0.01, 0.17, 2.445)], [0.024, 0.016, 0.004], [0.014, 0.010, 0.003]),
    ]
    for pts, ws, ths in tufts:
        add_hair_strand(bm, pts, ws, ths)

    return finalize_bmesh(bm, "sovereign_hair", "HEAD")


def build_spectral_crown():
    """Iconic jagged glowing spectral teal-green crown above forehead (peak ~2.46 m).

    Matches Stitch close-up: tall central diamond spire, two inner angled spikes,
    and two sweeping outer crescent horns curving up and inward.
    """
    bm = bmesh.new()

    def add_crystal_spire(pts, rx_list, ry_list):
        rings = []
        for i, p in enumerate(pts):
            p = Vector(p)
            if i == 0:
                t = (Vector(pts[1]) - p).normalized()
            elif i == len(pts) - 1:
                t = (p - Vector(pts[i - 1])).normalized()
            else:
                t = (Vector(pts[i + 1]) - Vector(pts[i - 1])).normalized()
            fwd = Vector((0, -1, 0))
            side = t.cross(fwd)
            if side.length < 1e-4:
                side = Vector((1, 0, 0))
            side.normalize()
            depth = side.cross(t).normalized()
            rx, ry = rx_list[i], ry_list[i]
            rings.append([
                p + side * rx,
                p + depth * ry,
                p - side * rx,
                p - depth * ry,
            ])
        loft_rings(bm, rings, closed_ends=True)

    # Central tall diamond spire
    add_crystal_spire(
        [(0.0, -0.118, 2.215), (0.0, -0.128, 2.295), (0.0, -0.130, 2.385), (0.0, -0.126, 2.462)],
        [0.012, 0.028, 0.016, 0.002],
        [0.010, 0.018, 0.011, 0.002],
    )

    # Curved crown base band connecting spires
    band_pts = []
    for i in range(13):
        u = (i / 12.0) * 2.0 - 1.0
        ang = u * 1.15
        x = 0.138 * math.sin(ang)
        y = -0.125 * math.cos(ang) + 0.002
        z = 2.260 + 0.022 * (u ** 2)
        band_pts.append((x, y, z))
    add_crystal_spire(
        band_pts,
        [0.005 + 0.011 * (1.0 - abs((i / 12.0) * 2.0 - 1.0) ** 2) for i in range(13)],
        [0.006 + 0.008 * (1.0 - abs((i / 12.0) * 2.0 - 1.0) ** 2) for i in range(13)],
    )

    # Inner secondary spikes + sweeping outer crescent horns (symmetric L/R)
    for sgn in (-1.0, 1.0):
        # Inner sharp spike
        add_crystal_spire(
            [(sgn * 0.055, -0.112, 2.255), (sgn * 0.072, -0.114, 2.315), (sgn * 0.082, -0.110, 2.375)],
            [0.015, 0.012, 0.002],
            [0.010, 0.008, 0.002],
        )
        # Outer sweeping crescent horn (curves outward then curls upward-inward)
        add_crystal_spire(
            [
                (sgn * 0.105, -0.085, 2.270),
                (sgn * 0.155, -0.068, 2.310),
                (sgn * 0.182, -0.052, 2.368),
                (sgn * 0.168, -0.045, 2.418),
                (sgn * 0.132, -0.042, 2.442),
            ],
            [0.018, 0.020, 0.017, 0.010, 0.002],
            [0.012, 0.014, 0.011, 0.007, 0.002],
        )

    return finalize_bmesh(bm, "sovereign_crown", "ACCESSORIES", smooth=False)


def main():
    clear_scene()
    build_torso_and_neck()
    build_arms_and_hands()
    build_legs()
    build_head_and_face()
    build_mask_and_eyes()
    build_hair()
    build_spectral_crown()

    out_blend = BLEND_DIR / "sovereign_v001.blend"
    bpy.ops.wm.save_as_mainfile(filepath=str(out_blend))

    # Print quick tri count
    total_tris = 0
    for o in bpy.data.objects:
        if o.type == "MESH":
            tris = sum(max(len(p.vertices) - 2, 0) for p in o.data.polygons)
            total_tris += tris
            print(f"  {o.name}: {tris} tris")
    print(f"SAVED {out_blend} | total_tris={total_tris}")


if __name__ == "__main__":
    main()
