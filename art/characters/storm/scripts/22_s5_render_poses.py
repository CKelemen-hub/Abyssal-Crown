"""Render EEVEE deformation test poses for Stage 5 rig verification.

Usage:
  blender --background storm_v013.blend --python art/characters/storm/scripts/22_s5_render_poses.py -- --mode storm
  blender --background spirit_v010.blend --python art/characters/storm/scripts/22_s5_render_poses.py -- --mode spirit
Never saves the .blend (models stay in neutral A-pose on disk).
"""

import bpy
import math
import sys
import pathlib
from mathutils import Vector, Euler

ROOT = pathlib.Path(__file__).resolve().parents[4]
OUT_DIR = ROOT / "art" / "characters" / "storm" / "previews"
OUT_DIR.mkdir(parents=True, exist_ok=True)


def parse_mode():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if "--mode" in argv:
        return argv[argv.index("--mode") + 1]
    return "storm"


def aim(obj, loc, target):
    obj.location = Vector(loc)
    d = Vector(target) - Vector(loc)
    obj.rotation_mode = "QUATERNION"
    obj.rotation_quaternion = d.to_track_quat("-Z", "Y")


def setup_studio(scene):
    for o in bpy.data.objects:
        if any(c.name == "REF" for c in o.users_collection):
            o.hide_render = True
    ref = bpy.data.collections.get("REF")
    if ref:
        ref.hide_render = True

    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 900
    scene.render.resolution_y = 1100
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "Standard"

    if scene.world is None:
        scene.world = bpy.data.worlds.new("S5World")
    bg = scene.world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.09, 0.10, 0.13, 1.0)
        bg.inputs["Strength"].default_value = 0.7

    lights = [
        ("S5_Key", "AREA", (-2.6, -3.2, 3.0), (0, 0, 1.1), 240.0, (1.0, 0.97, 0.94)),
        ("S5_Fill", "AREA", (2.8, -2.5, 1.8), (0, 0, 1.0), 110.0, (0.78, 0.88, 1.0)),
        ("S5_Rim", "AREA", (0.5, 3.4, 2.5), (0, 0, 1.2), 180.0, (0.72, 0.94, 1.0)),
    ]
    for name, ltype, loc, tgt, energy, col in lights:
        ld = bpy.data.lights.new(name, type=ltype)
        ld.energy = energy
        ld.color = col
        ld.size = 2.2
        lo = bpy.data.objects.new(name, ld)
        scene.collection.objects.link(lo)
        aim(lo, loc, tgt)

    cd = bpy.data.cameras.new("S5_CAM")
    cam = bpy.data.objects.new("S5_CAM", cd)
    scene.collection.objects.link(cam)
    scene.camera = cam
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 2.45
    return cam


def reset_pose(arm_obj):
    for pb in arm_obj.pose.bones:
        pb.rotation_mode = "XYZ"
        pb.rotation_euler = (0.0, 0.0, 0.0)
        pb.location = (0.0, 0.0, 0.0)


def rot(arm_obj, bname, rx, ry, rz):
    pb = arm_obj.pose.bones.get(bname)
    if pb:
        pb.rotation_mode = "XYZ"
        pb.rotation_euler = (math.radians(rx), math.radians(ry), math.radians(rz))


def render_pose(scene, cam, path, loc, tgt=(0.0, 0.0, 1.02)):
    bpy.context.view_layer.update()
    aim(cam, loc, tgt)
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)
    print("RENDERED POSE", path)


def main():
    mode = parse_mode()
    scene = bpy.context.scene
    cam = setup_studio(scene)
    D = 8.0

    if mode == "storm":
        arm = bpy.data.objects["storm_rig"]
        # 1. Dynamic martial-artist run pose
        reset_pose(arm)
        rot(arm, "Hips", 14, 0, -10)
        rot(arm, "Spine", 10, 0, 6)
        rot(arm, "Chest", 8, 0, 8)
        rot(arm, "Head", -18, 0, -4)
        rot(arm, "LeftUpperLeg", -42, 0, 0)
        rot(arm, "LeftLowerLeg", 48, 0, 0)
        rot(arm, "RightUpperLeg", 36, 0, 0)
        rot(arm, "RightLowerLeg", 52, 0, 0)
        rot(arm, "RightUpperArm", 24, 20, 28)
        rot(arm, "RightLowerArm", 0, 35, 35)
        rot(arm, "LeftUpperArm", -22, -25, -24)
        rot(arm, "LeftLowerArm", 0, -40, -30)
        rot(arm, "Ponytail_01", 25, 0, 0)
        rot(arm, "Ponytail_02", 20, 0, 0)
        rot(arm, "TabardFront_01", 22, 0, 0)
        rot(arm, "StreamerBack_01", 28, 0, 0)
        render_pose(scene, cam, OUT_DIR / "storm_stage5_pose_run.png", (-D * 0.72, -D * 0.69, 1.05))

        # 2. High martial-arts roundhouse/front kick + dragon-arm palm strike!
        reset_pose(arm)
        rot(arm, "Hips", -10, 0, 18)
        rot(arm, "Spine", -6, 0, -10)
        rot(arm, "Chest", 6, 0, -14)
        rot(arm, "Head", 6, 0, 8)
        rot(arm, "LeftUpperLeg", -78, 0, -12)
        rot(arm, "LeftLowerLeg", 18, 0, 0)
        rot(arm, "RightUpperLeg", 12, 0, 4)
        rot(arm, "RightLowerLeg", 16, 0, 0)
        rot(arm, "RightUpperArm", 12, 35, 42)
        rot(arm, "RightLowerArm", 0, 18, 12)
        rot(arm, "LeftUpperArm", -18, -32, -28)
        rot(arm, "LeftLowerArm", 0, -45, -35)
        rot(arm, "Ponytail_01", 18, 0, -16)
        rot(arm, "TabardFront_01", -24, 0, 0)
        rot(arm, "StreamerBack_01", 22, 0, 14)
        render_pose(scene, cam, OUT_DIR / "storm_stage5_pose_kick.png", (-D * 0.72, -D * 0.69, 1.05))

    else:
        arm = bpy.data.objects["spirit_rig"]
        # Serene floating spell-casting pose
        reset_pose(arm)
        rot(arm, "Hips", -8, 0, 8)
        rot(arm, "Spine", 6, 0, -4)
        rot(arm, "Chest", 8, 0, -6)
        rot(arm, "Head", -6, 8, -4)
        rot(arm, "LeftUpperArm", -32, 0, -24)
        rot(arm, "LeftLowerArm", -22, 0, 38)
        rot(arm, "RightUpperArm", -28, 0, 22)
        rot(arm, "RightLowerArm", -18, 0, -34)
        rot(arm, "Ponytail_01", 12, 0, 14)
        rot(arm, "Ponytail_02", 14, 0, 10)
        rot(arm, "Tail_01", 14, 0, -8)
        rot(arm, "Tail_02", 16, 0, 12)
        rot(arm, "Tail_03", -12, 0, 14)
        rot(arm, "RibbonOR_01", 16, 0, -14)
        rot(arm, "RibbonOL_01", 16, 0, 14)
        rot(arm, "RibbonFR_01", -14, 0, -10)
        rot(arm, "RibbonFL_01", -14, 0, 10)
        rot(arm, "RibbonBR_01", 22, 0, -8)
        rot(arm, "RibbonBL_01", 22, 0, 8)
        render_pose(scene, cam, OUT_DIR / "spirit_stage5_pose_float.png", (-D * 0.68, -D * 0.73, 1.05))


main()
