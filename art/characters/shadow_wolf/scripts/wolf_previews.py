"""Review previews for the Shadow Wolf (Workbench clay with ink outlines).

Adapted from art/scripts/render_previews.py (humanoid framing) for a quadruped.
Never saves the .blend.

  blender --background <file.blend> --python wolf_previews.py -- --prefix stage2_v001
      [--views front,rear,side,top,tq,tq_l,game] [--hide shadow_wolf_mane]
      [--compare 1]   side-by-side with the matching reference crop, plus an overlay
      [--focus x,y,z --fscale 0.5 --fname head --fviews side,front,tq]

Body views: orthographic, 2.0 m square frame, 500 px per metre, centred on the
origin horizontally and on z 0.85 (floor row 925). The game view copies the
game's FollowCamera (camera at (0, -10, 15) looking at (0, 0, 1), 40 degree
vertical field of view, 1600 x 900) with shadow's model (assets/characters/
shadow/shadow.glb, imported read-only, rest pose) standing 1.1 m to the wolf's left.
"""
import math
import pathlib
import sys

import bpy
import numpy as np
from mathutils import Vector

HERE = pathlib.Path(__file__).resolve().parent
CHAR = HERE.parent
ROOT = HERE.parents[3]
OUT = CHAR / "previews"
CROPS = CHAR / "reference" / "crops"
RES = 1000
SCALE = 2.0
ZC = 0.85
PPM = RES / SCALE
FLOOR_ROW = RES / 2 + ZC * PPM
BG = (0.80, 0.81, 0.83)
# Reference crops: metres per pixel, and the crop column of the origin (None = centre).
CROP_INFO = {"side": (0.0034, 287.5), "front": (0.0032, None), "rear": (0.0032, None),
             "top": (0.0032, None)}
CROP_FILE = {"side": "side", "front": "front", "rear": "back", "top": "top"}


def args():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    a = {"prefix": "preview", "views": "front,rear,side,top,tq", "hide": "", "compare": "0"}
    for i in range(0, len(argv) - 1, 2):
        a[argv[i].lstrip("-")] = argv[i + 1]
    a["views"] = [v for v in a["views"].split(",") if v]
    return a


OUTLINED = []


def prep(hide):
    prefixes = [p for p in hide.split(",") if p]
    ink = bpy.data.materials.new("PREV_ink")
    ink.diffuse_color = (0.035, 0.04, 0.055, 1.0)
    for o in bpy.data.objects:
        in_ref = any(c.name == "REF" for c in o.users_collection)
        if in_ref or o.get("no_preview") or any(o.name.startswith(p) for p in prefixes):
            o.hide_render = True
        if o.type != "MESH" or o.hide_render:
            continue
        col = tuple(o.get("preview_color", (0.7, 0.7, 0.7, 1.0)))
        o.color = col
        m = bpy.data.materials.new("PREV_" + o.name)
        m.diffuse_color = col
        o.data.materials.clear()
        o.data.materials.append(m)
        o.data.materials.append(ink)
        for p in o.data.polygons:
            p.material_index = 0
        if o.get("no_outline"):        # flame cards: no ink hull, like in the game
            continue
        sm = o.modifiers.new("PREV_outline", "SOLIDIFY")
        sm.use_flip_normals = True
        sm.offset = 1.0
        sm.use_rim = False
        sm.material_offset = 1
        OUTLINED.append(o)


def outline_px(px, ppm):
    for o in OUTLINED:
        o.modifiers["PREV_outline"].thickness = px / ppm


def clay(scene):
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.render_aa = "16"
    sh = scene.display.shading
    sh.light = "STUDIO"
    sh.color_type = "MATERIAL"
    sh.show_cavity = True
    sh.cavity_type = "BOTH"
    sh.show_specular_highlight = True
    sh.show_shadows = False
    sh.show_backface_culling = True
    sh.show_object_outline = False
    scene.view_settings.view_transform = "Standard"
    if scene.world is None:
        scene.world = bpy.data.worlds.new("PreviewWorld")
    scene.world.color = BG
    scene.render.film_transparent = False
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGB"
    scene.render.resolution_percentage = 100


def camera(scene):
    cam = bpy.data.objects.get("PREVIEW_CAM")
    if cam is None:
        cam = bpy.data.objects.new("PREVIEW_CAM", bpy.data.cameras.new("PREVIEW_CAM"))
        scene.collection.objects.link(cam)
    scene.camera = cam
    cam.data.clip_start = 0.05
    cam.data.clip_end = 200
    return cam


def aim(cam, loc, tgt):
    cam.location = Vector(loc)
    cam.rotation_mode = "QUATERNION"
    cam.rotation_quaternion = (Vector(tgt) - Vector(loc)).to_track_quat("-Z", "Y")


def render(scene, path):
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)
    print("RENDERED", path)


def load(path):
    img = bpy.data.images.load(str(path), check_existing=False)
    w, h = img.size
    px = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, img.channels)[::-1, :, :3].copy()
    bpy.data.images.remove(img)
    return px


def load_scaled(path, factor):
    img = bpy.data.images.load(str(path), check_existing=False)
    w, h = img.size
    img.scale(max(1, round(w * factor)), max(1, round(h * factor)))
    w, h = img.size
    px = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, img.channels)[::-1, :, :3].copy()
    bpy.data.images.remove(img)
    return px


def save(px, path):
    h, w = px.shape[:2]
    img = bpy.data.images.new("tmp_save", w, h, alpha=False)
    rgba = np.ones((h, w, 4), np.float32)
    rgba[:, :, :3] = px[::-1]
    img.pixels.foreach_set(rgba.ravel())
    img.filepath_raw = str(path)
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)
    print("SAVED", path)


def crop_ground_row(px):
    """Lowest row of the crop with figure pixels (differs from the corner colour)."""
    bg = px[:6, :6].reshape(-1, 3).mean(axis=0)
    rows = np.nonzero((np.linalg.norm(px - bg, axis=2) > 0.09).sum(axis=1) > 3)[0]
    return int(rows.max())


def compare(view, render_path, pre):
    """Crop at the render's scale beside the render; also a 50 % overlay."""
    mpp, ox = CROP_INFO[view]
    raw = load(CROPS / (CROP_FILE[view] + ".png"))
    k = mpp * PPM
    crop = load_scaled(CROPS / (CROP_FILE[view] + ".png"), k)
    ren = load(render_path)
    canvas = np.empty_like(ren)
    bgc = raw[:6, :6].reshape(-1, 3).mean(axis=0)
    canvas[:] = bgc
    ch, cw = crop.shape[:2]
    if view == "top":
        # crop row 308 (midway between the pauldrons and the hips in the top view)
        # goes to Y 0.05 (the same midpoint in the side view); the top view is
        # drawn a little longer through the torso than the side view
        top_row = int(round((RES / 2 - 0.05 * PPM) - 308 * k))
    else:
        top_row = int(round(FLOOR_ROW - crop_ground_row(raw) * k))
    left = int(round(RES / 2 - (ox if ox is not None else raw.shape[1] / 2) * k))
    y0, x0 = max(top_row, 0), max(left, 0)
    y1, x1 = min(top_row + ch, RES), min(left + cw, RES)
    canvas[y0:y1, x0:x1] = crop[y0 - top_row:y1 - top_row, x0 - left:x1 - left]
    save(np.concatenate([canvas, ren], axis=1), OUT / ("%s_vs_%s.png" % (pre, view)))
    model = np.linalg.norm(ren - ren[:4, :4].reshape(-1, 3).mean(axis=0), axis=2) > 0.04
    over = canvas.copy()
    over[model] = canvas[model] * 0.45 + ren[model] * 0.55
    save(over, OUT / ("%s_overlay_%s.png" % (pre, view)))


def game_view(scene, cam, pre):
    glb = ROOT / "assets" / "characters" / "shadow" / "shadow.glb"
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(glb))
    new = [o for o in bpy.data.objects if o not in before]
    roots = [o for o in new if o.parent is None]
    for o in roots:
        o.location.x += 1.1
    ink = bpy.data.materials.get("PREV_ink")
    for o in new:
        if o.type == "ARMATURE":
            o.data.pose_position = "REST"
            o.hide_render = True
        if o.type == "MESH":
            m = bpy.data.materials.new("PREV_shadow")
            m.diffuse_color = (0.74, 0.72, 0.70, 1.0)
            o.data.materials.clear()
            o.data.materials.append(m)
            o.data.materials.append(ink)
            for p in o.data.polygons:
                p.material_index = 0
            sm = o.modifiers.new("PREV_outline", "SOLIDIFY")
            sm.use_flip_normals = True
            sm.offset = 1.0
            sm.use_rim = False
            sm.material_offset = 1
            OUTLINED.append(o)
    bpy.context.view_layer.update()
    loc, tgt = (0.0, -10.0, 15.0), (0.0, 0.0, 1.0)
    ppm_game = 900 / (2 * math.tan(math.radians(20))) / math.dist(loc, (0, 0, 1))

    def persp(res):
        scene.render.resolution_x, scene.render.resolution_y = res
        cam.data.type = "PERSP"
        cam.data.sensor_fit = "VERTICAL"
        cam.data.angle_y = math.radians(40)
        aim(cam, loc, tgt)

    # real size (3 cm outline like the game), crop round both characters
    clay(scene)
    outline_px(0.03 * ppm_game, ppm_game)
    persp((1600, 900))
    full = OUT / ("%s_game_full.png" % pre)
    render(scene, full)
    px = load(full)
    ys, xs = np.nonzero(np.linalg.norm(px - px[:4, :4].reshape(-1, 3).mean(axis=0), axis=2) > 0.06)
    cx, cy = (xs.min() + xs.max()) // 2, (ys.min() + ys.max()) // 2
    half_w, half_h = 110, 80
    y0, y1, x0, x1 = cy - half_h, cy + half_h, cx - half_w, cx + half_w
    print("GAME bbox px", xs.min(), ys.min(), xs.max(), ys.max())
    small = px[y0:y1, x0:x1]
    save(np.repeat(np.repeat(small, 4, 0), 4, 1), OUT / ("%s_game_x4.png" % pre))
    full.unlink()
    # readable: same camera at 6x resolution, same crop
    k = 6
    outline_px(3.0, ppm_game * k)
    persp((1600 * k, 900 * k))
    r = scene.render
    r.use_border = True
    r.use_crop_to_border = True
    r.border_min_x, r.border_max_x = x0 / 1600, x1 / 1600
    r.border_min_y, r.border_max_y = 1 - y1 / 900, 1 - y0 / 900
    render(scene, OUT / ("%s_game.png" % pre))
    r.use_border = False
    r.use_crop_to_border = False


def main():
    a = args()
    OUT.mkdir(parents=True, exist_ok=True)
    scene = bpy.context.scene
    prep(a["hide"])
    clay(scene)
    cam = camera(scene)
    pre = a["prefix"]
    D = 12.0
    views = {
        "front": (0, -D, 0), "rear": (0, D, 0), "side": (D, 0, 0), "side_r": (-D, 0, 0),
        "tq": (-D * 0.7071, -D * 0.7071, 0), "tq_l": (D * 0.7071, -D * 0.7071, 0),
        "rear_tq": (D * 0.7071, D * 0.7071, 0),
    }
    for v in a["views"]:
        if v in views or v == "top":
            clay(scene)
            outline_px(2.2, PPM)
            scene.render.resolution_x = scene.render.resolution_y = RES
            cam.data.type = "ORTHO"
            cam.data.ortho_scale = SCALE
            if v == "top":
                aim(cam, (0, -0.0001, 12), (0, 0, 0))
            else:
                x, y, z = views[v]
                aim(cam, (x, y, ZC + z), (0, 0, ZC))
            path = OUT / ("%s_%s.png" % (pre, v))
            render(scene, path)
            if a["compare"] == "1" and v in CROP_INFO:
                compare(v, path, pre)
    if a.get("focus"):
        f = Vector([float(t) for t in a["focus"].split(",")])
        fs = float(a.get("fscale", 0.5))
        dirs = {"front": (0, -1, 0), "side": (1, 0, 0), "tq": (-0.7071, -0.7071, 0),
                "tq_l": (0.7071, -0.7071, 0), "top": (0, -0.0001, 1), "rear": (0, 1, 0),
                "below": (0, -0.3, -1)}
        for dv in a.get("fviews", "side,front,tq").split(","):
            d = Vector(dirs[dv]).normalized()
            clay(scene)
            outline_px(2.5, RES / fs)
            scene.render.resolution_x = scene.render.resolution_y = RES
            cam.data.type = "ORTHO"
            cam.data.ortho_scale = fs
            aim(cam, f + d * D, f)
            render(scene, OUT / ("%s_%s_%s.png" % (pre, a.get("fname", "focus"), dv)))
    if "game" in a["views"]:
        game_view(scene, cam, pre)


main()
