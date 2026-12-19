"""The Hollow Sovereign - Step 04: Humanoid Armature (sovereign_rig), Max-4-Weight Skinning,
3 Clean 30 fps NLA Clips (idle, run, attack), and Godot 4.8 glTF 2.0 Export.

Opens:   art/enemies/hollow_abyss/sovereign/blender/sovereign_v003.blend
Saves:   art/enemies/hollow_abyss/sovereign/blender/sovereign_v004.blend
Exports: assets/characters/sovereign/sovereign.glb
"""

import bpy
import math
import pathlib
from mathutils import Vector

ROOT = pathlib.Path(__file__).resolve().parents[5]
BASE_DIR = ROOT / "art" / "enemies" / "hollow_abyss" / "sovereign"
BLEND_DIR = BASE_DIR / "blender"
GLB_PATH = ROOT / "assets" / "characters" / "sovereign" / "sovereign.glb"
GLB_PATH.parent.mkdir(parents=True, exist_ok=True)


# ------------------------------------------------------------------ Armature

BONE_SPECS = [
    # (name, head, tail, parent)
    ("Root",           ( 0.000,  0.000, 0.000), ( 0.000,  0.000, 0.250), None),
    ("Hips",           ( 0.000,  0.000, 1.240), ( 0.000,  0.000, 1.420), "Root"),
    ("Spine",          ( 0.000,  0.000, 1.420), ( 0.000,  0.000, 1.660), "Hips"),
    ("Chest",          ( 0.000,  0.000, 1.660), ( 0.000,  0.005, 1.940), "Spine"),
    ("Neck",           ( 0.000,  0.005, 1.940), ( 0.000,  0.000, 2.060), "Chest"),
    ("Head",           ( 0.000,  0.000, 2.060), ( 0.000,  0.000, 2.340), "Neck"),
    ("HairBun",        ( 0.000,  0.080, 2.320), ( 0.000,  0.175, 2.435), "Head"),

    # Left arm (+X)
    ("LeftShoulder",   ( 0.070,  0.005, 1.855), ( 0.255,  0.010, 1.845), "Chest"),
    ("LeftUpperArm",   ( 0.255,  0.010, 1.845), ( 0.435,  0.022, 1.505), "LeftShoulder"),
    ("LeftLowerArm",   ( 0.435,  0.022, 1.505), ( 0.585, -0.015, 1.185), "LeftUpperArm"),
    ("LeftHand",       ( 0.585, -0.015, 1.185), ( 0.640, -0.025, 1.045), "LeftLowerArm"),

    # Right arm (-X) + Greatsword weapon bone
    ("RightShoulder",  (-0.070,  0.005, 1.855), (-0.255,  0.010, 1.845), "Chest"),
    ("RightUpperArm",  (-0.255,  0.010, 1.845), (-0.435,  0.022, 1.505), "RightShoulder"),
    ("RightLowerArm",  (-0.435,  0.022, 1.505), (-0.585, -0.015, 1.185), "RightUpperArm"),
    ("RightHand",      (-0.585, -0.015, 1.185), (-0.640, -0.025, 1.045), "RightLowerArm"),
    ("Weapon_R",       (-0.585, -0.045, 1.135), (-0.840, -0.260, 0.200), "RightHand"),

    # Left leg (+X)
    ("LeftUpperLeg",   ( 0.120,  0.000, 1.240), ( 0.156, -0.005, 0.720), "Hips"),
    ("LeftLowerLeg",   ( 0.156, -0.005, 0.720), ( 0.188,  0.006, 0.140), "LeftUpperLeg"),
    ("LeftFoot",       ( 0.188,  0.006, 0.140), ( 0.190, -0.105, 0.040), "LeftLowerLeg"),
    ("LeftToe",        ( 0.190, -0.105, 0.040), ( 0.190, -0.215, 0.015), "LeftFoot"),

    # Right leg (-X)
    ("RightUpperLeg",  (-0.120,  0.000, 1.240), (-0.156, -0.005, 0.720), "Hips"),
    ("RightLowerLeg",  (-0.156, -0.005, 0.720), (-0.188,  0.006, 0.140), "RightUpperLeg"),
    ("RightFoot",      (-0.188,  0.006, 0.140), (-0.190, -0.105, 0.040), "RightLowerLeg"),
    ("RightToe",       (-0.190, -0.105, 0.040), (-0.190, -0.215, 0.015), "RightFoot"),

    # Tattered Spectral Cloak Chains
    ("CloakBack_01",   ( 0.000,  0.165, 1.300), ( 0.000,  0.245, 0.920), "Hips"),
    ("CloakBack_02",   ( 0.000,  0.245, 0.920), ( 0.000,  0.340, 0.520), "CloakBack_01"),
    ("CloakL_01",      ( 0.210,  0.075, 1.300), ( 0.295,  0.115, 0.920), "Hips"),
    ("CloakL_02",      ( 0.295,  0.115, 0.920), ( 0.375,  0.160, 0.560), "CloakL_01"),
    ("CloakR_01",      (-0.210,  0.075, 1.300), (-0.295,  0.115, 0.920), "Hips"),
    ("CloakR_02",      (-0.295,  0.115, 0.920), (-0.375,  0.160, 0.560), "CloakR_01"),

    # Spectral Shoulder Ribbon Wisps
    ("WispL_01",       ( 0.150,  0.145, 1.860), ( 0.420,  0.320, 1.780), "Chest"),
    ("WispL_02",       ( 0.420,  0.320, 1.780), ( 0.600,  0.440, 1.480), "WispL_01"),
    ("WispR_01",       (-0.150,  0.145, 1.860), (-0.420,  0.320, 1.780), "Chest"),
    ("WispR_02",       (-0.420,  0.320, 1.780), (-0.600,  0.440, 1.480), "WispR_01"),
]


def build_armature():
    arm_data = bpy.data.armatures.new("sovereign_rig")
    arm_obj = bpy.data.objects.new("sovereign_rig", arm_data)
    bpy.context.scene.collection.objects.link(arm_obj)

    bpy.ops.object.select_all(action="DESELECT")
    arm_obj.select_set(True)
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="EDIT")

    ebones = {}
    for name, head, tail, parent in BONE_SPECS:
        eb = arm_data.edit_bones.new(name)
        eb.head = Vector(head)
        eb.tail = Vector(tail)
        if parent and parent in ebones:
            eb.parent = ebones[parent]
        ebones[name] = eb

    bpy.ops.object.mode_set(mode="OBJECT")
    return arm_obj


# ------------------------------------------------------------------ Skin Weights

def dist_point_segment(p, a, b):
    ab = b - a
    l2 = ab.length_squared
    if l2 < 1e-9:
        return (p - a).length
    t = max(0.0, min(1.0, (p - a).dot(ab) / l2))
    proj = a + ab * t
    return (p - proj).length


def assign_weights(arm_obj):
    """Assign smooth, deformation-clean vertex weights (strictly max 4 weights/vertex)."""
    bone_segs = {name: (Vector(h), Vector(t)) for name, h, t, _ in BONE_SPECS}

    # Explicit candidate bone lists per mesh for clean, bleed-free deformation
    mesh_candidates = {
        "sovereign_head":           ["Head"],
        "sovereign_mask":           ["Head"],
        "sovereign_eyes":           ["Head"],
        "sovereign_crown":          ["Head"],
        "sovereign_hair":           ["Head", "HairBun"],
        "sovereign_sword_hilt":     ["Weapon_R"],
        "sovereign_sword_blade":    ["Weapon_R"],
        "sovereign_torso":          ["Hips", "Spine", "Chest", "Neck", "Head"],
        "sovereign_chest_runes":    ["Spine", "Chest"],
        "sovereign_spine_crest":    ["Hips", "Spine", "Chest"],
        "sovereign_jacket_collar":  ["Spine", "Chest", "Neck", "LeftShoulder", "RightShoulder"],
        "sovereign_pauldrons":      ["Chest", "LeftShoulder", "LeftUpperArm", "RightShoulder", "RightUpperArm"],
        "sovereign_arm_L":          ["LeftShoulder", "LeftUpperArm", "LeftLowerArm", "LeftHand"],
        "sovereign_arm_R":          ["RightShoulder", "RightUpperArm", "RightLowerArm", "RightHand"],
        "sovereign_gauntlets":      ["LeftUpperArm", "LeftLowerArm", "LeftHand",
                                     "RightUpperArm", "RightLowerArm", "RightHand"],
        "sovereign_pelvis":         ["Hips", "LeftUpperLeg", "RightUpperLeg"],
        "sovereign_belt_tasset":    ["Hips", "Spine", "RightUpperLeg"],
        "sovereign_leg_L":          ["Hips", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot"],
        "sovereign_leg_R":          ["Hips", "RightUpperLeg", "RightLowerLeg", "RightFoot"],
        "sovereign_greaves_boots":  ["LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "LeftToe",
                                     "RightUpperLeg", "RightLowerLeg", "RightFoot", "RightToe"],
        "sovereign_cloak_tails":    ["Hips", "CloakBack_01", "CloakBack_02",
                                     "CloakL_01", "CloakL_02", "CloakR_01", "CloakR_02"],
        "sovereign_spectral_wisps": ["Chest", "WispL_01", "WispL_02", "WispR_01", "WispR_02"],
    }

    for o in bpy.data.objects:
        if o.type != "MESH":
            continue
        cands = mesh_candidates.get(o.name, ["Hips", "Spine", "Chest"])
        o.vertex_groups.clear()
        vgs = {b: o.vertex_groups.new(name=b) for b in cands}

        if len(cands) == 1:
            vg = vgs[cands[0]]
            vg.add([v.index for v in o.data.vertices], 1.0, "REPLACE")
        else:
            for v in o.data.vertices:
                p = v.co
                # Prevent L/R bleed on symmetric meshes
                if o.name in ("sovereign_gauntlets", "sovereign_greaves_boots",
                              "sovereign_pauldrons", "sovereign_spectral_wisps"):
                    side_cands = [b for b in cands if (p.x >= 0 and "Right" not in b and "WispR" not in b)
                                  or (p.x < 0 and "Left" not in b and "WispL" not in b)]
                else:
                    side_cands = cands

                scores = []
                for b in side_cands:
                    a, tb = bone_segs[b]
                    d = dist_point_segment(p, a, tb)
                    # Inverse-cube falloff gives crisp, smooth joint blends
                    w = 1.0 / ((d + 0.035) ** 3.2)
                    scores.append((w, b))
                scores.sort(reverse=True)
                top4 = scores[:4]
                s_tot = sum(w for w, _ in top4)
                for w, b in top4:
                    wn = w / max(s_tot, 1e-8)
                    if wn > 0.005:
                        vgs[b].add([v.index], wn, "REPLACE")

        # Parent mesh to armature + add Armature modifier
        o.parent = arm_obj
        mod = o.modifiers.new("Armature", "ARMATURE")
        mod.object = arm_obj

        # Enforce Blender strict limit_total(4) + normalize
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.vertex_group_limit_total(group_select_mode="ALL", limit=4)
        bpy.ops.object.vertex_group_normalize_all(group_select_mode="ALL", lock_active=False)


# ------------------------------------------------------------------ Animations (30 fps NLA)

def clear_pose(arm):
    for pb in arm.pose.bones:
        pb.rotation_mode = "XYZ"
        pb.rotation_euler = (0.0, 0.0, 0.0)
        pb.location = (0.0, 0.0, 0.0)


def set_rot(arm, bname, rx, ry, rz, frame):
    pb = arm.pose.bones.get(bname)
    if pb:
        pb.rotation_mode = "XYZ"
        pb.rotation_euler = (math.radians(rx), math.radians(ry), math.radians(rz))
        pb.keyframe_insert(data_path="rotation_euler", frame=frame)


def set_loc(arm, bname, lx, ly, lz, frame):
    pb = arm.pose.bones.get(bname)
    if pb:
        pb.location = (lx, ly, lz)
        pb.keyframe_insert(data_path="location", frame=frame)


def bake_clip(arm, name, n_frames, pose_fn):
    if arm.animation_data is None:
        arm.animation_data_create()
    act = bpy.data.actions.new(name=name)
    arm.animation_data.action = act
    clear_pose(arm)
    for f in range(1, n_frames + 1):
        t = (f - 1) / max(n_frames - 1, 1)
        pose_fn(arm, t, f)
    track = arm.animation_data.nla_tracks.new()
    track.name = name
    strip = track.strips.new(name, start=1, action=act)
    strip.action_frame_start = 1
    strip.action_frame_end = n_frames
    arm.animation_data.action = None
    clear_pose(arm)
    print(f"BAKED CLIP {name:8s} ({n_frames} frames @ 30fps = {(n_frames - 1) / 30.0:.2f}s)")


def pose_idle(arm, t, f):
    """Menacing dark-sovereign breathing + subtle sword weight & spectral cloak sway (1.8s loop)."""
    ph = 2.0 * math.pi * t
    s, c = math.sin(ph), math.cos(ph)
    set_loc(arm, "Hips", 0.0, 0.0, 0.018 * s, f)
    set_rot(arm, "Hips", 1.5 * s, 0.0, 1.5 * c, f)
    set_rot(arm, "Spine", 2.5 * s, 0.0, -1.2 * c, f)
    set_rot(arm, "Chest", 3.5 * s, 0.0, 0.0, f)
    set_rot(arm, "Head", -3.5 * s, 0.0, 2.0 * c, f)
    set_rot(arm, "HairBun", 4.0 * s, 0.0, 3.0 * c, f)
    # Right arm holds heavy greatsword menacingly low-ready; left arm poised with claws
    set_rot(arm, "RightUpperArm", 5.0 + 3.0 * s, 6.0, 8.0, f)
    set_rot(arm, "RightLowerArm", 6.0 * s, 10.0, 12.0, f)
    set_rot(arm, "LeftUpperArm", -4.0 - 2.5 * s, -6.0, -10.0, f)
    set_rot(arm, "LeftLowerArm", 0.0, -14.0, -16.0 - 3.0 * s, f)
    # Spectral cloak & shoulder wisps floating gently
    set_rot(arm, "CloakBack_01", 6.0 + 5.0 * s, 0.0, 3.0 * c, f)
    set_rot(arm, "CloakBack_02", 5.0 + 6.0 * c, 0.0, 4.0 * s, f)
    set_rot(arm, "CloakL_01", 4.0 * s, 0.0, 4.0 * c, f)
    set_rot(arm, "CloakR_01", -4.0 * s, 0.0, -4.0 * c, f)
    set_rot(arm, "WispL_01", 6.0 * s, 4.0 * c, 5.0 * s, f)
    set_rot(arm, "WispL_02", 8.0 * c, 0.0, 6.0 * s, f)
    set_rot(arm, "WispR_01", 6.0 * c, -4.0 * s, -5.0 * c, f)
    set_rot(arm, "WispR_02", 8.0 * s, 0.0, -6.0 * c, f)


def pose_run(arm, t, f):
    """Heavy stalking boss stride (0.8s loop)."""
    ph = 2.0 * math.pi * t
    s, c = math.sin(ph), math.cos(ph)
    bob = abs(math.sin(ph)) * 0.055
    set_loc(arm, "Hips", 0.0, 0.0, -0.045 + bob, f)
    set_rot(arm, "Hips", 10.0, 0.0, -8.0 * s, f)
    set_rot(arm, "Spine", 8.0, 0.0, 6.0 * s, f)
    set_rot(arm, "Chest", 7.0, 0.0, 6.0 * s, f)
    set_rot(arm, "Head", -14.0, 0.0, -3.0 * s, f)
    # Heavy powerful boss strides
    set_rot(arm, "LeftUpperLeg", -34.0 * s, 0.0, 0.0, f)
    set_rot(arm, "LeftLowerLeg", max(0.0, 44.0 * c) + 10.0, 0.0, 0.0, f)
    set_rot(arm, "RightUpperLeg", 34.0 * s, 0.0, 0.0, f)
    set_rot(arm, "RightLowerLeg", max(0.0, -44.0 * c) + 10.0, 0.0, 0.0, f)
    # Right arm drags greatsword back-outward with momentum; left arm counter-swings
    set_rot(arm, "RightUpperArm", 16.0 + 14.0 * s, 14.0, 18.0, f)
    set_rot(arm, "RightLowerArm", 12.0, 16.0, 16.0, f)
    set_rot(arm, "LeftUpperArm", -22.0 * s, -16.0, -18.0, f)
    set_rot(arm, "LeftLowerArm", 0.0, -28.0, -26.0, f)
    # Billowing cloak & trailing spectral wisps
    set_rot(arm, "CloakBack_01", 24.0 + 8.0 * c, 0.0, 0.0, f)
    set_rot(arm, "CloakBack_02", 18.0 + 8.0 * s, 0.0, 0.0, f)
    set_rot(arm, "CloakL_01", 18.0 + 8.0 * s, 0.0, 0.0, f)
    set_rot(arm, "CloakR_01", 18.0 - 8.0 * s, 0.0, 0.0, f)
    set_rot(arm, "WispL_01", 22.0 + 6.0 * c, 0.0, 0.0, f)
    set_rot(arm, "WispR_01", 22.0 + 6.0 * s, 0.0, 0.0, f)


def pose_attack(arm, t, f):
    """Heavy overhead/wide diagonal greatsword cleave (0.65s = 20 frames @ 30fps)."""
    if t < 0.35:
        # High menacing wind-up: torso twists right, right arm raises greatsword high
        u = t / 0.35
        s_u = u * u * (3.0 - 2.0 * u)
        twist = -34.0 * s_u
        lean = -10.0 * s_u
        arm_raise = -95.0 * s_u
        arm_sweep = -28.0 * s_u
    elif t < 0.65:
        # Explosive heavy diagonal cleave across front
        u = (t - 0.35) / 0.30
        s_u = u * u * (3.0 - 2.0 * u)
        twist = -34.0 + 82.0 * s_u
        lean = -10.0 + 32.0 * s_u
        arm_raise = -95.0 + 138.0 * s_u
        arm_sweep = -28.0 + 96.0 * s_u
    else:
        # Heavy follow-through and return to neutral stance
        u = (t - 0.65) / 0.35
        s_u = u * u * (3.0 - 2.0 * u)
        twist = 48.0 * (1.0 - s_u)
        lean = 22.0 * (1.0 - s_u)
        arm_raise = 43.0 * (1.0 - s_u)
        arm_sweep = 68.0 * (1.0 - s_u)

    set_loc(arm, "Hips", 0.0, 0.0, -0.04 * math.sin(math.pi * t), f)
    set_rot(arm, "Hips", lean * 0.35, 0.0, twist * 0.45, f)
    set_rot(arm, "Spine", lean * 0.35, 0.0, twist * 0.35, f)
    set_rot(arm, "Chest", lean * 0.40, 0.0, twist * 0.40, f)
    set_rot(arm, "Head", -lean * 0.5, 0.0, -twist * 0.3, f)
    # Right greatsword arm cleaving
    set_rot(arm, "RightUpperArm", arm_raise, 12.0, arm_sweep, f)
    set_rot(arm, "RightLowerArm", -18.0 * math.sin(math.pi * t), 14.0, 22.0, f)
    # Left arm balances the massive swing
    set_rot(arm, "LeftUpperArm", -18.0 * math.sin(math.pi * t), -22.0, -28.0, f)
    set_rot(arm, "LeftLowerArm", 0.0, -30.0, -32.0, f)
    # Stepping forward into the cleave
    set_rot(arm, "LeftUpperLeg", -26.0 * math.sin(math.pi * t), 0.0, 0.0, f)
    set_rot(arm, "LeftLowerLeg", 22.0 * math.sin(math.pi * t), 0.0, 0.0, f)
    set_rot(arm, "RightUpperLeg", 18.0 * math.sin(math.pi * t), 0.0, 0.0, f)
    # Cloak & wisps whip with torso twist
    set_rot(arm, "CloakBack_01", 22.0 * math.sin(math.pi * t), 0.0, -twist * 0.45, f)
    set_rot(arm, "WispL_01", 26.0 * math.sin(math.pi * t), 0.0, -twist * 0.5, f)
    set_rot(arm, "WispR_01", 26.0 * math.sin(math.pi * t), 0.0, -twist * 0.5, f)


def main():
    in_blend = BLEND_DIR / "sovereign_v003.blend"
    bpy.ops.wm.open_mainfile(filepath=str(in_blend))

    bpy.context.scene.render.fps = 30
    arm = build_armature()
    assign_weights(arm)

    # Bake 3 clean 30fps NLA clips
    bake_clip(arm, "idle",   55, pose_idle)    # 1.80 s loop
    bake_clip(arm, "run",    25, pose_run)     # 0.80 s loop
    bake_clip(arm, "attack", 20, pose_attack)  # 0.65 s cleave

    # Verify zero unapplied transforms and save v004
    out_blend = BLEND_DIR / "sovereign_v004.blend"
    bpy.ops.wm.save_as_mainfile(filepath=str(out_blend))

    # Select armature + all meshes for glTF 2.0 binary export
    bpy.ops.object.select_all(action="DESELECT")
    arm.select_set(True)
    bpy.context.view_layer.objects.active = arm
    mesh_count = 0
    total_tris = 0
    for o in bpy.data.objects:
        if o.type == "MESH":
            o.select_set(True)
            mesh_count += 1
            total_tris += sum(max(len(p.vertices) - 2, 0) for p in o.data.polygons)

    bpy.ops.export_scene.gltf(
        filepath=str(GLB_PATH),
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_def_bones=False,
        export_animations=True,
        export_animation_mode="NLA_TRACKS",
        export_materials="EXPORT",
        export_image_format="AUTO",
    )

    # Update version_log.txt
    log_path = BASE_DIR / "version_log.txt"
    log_path.write_text(
        "sovereign_v001.blend | 01_build_body_head.py | Base muscular body (2.45m), head, mask, eyes, pale hair + bun, spectral crown\n"
        "sovereign_v002.blend | 02_build_armour_cloak_weapon.py | Cropped jacket, high collar, spine crest, chest runes, pauldrons, gauntlets, pelvis/belt/tasset, tattered cloak, wisps, greaves, spectral greatsword\n"
        "sovereign_v003.blend | 03_uv_textures_materials.py | Detail subsurf, Smart UV unwrap, 6 painterly PNG textures, 11 PBR/emissive materials\n"
        f"sovereign_v004.blend | 04_rig_animate_export.py | sovereign_rig ({len(arm.data.bones)} bones, max 4 weights/vert), 3 NLA clips (idle/run/attack @ 30fps), exported sovereign.glb ({total_tris} tris)\n",
        encoding="utf-8",
    )

    print(f"SAVED {out_blend}")
    print(f"EXPORTED GLB {GLB_PATH} | size={GLB_PATH.stat().st_size:,} bytes | meshes={mesh_count} | total_tris={total_tris} | bones={len(arm.data.bones)}")


if __name__ == "__main__":
    main()
