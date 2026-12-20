"""Retarget Mixamo .fbx combat animations onto Susanoo (storm_rig),
render a mid-action EEVEE deformation preview, save storm_v015.blend,
and re-export assets/characters/storm/storm.glb with all NLA clips intact.

Usage:
  blender --background art/characters/storm/blender/storm_v014.blend \
      --python art/characters/storm/scripts/retarget_mixamo.py
"""

import bpy
import math
import pathlib

from mathutils import Vector, Matrix

HERE = pathlib.Path(__file__).resolve()
ROOT = HERE.parents[4]

MIXAMO_DIR = ROOT / "art" / "animation" / "mixamo"
GLB_PATH = ROOT / "assets" / "characters" / "storm" / "storm.glb"
PREVIEW_PATH = ROOT / "art" / "characters" / "storm" / "previews" / "mixamo_retarget_check.png"
SAVE_BLEND = ROOT / "art" / "characters" / "storm" / "blender" / "storm_v015.blend"

CLIPS = [
    ("Punch Combo.fbx", "attack_combo"),
    ("Martelo 2.fbx", "attack_kick"),
    ("Standing Death Backward 01.fbx", "death"),
]

# Top-down hierarchy order: target bone -> stripped Mixamo bone name
BONE_ORDER = [
    ("Hips",          "Hips"),
    ("Spine",         "Spine"),
    ("Chest",         "Spine1"),
    ("UpperChest",    "Spine2"),
    ("Neck",          "Neck"),
    ("Head",          "Head"),
    ("LeftShoulder",  "LeftShoulder"),
    ("LeftUpperArm",  "LeftArm"),
    ("LeftLowerArm",  "LeftForeArm"),
    ("LeftHand",      "LeftHand"),
    ("RightShoulder", "RightShoulder"),
    ("RightUpperArm", "RightArm"),
    ("RightLowerArm", "RightForeArm"),
    ("RightHand",     "RightHand"),
    ("LeftUpperLeg",  "LeftUpLeg"),
    ("LeftLowerLeg",  "LeftLeg"),
    ("LeftFoot",      "LeftFoot"),
    ("LeftToes",      "LeftToeBase"),
    ("RightUpperLeg", "RightUpLeg"),
    ("RightLowerLeg", "RightLeg"),
    ("RightFoot",     "RightFoot"),
    ("RightToes",     "RightToeBase"),
]

# Mixamo is T-pose (arms horizontal), while storm_rig is 45-deg A-pose.
ARM_OFFSET_RAD = math.radians(45.0)
LEFT_ARM_BONES = {"LeftUpperArm", "LeftLowerArm", "LeftHand"}
RIGHT_ARM_BONES = {"RightUpperArm", "RightLowerArm", "RightHand"}


def reset_pose(rig):
    for pb in rig.pose.bones:
        pb.location = (0.0, 0.0, 0.0)
        pb.rotation_mode = "XYZ"
        pb.rotation_euler = (0.0, 0.0, 0.0)
        pb.scale = (1.0, 1.0, 1.0)


def strip_mixamo_prefix(arm_obj):
    for b in arm_obj.data.bones:
        if ":" in b.name:
            b.name = b.name.split(":", 1)[1]


def cleanup_imported(before_objs, before_actions, before_arms, before_meshes):
    for o in list(bpy.data.objects):
        if o not in before_objs:
            bpy.data.objects.remove(o, do_unlink=True)
    for a in list(bpy.data.actions):
        if a not in before_actions and a.users == 0:
            bpy.data.actions.remove(a)
    for arm in list(bpy.data.armatures):
        if arm not in before_arms and arm.users == 0:
            bpy.data.armatures.remove(arm)
    for m in list(bpy.data.meshes):
        if m not in before_meshes and m.users == 0:
            bpy.data.meshes.remove(m)


def retarget_fbx(tgt_rig, fbx_path, clip_name, target_fps=30):
    scene = bpy.context.scene
    before_objs = set(bpy.data.objects)
    before_actions = set(bpy.data.actions)
    before_arms = set(bpy.data.armatures)
    before_meshes = set(bpy.data.meshes)

    bpy.ops.import_scene.fbx(filepath=str(fbx_path))
    imported_fps = scene.render.fps
    new_objs = [o for o in bpy.data.objects if o not in before_objs]
    src_arms = [o for o in new_objs if o.type == "ARMATURE"]
    if not src_arms:
        raise RuntimeError(f"No armature found in {fbx_path}")
    src_arm = src_arms[0]
    strip_mixamo_prefix(src_arm)

    src_act = src_arm.animation_data.action if src_arm.animation_data else None
    if src_act is None:
        raise RuntimeError(f"No action found in {fbx_path}")
    f_start = int(round(src_act.frame_range[0]))
    f_end = int(round(src_act.frame_range[1]))
    step = max(1, int(round(imported_fps / float(target_fps))))

    src_mw3 = src_arm.matrix_world.to_3x3().normalized()
    tgt_mw3 = tgt_rig.matrix_world.to_3x3().normalized()

    r_left = Matrix.Rotation(ARM_OFFSET_RAD, 3, "Y")
    r_right = Matrix.Rotation(-ARM_OFFSET_RAD, 3, "Y")
    r_ident = Matrix.Identity(3)

    src_rest_inv = {}
    tgt_rest = {}
    tgt_rest_inv = {}
    for t_name, s_name in BONE_ORDER:
        tb = tgt_rig.data.bones.get(t_name)
        sb = src_arm.data.bones.get(s_name)
        if tb is None or sb is None:
            continue
        m_t = (tgt_mw3 @ tb.matrix_local.to_3x3()).normalized()
        m_s = (src_mw3 @ sb.matrix_local.to_3x3()).normalized()
        if t_name in LEFT_ARM_BONES:
            m_s_ref = r_left @ m_s
        elif t_name in RIGHT_ARM_BONES:
            m_s_ref = r_right @ m_s
        else:
            m_s_ref = r_ident @ m_s
        tgt_rest[t_name] = m_t
        tgt_rest_inv[t_name] = m_t.inverted()
        src_rest_inv[t_name] = m_s_ref.inverted()

    # Hips height scaling; zero horizontal X/Y drift so attacks stay In Place
    src_hips_rest_z = (src_arm.matrix_world @ src_arm.data.bones["Hips"].head_local).z
    tgt_hips_rest_z = (tgt_rig.matrix_world @ tgt_rig.data.bones["Hips"].head_local).z
    hip_scale = tgt_hips_rest_z / max(src_hips_rest_z, 0.01)

    if tgt_rig.animation_data is None:
        tgt_rig.animation_data_create()
    for tr in list(tgt_rig.animation_data.nla_tracks):
        if tr.name == clip_name:
            tgt_rig.animation_data.nla_tracks.remove(tr)
    old_act = bpy.data.actions.get(clip_name)
    if old_act:
        bpy.data.actions.remove(old_act)

    prev_mutes = [(tr, tr.mute) for tr in tgt_rig.animation_data.nla_tracks]
    for tr, _ in prev_mutes:
        tr.mute = True

    act = bpy.data.actions.new(name=clip_name)
    tgt_rig.animation_data.action = act
    reset_pose(tgt_rig)

    parent_map = {}
    for t_name, _ in BONE_ORDER:
        tb = tgt_rig.data.bones.get(t_name)
        if tb and tb.parent:
            parent_map[t_name] = tb.parent.name
            if tb.parent.name not in tgt_rest:
                tgt_rest[tb.parent.name] = (tgt_mw3 @ tb.parent.matrix_local.to_3x3()).normalized()

    prev_eulers = {}
    src_frames = list(range(f_start, f_end + 1, step))
    if src_frames[-1] != f_end:
        src_frames.append(f_end)

    for idx, src_f in enumerate(src_frames):
        dst_f = idx + 1
        scene.frame_set(src_f)
        bpy.context.view_layer.update()

        world_rots = {}
        if "Root" in tgt_rest:
            world_rots["Root"] = tgt_rest["Root"]

        for t_name, s_name in BONE_ORDER:
            if t_name not in src_rest_inv:
                continue
            spb = src_arm.pose.bones[s_name]
            tpb = tgt_rig.pose.bones[t_name]

            m_s_pose = (src_mw3 @ spb.matrix.to_3x3()).normalized()
            m_t_world = m_s_pose @ src_rest_inv[t_name] @ tgt_rest[t_name]
            world_rots[t_name] = m_t_world

            p_name = parent_map.get(t_name)
            if p_name and p_name in world_rots:
                r_basis = tgt_rest_inv[t_name] @ tgt_rest[p_name] @ world_rots[p_name].inverted() @ m_t_world
            else:
                r_basis = tgt_rest_inv[t_name] @ m_t_world

            eul = r_basis.to_euler("XYZ")
            if t_name in prev_eulers:
                eul.make_compatible(prev_eulers[t_name])
            prev_eulers[t_name] = eul.copy()

            tpb.rotation_mode = "XYZ"
            tpb.rotation_euler = eul
            tpb.keyframe_insert(data_path="rotation_euler", frame=dst_f)

            if t_name == "Hips":
                src_z = (src_arm.matrix_world @ spb.matrix).translation.z
                dz = (src_z - src_hips_rest_z) * hip_scale
                local_loc = tgt_rest_inv["Hips"] @ Vector((0.0, 0.0, dz))
                tpb.location = local_loc
                tpb.keyframe_insert(data_path="location", frame=dst_f)

    for tr, was_muted in prev_mutes:
        tr.mute = was_muted

    track = tgt_rig.animation_data.nla_tracks.new()
    track.name = clip_name
    strip = track.strips.new(clip_name, 1, act)
    strip.name = clip_name
    strip.action_frame_start = 1
    strip.action_frame_end = len(src_frames)
    tgt_rig.animation_data.action = None

    scene.render.fps = target_fps
    cleanup_imported(before_objs, before_actions, before_arms, before_meshes)
    reset_pose(tgt_rig)

    print(
        f"RETARGETED {clip_name:16s} from {fbx_path.name:32s} "
        f"({f_start}..{f_end}@{imported_fps}fps -> 1..{len(src_frames)}@{target_fps}fps, "
        f"{(len(src_frames)-1)/target_fps:.2f}s)"
    )
    return act, len(src_frames)


def aim(obj, loc, target):
    obj.location = Vector(loc)
    d = Vector(target) - Vector(loc)
    obj.rotation_mode = "QUATERNION"
    obj.rotation_quaternion = d.to_track_quat("-Z", "Y")


def render_preview(rig, clip_name, n_frames):
    scene = bpy.context.scene
    prev_mutes = [(tr, tr.mute) for tr in rig.animation_data.nla_tracks]
    for tr, _ in prev_mutes:
        tr.mute = True
    rig.animation_data.action = bpy.data.actions[clip_name]

    mid_frame = max(1, int(round(n_frames * 0.48)))
    scene.frame_set(mid_frame)
    bpy.context.view_layer.update()

    for o in bpy.data.objects:
        if any(c.name == "REF" for c in o.users_collection):
            o.hide_render = True
    ref = bpy.data.collections.get("REF")
    if ref:
        ref.hide_render = True

    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 1000
    scene.render.resolution_y = 1100
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "Standard"

    if scene.world is None:
        scene.world = bpy.data.worlds.new("RetargetWorld")
    bg = scene.world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.09, 0.10, 0.13, 1.0)
        bg.inputs["Strength"].default_value = 0.7

    lights = [
        ("RT_Key", "AREA", (-2.6, -3.2, 3.0), (0, 0, 1.1), 240.0, (1.0, 0.97, 0.94)),
        ("RT_Fill", "AREA", (2.8, -2.5, 1.8), (0, 0, 1.0), 110.0, (0.78, 0.88, 1.0)),
        ("RT_Rim", "AREA", (0.5, 3.4, 2.5), (0, 0, 1.2), 180.0, (0.72, 0.94, 1.0)),
    ]
    for name, ltype, loc, tgt, energy, col in lights:
        ld = bpy.data.lights.new(name, type=ltype)
        ld.energy = energy
        ld.color = col
        ld.size = 2.2
        lo = bpy.data.objects.new(name, ld)
        scene.collection.objects.link(lo)
        aim(lo, loc, tgt)

    cd = bpy.data.cameras.new("RT_CAM")
    cam = bpy.data.objects.new("RT_CAM", cd)
    scene.collection.objects.link(cam)
    scene.camera = cam
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 2.55
    D = 8.0
    aim(cam, (-D * 0.62, -D * 0.78, 1.02), (0.0, 0.0, 1.02))

    PREVIEW_PATH.parent.mkdir(parents=True, exist_ok=True)
    scene.render.filepath = str(PREVIEW_PATH)
    bpy.ops.render.render(write_still=True)
    print(f"RENDERED PREVIEW {PREVIEW_PATH} (clip={clip_name}, frame={mid_frame}/{n_frames})")

    rig.animation_data.action = None
    for tr, was_muted in prev_mutes:
        tr.mute = was_muted
    reset_pose(rig)
    scene.frame_set(1)
    bpy.context.view_layer.update()


def export_glb(rig):
    GLB_PATH.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    exported = 0
    for o in bpy.data.objects:
        if o.type == "MESH" and not any(c.name == "REF" for c in o.users_collection):
            o.select_set(True)
            exported += 1
    bpy.context.view_layer.objects.active = rig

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
    size_mb = GLB_PATH.stat().st_size / (1024 * 1024)
    tracks = [tr.name for tr in rig.animation_data.nla_tracks]
    print(f"EXPORTED {GLB_PATH} ({size_mb:.2f} MB, {exported} meshes, {len(tracks)} NLA clips: {tracks})")


def main():
    rig = bpy.data.objects["storm_rig"]
    bpy.context.scene.render.fps = 30

    baked = {}
    for fbx_name, clip_name in CLIPS:
        _, n_frames = retarget_fbx(rig, MIXAMO_DIR / fbx_name, clip_name, target_fps=30)
        baked[clip_name] = n_frames

    # Save storm_v015.blend cleanly in rest pose before adding temporary studio lights/cam
    reset_pose(rig)
    bpy.context.scene.frame_set(1)
    bpy.context.view_layer.update()
    bpy.ops.wm.save_as_mainfile(filepath=str(SAVE_BLEND))
    print(f"SAVED {SAVE_BLEND}")

    # Export GLB with all preserved + retargeted NLA tracks
    export_glb(rig)

    # Render mid-action EEVEE deformation preview
    render_preview(rig, "attack_kick", baked["attack_kick"])


if __name__ == "__main__":
    main()
