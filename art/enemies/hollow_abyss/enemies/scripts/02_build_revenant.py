"""Build, texture, rig, animate, preview, and export Abyss Revenant (~1.88 m tall, <= 7,500 tris).
Faithful to art/enemies/hollow_abyss/reference/stitch_abyss_revenant_turnaround.jpg.

Run:
  blender --background --factory-startup --python art/enemies/hollow_abyss/enemies/scripts/02_build_revenant.py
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

GLB_PATH = C.ROOT / "assets" / "characters" / "abyss_revenant" / "revenant.glb"
BLEND_PATH = C.BLEND_DIR / "revenant_v002.blend"


def create_materials():
    mats = {}
    mats["armor"] = C.create_painterly_material(
        "rev_armor",
        base_rgb=(0.15, 0.14, 0.16),
        dark_rgb=(0.06, 0.05, 0.07),
        highlight_rgb=(0.30, 0.29, 0.33),
        metallic=0.72, roughness=0.40, seed=21
    )
    mats["bone_iron"] = C.create_painterly_material(
        "rev_bone_iron",
        base_rgb=(0.28, 0.26, 0.25),
        dark_rgb=(0.11, 0.10, 0.10),
        highlight_rgb=(0.48, 0.46, 0.44),
        metallic=0.55, roughness=0.46, seed=22
    )
    mats["cloth"] = C.create_painterly_material(
        "rev_cloth",
        base_rgb=(0.21, 0.22, 0.20),
        dark_rgb=(0.09, 0.10, 0.09),
        highlight_rgb=(0.33, 0.34, 0.31),
        metallic=0.0, roughness=0.86, seed=23, stretch_y=3.5
    )
    mats["skull_dark"] = C.create_painterly_material(
        "rev_skull_dark",
        base_rgb=(0.05, 0.12, 0.14),
        dark_rgb=(0.02, 0.05, 0.07),
        highlight_rgb=(0.12, 0.26, 0.28),
        metallic=0.1, roughness=0.5, seed=24
    )
    mats["flame"] = C.create_painterly_material(
        "rev_flame",
        base_rgb=(0.14, 0.96, 0.92),
        dark_rgb=(0.06, 0.68, 0.78),
        highlight_rgb=(0.78, 1.0, 0.98),
        metallic=0.0, roughness=0.22,
        emissive_rgb=(0.12, 0.98, 0.92),
        emissive_strength=5.8,
        seed=25
    )
    mats["weapon"] = C.create_painterly_material(
        "rev_weapon",
        base_rgb=(0.10, 0.10, 0.14),
        dark_rgb=(0.04, 0.04, 0.06),
        highlight_rgb=(0.24, 0.26, 0.34),
        metallic=0.85, roughness=0.28, seed=26
    )
    return mats


def build_meshes(mats):
    meshes = []

    # 1. Lean Agile Dark-Knight Torso + Rib-Cage Chest Armor
    bm = bmesh.new()
    torso_rings = [
        C.ellipse_ring((0, 0.00, 0.92), 0.15, 0.11, 12),   # pelvis
        C.ellipse_ring((0, 0.00, 1.06), 0.16, 0.12, 12),   # waist
        C.ellipse_ring((0, -0.01, 1.24), 0.18, 0.13, 12),  # lower ribs
        C.ellipse_ring((0, -0.01, 1.42), 0.22, 0.15, 12),  # chest
        C.ellipse_ring((0, 0.00, 1.54), 0.18, 0.13, 12),   # upper shoulders
        C.ellipse_ring((0, 0.00, 1.62), 0.11, 0.10, 12),   # collar
    ]
    C.add_loft(bm, torso_rings, cap_start=True, cap_end=True)
    # Waist sash / belt
    belt_rings = [
        C.ellipse_ring((0, -0.01, 0.98), 0.175, 0.135, 12),
        C.ellipse_ring((0, -0.01, 1.09), 0.175, 0.135, 12),
    ]
    C.add_loft(bm, belt_rings, cap_start=True, cap_end=True)
    meshes.append(C.make_mesh_obj("rev_torso", bm, mats["armor"]))

    # 2. Rib-cage bone-iron chest bars + waist hip plate
    bm = bmesh.new()
    for rz, rw in [(1.42, 0.21), (1.34, 0.195), (1.26, 0.175)]:
        rib_pts = [
            ((-rw, 0.02, rz + 0.02), 0.018, 0.016),
            ((-rw * 0.72, -0.12, rz), 0.020, 0.016),
            ((0.0, -0.16, rz - 0.02), 0.022, 0.018),
            ((rw * 0.72, -0.12, rz), 0.020, 0.016),
            ((rw, 0.02, rz + 0.02), 0.018, 0.016),
        ]
        C.add_limb_tube(bm, rib_pts, segs=6)
    # Asymmetric hip tasset plate (left side, matching reference)
    C.add_box(bm, (0.17, -0.08, 0.98), (0.06, 0.18, 0.22), rot=(0.08, -0.25, 0.2))
    meshes.append(C.make_mesh_obj("rev_ribs", bm, mats["bone_iron"]))

    # 3. Flaming Spectral Skull Head (~1.62m to 1.88m, flames to 2.00m)
    bm_f = bmesh.new()
    # Glowing skull cranium & jaw
    skull_rings = [
        C.ellipse_ring((0, -0.02, 1.63), 0.055, 0.068, 12, pinch_y=0.30),  # jaw
        C.ellipse_ring((0, -0.02, 1.70), 0.082, 0.095, 12, pinch_y=0.22),  # cheekbones
        C.ellipse_ring((0, -0.01, 1.78), 0.092, 0.105, 12, pinch_y=0.10),  # brow/cranium
        C.ellipse_ring((0, 0.00, 1.85), 0.075, 0.088, 12),                 # crown
        C.ellipse_ring((0, 0.01, 1.89), 0.032, 0.038, 12),
    ]
    C.add_loft(bm_f, skull_rings, cap_start=True, cap_end=True)
    # Rising spectral flame crown tongues
    flame_specs = [
        ((0.0, 0.00, 1.84), (0.0, 0.03, 2.06), 0.052, Vector((0.02, 0.02, 0.0))),
        ((-0.05, -0.02, 1.81), (-0.09, 0.01, 1.99), 0.040, Vector((-0.02, 0.01, 0.0))),
        ((0.05, -0.02, 1.81), (0.09, 0.01, 2.00), 0.040, Vector((0.02, 0.01, 0.0))),
        ((-0.04, 0.05, 1.80), (-0.07, 0.08, 1.96), 0.038, Vector((0.0, 0.02, 0.0))),
        ((0.04, 0.05, 1.80), (0.07, 0.08, 1.97), 0.038, Vector((0.0, 0.02, 0.0))),
        ((0.0, 0.06, 1.76), (0.0, 0.10, 1.94), 0.042, Vector((0.0, 0.03, 0.0))),
    ]
    for b, t, r, bend in flame_specs:
        C.add_tapered_spike(bm_f, b, t, r, segs=6, bend=bend)
    meshes.append(C.make_mesh_obj("rev_skull_flame", bm_f, mats["flame"]))

    # Dark recessed skull eye sockets (angled menacing brow), nasal cavity & grinning jaw
    bm_sd = bmesh.new()
    C.add_box(bm_sd, (-0.038, -0.096, 1.758), (0.040, 0.022, 0.026), rot=(0.0, 0.25, 0.15))
    C.add_box(bm_sd, (0.038, -0.096, 1.758), (0.040, 0.022, 0.026), rot=(0.0, -0.25, -0.15))
    C.add_box(bm_sd, (0.0, -0.100, 1.716), (0.022, 0.020, 0.030))  # nasal cavity
    C.add_box(bm_sd, (0.0, -0.088, 1.662), (0.082, 0.024, 0.032))  # wide grinning jaw recess
    meshes.append(C.make_mesh_obj("rev_skull_sockets", bm_sd, mats["skull_dark"], smooth=False))

    # Bright glowing eyes & vertical grinning teeth bars inside jaw
    bm_pe = bmesh.new()
    C.add_sphere(bm_pe, (-0.038, -0.108, 1.758), (0.013, 0.008, 0.009), segs=6, rings=5)
    C.add_sphere(bm_pe, (0.038, -0.108, 1.758), (0.013, 0.008, 0.009), segs=6, rings=5)
    for tx in (-0.028, -0.014, 0.0, 0.014, 0.028):
        C.add_box(bm_pe, (tx, -0.100, 1.662), (0.007, 0.008, 0.024))
    meshes.append(C.make_mesh_obj("rev_skull_eyes", bm_pe, mats["flame"]))

    # 4. Horned Skull-Motif Pauldrons (left + mirrored right)
    bm = bmesh.new()
    p_rings = [
        C.ellipse_ring((-0.27, 0.00, 1.44), 0.12, 0.14, 10, rot_y=0.38),
        C.ellipse_ring((-0.25, 0.00, 1.54), 0.14, 0.16, 10, rot_y=0.25),
        C.ellipse_ring((-0.20, 0.00, 1.62), 0.09, 0.11, 10, rot_y=0.12),
    ]
    C.add_loft(bm, p_rings, cap_start=True, cap_end=True)
    # Embossed skull face on outer pauldron
    C.add_sphere(bm, (-0.34, -0.02, 1.52), (0.055, 0.065, 0.068), segs=8, rings=6)
    # Sweeping upward curved horn on each pauldron
    C.add_tapered_spike(
        bm, (-0.31, 0.00, 1.58), (-0.44, 0.00, 1.84), 0.038, segs=6,
        bend=Vector((-0.09, 0.0, -0.03))
    )
    C.mirror_mesh_x(bm)
    meshes.append(C.make_mesh_obj("rev_pauldrons", bm, mats["bone_iron"]))

    # 5. Segmented Dark-Iron Arms & Gauntlets (A-pose)
    bm = bmesh.new()
    arm_pts = [
        ((-0.24, 0.00, 1.48), 0.078, 0.078),  # shoulder
        ((-0.34, 0.00, 1.28), 0.072, 0.072),  # upper arm
        ((-0.41, 0.01, 1.12), 0.068, 0.068),  # elbow
        ((-0.45, -0.01, 1.02), 0.088, 0.088), # flared gauntlet cuff
        ((-0.49, -0.03, 0.86), 0.074, 0.070), # forearm
        ((-0.51, -0.04, 0.78), 0.058, 0.054), # wrist
    ]
    C.add_limb_tube(bm, arm_pts, segs=10)
    # Armored gauntlet hand
    C.add_sphere(bm, (-0.52, -0.04, 0.72), (0.052, 0.044, 0.065), segs=8, rings=6)
    C.mirror_mesh_x(bm)
    meshes.append(C.make_mesh_obj("rev_arms", bm, mats["armor"]))

    # 6. Lean Armored Legs, Knee Guards & Knight Boots (Z=0)
    bm = bmesh.new()
    leg_pts = [
        ((-0.12, 0.00, 0.94), 0.095, 0.095),  # hip
        ((-0.14, -0.01, 0.70), 0.088, 0.088), # thigh
        ((-0.15, -0.02, 0.49), 0.082, 0.088), # knee
        ((-0.15, 0.00, 0.30), 0.086, 0.084),  # greave
        ((-0.15, 0.01, 0.13), 0.066, 0.070),  # ankle
        ((-0.15, 0.01, 0.05), 0.064, 0.075),  # heel
    ]
    C.add_limb_tube(bm, leg_pts, segs=10)
    C.add_box(bm, (-0.15, -0.085, 0.49), (0.095, 0.055, 0.12), rot=(0.12, 0, 0))
    boot_rings = [
        C.ellipse_ring((-0.15, -0.04, 0.00), 0.072, 0.135, 10, pinch_y=0.25),
        C.ellipse_ring((-0.15, -0.03, 0.05), 0.070, 0.128, 10, pinch_y=0.20),
        C.ellipse_ring((-0.15, 0.00, 0.10), 0.060, 0.092, 10),
    ]
    C.add_loft(bm, boot_rings, cap_start=True, cap_end=True)
    C.mirror_mesh_x(bm)
    meshes.append(C.make_mesh_obj("rev_legs", bm, mats["armor"]))

    # 7. Tattered Mantle, Scarf, Back Cloak & Split Front Skirt
    bm = bmesh.new()
    # Draped neck scarf
    scarf_rings = [
        C.ellipse_ring((0, -0.01, 1.50), 0.17, 0.15, 12),
        C.ellipse_ring((0, -0.01, 1.61), 0.155, 0.14, 12),
        C.ellipse_ring((0, -0.01, 1.66), 0.13, 0.12, 12),
    ]
    C.add_loft(bm, scarf_rings, cap_start=True, cap_end=True)
    # Long tattered back cloak (shoulders down to ankles)
    cloak_rows = [
        [(0.22, 0.13, 1.56), (0.11, 0.15, 1.56), (0.0, 0.16, 1.56), (-0.11, 0.15, 1.56), (-0.22, 0.13, 1.56)],
        [(0.28, 0.19, 1.15), (0.14, 0.21, 1.15), (0.0, 0.22, 1.15), (-0.14, 0.21, 1.15), (-0.28, 0.19, 1.15)],
        [(0.38, 0.24, 0.65), (0.19, 0.26, 0.65), (0.0, 0.27, 0.65), (-0.19, 0.26, 0.65), (-0.38, 0.24, 0.65)],
        [(0.46, 0.28, 0.22), (0.23, 0.30, 0.12), (0.0, 0.31, 0.24), (-0.23, 0.30, 0.10), (-0.46, 0.28, 0.20)],
    ]
    C.add_cloth_panel(bm, cloak_rows, thickness=0.014)
    # Front tattered tabard / scarf sash
    front_rows = [
        [(-0.14, -0.145, 1.05), (-0.07, -0.155, 1.05), (0.0, -0.16, 1.05), (0.07, -0.155, 1.05), (0.14, -0.145, 1.05)],
        [(-0.18, -0.17, 0.68), (-0.09, -0.18, 0.68), (0.0, -0.185, 0.68), (0.09, -0.18, 0.68), (0.18, -0.17, 0.68)],
        [(-0.22, -0.18, 0.34), (-0.10, -0.19, 0.24), (0.0, -0.195, 0.38), (0.10, -0.19, 0.22), (0.22, -0.18, 0.32)],
    ]
    C.add_cloth_panel(bm, front_rows, thickness=0.014)
    # Draped front shoulder stole (right side)
    stole_rows = [
        [(-0.16, -0.12, 1.54), (-0.08, -0.15, 1.54), (-0.02, -0.15, 1.54)],
        [(-0.20, -0.16, 1.12), (-0.11, -0.18, 1.12), (-0.04, -0.18, 1.12)],
        [(-0.28, -0.18, 0.56), (-0.18, -0.19, 0.46), (-0.10, -0.19, 0.60)],
    ]
    C.add_cloth_panel(bm, stole_rows, thickness=0.012)
    meshes.append(C.make_mesh_obj("rev_cloth", bm, mats["cloth"], smooth=False))

    # 8. Draped Iron Chain across back of cloak
    bm = bmesh.new()
    chain_pts = [
        ((-0.18, 0.16, 1.48), 0.014, 0.014),
        ((-0.07, 0.21, 1.32), 0.014, 0.014),
        ((0.06, 0.22, 1.24), 0.014, 0.014),
        ((0.18, 0.19, 1.28), 0.014, 0.014),
    ]
    C.add_limb_tube(bm, chain_pts, segs=6)
    meshes.append(C.make_mesh_obj("rev_chain", bm, mats["armor"]))

    # 9. Curved Spectral Blade in Right Hand (-0.52, -0.04, 0.72)
    bm_w = bmesh.new()
    # Hilt & crossguard
    hilt_pts = [
        ((-0.52, 0.12, 0.80), 0.016, 0.016),
        ((-0.52, -0.04, 0.72), 0.018, 0.018),
        ((-0.52, -0.16, 0.66), 0.022, 0.022),
    ]
    C.add_limb_tube(bm_w, hilt_pts, segs=6)
    C.add_box(bm_w, (-0.52, -0.16, 0.66), (0.04, 0.04, 0.18), rot=(0.45, 0, 0))
    # Dark obsidian curved spine of blade
    blade_pts = [
        ((-0.52, -0.18, 0.65), 0.012, 0.032),
        ((-0.52, -0.44, 0.54), 0.011, 0.042),
        ((-0.52, -0.72, 0.46), 0.010, 0.038),
        ((-0.52, -0.96, 0.44), 0.008, 0.024),
        ((-0.52, -1.10, 0.48), 0.004, 0.006),
    ]
    C.add_limb_tube(bm_w, blade_pts, segs=6)
    meshes.append(C.make_mesh_obj("rev_weapon", bm_w, mats["weapon"], smooth=False))

    # Glowing cyan-teal spectral blade edge
    bm_we = bmesh.new()
    edge_pts = [
        ((-0.52, -0.20, 0.62), 0.006, 0.016),
        ((-0.52, -0.46, 0.50), 0.006, 0.022),
        ((-0.52, -0.74, 0.42), 0.005, 0.020),
        ((-0.52, -0.98, 0.41), 0.004, 0.014),
        ((-0.52, -1.12, 0.48), 0.003, 0.004),
    ]
    C.add_limb_tube(bm_we, edge_pts, segs=5)
    meshes.append(C.make_mesh_obj("rev_weapon_edge", bm_we, mats["flame"], smooth=False))

    for m in meshes:
        C.generate_box_uvs(m, scale=1.3)

    return meshes


def build_rig():
    bones = [
        ("Hips", (0, 0, 0.96), (0, 0, 1.12), None),
        ("Spine", (0, 0, 1.12), (0, 0, 1.32), "Hips"),
        ("Chest", (0, 0, 1.32), (0, 0, 1.58), "Spine"),
        ("Neck", (0, 0, 1.58), (0, 0, 1.65), "Chest"),
        ("Head", (0, 0, 1.65), (0, 0, 1.92), "Neck"),
        # Right Arm (-X)
        ("RightShoulder", (-0.08, 0, 1.52), (-0.24, 0, 1.48), "Chest"),
        ("RightUpperArm", (-0.24, 0, 1.48), (-0.41, 0.01, 1.12), "RightShoulder"),
        ("RightLowerArm", (-0.41, 0.01, 1.12), (-0.51, -0.04, 0.78), "RightUpperArm"),
        ("RightHand", (-0.51, -0.04, 0.78), (-0.52, -0.04, 0.66), "RightLowerArm"),
        ("Weapon_R", (-0.52, -0.04, 0.72), (-0.52, -1.00, 0.46), "RightHand"),
        # Left Arm (+X)
        ("LeftShoulder", (0.08, 0, 1.52), (0.24, 0, 1.48), "Chest"),
        ("LeftUpperArm", (0.24, 0, 1.48), (0.41, 0.01, 1.12), "LeftShoulder"),
        ("LeftLowerArm", (0.41, 0.01, 1.12), (0.51, -0.04, 0.78), "LeftUpperArm"),
        ("LeftHand", (0.51, -0.04, 0.78), (0.52, -0.04, 0.66), "LeftLowerArm"),
        # Right Leg (-X)
        ("RightUpperLeg", (-0.13, 0, 0.94), (-0.15, -0.02, 0.49), "Hips"),
        ("RightLowerLeg", (-0.15, -0.02, 0.49), (-0.15, 0.01, 0.12), "RightUpperLeg"),
        ("RightFoot", (-0.15, 0.01, 0.12), (-0.15, -0.11, 0.02), "RightLowerLeg"),
        # Left Leg (+X)
        ("LeftUpperLeg", (0.13, 0, 0.94), (0.15, -0.02, 0.49), "Hips"),
        ("LeftLowerLeg", (0.15, -0.02, 0.49), (0.15, 0.01, 0.12), "LeftUpperLeg"),
        ("LeftFoot", (0.15, 0.01, 0.12), (0.15, -0.11, 0.02), "LeftLowerLeg"),
    ]
    return C.build_armature("revenant_rig", bones)


def pose_idle(arm, t, f):
    s = math.sin(2.0 * math.pi * t)
    c = math.cos(2.0 * math.pi * t)
    C.set_loc(arm, "Hips", 0.0, 0.0, 0.014 * s, f)
    C.set_rot(arm, "Spine", 4.0 + 2.5 * s, 0.0, 3.0 * c, f)
    C.set_rot(arm, "Chest", 5.0 + 2.0 * s, 0.0, -2.0 * c, f)
    C.set_rot(arm, "Head", -5.0 + 3.0 * s, 0.0, 4.0 * c, f)
    C.set_rot(arm, "RightUpperArm", 12.0 + 3.0 * s, 0.0, 12.0, f)
    C.set_rot(arm, "RightLowerArm", -22.0 + 4.0 * s, 0.0, 0.0, f)
    C.set_rot(arm, "LeftUpperArm", -8.0 - 3.0 * s, 0.0, -10.0, f)
    C.set_rot(arm, "LeftLowerArm", -18.0, 0.0, 0.0, f)


def pose_run(arm, t, f):
    ph = 2.0 * math.pi * t
    s, c = math.sin(ph), math.cos(ph)
    bob = abs(s) * 0.045
    C.set_loc(arm, "Hips", 0.0, 0.0, -0.04 + bob, f)
    C.set_rot(arm, "Hips", 18.0, 0.0, -10.0 * s, f)
    C.set_rot(arm, "Spine", 12.0, 0.0, 8.0 * s, f)
    C.set_rot(arm, "Chest", 10.0, 0.0, 10.0 * s, f)
    C.set_rot(arm, "Head", -22.0, 0.0, -6.0 * s, f)
    C.set_rot(arm, "LeftUpperLeg", -42.0 * s, 0.0, 0.0, f)
    C.set_rot(arm, "LeftLowerLeg", max(0.0, 52.0 * c) + 12.0, 0.0, 0.0, f)
    C.set_rot(arm, "RightUpperLeg", 42.0 * s, 0.0, 0.0, f)
    C.set_rot(arm, "RightLowerLeg", max(0.0, -52.0 * c) + 12.0, 0.0, 0.0, f)
    C.set_rot(arm, "RightUpperArm", 20.0 * s + 16.0, 0.0, 16.0, f)
    C.set_rot(arm, "RightLowerArm", -26.0, 0.0, 0.0, f)
    C.set_rot(arm, "LeftUpperArm", -32.0 * s, 0.0, -16.0, f)
    C.set_rot(arm, "LeftLowerArm", -34.0, 0.0, 0.0, f)


def pose_attack(arm, t, f):
    # Agile sweeping curved-blade slash
    if t < 0.30:
        u = t / 0.30
        C.set_rot(arm, "Spine", 6.0 * u, 0.0, -28.0 * u, f)
        C.set_rot(arm, "Chest", 6.0 * u, 0.0, -24.0 * u, f)
        C.set_rot(arm, "RightUpperArm", -55.0 * u, 0.0, 48.0 * u, f)
        C.set_rot(arm, "RightLowerArm", -35.0 * u, 0.0, 0.0, f)
        C.set_rot(arm, "LeftUpperArm", 18.0 * u, 0.0, -20.0 * u, f)
    elif t < 0.60:
        u = (t - 0.30) / 0.30
        C.set_loc(arm, "Hips", 0.0, -0.10 * u, -0.05 * u, f)
        C.set_rot(arm, "Spine", 6.0 + 18.0 * u, 0.0, -28.0 + 68.0 * u, f)
        C.set_rot(arm, "Chest", 6.0 + 16.0 * u, 0.0, -24.0 + 58.0 * u, f)
        C.set_rot(arm, "RightUpperArm", -55.0 + 125.0 * u, 0.0, 48.0 - 88.0 * u, f)
        C.set_rot(arm, "RightLowerArm", -35.0 + 25.0 * u, 0.0, 0.0, f)
        C.set_rot(arm, "LeftUpperArm", 18.0 - 40.0 * u, 0.0, -20.0, f)
    else:
        u = (t - 0.60) / 0.40
        k = 1.0 - u
        C.set_loc(arm, "Hips", 0.0, -0.10 * k, -0.05 * k, f)
        C.set_rot(arm, "Spine", 24.0 * k, 0.0, 40.0 * k, f)
        C.set_rot(arm, "Chest", 22.0 * k, 0.0, 34.0 * k, f)
        C.set_rot(arm, "RightUpperArm", 70.0 * k, 0.0, -40.0 * k, f)
        C.set_rot(arm, "RightLowerArm", -10.0 * k, 0.0, 0.0, f)
        C.set_rot(arm, "LeftUpperArm", -22.0 * k, 0.0, -20.0 * k, f)


def main():
    C.clear_scene()
    C.ensure_dirs()
    mats = create_materials()
    meshes = build_meshes(mats)
    arm = build_rig()

    C.bind_meshes_to_armature(
        arm, meshes,
        bone_overrides={
            "rev_weapon": "Weapon_R",
            "rev_weapon_edge": "Weapon_R",
            "rev_skull_flame": "Head",
            "rev_skull_sockets": "Head",
            "rev_skull_eyes": "Head",
        },
        sharpness=14.0,
    )

    C.bake_nla_clip(arm, "idle", 60, pose_idle)
    C.bake_nla_clip(arm, "run", 24, pose_run)
    C.bake_nla_clip(arm, "attack", 20, pose_attack)

    total_tris, per_obj = C.count_tris(meshes)
    print(f"=== ABYSS REVENANT TRIS: {total_tris} ===")
    for k, v in per_obj.items():
        print(f"  {k}: {v}")

    bpy.ops.wm.save_as_mainfile(filepath=str(BLEND_PATH))
    print("SAVED BLEND", BLEND_PATH)

    C.render_eevee_previews("revenant", height_m=1.95)
    C.export_enemy_glb(arm, meshes, GLB_PATH)


if __name__ == "__main__":
    main()
