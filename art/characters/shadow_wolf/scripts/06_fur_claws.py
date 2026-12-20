"""SW-2 step 06: fur masses and fringes, and claws.

  blender --background <latest shadow_wolf_v###.blend> --python 06_fur_claws.py
shadow_wolf_fur: the neck ruff (a collar from the back of the head to the
shoulders, wrapping under the throat; its rim is a ring of spikes, longest at the
chest front where it hangs as the bib to about 0.38 m), cheek tufts, bib, belly,
elbow, thigh, gaskin and hock fringes, croup spikes and tail-end tufts.
shadow_wolf_claws: four hooked claws per paw (3-sided, open base inside the toe).
Both are separate in Stage 2 for review and merge into shadow_wolf_body in Stage 3.
"""
import math
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import bmesh  # noqa: E402
import wolf_lib as W  # noqa: E402
from mathutils import Vector as V  # noqa: E402

W.open_latest_check()
su = W.su
verts, faces = [], []

# --- neck ruff: open collar, spiky rim -----------------------------------------
AX = [V((0, -0.53, 0.905)), V((0, -0.47, 0.84)), V((0, -0.41, 0.76)), V((0, -0.36, 0.69))]
RAD = [(.118, .118, .112), (.155, .15, .15), (.195, .17, .19), (.215, .18, .21)]   # w, top, bottom
N = 16
rings = []
for i, (c, (w, t, b)) in enumerate(zip(AX, RAD)):
    tan = (AX[min(i + 1, 3)] - AX[max(i - 1, 0)]).normalized()
    side, up = W.frame_for(tan, V((0, 0, 1)))
    pts = W.ring2(c, side, up, w, t, b, N, 2.0)
    if i == 3:
        rim = []
        for k, p in enumerate(pts):
            rad = p - c
            if k % 2 == 0:
                q = c + rad * 1.3 + tan * 0.09
                if math.sin(2 * math.pi * k / N) < -0.6:        # chest front: the bib
                    q += V((0, -0.02, -0.07))
            else:
                q = c + rad * 1.02 + tan * 0.01
            rim.append(q)
        pts = rim
    rings.append(su.add_verts(verts, pts))
for a, b in zip(rings[:-1], rings[1:]):
    su.bridge(faces, a, b)
ruff_faces = len(faces)


def tuft(root, d, length, width, flat, **kw):
    W.tuft(verts, faces, root, d, length, width, flat=flat, nseg=3, nring=4, **kw)


for s in (1, -1):
    tuft((0.11 * s, -0.60, 0.80), (0.8 * s, 0.5, -0.45), 0.09, 0.055, (0, 1, 0))          # cheek
    tuft((0.105 * s, -0.56, 0.87), (0.85 * s, 0.55, 0.05), 0.08, 0.05, (0, 1, 0))
    tuft((0.065 * s, -0.50, 0.62), (0.15 * s, -0.05, -1), 0.14, 0.065, (0, -1, 0.1))     # bib side
    for y, z, x in ((-0.22, 0.50, 0.13), (-0.08, 0.52, 0.12), (0.06, 0.55, 0.11)):     # belly
        tuft((x * s, y, z), (0.25 * s, 0.45, -1), 0.08, 0.05, (s, 0, 0))
    tuft((0.18 * s, -0.19, 0.47), (0.2 * s, 1, -0.5), 0.07, 0.04, (s, 0, 0))             # elbow
    tuft((0.10 * s, 0.48, 0.58), (0.2 * s, 1, -0.4), 0.07, 0.045, (s, 0, 0))             # thigh
    tuft((0.11 * s, 0.46, 0.50), (0.2 * s, 1, -0.4), 0.065, 0.04, (s, 0, 0))
    tuft((0.17 * s, 0.35, 0.40), (s, 0.6, -0.5), 0.05, 0.035, (0, 0, 1))                 # gaskin
    tuft((0.135 * s, 0.505, 0.255), (0, 1, 0.25), 0.06, 0.035, (s, 0, 0))                # hock
    tuft((0.035 * s, 0.69, 0.65), (0.35 * s, 1, -0.45), 0.09, 0.045, (0, 0, 1))          # tail end
tuft((0, -0.52, 0.60), (0, -0.1, -1), 0.20, 0.08, (0, -1, 0.1))                          # bib centre
for y, z in ((0.02, 0.845), (0.14, 0.83), (0.26, 0.83), (0.38, 0.80)):                   # croup
    tuft((0, y, z), (0, 1, 0.35), 0.07, 0.05, (1, 0, 0))
tuft((0, 0.70, 0.68), (0, 1, -0.2), 0.10, 0.05, (0, 0, 1))                               # tail tip
tuft((0, 0.64, 0.66), (0, 0.6, -1), 0.06, 0.04, (1, 0, 0))

fur = W.build("shadow_wolf_fur", verts, faces, "BODY", W.C_FUR)
# The ruff is an open surface: make sure its faces point away from its axis.
bm = bmesh.new()
bm.from_mesh(fur.data)
bm.faces.ensure_lookup_table()
flip = []
for f in bm.faces[:ruff_faces]:
    c = f.calc_center_median()
    seg = AX[-1] - AX[0]
    t = max(0.0, min(1.0, (c - AX[0]).dot(seg) / seg.length_squared))
    if f.normal.dot(c - (AX[0] + seg * t)) < 0:
        flip.append(f)
bmesh.ops.reverse_faces(bm, faces=flip)
bm.to_mesh(fur.data)
bm.free()
fur.data.update()
print("ruff faces flipped:", len(flip), "of", ruff_faces)

# --- claws: at the toes of 05's paws ----------------------------------------------
cv, cf = [], []
for s in (1, -1):
    for x, toe_y, w in ((0.200, -0.40, 0.068), (0.145, 0.30, 0.058)):
        for dx, back in ((-0.64, 0.016), (-0.22, 0.0), (0.22, 0.0), (0.64, 0.016)):
            root = (s * x + dx * w, toe_y + back - 0.025, 0.028)
            W.tuft(cv, cf, root, (0, -1, -0.55), 0.04, 0.016, flat=(1, 0, 0), bend=(0, 0, -0.01),
                   nseg=2, nring=3)
W.build("shadow_wolf_claws", cv, cf, "BODY", W.C_CLAW)

W.io.save_next(W.CID, __file__, "fur: neck ruff with bib, cheek/bib/belly/elbow/thigh/gaskin/hock/croup/tail tufts; claws")
