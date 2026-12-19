"""Render Stage 4 shaded + textured + emissive previews in Blender 5.3 EEVEE.

Usage:
  blender --background art/characters/shadow/blender/shadow_v030.blend \
      --python art/characters/shadow/scripts/render_stage4_eevee.py -- \
      --out art/characters/shadow/previews --prefix stage4

Never saves the .blend. Uses the exact same camera framing as
art/scripts/render_previews.py (front, side, rear, tq, head_front, game)
with 3-point dark-fantasy studio lighting so obsidian armour, crimson piping,
painterly textures, and emissive eyes/emblem/blades read clearly.
"""

import bpy
import math
import sys
import pathlib

from mathutils import Vector

ROOT = pathlib.Path(__file__).resolve().parents[4]
BODY_RES = (1100, 1300)
BODY_SCALE = 2.2
BODY_ZC = 1.0


def parse_args():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    a = {"out": "art/characters/shadow/previews", "prefix": "stage4"}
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


def hide_refs():
    for o in bpy.data.objects:
        if o.get("no_preview", False) or any(c.name == "REF" for c in o.users_collection):
            o.hide_render = True
    ref = bpy.data.collections.get("REF")
    if ref:
        ref.hide_render = True


def setup_eevee(scene):
    # Blender 5.3 uses BLENDER_EEVEE (fallback BLENDER_EEVEE_NEXT if present)
    avail = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
    if "BLENDER_EEVEE" in avail:
        scene.render.engine = "BLENDER_EEVEE"
    elif "BLENDER_EEVEE_NEXT" in avail:
        scene.render.engine = "BLENDER_EEVEE_NEXT"
    else:
        scene.render.engine = "CYCLES"
    if hasattr(scene, "eevee"):
        scene.eevee.taa_render_samples = 32

    scene.view_settings.view_transform = "AgX" if "AgX" in [
        i.identifier for i in scene.view_settings.bl_rna.properties["view_transform"].enum_items
    ] else "Standard"
    scene.view_settings.look = "None"
    scene.view_settings.exposure = -0.15

    # Clean dark-slate studio background so obsidian armour + violet glow pop
    if scene.world is None:
        scene.world = bpy.data.worlds.new("Stage4World")
    w = scene.world
    w.use_nodes = True
    nt = w.node_tree
    nt.nodes.clear()
    bg = nt.nodes.new("ShaderNodeBackground")
    bg.inputs["Color"].default_value = (0.045, 0.052, 0.072, 1.0)
    bg.inputs["Strength"].default_value = 0.9
    out = nt.nodes.new("ShaderNodeOutputWorld")
    nt.links.new(bg.outputs["Background"], out.inputs["Surface"])

    scene.render.film_transparent = False
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGB"
    scene.render.resolution_percentage = 100


def add_studio_lights(scene):
    # Remove any old preview lights
    for o in list(bpy.data.objects):
        if o.name.startswith("S4_LIGHT_"):
            bpy.data.objects.remove(o, do_unlink=True)

    def area(name, loc, target, energy, color, size):
        ld = bpy.data.lights.new(name, type="AREA")
        ld.energy = energy
        ld.color = color
        ld.size = size
        lo = bpy.data.objects.new(name, ld)
        scene.collection.objects.link(lo)
        lo.location = Vector(loc)
        d = Vector(target) - Vector(loc)
        lo.rotation_mode = "QUATERNION"
        lo.rotation_quaternion = d.to_track_quat("-Z", "Y")
        return lo

    # Balanced studio key/fill so pale anime skin shows sculpted shading without blowing out
    area("S4_LIGHT_key", (-2.6, -3.2, 2.6), (0.0, 0.0, 1.15), 165.0, (0.98, 0.96, 1.0), 2.2)
    area("S4_LIGHT_fill", (3.0, -2.5, 1.8), (0.0, 0.0, 1.05), 85.0, (0.78, 0.80, 1.0), 2.8)
    # Cool-violet back rim lights separating dark hair & obsidian silhouette from dark bg
    area("S4_LIGHT_rim_L", (2.2, 3.0, 2.4), (0.0, 0.0, 1.25), 320.0, (0.76, 0.68, 1.0), 2.0)
    area("S4_LIGHT_rim_R", (-2.2, 3.0, 2.0), (0.0, 0.0, 1.10), 240.0, (0.70, 0.82, 1.0), 2.0)
    area("S4_LIGHT_top", (0.0, -1.0, 4.2), (0.0, 0.0, 1.2), 110.0, (0.90, 0.90, 1.0), 3.0)


def get_camera(scene):
    cam = bpy.data.objects.get("PREVIEW_CAM")
    if cam is None:
        cd = bpy.data.cameras.new("PREVIEW_CAM")
        cam = bpy.data.objects.new("PREVIEW_CAM", cd)
        scene.collection.objects.link(cam)
    scene.camera = cam
    cam.data.clip_start = 0.05
    cam.data.clip_end = 200.0
    return cam


def aim(cam, loc, target):
    cam.location = Vector(loc)
    d = Vector(target) - Vector(loc)
    cam.rotation_mode = "QUATERNION"
    cam.rotation_quaternion = d.to_track_quat("-Z", "Y")


def ortho(scene, cam, loc, target, scale, res):
    scene.render.resolution_x, scene.render.resolution_y = res
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = scale * max(res) / res[1]
    cam.data.sensor_fit = "AUTO"
    aim(cam, loc, target)


def render(scene, path):
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)
    print("RENDERED", path)


def main():
    a = parse_args()
    scene = bpy.context.scene
    hide_refs()
    setup_eevee(scene)
    add_studio_lights(scene)
    cam = get_camera(scene)
    out, pre = a["out"], a["prefix"]

    D = 12.0
    zc = BODY_ZC
    body_views = {
        "front": ((0, -D, zc), (0, 0, zc)),
        "rear":  ((0,  D, zc), (0, 0, zc)),
        "side":  ((D,  0, zc), (0, 0, zc)),
        "tq":    ((-D * 0.7071, -D * 0.7071, zc), (0, 0, zc)),
    }
    for v, (loc, tgt) in body_views.items():
        ortho(scene, cam, loc, tgt, BODY_SCALE, BODY_RES)
        render(scene, out / f"{pre}_{v}.png")

    # Head close-up (front) showing brows, crimson right eye, ringed violet left eye, crimson collar piping
    head_c = 1.725
    ortho(scene, cam, (0, -D, head_c), (0, 0, head_c), 0.48, (1000, 1000))
    render(scene, out / f"{pre}_head_front.png")

    # Game camera (55 deg down, 17 m away, cropped cleanly around the character at readable 1100x1100)
    scene.render.resolution_x, scene.render.resolution_y = (1100, 1100)
    cam.data.type = "PERSP"
    cam.data.sensor_fit = "VERTICAL"
    cam.data.angle_y = math.radians(10.5)  # zoomed cleanly onto character from exact game camera angle
    aim(cam, (0.0, -10.0, 15.0), (0.0, 0.0, 1.0))
    render(scene, out / f"{pre}_game.png")


if __name__ == "__main__":
    main()
