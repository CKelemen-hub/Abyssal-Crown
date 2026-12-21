"""From the repository root, run python tools/art_budget.py [--apply]. Requires Pillow."""

import argparse
from collections import Counter
import json
from pathlib import Path
import re
import struct

from PIL import Image


def cap(path):
    area, kind = path.parts[1:3]
    if path.parts[0] == "Vefects" or area == "vfx" or kind == "vfx":
        return 1024
    if area == "environment" or kind in {
        "shadow",
        "storm",
        "pbr",
        "weapons",
        "sovereign",
        "alps_matriarch",
    }:
        return 2048
    return 1024


def audit(apply):
    count = Counter()
    before = after = 0
    for folder in ("assets", "Vefects"):
        for meta in sorted(Path(folder).rglob("*.import")):
            if folder == "Vefects" and ("Demo" in meta.parts or "Scene" in meta.parts):
                continue
            data = meta.read_text(encoding="utf-8")
            if 'importer="texture"' not in data:
                continue
            path = meta.with_suffix("")
            with Image.open(path) as image:
                w, h = image.size
            limit = cap(path)
            old = int(re.search(r"^process/size_limit=(\d+)", data, re.M)[1])
            size = min(old or max(w, h), max(w, h))
            before += w * h
            after += w * h * (min(size, limit) / max(w, h)) ** 2
            count["textures"] += 1
            if size > limit:
                count["over"] += 1
                print(limit, path)
                if apply:
                    meta.write_bytes(
                        meta.read_bytes().replace(
                            f"process/size_limit={old}".encode(),
                            f"process/size_limit={limit}".encode(),
                        )
                    )
    for path in sorted(Path("assets").rglob("*.glb")):
        with path.open("rb") as f:
            magic, version, _, length, tag = struct.unpack("<4sIIII", f.read(20))
            if magic != b"glTF" or version != 2 or tag != 0x4E4F534A:
                raise ValueError(f"Check Git LFS for {path}")
            doc = json.loads(f.read(length))
        triangles = sum(
            doc["accessors"][p.get("indices", p["attributes"]["POSITION"])]["count"]
            // 3
            for m in doc["meshes"]
            for p in m["primitives"]
            if p.get("mode", 4) == 4
        )
        count["models"] += 1
        if "meshes/generate_lods=true" not in Path(str(path) + ".import").read_text():
            count["missing_lod"] += 1
        print(triangles, path)
    print(
        dict(count),
        "source MP",
        round(before / 1e6, 1),
        "capped MP",
        round(after / 1e6, 1),
    )
    return bool(count["missing_lod"] or (not apply and count["over"]))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--apply", action="store_true")
    raise SystemExit(audit(parser.parse_args().apply))
