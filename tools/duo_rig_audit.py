"""Read-only audit. Run with Blender 5.3 Python: python tools/duo_rig_audit.py --version v043.

Use --version v042 for a baseline or --model storm / spirit for one artist's build.
No files are saved by Blender. Redirect stdout or use --report to save the summary.
"""

import argparse
from collections import Counter
from pathlib import Path
import sys

import bpy
import numpy as np

ROOT = Path(__file__).resolve().parents[1] / "art/characters/storm"
MODELS = {
    "storm": ("rebuild", 30000, 50000),
    "spirit": ("spirit_rebuild", 15000, 25000),
}


def open_model(key, version):
    path = ROOT / MODELS[key][0] / version / f"{key}_{version}.blend"
    if not path.is_file():
        raise FileNotFoundError(path)
    bpy.ops.wm.open_mainfile(filepath=str(path), use_scripts=False)
    return bpy.data.objects[key + "_rig"]


def matrix_values(matrix):
    return tuple(round(value, 5) for row in matrix for value in row)


def signature(rig):
    bones = {
        b.name: (
            b.parent.name if b.parent else None,
            b.use_deform,
            matrix_values(b.matrix_local),
            round(b.length, 5),
        )
        for b in rig.data.bones
    }
    actions = {a.name: tuple(a.frame_range) for a in bpy.data.actions}
    tracks = {
        t.name: [
            (s.action.name, s.frame_start, s.frame_end, s.scale, s.repeat)
            for s in t.strips
        ]
        for t in rig.animation_data.nla_tracks
    }
    return {"bones": bones, "actions": actions, "tracks": tracks}


def sample_tracks(rig, objects):
    """Isolate each NLA track. Check matrices and evaluated coordinates in scene space."""
    scene = bpy.context.scene
    rig.data.pose_position = "POSE"
    anim = rig.animation_data
    anim.action = None
    anim.use_nla = True
    for track in anim.nla_tracks:
        track.is_solo = False
    for track in anim.nla_tracks:
        for other in anim.nla_tracks:
            other.mute = other != track
        for strip in track.strips:
            for frame in np.linspace(strip.frame_start, strip.frame_end, 3):
                scene.frame_set(int(frame), subframe=float(frame % 1))
                deps = bpy.context.evaluated_depsgraph_get()
                pose = rig.evaluated_get(deps).pose
                matrices = np.array(
                    [
                        matrix_values(pose.bones[name].matrix)
                        for name in sorted(pose.bones.keys())
                    ]
                )
                sizes = {}
                for ob in objects:
                    obj = ob.evaluated_get(deps)
                    mesh = obj.data
                    coords = np.empty(len(mesh.vertices) * 3, np.float32)
                    mesh.vertices.foreach_get("co", coords)
                    mat = np.asarray(obj.matrix_world)
                    world = coords.reshape(-1, 3) @ mat[:3, :3].T + mat[:3, 3]
                    if (
                        not world.size
                        or not np.isfinite(world).all()
                        or np.abs(world).max() > 10
                    ):
                        raise ValueError(
                            f"Out of bounds: {ob.name}, {track.name}, {frame}"
                        )
                    sizes[ob.name] = (len(mesh.vertices), len(mesh.loop_triangles))
                yield (track.name, strip.name, float(frame)), matrices, sizes


def inspect_meshes(objects, rig, failures, notices):
    rig.data.pose_position = "REST"
    bpy.context.view_layer.update()
    graph = bpy.context.evaluated_depsgraph_get()
    deform = {b.name for b in rig.data.bones if b.use_deform}
    totals = Counter()
    sizes = {}
    for ob in objects:
        evaluated = ob.evaluated_get(graph)
        mesh = evaluated.data
        sizes[ob.name] = (len(mesh.vertices), len(mesh.loop_triangles))
        totals["vertices"] += len(mesh.vertices)
        totals["triangles"] += len(mesh.loop_triangles)
        totals["source triangles"] += len(ob.data.loop_triangles)
        if not mesh.polygons:
            failures.append(f"{ob.name} has no faces")
        if not mesh.uv_layers:
            totals["no UV"] += 1
        areas = np.empty(len(mesh.polygons), np.float32)
        mesh.polygons.foreach_get("area", areas)
        totals["zero-area faces"] += int((areas <= 1e-12).sum())
        degenerate = sum(tri.area <= 1e-12 for tri in mesh.loop_triangles)
        totals["zero-area triangles"] += degenerate
        if degenerate:
            notices.append(f"{ob.name} has {degenerate} zero-area triangles")
        if (
            ob.parent == rig
            and ob.parent_type == "BONE"
            and ob.parent_bone in rig.data.bones
        ):
            totals["rigid attachments"] += 1
            continue
        if not any(
            m.type == "ARMATURE"
            and m.object == rig
            and m.show_viewport
            and m.show_render
            for m in ob.modifiers
        ):
            failures.append(f"{ob.name} missing active armature or bone parent")
            continue
        indices = {g.index for g in ob.vertex_groups if g.name in deform}
        issues = Counter()
        for vertex in mesh.vertices:
            weights = [
                g.weight
                for g in vertex.groups
                if g.group in indices and g.weight > 1e-6
            ]
            totals["max influences"] = max(totals["max influences"], len(weights))
            if not weights:
                issues["unweighted"] += 1
            elif abs(sum(weights) - 1.0) > 1e-3:
                issues["not normalized"] += 1
            if len(weights) > 4:
                issues["over four influences"] += 1
        if issues:
            failures.append(f"{ob.name} {dict(issues)}")
        totals.update(issues)
    if totals["zero-area faces"]:
        notices.append("Inspect zero-area faces before export")
    if totals["no UV"]:
        notices.append(
            "Meshes without UVs need vertex or solid colours, or UVs for baking"
        )
    return sizes, totals


def audit(key, version, log):
    failures = []
    notices = []
    _, low, high = MODELS[key]
    reference = open_model(key, "v042")
    expected = signature(reference)
    baseline_meshes = {o.name for o in bpy.context.scene.objects if o.type == "MESH"}
    poses = {sample: matrices for sample, matrices, _ in sample_tracks(reference, [])}
    rig = open_model(key, version)
    current = signature(rig)
    log(f"\n{key} {version} against v042")
    for group, values in expected.items():
        changed = [
            name for name, value in values.items() if current[group].get(name) != value
        ]
        added = sorted(current[group].keys() - values.keys())
        log(
            f"{group}: {len(current[group])}, changed/missing {changed}, additions {added}"
        )
        if changed:
            failures.append(f"{group}: incompatible {changed}")
    objects = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    names = {ob.name for ob in objects}
    log(
        f"Mesh objects vs v042: {len(names - baseline_meshes)} added, {len(baseline_meshes - names)} removed"
    )
    images = [im for im in bpy.data.images if im.users and im.source == "FILE"]
    if not images:
        failures.append("No image textures")
    for im in images:
        if not im.packed_file or min(im.size) < 1 or max(im.size) > 2048:
            failures.append(
                f"Missing, unpacked or oversized texture: {im.name} {tuple(im.size)}"
            )
    log(
        f"Maps: {dict(Counter(tuple(im.size) for im in images))}, packed {sum(bool(im.packed_file) for im in images)}"
    )
    sizes, totals = inspect_meshes(objects, rig, failures, notices)
    log(
        f"{len(objects)} mesh objects, {len(set(m for o in objects for m in o.data.materials if m))} mesh materials"
    )
    if len({m for obj in objects for m in obj.data.materials if m}) > 4:
        notices.append(
            "Consolidate materials toward the 3–4 material target for runtime"
        )
    log(f"Mesh counts: {dict(totals)}")
    log(f"Evaluated triangle target {low}–{high}")
    if not low <= totals["triangles"] <= high:
        failures.append("Outside requested triangle range")
    checked = set()
    for sample, matrices, topology in sample_tracks(rig, objects):
        if not np.isfinite(matrices).all():
            failures.append(f"Invalid pose {sample}")
        if topology != sizes:
            failures.append(f"Evaluated vertex or triangle counts changed {sample}")
        if sample in poses:
            ref = poses[sample]
            if matrices.shape != ref.shape or not np.allclose(ref, matrices, atol=2e-5):
                failures.append(f"Pose mismatch {sample}")
            checked.add(sample)
    if checked != set(poses):
        failures.append("Missing baseline samples")
    log(
        f"Compared {len(checked)}/{len(poses)} start, middle and end pose samples: {', '.join(current['tracks'])}"
    )
    for message in notices:
        log("REVIEW: " + message)
    for message in failures:
        log("FAIL: " + message)
    log("Result: " + ("FAIL" if failures else "PASS"))
    return not failures


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--version", default="v043")
    parser.add_argument("--model", choices=MODELS)
    parser.add_argument("--report", type=Path)
    args = parser.parse_args(
        sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else None
    )
    lines = [f"Abyssal Crown | Blender {bpy.app.version_string} | duo rig audit"]
    results = []
    for key in [args.model] if args.model else MODELS:
        try:
            results.append(audit(key, args.version, lines.append))
        except (RuntimeError, ValueError, KeyError, FileNotFoundError) as error:
            lines.append(f"{key} FAIL: {error}")
            results.append(False)
    lines.append(
        "\nScope: Blender evaluation only. No collision, surface appearance, export, Godot or hardware performance claims."
    )
    text = "\n".join(lines) + "\n"
    print(text, flush=True)
    if args.report:
        args.report.write_text(text, encoding="utf-8")
    return 0 if all(results) else 1


if __name__ == "__main__":
    raise SystemExit(main())
