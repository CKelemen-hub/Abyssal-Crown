"""Shared Blender helpers: versioned saves, collections, mesh creation.

Used by every character's step scripts. Import it like this at the top of a
step script (Blender runs it with --python, so __file__ is set):

    import sys, pathlib
    sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[4] / "art" / "scripts"))
    import blend_io as io

Rules it enforces (docs/asset-pipeline.md section 2):
- every save makes the next <id>_v###.blend, never overwriting an older one;
- no compression, no .blend1 backups;
- approved files (<id>_stageN_approved.blend) are never written by save_next().

Set the environment variable ART_SCRATCH_SAVE=<path.blend> to save an
iteration somewhere else (for example the session scratchpad) instead of
making a new project version. Nothing is logged then.
"""

import bpy
import datetime
import os
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parents[2]
ART = ROOT / "art"


def char_dir(cid):
    return ART / "characters" / cid


def blender_dir(cid):
    d = char_dir(cid) / "blender"
    d.mkdir(parents=True, exist_ok=True)
    return d


def list_versions(cid):
    pat = re.compile(r"^%s_v(\d{3})\.blend$" % re.escape(cid))
    out = []
    for p in blender_dir(cid).iterdir():
        m = pat.match(p.name)
        if m:
            out.append((int(m.group(1)), p))
    return sorted(out)


def latest_version_path(cid):
    v = list_versions(cid)
    return v[-1][1] if v else None


def check_opened_latest(cid):
    """Warn when the open file is not the latest saved version."""
    cur = bpy.data.filepath
    lat = latest_version_path(cid)
    if lat and cur and pathlib.Path(cur).resolve() != lat.resolve():
        print("WARNING: open file %s is not the latest version %s" % (cur, lat))


def save_next(cid, script, note=""):
    """Save the next version of the character file and log it."""
    bpy.context.preferences.filepaths.save_version = 0  # no .blend1
    scratch = os.environ.get("ART_SCRATCH_SAVE")
    if scratch:
        path = pathlib.Path(scratch)
        path.parent.mkdir(parents=True, exist_ok=True)
    else:
        v = list_versions(cid)
        n = v[-1][0] + 1 if v else 1
        path = blender_dir(cid) / ("%s_v%03d.blend" % (cid, n))
        assert not path.exists(), "refusing to overwrite %s" % path
    if "approved" in path.name:
        raise RuntimeError("save_next never writes approved files")
    bpy.ops.wm.save_as_mainfile(filepath=str(path), compress=False, copy=False,
                                relative_remap=True)
    try:
        bpy.ops.file.make_paths_relative()
        bpy.ops.wm.save_mainfile(compress=False)
    except Exception as e:  # noqa: BLE001
        print("note: could not make paths relative:", e)
    if not scratch:
        log = blender_dir(cid) / "version_log.txt"
        with open(log, "a", encoding="utf-8") as f:
            f.write("%s  %s  %s  %s\n" % (
                path.name, datetime.datetime.now().strftime("%Y-%m-%d %H:%M"),
                pathlib.Path(script).name, note))
    print("SAVED", path)
    return path


# ---------------------------------------------------------------- scene utils

def ensure_collection(name, parent=None):
    col = bpy.data.collections.get(name)
    if col is None:
        col = bpy.data.collections.new(name)
    parent = parent or bpy.context.scene.collection
    if col.name not in [c.name for c in parent.children]:
        parent.children.link(col)
    return col


def move_to_collection(obj, col_name):
    col = ensure_collection(col_name)
    for c in list(obj.users_collection):
        c.objects.unlink(obj)
    col.objects.link(obj)


def remove_object(name):
    obj = bpy.data.objects.get(name)
    if obj is None:
        return
    data = obj.data
    bpy.data.objects.remove(obj, do_unlink=True)
    if data is not None and getattr(data, "users", 1) == 0:
        if isinstance(data, bpy.types.Mesh):
            bpy.data.meshes.remove(data)
        elif isinstance(data, bpy.types.Curve):
            bpy.data.curves.remove(data)


def remove_objects_with_prefix(prefix):
    for o in [o for o in bpy.data.objects if o.name.startswith(prefix)]:
        remove_object(o.name)


def mesh_object(name, verts, faces, col_name, smooth=True, replace=True):
    """Create (or replace) a mesh object from vertex and face lists."""
    if replace:
        remove_object(name)
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(map(float, v)) for v in verts], [], [tuple(f) for f in faces])
    me.validate(clean_customdata=False)
    me.update()
    obj = bpy.data.objects.new(name, me)
    ensure_collection(col_name).objects.link(obj)
    if smooth:
        for p in me.polygons:
            p.use_smooth = True
    return obj


def add_subsurf(obj, levels=2, render_levels=None, name="Subdivision"):
    m = obj.modifiers.get(name) or obj.modifiers.new(name, "SUBSURF")
    m.levels = levels
    m.render_levels = levels if render_levels is None else render_levels
    return m


def add_solidify(obj, thickness, offset=-1.0, name="Solidify"):
    m = obj.modifiers.get(name) or obj.modifiers.new(name, "SOLIDIFY")
    m.thickness = thickness
    m.offset = offset
    m.use_even_offset = True
    return m


def set_preview_color(obj, rgba):
    """Colour used by render_previews.py (Workbench object colour)."""
    obj["preview_color"] = list(rgba)


def scene_units_metric():
    s = bpy.context.scene
    s.unit_settings.system = "METRIC"
    s.unit_settings.scale_length = 1.0
    s.unit_settings.length_unit = "METERS"
