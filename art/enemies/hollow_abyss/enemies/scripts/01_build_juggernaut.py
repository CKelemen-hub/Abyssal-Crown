"""Build, texture, rig, animate, preview, and export Abyss Juggernaut (~2.15 m tall, <= 7,500 tris).
Faithful to art/enemies/hollow_abyss/reference/stitch_abyss_juggernaut_turnaround.jpg.

Run:
  blender --background --factory-startup --python art/enemies/hollow_abyss/enemies/scripts/01_build_juggernaut.py
"""

import bpy
import bmesh
import math
import pathlib
import importlib.util
from mathutils import Vector

HERE = pathlib.Path(__file__).resolve()
spec = importlib.util.spec_from_file_location("common", str(HERE.parent / "00_common.py"))
C = importlib.util.module_from_spec(spec)
spec.loader.exec_module(C)

GLB_PATH = C.ROOT / "assets" / "characters" / "abyss_juggernaut" / "juggernaut.glb"
BLEND_PATH = C.BLEND_DIR / "juggernaut_v002.blend"


def create_materials():
    mats = {}
    mats["armor"] = C.create_painterly_material(
        "jugg_armor",
        base_rgb=(0.14, 0.14, 0.17),
        dark_rgb=(0.06, 0.06, 0.08),
        highlight_rgb=(0.28, 0.29, 0.34),
        metallic=0.68, roughness=0.42, seed=11
    )
    mats["armor_trim"] = C.create_painterly_material(
        "jugg_armor_trim",
        base_rgb=(0.24, 0.23, 0.26),
        dark_rgb=(0.10, 0.10, 0.12),
        highlight_rgb=(0.40, 0.41, 0.46),
        metallic=0.78, roughness=0.35, seed=12
    )
    mats["fur"] = C.create_painterly_material(
        "jugg_fur",
        base_rgb=(0.24, 0.19, 0.15),
        dark_rgb=(0.11, 0.08, 0.06),
        highlight_rgb=(0.38, 0.31, 0.24),
        metallic=0.0, roughness=0.88, seed=13, stretch_y=4.0
    )
    mats["cloth"] = C.create_painterly_material(
        "jugg_cloth",
        base_rgb=(0.27, 0.22, 0.18),
        dark_rgb=(0.13, 0.10, 0.08),
        highlight_rgb=(0.39, 0.33, 0.26),
        metallic=0.0, roughness=0.82, seed=14, stretch_y=3.0
    )
    mats["leather"] = C.create_painterly_material(
        "jugg_leather",
        base_rgb=(0.18, 0.13, 0.10),
        dark_rgb=(0.08, 0.05, 0.04),
        highlight_rgb=(0.30, 0.23, 0.17),
        metallic=0.05, roughness=0.68, seed=15
    )
    mats["skin"] = C.create_painterly_material(
        "jugg_skin",
        base_rgb=(0.24, 0.34, 0.42),
        dark_rgb=(0.11, 0.17, 0.23),
        highlight_rgb=(0.38, 0.50, 0.58),
        metallic=0.0, roughness=0.62, seed=16
    )
    mats["emissive"] = C.create_painterly_material(
        "jugg_emissive",
        base_rgb=(0.15, 0.96, 0.88),
        dark_rgb=(0.06, 0.72, 0.70),
        highlight_rgb=(0.75, 1.0, 0.98),
        metallic=0.0, roughness=0.25,
        emissive_rgb=(0.10, 0.98, 0.90),
        emissive_strength=5.5,
        seed=17
    )
    mats["weapon"] = C.create_painterly_material(
        "jugg_weapon",
        base_rgb=(0.10, 0.11, 0.14),
        dark_rgb=(0.04, 0.04, 0.06),
        highlight_rgb=(0.25, 0.28, 0.34),
        metallic=0.82, roughness=0.30, seed=18
    )
    return mats


def build_meshes(mats):
    meshes = []

    # 1. Torso & Cuirass (massive hulking barrel chest + pelvis)
    bm = bmesh.new()
    torso_rings = [
        C.ellipse_ring((0, 0.00, 0.96), 0.24, 0.18, 12),   # pelvis base
        C.ellipse_ring((0, 0.00, 1.12), 0.27, 0.20, 12),   # hips / belt
        C.ellipse_ring((0, -0.01, 1.28), 0.26, 0.19, 12),  # waist
        C.ellipse_ring((0, -0.02, 1.48), 0.34, 0.24, 12),  # lower chest
        C.ellipse_ring((0, -0.02, 1.70), 0.39, 0.26, 12),  # massive barrel chest
        C.ellipse_ring((0, 0.00, 1.84), 0.31, 0.21, 12),   # upper traps / gorget base
        C.ellipse_ring((0, 0.01, 1.92), 0.18, 0.15, 12),   # high armored collar rim
    ]
    C.add_loft(bm, torso_rings, cap_start=True, cap_end=True)
    # Sculpted contoured front chestplate & backplate (fitted cleanly to barrel chest)
    chest_rings = [
        C.ellipse_ring((0, -0.04, 1.38), 0.30, 0.22, 12, pinch_y=0.18),
        C.ellipse_ring((0, -0.05, 1.56), 0.37, 0.26, 12, pinch_y=0.15),
        C.ellipse_ring((0, -0.04, 1.74), 0.38, 0.25, 12, pinch_y=0.12),
        C.ellipse_ring((0, -0.02, 1.83), 0.29, 0.20, 12),
    ]
    C.add_loft(bm, chest_rings, cap_start=True, cap_end=True)
    meshes.append(C.make_mesh_obj("jugg_torso", bm, mats["armor"]))

    # 2. Leather belt + diagonal chest strap
    bm = bmesh.new()
    belt_rings = [
        C.ellipse_ring((0, -0.01, 1.08), 0.295, 0.225, 14),
        C.ellipse_ring((0, -0.01, 1.22), 0.295, 0.225, 14),
    ]
    C.add_loft(bm, belt_rings, cap_start=True, cap_end=True)
    # Belt buckle
    C.add_box(bm, (-0.04, -0.24, 1.15), (0.11, 0.045, 0.11))
    # Diagonal chest strap (wrapped cleanly over contoured breastplate)
    strap_pts = [
        ((-0.26, -0.22, 1.34), 0.044, 0.022),
        ((-0.09, -0.31, 1.54), 0.046, 0.022),
        ((0.11, -0.30, 1.72), 0.046, 0.022),
        ((0.26, -0.16, 1.84), 0.042, 0.022),
    ]
    C.add_limb_tube(bm, strap_pts, segs=6)
    meshes.append(C.make_mesh_obj("jugg_belt", bm, mats["leather"]))

    # 3. Ovoid Faceless Helm (~1.88m to 2.15m)
    bm = bmesh.new()
    helm_rings = [
        C.ellipse_ring((0, -0.02, 1.88), 0.075, 0.085, 12, pinch_y=0.25),
        C.ellipse_ring((0, -0.03, 1.96), 0.105, 0.125, 12, pinch_y=0.22),
        C.ellipse_ring((0, -0.02, 2.06), 0.118, 0.135, 12, pinch_y=0.18),
        C.ellipse_ring((0, 0.00, 2.13), 0.085, 0.095, 12),
        C.ellipse_ring((0, 0.01, 2.16), 0.032, 0.036, 12),
    ]
    C.add_loft(bm, helm_rings, cap_start=True, cap_end=True)
    meshes.append(C.make_mesh_obj("jugg_helm", bm, mats["armor_trim"]))

    # 4. Thick Fur Mantle Collar around shoulders & upper back
    bm = bmesh.new()
    fur_ring_outer = []
    # Main fur ring wrapping neck/shoulders
    n_tufts = 16
    for i in range(n_tufts):
        a = 2.0 * math.pi * i / n_tufts
        # More bulk on the back (+Y) and sides, open slightly in front (-Y)
        rad_x = 0.37 if abs(math.sin(a)) < 0.7 else 0.30
        rad_y = 0.28 if math.sin(a) > 0 else 0.22
        cx = rad_x * math.cos(a)
        cy = rad_y * math.sin(a) + 0.02
        cz = 1.84 + (0.04 if math.sin(a) > 0 else -0.02)
        tip = Vector((cx * 1.24, cy * 1.24, cz - 0.14 - 0.05 * (i % 2)))
        C.add_tapered_spike(bm, (cx, cy, cz + 0.06), tip, 0.085, segs=6, bend=Vector((cx * 0.08, cy * 0.08, 0.03)))
    # Upper back fur mane
    for k in range(-3, 4):
        x = k * 0.09
        C.add_tapered_spike(bm, (x, 0.19, 1.94), (x * 1.15, 0.29, 1.66 - 0.03 * abs(k)), 0.085, segs=6)
    meshes.append(C.make_mesh_obj("jugg_fur_collar", bm, mats["fur"], smooth=False))

    # 5. Massive Layered Spiked Pauldrons (left + mirrored right)
    bm = bmesh.new()
    # Build right side (-X), then mirror
    p_rings = [
        C.ellipse_ring((-0.44, 0.00, 1.56), 0.18, 0.22, 10, rot_y=0.35),
        C.ellipse_ring((-0.42, 0.00, 1.68), 0.21, 0.24, 10, rot_y=0.28),
        C.ellipse_ring((-0.38, 0.00, 1.80), 0.19, 0.21, 10, rot_y=0.18),
        C.ellipse_ring((-0.32, 0.00, 1.88), 0.12, 0.14, 10, rot_y=0.10),
    ]
    C.add_loft(bm, p_rings, cap_start=True, cap_end=True)
    # Lower layered pauldron flange
    p2_rings = [
        C.ellipse_ring((-0.48, 0.00, 1.46), 0.16, 0.19, 10, rot_y=0.45),
        C.ellipse_ring((-0.45, 0.00, 1.58), 0.18, 0.21, 10, rot_y=0.35),
    ]
    C.add_loft(bm, p2_rings, cap_start=True, cap_end=True)
    # 3 massive upward obsidian spikes on each pauldron
    C.add_tapered_spike(bm, (-0.43, 0.00, 1.84), (-0.54, 0.00, 2.13), 0.055, segs=6, bend=Vector((-0.03, 0, 0.02)))
    C.add_tapered_spike(bm, (-0.38, -0.09, 1.82), (-0.45, -0.14, 2.04), 0.042, segs=6, bend=Vector((-0.02, -0.02, 0.01)))
    C.add_tapered_spike(bm, (-0.38, 0.09, 1.82), (-0.45, 0.14, 2.05), 0.042, segs=6, bend=Vector((-0.02, 0.02, 0.01)))
    C.mirror_mesh_x(bm)
    meshes.append(C.make_mesh_obj("jugg_pauldrons", bm, mats["armor_trim"]))

    # 6. Arms & Massive Spiked Gauntlets (A-pose)
    bm = bmesh.new()
    # Right arm (-X)
    arm_pts = [
        ((-0.38, 0.00, 1.66), 0.12, 0.12),   # shoulder socket
        ((-0.48, 0.00, 1.44), 0.115, 0.115), # upper arm
        ((-0.55, 0.01, 1.26), 0.105, 0.105), # elbow
        ((-0.60, -0.02, 1.12), 0.145, 0.145),# flared heavy gauntlet cuff
        ((-0.63, -0.04, 0.96), 0.125, 0.120),# forearm plate
        ((-0.64, -0.05, 0.86), 0.092, 0.088),# wrist
    ]
    C.add_limb_tube(bm, arm_pts, segs=10)
    # Gauntlet outer spikes
    C.add_tapered_spike(bm, (-0.68, -0.02, 1.15), (-0.79, -0.02, 1.25), 0.036, segs=5)
    C.add_tapered_spike(bm, (-0.70, -0.03, 1.03), (-0.80, -0.03, 1.10), 0.032, segs=5)
    C.mirror_mesh_x(bm)
    meshes.append(C.make_mesh_obj("jugg_arms", bm, mats["armor"]))

    # 7. Stylized Slate-Blue Hands (A-pose)
    bm = bmesh.new()
    C.add_sphere(bm, (-0.64, -0.05, 0.79), (0.075, 0.060, 0.085), segs=10, rings=6)
    # Thumb + fingers block
    C.add_tapered_spike(bm, (-0.59, -0.08, 0.78), (-0.54, -0.10, 0.71), 0.026, segs=5)
    for fi, ox in enumerate((-0.03, 0.0, 0.03)):
        C.add_tapered_spike(bm, (-0.64 + ox, -0.05, 0.74), (-0.64 + ox, -0.06, 0.66), 0.024, segs=5)
    C.mirror_mesh_x(bm)
    meshes.append(C.make_mesh_obj("jugg_hands", bm, mats["skin"]))

    # 8. Heavy Armored Legs, Knee Cops & Sabatons (floor at Z=0)
    bm = bmesh.new()
    leg_pts = [
        ((-0.17, 0.00, 1.02), 0.15, 0.15),   # hip
        ((-0.19, -0.01, 0.78), 0.145, 0.145),# thigh
        ((-0.20, -0.02, 0.56), 0.135, 0.145),# knee
        ((-0.20, 0.00, 0.36), 0.145, 0.140), # heavy greave
        ((-0.20, 0.01, 0.16), 0.115, 0.120), # ankle
        ((-0.20, 0.01, 0.07), 0.110, 0.125), # heel
    ]
    C.add_limb_tube(bm, leg_pts, segs=10)
    # Knee cop armor
    C.add_box(bm, (-0.20, -0.13, 0.56), (0.15, 0.08, 0.16), rot=(0.12, 0, 0))
    # Armored sabaton boot planted flat at Z=0
    boot_rings = [
        C.ellipse_ring((-0.20, -0.05, 0.00), 0.115, 0.185, 10),
        C.ellipse_ring((-0.20, -0.04, 0.06), 0.112, 0.175, 10),
        C.ellipse_ring((-0.20, -0.01, 0.12), 0.095, 0.130, 10),
    ]
    C.add_loft(bm, boot_rings, cap_start=True, cap_end=True)
    C.mirror_mesh_x(bm)
    meshes.append(C.make_mesh_obj("jugg_legs", bm, mats["armor"]))

    # 9. Tattered Brown-Grey Loincloth / Tabard (front & back)
    bm = bmesh.new()
    # Front tattered tabard
    front_rows = [
        [(-0.20, -0.22, 1.12), (-0.10, -0.23, 1.12), (0.0, -0.235, 1.12), (0.10, -0.23, 1.12), (0.20, -0.22, 1.12)],
        [(-0.23, -0.24, 0.86), (-0.11, -0.25, 0.86), (0.0, -0.26, 0.86), (0.11, -0.25, 0.86), (0.23, -0.24, 0.86)],
        [(-0.26, -0.24, 0.58), (-0.12, -0.25, 0.52), (0.0, -0.26, 0.44), (0.12, -0.25, 0.52), (0.26, -0.24, 0.58)],
    ]
    C.add_cloth_panel(bm, front_rows, thickness=0.018)
    # Back tattered tabard
    back_rows = [
        [(0.22, 0.21, 1.12), (0.11, 0.22, 1.12), (0.0, 0.225, 1.12), (-0.11, 0.22, 1.12), (-0.22, 0.21, 1.12)],
        [(0.26, 0.24, 0.82), (0.13, 0.25, 0.82), (0.0, 0.26, 0.82), (-0.13, 0.25, 0.82), (-0.26, 0.24, 0.82)],
        [(0.29, 0.26, 0.52), (0.14, 0.27, 0.44), (0.0, 0.28, 0.50), (-0.14, 0.27, 0.42), (-0.29, 0.26, 0.54)],
    ]
    C.add_cloth_panel(bm, back_rows, thickness=0.018)
    meshes.append(C.make_mesh_obj("jugg_cloth", bm, mats["cloth"], smooth=False))

    # 10. Glowing Cyan-Teal Spectral Flames, Eye-Slit & Cracks
    bm = bmesh.new()
    # Central glowing diamond eye-slit on helm front
    eye_pts = [
        ((0.0, -0.142, 1.98), 0.008, 0.008),
        ((0.0, -0.150, 2.02), 0.024, 0.012),
        ((0.0, -0.142, 2.07), 0.008, 0.008),
    ]
    C.add_limb_tube(bm, eye_pts, segs=6)
    # Spectral flame collar erupting around neck (leave center front clear so helm eye-slit pops!)
    for i in range(10):
        a = 2.0 * math.pi * i / 10
        fx = 0.155 * math.cos(a)
        fy = 0.145 * math.sin(a) - 0.01
        # Keep flames lower right in front of the face (-Y, near X=0)
        is_front_center = (fy < -0.09 and abs(fx) < 0.09)
        h = 0.07 if is_front_center else (0.17 + 0.05 * (i % 2))
        C.add_tapered_spike(bm, (fx, fy, 1.84), (fx * 1.18, fy * 1.18, 1.84 + h), 0.040, segs=5,
                            bend=Vector((fx * 0.16, fy * 0.16, 0.03)))
    # Glowing midriff crack flames (front + back)
    for i in range(12):
        a = 2.0 * math.pi * i / 12
        rx = 0.30 * math.cos(a)
        ry = 0.23 * math.sin(a)
        C.add_tapered_spike(bm, (rx, ry, 1.32), (rx * 1.14, ry * 1.14, 1.44 + 0.04 * (i % 2)), 0.036, segs=5)
    # Glowing elbow energy rings (left & right)
    for sx in (-1.0, 1.0):
        for k in range(5):
            ang = 2.0 * math.pi * k / 5
            ex = sx * 0.54 + 0.095 * math.cos(ang)
            ey = 0.01 + 0.095 * math.sin(ang)
            C.add_tapered_spike(bm, (ex, ey, 1.24), (ex + sx * 0.04, ey * 1.2, 1.35), 0.028, segs=5)
    meshes.append(C.make_mesh_obj("jugg_emissive", bm, mats["emissive"], smooth=False))

    # 11. Heavy Obsidian Flamed War-Cleaver (in Right Hand at ~(-0.64, -0.05, 0.78))
    bm_w = bmesh.new()
    # Heavy iron haft angled slightly forward-down in right hand
    haft_pts = [
        ((-0.64, 0.14, 0.92), 0.028, 0.028),
        ((-0.64, -0.05, 0.78), 0.030, 0.030),  # grip
        ((-0.64, -0.45, 0.48), 0.032, 0.032),
        ((-0.64, -0.78, 0.24), 0.036, 0.036),  # head mount
    ]
    C.add_limb_tube(bm_w, haft_pts, segs=8)
    # Pommel cap
    C.add_sphere(bm_w, (-0.64, 0.17, 0.94), (0.045, 0.045, 0.045), segs=8, rings=6)
    # Massive brutal obsidian war-axe / cleaver head
    C.add_box(bm_w, (-0.64, -0.72, 0.20), (0.07, 0.28, 0.36), rot=(0.65, 0, 0))
    C.add_box(bm_w, (-0.64, -0.82, 0.12), (0.04, 0.22, 0.42), rot=(0.65, 0, 0))
    meshes.append(C.make_mesh_obj("jugg_weapon", bm_w, mats["weapon"], smooth=False))

    # Glowing spectral flames sheathing the cleaver blade
    bm_wf = bmesh.new()
    flame_bases = [
        ((-0.64, -0.86, 0.34), (-0.64, -0.96, 0.56)),
        ((-0.64, -0.92, 0.20), (-0.64, -1.06, 0.44)),
        ((-0.64, -0.86, 0.04), (-0.64, -1.00, 0.26)),
        ((-0.64, -0.76, -0.02), (-0.64, -0.86, 0.18)),
    ]
    for b, t in flame_bases:
        C.add_tapered_spike(bm_wf, b, t, 0.055, segs=5, bend=Vector((0.0, -0.04, 0.04)))
    meshes.append(C.make_mesh_obj("jugg_weapon_flame", bm_wf, mats["emissive"], smooth=False))

    for m in meshes:
        C.generate_box_uvs(m, scale=1.2)

    return meshes


def build_rig():
    bones = [
        ("Hips", (0, 0, 1.05), (0, 0, 1.24), None),
        ("Spine", (0, 0, 1.24), (0, 0, 1.48), "Hips"),
        ("Chest", (0, 0, 1.48), (0, 0, 1.84), "Spine"),
        ("Neck", (0, 0, 1.84), (0, 0, 1.94), "Chest"),
        ("Head", (0, 0, 1.94), (0, 0, 2.16), "Neck"),
        # Right Arm (-X)
        ("RightShoulder", (-0.12, 0, 1.72), (-0.38, 0, 1.66), "Chest"),
        ("RightUpperArm", (-0.38, 0, 1.66), (-0.55, 0.01, 1.26), "RightShoulder"),
        ("RightLowerArm", (-0.55, 0.01, 1.26), (-0.64, -0.05, 0.86), "RightUpperArm"),
        ("RightHand", (-0.64, -0.05, 0.86), (-0.64, -0.05, 0.70), "RightLowerArm"),
        ("Weapon_R", (-0.64, -0.05, 0.78), (-0.64, -0.75, 0.24), "RightHand"),
        # Left Arm (+X)
        ("LeftShoulder", (0.12, 0, 1.72), (0.38, 0, 1.66), "Chest"),
        ("LeftUpperArm", (0.38, 0, 1.66), (0.55, 0.01, 1.26), "LeftShoulder"),
        ("LeftLowerArm", (0.55, 0.01, 1.26), (0.64, -0.05, 0.86), "LeftUpperArm"),
        ("LeftHand", (0.64, -0.05, 0.86), (0.64, -0.05, 0.70), "LeftLowerArm"),
        # Right Leg (-X)
        ("RightUpperLeg", (-0.18, 0, 1.02), (-0.20, -0.02, 0.56), "Hips"),
        ("RightLowerLeg", (-0.20, -0.02, 0.56), (-0.20, 0.01, 0.14), "RightUpperLeg"),
        ("RightFoot", (-0.20, 0.01, 0.14), (-0.20, -0.14, 0.02), "RightLowerLeg"),
        # Left Leg (+X)
        ("LeftUpperLeg", (0.18, 0, 1.02), (0.20, -0.02, 0.56), "Hips"),
        ("LeftLowerLeg", (0.20, -0.02, 0.56), (0.20, 0.01, 0.14), "LeftUpperLeg"),
        ("LeftFoot", (0.20, 0.01, 0.14), (0.20, -0.14, 0.02), "LeftLowerLeg"),
    ]
    return C.build_armature("juggernaut_rig", bones)


def pose_idle(arm, t, f):
    s = math.sin(2.0 * math.pi * t)
    c = math.cos(2.0 * math.pi * t)
    C.set_loc(arm, "Hips", 0.0, 0.0, 0.018 * s, f)
    C.set_rot(arm, "Spine", 3.0 + 2.5 * s, 0.0, 1.5 * c, f)
    C.set_rot(arm, "Chest", 4.0 + 3.0 * s, 0.0, 0.0, f)
    C.set_rot(arm, "Head", -3.0 * s, 0.0, 2.0 * c, f)
    C.set_rot(arm, "RightUpperArm", 4.0 + 3.0 * s, 0.0, 6.0, f)
    C.set_rot(arm, "RightLowerArm", -12.0 + 4.0 * s, 0.0, 0.0, f)
    C.set_rot(arm, "LeftUpperArm", 2.0 - 2.0 * s, 0.0, -6.0, f)
    C.set_rot(arm, "LeftLowerArm", -10.0, 0.0, 0.0, f)


def pose_run(arm, t, f):
    ph = 2.0 * math.pi * t
    s, c = math.sin(ph), math.cos(ph)
    bob = abs(s) * 0.055
    C.set_loc(arm, "Hips", 0.0, 0.0, -0.05 + bob, f)
    C.set_rot(arm, "Hips", 14.0, 0.0, -8.0 * s, f)
    C.set_rot(arm, "Spine", 10.0, 0.0, 7.0 * s, f)
    C.set_rot(arm, "Chest", 8.0, 0.0, 8.0 * s, f)
    C.set_rot(arm, "Head", -14.0, 0.0, -4.0 * s, f)
    C.set_rot(arm, "LeftUpperLeg", -34.0 * s, 0.0, 0.0, f)
    C.set_rot(arm, "LeftLowerLeg", max(0.0, 44.0 * c) + 10.0, 0.0, 0.0, f)
    C.set_rot(arm, "RightUpperLeg", 34.0 * s, 0.0, 0.0, f)
    C.set_rot(arm, "RightLowerLeg", max(0.0, -44.0 * c) + 10.0, 0.0, 0.0, f)
    C.set_rot(arm, "RightUpperArm", 22.0 * s - 12.0, 0.0, 10.0, f)
    C.set_rot(arm, "RightLowerArm", -28.0, 0.0, 0.0, f)
    C.set_rot(arm, "LeftUpperArm", -26.0 * s, 0.0, -12.0, f)
    C.set_rot(arm, "LeftLowerArm", -26.0, 0.0, 0.0, f)


def pose_attack(arm, t, f):
    # Heavy overhead war-cleaver windup -> crushing slam -> recover
    if t < 0.40:
        u = t / 0.40
        C.set_rot(arm, "Spine", -18.0 * u, 0.0, -18.0 * u, f)
        C.set_rot(arm, "Chest", -16.0 * u, 0.0, -16.0 * u, f)
        C.set_rot(arm, "RightUpperArm", -115.0 * u, 0.0, 18.0 * u, f)
        C.set_rot(arm, "RightLowerArm", -30.0 * u, 0.0, 0.0, f)
        C.set_rot(arm, "LeftUpperArm", -25.0 * u, 0.0, -24.0 * u, f)
    elif t < 0.65:
        u = (t - 0.40) / 0.25
        C.set_loc(arm, "Hips", 0.0, -0.08 * u, -0.08 * u, f)
        C.set_rot(arm, "Spine", -18.0 + 48.0 * u, 0.0, -18.0 + 42.0 * u, f)
        C.set_rot(arm, "Chest", -16.0 + 42.0 * u, 0.0, -16.0 + 38.0 * u, f)
        C.set_rot(arm, "RightUpperArm", -115.0 + 165.0 * u, 0.0, 18.0 - 24.0 * u, f)
        C.set_rot(arm, "RightLowerArm", -30.0 + 20.0 * u, 0.0, 0.0, f)
        C.set_rot(arm, "LeftUpperArm", -25.0 + 45.0 * u, 0.0, -24.0, f)
    else:
        u = (t - 0.65) / 0.35
        k = 1.0 - u
        C.set_loc(arm, "Hips", 0.0, -0.08 * k, -0.08 * k, f)
        C.set_rot(arm, "Spine", 30.0 * k, 0.0, 24.0 * k, f)
        C.set_rot(arm, "Chest", 26.0 * k, 0.0, 22.0 * k, f)
        C.set_rot(arm, "RightUpperArm", 50.0 * k, 0.0, -6.0 * k, f)
        C.set_rot(arm, "RightLowerArm", -10.0 * k, 0.0, 0.0, f)
        C.set_rot(arm, "LeftUpperArm", 20.0 * k, 0.0, -24.0 * k, f)


def main():
    C.clear_scene()
    C.ensure_dirs()
    mats = create_materials()
    meshes = build_meshes(mats)
    arm = build_rig()

    C.bind_meshes_to_armature(
        arm, meshes,
        bone_overrides={
            "jugg_weapon": "Weapon_R",
            "jugg_weapon_flame": "Weapon_R",
            "jugg_helm": "Head",
        },
        sharpness=14.0,
    )

    C.bake_nla_clip(arm, "idle", 60, pose_idle)
    C.bake_nla_clip(arm, "run", 28, pose_run)
    C.bake_nla_clip(arm, "attack", 26, pose_attack)

    total_tris, per_obj = C.count_tris(meshes)
    print(f"=== ABYSS JUGGERNAUT TRIS: {total_tris} ===")
    for k, v in per_obj.items():
        print(f"  {k}: {v}")

    bpy.ops.wm.save_as_mainfile(filepath=str(BLEND_PATH))
    print("SAVED BLEND", BLEND_PATH)

    C.render_eevee_previews("juggernaut", height_m=2.16)
    C.export_enemy_glb(arm, meshes, GLB_PATH)


if __name__ == "__main__":
    main()
