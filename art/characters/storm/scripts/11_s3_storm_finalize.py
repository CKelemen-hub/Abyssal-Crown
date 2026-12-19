"""Storm Stage 3, step 11: apply and clean all modifiers (cage == evaluated),
verify normals and transforms, and save storm_v011.blend.

Run on storm_v010.blend:
  blender --background art/characters/storm/blender/storm_v010.blend \
      --python art/characters/storm/scripts/11_s3_storm_finalize.py
Saves storm_v011.blend.
"""

import bpy
import bmesh
import sys
import pathlib

HERE = pathlib.Path(__file__).resolve()
ROOT = HERE.parents[4]
sys.path.insert(0, str(ROOT / "art" / "scripts"))
import blend_io as io  # noqa: E402

CID = "storm"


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
        # Ensure clean smooth shading & consistent outward normals
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(o.data)
        bm.free()
        for p in o.data.polygons:
            p.use_smooth = True
        o.data.update()


def main():
    io.check_opened_latest(CID)
    apply_all_modifiers()
    io.save_next(CID, __file__, "S3 finalize: applied all modifiers (cage == evaluated), cleaned normals")


main()
