"""Export Poly Haven 4K Blossom Tree & Moon Rocks as game-ready 1K-textured GLBs
for Blossom Pond:
  - assets/environment/blossom_pond/models/blossom_tree.glb  (7.8 m tall, pink blossoms!)
  - assets/environment/blossom_pond/models/moon_rock_01.glb  (unit 1.0 m normalized)
  - assets/environment/blossom_pond/models/moon_rock_06.glb  (unit 1.0 m normalized)

Run via Blender 5.3:
    blender --background --factory-startup --python tools/export_blossom_assets.py
"""
import os
import bpy
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
EXT = os.path.join(ROOT, "art", "asset_packs", "nature", "extracted")
OUT = os.path.join(ROOT, "assets", "environment", "blossom_pond", "models")
os.makedirs(OUT, exist_ok=True)


def normalize_and_export(blend_path: str, glb_name: str, target_height: float,
                         tint_blossom: bool = False, rock_darken: bool = False) -> None:
    bpy.ops.wm.open_mainfile(filepath=blend_path)
    # Remove any cameras/lights/empties that shouldn't ship in the prop GLB.
    for obj in list(bpy.data.objects):
        if obj.type not in ("MESH",):
            bpy.data.objects.remove(obj, do_unlink=True)

    meshes = [o for o in bpy.context.view_layer.objects if o.type == "MESH" and not o.hide_viewport and not o.hide_render]
    if not meshes:
        meshes = [o for o in bpy.context.view_layer.objects if o.type == "MESH"]
    if not meshes:
        raise RuntimeError(f"No visible meshes found in {blend_path}")

    # Convert linked images & resize to 1024px so GLB is crisp and fast in Godot.
    for img in bpy.data.images:
        if img.size[0] > 1024 or img.size[1] > 1024:
            try:
                img.scale(1024, 1024)
            except Exception:
                pass

    # Material tuning for Blossom Pond's twilight dark-fantasy anime palette.
    for mat in bpy.data.materials:
        if not mat.node_tree:
            continue
        mlow = mat.name.lower()
        bsdf = next((n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if not bsdf:
            continue
        if tint_blossom and ("leaf" in mlow or "leaves" in mlow or "foliage" in mlow or "blossom" in mlow):
            # Replace/tint leaf color to soft luminous cherry-blossom pink!
            nt = mat.node_tree
            inp = bsdf.inputs["Base Color"]
            if inp.is_linked:
                src_sock = inp.links[0].from_socket
                nt.links.remove(inp.links[0])
                mix = nt.nodes.new("ShaderNodeMix")
                mix.data_type = "RGBA"
                mix.blend_type = "MIX"
                mix.inputs["Factor"].default_value = 0.78
                mix.inputs["B"].default_value = (1.0, 0.56, 0.78, 1.0)
                nt.links.new(src_sock, mix.inputs["A"])
                nt.links.new(mix.outputs["Result"], inp)
            else:
                inp.default_value = (1.0, 0.58, 0.78, 1.0)
            bsdf.inputs["Emission Color"].default_value = (1.0, 0.45, 0.72, 1.0)
            bsdf.inputs["Emission Strength"].default_value = 0.35
            bsdf.inputs["Roughness"].default_value = 0.65
            mat.blend_method = "CLIP" if hasattr(mat, "blend_method") else "HASHED"
        elif rock_darken:
            nt = mat.node_tree
            inp = bsdf.inputs["Base Color"]
            if inp.is_linked:
                src_sock = inp.links[0].from_socket
                nt.links.remove(inp.links[0])
                mix = nt.nodes.new("ShaderNodeMix")
                mix.data_type = "RGBA"
                mix.blend_type = "MULTIPLY"
                mix.inputs["Factor"].default_value = 0.85
                mix.inputs["B"].default_value = (0.38, 0.48, 0.52, 1.0)
                nt.links.new(src_sock, mix.inputs["A"])
                nt.links.new(mix.outputs["Result"], inp)

    # Compute world-space bounding box across all meshes.
    min_co = Vector((1e9, 1e9, 1e9))
    max_co = Vector((-1e9, -1e9, -1e9))
    bpy.context.view_layer.update()
    for o in meshes:
        for corner in o.bound_box:
            wc = o.matrix_world @ Vector(corner)
            min_co.x = min(min_co.x, wc.x)
            min_co.y = min(min_co.y, wc.y)
            min_co.z = min(min_co.z, wc.z)
            max_co.x = max(max_co.x, wc.x)
            max_co.y = max(max_co.y, wc.y)
            max_co.z = max(max_co.z, wc.z)

    size = max_co - min_co
    cx = (min_co.x + max_co.x) * 0.5
    cy = (min_co.y + max_co.y) * 0.5
    cz = min_co.z
    scale_factor = target_height / max(size.z, 0.001)

    # Parent to a clean root, recenter at ground (0,0,0), and scale uniformly.
    root = bpy.data.objects.new(os.path.splitext(glb_name)[0], None)
    bpy.context.collection.objects.link(root)
    for o in meshes:
        o.location -= Vector((cx, cy, cz))
        o.parent = root
    root.scale = (scale_factor, scale_factor, scale_factor)
    bpy.context.view_layer.update()

    # Apply transforms cleanly & export GLB.
    bpy.ops.object.select_all(action="DESELECT")
    root.select_set(True)
    for o in meshes:
        o.select_set(True)
    dst = os.path.join(OUT, glb_name)
    bpy.ops.export_scene.gltf(
        filepath=dst,
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_image_format="AUTO" if tint_blossom else "JPEG",
        export_image_quality=85,
    )
    print(f"Exported {dst} ({os.path.getsize(dst)} bytes, scale={scale_factor:.3f})")


def main() -> None:
    normalize_and_export(
        os.path.join(EXT, "blossom_tree", "island_tree_02_4k.blend"),
        "blossom_tree.glb",
        target_height=8.2,
        tint_blossom=True,
    )
    normalize_and_export(
        os.path.join(EXT, "moon_rock_01", "moon_rock_01_4k.blend"),
        "moon_rock_01.glb",
        target_height=1.0,
        rock_darken=True,
    )
    normalize_and_export(
        os.path.join(EXT, "moon_rock_06", "moon_rock_06_4k.blend"),
        "moon_rock_06.glb",
        target_height=1.0,
        rock_darken=True,
    )


if __name__ == "__main__":
    main()
