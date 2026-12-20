"""SW-1 step 1: crop each view out of the Stitch 4-view (R-8) into reference/crops/.

Run:  blender --background --factory-startup --python 01_reference_crops.py
Reads reference/stitch_shadow_wolf_turnaround.png (never changes it). Finds the
four views by comparing each pixel with the background (estimated per row from
the left and right image borders), then writes front, back, side and top crops,
plus 2x head close-ups, and prints the boxes and a few side-view measurements.
"""
import os
import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
SRC = os.path.join(ROOT, "reference", "stitch_shadow_wolf_turnaround.png")
OUT = os.path.join(ROOT, "reference", "crops")
NAMES = ["front", "back", "side", "top"]
PAD = 12

os.makedirs(OUT, exist_ok=True)
img = bpy.data.images.load(SRC)
W, H = img.size
ch = img.channels
px = np.array(img.pixels[:], dtype=np.float32).reshape(H, W, ch)[:, :, :3]
px = px[::-1]  # Blender stores bottom row first; flip to top-left origin

# Background per row: mean of a 30 px strip on each side, blended across x.
left = px[:, 5:35].mean(axis=1)
right = px[:, W - 35:W - 5].mean(axis=1)
t = np.linspace(0.0, 1.0, W)[None, :, None]
bg = left[:, None, :] * (1.0 - t) + right[:, None, :] * t
mask = np.linalg.norm(px - bg, axis=2) > 0.09

# Columns with enough foreground pixels, grouped into runs (small gaps merged).
cols = mask.sum(axis=0) > 4
runs, start, gap = [], None, 0
for x in range(W):
    if cols[x]:
        if start is None:
            start = x
        gap = 0
    elif start is not None:
        gap += 1
        if gap > 14:
            runs.append((start, x - gap))
            start, gap = None, 0
if start is not None:
    runs.append((start, W - 1))
runs = [r for r in runs if r[1] - r[0] > 100]
print("column runs:", runs)
assert len(runs) == 4, "expected 4 views, found %d" % len(runs)


def save(arr, name, scale=1):
    h, w, _ = arr.shape
    out = bpy.data.images.new(name, w, h, alpha=False)
    rgba = np.ones((h, w, 4), dtype=np.float32)
    rgba[:, :, :3] = arr[::-1]
    out.pixels.foreach_set(rgba.ravel())
    if scale != 1:
        out.scale(w * scale, h * scale)
    out.filepath_raw = os.path.join(OUT, name + ".png")
    out.file_format = "PNG"
    out.save()
    print("saved", out.filepath_raw, out.size[0], "x", out.size[1])


boxes = {}
for i, (name, (x0, x1)) in enumerate(zip(NAMES, runs)):
    rows = mask[:, x0:x1 + 1].sum(axis=1) > 3
    ys = np.nonzero(rows)[0]
    y0, y1 = int(ys.min()), int(ys.max())
    # Faint tips (tail, flame) fall below the column threshold: widen sideways
    # by 30 px, but never into the neighbouring view.
    lo = runs[i - 1][1] + 4 if i > 0 else 0
    hi = runs[i + 1][0] - 4 if i < len(runs) - 1 else W - 1
    bx = (max(x0 - 30, lo), max(y0 - PAD, 0), min(x1 + 30, hi), min(y1 + PAD, H - 1))
    boxes[name] = bx
    print(name, "box (x0, y0, x1, y1):", bx)
    save(px[bx[1]:bx[3] + 1, bx[0]:bx[2] + 1], name)

# Side-view measurements (pixels): lowest paw row, and the dark-body extent
# (pixels clearly darker than the background, which skips most of the violet flame).
x0, y0, x1, y1 = boxes["side"]
side = px[y0:y1 + 1, x0:x1 + 1]
sbg = bg[y0:y1 + 1, x0:x1 + 1]
dark = (side.mean(axis=2) < sbg.mean(axis=2) - 0.08) & (side[:, :, 2] - side[:, :, 0] < 0.12)
ys, xs = np.nonzero(dark)
print("side dark body: x %d..%d, y %d..%d (crop px)" % (xs.min(), xs.max(), ys.min(), ys.max()))

# Head close-ups at 2x (boxes chosen from the full-size crops above).
fx0, fy0, fx1, fy1 = boxes["front"]
fw, fh = fx1 - fx0, fy1 - fy0
save(px[fy0 + int(fh * 0.30):fy0 + int(fh * 0.62), fx0 + int(fw * 0.22):fx0 + int(fw * 0.78)], "head_front", 2)
sw_, sh_ = x1 - x0, y1 - y0
save(px[y0 + int(sh_ * 0.25):y0 + int(sh_ * 0.62), x0:x0 + int(sw_ * 0.48)], "head_side", 2)
