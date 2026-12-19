"""Render studio-lit EEVEE material/texture previews for Stage 4 inspection.

Usage:
  blender --background <file.blend> --python art/characters/storm/scripts/19_s4_render_textured.py -- \
      --out art/characters/storm/previews --prefix storm_stage4_mat
Never saves the .blend.
"""

import bpy
import math
import sys
import pathlib
from mathutils import Vector


def parse_args():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    a = {"out": None, "prefix": "stage4_mat"}
    i = 0
    while i < len(argv):
        a[argv[i].lstrip("-")] = argv[i + 1]
        i += 2
    out = pathlib.Path(a["out"])
    out.mkdir(parents=True, exist_ok=True)
    return out, a["prefix"]


def aim(obj, loc, target):
    obj.location = Vector(loc)
    d = Vector(target) - Vector(loc)
    obj.rotation_mode = "QUATERNION"
    obj.rotation_quaternion = d.to_track_quat("-Z", "Y")


def main():
    out, pre = parse_args()
    scene = bpy.context.scene
    # Hide REF objects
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

    # Dark studio background so glowing cyan dragon arm & spirit tail pop!
    if scene.world is None:
        scene.world = bpy.data.worlds.new("S4World")
    scene.world.use_nodes = True
    bg = scene.world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.09, 0.10, 0.13, 1.0)
        bg.inputs["Strength"].default_value = 0.7

    # 3-point studio lighting
    lights = [
        ("S4_Key", "AREA", (-2.6, -3.2, 3.0), (0, 0, 1.1), 240.0, (1.0, 0.97, 0.94)),
        ("S4_Fill", "AREA", (2.8, -2.5, 1.8), (0, 0, 1.0), 110.0, (0.78, 0.88, 1.0)),
        ("S4_Rim", "AREA", (0.5, 3.4, 2.5), (0, 0, 1.2), 180.0, (0.72, 0.94, 1.0)),
    ]
    for name, ltype, loc, tgt, energy, col in lights:
        ld = bpy.data.lights.new(name, type=ltype)
        ld.energy = energy
        ld.color = col
        ld.size = 2.2
        lo = bpy.data.objects.new(name, ld)
        scene.collection.objects.link(lo)
        aim(lo, loc, tgt)

    cd = bpy.data.cameras.new("S4_CAM")
    cam = bpy.data.objects.new("S4_CAM", cd)
    scene.collection.objects.link(cam)
    scene.camera = cam
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 2.25

    D = 8.0
    zc = 1.02
    views = {
        "front": ((0, -D, zc), (0, 0, zc)),
        "tq": ((-D * 0.7071, -D * 0.7071, zc), (0, 0, zc)),
        "rear": ((0, D, zc), (0, 0, zc)),
    }
    for v, (loc, tgt) in views.items():
        aim(cam, loc, tgt)
        path = out / ("%s_%s.png" % (pre, v))
        scene.render.filepath = str(path)
        bpy.ops.render.render(write_still=True)
        print("RENDERED MAT", path)


main()
