"""Shadow Stage 6, step 20: bake 4 starter NLA animation clips (idle, run, attack,
dash) onto shadow_rig, save shadow_v034.blend, and export Godot 4.8-ready
assets/characters/shadow/shadow.glb.

Run on the latest version:
  blender --background art/characters/shadow/blender/shadow_v033.blend \
      --python art/characters/shadow/scripts/20_export_glb.py

Clips (30 fps, in-place, pushed to NLA tracks on shadow_rig):
- idle   : 48 frames (1.60 s loop) — subtle breathing, combat poise, coat & forelock sway
- run    : 20 frames (0.67 s loop) — dynamic 2-step sprint stride, dual-dagger poise, trailing coat
- attack : 11 frames (0.37 s)      — twin-dagger cross-slash lunge (contact frame: 5)
- dash   : 10 frames (0.33 s)      — low predatory shadow-dash crouch, arms & coat swept back

Exports: C:\\Users\\Raiki\\Projects\\ShadowStorm\\assets\\characters\\shadow\\shadow.glb
"""

import bpy
import math
import sys
import pathlib

from mathutils import Vector, Euler

HERE = pathlib.Path(__file__).resolve()
ROOT = HERE.parents[4]
sys.path.insert(0, str(ROOT / "art" / "scripts"))
import blend_io as io  # noqa: E402

CID = "shadow"
GLB_PATH = ROOT / "assets" / "characters" / CID / f"{CID}.glb"


def reset_pose(rig):
    for pb in rig.pose.bones:
        pb.location = (0.0, 0.0, 0.0)
        pb.rotation_mode = "XYZ"
        pb.rotation_euler = (0.0, 0.0, 0.0)
        pb.scale = (1.0, 1.0, 1.0)


def apply_transforms_on_weapons(rig):
    """Apply world transforms on weapon meshes in rest pose so every exported mesh
    has location=0, rotation=0, scale=1 and clean skinning in Godot.
    """
    reset_pose(rig)
    bpy.context.view_layer.update()
    for name in ("shadow_dagger_L", "shadow_dagger_R", "shadow_katana", "shadow_scabbard"):
        o = bpy.data.objects.get(name)
        if o is None:
            continue
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)


def set_key(rig, frame, rot_map, hips_loc=(0.0, 0.0, 0.0)):
    """Set pose bone rotation (degrees XYZ) & Hips location and insert keyframes."""
    reset_pose(rig)
    hips = rig.pose.bones.get("Hips")
    if hips:
        hips.location = Vector(hips_loc)
        hips.keyframe_insert(data_path="location", frame=frame)
    # Key all animated bones cleanly
    for bname, (rx, ry, rz) in rot_map.items():
        pb = rig.pose.bones.get(bname)
        if pb is None:
            continue
        pb.rotation_mode = "XYZ"
        pb.rotation_euler = Euler((math.radians(rx), math.radians(ry), math.radians(rz)), "XYZ")
        pb.keyframe_insert(data_path="rotation_euler", frame=frame)


def coat_pose(back_pitch=0.0, side_flare=0.0, sway_z=0.0):
    m = {}
    for sgn, sname in ((1.0, "L"), (-1.0, "R")):
        m[f"Coat_Back_{sname}_01"]  = (-back_pitch * 0.70, 0.0, sway_z * 0.5)
        m[f"Coat_Back_{sname}_02"]  = (-back_pitch * 0.50, 0.0, sway_z * 0.7)
        m[f"Coat_Back_{sname}_03"]  = (-back_pitch * 0.30, 0.0, sway_z * 0.9)
        m[f"Coat_Side_{sname}_01"]  = (-back_pitch * 0.40, 0.0, -sgn * side_flare + sway_z * 0.4)
        m[f"Coat_Side_{sname}_02"]  = (-back_pitch * 0.30, 0.0, -sgn * side_flare * 0.6 + sway_z * 0.5)
        m[f"Coat_Side_{sname}_03"]  = (-back_pitch * 0.20, 0.0, -sgn * side_flare * 0.4 + sway_z * 0.6)
        m[f"Coat_Front_{sname}_01"] = (-back_pitch * 0.20, 0.0, -sgn * side_flare * 0.4)
        m[f"Coat_Front_{sname}_02"] = (-back_pitch * 0.15, 0.0, -sgn * side_flare * 0.3)
        m[f"Coat_Front_{sname}_03"] = (-back_pitch * 0.10, 0.0, -sgn * side_flare * 0.2)
    return m


def make_clip(rig, name, keyframes):
    """Create a Blender Action from keyframes = [(frame, rot_map, hips_loc), ...]
    and push it onto a dedicated NLA track on rig.
    """
    if rig.animation_data is None:
        rig.animation_data_create()
    old = bpy.data.actions.get(name)
    if old:
        bpy.data.actions.remove(old)
    act = bpy.data.actions.new(name=name)
    rig.animation_data.action = act

    # Ensure every bone animated in any keyframe gets keyed at every keyframe (clean loops)
    all_bones = sorted({b for _, rmap, _ in keyframes for b in rmap.keys()})
    for frame, rmap, hloc in keyframes:
        full_map = {b: rmap.get(b, (0.0, 0.0, 0.0)) for b in all_bones}
        set_key(rig, frame, full_map, hloc)

    # Push to NLA track
    track = rig.animation_data.nla_tracks.new()
    track.name = name
    start_f = int(keyframes[0][0])
    strip = track.strips.new(name, start_f, act)
    strip.name = name
    rig.animation_data.action = None
    print(f"CLIP {name:10s} frames={keyframes[0][0]}..{keyframes[-1][0]} ({(keyframes[-1][0]-keyframes[0][0])/30.0:.2f}s) bones={len(all_bones)}")
    return act


def build_animations(rig):
    bpy.context.scene.render.fps = 30
    if rig.animation_data:
        for tr in list(rig.animation_data.nla_tracks):
            rig.animation_data.nla_tracks.remove(tr)
        rig.animation_data.action = None

    # 1. IDLE (48 frames = 1.60 s loop, frames 1..49)
    def idle_frame(phase):
        s = math.sin(phase)
        c = math.cos(phase)
        m = {
            "Hips":          (2.0 + 1.0 * s, 0.0, 0.0),
            "Spine":         (2.0 - 1.5 * s, 0.0, 0.0),
            "Chest":         (2.0 - 2.0 * s, 0.0, 0.0),
            "UpperChest":    (1.0 - 1.5 * s, 0.0, 0.0),
            "Neck":          (-2.0 + 1.5 * s, 0.0, 0.0),
            "Head":          (-2.0 + 1.0 * s, 0.0, 0.0),
            "Forelock_01":   (2.0 * c, 0.0, 3.0 * s),
            "Forelock_02":   (3.0 * c, 0.0, 4.0 * s),
            # Subtle relaxed combat poise (arms slightly lower than A-pose)
            "LeftShoulder":  (0.0, 0.0, -3.0 + 2.0 * s),
            "RightShoulder": (0.0, 0.0,  3.0 - 2.0 * s),
            "LeftUpperArm":  (6.0, 12.0, -18.0 + 2.0 * s),
            "RightUpperArm": (6.0, -12.0, 18.0 - 2.0 * s),
            "LeftLowerArm":  (0.0, 0.0, -24.0),
            "RightLowerArm": (0.0, 0.0,  24.0),
            "LeftUpperLeg":  (-6.0, 0.0, 4.0),
            "RightUpperLeg": (-6.0, 0.0, -4.0),
            "LeftLowerLeg":  (10.0, 0.0, 0.0),
            "RightLowerLeg": (10.0, 0.0, 0.0),
        }
        m.update(coat_pose(back_pitch=5.0 + 3.0 * s, side_flare=4.0 + 2.0 * c, sway_z=3.0 * s))
        return m, (0.0, 0.0, -0.015 - 0.008 * s)

    idle_kfs = []
    for k in range(9):  # 0..8 -> frames 1, 7, 13, 19, 25, 31, 37, 43, 49
        f = 1 + k * 6
        rm, hl = idle_frame(2.0 * math.pi * (k / 8.0))
        idle_kfs.append((f, rm, hl))
    make_clip(rig, "idle", idle_kfs)

    # 2. RUN (20 frames = 0.67 s loop, frames 1..21)
    def run_frame(phase):
        s = math.sin(phase)          # +1: left leg forward, -1: right leg forward
        c = math.cos(phase)
        bob = abs(math.cos(phase))   # double-frequency vertical bounce
        m = {
            "Hips":          (14.0, 0.0, -10.0 * s),
            "Spine":         (10.0, 0.0,   7.0 * s),
            "Chest":         (8.0,  0.0,   9.0 * s),
            "UpperChest":    (6.0,  0.0,   6.0 * s),
            "Neck":          (-12.0, 0.0, -6.0 * s),
            "Head":          (-12.0, 0.0, -6.0 * s),
            "Forelock_01":   (8.0 + 4.0 * bob, 0.0, 4.0 * s),
            "Forelock_02":   (10.0 + 4.0 * bob, 0.0, 5.0 * s),
            # Left leg stride
            "LeftUpperLeg":  (-46.0 * s - 8.0, 0.0, 4.0),
            "LeftLowerLeg":  (48.0 + 24.0 * max(0.0, -c) + 12.0 * max(0.0, -s), 0.0, 0.0),
            "LeftFoot":      (-10.0 * s, 0.0, 0.0),
            # Right leg stride (opposite phase)
            "RightUpperLeg": (46.0 * s - 8.0, 0.0, -4.0),
            "RightLowerLeg": (48.0 + 24.0 * max(0.0, c) + 12.0 * max(0.0, s), 0.0, 0.0),
            "RightFoot":     (10.0 * s, 0.0, 0.0),
            # Arms counter-swinging with reverse-grip daggers poised
            "RightShoulder": (0.0, 0.0,  6.0 * s),
            "RightUpperArm": (10.0 * s, -32.0, 22.0 + 14.0 * s),
            "RightLowerArm": (0.0, 0.0,  48.0 + 10.0 * s),
            "LeftShoulder":  (0.0, 0.0, -6.0 * s),
            "LeftUpperArm":  (-10.0 * s, 32.0, -22.0 + 14.0 * s),
            "LeftLowerArm":  (0.0, 0.0, -48.0 + 10.0 * s),
        }
        m.update(coat_pose(back_pitch=28.0 + 8.0 * bob, side_flare=12.0, sway_z=8.0 * s))
        return m, (0.0, -0.02, -0.095 + 0.045 * bob)

    run_kfs = []
    for k in range(9):  # frames 1, 3.5 -> integer frames: 1, 3, 6, 8, 11, 13, 16, 18, 21
        frames_9 = [1, 3, 6, 8, 11, 13, 16, 18, 21]
        rm, hl = run_frame(2.0 * math.pi * (k / 8.0))
        run_kfs.append((frames_9[k], rm, hl))
    make_clip(rig, "run", run_kfs)

    # 3. ATTACK (11 frames = 0.37 s one-shot, frames 1..12, contact frame = 5)
    atk_start, atk_start_h = idle_frame(0.0)
    atk_wind = {
        "Hips": (10.0, 0.0, 22.0), "Spine": (6.0, 0.0, 14.0),
        "Chest": (6.0, 0.0, 16.0), "UpperChest": (4.0, 0.0, 14.0),
        "Neck": (-6.0, 0.0, -16.0), "Head": (-6.0, 0.0, -18.0),
        "LeftUpperLeg": (-28.0, 0.0, 12.0), "LeftLowerLeg": (34.0, 0.0, 0.0),
        "RightUpperLeg": (18.0, 0.0, -12.0), "RightLowerLeg": (26.0, 0.0, 0.0),
        "RightShoulder": (0.0, 0.0, -14.0), "RightUpperArm": (-28.0, -15.0, -42.0),
        "RightLowerArm": (0.0, 0.0, 38.0),
        "LeftShoulder": (0.0, 0.0, 8.0), "LeftUpperArm": (14.0, 18.0, -28.0),
        "LeftLowerArm": (0.0, 0.0, -45.0),
    }
    atk_wind.update(coat_pose(back_pitch=16.0, side_flare=16.0, sway_z=-12.0))

    atk_hit = {
        "Hips": (14.0, 0.0, -24.0), "Spine": (10.0, 0.0, -14.0),
        "Chest": (10.0, 0.0, -18.0), "UpperChest": (8.0, 0.0, -16.0),
        "Neck": (-10.0, 0.0, 18.0), "Head": (-8.0, 0.0, 20.0),
        "LeftUpperLeg": (-42.0, 0.0, 14.0), "LeftLowerLeg": (48.0, 0.0, 0.0),
        "RightUpperLeg": (28.0, 0.0, -14.0), "RightLowerLeg": (32.0, 0.0, 0.0),
        "RightShoulder": (0.0, 0.0, 12.0), "RightUpperArm": (22.0, -34.0, 34.0),
        "RightLowerArm": (0.0, 0.0, 28.0),
        "LeftShoulder": (0.0, 0.0, -16.0), "LeftUpperArm": (-36.0, 18.0, 48.0),
        "LeftLowerArm": (0.0, 0.0, -26.0),
    }
    atk_hit.update(coat_pose(back_pitch=30.0, side_flare=24.0, sway_z=18.0))

    make_clip(rig, "attack", [
        (1,  atk_start, atk_start_h),
        (3,  atk_wind,  (0.0, 0.02, -0.07)),
        (5,  atk_hit,   (0.0, -0.06, -0.11)),   # CONTACT FRAME = 5
        (8,  atk_hit,   (0.0, -0.05, -0.10)),
        (12, atk_start, atk_start_h),
    ])

    # 4. DASH (10 frames = 0.33 s one-shot, frames 1..11)
    dash_low = {
        "Hips": (28.0, 0.0, 0.0), "Spine": (16.0, 0.0, 0.0),
        "Chest": (14.0, 0.0, 0.0), "UpperChest": (10.0, 0.0, 0.0),
        "Neck": (-24.0, 0.0, 0.0), "Head": (-26.0, 0.0, 0.0),
        "Forelock_01": (18.0, 0.0, 0.0), "Forelock_02": (22.0, 0.0, 0.0),
        "LeftUpperLeg": (-74.0, 0.0, 10.0), "LeftLowerLeg": (88.0, 0.0, 0.0),
        "LeftFoot": (-18.0, 0.0, 0.0),
        "RightUpperLeg": (-52.0, 0.0, -10.0), "RightLowerLeg": (74.0, 0.0, 0.0),
        "RightFoot": (-14.0, 0.0, 0.0),
        "LeftShoulder": (0.0, 0.0, -12.0), "LeftUpperArm": (38.0, 22.0, 20.0),
        "LeftLowerArm": (0.0, 0.0, -26.0),
        "RightShoulder": (0.0, 0.0, 12.0), "RightUpperArm": (38.0, -22.0, -20.0),
        "RightLowerArm": (0.0, 0.0, 26.0),
    }
    dash_low.update(coat_pose(back_pitch=44.0, side_flare=18.0))
    make_clip(rig, "dash", [
        (1,  atk_start, atk_start_h),
        (3,  dash_low,  (0.0, -0.06, -0.26)),
        (8,  dash_low,  (0.0, -0.06, -0.26)),
        (11, atk_start, atk_start_h),
    ])

    # Reset rig cleanly to neutral A-pose rest pose for saving & export
    reset_pose(rig)
    bpy.context.scene.frame_set(1)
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

    # Inspect Blender 5.3 glTF operator props to pass exact supported kwargs
    props = set(bpy.ops.export_scene.gltf.get_rna_type().properties.keys())
    kwargs = {
        "filepath": str(GLB_PATH),
        "export_format": "GLB",
        "use_selection": True,
        "export_texcoords": True,
        "export_normals": True,
        "export_materials": "EXPORT",
        "export_skins": True,
        "export_animations": True,
        "export_yup": True,
        "export_def_bones": False,  # keep socket_* and Root bones!
    }
    if "export_animation_mode" in props:
        kwargs["export_animation_mode"] = "NLA_TRACKS"
    elif "export_nla_strips" in props:
        kwargs["export_nla_strips"] = True
    if "export_image_format" in props:
        kwargs["export_image_format"] = "AUTO"
    if "export_apply" in props:
        kwargs["export_apply"] = False  # preserve Armature skinning!

    bpy.ops.export_scene.gltf(**kwargs)
    size_mb = GLB_PATH.stat().st_size / (1024 * 1024)
    print(f"EXPORTED {GLB_PATH} ({size_mb:.2f} MB, {exported} meshes + shadow_rig + 4 NLA clips)")


def main():
    io.check_opened_latest(CID)
    rig = bpy.data.objects["shadow_rig"]

    apply_transforms_on_weapons(rig)
    build_animations(rig)
    io.save_next(CID, __file__, "4 starter NLA clips (idle, run, attack, dash) + applied weapon transforms for glTF export")
    export_glb(rig)


if __name__ == "__main__":
    main()
