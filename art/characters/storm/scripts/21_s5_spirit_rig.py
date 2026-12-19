"""Spirit Companion (Seren) Stage 5, step 21: floating spirit armature (spirit_rig),
ponytail/tail/ribbon chains, sockets, and clean skin weights (max 4 weights/vertex).

Run on spirit_v009.blend:
  blender --background art/characters/storm/blender/spirit_v009.blend \
      --python art/characters/storm/scripts/21_s5_spirit_rig.py
Saves spirit_v010.blend resting cleanly in neutral A-pose.
"""

import bpy
import math
import sys
import pathlib
from mathutils import Vector

HERE = pathlib.Path(__file__).resolve()
ROOT = HERE.parents[4]
sys.path.insert(0, str(ROOT / "art" / "scripts"))
sys.path.insert(0, str(HERE.parent))
import blend_io as io  # noqa: E402
import spirit_io as sio  # noqa: E402

SHOULDER = Vector((0.142, 0.0, 1.408))
APOSE_DEG = 52.0
CA, SA = math.cos(math.radians(APOSE_DEG)), math.sin(math.radians(APOSE_DEG))


def arm_pt(side, t):
    return Vector((side * (SHOULDER.x + CA * t), 0.0, SHOULDER.z - SA * t))


def build_armature():
    io.remove_object("spirit_rig")
    arm_data = bpy.data.armatures.new("spirit_rig")
    arm_obj = bpy.data.objects.new("spirit_rig", arm_data)
    io.ensure_collection("RIG").objects.link(arm_obj)

    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = arm_obj
    arm_obj.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    eb = arm_data.edit_bones

    def add_bone(name, head, tail, parent=None, deform=True, connect=False):
        b = eb.new(name)
        b.head = Vector(head)
        b.tail = Vector(tail)
        b.use_deform = deform
        if parent:
            b.parent = eb[parent]
            b.use_connect = connect
        return b

    # Core floating spine & head
    add_bone("Root",  (0.0, 0.0, 0.0),    (0.0, 0.0, 0.16),   None, deform=False)
    add_bone("Hips",  (0.0, 0.004, 0.96), (0.0, 0.000, 1.12), "Root")
    add_bone("Spine", (0.0, 0.000, 1.12), (0.0, 0.000, 1.28), "Hips", connect=True)
    add_bone("Chest", (0.0, 0.000, 1.28), (0.0, 0.006, 1.46), "Spine", connect=True)
    add_bone("Neck",  (0.0, 0.006, 1.46), (0.0, 0.012, 1.54), "Chest", connect=True)
    add_bone("Head",  (0.0, 0.012, 1.54), (0.0, 0.016, 1.74), "Neck", connect=True)

    # Arms (L = +X, R = -X)
    for side, pref in ((1, "Left"), (-1, "Right")):
        sh_head = (side * 0.045, 0.004, 1.408)
        sh_tail = (side * SHOULDER.x, 0.0, SHOULDER.z)
        elbow = arm_pt(side, 0.295)
        wrist = arm_pt(side, 0.525)
        hand_t = arm_pt(side, 0.630)
        add_bone(pref + "Shoulder", sh_head, sh_tail, "Chest")
        add_bone(pref + "UpperArm", sh_tail, elbow,   pref + "Shoulder", connect=True)
        add_bone(pref + "LowerArm", elbow,   wrist,   pref + "UpperArm", connect=True)
        add_bone(pref + "Hand",     wrist,   hand_t,  pref + "LowerArm", connect=True)

    # Sweeping high ponytail chain
    add_bone("Ponytail_01", (-0.018, 0.100, 1.738), (-0.125, 0.175, 1.925), "Head")
    add_bone("Ponytail_02", (-0.125, 0.175, 1.925), (-0.255, 0.220, 1.580), "Ponytail_01", connect=True)
    add_bone("Ponytail_03", (-0.255, 0.220, 1.580), (-0.245, 0.195, 1.240), "Ponytail_02", connect=True)
    add_bone("Ponytail_04", (-0.245, 0.195, 1.240), (-0.220, 0.175, 0.900), "Ponytail_03", connect=True)

    # Floating translucent spirit tail chain (Tail_01..04)
    add_bone("Tail_01", (0.000, 0.005, 0.920), (-0.012, 0.012, 0.700), "Hips")
    add_bone("Tail_02", (-0.012, 0.012, 0.700), (-0.048, 0.036, 0.460), "Tail_01", connect=True)
    add_bone("Tail_03", (-0.048, 0.036, 0.460), (-0.035, 0.066, 0.240), "Tail_02", connect=True)
    add_bone("Tail_04", (-0.035, 0.066, 0.240), (0.045,  0.085, 0.050), "Tail_03", connect=True)

    # 6 Wind ribbon chains (2 bones each)
    ribbon_defs = [
        ("RibbonOR", (-0.11, -0.05, 0.88), (-0.36, -0.10, 0.56), (-0.28, 0.08, 0.18)),
        ("RibbonOL", ( 0.11, -0.05, 0.88), ( 0.36, -0.10, 0.56), ( 0.28, 0.08, 0.18)),
        ("RibbonFR", (-0.07, -0.08, 0.88), (-0.20, -0.14, 0.48), (-0.06, 0.00, 0.11)),
        ("RibbonFL", ( 0.07, -0.08, 0.88), ( 0.20, -0.14, 0.48), ( 0.06, 0.00, 0.11)),
        ("RibbonBR", (-0.08,  0.08, 0.86), (-0.29,  0.25, 0.48), (-0.16, 0.20, 0.13)),
        ("RibbonBL", ( 0.08,  0.08, 0.86), ( 0.29,  0.25, 0.48), ( 0.16, 0.20, 0.13)),
    ]
    for pref, p0, p1, p2 in ribbon_defs:
        add_bone(pref + "_01", p0, p1, "Hips")
        add_bone(pref + "_02", p1, p2, pref + "_01", connect=True)

    # Sockets (non-deforming)
    for side, suf, pref in ((1, "L", "Left"), (-1, "R", "Right")):
        pp = arm_pt(side, 0.575) + Vector((0, -0.03, -0.01))
        add_bone("socket_palm_" + suf, pp, pp + Vector((0, -0.08, 0)), pref + "Hand", deform=False)
    add_bone("socket_core", (0.0, -0.16, 1.24), (0.0, -0.26, 1.24), "Chest", deform=False)
    add_bone("socket_mark", (0.0,  0.10, 1.35), (0.0,  0.20, 1.35), "Chest", deform=False)

    bpy.ops.object.mode_set(mode="OBJECT")
    arm_obj.select_set(False)
    return arm_obj


def dist_point_to_seg(p, a, b):
    ab = b - a
    l2 = ab.length_squared
    if l2 < 1e-10:
        return (p - a).length
    t = max(0.0, min(1.0, (p - a).dot(ab) / l2))
    return (p - (a + ab * t)).length


def bind_mesh_to_armature(obj, arm_obj):
    obj.parent = arm_obj
    for m in list(obj.modifiers):
        if m.type == "ARMATURE":
            obj.modifiers.remove(m)
    m = obj.modifiers.new("Armature", "ARMATURE")
    m.object = arm_obj
    obj.vertex_groups.clear()


def set_rigid_weight(obj, bone_name):
    vg = obj.vertex_groups.new(name=bone_name)
    vg.add(list(range(len(obj.data.vertices))), 1.0, "REPLACE")


def set_capsule_weights(obj, arm_obj, bone_names, power=4.4, max_inf=4):
    segs = {bn: (arm_obj.data.bones[bn].head_local.copy(), arm_obj.data.bones[bn].tail_local.copy()) for bn in bone_names}
    vgs = {bn: obj.vertex_groups.new(name=bn) for bn in bone_names}
    for vi, v in enumerate(obj.data.vertices):
        scored = sorted(((1.0 / ((dist_point_to_seg(v.co, a, b) + 0.020) ** power), bn)
                         for bn, (a, b) in segs.items()), reverse=True)[:max_inf]
        tot = sum(w for w, _ in scored)
        for w, bn in scored:
            vgs[bn].add([vi], w / tot, "REPLACE")


def weight_all(arm_obj):
    rigid_map = {
        "storm_spirit_head": "Head",
        "storm_spirit_eye_L": "Head",
        "storm_spirit_eye_R": "Head",
        "storm_spirit_lashes": "Head",
        "storm_spirit_ears": "Head",
        "storm_spirit_ear_ornament": "Head",
        "storm_spirit_hair_tie": "Head",
        "storm_spirit_back_mark": "Chest",
        "storm_spirit_hand_L": "LeftHand",
        "storm_spirit_hand_R": "RightHand",
    }
    for name, bn in rigid_map.items():
        o = bpy.data.objects.get(name)
        if o:
            bind_mesh_to_armature(o, arm_obj)
            set_rigid_weight(o, bn)

    # Bracers: split by X sign and height (right upper-arm band vs forearms)
    br = bpy.data.objects.get("storm_spirit_bracers")
    if br:
        bind_mesh_to_armature(br, arm_obj)
        vgL = br.vertex_groups.new(name="LeftLowerArm")
        vgR = br.vertex_groups.new(name="RightLowerArm")
        vgRU = br.vertex_groups.new(name="RightUpperArm")
        for vi, v in enumerate(br.data.vertices):
            if v.co.x >= 0:
                vgL.add([vi], 1.0, "REPLACE")
            elif v.co.z > 1.24:
                vgRU.add([vi], 1.0, "REPLACE")
            else:
                vgR.add([vi], 1.0, "REPLACE")

    # Hair: cap -> Head; ponytail -> Head + Ponytail_01..04
    hair = bpy.data.objects.get("storm_spirit_hair")
    if hair:
        bind_mesh_to_armature(hair, arm_obj)
        p_bones = ["Head", "Ponytail_01", "Ponytail_02", "Ponytail_03", "Ponytail_04"]
        segs = {bn: (arm_obj.data.bones[bn].head_local.copy(), arm_obj.data.bones[bn].tail_local.copy()) for bn in p_bones}
        vgs = {bn: hair.vertex_groups.new(name=bn) for bn in p_bones}
        for vi, v in enumerate(hair.data.vertices):
            if v.co.y < 0.115 and v.co.x > -0.105:
                vgs["Head"].add([vi], 1.0, "REPLACE")
            else:
                scored = sorted(((1.0 / ((dist_point_to_seg(v.co, a, b) + 0.028) ** 4.0), bn)
                                 for bn, (a, b) in segs.items()), reverse=True)[:3]
                tot = sum(w for w, _ in scored)
                for w, bn in scored:
                    vgs[bn].add([vi], w / tot, "REPLACE")

    # Bodice, skirt/coat-tails, spirit tail, wind ribbons
    for name, bones in (
        ("storm_spirit_bodice", ["Hips", "Spine", "Chest", "Neck"]),
        ("storm_spirit_skirt_belt", ["Hips", "Tail_01", "Tail_02"]),
        ("storm_spirit_tail", ["Hips", "Tail_01", "Tail_02", "Tail_03", "Tail_04"]),
        ("storm_spirit_ribbons", [
            "Hips",
            "RibbonOR_01", "RibbonOR_02", "RibbonOL_01", "RibbonOL_02",
            "RibbonFR_01", "RibbonFR_02", "RibbonFL_01", "RibbonFL_02",
            "RibbonBR_01", "RibbonBR_02", "RibbonBL_01", "RibbonBL_02",
        ]),
    ):
        o = bpy.data.objects.get(name)
        if o:
            bind_mesh_to_armature(o, arm_obj)
            set_capsule_weights(o, arm_obj, bones, power=4.4)

    # Body: region-filtered smooth weighting
    body = bpy.data.objects.get("storm_spirit_body")
    if body:
        bind_mesh_to_armature(body, arm_obj)
        all_b = ["Hips", "Spine", "Chest", "Neck", "Head",
                 "LeftShoulder", "LeftUpperArm", "LeftLowerArm", "LeftHand",
                 "RightShoulder", "RightUpperArm", "RightLowerArm", "RightHand"]
        segs = {bn: (arm_obj.data.bones[bn].head_local.copy(), arm_obj.data.bones[bn].tail_local.copy()) for bn in all_b}
        vgs = {bn: body.vertex_groups.new(name=bn) for bn in all_b}
        for vi, v in enumerate(body.data.vertices):
            x, y, z = v.co
            if abs(x) > 0.165:
                cand = ["Chest", "LeftShoulder", "LeftUpperArm", "LeftLowerArm", "LeftHand"] if x >= 0 else ["Chest", "RightShoulder", "RightUpperArm", "RightLowerArm", "RightHand"]
            elif z > 1.44:
                cand = ["Chest", "Neck", "Head"]
            else:
                cand = ["Hips", "Spine", "Chest", "LeftShoulder", "RightShoulder"]
            scored = sorted(((1.0 / ((dist_point_to_seg(v.co, *segs[bn]) + 0.022) ** 4.6), bn)
                             for bn in cand), reverse=True)[:4]
            tot = sum(w for w, _ in scored)
            for w, bn in scored:
                vgs[bn].add([vi], w / tot, "REPLACE")


def main():
    arm_obj = build_armature()
    weight_all(arm_obj)
    print("spirit_rig bones:", len(arm_obj.data.bones),
          "deforming:", sum(1 for b in arm_obj.data.bones if b.use_deform))
    sio.save_spirit_next(__file__, "S5: floating spirit_rig (38 bones, 4 sockets), clean skin weights (max 4/vert)")


main()
