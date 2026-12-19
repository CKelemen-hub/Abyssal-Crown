"""Storm Stage 2, step 01: scene setup.

Run on an empty scene:
  blender --background --factory-startup --python art/characters/storm/scripts/01_setup.py
Saves storm_v001.blend.

- metric units, 1 unit = 1 m
- collections from docs/asset-pipeline.md section 4
- turnaround reference plane in REF
- landmark guide lines in REF (1.85 m crown to sole, matching shadow)
"""

import bpy
import json
import sys
import pathlib

HERE = pathlib.Path(__file__).resolve()
ROOT = HERE.parents[4]
sys.path.insert(0, str(ROOT / "art" / "scripts"))
import blend_io as io  # noqa: E402

CID = "storm"
LM = json.loads((HERE.parent / "landmarks.json").read_text(encoding="utf-8"))


def clear_scene():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for coll in (bpy.data.meshes, bpy.data.cameras, bpy.data.lights, bpy.data.materials):
        for d in list(coll):
            if d.users == 0:
                coll.remove(d)


def ref_plane():
    img_path = ROOT / LM["concept"]["file"]
    if not img_path.exists():
        print("note: reference image not found:", img_path)
        return None
    img = bpy.data.images.load(str(img_path), check_existing=True)
    w_px, h_px = img.size
    h = 2.05
    w = h * (w_px / max(h_px, 1))
    verts = [(-w / 2, 0, -h / 2), (w / 2, 0, -h / 2), (w / 2, 0, h / 2), (-w / 2, 0, h / 2)]
    obj = io.mesh_object("REF_turnaround", verts, [(0, 1, 2, 3)], "REF", smooth=False)
    obj.location = (-2.2, 0.5, h / 2 - 0.05)
    uv = obj.data.uv_layers.new(name="UVMap")
    for i, co in enumerate([(0, 0), (1, 0), (1, 1), (0, 1)]):
        uv.data[i].uv = co
    mat = bpy.data.materials.get("M_storm_ref") or bpy.data.materials.new("M_storm_ref")
    mat.use_nodes = True
    nt = mat.node_tree
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    bsdf = nt.nodes.get("Principled BSDF")
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    nt.nodes.active = tex
    obj.data.materials.append(mat)
    return obj


def guides():
    for name, z in LM["landmarks"]:
        oname = "REF_guide_%s" % name.split(" /")[0].lower().replace(" ", "_")
        verts = [(-0.9, 0, z), (0.9, 0, z)]
        me = bpy.data.meshes.new(oname)
        me.from_pydata(verts, [(0, 1)], [])
        o = bpy.data.objects.new(oname, me)
        io.ensure_collection("REF").objects.link(o)


def main():
    clear_scene()
    io.scene_units_metric()
    for name in ["REF", "BODY", "HEAD", "OUTFIT", "ARMOUR", "ACCESSORIES", "WEAPONS",
                 "SOCKETS", "RIG"]:
        io.ensure_collection(name)
    ref_plane()
    guides()
    io.save_next(CID, __file__, "setup: metric units, collections, turnaround ref, landmark guides")


main()
