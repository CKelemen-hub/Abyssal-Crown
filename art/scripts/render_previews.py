"""Render review previews of the open .blend (Workbench, clay look).

Usage (from the project folder):
  blender --background <file.blend> --python art/scripts/render_previews.py -- \
      --out art/characters/shadow/previews --prefix stage2_v006 \
      [--views front,side,rear,tq,tq_l,top,game,game_small,silhouette,head_front,head_tq,chart] \
      [--landmarks art/characters/shadow/scripts/landmarks.json] \
      [--hide shadow_hair,shadow_collar]

Head views: head_front, head_tq, head_tq_l, head_side, head_rear, head_top
(0.5 m frame centred at 1.765 m).

Never saves the .blend. Objects in the REF collection and objects with a custom
property "no_preview" are hidden, and so are objects whose names start with
any prefix given in --hide. Colours: custom property "preview_color"
(RGBA) on the object, else a default per collection.

Body views (front, side, rear, tq, tq_l, chart) all share one scale, written
to <prefix>_views.json so other scripts can line images up (pixels per metre,
image row of the floor).

Game views copy the game's FollowCamera: camera at focus + (0, 15, 10) in Godot
axes (Y up), looking at focus + 1 m, vertical field of view 40 degrees, in a
1600 x 900 window. In Blender axes the character faces -Y, so the camera sits
at (0, -10, 15) looking at (0, 0, 1).
"""

import bpy
import json
import math
import os
import sys
import pathlib

import numpy as np
from mathutils import Vector

ROOT = pathlib.Path(__file__).resolve().parents[2]

BODY_RES = (1100, 1300)
BODY_SCALE = 2.2        # metres covered by the image height
BODY_ZC = 1.0           # height of the image centre
BG = (0.80, 0.81, 0.83)

COLLECTION_COLORS = {
    "BODY": (0.78, 0.76, 0.74, 1.0),
    "HEAD": (0.78, 0.76, 0.74, 1.0),
    "OUTFIT": (0.52, 0.52, 0.55, 1.0),
    "ARMOUR": (0.46, 0.46, 0.50, 1.0),
    "ACCESSORIES": (0.50, 0.50, 0.52, 1.0),
    "WEAPONS": (0.50, 0.55, 0.62, 1.0),
}


def parse_args():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    a = {"out": None, "prefix": "preview", "views": "front,side,rear,tq,game,game_small",
         "landmarks": None}
    i = 0
    while i < len(argv):
        k = argv[i].lstrip("-")
        a[k] = argv[i + 1]
        i += 2
    if a["out"] is None:
        raise SystemExit("--out is required")
    out = pathlib.Path(a["out"])
    if not out.is_absolute():
        out = ROOT / out
    out.mkdir(parents=True, exist_ok=True)
    a["out"] = out
    a["views"] = [v.strip() for v in a["views"].split(",") if v.strip()]
    return a


# ------------------------------------------------------------------ scene prep

def hide_reference_objects(prefixes=()):
    for o in bpy.data.objects:
        hide = o.get("no_preview", False) or any(c.name == "REF" for c in o.users_collection)
        hide = hide or any(o.name.startswith(p) for p in prefixes if p)
        o.hide_render = bool(hide) or o.hide_render
    ref = bpy.data.collections.get("REF")
    if ref:
        ref.hide_render = True


def apply_colors():
    for o in bpy.data.objects:
        if o.type not in {"MESH", "CURVE", "FONT", "SURFACE"}:
            continue
        col = o.get("preview_color")
        if col is None:
            col = (0.7, 0.7, 0.7, 1.0)
            for c in o.users_collection:
                if c.name in COLLECTION_COLORS:
                    col = COLLECTION_COLORS[c.name]
        o.color = tuple(col)


OUTLINE_OBJS = []


def add_outlines():
    """Temporary inverted-hull outline (like the game's), via material colours.

    Every visible mesh gets two temporary materials (its preview colour and ink)
    and a flipped solidify modifier using the ink. Backface culling hides the
    hull's near side, so only a rim shows round each silhouette. The .blend is
    never saved, so the real materials are untouched on disk.
    """
    ink = bpy.data.materials.new("PREV_ink")
    ink.diffuse_color = (0.035, 0.04, 0.055, 1.0)
    for o in bpy.data.objects:
        if o.type != "MESH" or o.hide_render:
            continue
        col = bpy.data.materials.new("PREV_col_" + o.name)
        col.diffuse_color = tuple(o.color)
        o.data.materials.clear()
        o.data.materials.append(col)
        o.data.materials.append(ink)
        for p in o.data.polygons:
            p.material_index = 0
        m = o.modifiers.new("PREV_outline", "SOLIDIFY")
        m.use_flip_normals = True
        m.offset = 1.0
        m.use_even_offset = False
        m.use_rim = False
        m.material_offset = 1
        m.thickness = 0.004
        OUTLINE_OBJS.append(o)


def set_outline_px(px, px_per_m):
    t = px / max(px_per_m, 1e-6)
    for o in OUTLINE_OBJS:
        m = o.modifiers.get("PREV_outline")
        if m:
            m.thickness = t * float(o.get("outline_scale", 1.0))


def setup_clay(scene):
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.render_aa = "16"
    sh = scene.display.shading
    sh.light = "STUDIO"
    sh.color_type = "MATERIAL" if OUTLINE_OBJS else "OBJECT"
    sh.show_cavity = True
    sh.cavity_type = "BOTH"
    sh.cavity_ridge_factor = 1.0
    sh.cavity_valley_factor = 1.5
    sh.curvature_ridge_factor = 1.0
    sh.curvature_valley_factor = 1.2
    sh.show_object_outline = False
    sh.show_specular_highlight = True
    sh.show_shadows = False
    sh.show_backface_culling = bool(OUTLINE_OBJS)
    sh.show_xray = False
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    if scene.world is None:
        scene.world = bpy.data.worlds.new("PreviewWorld")
    scene.world.color = BG
    scene.render.film_transparent = False
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGB"
    scene.render.resolution_percentage = 100


def setup_silhouette(scene):
    setup_clay(scene)
    set_outline_px(0.0, 1.0)
    sh = scene.display.shading
    sh.show_backface_culling = False
    sh.light = "FLAT"
    sh.color_type = "SINGLE"
    sh.single_color = (0.035, 0.04, 0.06)
    sh.show_cavity = False
    sh.show_object_outline = False
    sh.show_specular_highlight = False
    scene.world.color = (0.86, 0.87, 0.89)


def get_camera(scene):
    cam = bpy.data.objects.get("PREVIEW_CAM")
    if cam is None:
        cd = bpy.data.cameras.new("PREVIEW_CAM")
        cam = bpy.data.objects.new("PREVIEW_CAM", cd)
        scene.collection.objects.link(cam)
    scene.camera = cam
    cam.data.clip_start = 0.05
    cam.data.clip_end = 200.0
    cam.data.shift_x = 0.0
    cam.data.shift_y = 0.0
    return cam


def aim(cam, loc, target):
    cam.location = Vector(loc)
    d = Vector(target) - Vector(loc)
    cam.rotation_mode = "QUATERNION"
    cam.rotation_quaternion = d.to_track_quat("-Z", "Y")


def ortho(scene, cam, loc, target, scale, res):
    scene.render.resolution_x, scene.render.resolution_y = res
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = scale * max(res) / res[1]  # scale = metres of image height
    cam.data.sensor_fit = "AUTO"
    aim(cam, loc, target)


def render(scene, path):
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)
    print("RENDERED", path)


# ------------------------------------------------------------ image utilities

def load_pixels(path):
    img = bpy.data.images.load(str(path), check_existing=False)
    w, h = img.size
    px = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)
    bpy.data.images.remove(img)
    return px[::-1]  # row 0 = top


def save_pixels(px, path):
    h, w = px.shape[:2]
    img = bpy.data.images.new("tmp_save", w, h, alpha=False)
    img.pixels[:] = px[::-1].astype(np.float32).ravel()
    img.filepath_raw = str(path)
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)


def dark_bbox(px, thresh=0.3):
    lum = px[..., :3].mean(axis=2)
    ys, xs = np.where(lum < thresh)
    if len(ys) == 0:
        return None
    return xs.min(), ys.min(), xs.max(), ys.max()


# ------------------------------------------------------------------- the chart

def add_chart_props(scene, landmarks):
    """Temporary capsule, landmark lines and labels for the height chart."""
    made = []

    def colored(obj, rgba):
        obj.color = rgba
        mat = bpy.data.materials.new("PREV_chart_" + obj.name)
        mat.diffuse_color = rgba
        obj.data.materials.append(mat)
        scene.collection.objects.link(obj)
        made.append(obj)
        return obj

    # collision capsule beside the model: 1.8 m tall, radius 0.4
    import bmesh
    bm = bmesh.new()
    r, h = 0.4, 1.8
    segs, rings = 32, 8
    verts = []
    prof = []
    for i in range(rings + 1):
        a = -math.pi / 2 + (math.pi / 2) * i / rings
        prof.append((r * math.cos(a), r + r * math.sin(a)))
    for i in range(rings + 1):
        a = (math.pi / 2) * i / rings
        prof.append((r * math.cos(a), h - r + r * math.sin(a)))
    ring_v = []
    for (pr, pz) in prof:
        rv = []
        for s in range(segs):
            t = 2 * math.pi * s / segs
            rv.append(bm.verts.new((pr * math.cos(t), pr * math.sin(t), pz)))
        ring_v.append(rv)
    for i in range(len(ring_v) - 1):
        for s in range(segs):
            a, b = ring_v[i][s], ring_v[i][(s + 1) % segs]
            c, d = ring_v[i + 1][(s + 1) % segs], ring_v[i + 1][s]
            if len({a, b, c, d}) == 4:
                try:
                    bm.faces.new((a, b, c, d))
                except ValueError:
                    pass
    me = bpy.data.meshes.new("CHART_capsule")
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    cap = bpy.data.objects.new("CHART_capsule", me)
    cap.location = (1.15, 0.0, 0.0)
    colored(cap, (0.55, 0.70, 0.85, 1.0))

    def bar(name, x0, x1, z, thick, rgba):
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        me = bpy.data.meshes.new(name)
        bm.to_mesh(me)
        bm.free()
        o = bpy.data.objects.new(name, me)
        o.scale = ((x1 - x0), 0.002, thick)
        o.location = ((x0 + x1) / 2, -0.9, z)
        return colored(o, rgba)

    def label(name, text, x, z, size, rgba, align="LEFT"):
        cu = bpy.data.curves.new(name, "FONT")
        cu.body = text
        cu.size = size
        cu.align_x = align
        cu.align_y = "CENTER"
        o = bpy.data.objects.new(name, cu)
        o.location = (x, -0.95, z)
        o.rotation_euler = (math.pi / 2, 0, 0)
        return colored(o, rgba)

    x0, x1 = -0.95, 1.75
    for i, (name, z) in enumerate(landmarks):
        rgba = (0.85, 0.25, 0.30, 1.0) if i % 2 == 0 else (0.15, 0.45, 0.75, 1.0)
        bar("CHART_line_%02d" % i, x0, x1, z, 0.0025, rgba)
        label("CHART_lbl_%02d" % i, "%s  %.3f m" % (name, z), x1 + 0.03, z, 0.034, rgba)
    # ruler every 10 cm on the left
    for k in range(0, 21):
        z = k * 0.1
        bar("CHART_tick_%02d" % k, -1.12, -1.02 if k % 5 else -0.98, z, 0.003,
            (0.1, 0.1, 0.12, 1.0))
        if k % 5 == 0:
            label("CHART_tl_%02d" % k, "%.1f" % z, -1.14, z, 0.035, (0.1, 0.1, 0.12, 1.0),
                  align="RIGHT")
    label("CHART_cap_lbl", "collision capsule\n1.8 m, r 0.4 m", 1.15, 1.92, 0.04,
          (0.15, 0.30, 0.50, 1.0), align="CENTER")
    return made


# ---------------------------------------------------------------------- main

def main():
    a = parse_args()
    scene = bpy.context.scene
    hide_reference_objects([p.strip() for p in a.get("hide", "").split(",")])
    apply_colors()
    if a.get("outline", "1") != "0":
        add_outlines()
    setup_clay(scene)
    cam = get_camera(scene)
    out, pre = a["out"], a["prefix"]
    ppm_body = BODY_RES[1] / BODY_SCALE
    meta = {"body_res": BODY_RES, "body_scale_m": BODY_SCALE, "body_zc": BODY_ZC,
            "px_per_m": ppm_body,
            "floor_row": BODY_RES[1] / 2 + BODY_ZC * ppm_body}
    zc = BODY_ZC
    D = 12.0
    views = a["views"]

    body_views = {
        "front": ((0, -D, zc), (0, 0, zc)),
        "rear": ((0, D, zc), (0, 0, zc)),
        "side": ((D, 0, zc), (0, 0, zc)),            # his left side
        "side_r": ((-D, 0, zc), (0, 0, zc)),         # his right side
        "tq": ((-D * 0.7071, -D * 0.7071, zc), (0, 0, zc)),   # front three-quarter, his right
        "tq_l": ((D * 0.7071, -D * 0.7071, zc), (0, 0, zc)),  # front three-quarter, his left
    }
    for v in views:
        if v in body_views:
            setup_clay(scene)
            set_outline_px(2.2, ppm_body)
            loc, tgt = body_views[v]
            ortho(scene, cam, loc, tgt, BODY_SCALE, BODY_RES)
            render(scene, out / ("%s_%s.png" % (pre, v)))

    if "top" in views:
        setup_clay(scene)
        set_outline_px(2.2, 1000 / 1.6)
        ortho(scene, cam, (0, -0.0001, 12), (0, 0, 0), 1.6, (1000, 1000))
        render(scene, out / ("%s_top.png" % pre))

    head_c = 1.765
    head_views = {
        "head_front": (0, -D, 0),
        "head_tq": (-D * 0.7071, -D * 0.7071, 0),
        "head_side": (D, 0, 0),
        "head_side_r": (-D, 0, 0),
        "head_tq_l": (D * 0.7071, -D * 0.7071, 0),
        "head_rear": (0, D, 0),
        "head_rear_tq": (-D * 0.7071, D * 0.7071, 0),
        "head_top": (0, -0.0001, D),
    }
    for v, (x, y, z) in head_views.items():
        if v in views:
            setup_clay(scene)
            set_outline_px(3.0, 1000 / 0.5)
            ortho(scene, cam, (x, y, head_c + z), (0, 0, head_c), 0.50, (1000, 1000))
            render(scene, out / ("%s_%s.png" % (pre, v)))

    # close-ups round any point: --focus x,y,z --fscale 0.4 --fname hand_R
    # views: <fname>_front, _tq (his right), _tq_l, _side, _rear, _top, _below
    if a.get("focus"):
        fx, fy, fz = [float(v) for v in a["focus"].split(",")]
        fs = float(a.get("fscale", 0.4))
        fn = a.get("fname", "focus")
        dirs = {"front": (0, -1, 0), "tq": (-0.7071, -0.7071, 0), "tq_l": (0.7071, -0.7071, 0),
                "side": (1, 0, 0), "side_r": (-1, 0, 0), "rear": (0, 1, 0),
                "top": (0.0, -0.0001, 1), "below": (0.0, -0.3, -1)}
        for dv in a.get("fviews", "front,tq,top").split(","):
            d = Vector(dirs[dv]).normalized()
            setup_clay(scene)
            set_outline_px(2.5, 1000 / fs)
            ortho(scene, cam, (fx + d.x * D, fy + d.y * D, fz + d.z * D), (fx, fy, fz), fs, (1000, 1000))
            render(scene, out / ("%s_%s_%s.png" % (pre, fn, dv)))

    game_loc, game_tgt = (0.0, -10.0, 15.0), (0.0, 0.0, 1.0)
    game_dist = math.dist(game_loc, (0.0, 0.0, 1.0))
    ppm_game = 900 / (2 * math.tan(math.radians(20.0))) / game_dist
    meta["game_px_per_m"] = ppm_game

    def game_cam(res):
        scene.render.resolution_x, scene.render.resolution_y = res
        cam.data.type = "PERSP"
        cam.data.sensor_fit = "VERTICAL"
        cam.data.angle_y = math.radians(40.0)
        aim(cam, game_loc, game_tgt)

    if "game" in views or "game_small" in views or "silhouette" in views:
        # real size: full 1600 x 900 frame, silhouette to measure the height
        setup_silhouette(scene)
        game_cam((1600, 900))
        sil = out / ("%s_game_full_silhouette.png" % pre)
        render(scene, sil)
        px = load_pixels(sil)
        bb = dark_bbox(px)
        os.remove(sil)
        meta["game_bbox_px"] = [int(b) for b in bb] if bb else None
        meta["game_height_px"] = int(bb[3] - bb[1] + 1) if bb else 0
        print("GAME HEIGHT PX", meta["game_height_px"])
        cx, cy = (bb[0] + bb[2]) // 2, (bb[1] + bb[3]) // 2
        half = 110
        y0, y1 = max(cy - half, 0), min(cy + half, 900)
        x0, x1 = max(cx - half, 0), min(cx + half, 1600)
        if "silhouette" in views:
            save_pixels(np.repeat(np.repeat(px[y0:y1, x0:x1], 3, 0), 3, 1),
                        out / ("%s_game_silhouette_x3.png" % pre))
            ortho(scene, cam, (0, -D, zc), (0, 0, zc), BODY_SCALE, BODY_RES)
            render(scene, out / ("%s_front_silhouette.png" % pre))
        if "game_small" in views:
            # the game's real outline: 3 cm inverted hull
            setup_clay(scene)
            set_outline_px(0.03 * ppm_game, ppm_game)
            game_cam((1600, 900))
            full = out / ("%s_game_full.png" % pre)
            render(scene, full)
            px = load_pixels(full)
            save_pixels(px[y0:y1, x0:x1], out / ("%s_game_small.png" % pre))
            save_pixels(np.repeat(np.repeat(px[y0:y1, x0:x1], 4, 0), 4, 1),
                        out / ("%s_game_small_x4.png" % pre))
        if "game" in views:
            # readable size: same camera, 6x resolution, cropped round the character
            setup_clay(scene)
            k = 6
            set_outline_px(3.0, ppm_game * k)
            game_cam((1600 * k, 900 * k))
            r = scene.render
            r.use_border = True
            r.use_crop_to_border = True
            r.border_min_x = x0 / 1600.0
            r.border_max_x = x1 / 1600.0
            r.border_min_y = 1.0 - y1 / 900.0
            r.border_max_y = 1.0 - y0 / 900.0
            render(scene, out / ("%s_game.png" % pre))
            r.use_border = False
            r.use_crop_to_border = False

    if "chart" in views:
        setup_clay(scene)
        set_outline_px(2.2, ppm_body)
        lm = []
        if a["landmarks"]:
            p = pathlib.Path(a["landmarks"])
            if not p.is_absolute():
                p = ROOT / p
            lm = json.loads(p.read_text(encoding="utf-8"))["landmarks"]
        made = add_chart_props(scene, lm)
        res = (2000, 1300)
        ortho(scene, cam, (0.55, -D, zc), (0.55, 0, zc), BODY_SCALE, res)
        render(scene, out / ("%s_chart.png" % pre))
        for o in made:
            bpy.data.objects.remove(o, do_unlink=True)
        meta["chart_res"] = res
        meta["chart_center_x_m"] = 0.55

    (out / ("%s_views.json" % pre)).write_text(json.dumps(meta, indent=1), encoding="utf-8")


main()
