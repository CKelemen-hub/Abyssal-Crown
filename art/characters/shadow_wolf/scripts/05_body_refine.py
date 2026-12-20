"""SW-2 step 05: refined body and cheaper teeth (budget: cap 8,000 stored tris).

  blender --background <latest shadow_wolf_v###.blend> --python 05_body_refine.py
Rebuilds shadow_wolf_body from 03's v002 proportions with:
- legs shaped like a wolf's, not even tubes: muscular upper arm, elbow point,
  forearm tapering to a narrow wrist, angled pastern; big thigh, calf behind the
  gaskin, hock point, thin metatarsus;
- paws with four separate toes (8-sided rings, cheaper toe pads);
- chest front narrowed at the top so it tapers into the ruff (step 06).
Rebuilds shadow_wolf_teeth with 3-sided teeth and 4-sided fangs (about 140
tris instead of 1,000), at the same places as 04 (tables copied from 04).
The head, eyes and mouth are not touched (the face is redone in Stage 3).
"""
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import wolf_lib as W  # noqa: E402

W.open_latest_check()
verts, faces = [], []

# torso: (Y, top, bottom, half-width); the first two stations are narrower at the top
TORSO = [(-0.53, 0.72, 0.56, 0.095), (-0.46, 0.82, 0.48, 0.15), (-0.34, 0.89, 0.43, 0.175),
         (-0.18, 0.89, 0.43, 0.175), (-0.02, 0.86, 0.47, 0.16), (0.12, 0.84, 0.53, 0.135),
         (0.26, 0.84, 0.56, 0.135), (0.38, 0.81, 0.58, 0.125), (0.46, 0.77, 0.61, 0.10),
         (0.51, 0.72, 0.64, 0.065)]
W.loft(verts, faces, [{"c": (0, y, (t + b) / 2), "w": w, "h": (t - b) / 2} for (y, t, b, w) in TORSO],
       n=14, ex=2.2, cap0=0.04, cap1=0.03)
NECK = [((0, -0.36, 0.74), 0.13, 0.14), ((0, -0.46, 0.82), 0.12, 0.125),
        ((0, -0.52, 0.90), 0.10, 0.10), ((0, -0.55, 0.94), 0.08, 0.08)]
W.loft(verts, faces, [{"c": c, "w": w, "h": h} for (c, w, h) in NECK], n=12, cap1=0.03)

# legs: (point, half-width, front half-depth, back half-depth)
FORE = [((0.150, -0.33, 0.74), .085, .10, .10), ((0.168, -0.335, 0.60), .085, .105, .095),
        ((0.180, -0.27, 0.47), .068, .065, .085), ((0.188, -0.235, 0.40), .058, .06, .058),
        ((0.195, -0.225, 0.27), .045, .045, .04), ((0.200, -0.222, 0.15), .036, .034, .032),
        ((0.200, -0.235, 0.09), .040, .040, .035), ((0.200, -0.255, 0.055), .044, .045, .04)]
HIND = [((0.090, 0.36, 0.72), .07, .11, .11), ((0.100, 0.355, 0.58), .078, .13, .13),
        ((0.112, 0.29, 0.47), .062, .08, .075), ((0.120, 0.34, 0.39), .052, .05, .072),
        ((0.128, 0.41, 0.31), .042, .036, .05), ((0.135, 0.465, 0.255), .034, .03, .045),
        ((0.140, 0.458, 0.16), .028, .028, .027), ((0.145, 0.445, 0.075), .032, .032, .03)]


def paw(x, heel_y, toe_y, w):
    ys = [heel_y, W.lerp(heel_y, toe_y, 0.45), W.lerp(heel_y, toe_y, 0.85)]
    pst = [{"c": (x, ys[0], 0.046), "w": w * 0.75, "t": 0.042, "b": 0.040},
           {"c": (x, ys[1], 0.040), "w": w, "t": 0.036, "b": 0.034},
           {"c": (x, ys[2], 0.032), "w": w * 0.9, "t": 0.026, "b": 0.026}]
    W.loft(verts, faces, pst, n=8, cap0=0.02, cap1=0.012)
    d = 1 if toe_y > heel_y else -1
    for dx, back in ((-0.64, 0.016), (-0.22, 0.0), (0.22, 0.0), (0.64, 0.016)):
        W.ellipsoid(verts, faces, (x + dx * w, toe_y - d * back, 0.024), (w * 0.3, 0.032, 0.024), nu=6, nv=4)


for sgn in (1, -1):
    for chain in (FORE, HIND):
        lst = [{"c": W.mirror_x(p, sgn), "w": w, "t": tf, "b": tb} for (p, w, tf, tb) in chain]
        W.loft(verts, faces, lst, n=8, up_hint=(0, -1, 0), cap0=0.05, cap1=0.03)
    paw(0.200 * sgn, -0.21, -0.40, 0.068)
    paw(0.145 * sgn, 0.45, 0.30, 0.058)

TAIL = [((0, 0.46, 0.77), .045, .045), ((0, 0.55, 0.755), .065, .06), ((0, 0.64, 0.715), .07, .062),
        ((0, 0.72, 0.66), .05, .045)]
W.loft(verts, faces, [{"c": c, "w": w, "h": h} for (c, w, h) in TAIL], n=8, cap1=0.06)
W.build("shadow_wolf_body", verts, faces, "BODY", W.C_BODY, subsurf=1)

# --- teeth (same places as 04_head.py v005) ---------------------------------------
UPPER = [(-0.47, 0.90, .09, .085, .085), (-0.54, 0.895, .115, .105, .10), (-0.61, 0.87, .125, .11, .10),
         (-0.68, 0.84, .11, .095, .085), (-0.73, 0.815, .085, .075, .07), (-0.78, 0.775, .068, .062, .06),
         (-0.83, 0.755, .058, .052, .05), (-0.865, 0.745, .048, .044, .042), (-0.885, 0.742, .036, .032, .03)]
JAW = [(-0.56, 0.80, .09, .04, .06), (-0.64, 0.74, .08, .03, .055), (-0.72, 0.685, .06, .025, .045),
       (-0.78, 0.64, .045, .022, .035), (-0.81, 0.632, .035, .02, .028)]


def sample(table, y):
    for a, b in zip(table[:-1], table[1:]):
        if b[0] <= y <= a[0]:
            t = (y - a[0]) / (b[0] - a[0])
            return [W.lerp(a[i], b[i], t) for i in range(1, 5)]
    return list(table[-1][1:])


def small(tv, tf, root, d, length, width, flat):
    W.tuft(tv, tf, root, d, length, width, flat=flat, nseg=1, nring=3)


def fang(tv, tf, root, d, length, width, flat):
    W.tuft(tv, tf, root, d, length, width, flat=flat, nseg=2, nring=4, bend=(0, 0.007, 0))


tv, tf = [], []
for s in (1, -1):
    for y in (-0.69, -0.715, -0.74, -0.765, -0.79, -0.81):
        zc, w, t, b = sample(UPPER, y)
        small(tv, tf, (w * 0.8 * s, y, zc - b * 0.75), (0, -0.15, -1), 0.026, 0.013, (s, 0, 0))
    zc, w, t, b = sample(UPPER, -0.84)
    fang(tv, tf, (w * 0.75 * s, -0.84, zc - b * 0.65), (0.08 * s, -0.2, -1), 0.06, 0.019, (s, 0, 0))
    for dx in (0.35, 0.12):
        zc, w, t, b = sample(UPPER, -0.868)
        small(tv, tf, (w * dx * s, -0.872, zc - b * 0.75), (0, -0.2, -1), 0.018, 0.011, (0, -1, 0))
    for y in (-0.66, -0.69, -0.715, -0.74, -0.765):
        zc, w, t, b = sample(JAW, y)
        small(tv, tf, (w * 0.75 * s, y, zc + t * 0.7), (0, -0.1, 1), 0.022, 0.012, (s, 0, 0))
    zc, w, t, b = sample(JAW, -0.79)
    fang(tv, tf, (w * 0.65 * s, -0.79, zc + t * 0.6), (0.05 * s, -0.25, 1), 0.048, 0.016, (s, 0, 0))
    zc, w, t, b = sample(JAW, -0.805)
    small(tv, tf, (w * 0.3 * s, -0.807, zc + t * 0.7), (0, -0.25, 1), 0.016, 0.01, (0, -1, 0))
W.build("shadow_wolf_teeth", tv, tf, "HEAD", W.C_GLOW)

W.io.save_next(W.CID, __file__, "body refined: shaped legs, toed paws, chest tapered; teeth cut to ~140 tris")
