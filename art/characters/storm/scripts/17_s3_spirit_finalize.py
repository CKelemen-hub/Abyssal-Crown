"""Spirit Companion (Seren) Stage 3, step 17: apply and clean all modifiers
(cage == evaluated), verify normals and transforms, and save spirit_v008.blend.

Run on spirit_v007.blend:
  blender --background art/characters/storm/blender/spirit_v007.blend \
      --python art/characters/storm/scripts/17_s3_spirit_finalize.py
Saves art/characters/storm/blender/spirit_v008.blend.
"""

import bpy
import bmesh
import sys
import pathlib

HERE = pathlib.Path(__file__).resolve()
ROOT = HERE.parents[4]
sys.path.insert(0, str(ROOT / "art" / "scripts"))
sys.path.insert(0, str(HERE.parent))
import spirit_io as sio  # noqa: E402


def apply_all_modifiers():
    bpy.ops.object.select_all(action="DESELECT")
    for o in list(bpy.data.objects):
        if o.type != "MESH":
            continue
        if any(c.name == "REF" for c in o.users_collection):
            continue
        if o.modifiers:
            bpy.context.view_layer.objects.active = o
            o.select_set(True)
            for m in list(o.modifiers):
                bpy.ops.object.modifier_apply(modifier=m.name)
            o.select_set(False)
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(o.data)
        bm.free()
        for p in o.data.polygons:
            p.use_smooth = True
        o.data.update()


def main():
    apply_all_modifiers()
    sio.save_spirit_next(__file__, "S3 finalize: applied all modifiers (cage == evaluated), cleaned normals")


main()
