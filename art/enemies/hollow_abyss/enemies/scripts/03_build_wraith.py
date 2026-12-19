"""Build, texture, rig, animate, preview, and export Abyss Wraith (~1.85 m tall, <= 7,500 tris).
Faithful to art/enemies/hollow_abyss/reference/stitch_abyss_wraith_turnaround.jpg.

Run:
  blender --background --factory-startup --python art/enemies/hollow_abyss/enemies/scripts/03_build_wraith.py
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

GLB_PATH = C.ROOT / "assets" / "characters" / "abyss_wraith" / "wraith.glb"
BLEND_PATH = C.BLEND_DIR / "wraith_v002.blend"


def create_materials():
    mats = {}
    mats["skin"] = C.create_painterly_material(
        "wraith_skin",
        base_rgb=(0.48, 0.62, 0.65),
        dark_rgb=(0.24, 0.34, 0.38),
        highlight_rgb=(0.72, 0.84, 0.86),
        metallic=0.0, roughness=0.58, seed=31
    )
    mats["hair"] = C.create_painterly_material(
        "wraith_hair",
        base_rgb=(0.66, 0.72, 0.76),
        dark_rgb=(0.35, 0.40, 0.46),
        highlight_rgb=(0.88, 0.92, 0.96),
        metallic=0.05, roughness=0.48, seed=32, stretch_y=5.0
    )
    mats["armor"] = C.create_painterly_material(
        "wraith_armor",
        base_rgb=(0.15, 0.13, 0.19),
        dark_rgb=(0.06, 0.05, 0.09),
        highlight_rgb=(0.30, 0.27, 0.38),
        metallic=0.72, roughness=0.36, seed=33
    )
    mats["plume"] = C.create_painterly_material(
        "wraith_plume",
        base_rgb=(0.24, 0.16, 0.30),
        dark_rgb=(0.10, 0.06, 0.14),
        highlight_rgb=(0.42, 0.30, 0.50),
        metallic=0.0, roughness=0.72, seed=34, stretch_y=4.0
    )
    mats["robes"] = C.create_painterly_material(
        "wraith_robes",
        base_rgb=(0.22, 0.21, 0.19),
        dark_rgb=(0.09, 0.09, 0.08),
        highlight_rgb=(0.35, 0.34, 0.30),
        metallic=0.0, roughness=0.86, seed=35, stretch_y=3.5
    )
    mats["emissive"] = C.create_painterly_material(
        "wraith_emissive",
        base_rgb=(0.14, 0.96, 0.94),
        dark_rgb=(0.05, 0.68, 0.76),
        highlight_rgb=(0.76, 1.0, 0.98),
        metallic=0.0, roughness=0.20,
        emissive_rgb=(0.10, 0.98, 0.95),
        emissive_strength=5.8,
        seed=36
    )
    return mats


def build_meshes(mats):
    meshes = []

    # 1. Pale Spectral Body (slender torso, neck, head, bare arms & thighs/feet)
    bm = bmesh.new()
    # Slender torso & neck
    body_rings = [
        C.ellipse_ring((0, 0.00, 0.88), 0.135, 0.100, 12),  # hips
        C.ellipse_ring((0, 0.00, 1.04), 0.115, 0.088, 12),  # slender waist
        C.ellipse_ring((0, -0.01, 1.24), 0.145, 0.112, 12), # bust / chest
        C.ellipse_ring((0, 0.00, 1.38), 0.140, 0.095, 12),  # collarbone
        C.ellipse_ring((0, 0.00, 1.46), 0.052, 0.054, 12),  # neck base
        C.ellipse_ring((0, -0.01, 1.54), 0.048, 0.052, 12), # neck top
    ]
    C.add_loft(bm, body_rings, cap_start=True, cap_end=True)
    # Sculpted head & chin
    head_rings = [
        C.ellipse_ring((0, -0.02, 1.52), 0.042, 0.052, 12, pinch_y=0.35),
        C.ellipse_ring((0, -0.02, 1.59), 0.068, 0.080, 12, pinch_y=0.22),
        C.ellipse_ring((0, -0.01, 1.67), 0.078, 0.092, 12, pinch_y=0.10),
        C.ellipse_ring((0, 0.00, 1.74), 0.066, 0.078, 12),
        C.ellipse_ring((0, 0.01, 1.77), 0.026, 0.032, 12),
    ]
    C.add_loft(bm, head_rings, cap_start=True, cap_end=True)
    # Slender spectral arms (A-pose, mirrored)
    bm_limbs = bmesh.new()
    arm_pts = [
        ((-0.16, 0.00, 1.38), 0.052, 0.052),
        ((-0.27, 0.00, 1.20), 0.045, 0.045),
        ((-0.36, 0.01, 1.05), 0.042, 0.042),
        ((-0.44, -0.02, 0.84), 0.038, 0.036),
        ((-0.46, -0.03, 0.76), 0.032, 0.028),
    ]
    C.add_limb_tube(bm_limbs, arm_pts, segs=8)
    C.add_sphere(bm_limbs, (-0.47, -0.03, 0.71), (0.036, 0.028, 0.050), segs=8, rings=6)
    # Slender spectral legs + bare feet (at Z=0.0)
    leg_pts = [
        ((-0.09, 0.00, 0.88), 0.074, 0.076),
        ((-0.10, -0.01, 0.64), 0.064, 0.066),
        ((-0.10, -0.01, 0.45), 0.054, 0.056),
        ((-0.10, 0.00, 0.25), 0.048, 0.050),
        ((-0.10, 0.01, 0.08), 0.038, 0.042),
    ]
    C.add_limb_tube(bm_limbs, leg_pts, segs=8)
    foot_rings = [
        C.ellipse_ring((-0.10, -0.04, 0.00), 0.044, 0.105, 8, pinch_y=0.25),
        C.ellipse_ring((-0.10, -0.03, 0.04), 0.040, 0.095, 8, pinch_y=0.20),
        C.ellipse_ring((-0.10, 0.00, 0.08), 0.036, 0.060, 8),
    ]
    C.add_loft(bm_limbs, foot_rings, cap_start=True, cap_end=True)
    C.mirror_mesh_x(bm_limbs)
    # Merge bm_limbs into bm
    me_tmp = bpy.data.meshes.new("_tmp_wraith_limbs")
    bm_limbs.to_mesh(me_tmp)
    bm_limbs.free()
    bm.from_mesh(me_tmp)
    bpy.data.meshes.remove(me_tmp)
    meshes.append(C.make_mesh_obj("wraith_body", bm, mats["skin"]))

    # 2. Raven / Beak-Visored Dark Helm (brow raised slightly so glowing cyan eyes are clearly visible!)
    bm = bmesh.new()
    helm_rings = [
        C.ellipse_ring((0, 0.00, 1.648), 0.088, 0.102, 12),
        C.ellipse_ring((0, 0.00, 1.715), 0.092, 0.106, 12),
        C.ellipse_ring((0, 0.01, 1.775), 0.072, 0.086, 12),
        C.ellipse_ring((0, 0.01, 1.825), 0.030, 0.042, 12),
    ]
    C.add_loft(bm, helm_rings, cap_start=True, cap_end=True)
    # Curved raven beak visor projecting forward-down over nose bridge
    C.add_tapered_spike(
        bm, (0.0, -0.088, 1.70), (0.0, -0.21, 1.58), 0.036, segs=6,
        bend=Vector((0.0, -0.03, 0.04))
    )
    meshes.append(C.make_mesh_obj("wraith_helm", bm, mats["armor"]))

    # 3. Flowing Dark Purple Feather Plume on Helm Crown
    bm = bmesh.new()
    plume_specs = [
        ((0.0, 0.00, 1.80), (0.0, 0.24, 1.92), 0.045, Vector((0.0, 0.02, 0.09))),
        ((-0.02, 0.02, 1.79), (-0.06, 0.26, 1.84), 0.034, Vector((-0.02, 0.02, 0.07))),
        ((0.02, 0.02, 1.79), (0.06, 0.26, 1.84), 0.034, Vector((0.02, 0.02, 0.07))),
    ]
    for b, t, r, bend in plume_specs:
        C.add_tapered_spike(bm, b, t, r, segs=6, bend=bend)
    meshes.append(C.make_mesh_obj("wraith_plume", bm, mats["plume"]))

    # 4. Long Flowing Silver-White Hair Locks streaming out behind & to the side
    bm = bmesh.new()
    hair_locks = [
        ((0.04, 0.06, 1.64), (0.34, 0.14, 1.44), 0.044, Vector((0.08, 0.06, 0.04))),
        ((0.05, 0.05, 1.60), (0.42, 0.10, 1.36), 0.038, Vector((0.10, 0.04, 0.05))),
        ((0.03, 0.07, 1.58), (0.36, 0.18, 1.24), 0.038, Vector((0.06, 0.05, -0.02))),
        ((-0.04, 0.07, 1.62), (-0.16, 0.18, 1.32), 0.042, Vector((-0.04, 0.06, 0.0))),
        ((0.00, 0.08, 1.62), (0.12, 0.22, 1.26), 0.048, Vector((0.04, 0.06, 0.02))),
        ((0.06, -0.01, 1.60), (0.14, -0.04, 1.34), 0.026, Vector((0.03, 0.0, 0.0))),
        ((-0.06, -0.01, 1.60), (-0.12, -0.04, 1.34), 0.026, Vector((-0.03, 0.0, 0.0))),
    ]
    for b, t, r, bend in hair_locks:
        C.add_tapered_spike(bm, b, t, r, segs=6, bend=bend)
    meshes.append(C.make_mesh_obj("wraith_hair", bm, mats["hair"]))

    # 5. Sleek Dark-Violet Armor: Breastplate, Flared Shoulder-Wings, Bracers & Greaves
    bm = bmesh.new()
    # Corset breastplate shell + armored hip belt & pelvis tasset
    cuirass_rings = [
        C.ellipse_ring((0, -0.005, 0.87), 0.140, 0.106, 12),
        C.ellipse_ring((0, -0.006, 1.02), 0.128, 0.100, 12),
        C.ellipse_ring((0, -0.012, 1.16), 0.142, 0.110, 12),
        C.ellipse_ring((0, -0.016, 1.28), 0.160, 0.126, 12),
        C.ellipse_ring((0, -0.008, 1.36), 0.150, 0.106, 12),
    ]
    C.add_loft(bm, cuirass_rings, cap_start=True, cap_end=True)
    # Mirrored sharp shoulder-wings, rounded deltoid cap, spiked bracers, armored knee-high greaves
    bm_arm = bmesh.new()
    C.add_sphere(bm_arm, (-0.16, 0.00, 1.37), (0.062, 0.060, 0.060), segs=8, rings=6)
    # Flared pointed shoulder wing
    C.add_tapered_spike(
        bm_arm, (-0.15, 0.00, 1.42), (-0.36, 0.01, 1.46), 0.055, segs=5,
        bend=Vector((-0.04, 0.0, 0.03))
    )
    # Bracer gauntlet
    bracer_pts = [
        ((-0.36, 0.01, 1.05), 0.055, 0.055),
        ((-0.41, -0.01, 0.93), 0.054, 0.052),
        ((-0.45, -0.02, 0.81), 0.044, 0.042),
    ]
    C.add_limb_tube(bm_arm, bracer_pts, segs=8)
    # Armored greaves & knee guard
    greave_pts = [
        ((-0.10, -0.01, 0.52), 0.068, 0.072),
        ((-0.10, -0.01, 0.42), 0.064, 0.066),
        ((-0.10, 0.00, 0.24), 0.058, 0.060),
        ((-0.10, 0.00, 0.11), 0.048, 0.050),
    ]
    C.add_limb_tube(bm_arm, greave_pts, segs=8)
    C.mirror_mesh_x(bm_arm)
    me_tmp = bpy.data.meshes.new("_tmp_wraith_arm")
    bm_arm.to_mesh(me_tmp)
    bm_arm.free()
    bm.from_mesh(me_tmp)
    bpy.data.meshes.remove(me_tmp)
    meshes.append(C.make_mesh_obj("wraith_armor", bm, mats["armor"]))

    # 6. Tattered Flowing Split Cloak & Side Robe Panels
    bm = bmesh.new()
    # Long tattered back cloak
    cloak_rows = [
        [(0.18, 0.10, 1.42), (0.09, 0.12, 1.42), (0.0, 0.13, 1.42), (-0.09, 0.12, 1.42), (-0.18, 0.10, 1.42)],
        [(0.24, 0.16, 1.00), (0.12, 0.18, 1.00), (0.0, 0.19, 1.00), (-0.12, 0.18, 1.00), (-0.24, 0.16, 1.00)],
        [(0.34, 0.22, 0.52), (0.17, 0.24, 0.52), (0.0, 0.25, 0.52), (-0.17, 0.24, 0.52), (-0.34, 0.22, 0.52)],
        [(0.42, 0.26, 0.14), (0.20, 0.28, 0.06), (0.0, 0.29, 0.18), (-0.20, 0.28, 0.06), (-0.42, 0.26, 0.14)],
    ]
    C.add_cloth_panel(bm, cloak_rows, thickness=0.012)
    # Split hip robe panels (left & right, showing legs in front like Stitch reference)
    for sx in (-1.0, 1.0):
        side_rows = [
            [(sx * 0.08, -0.10, 1.02), (sx * 0.15, -0.02, 1.02), (sx * 0.16, 0.08, 1.02)],
            [(sx * 0.14, -0.11, 0.58), (sx * 0.22, -0.02, 0.58), (sx * 0.23, 0.10, 0.58)],
            [(sx * 0.20, -0.12, 0.16), (sx * 0.28, -0.02, 0.08), (sx * 0.30, 0.12, 0.18)],
        ]
        if sx < 0:
            side_rows = [list(reversed(r)) for r in side_rows]
        C.add_cloth_panel(bm, side_rows, thickness=0.011)
    meshes.append(C.make_mesh_obj("wraith_robes", bm, mats["robes"], smooth=False))

    # 7. Glowing Cyan-Teal Eyes, Energy Horns & Rune Cracks (chest, bracers, greaves)
    bm = bmesh.new()
    # Glowing cyan eyes right beneath the raven-beak brow
    C.add_sphere(bm, (-0.028, -0.088, 1.618), (0.013, 0.009, 0.008), segs=6, rings=5)
    C.add_sphere(bm, (0.028, -0.088, 1.618), (0.013, 0.009, 0.008), segs=6, rings=5)
    # Curved glowing energy horns on helm temples
    for sx in (-1.0, 1.0):
        C.add_tapered_spike(
            bm, (sx * 0.075, -0.02, 1.72), (sx * 0.145, -0.02, 1.86), 0.020, segs=6,
            bend=Vector((sx * 0.04, 0.0, 0.02))
        )
    # Glowing arcane chest rune-cracks (diamond core + radiating spectral veins)
    C.add_sphere(bm, (0.0, -0.132, 1.22), (0.018, 0.010, 0.026), segs=6, rings=5)
    C.add_limb_tube(bm, [((-0.09, -0.118, 1.31), 0.006, 0.006), ((-0.03, -0.130, 1.25), 0.009, 0.008), ((0.0, -0.134, 1.22), 0.011, 0.009), ((0.03, -0.130, 1.25), 0.009, 0.008), ((0.09, -0.118, 1.31), 0.006, 0.006)], segs=5)
    C.add_limb_tube(bm, [((-0.06, -0.116, 1.12), 0.006, 0.006), ((0.0, -0.132, 1.22), 0.010, 0.009), ((0.06, -0.116, 1.12), 0.006, 0.006)], segs=5)
    C.add_limb_tube(bm, [((0.0, -0.132, 1.22), 0.008, 0.008), ((0.0, -0.118, 1.06), 0.006, 0.006)], segs=5)
    # Glowing V-chevrons on bracers & greaves
    for sx in (-1.0, 1.0):
        C.add_limb_tube(bm, [((sx * 0.39, -0.058, 0.97), 0.008, 0.008), ((sx * 0.43, -0.064, 0.90), 0.010, 0.008), ((sx * 0.45, -0.058, 0.84), 0.008, 0.008)], segs=5)
        C.add_limb_tube(bm, [((sx * 0.13, -0.068, 0.32), 0.007, 0.007), ((sx * 0.10, -0.072, 0.24), 0.009, 0.008), ((sx * 0.07, -0.068, 0.32), 0.007, 0.007)], segs=5)
    meshes.append(C.make_mesh_obj("wraith_emissive", bm, mats["emissive"], smooth=False))

    # 8. Floating Dark Spectral Staff / Censer (beside/in right hand)
    bm_s = bmesh.new()
    staff_pts = [
        ((-0.50, -0.05, 0.24), 0.010, 0.010),
        ((-0.50, -0.05, 0.72), 0.018, 0.018),  # grip height
        ((-0.50, -0.05, 1.48), 0.020, 0.020),
        ((-0.50, -0.05, 1.66), 0.026, 0.026),  # finial neck
    ]
    C.add_limb_tube(bm_s, staff_pts, segs=8)
    # Crescent dark-iron censer cage at top of staff
    C.add_tapered_spike(bm_s, (-0.50, -0.05, 1.64), (-0.61, -0.05, 1.90), 0.022, segs=5, bend=Vector((-0.07, 0.0, 0.03)))
    C.add_tapered_spike(bm_s, (-0.50, -0.05, 1.64), (-0.39, -0.05, 1.90), 0.022, segs=5, bend=Vector((0.07, 0.0, 0.03)))
    meshes.append(C.make_mesh_obj("wraith_staff", bm_s, mats["armor"], smooth=False))

    # Glowing spectral orb core inside the staff censer
    bm_sg = bmesh.new()
    C.add_sphere(bm_sg, (-0.50, -0.05, 1.80), (0.052, 0.052, 0.072), segs=10, rings=8)
    meshes.append(C.make_mesh_obj("wraith_staff_core", bm_sg, mats["emissive"]))

    for m in meshes:
        C.generate_box_uvs(m, scale=1.4)

    return meshes


def build_rig():
    bones = [
        ("Hips", (0, 0, 0.90), (0, 0, 1.06), None),
        ("Spine", (0, 0, 1.06), (0, 0, 1.24), "Hips"),
        ("Chest", (0, 0, 1.24), (0, 0, 1.44), "Spine"),
        ("Neck", (0, 0, 1.44), (0, 0, 1.54), "Chest"),
        ("Head", (0, 0, 1.54), (0, 0, 1.82), "Neck"),
        # Right Arm (-X)
        ("RightShoulder", (-0.07, 0, 1.39), (-0.16, 0, 1.38), "Chest"),
        ("RightUpperArm", (-0.16, 0, 1.38), (-0.36, 0.01, 1.05), "RightShoulder"),
        ("RightLowerArm", (-0.36, 0.01, 1.05), (-0.46, -0.03, 0.76), "RightUpperArm"),
        ("RightHand", (-0.46, -0.03, 0.76), (-0.47, -0.03, 0.66), "RightLowerArm"),
        ("Weapon_R", (-0.56, -0.05, 0.72), (-0.56, -0.05, 1.82), "RightHand"),
        # Left Arm (+X)
        ("LeftShoulder", (0.07, 0, 1.39), (0.16, 0, 1.38), "Chest"),
        ("LeftUpperArm", (0.16, 0, 1.38), (0.36, 0.01, 1.05), "LeftShoulder"),
        ("LeftLowerArm", (0.36, 0.01, 1.05), (0.46, -0.03, 0.76), "LeftUpperArm"),
        ("LeftHand", (0.46, -0.03, 0.76), (0.47, -0.03, 0.66), "LeftLowerArm"),
        # Right Leg (-X)
        ("RightUpperLeg", (-0.09, 0, 0.88), (-0.10, -0.01, 0.45), "Hips"),
        ("RightLowerLeg", (-0.10, -0.01, 0.45), (-0.10, 0.01, 0.08), "RightUpperLeg"),
        ("RightFoot", (-0.10, 0.01, 0.08), (-0.10, -0.09, 0.02), "RightLowerLeg"),
        # Left Leg (+X)
        ("LeftUpperLeg", (0.09, 0, 0.88), (0.10, -0.01, 0.45), "Hips"),
        ("LeftLowerLeg", (0.10, -0.01, 0.45), (0.10, 0.01, 0.08), "LeftUpperLeg"),
        ("LeftFoot", (0.10, 0.01, 0.08), (0.10, -0.09, 0.02), "LeftLowerLeg"),
    ]
    return C.build_armature("wraith_rig", bones)


def pose_idle(arm, t, f):
    # Eerie hovering spectral float
    s = math.sin(2.0 * math.pi * t)
    c = math.cos(2.0 * math.pi * t)
    C.set_loc(arm, "Hips", 0.0, 0.0, 0.08 + 0.05 * s, f)
    C.set_rot(arm, "Spine", -4.0 + 3.0 * s, 0.0, 2.0 * c, f)
    C.set_rot(arm, "Chest", -4.0 + 3.0 * c, 0.0, 0.0, f)
    C.set_rot(arm, "Head", 6.0 - 4.0 * s, 0.0, 3.0 * c, f)
    C.set_rot(arm, "RightUpperArm", -10.0 + 4.0 * s, 0.0, 14.0, f)
    C.set_rot(arm, "RightLowerArm", -22.0 + 4.0 * c, 0.0, 0.0, f)
    C.set_rot(arm, "LeftUpperArm", 6.0 + 4.0 * c, 0.0, -16.0, f)
    C.set_rot(arm, "LeftLowerArm", -14.0 + 4.0 * s, 0.0, 0.0, f)
    # Floating relaxed legs
    C.set_rot(arm, "LeftUpperLeg", 8.0 + 4.0 * s, 0.0, 0.0, f)
    C.set_rot(arm, "LeftLowerLeg", 14.0 + 4.0 * c, 0.0, 0.0, f)
    C.set_rot(arm, "RightUpperLeg", 12.0 - 4.0 * s, 0.0, 0.0, f)
    C.set_rot(arm, "RightLowerLeg", 18.0 - 4.0 * c, 0.0, 0.0, f)


def pose_run(arm, t, f):
    # Gliding forward spectral swoop
    ph = 2.0 * math.pi * t
    s, c = math.sin(ph), math.cos(ph)
    C.set_loc(arm, "Hips", 0.0, 0.0, 0.12 + 0.04 * s, f)
    C.set_rot(arm, "Hips", 22.0, 0.0, 4.0 * c, f)
    C.set_rot(arm, "Spine", 10.0, 0.0, -3.0 * c, f)
    C.set_rot(arm, "Head", -26.0, 0.0, 0.0, f)
    C.set_rot(arm, "RightUpperArm", 18.0 + 6.0 * s, 0.0, 22.0, f)
    C.set_rot(arm, "LeftUpperArm", 24.0 - 6.0 * s, 0.0, -24.0, f)
    C.set_rot(arm, "LeftUpperLeg", 18.0 + 6.0 * s, 0.0, 0.0, f)
    C.set_rot(arm, "LeftLowerLeg", 22.0, 0.0, 0.0, f)
    C.set_rot(arm, "RightUpperLeg", 22.0 - 6.0 * s, 0.0, 0.0, f)
    C.set_rot(arm, "RightLowerLeg", 26.0, 0.0, 0.0, f)


def pose_attack(arm, t, f):
    # Staff-raised arcane cast thrust
    if t < 0.35:
        u = t / 0.35
        C.set_loc(arm, "Hips", 0.0, 0.0, 0.10 + 0.08 * u, f)
        C.set_rot(arm, "Spine", -14.0 * u, 0.0, -10.0 * u, f)
        C.set_rot(arm, "RightUpperArm", -75.0 * u, 0.0, 22.0 * u, f)
        C.set_rot(arm, "RightLowerArm", -25.0 * u, 0.0, 0.0, f)
        C.set_rot(arm, "LeftUpperArm", -45.0 * u, 0.0, -28.0 * u, f)
    elif t < 0.65:
        u = (t - 0.35) / 0.30
        C.set_loc(arm, "Hips", 0.0, -0.08 * u, 0.18 - 0.06 * u, f)
        C.set_rot(arm, "Spine", -14.0 + 34.0 * u, 0.0, -10.0 + 20.0 * u, f)
        C.set_rot(arm, "RightUpperArm", -75.0 + 115.0 * u, 0.0, 22.0 - 14.0 * u, f)
        C.set_rot(arm, "RightLowerArm", -25.0 + 20.0 * u, 0.0, 0.0, f)
        C.set_rot(arm, "LeftUpperArm", -45.0 + 85.0 * u, 0.0, -28.0 + 10.0 * u, f)
    else:
        u = (t - 0.65) / 0.35
        k = 1.0 - u
        C.set_loc(arm, "Hips", 0.0, -0.08 * k, 0.08 + 0.04 * k, f)
        C.set_rot(arm, "Spine", 20.0 * k, 0.0, 10.0 * k, f)
        C.set_rot(arm, "RightUpperArm", 40.0 * k, 0.0, 8.0 * k, f)
        C.set_rot(arm, "RightLowerArm", -5.0 * k, 0.0, 0.0, f)
        C.set_rot(arm, "LeftUpperArm", 40.0 * k, 0.0, -18.0 * k, f)


def main():
    C.clear_scene()
    C.ensure_dirs()
    mats = create_materials()
    meshes = build_meshes(mats)
    arm = build_rig()

    C.bind_meshes_to_armature(
        arm, meshes,
        bone_overrides={
            "wraith_staff": "Weapon_R",
            "wraith_staff_core": "Weapon_R",
            "wraith_helm": "Head",
            "wraith_plume": "Head",
        },
        sharpness=14.0,
    )

    C.bake_nla_clip(arm, "idle", 60, pose_idle)
    C.bake_nla_clip(arm, "run", 24, pose_run)
    C.bake_nla_clip(arm, "attack", 22, pose_attack)

    total_tris, per_obj = C.count_tris(meshes)
    print(f"=== ABYSS WRAITH TRIS: {total_tris} ===")
    for k, v in per_obj.items():
        print(f"  {k}: {v}")

    bpy.ops.wm.save_as_mainfile(filepath=str(BLEND_PATH))
    print("SAVED BLEND", BLEND_PATH)

    C.render_eevee_previews("wraith", height_m=1.92)
    C.export_enemy_glb(arm, meshes, GLB_PATH)


if __name__ == "__main__":
    main()
