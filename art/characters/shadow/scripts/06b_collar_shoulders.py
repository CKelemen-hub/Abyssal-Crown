"""Shadow Stage 2, step 06b: collar and shoulder guard blocks.

Run on the latest version:
  blender --background art/characters/shadow/blender/shadow_v###.blend \
      --python art/characters/shadow/scripts/06b_collar_shoulders.py
Replaces shadow_collar, shadow_pauldron_L/R and saves the next version.

Collar (shadow.md 7.6): high, stiff and angular. Top edge at about 1.665 m at
the sides and back (covers the jaw line from the side), open in a V at the
front; the front-top corners rise into two sharp points (crown tips) that
frame the chin. A band lofted round the neck, given 1 cm thickness outwards.
The crimson lining is a Stage 4 material.

Shoulder guards: three overlapping curved plates per side wrapped round an
axis between the shoulder line and the A-pose arm (25 degrees down), each
lower edge cut into downward fang points ("fang crown" motif), and an upswept
spike from the top plate (tip about 1.63 m, 0.30 m out). Across both guards
about 0.64 m.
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

# ---------------------------------------------------------------- collar
C_NU, C_NV = 56, 8
C_CY = 0.012
C_OPEN_BOTTOM, C_OPEN_TOP = 7.0, 38.0      # half opening angle (degrees) at the bottom / top
C_Z_FRONT, C_Z_BACK = 1.470, 1.545          # bottom edge heights
C_Z_TOP = 1.665                             # top edge at the sides and back
C_TIP_RISE, C_TIP_SPAN = 0.045, 32.0        # front points: extra height, angular reach
C_W = (0.116, 0.102, 0.106)                 # half-width bottom / middle / top
C_DF = (0.128, 0.104, 0.104)                # front depth
C_DB = (0.112, 0.108, 0.114)                # back depth
C_THICK = 0.010


def quad3(vals, v):
    a, b, c = vals
    return a * (1 - v) ** 2 + 2 * b * (1 - v) * v + c * v * v


def build_collar():
    verts, faces = [], []
    idx = []
    for i in range(C_NU + 1):
        u = i / C_NU
        col = []
        for j in range(C_NV + 1):
            v = j / C_NV
            th_e = C_OPEN_BOTTOM + (C_OPEN_TOP - C_OPEN_BOTTOM) * v
            phi = th_e + (360.0 - 2 * th_e) * u
            pf = min(phi, 360.0 - phi)
            zb = C_Z_FRONT + (C_Z_BACK - C_Z_FRONT) * su.smoothstep(0.0, 80.0, pf)
            tip = C_TIP_RISE * max(0.0, 1.0 - (pf - C_OPEN_TOP) / C_TIP_SPAN) ** 1.4
            zt = C_Z_TOP + tip
            z = zb + (zt - zb) * v
            W, Df, Db = quad3(C_W, v), quad3(C_DF, v), quad3(C_DB, v)
            pr = math.radians(phi)
            s, c = math.sin(pr), math.cos(pr)
            D = Df if c >= 0 else Db
            x = W * su.spow(s, 2.2)
            y = C_CY - D * su.spow(c, 2.2)
            # stiff lip: the top edge turns slightly outwards
            out = 0.010 * v ** 3
            rr = math.hypot(x, y - C_CY) or 1.0
            x += out * x / rr
            y += out * (y - C_CY) / rr
            col.append(len(verts))
            verts.append(Vector((x, y, z)))
        idx.append(col)
    su.grid_faces(faces, idx)
    obj = io.mesh_object("shadow_collar", verts, faces, "OUTFIT")
    su.recalc_normals(obj)
    # make sure normals point outwards (away from the neck)
    p = obj.data.polygons[len(faces) // 2]
    c = p.center
    if Vector((c.x, c.y - C_CY, 0)).dot(Vector((p.normal.x, p.normal.y, 0))) < 0:
        for poly in obj.data.polygons:
            poly.flip()
    io.add_solidify(obj, C_THICK, offset=1.0)
    io.add_subsurf(obj, 1)
    io.set_preview_color(obj, OUTFIT_COLOR)
    return obj


# ---------------------------------------------------------- shoulder guards
SHOULDER = Vector((0.178, 0.0, 1.497))   # joint, from 02_body.py
AXIS_DEG = 25.0
# plates: t start, t end, radius at the neck end, radius at t = 0, flare, half-angle, fang depth
PLATES = [
    (-0.070, 0.038, 0.062, 0.090, 0.16, 106.0, 0.024),
    (-0.002, 0.078, 0.084, 0.086, 0.26, 100.0, 0.022),
    (0.040, 0.116, 0.080, 0.080, 0.30, 94.0, 0.020),
]
FANGS = (-52.0, 0.0, 52.0)
SPIKE = [(0.226, -0.004, 1.566), (0.250, -0.004, 1.596), (0.276, 0.000, 1.618), (0.302, 0.004, 1.632)]
PLATE_THICK = 0.011


def plate_mesh(verts, faces, side, t0, t1, r_neck, r0, flare, psi_max, fang):
    ca, sa = math.cos(math.radians(AXIS_DEG)), math.sin(math.radians(AXIS_DEG))
    a = Vector((side * ca, 0.0, -sa))
    up = Vector((side * sa, 0.0, ca))
    fwd = Vector((0.0, -1.0, 0.0))
    J = Vector((side * SHOULDER.x, SHOULDER.y, SHOULDER.z))
    ni, nj = 22, 7
    idx = []
    for i in range(ni + 1):
        psi = -psi_max + 2 * psi_max * i / ni
        bump = 0.0
        for f in FANGS:
            bump = max(bump, max(0.0, 1.0 - abs(psi - f) / 24.0) ** 1.6)
        t_end = t1 + fang * bump
        col = []
        for j in range(nj + 1):
            v = j / nj
            t = t0 + (t_end - t0) * v
            if t < 0:
                k = su.smoothstep(t0, 0.0, t)
                R = r_neck + (r0 - r_neck) * k
            else:
                R = r0 + flare * t
            pr = math.radians(psi)
            p = J + a * t + (up * math.cos(pr) + fwd * math.sin(pr)) * R
            col.append(len(verts))
            verts.append(p)
        idx.append(col)
    su.grid_faces(faces, idx)


def build_pauldron(side):
    verts, faces = [], []
    for spec in PLATES:
        plate_mesh(verts, faces, side, *spec)
    name = "shadow_pauldron_%s" % ("L" if side > 0 else "R")
    obj = io.mesh_object(name, verts, faces, "ARMOUR")
    su.recalc_normals(obj)
    # plates are open sheets: orient normals away from the shoulder joint
    J = Vector((side * SHOULDER.x, SHOULDER.y, SHOULDER.z))
    for poly in obj.data.polygons:
        if (poly.center - J).dot(poly.normal) < 0:
            poly.flip()
    io.add_solidify(obj, PLATE_THICK, offset=1.0)
    io.add_subsurf(obj, 1)
    io.set_preview_color(obj, ARMOUR_COLOR)
    # spike: separate closed blade in its own object part
    sv, sf = [], []
    pts = [Vector((side * p[0], p[1], p[2])) for p in SPIKE]
    su.blade(sv, sf, pts, 0.052, 0.022, Vector((0, -1, 0)), nseg=8, taper_w=0.9)
    sp = io.mesh_object(name + "_spike_tmp", sv, sf, "ARMOUR")
    su.recalc_normals(sp)
    io.add_subsurf(sp, 1)
    # join the spike into the guard object (keep modifiers on the plates only by
    # applying the spike's subdivision first)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(sp.evaluated_get(dg))
    io.remove_object(sp.name)
    spike = bpy.data.objects.new(name.replace("pauldron", "pauldron_spike"), me)
    io.ensure_collection("ARMOUR").objects.link(spike)
    for p in me.polygons:
        p.use_smooth = True
    io.set_preview_color(spike, ARMOUR_COLOR)
    return obj


def main():
    io.check_opened_latest(CID)
    io.remove_objects_with_prefix("shadow_pauldron")
    build_collar()
    build_pauldron(1)
    build_pauldron(-1)
    io.save_next(CID, __file__, "collar block (front points), layered shoulder guards with spikes")


if __name__ == "__main__":
    main()
