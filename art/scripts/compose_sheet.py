"""Compose review sheets: images, labels, lines and boxes on one canvas.

Usage:
  blender --background --factory-startup --python art/scripts/compose_sheet.py -- <layout.json>

layout.json:
{
 "out": "art/characters/shadow/previews/stage2_sheet.png",
 "size": [2400, 1500],
 "bg": [0.07, 0.08, 0.10],
 "items": [
   {"type": "image", "path": "...png", "x": 10, "y": 10, "w": 500, "h": 600,
    "crop": [x0, y0, x1, y1]},                  # crop in source pixels, optional
   {"type": "text", "text": "Front", "x": 20, "y": 30, "size": 28,
    "color": [1, 1, 1], "align": "LEFT"},        # x, y = top-left of the text
   {"type": "rect", "x": 0, "y": 0, "w": 100, "h": 2, "color": [1, 0, 0]}
 ]
}
Coordinates are pixels from the top-left corner. Images keep their aspect if
only "w" or only "h" is given. The canvas is rendered as a flat Workbench scene
(an orthographic camera looking at image planes and text), so no extra Python
packages are needed.
"""

import bpy
import json
import sys
import pathlib

ROOT = pathlib.Path(__file__).resolve().parents[2]


def resolve(p):
    p = pathlib.Path(p)
    return p if p.is_absolute() else ROOT / p


def flat_mat(name, rgb, img=None):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*rgb[:3], 1.0)
    if img is not None:
        m.use_nodes = True
        nt = m.node_tree
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = img
        tex.interpolation = "Cubic"
        bsdf = nt.nodes.get("Principled BSDF")
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        nt.nodes.active = tex
    return m


def quad(name, x, y, w, h, z, H, mat, uv=(0, 0, 1, 1)):
    # canvas pixel (x, y) from top-left -> world (x, H - y)
    verts = [(x, H - y - h, z), (x + w, H - y - h, z), (x + w, H - y, z), (x, H - y, z)]
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], [(0, 1, 2, 3)])
    lay = me.uv_layers.new(name="UVMap")
    u0, v0, u1, v1 = uv
    for i, c in enumerate([(u0, v0), (u1, v0), (u1, v1), (u0, v1)]):
        lay.data[i].uv = c
    me.materials.append(mat)
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    return o


def main():
    argv = sys.argv[sys.argv.index("--") + 1:]
    spec = json.loads(resolve(argv[0]).read_text(encoding="utf-8"))
    W, H = spec["size"]
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.render.resolution_x, sc.render.resolution_y = W, H
    sc.render.resolution_percentage = 100
    sc.display.render_aa = "8"
    sh = sc.display.shading
    sh.light = "FLAT"
    sh.color_type = "TEXTURE"
    sh.show_cavity = False
    sh.show_object_outline = False
    sh.show_specular_highlight = False
    sh.show_shadows = False
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.look = "None"
    if sc.world is None:
        sc.world = bpy.data.worlds.new("SheetWorld")
    sc.world.color = tuple(spec.get("bg", [0.07, 0.08, 0.10]))
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGB"

    cd = bpy.data.cameras.new("SHEET_CAM")
    cd.type = "ORTHO"
    cd.ortho_scale = max(W, H)
    cam = bpy.data.objects.new("SHEET_CAM", cd)
    sc.collection.objects.link(cam)
    cam.location = (W / 2, H / 2, 100)
    cd.clip_start, cd.clip_end = 1, 1000
    sc.camera = cam

    z = 0.0
    for n, it in enumerate(spec["items"]):
        z += 0.01
        t = it["type"]
        if t == "image":
            img = bpy.data.images.load(str(resolve(it["path"])), check_existing=False)
            iw, ih = img.size
            x0, y0, x1, y1 = it.get("crop", [0, 0, iw, ih])
            cw, ch = x1 - x0, y1 - y0
            w, h = it.get("w"), it.get("h")
            if w and not h:
                h = w * ch / cw
            elif h and not w:
                w = h * cw / ch
            uv = (x0 / iw, 1 - y1 / ih, x1 / iw, 1 - y0 / ih)
            quad("img%03d" % n, it["x"], it["y"], w, h, z, H,
                 flat_mat("m%03d" % n, (1, 1, 1), img), uv)
        elif t == "rect":
            quad("rect%03d" % n, it["x"], it["y"], it["w"], it["h"], z, H,
                 flat_mat("m%03d" % n, it.get("color", [1, 1, 1])))
        elif t == "text":
            cu = bpy.data.curves.new("txt%03d" % n, "FONT")
            cu.body = it["text"]
            size = it.get("size", 24)
            cu.size = size
            cu.align_x = it.get("align", "LEFT")
            cu.align_y = "TOP"
            cu.space_line = it.get("line", 1.15)
            o = bpy.data.objects.new("txt%03d" % n, cu)
            o.location = (it["x"], H - it["y"], z + 5)
            cu.materials.append(flat_mat("m%03d" % n, it.get("color", [1, 1, 1])))
            sc.collection.objects.link(o)
    out = resolve(spec["out"])
    out.parent.mkdir(parents=True, exist_ok=True)
    sc.render.filepath = str(out)
    bpy.ops.render.render(write_still=True)
    print("SHEET", out)


main()
