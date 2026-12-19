"""Spirit Companion (Seren) Stage 2, step 10: scene setup.

Run on an empty scene:
  blender --background --factory-startup --python art/characters/storm/scripts/10_spirit_setup.py
Saves art/characters/storm/blender/spirit_v001.blend.
"""

import bpy
import sys
import pathlib

HERE = pathlib.Path(__file__).resolve()
ROOT = HERE.parents[4]
sys.path.insert(0, str(ROOT / "art" / "scripts"))
sys.path.insert(0, str(HERE.parent))
import blend_io as io  # noqa: E402
import spirit_io as sio  # noqa: E402


def clear_scene():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for coll in (bpy.data.meshes, bpy.data.cameras, bpy.data.lights, bpy.data.materials):
        for d in list(coll):
            if d.users == 0:
                coll.remove(d)


def ref_plane():
    img_path = ROOT / "art/characters/storm/reference/stitch_storm_spirit_turnaround.jpg"
    if not img_path.exists():
        return None
    img = bpy.data.images.load(str(img_path), check_existing=True)
    w_px, h_px = img.size
    h = 1.95
    w = h * (w_px / max(h_px, 1))
    verts = [(-w / 2, 0, -h / 2), (w / 2, 0, -h / 2), (w / 2, 0, h / 2), (-w / 2, 0, h / 2)]
    obj = io.mesh_object("REF_spirit_turnaround", verts, [(0, 1, 2, 3)], "REF", smooth=False)
    obj.location = (-2.1, 0.5, h / 2)
    uv = obj.data.uv_layers.new(name="UVMap")
    for i, co in enumerate([(0, 0), (1, 0), (1, 1), (0, 1)]):
        uv.data[i].uv = co
    mat = bpy.data.materials.get("M_spirit_ref") or bpy.data.materials.new("M_spirit_ref")
    nt = mat.node_tree
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    bsdf = nt.nodes.get("Principled BSDF")
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    nt.nodes.active = tex
    obj.data.materials.append(mat)
    return obj


def main():
    clear_scene()
    io.scene_units_metric()
    for name in ["REF", "BODY", "HEAD", "OUTFIT", "ARMOUR", "ACCESSORIES", "SOCKETS", "RIG"]:
        io.ensure_collection(name)
    ref_plane()
    sio.save_spirit_next(__file__, "spirit setup: metric units, collections, Seren turnaround ref")


main()
