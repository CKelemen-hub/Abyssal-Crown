"""Shadow Stage 5, step 19: clean analytical skin weights for all 31 meshes
bound to shadow_rig (rigid armour plates, smooth under-suit/collar/coat,
max 4 weights per vertex normalized for Godot 4.8).

Run on the latest version:
  blender --background art/characters/shadow/blender/shadow_v032.blend \
      --python art/characters/shadow/scripts/19_skin_weights.py

Saves shadow_v033.blend (in neutral A-pose).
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

CID = "shadow"
MAX_INFLUENCES = 4


def smoothstep(e0, e1, x):
    t = max(0.0, min(1.0, (x - e0) / max(e1 - e0, 1e-6)))
    return t * t * (3.0 - 2.0 * t)


def bind_object(obj, rig):
    """Parent obj to rig and ensure a single clean Armature modifier."""
    obj.parent = rig
    obj.matrix_parent_inverse = rig.matrix_world.inverted()
    obj.vertex_groups.clear()
    for m in list(obj.modifiers):
        if m.type == "ARMATURE":
            obj.modifiers.remove(m)
    mod = obj.modifiers.new("Armature", "ARMATURE")
    mod.object = rig
    mod.use_deform_preserve_volume = True


def set_weights(obj, per_vert_weights):
    """Assign normalized weights (max 4 per vertex) to obj.vertex_groups.
    per_vert_weights: list of dict[bone_name -> weight] of length len(obj.data.vertices).
    """
    vgroups = {}
    for vi, wdict in enumerate(per_vert_weights):
        items = [(k, float(w)) for k, w in wdict.items() if w > 1e-4]
        items.sort(key=lambda kv: kv[1], reverse=True)
        items = items[:MAX_INFLUENCES]
        tot = sum(w for _, w in items)
        if tot <= 1e-6:
            continue
        for bname, w in items:
            vg = vgroups.get(bname)
            if vg is None:
                vg = obj.vertex_groups.new(name=bname)
                vgroups[bname] = vg
            vg.add([vi], w / tot, "REPLACE")


def weight_rigid(obj, rig, bone_weights):
    """Assign constant weight dict to every vertex of obj."""
    bind_object(obj, rig)
    n = len(obj.data.vertices)
    set_weights(obj, [bone_weights] * n)


def weight_forelock(obj, rig):
    bind_object(obj, rig)
    ws = []
    for v in obj.data.vertices:
        z = (obj.matrix_world @ v.co).z
        t1 = smoothstep(1.845, 1.790, z)
        t2 = smoothstep(1.775, 1.715, z)
        w_head = 1.0 - t1
        w_f1 = t1 * (1.0 - t2)
        w_f2 = t1 * t2
        ws.append({"Head": w_head, "Forelock_01": w_f1, "Forelock_02": w_f2})
    set_weights(obj, ws)


def weight_chest_armour(obj, rig):
    bind_object(obj, rig)
    ws = []
    for v in obj.data.vertices:
        z = (obj.matrix_world @ v.co).z
        if z < 1.20:
            t = smoothstep(1.12, 1.24, z)
            ws.append({"Spine": 1.0 - t * 0.5, "Chest": t * 0.5})
        elif z < 1.37:
            t = smoothstep(1.20, 1.37, z)
            ws.append({"Spine": (1.0 - t) * 0.35, "Chest": 0.65, "UpperChest": t * 0.35})
        else:
            t = smoothstep(1.34, 1.43, z)
            ws.append({"Chest": 1.0 - t, "UpperChest": t})
    set_weights(obj, ws)


def weight_belt(obj, rig):
    bind_object(obj, rig)
    ws = []
    for v in obj.data.vertices:
        z = (obj.matrix_world @ v.co).z
        t = smoothstep(1.08, 1.14, z) * 0.22
        ws.append({"Hips": 1.0 - t, "Spine": t})
    set_weights(obj, ws)


def weight_collar(obj, rig):
    bind_object(obj, rig)
    ws = []
    for v in obj.data.vertices:
        z = (obj.matrix_world @ v.co).z
        t_neck = smoothstep(1.50, 1.59, z)
        t_head = smoothstep(1.60, 1.68, z) * 0.22
        ws.append({"UpperChest": (1.0 - t_neck) * 0.85 + 0.15, "Neck": t_neck * (1.0 - t_head), "Head": t_head})
    set_weights(obj, ws)


def weight_leg_armour(obj, rig, prefix):
    bind_object(obj, rig)
    up_b = f"{prefix}UpperLeg"
    lo_b = f"{prefix}LowerLeg"
    ws = []
    for v in obj.data.vertices:
        z = (obj.matrix_world @ v.co).z
        # Rigid thigh above 0.57, smooth knee poleyn 0.46..0.57, rigid greave below 0.46
        t = smoothstep(0.455, 0.575, z)
        ws.append({up_b: t, lo_b: 1.0 - t})
    set_weights(obj, ws)


def weight_boot(obj, rig, prefix):
    bind_object(obj, rig)
    ft_b = f"{prefix}Foot"
    to_b = f"{prefix}Toes"
    lo_b = f"{prefix}LowerLeg"
    ws = []
    for v in obj.data.vertices:
        p = obj.matrix_world @ v.co
        t_toe = smoothstep(-0.125, -0.165, -p.y) if p.y < -0.125 else 0.0
        # Wait: toes are at more negative Y (e.g. -0.145 to -0.232)
        t_toe = smoothstep(-0.120, -0.165, p.y)
        t_toe = 1.0 - smoothstep(-0.165, -0.120, p.y)
        t_ank = smoothstep(0.095, 0.140, p.z) * 0.45
        ws.append({ft_b: max(0.0, 1.0 - t_toe - t_ank), to_b: t_toe, lo_b: t_ank})
    set_weights(obj, ws)


def weight_coat(obj, rig):
    """Smooth weights across Hips (waist) and the 6 coat-tail bone chains."""
    bind_object(obj, rig)
    chain_phis = [("Front", 58.0), ("Side", 104.0), ("Back", 152.0)]
    ws = []
    for v in obj.data.vertices:
        p = obj.matrix_world @ v.co
        sname = "L" if p.x >= 0.0 else "R"
        phi_deg = math.degrees(math.atan2(abs(p.x), -(p.y - 0.004)))
        # Height blend along the 3 segments (z: 1.09 -> 0.82 -> 0.56 -> 0.25)
        w_hips = smoothstep(0.98, 1.08, p.z) * 0.70
        rem = 1.0 - w_hips

        # Segment weights along chain (01, 02, 03)
        if p.z >= 0.82:
            t = smoothstep(0.82, 1.06, p.z)
            seg_w = (t, 1.0 - t, 0.0)
        elif p.z >= 0.56:
            t = smoothstep(0.56, 0.82, p.z)
            seg_w = (t * 0.5, 0.5 + (1.0 - t) * 0.3, (1.0 - t) * 0.2)
        else:
            t = smoothstep(0.32, 0.56, p.z)
            seg_w = (0.0, t, 1.0 - t)

        # Pick closest 2 chains by angular proximity (keeps <= 4 bones per vert)
        dists = [(cname, abs(phi_deg - cphi)) for cname, cphi in chain_phis]
        dists.sort(key=lambda kv: kv[1])
        c0, d0 = dists[0]
        c1, d1 = dists[1]
        # Soft angular blend
        f0 = math.exp(-(d0 / 28.0) ** 2)
        f1 = math.exp(-(d1 / 28.0) ** 2) * 0.5
        ftot = f0 + f1 + 1e-6
        f0, f1 = f0 / ftot, f1 / ftot

        wdict = {"Hips": w_hips}
        for ci, cf in ((c0, f0), (c1, f1)):
            for idx, sw in enumerate(seg_w, start=1):
                if sw > 1e-3:
                    bname = f"Coat_{ci}_{sname}_0{idx}"
                    wdict[bname] = wdict.get(bname, 0.0) + rem * cf * sw
        ws.append(wdict)
    set_weights(obj, ws)


def dist_point_segment(p, a, b):
    ab = b - a
    L2 = ab.length_squared
    if L2 < 1e-8:
        return (p - a).length
    t = max(0.0, min(1.0, (p - a).dot(ab) / L2))
    return (p - (a + ab * t)).length


def weight_body(obj, rig):
    """Clean analytical bone-segment weights for the watertight under-suit (shadow_body)."""
    bind_object(obj, rig)
    # Collect deforming humanoid bone segments (excluding coat, eyes, forelock)
    segs = []
    for b in rig.data.bones:
        if not b.use_deform:
            continue
        if b.name.startswith("Coat_") or b.name.startswith("Forelock_") or b.name.endswith("Eye"):
            continue
        segs.append((b.name, b.head_local.copy(), b.tail_local.copy()))

    ws = []
    for v in obj.data.vertices:
        p = obj.matrix_world @ v.co
        # Filter left/right limb bones by side of X so left leg never pulls right leg!
        wdict = {}
        for bname, a, b in segs:
            if bname.startswith("Left") and p.x < -0.015:
                continue
            if bname.startswith("Right") and p.x > 0.015:
                continue
            # Keep arm bones out of torso ribs
            if ("Arm" in bname or "Hand" in bname) and (abs(p.x) < 0.165 and p.z < 1.38):
                continue
            d = dist_point_segment(p, a, b)
            w = 1.0 / ((d + 0.018) ** 4.2)
            wdict[bname] = w
        ws.append(wdict)
    set_weights(obj, ws)


def main():
    io.check_opened_latest(CID)
    rig = bpy.data.objects.get("shadow_rig")
    if rig is None:
        raise RuntimeError("shadow_rig not found — run 18_rig_sockets.py first")

    # 1. Head & face (rigid)
    for n in ("shadow_head", "shadow_ear_L", "shadow_ear_R",
              "shadow_lash_L", "shadow_lash_R", "shadow_hair"):
        weight_rigid(bpy.data.objects[n], rig, {"Head": 1.0})
    weight_rigid(bpy.data.objects["shadow_eye_L"], rig, {"LeftEye": 1.0})
    weight_rigid(bpy.data.objects["shadow_eye_R"], rig, {"RightEye": 1.0})
    weight_forelock(bpy.data.objects["shadow_hair_forelock"], rig)

    # 2. Torso, emblem, collar, belt, coat
    weight_rigid(bpy.data.objects["shadow_chest_emblem"], rig, {"UpperChest": 1.0})
    weight_chest_armour(bpy.data.objects["shadow_chest_armour"], rig)
    weight_collar(bpy.data.objects["shadow_collar"], rig)
    weight_belt(bpy.data.objects["shadow_belt"], rig)
    weight_coat(bpy.data.objects["shadow_coat"], rig)

    # 3. Shoulders, arms, gauntlets (rigid plates -> zero armour collapse!)
    for sname, prefix in (("L", "Left"), ("R", "Right")):
        weight_rigid(bpy.data.objects[f"shadow_pauldron_{sname}"], rig,
                     {f"{prefix}Shoulder": 0.72, f"{prefix}UpperArm": 0.28})
        weight_rigid(bpy.data.objects[f"shadow_upper_arm_{sname}"], rig, {f"{prefix}UpperArm": 1.0})
        weight_rigid(bpy.data.objects[f"shadow_forearm_{sname}"], rig, {f"{prefix}LowerArm": 1.0})
        weight_rigid(bpy.data.objects[f"shadow_gauntlet_{sname}"], rig, {f"{prefix}Hand": 1.0})
        weight_leg_armour(bpy.data.objects[f"shadow_leg_armour_{sname}"], rig, prefix)
        weight_boot(bpy.data.objects[f"shadow_boot_{sname}"], rig, prefix)

    # 4. Under-suit body
    weight_body(bpy.data.objects["shadow_body"], rig)

    # 5. Weapons (rigidly bound to hand & back bones; sockets remain as BoneAttachment3D markers)
    weight_rigid(bpy.data.objects["shadow_dagger_L"], rig, {"LeftHand": 1.0})
    weight_rigid(bpy.data.objects["shadow_dagger_R"], rig, {"RightHand": 1.0})
    weight_rigid(bpy.data.objects["shadow_katana"], rig, {"UpperChest": 1.0})
    weight_rigid(bpy.data.objects["shadow_scabbard"], rig, {"UpperChest": 1.0})

    # Verify all 31 non-REF meshes are bound to shadow_rig
    bound = [o.name for o in bpy.data.objects
             if o.type == "MESH" and not any(c.name == "REF" for c in o.users_collection)
             and o.parent == rig]
    print(f"Bound and skin-weighted {len(bound)} meshes cleanly to shadow_rig (max {MAX_INFLUENCES} weights/vert).")
    io.save_next(CID, __file__, "skin weights for all 31 Shadow meshes bound to shadow_rig (neutral A-pose)")


if __name__ == "__main__":
    main()
