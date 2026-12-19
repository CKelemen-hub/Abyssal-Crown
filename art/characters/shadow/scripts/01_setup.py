"""Shadow Stage 2, step 01: scene setup.

Run on an empty scene:
  blender --background --factory-startup --python art/characters/shadow/scripts/01_setup.py
Saves shadow_v001.blend.

- metric units, 1 unit = 1 m
- collections from docs/asset-pipeline.md section 4
- the concept image as a reference plane in REF (beside the model, scaled so its
  crown-to-sole height matches 1.85 m)
- landmark guide lines in REF (heights from shadow-tech.md section 1.5)
"""

import bpy
import json
import sys
import pathlib

HERE = pathlib.Path(__file__).resolve()
ROOT = HERE.parents[4]
sys.path.insert(0, str(ROOT / "art" / "scripts"))
import blend_io as io  # noqa: E402

CID = "shadow"
LM = json.loads((HERE.parent / "landmarks.json").read_text(encoding="utf-8"))


def clear_scene():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for coll in (bpy.data.meshes, bpy.data.cameras, bpy.data.lights, bpy.data.materials):
        for d in list(coll):
            if d.users == 0:
                coll.remove(d)


def concept_plane():
    c = LM["concept"]
    img_path = ROOT / c["file"]
    w_px, h_px = c["size_px"]
    m_per_px = 1.85 / (c["soles_px_y"] - c["crown_px_y"])
    w, h = w_px * m_per_px, h_px * m_per_px
    # image row soles_px_y sits on the floor; face centre column at x = -1.7
    x_c = -1.7 + (w_px / 2 - c["face_centre_px_x"]) * m_per_px
    z_top = c["soles_px_y"] * m_per_px
    z_c = z_top - h / 2
    verts = [(-w / 2, 0, -h / 2), (w / 2, 0, -h / 2), (w / 2, 0, h / 2), (-w / 2, 0, h / 2)]
    obj = io.mesh_object("REF_concept", verts, [(0, 1, 2, 3)], "REF", smooth=False)
    obj.location = (x_c, 0.3, z_c)
    uv = obj.data.uv_layers.new(name="UVMap")
    for i, co in enumerate([(0, 0), (1, 0), (1, 1), (0, 1)]):
        uv.data[i].uv = co
    mat = bpy.data.materials.get("M_shadow_ref") or bpy.data.materials.new("M_shadow_ref")
    mat.use_nodes = True
    nt = mat.node_tree
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(str(img_path), check_existing=True)
    bsdf = nt.nodes.get("Principled BSDF")
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    nt.nodes.active = tex
    obj.data.materials.append(mat)
    return obj


def guides():
    for name, z in LM["landmarks"]:
        oname = "REF_guide_%s" % name.split(" (")[0].lower().replace(" ", "_")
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
    concept_plane()
    guides()
    io.save_next(CID, __file__, "setup: units, collections, concept plane, landmark guides")


main()
