"""Shadow Stage 5, step 18: Godot-compatible humanoid armature (shadow_rig)
and attachment socket bones.

Run on the latest version:
  blender --background art/characters/shadow/blender/shadow_v031.blend \
      --python art/characters/shadow/scripts/18_rig_sockets.py

Saves shadow_v032.blend.

Bone naming follows Godot 4.8's Humanoid SkeletonProfile (asset-pipeline.md 6):
- Core: Root, Hips, Spine, Chest, UpperChest, Neck, Head, LeftEye, RightEye
- Hair: Forelock_01, Forelock_02
- Arms: Left/RightShoulder, Left/RightUpperArm, Left/RightLowerArm, Left/RightHand
- Legs: Left/RightUpperLeg, Left/RightLowerLeg, Left/RightFoot, Left/RightToes
- Coat: 6 chains x 3 bones (Coat_{Front,Side,Back}_{L,R}_01..03)
- Sockets (non-deforming, use_deform=False):
    socket_hand_L, socket_hand_R, socket_palm_L, socket_palm_R,
    socket_back_weapon, socket_chest_emblem, socket_eye_L, socket_eye_R,
    socket_feet, socket_crown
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

# Landmark coordinates matching 02_body.py / 12_collar_undersuit.py
SHOULDER = Vector((0.178, 0.000, 1.497))
APOSE_DEG = 45.0
HIP = Vector((0.095, 0.000, 0.960))
KNEE = Vector((0.100, -0.006, 0.510))
ANKLE = Vector((0.110, 0.012, 0.085))


def add_bone(eb, name, head, tail, parent=None, deform=True, connected=False):
    b = eb.new(name)
    b.head = Vector(head)
    b.tail = Vector(tail)
    b.use_deform = deform
    if parent is not None:
        b.parent = eb[parent]
        b.use_connect = connected
    return b


def build_armature():
    io.remove_object("shadow_rig")
    arm_data = bpy.data.armatures.new("shadow_rig")
    arm_data.display_type = "OCTAHEDRAL"
    arm_obj = bpy.data.objects.new("shadow_rig", arm_data)
    io.ensure_collection("RIG").objects.link(arm_obj)

    bpy.ops.object.select_all(action="DESELECT")
    arm_obj.select_set(True)
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="EDIT")
    eb = arm_data.edit_bones

    # 1. Core humanoid spine
    add_bone(eb, "Root",       (0.0, 0.000, 0.000), (0.0, 0.000, 0.140), parent=None, deform=False)
    add_bone(eb, "Hips",       (0.0, 0.004, 0.955), (0.0, 0.002, 1.080), parent="Root", deform=True)
    add_bone(eb, "Spine",      (0.0, 0.002, 1.080), (0.0, 0.000, 1.220), parent="Hips", deform=True, connected=True)
    add_bone(eb, "Chest",      (0.0, 0.000, 1.220), (0.0, 0.000, 1.365), parent="Spine", deform=True, connected=True)
    add_bone(eb, "UpperChest", (0.0, 0.000, 1.365), (0.0, 0.006, 1.545), parent="Chest", deform=True, connected=True)
    add_bone(eb, "Neck",       (0.0, 0.006, 1.545), (0.0, 0.012, 1.640), parent="UpperChest", deform=True, connected=True)
    add_bone(eb, "Head",       (0.0, 0.012, 1.640), (0.0, 0.012, 1.855), parent="Neck", deform=True, connected=True)

    # 2. Eyes & forelock hair chain
    for side, prefix in ((1, "Left"), (-1, "Right")):
        eye_obj = bpy.data.objects.get("shadow_eye_%s" % ("L" if side > 0 else "R"))
        ec = Vector(eye_obj["socket_eye"]) if eye_obj and "socket_eye" in eye_obj else Vector((side * 0.038, -0.075, 1.729))
        add_bone(eb, f"{prefix}Eye", ec, ec + Vector((0.0, -0.04, 0.0)), parent="Head", deform=True)

    add_bone(eb, "Forelock_01", (0.015, -0.088, 1.835), (0.010, -0.095, 1.765), parent="Head", deform=True)
    add_bone(eb, "Forelock_02", (0.010, -0.095, 1.765), (0.005, -0.098, 1.700), parent="Forelock_01", deform=True, connected=True)

    # 3. Arms (A-pose 45 deg down)
    ca, sa = math.cos(math.radians(APOSE_DEG)), math.sin(math.radians(APOSE_DEG))
    for side, prefix in ((1, "Left"), (-1, "Right")):
        along = Vector((side * ca, 0.0, -sa))
        sh = Vector((side * SHOULDER.x, SHOULDER.y, SHOULDER.z))
        elb = sh + along * 0.330
        wri = sh + along * 0.600
        hnd = sh + along * 0.710
        add_bone(eb, f"{prefix}Shoulder", (side * 0.045, 0.002, 1.495), sh, parent="UpperChest", deform=True)
        add_bone(eb, f"{prefix}UpperArm", sh, elb, parent=f"{prefix}Shoulder", deform=True, connected=True)
        add_bone(eb, f"{prefix}LowerArm", elb, wri, parent=f"{prefix}UpperArm", deform=True, connected=True)
        add_bone(eb, f"{prefix}Hand",     wri, hnd, parent=f"{prefix}LowerArm", deform=True, connected=True)

    # 4. Legs
    for side, prefix in ((1, "Left"), (-1, "Right")):
        hip = Vector((side * HIP.x, HIP.y, HIP.z))
        kne = Vector((side * KNEE.x, KNEE.y, KNEE.z))
        ank = Vector((side * ANKLE.x, ANKLE.y, ANKLE.z))
        ball = Vector((side * 0.109, -0.145, 0.024))
        toe = Vector((side * 0.109, -0.232, 0.024))
        add_bone(eb, f"{prefix}UpperLeg", hip, kne, parent="Hips", deform=True)
        add_bone(eb, f"{prefix}LowerLeg", kne, ank, parent=f"{prefix}UpperLeg", deform=True, connected=True)
        add_bone(eb, f"{prefix}Foot",     ank, ball, parent=f"{prefix}LowerLeg", deform=True, connected=True)
        add_bone(eb, f"{prefix}Toes",     ball, toe, parent=f"{prefix}Foot", deform=True, connected=True)

    # 5. Coat tail chains (6 chains x 3 bones, parented to Hips)
    coat_chains = [
        ("Front", 58.0),
        ("Side", 104.0),
        ("Back", 152.0),
    ]
    z_pts = [1.060, 0.820, 0.560, 0.310]
    r_pts = [0.165, 0.220, 0.285, 0.345]
    for side, sname in ((1, "L"), (-1, "R")):
        for cname, phi_deg in coat_chains:
            pr = math.radians(phi_deg)
            pts = [
                Vector((side * r * math.sin(pr), 0.004 - r * 0.82 * math.cos(pr), z))
                for r, z in zip(r_pts, z_pts)
            ]
            add_bone(eb, f"Coat_{cname}_{sname}_01", pts[0], pts[1], parent="Hips", deform=True)
            add_bone(eb, f"Coat_{cname}_{sname}_02", pts[1], pts[2], parent=f"Coat_{cname}_{sname}_01", deform=True, connected=True)
            add_bone(eb, f"Coat_{cname}_{sname}_03", pts[2], pts[3], parent=f"Coat_{cname}_{sname}_02", deform=True, connected=True)

    # 6. Attachment socket bones (non-deforming, use_deform=False)
    for side, sname, prefix in ((1, "L", "Left"), (-1, "R", "Right")):
        g = bpy.data.objects.get(f"shadow_gauntlet_{sname}")
        sh_pt = Vector(g["socket_hand"]) if g and "socket_hand" in g else Vector((side * 0.64, 0.0, 1.02))
        sp_pt = Vector(g["socket_palm"]) if g and "socket_palm" in g else sh_pt
        along = Vector((side * ca, 0.0, -sa))
        up = Vector((side * sa, 0.0, ca))
        add_bone(eb, f"socket_hand_{sname}", sh_pt, sh_pt - along * 0.08, parent=f"{prefix}Hand", deform=False)
        add_bone(eb, f"socket_palm_{sname}", sp_pt, sp_pt - up * 0.08, parent=f"{prefix}Hand", deform=False)

    # Back weapon socket at scabbard mouth, pointing down along the scabbard
    scab = bpy.data.objects.get("shadow_scabbard")
    if scab:
        bw_head = scab.matrix_world.translation.copy()
        bw_dir = (scab.matrix_world.to_3x3() @ Vector((0.0, 0.0, 1.0))).normalized()
    else:
        bw_head = Vector((-0.150, 0.152, 1.565))
        bw_dir = Vector((0.48, -0.01, -0.87)).normalized()
    add_bone(eb, "socket_back_weapon", bw_head, bw_head + bw_dir * 0.12, parent="UpperChest", deform=False)

    # Chest emblem socket
    emb = bpy.data.objects.get("shadow_chest_emblem")
    em_pt = Vector(emb["socket_chest_emblem"]) if emb and "socket_chest_emblem" in emb else Vector((0.0, -0.145, 1.402))
    add_bone(eb, "socket_chest_emblem", em_pt, em_pt + Vector((0.0, -0.08, 0.0)), parent="UpperChest", deform=False)

    # Eye sockets
    for side, sname in ((1, "L"), (-1, "R")):
        eye_obj = bpy.data.objects.get(f"shadow_eye_{sname}")
        ec = Vector(eye_obj["socket_eye"]) if eye_obj and "socket_eye" in eye_obj else Vector((side * 0.038, -0.075, 1.729))
        add_bone(eb, f"socket_eye_{sname}", ec, ec + Vector((0.0, -0.06, 0.0)), parent="Head", deform=False)

    # Feet & crown sockets
    add_bone(eb, "socket_feet",  (0.0, 0.0, 0.000), (0.0, -0.12, 0.000), parent="Root", deform=False)
    add_bone(eb, "socket_crown", (0.0, 0.0, 2.020), (0.0,  0.00, 2.120), parent="Head", deform=False)

    bpy.ops.object.mode_set(mode="OBJECT")

    total = len(arm_data.bones)
    deform = sum(1 for b in arm_data.bones if b.use_deform)
    sockets = [b.name for b in arm_data.bones if b.name.startswith("socket_")]
    print(f"Built shadow_rig: {total} bones ({deform} deforming, {len(sockets)} sockets)")
    for s in sockets:
        b = arm_data.bones[s]
        p = b.head_local
        print(f"  {s:22s} parent={b.parent.name:12s} pos=({p.x:+.3f}, {p.y:+.3f}, {p.z:+.3f})")
    return arm_obj


def main():
    io.check_opened_latest(CID)
    build_armature()
    io.save_next(CID, __file__, "Godot-compatible humanoid armature (shadow_rig) and attachment sockets")


if __name__ == "__main__":
    main()
