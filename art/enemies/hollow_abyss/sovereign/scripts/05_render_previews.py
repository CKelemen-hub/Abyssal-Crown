"""Render studio-lit EEVEE previews for The Hollow Sovereign:
- sovereign_front.png
- sovereign_tq.png
- sovereign_rear.png
- sovereign_game.png (55 deg top-down game camera)

Never modifies or saves the open .blend.
"""

import bpy
import math
import pathlib
from mathutils import Vector

ROOT = pathlib.Path(__file__).resolve().parents[5]
OUT_DIR = ROOT / "art" / "enemies" / "hollow_abyss" / "sovereign" / "previews"
OUT_DIR.mkdir(parents=True, exist_ok=True)


def aim(obj, loc, target):
    obj.location = Vector(loc)
    d = Vector(target) - Vector(loc)
    obj.rotation_mode = "QUATERNION"
    obj.rotation_quaternion = d.to_track_quat("-Z", "Y")


def main():
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "Standard"

    # Dark abyssal studio background so obsidian armour + spectral teal glow pop cleanly
    if scene.world is None:
        scene.world = bpy.data.worlds.new("SovereignPreviewWorld")
    scene.world.use_nodes = True
    bg = scene.world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.06, 0.08, 0.11, 1.0)
        bg.inputs["Strength"].default_value = 0.85

    # Remove any old preview lights/cam
    for name in ("PREV_Key", "PREV_Fill", "PREV_Rim", "PREV_CAM"):
        o = bpy.data.objects.get(name)
        if o:
            bpy.data.objects.remove(o, do_unlink=True)

    # 3-point dark-fantasy studio lighting scaled for a 2.45 m tall boss
    lights = [
        ("PREV_Key",  "AREA", (-3.2, -4.0, 3.8), (0, 0, 1.35), 420.0, (1.00, 0.97, 0.94)),
        ("PREV_Fill", "AREA", ( 3.4, -3.2, 2.4), (0, 0, 1.20), 210.0, (0.74, 0.88, 1.00)),
        ("PREV_Rim",  "AREA", ( 0.6,  4.2, 3.2), (0, 0, 1.45), 360.0, (0.52, 0.96, 0.90)),
    ]
    for name, ltype, loc, tgt, energy, col in lights:
        ld = bpy.data.lights.new(name, type=ltype)
        ld.energy = energy
        ld.color = col
        ld.size = 2.8
        lo = bpy.data.objects.new(name, ld)
        scene.collection.objects.link(lo)
        aim(lo, loc, tgt)

    cd = bpy.data.cameras.new("PREV_CAM")
    cam = bpy.data.objects.new("PREV_CAM", cd)
    scene.collection.objects.link(cam)
    scene.camera = cam

    # Ortho studio views (front, 3/4, rear) framed for 2.45 m boss
    scene.render.resolution_x = 960
    scene.render.resolution_y = 1200
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 2.85

    D = 9.0
    zc = 1.24
    ortho_views = {
        "sovereign_front.png": ((0.0, -D, zc), (0.0, 0.0, zc)),
        "sovereign_tq.png":    ((-D * 0.68, -D * 0.73, zc + 0.15), (0.0, 0.0, zc)),
        "sovereign_rear.png":  ((0.0,  D, zc), (0.0, 0.0, zc)),
    }
    for fname, (loc, tgt) in ortho_views.items():
        aim(cam, loc, tgt)
        out_path = OUT_DIR / fname
        scene.render.filepath = str(out_path)
        bpy.ops.render.render(write_still=True)
        print("RENDERED", out_path)

    # Top-down game camera (~55 deg pitch down, perspective, zoomed nicely on the boss)
    scene.render.resolution_x = 1024
    scene.render.resolution_y = 1024
    cam.data.type = "PERSP"
    cam.data.sensor_fit = "VERTICAL"
    cam.data.angle_y = math.radians(36.0)
    aim(cam, (0.0, -4.4, 6.2), (0.0, 0.0, 1.15))
    game_path = OUT_DIR / "sovereign_game.png"
    scene.render.filepath = str(game_path)
    bpy.ops.render.render(write_still=True)
    print("RENDERED", game_path)


if __name__ == "__main__":
    main()
