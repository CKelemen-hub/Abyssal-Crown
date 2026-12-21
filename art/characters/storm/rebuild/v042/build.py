"""Run with Blender 5.3 Python from the repo root. Saves new study before adding review lights."""

from pathlib import Path
from math import sin, pi, tanh
import bpy as b
from mathutils import Vector

root = next(p for p in Path(__file__).resolve().parents if p.name == "storm")
hero = globals().get("role", "storm") == "storm"
key = "storm" if hero else "spirit"
out = root / ("rebuild" if hero else "spirit_rebuild") / "v042"
b.ops.wm.open_mainfile(filepath=str(root / "blender" / f"{key}_v040.blend"))
s = b.context.scene
rig = b.data.objects[key + "_rig"]
rig.data.pose_position = "REST"
b.context.view_layer.update()
for ob in s.objects:
    if ob.type != "MESH":
        continue
    name = ob.name
    for v in ob.data.vertices:
        x, y, z = v.co
        if name.startswith("storm_fur"):
            v.co.x *= 1 - 0.22 * min(1, abs(x) / 0.32) ** 2
            v.co.z -= 0.055 * min(1, abs(x) / 0.28) ** 2
        if name.startswith("storm_hakama_leg"):
            t = max(0, min(1, (z - 0.48) / 0.5))
            v.co.x += x * 0.14 * sin(pi * t) ** 2
            v.co.y *= 1 + 0.15 * sin(pi * t) ** 2
        if name.startswith("storm_panel_front"):
            v.co.z -= 0.065 * max(0, (0.85 - z) / 0.6) ** 2
        if name == "spirit_ponytail":
            t = max(0, min(1, (1.81 - z) / 1.4))
            v.co.x += 0.16 * sin(pi * t) ** 2
            v.co.y += 0.12 * sin(pi * t)
        if name == "spirit_spectral":
            t = max(0, min(1, (0.85 - z) / 0.82))
            v.co.x = 0.38 * tanh(x / 0.38) * (1 - 0.25 * t) - 0.20 * t * t
            v.co.z -= 0.09 * t * t
        if name == "spirit_panels" and z < 0.8:
            v.co.x *= 1 + 0.24 * (0.8 - z)
    ob.data.update()
    if (
        not any(tag in name for tag in ("head", "hand", "ear"))
        and len(ob.data.polygons) > 60
    ):
        mod = ob.modifiers.new("Gameplay detail", "DECIMATE")
        mod.ratio = 0.71 if hero else 0.39
        mod.use_collapse_triangulate = True
        ob.modifiers.move(len(ob.modifiers) - 1, 0)
for m in {o.active_material for o in s.objects if o.type == "MESH"}:
    nt = m.node_tree
    bs = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    if m.name.endswith(("current", "spectral")):
        bs.inputs["Emission Color"].default_value = (0.06, 0.84, 0.78, 1)
        bs.inputs["Base Color"].default_value = (0.025, 0.37, 0.35, 1)
        bs.inputs["Emission Strength"].default_value = 0.52 if hero else 0.29
        continue
    port = bs.inputs["Base Color"]
    if not port.links:
        continue
    src = port.links[0].from_socket
    grade = nt.nodes.new("ShaderNodeHueSaturation")
    grade.location = (-245, 330)
    grade.inputs["Saturation"].default_value = 0.86 if hero else 0.74
    grade.inputs["Value"].default_value = 1.22 if "cloth" in m.name else 0.89
    nt.links.new(src, grade.inputs["Color"])
    nt.links.new(grade.outputs[0], port)
    if "skin" in m.name:
        wash = nt.nodes.new("ShaderNodeVertexColor")
        wash.layer_name = "Wash"
        wash.location = (-290, -470)
        mix = nt.nodes.new("ShaderNodeMixRGB")
        mix.blend_type = "MULTIPLY"
        mix.inputs[0].default_value = 1
        mix.location = (0, 530)
        nt.links.new(grade.outputs[0], mix.inputs[1])
        nt.links.new(wash.outputs[0], mix.inputs[2])
        nt.links.new(mix.outputs[0], port)
    if "hair" in m.name and not hero:
        grade.inputs["Hue"].default_value = 0.455
rig.data.pose_position = "POSE"
b.context.view_layer.update()
for image in b.data.images:
    if image.source == "FILE" and image.users:
        assert image.packed_file and tuple(image.size) == (4096, 4096)
        image.scale(2048, 2048)
        image.pack()
graph = b.context.evaluated_depsgraph_get()
count = sum(
    len(o.evaluated_get(graph).data.loop_triangles)
    for o in s.objects
    if o.type == "MESH"
)
print("TRIANGLES", count, flush=True)
b.context.preferences.filepaths.save_version = 0
b.ops.wm.save_as_mainfile(filepath=str(out / f"{key}_v042.blend"))
rig.data.pose_position = "REST"
s.render.engine = "CYCLES"
s.cycles.samples = 4
s.cycles.use_denoising = True
s.render.resolution_x = 640
s.render.resolution_y = 800
s.render.resolution_percentage = 100
s.world = b.data.worlds.new("Slate")
s.world.color = (0.035, 0.044, 0.068)


def aim(o):
    o.rotation_euler = (
        (Vector((0, 0, 1)) - o.location).to_track_quat("-Z", "Y").to_euler()
    )


for pos, power, color in [
    ((-2, -3, 4), 230, (1, 0.86, 0.74)),
    ((2, -2, 2), 95, (0.6, 0.76, 1)),
    ((1, 2, 3), 300, (0.44, 0.81, 1)),
]:
    b.ops.object.light_add(type="AREA", location=pos)
    o = b.context.object
    o.data.energy = power
    o.data.color = color
    o.data.size = 2
    aim(o)
b.ops.object.camera_add(location=(0, -6, 1))
s.camera = b.context.object
s.camera.data.type = "ORTHO"
s.camera.data.ortho_scale = 2.34
aim(s.camera)
s.render.filepath = str(out / "front.png")
b.ops.render.render(write_still=True)
