"""Shadow Stage 2, step 05: eye placement (shadow_eye_L, shadow_eye_R).

Run on the latest version (needs shadow_head):
  blender --background art/characters/shadow/blender/shadow_v###.blend \
      --python art/characters/shadow/scripts/05_eyes.py
Replaces the eye objects and saves the next version.

Each eye is a thin, slightly domed lens with the sharp anime eye outline
(fairly straight upper lid, outer corner a little raised, flatter lower lid),
set into the socket of shadow_head: the lens centre is placed just proud of the
socket floor, found by casting a ray at the head, and turned a little outwards
to follow the curve of the face.

Separate objects because the irises get the emissive material later (left eye
teal with a violet ring, right eye crimson with the fang sigil; shadow.md
section 7) and socket_eye_L/R attach at their centres.
"""

import bpy
import math
import sys
import pathlib

from mathutils import Vector
from mathutils.bvhtree import BVHTree

HERE = pathlib.Path(__file__).resolve()
ROOT = HERE.parents[4]
sys.path.insert(0, str(ROOT / "art" / "scripts"))
import blend_io as io  # noqa: E402

CID = "shadow"

EYE_X = 0.0335        # eye centre distance from the middle
EYE_Z = 1.7290        # eye line
HALF_W = 0.0168       # half the eye width (inner to outer corner)
UPPER = 0.0090        # upper lid height above the corner line
LOWER = 0.0052        # lower lid depth below it
CORNER_IN_Z = -0.0016  # inner corner height (relative to the centre)
CORNER_OUT_Z = 0.0012  # outer corner height
PROUD = 0.0010        # lens centre in front of the socket floor
DOME = 0.0022         # how far the edges sit behind the centre
YAW_DEG = 13.0        # turned outwards to follow the face
THICK = 0.0012


def lid(s, amp, peak):
    """0 at both corners, amp at s = peak (s from 0 inner to 1 outer)."""
    if s <= peak:
        x = s / peak
    else:
        x = (1 - s) / (1 - peak)
    return amp * math.sin(math.pi / 2 * x) ** 0.85


def build_eye(side, bvh):
    ns, nt = 14, 6
    # find the socket floor at the eye centre
    origin = Vector((side * EYE_X, -0.3, EYE_Z))
    hit, nrm, _, _ = bvh.ray_cast(origin, Vector((0, 1, 0)))
    floor_y = hit.y if hit else -0.078
    yc = floor_y - PROUD
    faces = []
    verts = []  # built for the left eye, mirrored for the right
    for i in range(ns + 1):
        s = i / ns
        u = -HALF_W + 2 * HALF_W * s
        base = CORNER_IN_Z + (CORNER_OUT_Z - CORNER_IN_Z) * s
        vu = base + lid(s, UPPER, 0.42)
        vl = base - lid(s, LOWER, 0.58)
        for j in range(nt + 1):
            t = j / nt
            v = vl + (vu - vl) * t
            ru = u / HALF_W
            rv = (v - (vl + vu) / 2) / max((vu - vl) / 2, 1e-6)
            back = DOME * min(ru * ru * 0.85 + rv * rv * 0.35, 1.0)
            a = math.radians(YAW_DEG)
            # left eye frame: u along +x, depth along +y; turned so the outer
            # corner sits further back than the inner one
            x = u * math.cos(a) - back * math.sin(a)
            y = u * math.sin(a) + back * math.cos(a)
            verts.append((side * (EYE_X + x), yc + y, EYE_Z + v))
    for i in range(ns):
        for j in range(nt):
            a = i * (nt + 1) + j
            b = (i + 1) * (nt + 1) + j
            faces.append((a, b, b + 1, a + 1))
    name = "shadow_eye_%s" % ("L" if side > 0 else "R")
    obj = io.mesh_object(name, verts, faces, "HEAD")
    # make normals face forward (-Y)
    obj.data.update()
    if obj.data.polygons[len(faces) // 2].normal.y > 0:
        for p in obj.data.polygons:
            p.flip()
    io.add_solidify(obj, THICK, offset=1.0)
    io.set_preview_color(obj, (0.16, 0.16, 0.19, 1.0))
    obj["socket_hint"] = "socket_eye_%s at the lens centre, pointing forward" % ("L" if side > 0 else "R")
    return obj


def main():
    io.check_opened_latest(CID)
    head = bpy.data.objects["shadow_head"]
    dg = bpy.context.evaluated_depsgraph_get()
    bvh = BVHTree.FromObject(head, dg)
    for side in (1, -1):
        build_eye(side, bvh)
    io.save_next(CID, __file__, "eye lenses placed in the sockets")


if __name__ == "__main__":
    main()
