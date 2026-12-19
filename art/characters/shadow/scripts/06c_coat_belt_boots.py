"""Shadow Stage 2, step 06c: coat tails, belt and boot blocks.

Run on the latest version:
  blender --background art/characters/shadow/blender/shadow_v###.blend \
      --python art/characters/shadow/scripts/06c_coat_belt_boots.py
Replaces shadow_coat, shadow_belt, shadow_boot_L/R and saves the next version.

Coat tails (shadow.md 7.3): six panels hanging from the waist (front, side and
back on each side), open at the front, split at the back, following the hips
and then flaring out to about mid-calf. Jagged, angular hem: main hem about
0.45-0.48 m with fang points down to about 0.30 m; no see-through holes.
1 cm thick so the ink outline has something to grip.

Belt: a simple band at the waist with a downward pointed front plate, so the
coat has something to hang from (the layered waist armour is Stage 3).

Boots: simple blocks lofted from horizontal slices (sole, toe, instep, ankle,
shaft to 0.30 m); the legs of shadow_body end inside them. Greaves and toe
plates are Stage 3.
"""

import bpy
import math
import sys
import pathlib

from mathutils import Vector

HERE = pathlib.Path(__file__).resolve()
ROOT = HERE.parents[4]
sys.path.insert(0, str(ROOT / "art" / "scripts"))
import blend_io as io  # noqa: E402
import shape_utils as su  # noqa: E402

CID = "shadow"
OUTFIT_COLOR = (0.47, 0.47, 0.51, 1.0)
ARMOUR_COLOR = (0.40, 0.41, 0.46, 1.0)

# coat profile by height: z, half-width, front depth, back depth
COAT_PROFILE = [
    (1.130, 0.150, 0.097, 0.091),
    (1.040, 0.172, 0.101, 0.114),
    (0.950, 0.188, 0.106, 0.130),
    (0.800, 0.210, 0.126, 0.152),
    (0.620, 0.240, 0.150, 0.186),
    (0.420, 0.272, 0.178, 0.220),
    (0.280, 0.290, 0.192, 0.236),
]
COAT_CY = 0.004
# panels (his left side; mirrored): start angle, end angle, radial offset,
# hem points as (position 0..1 across the panel, hem height)
PANELS = [
    ("front", 22.0, 74.0, 0.000, [(0.0, 0.50), (0.30, 0.40), (0.48, 0.47), (0.78, 0.33), (1.0, 0.46)]),
    ("side", 68.0, 126.0, 0.010, [(0.0, 0.46), (0.25, 0.31), (0.50, 0.45), (0.80, 0.30), (1.0, 0.45)]),
    ("back", 120.0, 177.0, 0.000, [(0.0, 0.45), (0.30, 0.32), (0.55, 0.46), (0.82, 0.34), (1.0, 0.47)]),
]
COAT_TOP = 1.125
COAT_THICK = 0.010


def coat_at(phi_deg, z):
    """Point on the coat surface at azimuth phi (0 = front, + = his left)."""
    zs = [p[0] for p in COAT_PROFILE]
    # linear interpolation in the table (z descending)
    for (z0, w0, f0, b0), (z1, w1, f1, b1) in zip(COAT_PROFILE[:-1], COAT_PROFILE[1:]):
        if z1 <= z <= z0:
            t = (z0 - z) / (z0 - z1)
            t = t * t * (3 - 2 * t) if z0 > 0.9 else t
            W, Df, Db = w0 + (w1 - w0) * t, f0 + (f1 - f0) * t, b0 + (b1 - b0) * t
            break
    else:
        W, Df, Db = COAT_PROFILE[-1][1:]
    pr = math.radians(phi_deg)
    s, c = math.sin(pr), math.cos(pr)
    D = Df if c >= 0 else Db
    return Vector((W * su.spow(s, 2.2), COAT_CY - D * su.spow(c, 2.2), z))


def hem_height(points, u):
    for (u0, h0), (u1, h1) in zip(points[:-1], points[1:]):
        if u0 <= u <= u1:
            return h0 + (h1 - h0) * (u - u0) / (u1 - u0)
    return points[-1][1]


def build_coat():
    verts, faces = [], []
    nu, nv = 14, 12
    for side in (1, -1):
        for name, a0, a1, off, hem in PANELS:
            idx = []
            for i in range(nu + 1):
                u = i / nu
                phi = a0 + (a1 - a0) * u
                zh = hem_height(hem, u)
                col = []
                for j in range(nv + 1):
                    v = j / nv
                    z = COAT_TOP + (zh - COAT_TOP) * v
                    p = coat_at(phi, z)
                    # radial offset so overlapping panels stack cleanly
                    rad = Vector((p.x, p.y - COAT_CY, 0)).normalized()
                    p = p + rad * off * min(v * 4, 1.0)
                    p.x *= side
                    col.append(len(verts))
                    verts.append(p)
                idx.append(col)
            if side < 0:
                idx = idx[::-1]
            su.grid_faces(faces, idx)
    obj = io.mesh_object("shadow_coat", verts, faces, "OUTFIT")
    su.recalc_normals(obj)
    for poly in obj.data.polygons:
        c = poly.center
        if Vector((c.x, c.y - COAT_CY, 0)).dot(Vector((poly.normal.x, poly.normal.y, 0))) < 0:
            poly.flip()
    io.add_solidify(obj, COAT_THICK, offset=1.0)
    io.add_subsurf(obj, 1)
    io.set_preview_color(obj, OUTFIT_COLOR)
    return obj


def build_belt():
    verts, faces = [], []
    n = 32
    rings = []
    for z, grow in ((1.050, 0.016), (1.075, 0.020), (1.120, 0.020), (1.142, 0.014)):
        pts = []
        for k in range(n):
            phi = 360.0 * k / n
            p = coat_at(phi, max(min(z, 1.13), 0.3))
            rad = Vector((p.x, p.y - COAT_CY, 0)).normalized()
            pts.append(Vector((p.x, p.y, z)) + rad * grow)
        rings.append(su.add_verts(verts, pts))
    for a, b in zip(rings[:-1], rings[1:]):
        su.bridge(faces, a, b)
    # pointed belly plate (fang) hanging below the front of the belt
    fv = [Vector((-0.060, -0.116, 1.140)), Vector((0.060, -0.116, 1.140)),
          Vector((0.040, -0.110, 1.040)), Vector((0.0, -0.098, 0.975)), Vector((-0.040, -0.110, 1.040))]
    i0 = len(verts)
    verts.extend(fv)
    faces.append((i0, i0 + 4, i0 + 3, i0 + 2, i0 + 1))
    obj = io.mesh_object("shadow_belt", verts, faces, "ARMOUR")
    su.recalc_normals(obj)
    io.add_solidify(obj, 0.012, offset=1.0)
    io.set_preview_color(obj, ARMOUR_COLOR)
    return obj


# boot slices: z, heel y, toe y, half-width, centre x offset from the leg line
BOOT = [
    (0.000, 0.066, -0.222, 0.049),
    (0.022, 0.069, -0.226, 0.052),
    (0.050, 0.070, -0.208, 0.053),
    (0.080, 0.064, -0.155, 0.049),
    (0.112, 0.058, -0.078, 0.044),
    (0.150, 0.054, -0.050, 0.041),
    (0.220, 0.058, -0.052, 0.044),
    (0.300, 0.062, -0.056, 0.049),
]
HEEL_X = 0.110


def build_boot(side):
    verts, faces = [], []
    rings = []
    n = 14
    for z, yh, yt, w in BOOT:
        cy = (yh + yt) / 2
        half = (yh - yt) / 2
        cx = side * (HEEL_X - 0.012 * max(0.0, (0.3 - z) / 0.3) * 0 + (0.105 - HEEL_X) * min(z / 0.3, 1.0))
        pts = []
        for k in range(n):
            a = 2 * math.pi * k / n
            s, c = math.sin(a), math.cos(a)
            ex = 2.0 if c > 0 else 2.6   # rounded toe (front), squarer heel
            pts.append(Vector((cx + w * su.spow(s, 2.4), cy - half * su.spow(c, ex), z)))
        rings.append(su.add_verts(verts, pts))
    for a, b in zip(rings[:-1], rings[1:]):
        su.bridge(faces, a, b)
    su.cap_ladder(faces, rings[0], flip=True)
    su.cap_ladder(faces, rings[-1])
    obj = io.mesh_object("shadow_boot_%s" % ("L" if side > 0 else "R"), verts, faces, "OUTFIT")
    su.recalc_normals(obj)
    io.add_subsurf(obj, 1)
    io.set_preview_color(obj, (0.42, 0.42, 0.46, 1.0))
    return obj


def main():
    io.check_opened_latest(CID)
    build_coat()
    build_belt()
    build_boot(1)
    build_boot(-1)
    io.save_next(CID, __file__, "coat tails (6 panels, jagged hem), belt, boot blocks")


if __name__ == "__main__":
    main()
