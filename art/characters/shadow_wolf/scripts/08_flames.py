"""SW-2 step 08: flame mane and flame tail as mesh cards (geometry only).

  blender --background <latest shadow_wolf_v###.blend> --python 08_flames.py
Replaces the flame objects if they exist. v009 used narrow pointed blades,
which read as quills; v010 (fix round) uses wide, wavy flame-tongue ribbons:
narrow root, widest at about a third, pointed tip, uneven wavy edges, rising
from the head, neck and back ridge, sweeping back and flicking up (side crop:
tallest tip about 1.5 m over the hips; front crop: a central flame above the
head, tongues flaring out on both sides; top crop: a broad mass between the
plates). Cards are crossed: upright (read from the side), facing forward (front)
and lying flatter (top view, the game camera).
Stage 2 cards are two sheets 3 mm apart, so they show from both sides in the
clay previews (22 tris a card); Stage 3 makes them single sheets with the UV
and vertex-colour layout the VFX shader needs (tech doc section 2), half the
triangles. They carry "no_outline" (the game draws no ink hull on them).
Temporary preview colour violet; no materials yet.
"""
import math
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import wolf_lib as W  # noqa: E402
from mathutils import Vector as V  # noqa: E402

W.open_latest_check()
su = W.su
SIDE, FRONT, TOP = (1, 0, 0), (0, 1, 0.25), (0, -0.35, 1)

# (root, tip, width, facing, lift): lift > 0.8 rises and falls, < 0.7 flicks up at the tip
MANE = [((0, -0.56, 0.96), (0, -0.40, 1.34), .20, SIDE, .9),
        ((0.02, -0.46, 0.95), (0.02, -0.12, 1.40), .26, SIDE, .7),
        ((-0.02, -0.32, 0.93), (-0.02, 0.12, 1.47), .28, SIDE, .6),
        ((0.02, -0.15, 0.90), (0.02, 0.42, 1.52), .28, SIDE, .55),
        ((-0.02, 0.02, 0.87), (-0.02, 0.50, 1.30), .22, SIDE, .6),
        ((0, 0.16, 0.85), (0, 0.46, 1.05), .16, SIDE, .7),
        ((0, -0.53, 0.97), (0.03, -0.42, 1.56), .22, FRONT, .9)]
for s in (1, -1):
    MANE += [((0.08 * s, -0.50, 0.95), (0.24 * s, -0.38, 1.33), .18, FRONT, .9),
             ((0.14 * s, -0.36, 0.92), (0.32 * s, -0.20, 1.22), .16, FRONT, .8),
             ((0.06 * s, -0.42, 0.96), (0.20 * s, 0.12, 1.12), .22, TOP, .7),
             ((0.06 * s, -0.16, 0.93), (0.17 * s, 0.40, 1.08), .20, TOP, .7)]
TAIL = [((0, 0.50, 0.80), (0, 0.93, 0.98), .16, SIDE, .5),
        ((0, 0.62, 0.72), (0, 0.96, 0.72), .14, SIDE, .6),
        ((0, 0.55, 0.78), (0, 0.97, 0.82), .18, (0, 0, 1), .6)]
for s in (1, -1):
    TAIL += [((0.03 * s, 0.60, 0.75), (0.15 * s, 0.94, 0.74), .12, (0, 0, 1), .6)]


def ribbon(verts, faces, p0, p3, width, facing, lift, phase, nseg=6):
    p0, p3 = V(p0), V(p3)
    d = p3 - p0
    p1 = p0 + V((0.08 * d.x, 0.05 * d.y, 0.6 * d.z))           # rises first
    p2 = p0 + V((0.75 * d.x, 0.8 * d.y, lift * d.z))           # then sweeps back
    n = V(facing).normalized()
    left, right = [], []
    for k in range(nseg):
        s = k / nseg
        c = su.cubic(p0, p1, p2, p3, s)
        t = su.cubic_tan(p0, p1, p2, p3, s)
        nn = (n - t * n.dot(t)).normalized()
        wd = t.cross(nn).normalized()
        wp = width * (0.5 + 0.5 * math.sin(math.pi * s / 0.6)) if s <= 0.3 else width * ((1 - s) / 0.7) ** 0.85
        left.append(c + wd * wp * (0.5 + 0.13 * math.sin(5.5 * s + phase)))
        right.append(c - wd * wp * (0.5 - 0.13 * math.sin(5.5 * s + phase + 1.3)))
    for off, back in ((0.0, False), (-0.003, True)):
        L = su.add_verts(verts, [p + n * off for p in left])
        R = su.add_verts(verts, [p + n * off for p in right])
        tip = len(verts)
        verts.append(p3 + n * off)
        sheet = [(L[k], R[k], R[k + 1], L[k + 1]) for k in range(nseg - 1)] + [(L[-1], R[-1], tip)]
        faces.extend([f[::-1] for f in sheet] if back else sheet)


def cards(name, table, phase0):
    verts, faces = [], []
    for i, (p0, p3, w, facing, lift) in enumerate(table):
        ribbon(verts, faces, p0, p3, w, facing, lift, phase0 + i * 1.7)
    obj = W.build(name, verts, faces, "ACCESSORIES", W.C_FLAME, recalc=False)
    obj["no_outline"] = True


cards("shadow_wolf_mane_flame", MANE, 0.0)
cards("shadow_wolf_tail_flame", TAIL, 0.9)
W.io.save_next(W.CID, __file__, "flame cards fix round: wide wavy flame-tongue ribbons, crossed side/front/top "
               "(mane 15, tail 5), two-sheet for review")
