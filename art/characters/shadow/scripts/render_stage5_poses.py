"""Render Stage 5 EEVEE deformation test poses (run, slash, dash) of shadow_rig.

Usage:
  blender --background art/characters/shadow/blender/shadow_v033.blend \
      --python art/characters/shadow/scripts/render_stage5_poses.py -- \
      --out art/characters/shadow/previews --prefix stage5

Never saves the .blend (shadow_v033.blend stays in neutral A-pose for export).
"""

import bpy
import math
import sys
import pathlib

from mathutils import Vector, Euler

HERE = pathlib.Path(__file__).resolve()
ROOT = HERE.parents[4]
sys.path.insert(0, str(HERE.parent))
import render_stage4_eevee as r4  # noqa: E402


def parse_args():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    a = {"out": "art/characters/shadow/previews", "prefix": "stage5"}
    i = 0
    while i < len(argv):
        k = argv[i].lstrip("-")
        a[k] = argv[i + 1]
        i += 2
    out = pathlib.Path(a["out"])
    if not out.is_absolute():
        out = ROOT / out
    out.mkdir(parents=True, exist_ok=True)
    a["out"] = out
    return a


def reset_pose(rig):
    for pb in rig.pose.bones:
        pb.location = (0.0, 0.0, 0.0)
        pb.rotation_mode = "XYZ"
        pb.rotation_euler = (0.0, 0.0, 0.0)
        pb.scale = (1.0, 1.0, 1.0)


def apply_pose(rig, rot_deg_map, hips_loc=(0.0, 0.0, 0.0)):
    reset_pose(rig)
    if "Hips" in rig.pose.bones:
        rig.pose.bones["Hips"].location = Vector(hips_loc)
    for bname, (rx, ry, rz) in rot_deg_map.items():
        pb = rig.pose.bones.get(bname)
        if pb is None:
            continue
        pb.rotation_mode = "XYZ"
        pb.rotation_euler = Euler((math.radians(rx), math.radians(ry), math.radians(rz)), "XYZ")
    bpy.context.view_layer.update()


def coat_flare_pose(back_pitch=24.0, side_flare=14.0):
    m = {}
    for sgn, sname in ((1.0, "L"), (-1.0, "R")):
        m[f"Coat_Back_{sname}_01"]  = (-back_pitch * 0.7, 0.0, 0.0)
        m[f"Coat_Back_{sname}_02"]  = (-back_pitch * 0.5, 0.0, 0.0)
        m[f"Coat_Back_{sname}_03"]  = (-back_pitch * 0.3, 0.0, 0.0)
        m[f"Coat_Side_{sname}_01"]  = (-back_pitch * 0.4, 0.0, -sgn * side_flare)
        m[f"Coat_Side_{sname}_02"]  = (-back_pitch * 0.35, 0.0, -sgn * side_flare * 0.6)
        m[f"Coat_Front_{sname}_01"] = (-back_pitch * 0.2, 0.0, -sgn * side_flare * 0.5)
    return m


def main():
    a = parse_args()
    scene = bpy.context.scene
    rig = bpy.data.objects["shadow_rig"]

    r4.hide_refs()
    r4.setup_eevee(scene)
    r4.add_studio_lights(scene)
    cam = r4.get_camera(scene)
    out, pre = a["out"], a["prefix"]
    D = 12.0

    # 1. RUN POSE: dynamic forward sprint, opposite arm/leg swing, knees bent, coat trailing back
    run_pose = {
        "Hips":          (12.0,  0.0,  -8.0),
        "Spine":         (10.0,  0.0,   6.0),
        "Chest":         (8.0,   0.0,   8.0),
        "UpperChest":    (6.0,   0.0,   6.0),
        "Neck":          (-12.0, 0.0,  -6.0),
        "Head":          (-10.0, 0.0,  -6.0),
        # Left leg forward, knee bent
        "LeftUpperLeg":  (-48.0, 0.0,   4.0),
        "LeftLowerLeg":  (46.0,  0.0,   0.0),
        "LeftFoot":      (-10.0, 0.0,   0.0),
        # Right leg back, driving off
        "RightUpperLeg": (34.0,  0.0,  -4.0),
        "RightLowerLeg": (52.0,  0.0,   0.0),
        "RightFoot":     (18.0,  0.0,   0.0),
        # Right arm bent forward-outward, Left arm swept back-outward (clean A-pose local axes)
        "RightShoulder": (0.0,   0.0,   6.0),
        "RightUpperArm": (10.0, -35.0,  28.0),
        "RightLowerArm": (0.0,   0.0,   52.0),
        "LeftShoulder":  (0.0,   0.0,  -6.0),
        "LeftUpperArm":  (-10.0, 35.0,  22.0),
        "LeftLowerArm":  (0.0,   0.0,  -45.0),
    }
    run_pose.update(coat_flare_pose(back_pitch=28.0, side_flare=12.0))
    apply_pose(rig, run_pose, hips_loc=(0.0, -0.02, -0.08))
    r4.ortho(scene, cam, (-D * 0.72, -D * 0.69, 0.96), (0.0, 0.0, 0.96), 2.25, (1100, 1200))
    r4.render(scene, out / f"{pre}_pose_run.png")

    # 2. SLASH POSE: wide combat lunge, right dagger raised high slashing across, torso twisted
    slash_pose = {
        "Hips":          (8.0,   0.0,  -18.0),
        "Spine":         (6.0,   0.0,   14.0),
        "Chest":         (6.0,   0.0,   16.0),
        "UpperChest":    (4.0,   0.0,   14.0),
        "Neck":          (-6.0,  0.0,  -14.0),
        "Head":          (-4.0,  0.0,  -14.0),
        # Wide combat stance
        "LeftUpperLeg":  (-34.0, 0.0,   14.0),
        "LeftLowerLeg":  (38.0,  0.0,   0.0),
        "RightUpperLeg": (24.0,  0.0,  -16.0),
        "RightLowerLeg": (28.0,  0.0,   0.0),
        # Right arm raised high-outward for overhead slash, Left arm poised forward-low
        "RightShoulder": (0.0,   0.0,  -16.0),
        "RightUpperArm": (-38.0, -18.0, -48.0),
        "RightLowerArm": (0.0,   0.0,   42.0),
        "LeftShoulder":  (0.0,   0.0,   10.0),
        "LeftUpperArm":  (18.0,  22.0, -32.0),
        "LeftLowerArm":  (0.0,   0.0,  -48.0),
    }
    slash_pose.update(coat_flare_pose(back_pitch=22.0, side_flare=22.0))
    apply_pose(rig, slash_pose, hips_loc=(0.0, 0.0, -0.07))
    r4.ortho(scene, cam, (-D * 0.65, -D * 0.76, 1.00), (0.0, 0.0, 1.00), 2.30, (1100, 1200))
    r4.render(scene, out / f"{pre}_pose_slash.png")

    # 3. CROUCH / DASH POSE: low predatory shadow-dash, deep knee bend, arms swept back
    dash_pose = {
        "Hips":          (28.0,  0.0,   0.0),
        "Spine":         (16.0,  0.0,   0.0),
        "Chest":         (14.0,  0.0,   0.0),
        "UpperChest":    (10.0,  0.0,   0.0),
        "Neck":          (-24.0, 0.0,   0.0),
        "Head":          (-26.0, 0.0,   0.0),
        # Deep predatory crouch
        "LeftUpperLeg":  (-74.0, 0.0,   10.0),
        "LeftLowerLeg":  (88.0,  0.0,   0.0),
        "LeftFoot":      (-18.0, 0.0,   0.0),
        "RightUpperLeg": (-52.0, 0.0,  -10.0),
        "RightLowerLeg": (74.0,  0.0,   0.0),
        "RightFoot":     (-14.0, 0.0,   0.0),
        # Both arms swept back with daggers trailing
        "LeftShoulder":  (0.0,   0.0,  -12.0),
        "LeftUpperArm":  (38.0,  22.0,  20.0),
        "LeftLowerArm":  (-26.0, 0.0,   0.0),
        "RightShoulder": (0.0,   0.0,   12.0),
        "RightUpperArm": (38.0, -22.0, -20.0),
        "RightLowerArm": (-26.0, 0.0,   0.0),
    }
    dash_pose.update(coat_flare_pose(back_pitch=42.0, side_flare=18.0))
    apply_pose(rig, dash_pose, hips_loc=(0.0, -0.06, -0.26))
    r4.ortho(scene, cam, (-D * 0.72, -D * 0.69, 0.82), (0.0, 0.0, 0.82), 2.15, (1100, 1200))
    r4.render(scene, out / f"{pre}_pose_dash.png")

    reset_pose(rig)
    print("Rendered all 3 Stage 5 deformation poses cleanly.")


if __name__ == "__main__":
    main()
