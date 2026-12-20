"""SW-1 step 2: measure the reference palette (no files written, prints only).

Run:  blender --background --factory-startup --python 02_palette_sample.py
Groups the figure pixels of the 4-view into dark body, violet flame and teal glow
by hue and brightness, and prints the median and a bright (90th percentile)
colour of each group as hex, for the Stage 4 palette.
"""
import os
import colorsys
import bpy
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
img = bpy.data.images.load(os.path.join(ROOT, "reference", "stitch_shadow_wolf_turnaround.png"))
W, H = img.size
px = np.array(img.pixels[:], dtype=np.float32).reshape(H, W, img.channels)[:, :, :3]
flat = px.reshape(-1, 3)
r, g, b = flat[:, 0], flat[:, 1], flat[:, 2]
mx, mn = flat.max(axis=1), flat.min(axis=1)
sat = (mx - mn) / np.maximum(mx, 1e-4)
bg = np.median(flat, axis=0)
fig = np.linalg.norm(flat - bg, axis=1) > 0.09


def hexs(c):
    return "#%02X%02X%02X" % tuple(int(round(v * 255)) for v in np.clip(c, 0, 1))


def report(name, sel):
    pts = flat[sel]
    lum = pts.mean(axis=1)
    bright = pts[lum >= np.percentile(lum, 90)].mean(axis=0)
    print("%-14s n=%6d  median %s  bright %s" % (name, len(pts), hexs(np.median(pts, axis=0)), hexs(bright)))


print("background median", hexs(bg))
report("dark body", fig & (mx < 0.22) & (sat < 0.45))
report("violet flame", fig & (b > g + 0.08) & (r > g + 0.04) & (sat > 0.35))
report("teal glow", fig & (g > r + 0.15) & (b > r + 0.1) & (mx > 0.45))
report("armour steel", fig & (mx > 0.25) & (mx < 0.55) & (sat < 0.3))
