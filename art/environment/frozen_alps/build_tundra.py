"""Original wind-combed tussock and evergreen dwarf shrub for the L-11 outpost.
Run blender -b --factory-startup --python art/environment/frozen_alps/build_tundra.py
One double-sided, vertex-painted mesh per species. Soil is Z=0 in metres.
"""
from math import cos, sin, tau
from pathlib import Path
from random import Random

import bpy
from mathutils import Vector as V

OUT = Path(__file__).resolve().parents[3] / "assets/models/frozen_alps"
UP, WIND = V((0, 0, 1)), V((.055, -.025, 0))
FROST = V((.57, .67, .70))
rng = Random(4713)
rand = rng.uniform
verts, faces, colors = [], [], []


def radial(a):
    return V((cos(a), sin(a), 0))


def row(points, shades, prior=None):
    start = len(verts)
    verts.extend(points)
    colors.extend(shades)
    if prior is not None:
        for i in range(len(points) - 1):
            faces.append((prior + i, start + i, start + i + 1, prior + i + 1))
    return start


def grass():
    for i in range(93):
        a = i * 2.4 + rand(-.3, .3)
        r = rand(.03, 1)
        root = radial(a) * (.13 * r) - UP * .025
        height = rand(.31, .50) * (1 - .57 * r ** 2)
        outward = radial(a + rand(-.7, .7)) * (.045 + r * .21) + WIND
        pigment = V((.091, .15, .069)).lerp(V((.42, .30, .11)), rand(0, .88))
        frost = rand(.24, .94)
        width = rand(.009, .017)
        prior = None
        for t, taper in [(0, .7), (.48, 1), (.84, .55), (1, .034)]:
            p = root + UP * (height * (1.47 * t - .47 * t*t)) + outward * t*t
            edge = radial(a + 1.57 + t * .74) * width * taper
            color = (pigment * (.16 + .94*t)).lerp(FROST, frost * t**6)
            prior = row([p-edge, p+edge], [color * .77, color], prior)


def shrub():
    bark = V((.11, .061, .034))
    for j in range(8):
        a = j * 2.4
        radius = .049 * j
        height = rand(.58, .68) - radius * .79
        delta = radial(a) * radius + WIND + UP * height
        root = radial(a) * .052 - UP * .028
        prior = None
        for t in (0, .49, 1):
            p = root + delta * t
            prior = row([p + radial(k*tau/4) * (.019 - .015*t) for k in range(5)],
                        [bark * (.35 + t)] * 5, prior)
        for leaf in range(14):
            h = .29 + leaf * .054
            az = a + leaf * 2.4 + rand(-.3, .3)
            distance = rand(.13, .21) * (1.23 - .43*h)
            direction = radial(az)
            length = direction * distance
            across = radial(az + tau/4) * rand(.037, .064)
            sage = V((.044, .107, .076)).lerp(V((.235, .288, .133)), rand(.06, .87))
            base = root + delta*h
            frost = rand(.12, .77) * h
            prior = None
            for t, span in [(0, .05), (.43, .87), (.76, 1), (1, .04)]:
                mid = base + length*t + UP * distance * (1.2*t - (1.7-h)*t*t)
                side = across * span
                color = sage * (.35 + .78*t) * (.42 + h*.66)
                rim = color.lerp(FROST, frost*t*t)
                prior = row([mid-side, mid + UP*.018*span, mid+side],
                            [rim, color * 1.24, rim * .76], prior)


def export(species):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    verts.clear()
    colors.clear()
    faces.clear()
    species()
    name = "tundra_" + species.__name__
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    paint = mesh.color_attributes.new(name="Foliage", type="FLOAT_COLOR", domain="POINT")
    for sample, rgb in zip(paint.data, colors):
        sample.color = (*rgb, 1)
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    leaf = nodes.new("ShaderNodeVertexColor")
    leaf.layer_name = paint.name
    shader = nodes.get("Principled BSDF")
    shader.inputs["Roughness"].default_value = .83
    mat.node_tree.links.new(leaf.outputs["Color"], shader.inputs["Base Color"])
    mesh.materials.append(mat)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    bpy.ops.export_scene.gltf(filepath=str(OUT / (name + ".glb")), export_format="GLB",
                              export_vertex_color="ACTIVE", export_yup=True)


export(grass)
export(shrub)
