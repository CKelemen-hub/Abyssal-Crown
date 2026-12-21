"""Retarget a natural, calm sword-holding `katana_idle` clip onto shadow_rig from
`art/animation/mixamo/Rokoko Studio (Mocap)/Combat/SwordIdleLight_mixamo.fbx`
using the validated `an_common.retarget` pipeline, render a preview still, save
shadow_v038.blend, and re-export assets/characters/shadow/shadow.glb (14 NLA clips).

Usage:
  blender --background art/characters/shadow/blender/shadow_v037.blend \
      --python art/characters/shadow/scripts/23_add_katana_idle.py
"""
import math
import pathlib
import sys
import bpy
from mathutils import Vector

HERE = pathlib.Path(__file__).resolve()
ROOT = HERE.parents[4]
sys.path.insert(0, str(ROOT / "art" / "animation" / "scripts"))
import an_common as ac  # noqa: E402

OUT_BLEND = ROOT / "art" / "characters" / "shadow" / "blender" / "shadow_v038.blend"
OUT_GLB = ROOT / "assets" / "characters" / "shadow" / "shadow.glb"
PREVIEW_PNG = ROOT / "art" / "characters" / "shadow" / "previews" / "katana_idle_v038.png"
SRC_FBX = ac.MIXAMO / "Rokoko Studio (Mocap)" / "Combat" / "SwordIdleLight_mixamo.fbx"


def make_loop_seamless(clip, blend_frames=10):
    """Crossfade the last `blend_frames` of a retargeted clip smoothly into frame 0
    so the 2-second sword idle loops with zero pop.
    """
    n = len(clip["hips"])
    if n <= blend_frames + 2:
        return clip
    for i in range(blend_frames):
        t = (i + 1) / float(blend_frames)
        # Smoothstep
        w = t * t * (3.0 - 2.0 * t)
        k = n - blend_frames + i
        clip["hips"][k] = clip["hips"][k].lerp(clip["hips"][0], w)
        for bname, quats in clip["rot"].items():
            quats[k] = quats[k].slerp(quats[0], w)
    # Exact endpoint match
    clip["hips"][-1] = clip["hips"][0].copy()
    for bname, quats in clip["rot"].items():
        quats[-1] = quats[0].copy()
    return clip


def render_preview(rig, act):
    PREVIEW_PNG.parent.mkdir(parents=True, exist_ok=True)
    for tr in rig.animation_data.nla_tracks:
        tr.mute = True
    rig.animation_data.action = act
    bpy.context.scene.frame_set(20)
    bpy.context.view_layer.update()

    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 720
    scene.render.resolution_y = 720
    scene.eevee.taa_render_samples = 16

    cam_data = bpy.data.cameras.new("KatanaIdleCam")
    cam_data.lens = 55.0
    cam = bpy.data.objects.new("KatanaIdleCam", cam_data)
    scene.collection.objects.link(cam)
    scene.camera = cam

    light_data = bpy.data.lights.new("KatanaIdleLight", type="SUN")
    light_data.energy = 3.0
    light = bpy.data.objects.new("KatanaIdleLight", light_data)
    light.rotation_euler = (math.radians(45), math.radians(20), math.radians(-25))
    scene.collection.objects.link(light)

    target = Vector((0.0, 0.0, 0.95))
    cam.location = Vector((1.1, -2.7, 1.55))
    cam.rotation_euler = (target - cam.location).normalized().to_track_quat("-Z", "Y").to_euler()

    scene.render.filepath = str(PREVIEW_PNG)
    bpy.ops.render.render(write_still=True)
    print(f"RENDERED_PREVIEW: {PREVIEW_PNG}", flush=True)

    bpy.data.objects.remove(cam, do_unlink=True)
    bpy.data.cameras.remove(cam_data)
    bpy.data.objects.remove(light, do_unlink=True)
    bpy.data.lights.remove(light_data)


def main():
    scene = bpy.context.scene
    rig = bpy.data.objects["shadow_rig"]

    # Import Rokoko SwordIdleLight_mixamo.fbx temporarily and retarget frames 120..168 (2.0 s at 24 fps)
    arm, src_act, imported = ac.import_fbx(SRC_FBX)
    src_fps = scene.render.fps / scene.render.fps_base
    scene.render.fps = 30
    scene.render.fps_base = 1

    # Remove old katana_idle track/action if present
    for tr in list(rig.animation_data.nla_tracks):
        if tr.name == "katana_idle":
            rig.animation_data.nla_tracks.remove(tr)
    old = bpy.data.actions.get("katana_idle")
    if old:
        bpy.data.actions.remove(old)

    clip, info = ac.retarget(arm, src_act, rig, src_fps, 120, 168)
    clip = ac.ground_offset(rig, clip)
    clip = ac.ease_to(clip, clip.frames[0], clip.hips[0], 10)

    # Copy the exact right sword-arm pose from `run_katana` (frame 10) onto `katana_idle`
    # so the Void Katana points forward cleanly just like when running, with subtle breathing sway.
    run_katana = bpy.data.actions.get("run_katana")
    if run_katana is not None:
        for tr in rig.animation_data.nla_tracks:
            tr.mute = True
        rig.animation_data.action = run_katana
        scene.frame_set(10)
        bpy.context.view_layer.update()
        sword_bones = ("RightShoulder", "RightUpperArm", "RightLowerArm", "RightHand")
        sword_quats = {}
        for bn in sword_bones:
            pb = rig.pose.bones.get(bn)
            if pb:
                sword_quats[bn] = pb.matrix_basis.to_quaternion().copy()
        rig.animation_data.action = None
        from mathutils import Quaternion, Euler
        n_frames = len(clip)
        for i in range(n_frames):
            phase = 2.0 * math.pi * (i / float(max(n_frames - 1, 1)))
            sway = Quaternion(Euler((math.radians(1.5 * math.sin(phase)), 0.0, math.radians(1.2 * math.sin(phase))), "XYZ"))
            for bn, q in sword_quats.items():
                clip.frames[i][bn] = (q @ sway) if bn == "RightUpperArm" else q.copy()
        print("COPIED right sword-arm pose from run_katana frame 10 onto katana_idle", flush=True)

    act = ac.write_action(rig, clip, "katana_idle", track=True)
    act.use_fake_user = True
    print(f"RETARGETED katana_idle from SwordIdleLight_mixamo.fbx ({len(clip)} frames @ 30fps)", flush=True)

    # Clean up temporary imported source objects & action so shadow_v038.blend stays spotless
    for o in list(imported):
        if o.name in bpy.data.objects:
            bpy.data.objects.remove(o, do_unlink=True)
    if src_act and src_act.name in bpy.data.actions:
        bpy.data.actions.remove(src_act)

    render_preview(rig, act)

    # Unmute all 14 NLA tracks and reset pose for clean glTF export
    for tr in rig.animation_data.nla_tracks:
        tr.mute = False
    rig.animation_data.action = None
    ac.reset_pose(rig)
    scene.frame_set(1)
    bpy.context.view_layer.update()

    bpy.ops.wm.save_as_mainfile(filepath=str(OUT_BLEND))
    print("SAVED:", OUT_BLEND, flush=True)

    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    exported_meshes = 0
    for o in bpy.data.objects:
        if o.type == "MESH" and o.parent == rig and not any(c.name == "REF" for c in o.users_collection):
            o.select_set(True)
            exported_meshes += 1
    bpy.context.view_layer.objects.active = rig

    props = set(bpy.ops.export_scene.gltf.get_rna_type().properties.keys())
    kwargs = {
        "filepath": str(OUT_GLB),
        "export_format": "GLB",
        "use_selection": True,
        "export_texcoords": True,
        "export_normals": True,
        "export_materials": "EXPORT",
        "export_skins": True,
        "export_animations": True,
        "export_yup": True,
        "export_def_bones": False,
    }
    if "export_animation_mode" in props:
        kwargs["export_animation_mode"] = "NLA_TRACKS"
    elif "export_nla_strips" in props:
        kwargs["export_nla_strips"] = True
    if "export_image_format" in props:
        kwargs["export_image_format"] = "AUTO"
    if "export_apply" in props:
        kwargs["export_apply"] = False

    bpy.ops.export_scene.gltf(**kwargs)
    print(f"EXPORTED_GLB: {OUT_GLB} ({OUT_GLB.stat().st_size / 1e6:.2f} MB, {exported_meshes} meshes, {len(rig.animation_data.nla_tracks)} NLA tracks)", flush=True)


if __name__ == "__main__":
    main()
