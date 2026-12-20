"""SW-2 step 03: scene setup and base body (torso, neck, legs, paws, tail core).

Run on an empty scene; saves shadow_wolf_v001.blend:
  blender --background --factory-startup --python 03_body.py
Lofted superellipse rings with a subdivision modifier (level 1). Proportions
from the side and front crops (wolf_lib docstring).
"""
import sys
import pathlib

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import bpy  # noqa: E402
import wolf_lib as W  # noqa: E402
from mathutils import Vector as V  # noqa: E402

# --- scene ---------------------------------------------------------------------
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)
W.io.scene_units_metric()
for c in ("REF", "BODY", "HEAD", "ARMOUR", "ACCESSORIES", "SOCKETS", "RIG"):
    W.io.ensure_collection(c)

verts, faces = [], []

# --- torso: chest front (-Y) to rump (+Y); (Y, top, bottom, half-width) -------
TORSO = [(-0.53, 0.74, 0.56, 0.10), (-0.46, 0.84, 0.48, 0.155), (-0.34, 0.89, 0.43, 0.175),
         (-0.18, 0.89, 0.43, 0.175), (-0.02, 0.86, 0.47, 0.16), (0.12, 0.84, 0.53, 0.135),
         (0.26, 0.84, 0.56, 0.135), (0.38, 0.81, 0.58, 0.125), (0.46, 0.77, 0.61, 0.10),
         (0.51, 0.72, 0.64, 0.065)]
st = [{"c": (0, y, (t + b) / 2), "w": w, "h": (t - b) / 2} for (y, t, b, w) in TORSO]
W.loft(verts, faces, st, n=16, ex=2.2, cap0=0.04, cap1=0.03)

# --- neck: from inside the chest up and forward into the head -------------------
NECK = [((0, -0.36, 0.74), 0.13, 0.14), ((0, -0.46, 0.82), 0.12, 0.125),
        ((0, -0.52, 0.90), 0.10, 0.10), ((0, -0.55, 0.94), 0.08, 0.08)]
W.loft(verts, faces, [{"c": c, "w": w, "h": h} for (c, w, h) in NECK], n=12, cap1=0.03)

# --- legs: (point, half-width, front half-depth, back half-depth) ---------------
FORE = [((0.150, -0.33, 0.72), .085, .10, .10), ((0.170, -0.33, 0.58), .085, .10, .095),
        ((0.185, -0.24, 0.44), .065, .06, .075), ((0.195, -0.225, 0.30), .052, .05, .05),
        ((0.200, -0.22, 0.15), .045, .042, .04), ((0.200, -0.245, 0.075), .045, .04, .04)]
# v002: thigh, stifle and hock moved back to match the side-crop overlay
HIND = [((0.090, 0.36, 0.70), .07, .11, .11), ((0.100, 0.36, 0.56), .075, .13, .13),
        ((0.115, 0.27, 0.44), .058, .065, .07), ((0.125, 0.37, 0.35), .048, .05, .058),
        ((0.135, 0.465, 0.26), .038, .033, .045), ((0.140, 0.455, 0.16), .034, .033, .032),
        ((0.145, 0.44, 0.07), .036, .035, .034)]


def paw(x, heel_y, toe_y, w):
    """Paw pad loft from heel to toes, then four toe pads."""
    ys = [heel_y, W.lerp(heel_y, toe_y, 0.4), W.lerp(heel_y, toe_y, 0.8), toe_y]
    ws = [w * 0.78, w, w * 0.95, w * 0.75]
    hs = [(0.045, 0.040), (0.040, 0.036), (0.030, 0.028), (0.022, 0.022)]
    zs = [0.048, 0.042, 0.033, 0.028]
    pst = [{"c": (x, y, z), "w": ww, "t": ht, "b": hb} for y, ww, (ht, hb), z in zip(ys, ws, hs, zs)]
    W.loft(verts, faces, pst, n=10, cap0=0.02, cap1=0.015)
    d = 1 if toe_y > heel_y else -1
    for dx, back in ((-0.62, 0.012), (-0.21, 0.0), (0.21, 0.0), (0.62, 0.012)):
        W.ellipsoid(verts, faces, (x + dx * w, toe_y - d * back, 0.024), (w * 0.33, 0.026, 0.022), nu=8, nv=5)


for sgn in (1, -1):
    for chain in (FORE, HIND):
        lst = [{"c": W.mirror_x(p, sgn), "w": w, "t": tf, "b": tb} for (p, w, tf, tb) in chain]
        W.loft(verts, faces, lst, n=10, up_hint=(0, -1, 0), cap0=0.05, cap1=0.03)
    paw(0.200 * sgn, -0.21, -0.41, 0.066)
    paw(0.145 * sgn, 0.45, 0.30, 0.056)

# --- tail core: bushy, streaming back and a little down -------------------------
TAIL = [((0, 0.46, 0.77), .045, .045), ((0, 0.55, 0.755), .065, .06), ((0, 0.64, 0.715), .07, .062),
        ((0, 0.72, 0.66), .05, .045)]
W.loft(verts, faces, [{"c": c, "w": w, "h": h} for (c, w, h) in TAIL], n=10, cap1=0.06)

obj = W.build("shadow_wolf_body", verts, faces, "BODY", W.C_BODY, subsurf=1)
print("body verts", len(verts), "faces", len(faces))
W.io.save_next(W.CID, __file__, "scene setup; base body: torso, neck, legs, paws, tail core (lofted, subsurf 1). "
               "Re-run for v002: thigh/hock/rump back, foreleg back, longer front paws")
