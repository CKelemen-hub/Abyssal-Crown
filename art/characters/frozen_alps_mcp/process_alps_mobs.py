"""Process Gobkit MCP Frozen Alps mob GLBs: inspect, scale, lowercase clips,
apply Frozen Alps glacial palette tint, export to assets/characters/, and render preview."""
import os
import math
import bpy
from mathutils import Vector

ROOT = r"C:\Users\Raiki\Projects\ShadowStorm"
SRC_DIR = os.path.join(ROOT, "art", "characters", "frozen_alps_mcp")
PREVIEW_DIR = os.path.join(SRC_DIR, "previews")
os.makedirs(PREVIEW_DIR, exist_ok=True)

MOBS = [
    {
        "src": "alps_berserker.glb",
        "out": os.path.join(ROOT, "assets", "characters", "alps_berserker", "berserker.glb"),
        "target_h": 2.15,
        "tint": (0.62, 0.78, 0.92, 1.0),
        "emissive": (0.05, 0.22, 0.30, 1.0),
        "emissive_strength": 0.18,
    },
    {
        "src": "alps_archer.glb",
        "out": os.path.join(ROOT, "assets", "characters", "alps_archer", "archer.glb"),
        "target_h": 1.85,
        "tint": (0.55, 0.74, 0.90, 1.0),
        "emissive": (0.04, 0.20, 0.28, 1.0),
        "emissive_strength": 0.15,
    },
    {
        "src": "alps_priestess.glb",
        "out": os.path.join(ROOT, "assets", "characters", "alps_relic_caller", "relic_caller.glb"),
        "target_h": 1.92,
        "tint": (0.48, 0.72, 0.95, 1.0),
        "emissive": (0.06, 0.30, 0.42, 1.0),
        "emissive_strength": 0.28,
    },
    {
        "src": "alps_matriarch.glb",
        "out": os.path.join(ROOT, "assets", "characters", "alps_matriarch", "matriarch.glb"),
        "target_h": 2.45,
        "tint": (0.42, 0.68, 0.92, 1.0),
        "emissive": (0.08, 0.36, 0.48, 1.0),
        "emissive_strength": 0.32,
    },
]


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def get_world_bbox(objs):
    depsgraph = bpy.context.evaluated_depsgraph_get()
    mins = Vector((1e9, 1e9, 1e9))
    maxs = Vector((-1e9, -1e9, -1e9))
    found = False
    for obj in objs:
        if obj.type != 'MESH':
            continue
        ev = obj.evaluated_get(depsgraph)
        mesh = ev.to_mesh()
        if mesh and len(mesh.vertices) > 0:
            found = True
            for v in mesh.vertices:
                wc = ev.matrix_world @ v.co
                mins.x = min(mins.x, wc.x)
                mins.y = min(mins.y, wc.y)
                mins.z = min(mins.z, wc.z)
                maxs.x = max(maxs.x, wc.x)
                maxs.y = max(maxs.y, wc.y)
                maxs.z = max(maxs.z, wc.z)
        ev.to_mesh_clear()
    if not found:
        return Vector((0, 0, 0)), Vector((0, 0, 1))
    return mins, maxs


def tint_materials(tint_rgba, emissive_rgba, emissive_strength):
    for mat in bpy.data.materials:
        if not mat.use_nodes or not mat.node_tree:
            continue
        nt = mat.node_tree
        bsdf = None
        for n in nt.nodes:
            if n.type == 'BSDF_PRINCIPLED':
                bsdf = n
                break
        if not bsdf:
            continue
        bc = bsdf.inputs.get("Base Color")
        if bc and bc.is_linked:
            src_sock = bc.links[0].from_socket
            mix = nt.nodes.new("ShaderNodeMix")
            mix.data_type = 'RGBA'
            mix.blend_type = 'MULTIPLY'
            mix.inputs["Factor"].default_value = 0.72
            mix.inputs["B"].default_value = tint_rgba
            nt.links.new(src_sock, mix.inputs["A"])
            nt.links.new(mix.outputs["Result"], bc)
        elif bc:
            c = bc.default_value
            bc.default_value = (
                c[0] * tint_rgba[0],
                c[1] * tint_rgba[1],
                c[2] * tint_rgba[2],
                c[3],
            )
        em = bsdf.inputs.get("Emission Color")
        es = bsdf.inputs.get("Emission Strength")
        if em and es and not em.is_linked:
            em.default_value = emissive_rgba
            es.default_value = emissive_strength
        rough = bsdf.inputs.get("Roughness")
        if rough and not rough.is_linked:
            rough.default_value = max(rough.default_value, 0.55)


def setup_render(out_path, cam_loc, cam_target):
    scene = bpy.context.scene
    scene.render.engine = 'BLENDER_EEVEE'
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 720
    scene.render.film_transparent = False

    world = bpy.data.worlds.new("PreviewWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = (0.04, 0.06, 0.10, 1.0)
        bg.inputs[1].default_value = 1.0

    # Key + Rim lights
    key_data = bpy.data.lights.new("Key", type='SUN')
    key_data.energy = 3.2
    key_data.color = (0.82, 0.92, 1.0)
    key = bpy.data.objects.new("Key", key_data)
    scene.collection.objects.link(key)
    key.rotation_euler = (math.radians(45), math.radians(15), math.radians(-30))

    rim_data = bpy.data.lights.new("Rim", type='AREA')
    rim_data.energy = 180.0
    rim_data.size = 6.0
    rim_data.color = (0.36, 0.90, 1.0)
    rim = bpy.data.objects.new("Rim", rim_data)
    scene.collection.objects.link(rim)
    rim.location = (0.0, 4.5, 3.0)
    direction = Vector(cam_target) - rim.location
    rim.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()

    cam_data = bpy.data.cameras.new("Cam")
    cam_data.lens = 42.0
    cam = bpy.data.objects.new("Cam", cam_data)
    scene.collection.objects.link(cam)
    cam.location = Vector(cam_loc)
    cdir = Vector(cam_target) - cam.location
    cam.rotation_euler = cdir.to_track_quat('-Z', 'Y').to_euler()
    scene.camera = cam
    scene.render.filepath = out_path


def process_one(mob):
    clear_scene()
    src_path = os.path.join(SRC_DIR, mob["src"])
    bpy.ops.import_scene.gltf(filepath=src_path)

    all_objs = list(bpy.context.scene.objects)
    # Remove glTF importer's orphan Icosphere bone-shape helper if present
    for o in list(all_objs):
        if o.type == 'MESH' and o.parent is None and o.name.startswith("Icosphere"):
            bpy.data.objects.remove(o, do_unlink=True)
    all_objs = list(bpy.context.scene.objects)
    roots = [o for o in all_objs if o.parent is None]
    bpy.context.scene.frame_set(1)
    bpy.context.view_layer.update()
    mins, maxs = get_world_bbox(all_objs)
    cur_h = max(maxs.z - mins.z, 0.001)
    scale_f = mob["target_h"] / cur_h

    # Parent at identity first so local transforms stay intact, then scale & ground MobRoot
    cx = (mins.x + maxs.x) * 0.5
    cy = (mins.y + maxs.y) * 0.5
    wrapper = bpy.data.objects.new("MobRoot", None)
    bpy.context.scene.collection.objects.link(wrapper)
    for r in roots:
        r.parent = wrapper
    wrapper.scale = (scale_f, scale_f, scale_f)
    wrapper.location = (-cx * scale_f, -cy * scale_f, -mins.z * scale_f)

    bpy.context.view_layer.update()
    mins2, maxs2 = get_world_bbox(all_objs)

    # Lowercase action names so Godot Enemy.gd finds "idle", "run", "attack"
    renamed = []
    for act in bpy.data.actions:
        old = act.name
        new = old.lower()
        if old != new:
            act.name = new
        renamed.append(act.name)

    # Also lowercase NLA track/strip names if present
    for obj in all_objs:
        if obj.animation_data and obj.animation_data.nla_tracks:
            for tr in obj.animation_data.nla_tracks:
                tr.name = tr.name.lower()
                for st in tr.strips:
                    st.name = st.name.lower()

    # Count tris and bones
    tris = 0
    bones = 0
    for obj in all_objs:
        if obj.type == 'MESH':
            tris += sum(len(p.vertices) - 2 for p in obj.data.polygons)
        elif obj.type == 'ARMATURE':
            bones += len(obj.data.bones)

    tint_materials(mob["tint"], mob["emissive"], mob["emissive_strength"])

    os.makedirs(os.path.dirname(mob["out"]), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=mob["out"],
        export_format='GLB',
        export_animations=True,
        export_nla_strips=True,
        export_apply=False,
    )
    print(
        f"[MOB] {mob['src']} -> {os.path.basename(mob['out'])} | "
        f"tris={tris} bones={bones} h={maxs2.z - mins2.z:.2f}m | clips={sorted(set(renamed))}"
    )


def render_lineup():
    clear_scene()
    xs = [-3.3, -1.1, 1.1, 3.4]
    for idx, (mob, x) in enumerate(zip(MOBS, xs)):
        before = set(bpy.context.scene.objects)
        bpy.ops.import_scene.gltf(filepath=mob["out"])
        after = set(bpy.context.scene.objects) - before
        for o in list(after):
            if o.type == 'MESH' and o.parent is None and o.name.startswith("Icosphere"):
                after.discard(o)
                bpy.data.objects.remove(o, do_unlink=True)
        roots = [o for o in after if o.parent is None]
        slot = bpy.data.objects.new(f"Slot_{idx}", None)
        bpy.context.scene.collection.objects.link(slot)
        for r in roots:
            r.parent = slot
        slot.location.x = x
        bpy.context.view_layer.update()
        rmn, rmx = get_world_bbox(list(after))
        print(f"[LINEUP] {mob['src']} reimported z=[{rmn.z:.2f}, {rmx.z:.2f}] h={rmx.z - rmn.z:.2f}m")

    # Ground plane
    bpy.ops.mesh.primitive_plane_add(size=20.0, location=(0.0, 0.0, 0.0))
    plane = bpy.context.active_object
    pmat = bpy.data.materials.new("Ground")
    pmat.use_nodes = True
    bsdf = pmat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (0.06, 0.09, 0.13, 1.0)
        bsdf.inputs["Roughness"].default_value = 0.85
    plane.data.materials.append(pmat)

    out_png = os.path.join(PREVIEW_DIR, "frozen_alps_mobs_lineup.png")
    setup_render(out_png, cam_loc=(0.0, -7.8, 2.3), cam_target=(0.0, 0.0, 1.15))
    bpy.ops.render.render(write_still=True)
    print(f"[PREVIEW] Rendered {out_png}")


def main():
    for mob in MOBS:
        process_one(mob)
    render_lineup()


if __name__ == "__main__":
    main()
