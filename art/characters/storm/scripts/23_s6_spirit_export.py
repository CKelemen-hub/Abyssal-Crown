"""Spirit Companion (Seren) Stage 6, step 23: bake starter idle NLA clip at 30 fps
onto spirit_rig, save spirit_v011.blend, and export Godot 4.8 glTF 2.0 binary
to assets/characters/storm/spirit.glb.

Run on spirit_v010.blend:
  blender --background art/characters/storm/blender/spirit_v010.blend \
      --python art/characters/storm/scripts/23_s6_spirit_export.py
"""

import bpy
import math
import sys
import pathlib

HERE = pathlib.Path(__file__).resolve()
ROOT = HERE.parents[4]
sys.path.insert(0, str(ROOT / "art" / "scripts"))
sys.path.insert(0, str(HERE.parent))
import spirit_io as sio  # noqa: E402

GLB_PATH = ROOT / "assets" / "characters" / "storm" / "spirit.glb"
GLB_PATH.parent.mkdir(parents=True, exist_ok=True)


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


def pose_idle(arm, t, f):
    ph = 2.0 * math.pi * t
    s, c = math.sin(ph), math.cos(ph)
    # Serene floating bob
    set_loc(arm, "Hips", 0.0, 0.0, 0.055 * s, f)
    set_rot(arm, "Hips", -4.0 + 3.0 * c, 0.0, 3.0 * s, f)
    set_rot(arm, "Spine", 3.0 * s, 0.0, -2.0 * s, f)
    set_rot(arm, "Chest", 4.0 * s, 0.0, -2.0 * c, f)
    set_rot(arm, "Head", -3.0 * s, 4.0 * c, -2.0 * s, f)
    # Graceful floating arms
    set_rot(arm, "LeftUpperArm", -14.0 + 5.0 * c, 0.0, -10.0 + 4.0 * s, f)
    set_rot(arm, "LeftLowerArm", -10.0, 0.0, 18.0 + 4.0 * c, f)
    set_rot(arm, "RightUpperArm", -14.0 + 5.0 * s, 0.0, 10.0 - 4.0 * c, f)
    set_rot(arm, "RightLowerArm", -10.0, 0.0, -18.0 - 4.0 * s, f)
    # Sweeping ponytail sway
    set_rot(arm, "Ponytail_01", 8.0 + 6.0 * s, 0.0, 8.0 + 5.0 * c, f)
    set_rot(arm, "Ponytail_02", 8.0 + 7.0 * c, 0.0, 6.0 * s, f)
    set_rot(arm, "Ponytail_03", 6.0 * s, 0.0, 6.0 * c, f)
    # Ethereal S-curve spirit tail wave
    set_rot(arm, "Tail_01", 8.0 + 8.0 * s, 0.0, 6.0 * c, f)
    set_rot(arm, "Tail_02", 8.0 * c, 0.0, -8.0 * s, f)
    set_rot(arm, "Tail_03", -8.0 * s, 0.0, 10.0 * c, f)
    set_rot(arm, "Tail_04", -8.0 * c, 0.0, -10.0 * s, f)
    # 6 wind ribbons billowing smoothly
    for pref, sgn in (("RibbonOR", -1), ("RibbonOL", 1), ("RibbonFR", -1),
                      ("RibbonFL", 1), ("RibbonBR", -1), ("RibbonBL", 1)):
        set_rot(arm, pref + "_01", 10.0 * s, 0.0, sgn * (8.0 + 8.0 * c), f)
        set_rot(arm, pref + "_02", 12.0 * c, 0.0, sgn * (10.0 * s), f)


def main():
    bpy.context.scene.render.fps = 30
    arm = bpy.data.objects["spirit_rig"]
    if arm.animation_data:
        arm.animation_data_clear()
    arm.animation_data_create()

    n_frames = 60
    act = bpy.data.actions.new(name="idle")
    arm.animation_data.action = act
    clear_pose(arm)
    for f in range(1, n_frames + 1):
        pose_idle(arm, (f - 1) / (n_frames - 1), f)
    track = arm.animation_data.nla_tracks.new()
    track.name = "idle"
    strip = track.strips.new("idle", start=1, action=act)
    strip.action_frame_start = 1
    strip.action_frame_end = n_frames
    arm.animation_data.action = None
    clear_pose(arm)
    print("BAKED CLIP idle (60 frames @ 30fps)")

    sio.save_spirit_next(__file__, "S6: baked idle NLA clip (60f @ 30fps) + exported spirit.glb")

    bpy.ops.object.select_all(action="DESELECT")
    arm.select_set(True)
    bpy.context.view_layer.objects.active = arm
    for o in bpy.data.objects:
        if o.type == "MESH" and not any(c.name == "REF" for c in o.users_collection):
            o.select_set(True)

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
    print("EXPORTED GLB", GLB_PATH, "size:", GLB_PATH.stat().st_size, "bytes")


main()
