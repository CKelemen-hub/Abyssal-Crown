"""SW-2 step 07: shoulder plates and foreleg gauntlets (rigid, own objects).

  blender --background <latest shadow_wolf_v###.blend> --python 07_armour.py
shadow_wolf_pauldron_L/R: three overlapping lames on an ellipsoid round the
shoulder (top lame outermost, lower edges flared and jagged), span about 0.70 m
(front crop), with spikes: two rising from the top outer edge, one at the rear
of each lame, one low at the front.
shadow_wolf_gauntlet_L/R: three overlapping flared cuffs from below the elbow to
the wrist, spikes along the rear edge and one rising at the outer top.
The sheet shows no back or neck plate, so none is built.
"""
import math
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import wolf_lib as W  # noqa: E402
from mathutils import Vector as V  # noqa: E402

W.open_latest_check()
su = W.su
NU, NV = 8, 3
RX, RY, RZ = 0.165, 0.185, 0.245
LAMES = [(0.45, 1.40, 1.31, 1.07), (0.0, 0.62, 1.25, 1.035), (-0.55, 0.12, 1.12, 1.0)]  # el0, el1, az, scale


def lame_fn(C, sgn, el0, el1, A, scale):
    def fn(u, v, inner):
        az = W.lerp(-A, A, u)
        el = W.lerp(el0, el1, v)
        if v == 0 and round(u * (NU - 1)) % 2 == 1:
            el -= 0.10                                     # jagged lower edge
        m = scale * (1 + 0.07 * (1 - v)) - (0.065 if inner else 0.0)
        return C + V((sgn * RX * m * math.cos(el) * math.cos(az), RY * m * math.cos(el) * math.sin(az),
                      RZ * m * math.sin(el)))
    return fn


def spike(verts, faces, root, d, length, width, flat):
    W.tuft(verts, faces, root, d, length, width, flat=flat, nseg=2, nring=4)


for sgn, sfx in ((1, "L"), (-1, "R")):
    C = V((sgn * 0.165, -0.30, 0.70))
    verts, faces = [], []
    fns = [lame_fn(C, sgn, *l) for l in LAMES]
    for fn in fns:
        W.shell(verts, faces, fn, NU, NV)
    top, mid, bot = fns
    spike(verts, faces, top(0.5, 0.45, False), (0.45 * sgn, 0.05, 1), 0.10, 0.04, (0, 1, 0))
    spike(verts, faces, top(0.75, 0.40, False), (0.4 * sgn, 0.4, 1), 0.07, 0.032, (0, 1, 0))
    for fn in fns:
        spike(verts, faces, fn(1.0, 0.5, False), (0.35 * sgn, 1, 0.1), 0.07, 0.035, (0, 0, 1))
    spike(verts, faces, bot(0.2, 0.0, False), (sgn, -0.3, -0.3), 0.05, 0.03, (0, 0, 1))
    W.build("shadow_wolf_pauldron_" + sfx, verts, faces, "ARMOUR", W.C_ARMOUR, smooth=False)

# --- gauntlets ------------------------------------------------------------------------
AXIS = [(0.47, 0.180, -0.27), (0.40, 0.188, -0.235), (0.27, 0.195, -0.225), (0.15, 0.200, -0.222)]


def axis_at(z):
    for a, b in zip(AXIS[:-1], AXIS[1:]):
        if b[0] <= z <= a[0]:
            t = (z - a[0]) / (b[0] - a[0])
            return W.lerp(a[1], b[1], t), W.lerp(a[2], b[2], t)
    return AXIS[-1][1], AXIS[-1][2]


CUFFS = [(0.43, 0.31, 0.074, 0.064), (0.33, 0.22, 0.066, 0.056), (0.24, 0.145, 0.058, 0.05)]
TH = 0.008
X, Y = V((1, 0, 0)), V((0, 1, 0))
for sgn, sfx in ((1, "L"), (-1, "R")):
    verts, faces = [], []
    for k, (zt, zb, rt, rb) in enumerate(CUFFS):
        rings = []
        for z, r in ((zt, rt), (zb, rb), (zb, rb - TH), (zt, rt - TH)):
            x, y = axis_at(z)
            c = V((sgn * x, y, z))
            rings.append(su.add_verts(verts, W.ring2(c, X, Y, r, r * 1.05, r * 1.05, 8, 2.0)))
        for i in range(4):
            su.bridge(faces, rings[i], rings[(i + 1) % 4])
        x, y = axis_at(zt)
        spike(verts, faces, (sgn * x, y + rt * 1.0, zt - 0.02), (0, 1, 0.6), 0.06, 0.03, (1, 0, 0))
        if k == 0:
            spike(verts, faces, (sgn * (x + rt * 0.95), y, zt - 0.01), (0.6 * sgn, 0.15, 1), 0.08, 0.035, (0, 1, 0))
    W.build("shadow_wolf_gauntlet_" + sfx, verts, faces, "ARMOUR", W.C_ARMOUR, smooth=False)

W.io.save_next(W.CID, __file__, "armour: pauldrons L/R (3 jagged lames, spikes), gauntlets L/R (3 cuffs, spikes)")
