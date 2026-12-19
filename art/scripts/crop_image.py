"""Crop and enlarge part of an image (bilinear), using Blender's bundled numpy.

Usage:
  blender --background --factory-startup --python art/scripts/crop_image.py -- \
      <src> <out.png> <x0> <y0> <x1> <y1> <out_width>

x0, y0, x1, y1 are source pixels from the top-left corner. Read-only on the
source; writes only <out.png>.
"""

import bpy
import sys

import numpy as np


def main():
    a = sys.argv[sys.argv.index("--") + 1:]
    src, out = a[0], a[1]
    x0, y0, x1, y1, ow = [int(v) for v in a[2:7]]
    img = bpy.data.images.load(src, check_existing=False)
    w, h = img.size
    px = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)[::-1]  # row 0 = top
    crop = px[y0:y1, x0:x1]
    ch, cw = crop.shape[:2]
    oh = int(round(ow * ch / cw))
    ys = np.linspace(0, ch - 1, oh)
    xs = np.linspace(0, cw - 1, ow)
    yi, xi = np.floor(ys).astype(int), np.floor(xs).astype(int)
    yi2, xi2 = np.minimum(yi + 1, ch - 1), np.minimum(xi + 1, cw - 1)
    fy, fx = (ys - yi)[:, None, None], (xs - xi)[None, :, None]
    top = crop[yi][:, xi] * (1 - fx) + crop[yi][:, xi2] * fx
    bot = crop[yi2][:, xi] * (1 - fx) + crop[yi2][:, xi2] * fx
    res = top * (1 - fy) + bot * fy
    res[..., 3] = 1.0
    o = bpy.data.images.new("crop", ow, oh, alpha=False)
    o.pixels[:] = res[::-1].ravel()
    o.filepath_raw = out
    o.file_format = "PNG"
    o.save()
    print("CROP", out, ow, oh, "from", w, h)


main()
