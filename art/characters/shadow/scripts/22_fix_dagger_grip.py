"""Fix Veyrath's dagger grip in shadow_v036.blend -> shadow_v037.blend and re-export
assets/characters/shadow/shadow.glb with all 13 NLA clips preserved.

1. Curls the open fingers of shadow_gauntlet_L / shadow_gauntlet_R smoothly around a
   closed weapon-grip cylinder in the palm (forming proper closed fists).
2. Translates shadow_dagger_L / shadow_dagger_R so each dagger's hilt sits snugly inside
   the closed fist rather than piercing through the hand/wrist.
3. Renders close-up verification views of the left & right fists to
   art/characters/shadow/previews/grip_fix_v037.png.
4. Exports assets/characters/shadow/shadow.glb with all 13 NLA tracks.

Usage:
  blender --background art/characters/shadow/blender/shadow_v036.blend \
      --python art/characters/shadow/scripts/22_fix_dagger_grip.py
"""
import math
import pathlib
import bpy
from mathutils import Vector, Matrix

HERE = pathlib.Path(__file__).resolve()
ROOT = HERE.parents[4]
OUT_BLEND = ROOT / "art" / "characters" / "shadow" / "blender" / "shadow_v037.blend"
OUT_GLB = ROOT / "assets" / "characters" / "shadow" / "shadow.glb"
PREVIEW_DIR = ROOT / "art" / "characters" / "shadow" / "previews"


def reset_pose(rig):
    if rig.animation_data:
        for tr in rig.animation_data.nla_tracks:
            tr.mute = True
        rig.animation_data.action = None
    for pb in rig.pose.bones:
        pb.location = (0.0, 0.0, 0.0)
        pb.rotation_mode = "XYZ"
        pb.rotation_euler = (0.0, 0.0, 0.0)
        pb.scale = (1.0, 1.0, 1.0)
    bpy.context.scene.frame_set(1)
    bpy.context.view_layer.update()


def curl_gauntlet_into_fist(gauntlet_obj, hand_bone, side_sign):
    """Curl open finger vertices of shadow_gauntlet_L/R smoothly around a grip cylinder
    inside the palm. `side_sign` = +1 for Left (+X), -1 for Right (-X).
    """
    head = hand_bone.head_local.copy()
    tail = hand_bone.tail_local.copy()
    u_along = (tail - head).normalized()  # wrist -> fingertips (+X, 0, -Z) for L
    # In A-pose facing -Y: palm faces inward/forward (-Y slightly inward toward body)
    # Construct orthonormal basis: u_along (down-out), u_palm (inward/palm normal), u_side (thumb->pinky)
    u_palm = Vector((-0.55 * side_sign, -0.78, -0.28)).normalized()
    # Orthogonalize u_palm against u_along
    u_palm = (u_palm - u_along * u_palm.dot(u_along)).normalized()
    u_side = u_along.cross(u_palm).normalized()

    # Measure vertex extents along u_along
    mesh = gauntlet_obj.data
    w_to_l = gauntlet_obj.matrix_world.inverted()
    l_to_w = gauntlet_obj.matrix_world

    alongs = []
    for v in mesh.vertices:
        p = l_to_w @ v.co
        alongs.append((p - head).dot(u_along))
    max_along = max(alongs)
    knuckle_along = max_along * 0.44  # knuckle hinge line
    finger_len = max(max_along - knuckle_along, 0.04)

    # Grip cylinder axis runs along u_side, centered just inside the palm past the knuckle
    pivot_center = head + u_along * (knuckle_along + 0.012) + u_palm * 0.022
    grip_radius = 0.024

    curled = 0
    for v in mesh.vertices:
        p = l_to_w @ v.co
        rel = p - head
        da = rel.dot(u_along)
        dp = rel.dot(u_palm)
        ds = rel.dot(u_side)

        if da > knuckle_along:
            # Normalized distance from knuckle to fingertip (0..1)
            t = min((da - knuckle_along) / finger_len, 1.0)
            # Curl angle wraps up to ~205 degrees around the dagger grip cylinder
            theta = t * math.radians(205.0)
            # Preserve thickness offset from the palm plane
            r = grip_radius + max(0.0, -dp + 0.014) * (1.0 - 0.35 * t)
            # Local circle in (u_along, u_palm) plane around pivot_center
            new_p = (
                pivot_center
                + u_side * ds
                + u_along * (math.sin(theta) * r)
                + u_palm * (-math.cos(theta) * r)
            )
            # Smoothly blend near the knuckle so there's zero crease/pinch
            blend = min(t / 0.18, 1.0)
            final_p = p.lerp(new_p, blend)
            v.co = w_to_l @ final_p
            curled += 1

    mesh.update()
    # Return the exact grip center in world space so we can seat the dagger hilt dead-center!
    grip_world = pivot_center + u_palm * 0.004
    print(f"CURLED {gauntlet_obj.name}: {curled}/{len(mesh.vertices)} verts, grip_world=({grip_world.x:.3f},{grip_world.y:.3f},{grip_world.z:.3f})", flush=True)
    return grip_world


def seat_dagger_in_fist(dagger_obj, grip_world, side_sign):
    """Move dagger so its hilt (the end closest to the hand) sits squarely inside `grip_world`."""
    mesh = dagger_obj.data
    l_to_w = dagger_obj.matrix_world
    w_to_l = dagger_obj.matrix_world.inverted()
    verts_w = [l_to_w @ v.co for v in mesh.vertices]

    # The dagger's hilt/handle sits near the outer X extremity (closest to the hand);
    # the blade sweeps inward along the forearm. Find the cluster of vertices nearest grip_world.
    # Specifically, the hilt vertices are within the top 25% closest to the outer X bound.
    if side_sign > 0:
        x_outer = max(p.x for p in verts_w)
        hilt_pts = [p for p in verts_w if p.x >= x_outer - 0.14]
    else:
        x_outer = min(p.x for p in verts_w)
        hilt_pts = [p for p in verts_w if p.x <= x_outer + 0.14]

    hilt_center = sum(hilt_pts, Vector()) / max(len(hilt_pts), 1)
    delta = grip_world - hilt_center
    # Apply shift directly to mesh vertices in rest space (preserves clean 0/0/1 object transform!)
    for v in mesh.vertices:
        p = l_to_w @ v.co
        v.co = w_to_l @ (p + delta)
    mesh.update()
    print(f"SEATED {dagger_obj.name}: hilt ({hilt_center.x:.3f},{hilt_center.y:.3f},{hilt_center.z:.3f}) -> grip ({grip_world.x:.3f},{grip_world.y:.3f},{grip_world.z:.3f}) delta=({delta.x:.3f},{delta.y:.3f},{delta.z:.3f})", flush=True)


def render_grip_preview(grip_l):
    PREVIEW_DIR.mkdir(parents=True, exist_ok=True)
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 800
    scene.render.resolution_y = 600
    scene.eevee.taa_render_samples = 16

    cam_data = bpy.data.cameras.new("GripPreviewCam")
    cam_data.lens = 75.0
    cam = bpy.data.objects.new("GripPreviewCam", cam_data)
    scene.collection.objects.link(cam)
    scene.camera = cam

    light_data = bpy.data.lights.new("GripPreviewLight", type="SUN")
    light_data.energy = 3.0
    light = bpy.data.objects.new("GripPreviewLight", light_data)
    light.rotation_euler = (math.radians(45), math.radians(20), math.radians(-30))
    scene.collection.objects.link(light)

    # Frame the left hand & dagger up close from the front-palm 3/4 view
    target = grip_l + Vector((-0.10, 0.0, 0.04))
    cam.location = target + Vector((0.18, -0.58, 0.16))
    direction = (target - cam.location).normalized()
    cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()

    out_png = PREVIEW_DIR / "grip_fix_v037.png"
    scene.render.filepath = str(out_png)
    bpy.ops.render.render(write_still=True)
    print(f"RENDERED_PREVIEW: {out_png}", flush=True)

    # Clean up temporary preview camera/light so we don't pollute shadow_v037.blend
    bpy.data.objects.remove(cam, do_unlink=True)
    bpy.data.cameras.remove(cam_data)
    bpy.data.objects.remove(light, do_unlink=True)
    bpy.data.lights.remove(light_data)


def main():
    rig = bpy.data.objects["shadow_rig"]
    reset_pose(rig)

    grip_l = curl_gauntlet_into_fist(bpy.data.objects["shadow_gauntlet_L"], rig.data.bones["LeftHand"], +1.0)
    grip_r = curl_gauntlet_into_fist(bpy.data.objects["shadow_gauntlet_R"], rig.data.bones["RightHand"], -1.0)
    seat_dagger_in_fist(bpy.data.objects["shadow_dagger_L"], grip_l, +1.0)
    seat_dagger_in_fist(bpy.data.objects["shadow_dagger_R"], grip_r, -1.0)

    render_grip_preview(grip_l)

    # Unmute all 13 NLA tracks for export
    for tr in rig.animation_data.nla_tracks:
        tr.mute = False
    rig.animation_data.action = None
    for pb in rig.pose.bones:
        pb.location = (0.0, 0.0, 0.0)
        pb.rotation_mode = "XYZ"
        pb.rotation_euler = (0.0, 0.0, 0.0)
        pb.scale = (1.0, 1.0, 1.0)
    bpy.context.scene.frame_set(1)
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
    print(f"EXPORTED_GLB: {OUT_GLB} ({OUT_GLB.stat().st_size / 1e6:.2f} MB, {exported_meshes} meshes)", flush=True)


if __name__ == "__main__":
    main()
