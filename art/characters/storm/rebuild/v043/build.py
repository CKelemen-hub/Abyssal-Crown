"""Susanoo v043. Blender 5.3 Python script. Run in a separate process.
Uses the packed storm_v042, REF-1 and the face, arm and multi-view brief
in art/reference/stitch/Susanomodel.zip. Detail normals follow the rest mesh.
"""

from pathlib import Path
from math import pi, exp, sin, cos, atan2
import bpy as b
from mathutils import Vector as V, kdtree
from mathutils.bvhtree import BVHTree

out = Path(__file__).resolve().parent
b.ops.wm.open_mainfile(filepath=str(out.parent / "v042/storm_v042.blend"))
s = b.context.scene
objs = s.objects
rig = objs["storm_rig"]
rig.data.pose_position = "REST"
b.context.preferences.filepaths.save_version = 0
for ob in objs:
    if ob.type != "MESH":
        continue
    for mod in ob.modifiers:
        if mod.type == "DECIMATE" and ob.name not in ["storm_hair", "storm_blindfold"]:
            mod.ratio = 0.65
    for v in ob.data.vertices:
        x, y, z = v.co
        if ob.name == "storm_head":
            # Establish the jawline above the collar, fade into the neck and ears.
            v.co.x *= 1 - 0.18 * exp(-(((z - 1.594) / 0.053) ** 2))
            v.co.z += (
                0.014
                * min(1, (abs(x) / 0.062) ** 2)
                * exp(-(((z - 1.599) / 0.043) ** 2))
            )
        if ob.name == "storm_head" and y < -0.033:
            v.co.x *= 1 - 0.025 * exp(-(((z - 1.604) / 0.048) ** 2))
            v.co.z -= 0.001 * exp(-(((z - 1.595) / 0.021) ** 2) - (x / 0.03) ** 2)
            v.co.y -= 0.004 * exp(-(((z - 1.606) / 0.013) ** 2) - (x / 0.018) ** 2)
            # Tip and alar ridges. Add a narrow bridge highlight above the nostrils.
            v.co.y -= 0.0046 * exp(-(((z - 1.666) / 0.010) ** 2) - (x / 0.008) ** 2)
            v.co.y -= 0.0033 * exp(
                -(((z - 1.659) / 0.006) ** 2) - ((abs(x) - 0.010) / 0.0045) ** 2
            )
            v.co.y -= 0.0022 * exp(-(((z - 1.680) / 0.018) ** 2) - (x / 0.005) ** 2)
        if ob.name == "storm_hair" and z > 1.858:
            t = min(1, (z - 1.858) / 0.073)
            v.co.x *= 1 - 0.68 * t
            v.co.z -= 0.039 * t
        if ob.name == "storm_hair" and y < -0.045:
            fac = min(1, max(0, (-y - 0.045) / 0.055)) * exp(
                -(((z - 1.735) / 0.079) ** 2)
            )
            v.co.x += (1 if x > 0 else -1) * 0.021 * fac
            v.co.z += 0.018 * exp(-(((z - 1.774) / 0.05) ** 2) - (x / 0.046) ** 2)
        if ob.name == "storm_undershirt" and z > 1.55:
            v.co.z -= 0.014 * ((z - 1.55) / 0.072) ** 2
        if ob.name == "storm_dragon" and z > 1.33:
            t = min(1, (z - 1.33) / 0.055)
            v.co.x += (-0.247 - x) * t * 0.44
            v.co.y *= 1 - 0.50 * t
            v.co.z -= 0.076 * t
        if ob.name == "storm_blindfold" and y < 0:
            v.co.z -= 0.007 * exp(-((x / 0.044) ** 2))
        if ob.name == "storm_hakama_leg_L" or ob.name == "storm_hakama_leg_R":
            v.co.x *= 1 - 0.09 * exp(-(((z - 0.8) / 0.15) ** 2))
    ob.data.update()

b.context.view_layer.update()
graph = b.context.evaluated_depsgraph_get()


def material(name, rgb, metal=0, rough=0.45):
    m = b.data.materials.new(name)
    m.use_nodes = True
    bs = m.node_tree.nodes.get("Principled BSDF")
    bs.inputs["Base Color"].default_value = (*rgb, 1)
    bs.inputs["Metallic"].default_value = metal
    bs.inputs["Roughness"].default_value = rough
    return m


gold = material("Gilded bronze", (0.62, 0.35, 0.12), 0.67, 0.28)
steel = material("Lunar silver", (0.44, 0.52, 0.66), 0.6, 0.32)
pearl = material("Silver hair tips", (0.49, 0.54, 0.68), 0.14, 0.42)
ink = material("Mouth shadow", (0.065, 0.012, 0.014))
lip = material("Lip vermilion", (0.27, 0.075, 0.065))
blue = material("Cobalt thread", (0.084, 0.21, 0.85), 0.25)
# Unroll the rest-space arm around the elbow-to-wrist direction; skinning
# carries these crossing bands through the existing punches and idle.
for name in ["storm_dragon", "storm_hand_R"]:
    mesh = objs[name].data
    uv = mesh.uv_layers.new(name="Scale wrap")
    for i, loop in enumerate(mesh.loops):
        x, y, z = mesh.vertices[loop.vertex_index].co
        along = (-x + 1.71 - z) * 0.7071
        around = atan2(z - x - 1.71, 1.414 * y) / pi
        uv.data[i].uv = (along * 25 + around * 6, along * 25 - around * 6)
m = objs["storm_dragon"].active_material
nt = m.node_tree


def node(kind, x, y):
    n = nt.nodes.new("ShaderNode" + kind)
    n.location = x, y
    return n


def link(a, c):
    nt.links.new(a, c)


bs = nt.nodes.get("Principled BSDF")
uv = node("UVMap", -1480, 50)
uv.uv_map = "Scale wrap"
sep = node("SeparateXYZ", -1280, 50)
link(uv.outputs[0], sep.inputs[0])


def op(mode, a, c, x, y):
    n = node("Math", x, y)
    n.operation = mode
    for i, src in enumerate((a, c)):
        if isinstance(src, (float, int)):
            n.inputs[i].default_value = src
        else:
            link(src, n.inputs[i])
    return n.outputs[0]


f = [op("FRACT", sep.outputs[i], 0, -1090, 200 - i * 230) for i in range(2)]
mask = op("LESS_THAN", op("MINIMUM", *f, -890, 80), 0.105, -700, 80)
layer = node("LayerWeight", -690, -160)
mix = op("MAXIMUM", mask, layer.outputs["Facing"], -485, 80)
ramp = node("ValToRGB", -275, 50)
ramp.color_ramp.elements[0].color = (0.003, 0.082, 0.14, 1)
ramp.color_ramp.elements[1].color = (0.015, 0.97, 1, 1)
link(mix, ramp.inputs[0])
for port in ["Base Color", "Emission Color"]:
    link(ramp.outputs[0], bs.inputs[port])
bs.inputs["Emission Strength"].default_value = 1.85
bs.location = (60, 180)

# Closed tapered strips: elliptical sections along a centreline, blended
# to the nearest source weights at each ring.
parts = {}
trees = {}


def strip(src, mat, points, width, depth=0.6, k=5):
    vs, fs, weights = parts.setdefault((src, mat), ([], [], []))
    pts = list(map(V, points))
    start = len(vs)
    for i, c in enumerate(pts):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(0, i - 1)]).normalized()
        axis = V((0, 0, 1)) if (pts[0] - pts[-1]).length < 1e-6 else V((0, -1, 0))
        u = t.cross(axis).normalized()
        v = t.cross(u)
        w = width[i] if isinstance(width, list) else width
        for j in range(k):
            ang = 2 * pi * j / k
            vs.append(c + u * (w * cos(ang)) + v * (depth * w * sin(ang)))
            weights.append(c)
            if i:
                a = start + (i - 1) * k + j
                d = start + (i - 1) * k + (j + 1) % k
                fs.append((a, d, d + k, a + k))
    fs.extend(
        [tuple(range(start + k - 1, start - 1, -1)), tuple(range(len(vs) - k, len(vs)))]
    )


def relief(src, mat, p, width, gap=0.002, k=5):
    if src not in trees:
        trees[src] = BVHTree.FromObject(objs[src], graph)
    pts = []
    for x, z in p:
        hit = trees[src].ray_cast((x, -1, z), (0, 1, 0))[0]
        if hit:
            pts.append((x, hit.y - gap, z))
    if len(pts) == len(p):
        strip(src, mat, pts, width, k=k)


def curve(a, b, c, n=9):
    return [
        tuple(
            (1 - t) ** 2 * x + 2 * t * (1 - t) * y + t * t * z
            for x, y, z in zip(a, b, c)
        )
        for t in [i / (n - 1) for i in range(n)]
    ]


# Crown loop with individually layered, tapering silver tufts.
for i in range(14):
    a = 2 * pi * i / 14
    points = curve(
        (-0.014, 0.035, 1.845),
        (-0.031 + 0.080 * cos(a), 0.04 + 0.104 * sin(a), 1.934),
        (-0.024 + 0.015 * cos(a), 0.06 + 0.012 * sin(a), 1.935 + 0.009 * sin(3 * a)),
    )
    strip(
        "storm_hair",
        pearl,
        points,
        [0.007, 0.014, 0.017, 0.018, 0.018, 0.019, 0.016, 0.011, 0.003],
        0.82,
        6,
    )
for z, r, mat in [(1.859, 0.043, steel), (1.866, 0.045, blue), (1.873, 0.049, steel)]:
    strip(
        "storm_hair",
        mat,
        [
            (
                -0.019 + r * cos(i * pi / 12),
                0.049 + r * 1.12 * sin(i * pi / 12),
                z + 0.006 * cos(i * pi / 12),
            )
            for i in range(25)
        ],
        0.0038,
        0.8,
        4,
    )
# sculpted cupid bow, lip seam, nostrils
xs = [-0.024, -0.016, -0.008, 0, 0.008, 0.016, 0.024]
for mat, z, gap, w in [
    (lip, 1.636, 0.0011, 0.003),
    (lip, 1.629, 0.0014, 0.0036),
    (ink, 1.633, 0.0038, 0.00115),
]:
    relief(
        "storm_head",
        mat,
        [
            (
                x,
                z
                - 0.002 * (x / 0.024) ** 2
                + (0.0017 if abs(x) == 0.008 and z > 1.63 else 0),
            )
            for x in xs
        ],
        [0.00025, w * 0.78, w, w, w, w * 0.78, 0.00025],
        gap,
        7,
    )
for sign in [-1, 1]:
    relief(
        "storm_head",
        lip,
        [
            (sign * x, z)
            for x, z in [(0.004, 1.654), (0.007, 1.655), (0.011, 1.656), (0.014, 1.654)]
        ],
        [0.0001, 0.0008, 0.0009, 0.0001],
        0.0003,
    )
    # winged locks framing the opened blindfold
    for i in range(5):
        start = (sign * (0.003 + 0.007 * i), -0.097 + 0.004 * i, 1.819 + 0.001 * i)
        end = (sign * (0.065 + 0.015 * i), -0.124 + 0.017 * i, 1.658 + 0.023 * i)
        mid = (sign * (0.070 + 0.004 * i), -0.144 + 0.009 * i, 1.827 - 0.032 * i)
        path = curve(start, mid, end)
        strip(
            "storm_hair",
            pearl,
            path,
            [0.003, 0.012, 0.014, 0.014, 0.012, 0.008, 0.006, 0.004, 0.0004],
            0.49,
            6,
        )
    for i in range(2):
        p = curve(
            (sign * 0.002, 1.714 + i * 0.007),
            (sign * 0.024, 1.717 + i * 0.005),
            (sign * 0.071, 1.727 + i * 0.006),
        )
        relief("storm_blindfold", blue, p, 0.0011, 0.001)
    # sleeve scrollwork
    side = "L" if sign > 0 else "R"
    sleeve = "storm_haori_sleeve_" + side
    for i in range(2):
        p = curve(
            (0.275, 1.283 + i * 0.016),
            (0.347, 1.32 + i * 0.035),
            (0.377, 1.397 + i * 0.014),
        )
        relief(
            sleeve,
            steel,
            [(sign * x, z) for x, z in p],
            [0.0004, 0.002, 0.0027, 0.003, 0.0035, 0.003, 0.002, 0.001, 0.0004],
        )
    p = curve((0.325, 1.356), (0.278, 1.33), (0.308, 1.394))
    relief(sleeve, steel, [(sign * x, z) for x, z in p], 0.0024)
    # Chest collar and pointed pendant
    p = curve((sign * 0.109, 1.454), (sign * 0.095, 1.385), (0, 1.277))
    relief("storm_undershirt", steel, p, 0.0022, 0.002)
    strip(
        "storm_necklaces",
        steel,
        [
            (0, -0.133, 1.365),
            (sign * 0.014, -0.14, 1.345),
            (sign * 0.009, -0.137, 1.333),
            (0, -0.128, 1.293),
        ],
        [0.003, 0.007, 0.006, 0.0003],
    )
    # Ridged gold vambrace, tapering toward wrist
    p = curve(
        (0.468 + sign * 0.042, 1.27 + sign * 0.013),
        (0.485 + sign * 0.028, 1.172 + sign * 0.017),
        (0.599 + sign * 0.006, 1.086 + sign * 0.006),
        12,
    )
    relief(
        "storm_gauntlet",
        gold,
        p,
        [
            0.002,
            0.008,
            0.012,
            0.011,
            0.008,
            0.005,
            0.004,
            0.006,
            0.009,
            0.008,
            0.004,
            0.001,
        ],
        0.004,
        6,
    )
    relief(
        "storm_gauntlet",
        gold,
        curve((0.462, 1.188), (0.507 + sign * 0.026, 1.175), (0.563, 1.105)),
        0.003,
    )
    relief(
        "storm_gauntlet",
        steel,
        curve((0.464, 1.27), (0.441, 1.249), (0.466, 1.232)),
        0.0023,
    )
    # metal reinforcement along the greaves
    greave = "storm_greave_" + side
    relief(
        greave,
        gold,
        [
            (sign * x, z)
            for x, z in curve((0.088, 0.46), (0.132, 0.362), (0.114, 0.203))
        ],
        [0.001, 0.009, 0.007, 0.005, 0.004, 0.003, 0.002, 0.001, 0.0005],
    )
for (src, mat), (vs, fs, centres) in parts.items():
    base = objs[src]
    me = b.data.meshes.new(src + " relief")
    me.from_pydata(vs, [], fs)
    me.update()
    obj = b.data.objects.new(src + " " + mat.name, me)
    s.collection.objects.link(obj)
    obj.data.materials.append(mat)
    for p in me.polygons:
        p.use_smooth = True
    obj.parent = base.parent
    obj.matrix_world = base.matrix_world.copy()
    groups = [obj.vertex_groups.new(name=g.name) for g in base.vertex_groups]
    kd = kdtree.KDTree(len(base.data.vertices))
    for v in base.data.vertices:
        kd.insert(v.co, v.index)
    kd.balance()
    for i, c in enumerate(centres):
        v = base.data.vertices[kd.find(c)[1]]
        for g in v.groups:
            groups[g.group].add([i], g.weight, "REPLACE")
    obj.modifiers.new("Skin", "ARMATURE").object = rig
rig.data.pose_position = "POSE"
b.context.view_layer.update()
graph = b.context.evaluated_depsgraph_get()
count = sum(
    len(o.evaluated_get(graph).data.loop_triangles)
    for o in s.objects
    if o.type == "MESH"
)
print("TRIANGLES", count, flush=True)
b.context.preferences.filepaths.save_version = 0
b.ops.wm.save_as_mainfile(filepath=str(out / "storm_v043.blend"))
rig.data.pose_position = "REST"
s.render.engine = "CYCLES"
s.cycles.samples = 4
s.cycles.max_bounces = 3
s.cycles.diffuse_bounces = 1
s.cycles.glossy_bounces = 2
s.cycles.use_denoising = True
s.render.resolution_x = 640
s.render.resolution_y = 800
s.render.resolution_percentage = 100
s.world = b.data.worlds.new("Slate")
s.world.color = (0.028, 0.035, 0.064)


def aim(o):
    o.rotation_euler = (V((0, 0, 1)) - o.location).to_track_quat("-Z", "Y").to_euler()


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
s.camera.location.z = 1.695
s.camera.data.ortho_scale = 0.57
s.render.resolution_x = 520
s.render.resolution_y = 580
s.render.filepath = str(out / "face.png")
b.ops.render.render(write_still=True)
