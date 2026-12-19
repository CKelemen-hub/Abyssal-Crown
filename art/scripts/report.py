"""Count what is in the open .blend: triangles, materials, textures, bones.

Usage:
  blender --background <file.blend> --python art/scripts/report.py -- [--out report.txt]

Per mesh object (outside the REF collection):
- "cage" triangles: the mesh as stored, before modifiers;
- "evaluated" triangles: after modifiers (subdivision, solidify, mirror), which
  is what the previews show and roughly what an export with modifiers applied
  would contain.
Also lists materials, image textures with sizes, armatures with bone counts,
and objects whose transforms are not applied.
"""

import bpy
import sys
import pathlib

ROOT = pathlib.Path(__file__).resolve().parents[2]


def tri_count_mesh(me):
    return sum(max(len(p.vertices) - 2, 0) for p in me.polygons)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    out = None
    if "--out" in argv:
        out = pathlib.Path(argv[argv.index("--out") + 1])
        if not out.is_absolute():
            out = ROOT / out
    dg = bpy.context.evaluated_depsgraph_get()
    lines = []
    lines.append("File: %s" % pathlib.Path(bpy.data.filepath).name)
    lines.append("")
    lines.append("%-28s %-12s %8s %10s %6s  %s" % ("object", "collection", "cage", "evaluated",
                                                  "verts", "modifiers"))
    tot_cage = tot_eval = 0
    by_col = {}
    unapplied = []
    for o in sorted(bpy.data.objects, key=lambda o: (o.users_collection[0].name if o.users_collection else "", o.name)):
        if o.type != "MESH":
            continue
        cols = [c.name for c in o.users_collection]
        if "REF" in cols:
            continue
        cage = tri_count_mesh(o.data)
        ev = o.evaluated_get(dg)
        me = ev.to_mesh()
        evt = tri_count_mesh(me)
        nv = len(me.vertices)
        ev.to_mesh_clear()
        mods = ",".join("%s%s" % (m.type.lower(), (":%d" % m.levels) if m.type == "SUBSURF" else "")
                        for m in o.modifiers)
        col = cols[0] if cols else "-"
        lines.append("%-28s %-12s %8d %10d %6d  %s" % (o.name, col, cage, evt, nv, mods))
        tot_cage += cage
        tot_eval += evt
        c = by_col.setdefault(col, [0, 0])
        c[0] += cage
        c[1] += evt
        if any(abs(s - 1.0) > 1e-4 for s in o.scale) or any(abs(r) > 1e-4 for r in o.rotation_euler):
            unapplied.append(o.name)
    lines.append("%-28s %-12s %8d %10d" % ("TOTAL", "", tot_cage, tot_eval))
    lines.append("")
    lines.append("By collection (cage / evaluated):")
    for k, (a, b) in sorted(by_col.items()):
        lines.append("  %-12s %8d %10d" % (k, a, b))
    lines.append("")
    mats = [m for m in bpy.data.materials if m.users]
    lines.append("Materials (%d): %s" % (len(mats), ", ".join(m.name for m in mats) or "none"))
    imgs = [i for i in bpy.data.images if i.users and i.source in {"FILE", "GENERATED"}]
    lines.append("Textures (%d): %s" % (len(imgs), ", ".join("%s %dx%d" % (i.name, i.size[0], i.size[1]) for i in imgs) or "none"))
    arms = [o for o in bpy.data.objects if o.type == "ARMATURE"]
    if arms:
        for a in arms:
            deform = sum(1 for b in a.data.bones if b.use_deform)
            lines.append("Armature %s: %d bones (%d deforming)" % (a.name, len(a.data.bones), deform))
    else:
        lines.append("Bones: none (no armature yet)")
    lines.append("Objects with unapplied rotation/scale: %s" % (", ".join(unapplied) or "none"))
    text = "\n".join(lines)
    print(text)
    if out:
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_text(text + "\n", encoding="utf-8")
        print("WROTE", out)


main()
