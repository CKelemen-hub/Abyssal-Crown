"""Storm Stage 6, step 14: bake 4 starter NLA clips (idle, run, attack, dash) at 30 fps
onto storm_rig, save storm_v014.blend, and export Godot 4.8 glTF 2.0 binary
to assets/characters/storm/storm.glb.

Run on storm_v013.blend:
  blender --background art/characters/storm/blender/storm_v013.blend \
      --python art/characters/storm/scripts/14_s6_storm_export.py
"""

import bpy
import math
import sys
import pathlib

HERE = pathlib.Path(__file__).resolve()
ROOT = HERE.parents[4]
sys.path.insert(0, str(ROOT / "art" / "scripts"))
import blend_io as io  # noqa: E402

CID = "storm"
GLB_PATH = ROOT / "assets" / "characters" / "storm" / "storm.glb"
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


def bake_clip(arm, name, n_frames, pose_fn):
    """Create a named Action, sample pose_fn(arm, t, frame), and push to an NLA track."""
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
    print("BAKED CLIP", name, "(%d frames @ 30fps)" % n_frames)


def pose_idle(arm, t, f):
    s = math.sin(2.0 * math.pi * t)
    c = math.cos(2.0 * math.pi * t)
    set_loc(arm, "Hips", 0.0, 0.0, 0.012 * s, f)
    set_rot(arm, "Hips", 2.0 * s, 0.0, 2.0 * c, f)
    set_rot(arm, "Spine", 2.5 * s, 0.0, -1.5 * c, f)
    set_rot(arm, "Chest", 3.0 * s, 0.0, 0.0, f)
    set_rot(arm, "Head", -3.0 * s, 0.0, 1.5 * c, f)
    # Relaxed martial-arts ready guard
    set_rot(arm, "RightUpperArm", 6.0 + 3.0 * s, 10.0, 14.0, f)
    set_rot(arm, "RightLowerArm", 0.0, 16.0, 18.0 + 3.0 * s, f)
    set_rot(arm, "LeftUpperArm", -6.0 - 3.0 * s, -10.0, -14.0, f)
    set_rot(arm, "LeftLowerArm", 0.0, -16.0, -18.0 - 3.0 * s, f)
    # Ponytail & cloth wind sway
    set_rot(arm, "Ponytail_01", 8.0 + 6.0 * s, 0.0, 5.0 * c, f)
    set_rot(arm, "Ponytail_02", 6.0 + 8.0 * c, 0.0, 6.0 * s, f)
    set_rot(arm, "TabardFront_01", 4.0 * s, 0.0, 3.0 * c, f)
    set_rot(arm, "StreamerBack_01", 6.0 + 5.0 * s, 0.0, 4.0 * c, f)
    set_rot(arm, "StreamerBack_02", 5.0 * c, 0.0, 4.0 * s, f)


def pose_run(arm, t, f):
    ph = 2.0 * math.pi * t
    s, c = math.sin(ph), math.cos(ph)
    bob = abs(math.sin(ph)) * 0.045
    set_loc(arm, "Hips", 0.0, 0.0, -0.04 + bob, f)
    set_rot(arm, "Hips", 14.0, 0.0, -10.0 * s, f)
    set_rot(arm, "Spine", 10.0, 0.0, 8.0 * s, f)
    set_rot(arm, "Chest", 8.0, 0.0, 8.0 * s, f)
    set_rot(arm, "Head", -18.0, 0.0, -4.0 * s, f)
    # Martial-arts sprint leg stride
    set_rot(arm, "LeftUpperLeg", -42.0 * s, 0.0, 0.0, f)
    set_rot(arm, "LeftLowerLeg", max(0.0, 52.0 * c) + 12.0, 0.0, 0.0, f)
    set_rot(arm, "RightUpperLeg", 42.0 * s, 0.0, 0.0, f)
    set_rot(arm, "RightLowerLeg", max(0.0, -52.0 * c) + 12.0, 0.0, 0.0, f)
    # Counter-swinging arms
    set_rot(arm, "RightUpperArm", 24.0 * s, 20.0, 22.0, f)
    set_rot(arm, "RightLowerArm", 0.0, 32.0, 34.0, f)
    set_rot(arm, "LeftUpperArm", -24.0 * s, -20.0, -22.0, f)
    set_rot(arm, "LeftLowerArm", 0.0, -32.0, -34.0, f)
    # Trailing hair & cloth
    set_rot(arm, "Ponytail_01", 26.0 + 6.0 * c, 0.0, 0.0, f)
    set_rot(arm, "Ponytail_02", 18.0 + 6.0 * s, 0.0, 0.0, f)
    set_rot(arm, "TabardFront_01", 16.0 + 10.0 * s, 0.0, 0.0, f)
    set_rot(arm, "StreamerBack_01", 28.0 + 8.0 * c, 0.0, 0.0, f)


def pose_attack(arm, t, f):
    # Wind-up (0..0.3) -> dragon-claw right strike + step (0.3..0.6) -> follow-through/recover (0.6..1.0)
    if t < 0.30:
        u = t / 0.30
        twist = -28.0 * u
        r_fwd = -18.0 * u
        kick = 0.0
    elif t < 0.60:
        u = (t - 0.30) / 0.30
        twist = -28.0 + 66.0 * u
        r_fwd = -18.0 + 68.0 * u
        kick = -48.0 * math.sin(math.pi * u)
    else:
        u = (t - 0.60) / 0.40
        twist = 38.0 * (1.0 - u)
        r_fwd = 50.0 * (1.0 - u)
        kick = 0.0
    set_loc(arm, "Hips", 0.0, 0.0, -0.03 * math.sin(math.pi * t), f)
    set_rot(arm, "Hips", 8.0 * math.sin(math.pi * t), 0.0, twist * 0.5, f)
    set_rot(arm, "Spine", 6.0 * math.sin(math.pi * t), 0.0, twist * 0.35, f)
    set_rot(arm, "Chest", 8.0 * math.sin(math.pi * t), 0.0, twist * 0.45, f)
    set_rot(arm, "Head", -6.0, 0.0, -twist * 0.3, f)
    set_rot(arm, "RightUpperArm", r_fwd * 0.4, 24.0 + r_fwd * 0.5, 32.0 + r_fwd * 0.3, f)
    set_rot(arm, "RightLowerArm", 0.0, 12.0, 14.0, f)
    set_rot(arm, "LeftUpperArm", -16.0, -24.0, -26.0, f)
    set_rot(arm, "LeftLowerArm", 0.0, -38.0, -34.0, f)
    set_rot(arm, "LeftUpperLeg", kick, 0.0, 0.0, f)
    set_rot(arm, "LeftLowerLeg", max(0.0, -kick * 0.35), 0.0, 0.0, f)
    set_rot(arm, "RightUpperLeg", 14.0 * math.sin(math.pi * t), 0.0, 0.0, f)
    set_rot(arm, "Ponytail_01", 22.0 * math.sin(math.pi * t), 0.0, -twist * 0.4, f)
    set_rot(arm, "StreamerBack_01", 24.0 * math.sin(math.pi * t), 0.0, -twist * 0.4, f)


def pose_dash(arm, t, f):
    # Gale Step: low aerodynamic wind-step forward lean
    u = math.sin(math.pi * t)
    set_loc(arm, "Hips", 0.0, 0.0, -0.10 * u, f)
    set_rot(arm, "Hips", 28.0 * u, 0.0, 0.0, f)
    set_rot(arm, "Spine", 14.0 * u, 0.0, 0.0, f)
    set_rot(arm, "Chest", 12.0 * u, 0.0, 0.0, f)
    set_rot(arm, "Head", -32.0 * u, 0.0, 0.0, f)
    set_rot(arm, "RightUpperArm", 32.0 * u, 28.0 * u, 30.0 * u, f)
    set_rot(arm, "LeftUpperArm", 32.0 * u, -28.0 * u, -30.0 * u, f)
    set_rot(arm, "LeftUpperLeg", -48.0 * u, 0.0, 0.0, f)
    set_rot(arm, "LeftLowerLeg", 56.0 * u, 0.0, 0.0, f)
    set_rot(arm, "RightUpperLeg", 38.0 * u, 0.0, 0.0, f)
    set_rot(arm, "RightLowerLeg", 44.0 * u, 0.0, 0.0, f)
    set_rot(arm, "Ponytail_01", 42.0 * u, 0.0, 0.0, f)
    set_rot(arm, "Ponytail_02", 28.0 * u, 0.0, 0.0, f)
    set_rot(arm, "TabardFront_01", 34.0 * u, 0.0, 0.0, f)
    set_rot(arm, "StreamerBack_01", 46.0 * u, 0.0, 0.0, f)


def main():
    io.check_opened_latest(CID)
    bpy.context.scene.render.fps = 30
    arm = bpy.data.objects["storm_rig"]
    if arm.animation_data:
        arm.animation_data_clear()

    bake_clip(arm, "idle",   60, pose_idle)
    bake_clip(arm, "run",    24, pose_run)
    bake_clip(arm, "attack", 20, pose_attack)
    bake_clip(arm, "dash",   16, pose_dash)

    # Save storm_v014.blend resting in A-pose with all 4 NLA clips
    io.save_next(CID, __file__, "S6: baked 4 NLA clips (idle, run, attack, dash) + exported storm.glb")

    # Select only storm_rig + non-REF meshes for glTF 2.0 export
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
