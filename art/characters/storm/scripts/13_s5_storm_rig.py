"""Storm Stage 5, step 13: Godot-compatible humanoid armature (storm_rig),
sockets, and clean skin weights (max 4 weights/vertex).

Run on storm_v012.blend:
  blender --background art/characters/storm/blender/storm_v012.blend \
      --python art/characters/storm/scripts/13_s5_storm_rig.py
Saves storm_v013.blend resting cleanly in neutral A-pose.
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

CID = "storm"

SHOULDER = Vector((0.188, 0.0, 1.495))
APOSE_DEG = 45.0
CA, SA = math.cos(math.radians(APOSE_DEG)), math.sin(math.radians(APOSE_DEG))


def arm_pt(side, t):
    return Vector((side * (SHOULDER.x + CA * t), 0.0, SHOULDER.z - SA * t))


def build_armature():
    io.remove_object("storm_rig")
    arm_data = bpy.data.armatures.new("storm_rig")
    arm_obj = bpy.data.objects.new("storm_rig", arm_data)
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

    # Core spine & head
    add_bone("Root",       (0.0, 0.0, 0.0),    (0.0, 0.0, 0.18),   None, deform=False)
    add_bone("Hips",       (0.0, 0.004, 0.96), (0.0, 0.002, 1.09), "Root")
    add_bone("Spine",      (0.0, 0.002, 1.09), (0.0, 0.000, 1.24), "Hips", connect=True)
    add_bone("Chest",      (0.0, 0.000, 1.24), (0.0, 0.002, 1.40), "Spine", connect=True)
    add_bone("UpperChest", (0.0, 0.002, 1.40), (0.0, 0.008, 1.56), "Chest", connect=True)
    add_bone("Neck",       (0.0, 0.008, 1.56), (0.0, 0.014, 1.65), "UpperChest", connect=True)
    add_bone("Head",       (0.0, 0.014, 1.65), (0.0, 0.018, 1.85), "Neck", connect=True)

    # Arms (L = +X, R = -X)
    for side, pref in ((1, "Left"), (-1, "Right")):
        sh_head = (side * 0.055, 0.005, 1.495)
        sh_tail = (side * SHOULDER.x, 0.0, SHOULDER.z)
        elbow = arm_pt(side, 0.330)
        wrist = arm_pt(side, 0.600)
        hand_t = arm_pt(side, 0.720)
        add_bone(pref + "Shoulder", sh_head, sh_tail, "UpperChest")
        add_bone(pref + "UpperArm", sh_tail, elbow,   pref + "Shoulder", connect=True)
        add_bone(pref + "LowerArm", elbow,   wrist,   pref + "UpperArm", connect=True)
        add_bone(pref + "Hand",     wrist,   hand_t,  pref + "LowerArm", connect=True)

    # Legs (L = +X, R = -X)
    for side, pref in ((1, "Left"), (-1, "Right")):
        hip   = (side * 0.096,  0.000, 0.960)
        knee  = (side * 0.104, -0.006, 0.510)
        ankle = (side * 0.114,  0.012, 0.085)
        ball  = (side * 0.114, -0.095, 0.020)
        toe   = (side * 0.114, -0.165, 0.020)
        add_bone(pref + "UpperLeg", hip,   knee,  "Hips")
        add_bone(pref + "LowerLeg", knee,  ankle, pref + "UpperLeg", connect=True)
        add_bone(pref + "Foot",     ankle, ball,  pref + "LowerLeg", connect=True)
        add_bone(pref + "Toes",     ball,  toe,   pref + "Foot",     connect=True)

    # Ponytail chain
    add_bone("Ponytail_01", (0.0, 0.120, 1.820), (0.0, 0.225, 1.885), "Head")
    add_bone("Ponytail_02", (0.0, 0.225, 1.885), (0.0, 0.295, 1.745), "Ponytail_01", connect=True)
    add_bone("Ponytail_03", (0.0, 0.295, 1.745), (0.0, 0.310, 1.545), "Ponytail_02", connect=True)

    # Front tabard chain
    add_bone("TabardFront_01", (0.0, -0.125, 1.000), (0.0, -0.132, 0.760), "Hips")
    add_bone("TabardFront_02", (0.0, -0.132, 0.760), (0.0, -0.122, 0.520), "TabardFront_01", connect=True)
    add_bone("TabardFront_03", (0.0, -0.122, 0.520), (0.0, -0.108, 0.305), "TabardFront_02", connect=True)

    # Back streamer chain
    add_bone("StreamerBack_01", (0.0, 0.140, 1.330), (0.0, 0.168, 1.040), "UpperChest")
    add_bone("StreamerBack_02", (0.0, 0.168, 1.040), (0.0, 0.176, 0.720), "StreamerBack_01", connect=True)
    add_bone("StreamerBack_03", (0.0, 0.176, 0.720), (0.0, 0.164, 0.415), "StreamerBack_02", connect=True)

    # Sockets (non-deforming)
    for side, suf, pref in ((1, "L", "Left"), (-1, "R", "Right")):
        hp = arm_pt(side, 0.660)
        ht = arm_pt(side, 0.750)
        add_bone("socket_hand_" + suf, hp, ht, pref + "Hand", deform=False)
        pp = arm_pt(side, 0.640) + Vector((0, -0.03, -0.02))
        add_bone("socket_palm_" + suf, pp, pp + Vector((0, -0.08, 0)), pref + "Hand", deform=False)

    da = arm_pt(-1, 0.440)
    add_bone("socket_dragon_arm", da, arm_pt(-1, 0.560), "RightLowerArm", deform=False)
    sh_r = arm_pt(-1, 0.040) + Vector((0, 0, 0.08))
    add_bone("socket_shoulder_R", sh_r, sh_r + Vector((0, 0, 0.10)), "RightUpperArm", deform=False)
    add_bone("socket_spirit_follow", (0.85, 0.75, 1.85), (0.85, 0.65, 1.85), "Root", deform=False)
    add_bone("socket_feet", (0.0, 0.0, 0.02), (0.0, -0.10, 0.02), "Root", deform=False)
    add_bone("socket_core", (0.0, -0.22, 1.35), (0.0, -0.32, 1.35), "UpperChest", deform=False)

    bpy.ops.object.mode_set(mode="OBJECT")
    arm_obj.select_set(False)
    return arm_obj


# ------------------------------------------------------------------ Skin Weighting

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


def set_capsule_weights(obj, arm_obj, bone_names, power=4.5, falloff_scale=1.0, max_inf=4):
    """Assign smooth, normalized weights (max 4/vertex) from bone segment distances."""
    segs = {}
    for bn in bone_names:
        b = arm_obj.data.bones[bn]
        segs[bn] = (b.head_local.copy(), b.tail_local.copy())
    vgs = {bn: obj.vertex_groups.new(name=bn) for bn in bone_names}

    for vi, v in enumerate(obj.data.vertices):
        p = v.co
        scored = []
        for bn, (a, b) in segs.items():
            d = dist_point_to_seg(p, a, b)
            w = 1.0 / ((d * falloff_scale + 0.018) ** power)
            scored.append((w, bn))
        scored.sort(reverse=True)
        top = scored[:max_inf]
        tot = sum(w for w, _ in top)
        if tot > 1e-9:
            for w, bn in top:
                vgs[bn].add([vi], w / tot, "REPLACE")


def weight_all(arm_obj):
    # 1. Rigidly bound accessories, armour, head features
    rigid_map = {
        "storm_head": "Head",
        "storm_ear_L": "Head",
        "storm_ear_R": "Head",
        "storm_eye_L": "Head",
        "storm_eye_R": "Head",
        "storm_blindfold": "Head",
        "storm_hair_tie": "Head",
        "storm_neck_collar": "UpperChest",
        "storm_fur_collar": "UpperChest",
        "storm_neck_chains": "UpperChest",
        "storm_back_capelet": "UpperChest",
        "storm_pauldron_L": "LeftUpperArm",
        "storm_bracer_L": "LeftLowerArm",
        "storm_hand_L": "LeftHand",
        "storm_hand_R": "RightHand",
        "storm_beads": "Hips",
        "storm_sash": "Hips",
    }
    for name, bn in rigid_map.items():
        o = bpy.data.objects.get(name)
        if o:
            bind_mesh_to_armature(o, arm_obj)
            set_rigid_weight(o, bn)

    # 2. Split L/R rigid parts (shin guards & shoes)
    for name, (bL, bR) in (("storm_shin_guards", ("LeftLowerLeg", "RightLowerLeg")),
                           ("storm_shoes", ("LeftFoot", "RightFoot"))):
        o = bpy.data.objects.get(name)
        if not o:
            continue
        bind_mesh_to_armature(o, arm_obj)
        vgL = o.vertex_groups.new(name=bL)
        vgR = o.vertex_groups.new(name=bR)
        for vi, v in enumerate(o.data.vertices):
            (vgL if v.co.x >= 0 else vgR).add([vi], 1.0, "REPLACE")

    # 3. Hair: cranial cap -> Head; ponytail (y > 0.125) -> smooth Head + Ponytail_01..03
    hair = bpy.data.objects.get("storm_hair")
    if hair:
        bind_mesh_to_armature(hair, arm_obj)
        p_bones = ["Head", "Ponytail_01", "Ponytail_02", "Ponytail_03"]
        segs = {bn: (arm_obj.data.bones[bn].head_local.copy(), arm_obj.data.bones[bn].tail_local.copy()) for bn in p_bones}
        vgs = {bn: hair.vertex_groups.new(name=bn) for bn in p_bones}
        for vi, v in enumerate(hair.data.vertices):
            if v.co.y < 0.125:
                vgs["Head"].add([vi], 1.0, "REPLACE")
            else:
                scored = sorted(((1.0 / ((dist_point_to_seg(v.co, a, b) + 0.025) ** 4.0), bn)
                                 for bn, (a, b) in segs.items()), reverse=True)[:3]
                tot = sum(w for w, _ in scored)
                for w, bn in scored:
                    vgs[bn].add([vi], w / tot, "REPLACE")

    # 4. Back streamer -> UpperChest + StreamerBack_01..03
    st = bpy.data.objects.get("storm_back_streamer")
    if st:
        bind_mesh_to_armature(st, arm_obj)
        set_capsule_weights(st, arm_obj, ["UpperChest", "StreamerBack_01", "StreamerBack_02", "StreamerBack_03"], power=4.0)

    # 5. Tabards: front panel -> TabardFront_01..03; side panels -> Hips + L/R UpperLeg
    tab = bpy.data.objects.get("storm_tabards")
    if tab:
        bind_mesh_to_armature(tab, arm_obj)
        t_bones = ["Hips", "TabardFront_01", "TabardFront_02", "TabardFront_03", "LeftUpperLeg", "RightUpperLeg"]
        segs = {bn: (arm_obj.data.bones[bn].head_local.copy(), arm_obj.data.bones[bn].tail_local.copy()) for bn in t_bones}
        vgs = {bn: tab.vertex_groups.new(name=bn) for bn in t_bones}
        for vi, v in enumerate(tab.data.vertices):
            if abs(v.co.x) < 0.11 and v.co.y < -0.05:
                cand = ["Hips", "TabardFront_01", "TabardFront_02", "TabardFront_03"]
            else:
                cand = ["Hips", "LeftUpperLeg" if v.co.x >= 0 else "RightUpperLeg"]
            scored = sorted(((1.0 / ((dist_point_to_seg(v.co, *segs[bn]) + 0.03) ** 3.8), bn)
                             for bn in cand), reverse=True)[:3]
            tot = sum(w for w, _ in scored)
            for w, bn in scored:
                vgs[bn].add([vi], w / tot, "REPLACE")

    # 6. Gi top, lapel, left sleeve
    for name, bones in (
        ("storm_gi_top",   ["Hips", "Spine", "Chest", "UpperChest"]),
        ("storm_gi_lapel", ["Hips", "Spine", "Chest", "UpperChest"]),
        ("storm_sleeve_L", ["LeftShoulder", "LeftUpperArm", "LeftLowerArm"]),
    ):
        o = bpy.data.objects.get(name)
        if o:
            bind_mesh_to_armature(o, arm_obj)
            set_capsule_weights(o, arm_obj, bones, power=4.2)

    # 7. Dragon-scale right arm energy shell: exact same right-arm bones so it never drifts!
    shell = bpy.data.objects.get("storm_arm_shell")
    if shell:
        bind_mesh_to_armature(shell, arm_obj)
        set_capsule_weights(shell, arm_obj, ["UpperChest", "RightShoulder", "RightUpperArm", "RightLowerArm", "RightHand"], power=4.8)

    # 8. Trousers: split strictly by X sign so left & right legs never cross-influence
    tr = bpy.data.objects.get("storm_trousers")
    if tr:
        bind_mesh_to_armature(tr, arm_obj)
        all_b = ["Hips", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot"]
        segs = {bn: (arm_obj.data.bones[bn].head_local.copy(), arm_obj.data.bones[bn].tail_local.copy()) for bn in all_b}
        vgs = {bn: tr.vertex_groups.new(name=bn) for bn in all_b}
        for vi, v in enumerate(tr.data.vertices):
            cand = ["Hips", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot"] if v.co.x >= 0 else ["Hips", "RightUpperLeg", "RightLowerLeg", "RightFoot"]
            scored = sorted(((1.0 / ((dist_point_to_seg(v.co, *segs[bn]) + 0.025) ** 4.5), bn)
                             for bn in cand), reverse=True)[:3]
            tot = sum(w for w, _ in scored)
            for w, bn in scored:
                vgs[bn].add([vi], w / tot, "REPLACE")

    # 9. Body: smart region-filtered smooth weighting (arms, legs, torso/neck) so limbs never pull torso or opposite leg!
    body = bpy.data.objects.get("storm_body")
    if body:
        bind_mesh_to_armature(body, arm_obj)
        all_b = ["Hips", "Spine", "Chest", "UpperChest", "Neck", "Head",
                 "LeftShoulder", "LeftUpperArm", "LeftLowerArm", "LeftHand",
                 "RightShoulder", "RightUpperArm", "RightLowerArm", "RightHand",
                 "LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
                 "RightUpperLeg", "RightLowerLeg", "RightFoot"]
        segs = {bn: (arm_obj.data.bones[bn].head_local.copy(), arm_obj.data.bones[bn].tail_local.copy()) for bn in all_b}
        vgs = {bn: body.vertex_groups.new(name=bn) for bn in all_b}
        for vi, v in enumerate(body.data.vertices):
            x, y, z = v.co
            if z < 0.89:
                # Legs strictly separated by X
                cand = ["Hips", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot"] if x >= 0 else ["Hips", "RightUpperLeg", "RightLowerLeg", "RightFoot"]
            elif abs(x) > 0.21:
                # Out on the arms
                cand = ["UpperChest", "LeftShoulder", "LeftUpperArm", "LeftLowerArm", "LeftHand"] if x >= 0 else ["UpperChest", "RightShoulder", "RightUpperArm", "RightLowerArm", "RightHand"]
            elif z > 1.54:
                cand = ["UpperChest", "Neck", "Head"]
            else:
                cand = ["Hips", "Spine", "Chest", "UpperChest", "LeftShoulder", "RightShoulder"]
            scored = sorted(((1.0 / ((dist_point_to_seg(v.co, *segs[bn]) + 0.022) ** 4.6), bn)
                             for bn in cand), reverse=True)[:4]
            tot = sum(w for w, _ in scored)
            for w, bn in scored:
                vgs[bn].add([vi], w / tot, "REPLACE")


def main():
    io.check_opened_latest(CID)
    arm_obj = build_armature()
    weight_all(arm_obj)
    print("storm_rig bones:", len(arm_obj.data.bones),
          "deforming:", sum(1 for b in arm_obj.data.bones if b.use_deform))
    io.save_next(CID, __file__, "S5: Godot humanoid storm_rig (41 bones, 9 sockets), clean skin weights (max 4/vert)")


main()
