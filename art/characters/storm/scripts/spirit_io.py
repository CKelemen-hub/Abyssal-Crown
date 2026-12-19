"""Versioned save helper for Spirit Companion (Seren) inside art/characters/storm/blender/.

Saves art/characters/storm/blender/spirit_v###.blend and appends to
art/characters/storm/blender/version_log.txt without touching art/scripts/blend_io.py.
"""

import bpy
import datetime
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parents[4]
BLENDER_DIR = ROOT / "art" / "characters" / "storm" / "blender"


def list_spirit_versions():
    BLENDER_DIR.mkdir(parents=True, exist_ok=True)
    pat = re.compile(r"^spirit_v(\d{3})\.blend$")
    out = []
    for p in BLENDER_DIR.iterdir():
        m = pat.match(p.name)
        if m:
            out.append((int(m.group(1)), p))
    return sorted(out)


def save_spirit_next(script, note=""):
    bpy.context.preferences.filepaths.save_version = 0
    v = list_spirit_versions()
    n = v[-1][0] + 1 if v else 1
    path = BLENDER_DIR / ("spirit_v%03d.blend" % n)
    assert not path.exists(), "refusing to overwrite %s" % path
    bpy.ops.wm.save_as_mainfile(filepath=str(path), compress=False, copy=False,
                                relative_remap=True)
    try:
        bpy.ops.file.make_paths_relative()
        bpy.ops.wm.save_mainfile(compress=False)
    except Exception as e:  # noqa: BLE001
        print("note: could not make paths relative:", e)
    log = BLENDER_DIR / "version_log.txt"
    with open(log, "a", encoding="utf-8") as f:
        f.write("%s  %s  %s  %s\n" % (
            path.name, datetime.datetime.now().strftime("%Y-%m-%d %H:%M"),
            pathlib.Path(script).name, note))
    print("SAVED", path)
    return path
