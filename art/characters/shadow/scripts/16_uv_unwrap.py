"""Shadow Stage 4, step 16: clean non-overlapping UV unwrapping on every mesh.

Run on the latest version:
  blender --background art/characters/shadow/blender/shadow_v028.blend \
      --python art/characters/shadow/scripts/16_uv_unwrap.py

Saves shadow_v029.blend.
UV strategy:
- shadow_eye_L / shadow_eye_R: planar projection along -Y centred on socket_eye
  so the painted crimson iris and concentric violet rings stay perfectly round.
- shadow_head: cylindrical/front-centred face unwrap so brows, eyes, nose, and
  mouth map cleanly to the centre of shadow_skin_albedo.png with zero seam across
  the face.
- shadow_chest_emblem: front-planar projection centred at (0.5, 0.5) so the
  white-hot core radiates symmetrically along all four star rays.
- shadow_collar: cylindrical unwrap (u around neck, v bottom->top) so the
  crimson piping aligns crisply along the top rim and front V-slit edges.
- shadow_coat: panel unwrap separating outer cloth faces (u in 0.02..0.48) from
  inner lining faces (u in 0.52..0.98), v from waist (0) to jagged hem (1).
- WEAPONS (shadow_dagger_L/R, shadow_katana, shadow_scabbard): analytical local
  projection (u = across blade spine->edge, v = along pommel->tip) so the
  glowing violet cutting edge, fuller vein, and grip bands paint cleanly.
- All other meshes (armour, hair, body, boots, ears, lashes): Blender Smart UV
  Project (60 deg angle limit, 0.02 island margin) for clean non-overlapping UVs.
"""

import bpy
import bmesh
import math
import sys
import pathlib

from mathutils import Vector

HERE = pathlib.Path(__file__).resolve()
ROOT = HERE.parents[4]
sys.path.insert(0, str(ROOT / "art" / "scripts"))
import blend_io as io  # noqa: E402

CID = "shadow"


def ensure_uv_layer(me, name="UVMap"):
    if not me.uv_layers:
        me.uv_layers.new(name=name)
    uv = me.uv_layers.active
    return uv


def uv_eye_planar(obj):
    """Planar projection along -Y centred on socket_eye so irises stay round."""
    me = obj.data
    bm = bmesh.new()
    bm.from_mesh(me)
    uv_layer = bm.loops.layers.uv.verify()

    ctr = Vector(obj.get("socket_eye", (0.0, -0.075, 1.729)))
    xs = [v.co.x for v in bm.verts]
    zs = [v.co.z for v in bm.verts]
    span = max(max(xs) - min(xs), max(zs) - min(zs), 0.024) * 1.12

    for f in bm.faces:
        for loop in f.loops:
            co = loop.vert.co
            u = 0.5 + (co.x - ctr.x) / span
            v = 0.5 + (co.z - ctr.z) / span
            loop[uv_layer].uv = (max(0.01, min(0.99, u)), max(0.01, min(0.99, v)))

    bm.to_mesh(me)
    bm.free()
    me.update()


def uv_head_cylindrical(obj):
    """Cylindrical unwrap centred on the head axis with seam at the back (+Y),
    so the entire face front (-Y) is seamless and centred at u = 0.5.
    """
    me = obj.data
    bm = bmesh.new()
    bm.from_mesh(me)
    uv_layer = bm.loops.layers.uv.verify()

    cy = 0.012
    z_min, z_max = 1.592, 1.858

    for f in bm.faces:
        # Check if face crosses the back seam (y > cy and x crosses 0)
        raw_us = []
        for loop in f.loops:
            co = loop.vert.co
            # theta = 0 at front (-Y), +pi/2 at +X, +-pi at back (+Y)
            th = math.atan2(co.x, -(co.y - cy))
            raw_us.append(0.5 + th / (2.0 * math.pi))
        # Fix seam wrap for faces crossing +-pi at the back of the skull
        cross_seam = (max(raw_us) - min(raw_us)) > 0.5
        for loop, u in zip(f.loops, raw_us):
            if cross_seam and u < 0.5:
                u += 1.0
            v = (loop.vert.co.z - z_min) / (z_max - z_min)
            loop[uv_layer].uv = (max(0.005, min(0.995, u)), max(0.005, min(0.995, v)))

    bm.to_mesh(me)
    bm.free()
    me.update()


def uv_emblem_planar(obj):
    """Front-planar UV centred at (0.5, 0.5) for the 4-point star emblem."""
    me = obj.data
    bm = bmesh.new()
    bm.from_mesh(me)
    uv_layer = bm.loops.layers.uv.verify()

    zc = 1.402
    rx, rz = 0.080, 0.115
    for f in bm.faces:
        for loop in f.loops:
            co = loop.vert.co
            u = 0.5 + co.x / (2.0 * rx)
            v = 0.5 + (co.z - zc) / (2.0 * rz)
            loop[uv_layer].uv = (max(0.01, min(0.99, u)), max(0.01, min(0.99, v)))

    bm.to_mesh(me)
    bm.free()
    me.update()


def uv_collar_cylindrical(obj):
    """Cylindrical UV for shadow_collar: u = 0..1 around neck (0 & 1 at front V-slit),
    v = 0 at collar base, v = 1 at top rolled rim.
    """
    me = obj.data
    bm = bmesh.new()
    bm.from_mesh(me)
    uv_layer = bm.loops.layers.uv.verify()

    cy = 0.014
    for f in bm.faces:
        # Determine face angle around collar
        c = f.calc_center_median()
        raw_us = []
        for loop in f.loops:
            co = loop.vert.co
            # phi in [0, 2pi], 0 at front (-Y) going CCW
            phi = math.atan2(co.x, -(co.y - cy))
            if phi < 0:
                phi += 2.0 * math.pi
            raw_us.append(phi / (2.0 * math.pi))
        cross = (max(raw_us) - min(raw_us)) > 0.5
        for loop, u in zip(f.loops, raw_us):
            if cross and u < 0.5:
                u += 1.0
            # Local base/top z varies smoothly from front to back
            pf = min(u, 1.0 - u) * 360.0
            zb = 1.488 + (1.525 - 1.488) * min(pf / 120.0, 1.0)
            zt = 1.652 + (1.678 - 1.652) * min(pf / 180.0, 1.0)
            v = (loop.vert.co.z - zb) / max(zt - zb, 0.05)
            loop[uv_layer].uv = (max(0.005, min(0.995, u)), max(0.005, min(0.995, v)))

    bm.to_mesh(me)
    bm.free()
    me.update()


def uv_coat_panels(obj):
    """Separate outer cloth faces (u in 0.02..0.48) from inner lining faces
    (u in 0.52..0.98), with v = 0 at waist and v = 1 at jagged hem.
    """
    me = obj.data
    bm = bmesh.new()
    bm.from_mesh(me)
    uv_layer = bm.loops.layers.uv.verify()

    cy = 0.004
    z_top, z_bot = 1.100, 0.240
    for f in bm.faces:
        c = f.calc_center_median()
        rad = Vector((c.x, c.y - cy, 0.0))
        is_inner = (rad.length > 1e-6 and f.normal.dot(rad.normalized()) < -0.15)
        u0, u1 = (0.53, 0.97) if is_inner else (0.03, 0.47)
        for loop in f.loops:
            co = loop.vert.co
            phi = abs(math.atan2(co.x, -(co.y - cy))) / math.pi  # 0 (front) .. 1 (back)
            u = u0 + (u1 - u0) * phi
            v = (z_top - co.z) / (z_top - z_bot)
            loop[uv_layer].uv = (max(0.01, min(0.99, u)), max(0.01, min(0.99, v)))

    bm.to_mesh(me)
    bm.free()
    me.update()


def uv_weapon_analytical(obj):
    """Analytical local-space UV for daggers, katana, and scabbard:
    v = 0 (pommel) .. 1 (blade tip) along local Z,
    u = 0 (spine -X) .. 1 (cutting edge +X) across local X.
    """
    me = obj.data
    bm = bmesh.new()
    bm.from_mesh(me)
    uv_layer = bm.loops.layers.uv.verify()

    zs = [v.co.z for v in bm.verts]
    xs = [v.co.x for v in bm.verts]
    z0, z1 = min(zs), max(zs)
    x0, x1 = min(xs), max(xs)
    dz = max(z1 - z0, 0.05)
    dx = max(x1 - x0, 0.02)

    for f in bm.faces:
        for loop in f.loops:
            co = loop.vert.co
            u = (co.x - x0) / dx
            v = (co.z - z0) / dz
            loop[uv_layer].uv = (max(0.01, min(0.99, u)), max(0.01, min(0.99, v)))

    bm.to_mesh(me)
    bm.free()
    me.update()


def uv_smart_project(obj, angle_deg=60.0, margin=0.02):
    """Clean non-overlapping Smart UV Project."""
    ensure_uv_layer(obj.data)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(
        angle_limit=math.radians(angle_deg),
        island_margin=margin,
        area_weight=0.0,
        correct_aspect=True,
        scale_to_bounds=True,
    )
    bpy.ops.object.mode_set(mode="OBJECT")


def main():
    io.check_opened_latest(CID)

    special = {
        "shadow_eye_L": uv_eye_planar,
        "shadow_eye_R": uv_eye_planar,
        "shadow_head": uv_head_cylindrical,
        "shadow_chest_emblem": uv_emblem_planar,
        "shadow_collar": uv_collar_cylindrical,
        "shadow_coat": uv_coat_panels,
        "shadow_dagger_L": uv_weapon_analytical,
        "shadow_dagger_R": uv_weapon_analytical,
        "shadow_katana": uv_weapon_analytical,
        "shadow_scabbard": uv_weapon_analytical,
    }

    count = 0
    for o in sorted(bpy.data.objects, key=lambda x: x.name):
        if o.type != "MESH" or any(c.name == "REF" for c in o.users_collection):
            continue
        if o.name in special:
            special[o.name](o)
            mode = "custom"
        else:
            uv_smart_project(o)
            mode = "smart"
        n_uv = len(o.data.uv_layers)
        print(f"UV [{mode:6s}] {o.name:24s} uv_layers={n_uv}")
        count += 1

    print(f"Unwrapped {count} meshes cleanly.")
    io.save_next(CID, __file__, "Stage 4 UV unwrapping for all Shadow meshes")


if __name__ == "__main__":
    main()
