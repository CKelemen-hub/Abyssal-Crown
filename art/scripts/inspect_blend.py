"""Print what is in the open .blend: collections, objects, bounds, modifiers.

Usage:
  blender --background <file.blend> --python art/scripts/inspect_blend.py -- [--filter shadow_head]

Read-only: never saves. For each object: collection, type, vertex and face
counts (cage), world-space bounding box, modifiers, custom properties.
"""

import bpy
import sys

from mathutils import Vector


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    filt = argv[argv.index("--filter") + 1] if "--filter" in argv else ""
    print("FILE", bpy.data.filepath)
    for c in bpy.data.collections:
        print("COLLECTION %-12s objects=%d hide_render=%s" % (c.name, len(c.objects), c.hide_render))
    for o in sorted(bpy.data.objects, key=lambda o: o.name):
        if filt and filt not in o.name:
            continue
        col = o.users_collection[0].name if o.users_collection else "-"
        line = "%-28s %-10s %-8s" % (o.name, col, o.type)
        if o.type == "MESH":
            me = o.data
            bb = [o.matrix_world @ Vector(c) for c in o.bound_box]
            mn = Vector((min(v.x for v in bb), min(v.y for v in bb), min(v.z for v in bb)))
            mx = Vector((max(v.x for v in bb), max(v.y for v in bb), max(v.z for v in bb)))
            line += " v=%5d f=%5d  bb x[%.3f %.3f] y[%.3f %.3f] z[%.3f %.3f]" % (
                len(me.vertices), len(me.polygons), mn.x, mx.x, mn.y, mx.y, mn.z, mx.z)
            line += "  mods=" + ",".join(m.type for m in o.modifiers)
            line += "  mats=" + ",".join(m.name for m in me.materials if m)
        props = {k: o[k] for k in o.keys() if not k.startswith("_")}
        if props:
            line += "  props=" + str(props)[:160]
        if o.parent:
            line += "  parent=" + o.parent.name
        print(line)


main()
