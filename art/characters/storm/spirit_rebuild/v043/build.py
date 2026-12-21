"""Kushinadahime v043. Run with Blender 5.3 Python from any directory."""

from pathlib import Path
from math import sin, cos, pi, sqrt, exp
import bpy as b
from mathutils import Vector

out = Path(__file__).resolve().parent
b.ops.wm.open_mainfile(filepath=str(out.parent / "v042/spirit_v042.blend"))
s = b.context.scene
rig = b.data.objects["spirit_rig"]
rig.data.pose_position = "REST"
b.context.preferences.filepaths.save_version = 0


def obj(tag):
    return b.data.objects["spirit_" + tag]


for tag, ratio in [("head", 0.52), ("hand_L", 0.55), ("hand_R", 0.55), ("ears", 0.54)]:
    o = obj(tag)
    m = o.modifiers.new("Silhouette", "DECIMATE")
    m.ratio = ratio
    m.use_collapse_triangulate = True
    o.modifiers.move(len(o.modifiers) - 1, 0)
# Shape cheeks, nose and chin and smooth the old painted placeholders.
o = obj("head")
for v in o.data.vertices:
    x, y, z = v.co
    if y < 0:
        v.co.y -= 0.004 * exp(-((x / 0.009) ** 2) - ((z - 1.588) / 0.013) ** 2)
        v.co.x *= 1 - 0.035 * exp(-(((z - 1.55) / 0.026) ** 2))
        a = abs(x)
        cheek = exp(-(((a - 0.035) / 0.022) ** 2) - ((z - 1.596) / 0.013) ** 2)
        lid = exp(-(((a - 0.031) / 0.022) ** 2) - ((z - 1.63) / 0.01) ** 2)
        o.data.color_attributes["Wash"].data[v.index].color = (
            0.68 - 0.27 * lid,
            0.42 - 0.11 * cheek - 0.24 * lid,
            0.36 - 0.07 * cheek - 0.19 * lid,
            1,
        )
o.data.update()
for v in obj("hair").data.vertices:
    x, y, z = v.co
    if y < -0.035 and z < 1.70 and abs(x) < 0.048:
        v.co.z += 0.021
for v in obj("spectral").data.vertices:
    x, y, z = v.co
    t = max(0, min(1, (0.86 - z) / 0.91))
    v.co.x = x * (1 - 0.42 * t) + 0.11 * t
    v.co.z = 0.86 + (z - 0.86) * 0.78
    if z > 0.84:
        v.co.x *= 0.55
b.context.view_layer.update()


# Shared colour and light treatment across the ornaments and inlaid features.
def mat(name, metal, lum, alpha):
    m = b.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bs = nt.nodes.get("Principled BSDF")
    bs.inputs["Metallic"].default_value = metal
    bs.inputs["Roughness"].default_value = 0.43
    bs.inputs["Alpha"].default_value = alpha
    attr = nt.nodes.new("ShaderNodeVertexColor")
    attr.layer_name = "Enamel"
    attr.location = (-360, 240)
    nt.links.new(attr.outputs[0], bs.inputs["Base Color"])
    if lum:
        nt.links.new(attr.outputs[0], bs.inputs["Emission Color"])
        bs.inputs["Emission Strength"].default_value = lum
    if alpha < 1:
        m.surface_render_method = "BLENDED"
    return m


# Retain the outfit/body atlases but isolate the head from legacy painted eyes.
portrait = b.data.materials.new("Porcelain")
portrait.use_nodes = True
shader = portrait.node_tree.nodes.get("Principled BSDF")
tone = portrait.node_tree.nodes.new("ShaderNodeVertexColor")
tone.layer_name = "Wash"
tone.location = (-360, 240)
portrait.node_tree.links.new(tone.outputs[0], shader.inputs["Base Color"])
shader.inputs["Roughness"].default_value = 0.6
mats = [
    mat("Ink and silver", 0, 0, 1),
    mat("Aged gold", 0.6, 0, 1),
    mat("Jade light", 0.1, 1.65, 1),
    mat("Mist", 0.04, 0.78, 0.48),
]


class Form:
    def __init__(self):
        self.v = []
        self.f = []
        self.c = []
        self.i = []

    def row(self, points, c, idx, join):
        k = len(self.v)
        n = len(points)
        self.v.extend(points)
        self.c.extend(c if isinstance(c, list) else [c] * n)
        if join:
            for j in range(n - 1):
                a = k + j
                self.f.append((a - n, a, a + 1, a - n + 1))
                self.i.append(idx)

    def save(self, name, bone):
        mesh = b.data.meshes.new(name)
        mesh.from_pydata(self.v, [], self.f)
        mesh.update()
        ob = b.data.objects.new(name, mesh)
        s.collection.objects.link(ob)
        ob.parent = rig
        for i in sorted(set(self.i)):
            mesh.materials.append(mats[i])
        table = sorted(set(self.i))
        for f, i in zip(mesh.polygons, self.i):
            f.material_index = table.index(i)
            f.use_smooth = True
        a = mesh.color_attributes.new(name="Enamel", type="FLOAT_COLOR", domain="POINT")
        for p, c in zip(a.data, self.c):
            p.color = (*c, 1)
        if bone:
            ob.vertex_groups.new(name=bone).add(list(range(len(self.v))), 1, "REPLACE")
        else:
            groups = [ob.vertex_groups.new(name=f"Tail_0{i+1}") for i in range(4)]
            for j, (_, _, z) in enumerate(self.v):
                u = max(0, min(3, (0.81 - z) * 4))
                n = int(u)
                groups[n].add([j], 1 + n - u, "REPLACE")
                if n < 3 and u > n:
                    groups[n + 1].add([j], u - n, "REPLACE")
        import bmesh

        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.remove_doubles(bm, verts=list(bm.verts), dist=0.000001)
        bm.to_mesh(mesh)
        bm.free()
        mesh.update()
        ob.modifiers.new("Follow rig", "ARMATURE").object = rig
        print(name, len(mesh.loop_triangles), flush=True)


def spline(points, N):
    p = list(map(Vector, points))
    p = [p[0]] + p + [p[-1]]
    for j in range(N + 1):
        q = (len(p) - 3) * j / N
        k = min(len(p) - 4, int(q))
        t = q - k
        a, b0, c, d = p[k : k + 4]
        yield (
            2 * b0
            + (c - a) * t
            + (2 * a - 5 * b0 + 4 * c - d) * t * t
            + (3 * b0 - a - 3 * c + d) * t**3
        ) * 0.5


def band(P, w, col, idx=0, N=10, flat=True, taper=0.8, depth=0):
    ps = list(spline(P, N))
    for i, p in enumerate(ps):
        t = i / N
        v = ps[min(i + 1, N)] - ps[max(i - 1, 0)]
        d = (
            Vector((-v.z, 0, v.x)).normalized()
            * w
            * (1 - taper + taper * sin(pi * t) ** 0.6)
        )
        if flat:
            F.row([p - d, p + d], col, idx, i)
        else:
            F.row(
                [p - d, p + Vector((0, -depth * sin(pi * t), 0)), p + d],
                [tuple(x * k for x in col) for k in (0.55, 1.15, 0.78)],
                idx,
                i,
            )


def surface(x, z, depth, tag="head"):
    hit, p, _, _ = obj(tag).ray_cast((x, -1, z), (0, 1, 0))
    return Vector((x, p.y - depth if hit else -0.05, z))


def stroke(xzs, w, c, idx=0, depth=0.002, tag="head", N=10):
    band([surface(x, z, depth, tag) for x, z in xzs], w, c, idx, N)


ink = (0.008, 0.005, 0.013)
gold = (0.79, 0.48, 0.17)
teal = (0.005, 0.50, 0.43)
silver = (0.59, 0.73, 0.88)
F = Form()
for side in [-1, 1]:

    def eye(u, v, deep):
        x = side * (0.031 + 0.019 * u)
        z = 1.619 + 0.0026 * u + 0.0063 * v
        return surface(x, z, deep + 0.002 * (1 - u * u))

    for j in range(17):
        u = j / 8 - 1
        h = (1 - u * u) ** 0.76
        F.row(
            [eye(u, -0.82 * h, 0.0015), eye(u, 0.04, 0.0015), eye(u, h, 0.0015)],
            [(0.68, 0.57, 0.61), (0.84, 0.85, 0.86), (0.31, 0.24, 0.25)],
            0,
            j,
        )
    for radius, c, d, idx in [
        (1, (0.01, 0.055, 0.065), 0.0025, 0),
        (0.83, teal, 0.0032, 2),
        (0.44, (0.002, 0.049, 0.05), 0.004, 0),
        (0.16, (1, 1, 1), 0.005, 2),
    ]:
        for j in range(17):
            t = 2 * pi * j / 16
            x = -0.12 * side if radius < 0.2 else -0.04
            z = 0.30 if radius < 0.2 else 0.05
            F.row(
                [
                    eye(x, z, d),
                    eye(x + 0.364 * radius * cos(t), z + 0.94 * radius * sin(t), d),
                ],
                c,
                idx,
                j,
            )
    for v, w in [(1, 0.00148), (-0.85, 0.00048)]:
        band(
            [
                eye(u, v * (1 - u * u) ** 0.76, 0.004)
                for u in [-1, -0.8, -0.5, -0.2, 0.15, 0.55, 0.82, 1]
            ]
            + [eye(1.22, 0.32, 0.003)],
            w,
            ink,
            0,
            18,
        )
    for j in range(4):
        u = 0.53 + j * 0.13
        band(
            [
                eye(u, (1 - u * u) ** 0.76, 0.004),
                eye(u + 0.18, 1.04, 0.004),
                eye(u + 0.24, 1.32, 0.004),
            ],
            0.00065,
            ink,
            N=4,
        )
    stroke(
        [
            (side * x, z)
            for x, z in [(0.012, 1.635), (0.023, 1.64), (0.039, 1.642), (0.052, 1.638)]
        ],
        0.002,
        (0.075, 0.063, 0.09),
        depth=0.003,
    )
    stroke(
        [(side * 0.002, 1.584), (side * 0.006, 1.5845), (side * 0.009, 1.586)],
        0.00081,
        (0.11, 0.026, 0.03),
    )
for j in range(21):
    u = j / 10 - 1
    x = 0.016 * u
    h = 1 - u * u
    z = 1.555 - 0.001 * h
    F.row(
        [
            surface(x, z - 0.004 * h, 0.0014),
            surface(x, z - 0.001 * h, 0.0028),
            surface(x, z, 0.0026),
            surface(x, z + 0.002 * h, 0.003),
            surface(x, z + 0.004 * h + 0.001 * sin(pi * u) ** 2, 0.0013),
        ],
        [
            (0.42, 0.13, 0.13),
            (0.78, 0.32, 0.26),
            (0.16, 0.025, 0.029),
            (0.44, 0.075, 0.087),
            (0.63, 0.17, 0.15),
        ],
        0,
        j,
    )
stroke(
    [(-0.017, 1.555), (-0.008, 1.554), (0, 1.554), (0.008, 1.554), (0.017, 1.555)],
    0.00045,
    (0.08, 0.016, 0.02),
    depth=0.0035,
)
obj("head").data.materials[0] = portrait
F.save("spirit043_gaze", "Head")
F = Form()
for side in [-1, 1]:
    for j in range(3):
        band(
            [
                (side * 0.009, -0.045, 1.762),
                (side * (0.026 + j * 0.01), -0.089, 1.706),
                (side * (0.045 + j * 0.012), -0.091, 1.658),
                (side * (0.069 + j * 0.015), -0.079, 1.634 - j * 0.016),
            ],
            0.011 - j * 0.001,
            silver,
            0,
            13,
            False,
            0.98,
            0.007,
        )
    band(
        [
            (side * 0.065, -0.052, 1.656),
            (side * 0.069, -0.076, 1.59),
            (side * 0.055, -0.073, 1.569),
        ],
        0.006,
        silver,
        0,
        10,
        False,
        1,
        0.006,
    )
    band(
        [
            (side * 0.099, -0.018, 1.73),
            (side * 0.107, -0.019, 1.78),
            (side * 0.121, -0.01, 1.831),
        ],
        0.011,
        (0.37, 0.22, 0.26),
        0,
        8,
        False,
        1,
        0.003,
    )
band(
    [
        (-0.009, -0.065, 1.755),
        (-0.011, -0.089, 1.708),
        (-0.004, -0.094, 1.662),
        (0.014, -0.095, 1.622),
    ],
    0.013,
    silver,
    0,
    15,
    False,
    1,
    0.007,
)
for j in range(5):
    x = -0.091 + 0.015 * j
    z = 1.676 + 0.018 * j
    P = [
        (x + 0.012 * sin(t) + 0.01 * cos(t), -0.105, z + 0.017 * cos(t))
        for t in [k * pi / 6 for k in range(13)]
    ]
    band(P, 0.0032, (0.039, 0.032, 0.045), 1, 13, False, 0.15, 0.003)
    band(
        [
            (x + 0.007 * sin(t), -0.11, z + 0.01 * cos(t))
            for t in [k * pi / 5 for k in range(11)]
        ],
        0.0013,
        gold,
        1,
        10,
    )
band(
    [
        (-0.11, -0.097, 1.644),
        (-0.084, -0.109, 1.69),
        (-0.045, -0.11, 1.739),
        (-0.015, -0.072, 1.772),
    ],
    0.004,
    ink,
    1,
    14,
    False,
    0.6,
    0.002,
)
F.save("spirit043_crown", "Head")
F = Form()
for side in [-1, 1]:
    for P in [
        [(0.005, 1.42), (0.014, 1.452), (0.035, 1.48)],
        [(0.005, 1.33), (0.016, 1.37), (0.035, 1.383), (0.043, 1.371), (0.033, 1.366)],
        [(0.003, 1.393), (0.017, 1.403), (0.028, 1.396), (0.019, 1.389)],
        [(0.008, 1.30), (0.026, 1.34), (0.065, 1.357), (0.084, 1.383)],
        [(0.013, 1.31), (0.041, 1.331), (0.06, 1.329), (0.066, 1.341)],
    ]:
        stroke([(side * x, z) for x, z in P], 0.0027, gold, 1, 0.006, "bodysuit", 16)
for radius, c, idx in [(0.015, gold, 1), (0.009, teal, 2)]:
    for j in range(17):
        a = j * pi / 8
        F.row(
            [
                (0, -0.069, 1.412),
                (radius * cos(a), -0.065 + radius * 0.5, 1.412 + radius * sin(a)),
            ],
            c,
            idx,
            j,
        )
F.save("spirit043_pendant", "Chest")
F = Form()
for j in range(6):
    side = (-1) ** j
    k = j // 2
    x = 0.10 + 0.055 * k
    z = 0.095 + 0.095 * k + side * 0.038
    P = [
        (side * 0.1, 0.023, 0.85),
        (side * 0.16, 0.033, 0.63),
        (side * (0.065 + 0.04 * k) + 0.077, -0.05, 0.45),
        (side * x - 0.04, -0.08, z),
        (side * (x + 0.068) - 0.04, -0.042, z + 0.025),
        (side * (x + 0.06) - 0.04, 0.005, z + 0.089),
        (side * (x + 0.025) - 0.04, 0.01, z + 0.071),
    ]
    band(P, 0.037 - 0.011 * k, (0.13, 0.81, 0.75), 3, 25, False, 1, 0.03)
    band([(a, y - 0.034, h) for a, y, h in P], 0.0025, (0.2, 0.77, 0.73), 2, 24)
F.save("spirit043_aurora", None)
rig.data.pose_position = "POSE"
b.context.view_layer.update()
graph = b.context.evaluated_depsgraph_get()
print(
    "TRIANGLES",
    sum(
        len(o.evaluated_get(graph).data.loop_triangles)
        for o in s.objects
        if o.type == "MESH"
    ),
    flush=True,
)
b.ops.wm.save_as_mainfile(filepath=str(out / "spirit_v043.blend"))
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
s.cycles.samples = 4
s.render.resolution_x = 480
s.render.resolution_y = 600
for name, scale, z in [("face", 0.455, 1.626), ("front", 2.22, 0.98)]:
    s.camera.location.z = z
    s.camera.data.ortho_scale = scale
    s.render.filepath = str(out / (name + ".png"))
    b.ops.render.render(write_still=True)
