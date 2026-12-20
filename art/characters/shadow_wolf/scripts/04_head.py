"""SW-2 step 04: snarling head: skull and muzzle, open lower jaw, cheeks, ears,
brows, snarl folds, nose; eyes, teeth and mouth interior as their own objects.

  blender --background <latest shadow_wolf_v###.blend> --python 04_head.py
Replaces the head objects if they exist (v003 first pass; v004 fix round:
deeper and blunter muzzle, jaw rooted inside the cheek, broad ears, bigger eyes
under brow masses, snarl folds and wrinkles, dark mouth, more teeth).
Landmarks from the side crop: nose tip (-0.89, 0.75), eye (-0.72, 0.85), head
top about 0.98, ear tips about 1.08, lower jaw tip (-0.80, 0.62). The head is
its own object in Stage 2 so it can be reworked alone; Stage 3 merges it into
shadow_wolf_body.
"""
import math
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import wolf_lib as W  # noqa: E402
from mathutils import Vector as V, Matrix  # noqa: E402

W.open_latest_check()

# Upper head: (Y, Z centre, half-width, top, bottom)
UPPER = [(-0.47, 0.90, .09, .085, .085), (-0.54, 0.895, .115, .105, .10), (-0.61, 0.87, .125, .11, .10),
         (-0.68, 0.84, .11, .095, .085), (-0.73, 0.815, .085, .075, .07), (-0.78, 0.775, .068, .062, .06),
         (-0.83, 0.755, .058, .052, .05), (-0.865, 0.745, .048, .044, .042), (-0.885, 0.742, .036, .032, .03)]
# Lower jaw: starts inside the cheek so it reads as one head
JAW = [(-0.56, 0.80, .09, .04, .06), (-0.64, 0.74, .08, .03, .055), (-0.72, 0.685, .06, .025, .045),
       (-0.78, 0.64, .045, .022, .035), (-0.81, 0.632, .035, .02, .028)]


def sample(table, y):
    """Interpolate (zc, w, top, bottom) at y along a station table."""
    for a, b in zip(table[:-1], table[1:]):
        if b[0] <= y <= a[0]:
            t = (y - a[0]) / (b[0] - a[0])
            return [W.lerp(a[i], b[i], t) for i in range(1, 5)]
    return list(table[-1][1:])


def axes(x_dir, z_hint):
    """3x3 matrix whose local x runs along x_dir and local z leans to z_hint."""
    x = V(x_dir).normalized()
    y = V(z_hint).cross(x).normalized()
    z = x.cross(y).normalized()
    return Matrix((x, y, z)).transposed()


for name in ("shadow_wolf_head", "shadow_wolf_eyes", "shadow_wolf_teeth", "shadow_wolf_mouth"):
    W.io.remove_object(name)

verts, faces = [], []
W.loft(verts, faces, [{"c": (0, y, z), "w": w, "t": t, "b": b} for (y, z, w, t, b) in UPPER],
       n=14, ex=2.1, cap0=0.03, cap1=0.014)
W.loft(verts, faces, [{"c": (0, y, z), "w": w, "t": t, "b": b} for (y, z, w, t, b) in JAW],
       n=10, ex=2.1, cap0=0.02, cap1=0.014)
W.ellipsoid(verts, faces, (0, -0.888, 0.768), (0.032, 0.024, 0.022), nu=10, nv=6)   # nose
for s in (1, -1):
    # cheek (jaw muscle) hides the jaw-skull seam
    W.ellipsoid(verts, faces, (0.09 * s, -0.635, 0.775), (0.065, 0.04, 0.045),
                rot=axes((0, -1, -0.45), (0, 0, 1)), nu=10, nv=6)
    # ears: broad triangles, swept back but rising above the head
    W.tuft(verts, faces, (0.075 * s, -0.545, 0.965), (0.36 * s, 0.55, 0.76), 0.145, 0.115,
           flat=(0.3 * s, -0.75, 0.55), thick=0.028, bend=(0, 0.01, -0.01), nseg=5, nring=8, taper_w=0.6)
    # brow mass over each eye, lower at the inner end (scowl)
    W.ellipsoid(verts, faces, (0.058 * s, -0.712, 0.893), (0.045, 0.028, 0.016),
                rot=axes((s, 0.25, 0.42 * s * s), (0, -0.4, 1)), nu=10, nv=6)
    # snarl: upper lip pulled up and back along the side of the muzzle
    W.ellipsoid(verts, faces, (0.05 * s, -0.805, 0.728), (0.06, 0.014, 0.016),
                rot=axes((0.15 * s, -1, -0.35), (s, 0, 1)), nu=10, nv=6)
for y, r in ((-0.765, 0.06), (-0.79, 0.055), (-0.815, 0.048)):     # wrinkles across the bridge
    zc, w, t, b = sample(UPPER, y)
    W.ellipsoid(verts, faces, (0, y, zc + t * 0.9), (r, 0.009, 0.012), rot=axes((1, 0, 0), (0, -0.5, 1)), nu=10, nv=5)
head = W.build("shadow_wolf_head", verts, faces, "BODY", W.C_BODY, subsurf=1)

# --- mouth interior (dark), between the jaws ----------------------------------------
mv, mf = [], []
W.loft(mv, mf, [{"c": (0, -0.60, 0.79), "w": .06, "h": .03}, {"c": (0, -0.72, 0.725), "w": .05, "h": .03},
                {"c": (0, -0.82, 0.685), "w": .035, "h": .022}], n=10, cap0=0.02, cap1=0.01)
W.build("shadow_wolf_mouth", mv, mf, "HEAD", W.C_NOSE, subsurf=1)

# --- eyes: big slanted lenses on the front-side of the skull ----------------------
ev, ef = [], []
for s in (1, -1):
    n = V((0.55 * s, -0.82, 0.18)).normalized()          # facing forward and out
    a = V((0, 0, 1)).cross(n).normalized()
    up = n.cross(a).normalized()
    tilt = Matrix.Rotation(math.radians(-24 * s), 3, n)   # outer corner higher
    a, up = tilt @ a, tilt @ up
    rot = Matrix((a, n, up)).transposed()
    W.ellipsoid(ev, ef, (0.073 * s, -0.712, 0.852), (0.033, 0.013, 0.015), rot=rot, nu=10, nv=6)
W.build("shadow_wolf_eyes", ev, ef, "HEAD", W.C_GLOW)

# --- teeth and fangs ----------------------------------------------------------------
tv, tf = [], []
for s in (1, -1):
    for y in (-0.69, -0.72, -0.75, -0.78, -0.805):          # upper cheek teeth
        zc, w, t, b = sample(UPPER, y)
        W.tuft(tv, tf, (w * 0.8 * s, y, zc - b * 0.75), (0, -0.15, -1), 0.026, 0.013,
               flat=(s, 0, 0), nseg=3, nring=6)
    zc, w, t, b = sample(UPPER, -0.84)                     # upper fang
    W.tuft(tv, tf, (w * 0.75 * s, -0.84, zc - b * 0.65), (0.08 * s, -0.2, -1), 0.06, 0.019,
           flat=(s, 0, 0), bend=(0, 0.007, 0), nseg=4, nring=6)
    for dx in (0.35, 0.12):                                # upper incisors
        zc, w, t, b = sample(UPPER, -0.868)
        W.tuft(tv, tf, (w * dx * s, -0.872, zc - b * 0.75), (0, -0.2, -1), 0.018, 0.011,
               flat=(0, -1, 0), nseg=3, nring=6)
    for y in (-0.66, -0.70, -0.735, -0.765):                # lower cheek teeth
        zc, w, t, b = sample(JAW, y)
        W.tuft(tv, tf, (w * 0.75 * s, y, zc + t * 0.7), (0, -0.1, 1), 0.022, 0.012,
               flat=(s, 0, 0), nseg=3, nring=6)
    zc, w, t, b = sample(JAW, -0.79)                       # lower fang
    W.tuft(tv, tf, (w * 0.65 * s, -0.79, zc + t * 0.6), (0.05 * s, -0.25, 1), 0.048, 0.016,
           flat=(s, 0, 0), bend=(0, 0.007, 0), nseg=4, nring=6)
    zc, w, t, b = sample(JAW, -0.805)                      # lower incisor
    W.tuft(tv, tf, (w * 0.3 * s, -0.807, zc + t * 0.7), (0, -0.25, 1), 0.016, 0.01,
           flat=(0, -1, 0), nseg=3, nring=6)
W.build("shadow_wolf_teeth", tv, tf, "HEAD", W.C_GLOW)

W.io.save_next(W.CID, __file__, "head fix round (v004): deeper blunter muzzle, jaw rooted in cheek, broad ears, "
               "bigger eyes, brow masses, snarl folds, wrinkles, mouth interior, more teeth; "
               "v005: brows moved off the eyes, smaller cheeks and lip folds")
