"""Shared modelling, painterly texture, rigging, animation, preview, and glTF export helpers
for the 3 Hollow Abyss Enemy Archetypes (Abyss Juggernaut, Abyss Revenant, Abyss Wraith).
"""

import bpy
import bmesh
import math
import pathlib
import numpy as np
from mathutils import Vector, Matrix, Euler

ROOT = pathlib.Path(__file__).resolve().parents[5]
ENEMY_ART_DIR = ROOT / "art" / "enemies" / "hollow_abyss" / "enemies"
BLEND_DIR = ENEMY_ART_DIR / "blender"
TEX_DIR = ENEMY_ART_DIR / "textures"
PREV_DIR = ENEMY_ART_DIR / "previews"


def ensure_dirs():
    for d in (BLEND_DIR, TEX_DIR, PREV_DIR):
        d.mkdir(parents=True, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = 30
    bpy.context.scene.unit_settings.system = "METRIC"
    bpy.context.scene.unit_settings.scale_length = 1.0


# ------------------------------------------------------------------ bmesh builders

def make_mesh_obj(name, bm, mat=None, smooth=True, collection=None):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = smooth
    obj = bpy.data.objects.new(name, me)
    if collection is None:
        bpy.context.scene.collection.objects.link(obj)
    else:
        collection.objects.link(obj)
    if mat is not None:
        obj.data.materials.append(mat)
    return obj


def add_loft(bm, rings, closed_u=True, cap_start=True, cap_end=True):
    """Loft a list of rings; each ring is a list of (x, y, z) tuples of equal length."""
    v_rings = []
    for ring in rings:
        v_rings.append([bm.verts.new(Vector(p)) for p in ring])
    n_u = len(v_rings[0])
    for r in range(len(v_rings) - 1):
        r0, r1 = v_rings[r], v_rings[r + 1]
        lim = n_u if closed_u else n_u - 1
        for i in range(lim):
            j = (i + 1) % n_u
            try:
                bm.faces.new((r0[i], r0[j], r1[j], r1[i]))
            except ValueError:
                pass
    if cap_start and closed_u and len(v_rings[0]) >= 3:
        c = sum((v.co for v in v_rings[0]), Vector()) / len(v_rings[0])
        cv = bm.verts.new(c)
        for i in range(n_u):
            j = (i + 1) % n_u
            try:
                bm.faces.new((v_rings[0][j], v_rings[0][i], cv))
            except ValueError:
                pass
    if cap_end and closed_u and len(v_rings[-1]) >= 3:
        c = sum((v.co for v in v_rings[-1]), Vector()) / len(v_rings[-1])
        cv = bm.verts.new(c)
        for i in range(n_u):
            j = (i + 1) % n_u
            try:
                bm.faces.new((v_rings[-1][i], v_rings[-1][j], cv))
            except ValueError:
                pass
    return v_rings


def ellipse_ring(center, rx, ry, segs=12, rot_x=0.0, rot_y=0.0, rot_z=0.0, pinch_y=0.0):
    """Create an elliptical ring in local XY plane, rotated and translated to center."""
    cx, cy, cz = center
    rot = Euler((rot_x, rot_y, rot_z), "XYZ").to_matrix()
    pts = []
    for i in range(segs):
        a = 2.0 * math.pi * i / segs
        x = rx * math.cos(a)
        y = ry * math.sin(a)
        if pinch_y != 0.0 and y < 0:
            x *= (1.0 - pinch_y * (-y / max(ry, 1e-5)))
        v = rot @ Vector((x, y, 0.0))
        pts.append((cx + v.x, cy + v.y, cz + v.z))
    return pts


def add_limb_tube(bm, points_radii, segs=10, cap_start=True, cap_end=True):
    """Build a tube along a 3D spine: list of ((x,y,z), rx, ry)."""
    rings = []
    n = len(points_radii)
    for idx, (pt, rx, ry) in enumerate(points_radii):
        p = Vector(pt)
        if idx == 0:
            tangent = (Vector(points_radii[1][0]) - p).normalized()
        elif idx == n - 1:
            tangent = (p - Vector(points_radii[idx - 1][0])).normalized()
        else:
            tangent = (Vector(points_radii[idx + 1][0]) - Vector(points_radii[idx - 1][0])).normalized()
        if tangent.length < 1e-6:
            tangent = Vector((0, 0, 1))
        up = Vector((0, 1, 0)) if abs(tangent.y) < 0.9 else Vector((1, 0, 0))
        side_x = up.cross(tangent).normalized()
        side_y = tangent.cross(side_x).normalized()
        ring = []
        for s in range(segs):
            a = 2.0 * math.pi * s / segs
            offset = side_x * (rx * math.cos(a)) + side_y * (ry * math.sin(a))
            ring.append(tuple(p + offset))
        rings.append(ring)
    return add_loft(bm, rings, closed_u=True, cap_start=cap_start, cap_end=cap_end)


def add_tapered_spike(bm, base, tip, r_base, segs=6, bend=Vector((0, 0, 0))):
    """Build a stylized slightly-curved horn/spike/flame-tongue from base to tip."""
    b = Vector(base)
    t = Vector(tip)
    mid1 = b.lerp(t, 0.35) + bend * 0.55
    mid2 = b.lerp(t, 0.72) + bend * 0.85
    pts = [
        (b, r_base, r_base * 0.85),
        (mid1, r_base * 0.72, r_base * 0.62),
        (mid2, r_base * 0.36, r_base * 0.30),
        (t, r_base * 0.04, r_base * 0.04),
    ]
    return add_limb_tube(bm, pts, segs=segs, cap_start=True, cap_end=True)


def add_cloth_panel(bm, rows, thickness=0.012):
    """Build a solidified stylized tattered cloth panel from rows of (x, y, z) points.
    rows: list of rows (top to bottom), each row having the same number of points (left to right).
    """
    nr = len(rows)
    nc = len(rows[0])
    front_v = []
    back_v = []
    for r in range(nr):
        fv_row = []
        bv_row = []
        for c in range(nc):
            p = Vector(rows[r][c])
            # Estimate normal from neighbors
            p_r = Vector(rows[min(r + 1, nr - 1)][c]) - Vector(rows[max(r - 1, 0)][c])
            p_c = Vector(rows[r][min(c + 1, nc - 1)]) - Vector(rows[r][max(c - 1, 0)])
            nrm = p_c.cross(p_r)
            if nrm.length < 1e-6:
                nrm = Vector((0, 1, 0))
            else:
                nrm.normalize()
            fv_row.append(bm.verts.new(p + nrm * (thickness * 0.5)))
            bv_row.append(bm.verts.new(p - nrm * (thickness * 0.5)))
        front_v.append(fv_row)
        back_v.append(bv_row)

    for r in range(nr - 1):
        for c in range(nc - 1):
            try:
                bm.faces.new((front_v[r][c], front_v[r][c + 1], front_v[r + 1][c + 1], front_v[r + 1][c]))
                bm.faces.new((back_v[r][c + 1], back_v[r][c], back_v[r + 1][c], back_v[r + 1][c + 1]))
            except ValueError:
                pass
    # Stitch outer rim
    for c in range(nc - 1):
        try:
            bm.faces.new((front_v[0][c + 1], front_v[0][c], back_v[0][c], back_v[0][c + 1]))
            bm.faces.new((front_v[-1][c], front_v[-1][c + 1], back_v[-1][c + 1], back_v[-1][c]))
        except ValueError:
            pass
    for r in range(nr - 1):
        try:
            bm.faces.new((front_v[r][0], front_v[r + 1][0], back_v[r + 1][0], back_v[r][0]))
            bm.faces.new((front_v[r + 1][-1], front_v[r][-1], back_v[r][-1], back_v[r + 1][-1]))
        except ValueError:
            pass


def add_box(bm, center, size, rot=(0, 0, 0)):
    mat = Matrix.Translation(Vector(center)) @ Euler(rot, "XYZ").to_matrix().to_4x4() @ Matrix.Diagonal((size[0], size[1], size[2], 1.0))
    bmesh.ops.create_cube(bm, size=1.0, matrix=mat)


def add_sphere(bm, center, radii, segs=12, rings=8):
    mat = Matrix.Translation(Vector(center)) @ Matrix.Diagonal((radii[0], radii[1], radii[2], 1.0))
    bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=1.0, matrix=mat)


def mirror_mesh_x(bm):
    """Duplicate all geometry in bm mirrored across X=0."""
    ret = bmesh.ops.duplicate(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:])
    verts = [g for g in ret["geom"] if isinstance(g, bmesh.types.BMVert)]
    for v in verts:
        v.co.x = -v.co.x
    faces = [g for g in ret["geom"] if isinstance(g, bmesh.types.BMFace)]
    bmesh.ops.reverse_faces(bm, faces=faces)


# ------------------------------------------------------------------ painterly textures

def _painterly_noise(h, w, seed=1, stretch_y=3.0):
    rng = np.random.default_rng(seed)
    # Multi-octave directional brush strokes
    acc = np.zeros((h, w), dtype=np.float32)
    weights = [(8, 0.45), (16, 0.30), (32, 0.17), (64, 0.08)]
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    for freq, wt in weights:
        gh = max(4, int(freq / stretch_y))
        gw = max(4, freq)
        grid = rng.uniform(0.0, 1.0, (gh, gw)).astype(np.float32)
        sy = (yy / h) * gh
        sx = (xx / w) * gw
        y0 = np.floor(sy).astype(np.int32) % gh
        x0 = np.floor(sx).astype(np.int32) % gw
        y1 = (y0 + 1) % gh
        x1 = (x0 + 1) % gw
        fy = sy - np.floor(sy)
        fx = sx - np.floor(sx)
        fy = fy * fy * (3.0 - 2.0 * fy)
        fx = fx * fx * (3.0 - 2.0 * fx)
        v00 = grid[y0, x0]
        v01 = grid[y0, x1]
        v10 = grid[y1, x0]
        v11 = grid[y1, x1]
        val = (v00 * (1 - fx) + v01 * fx) * (1 - fy) + (v10 * (1 - fx) + v11 * fx) * fy
        acc += val * wt
    return acc


def create_painterly_material(name, base_rgb, dark_rgb, highlight_rgb,
                              metallic=0.2, roughness=0.55,
                              emissive_rgb=None, emissive_strength=0.0,
                              tex_size=256, seed=1, stretch_y=2.5):
    """Create a Blender Principled BSDF material backed by a saved & packed painterly PNG texture."""
    ensure_dirs()
    tex_path = TEX_DIR / f"{name}_albedo.png"
    h = w = tex_size
    n = _painterly_noise(h, w, seed=seed, stretch_y=stretch_y)
    # Vertical painterly gradient (brighter top, deeper shadow bottom)
    grad = np.linspace(0.82, 1.12, h, dtype=np.float32)[:, None]
    t = np.clip(n * grad, 0.0, 1.0)

    c_dark = np.array(dark_rgb, dtype=np.float32)
    c_base = np.array(base_rgb, dtype=np.float32)
    c_hi = np.array(highlight_rgb, dtype=np.float32)

    img_rgb = np.zeros((h, w, 4), dtype=np.float32)
    low_mask = t < 0.5
    u_low = np.clip(t * 2.0, 0.0, 1.0)[..., None]
    u_hi = np.clip((t - 0.5) * 2.0, 0.0, 1.0)[..., None]
    rgb_low = c_dark * (1.0 - u_low) + c_base * u_low
    rgb_hi = c_base * (1.0 - u_hi) + c_hi * u_hi
    img_rgb[..., :3] = np.where(low_mask[..., None], rgb_low, rgb_hi)
    img_rgb[..., 3] = 1.0

    # Save PNG via Blender image API
    bimg = bpy.data.images.new(f"{name}_albedo", width=w, height=h, alpha=False)
    bimg.pixels[:] = img_rgb.ravel()
    bimg.filepath_raw = str(tex_path)
    bimg.file_format = "PNG"
    bimg.save()
    bimg.pack()

    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out_node = nt.nodes.new("ShaderNodeOutputMaterial")
    out_node.location = (400, 0)
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.location = (100, 0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness

    tex_node = nt.nodes.new("ShaderNodeTexImage")
    tex_node.location = (-250, 100)
    tex_node.image = bimg

    nt.links.new(tex_node.outputs["Color"], bsdf.inputs["Base Color"])
    if emissive_rgb is not None and emissive_strength > 0.0:
        bsdf.inputs["Emission Color"].default_value = (*emissive_rgb, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emissive_strength
    nt.links.new(bsdf.outputs["BSDF"], out_node.inputs["Surface"])
    return mat


def generate_box_uvs(obj, scale=1.0):
    """Fast, clean triplanar-box UVs directly on bmesh (no context/edit-mode quirks)."""
    me = obj.data
    bm = bmesh.new()
    bm.from_mesh(me)
    uv_layer = bm.loops.layers.uv.verify()
    for face in bm.faces:
        n = face.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for loop in face.loops:
            co = loop.vert.co
            if az >= ax and az >= ay:
                u, v = co.x * scale + 0.5, co.y * scale + 0.5
            elif ax >= ay:
                u, v = co.y * scale + 0.5, co.z * scale * 0.5
            else:
                u, v = co.x * scale + 0.5, co.z * scale * 0.5
            loop[uv_layer].uv = (u % 1.0, v % 1.0)
    bm.to_mesh(me)
    bm.free()


# ------------------------------------------------------------------ rigging & weighting

def build_armature(name, bone_defs):
    """bone_defs: list of (bname, head, tail, parent_name_or_None)."""
    arm_data = bpy.data.armatures.new(name)
    arm_obj = bpy.data.objects.new(name, arm_data)
    bpy.context.scene.collection.objects.link(arm_obj)
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="EDIT")
    ebones = {}
    for bname, head, tail, parent in bone_defs:
        eb = arm_data.edit_bones.new(bname)
        eb.head = Vector(head)
        eb.tail = Vector(tail)
        if parent and parent in ebones:
            eb.parent = ebones[parent]
        ebones[bname] = eb
    bpy.ops.object.mode_set(mode="OBJECT")
    return arm_obj


def _point_to_segment_dist(p, a, b):
    ab = b - a
    l2 = ab.length_squared
    if l2 < 1e-8:
        return (p - a).length
    t = max(0.0, min(1.0, (p - a).dot(ab) / l2))
    proj = a + ab * t
    return (p - proj).length


def bind_meshes_to_armature(arm_obj, meshes, bone_overrides=None, sharpness=14.0):
    """Deterministic smooth capsule-distance skinning (max 4 bones/vert) + Armature modifier.
    bone_overrides: dict {mesh_name: bone_name} for rigid attachments (weapons, floating props).
    """
    bone_overrides = bone_overrides or {}
    bone_segs = []
    for b in arm_obj.data.bones:
        bone_segs.append((b.name, b.head_local.copy(), b.tail_local.copy()))

    for obj in meshes:
        obj.parent = arm_obj
        mod = obj.modifiers.new("Armature", "ARMATURE")
        mod.object = arm_obj
        obj.vertex_groups.clear()

        if obj.name in bone_overrides:
            bname = bone_overrides[obj.name]
            vg = obj.vertex_groups.new(name=bname)
            vg.add([v.index for v in obj.data.vertices], 1.0, "REPLACE")
            continue

        # Create groups for all deform bones
        vgs = {bname: obj.vertex_groups.new(name=bname) for bname, _, _ in bone_segs}
        for v in obj.data.vertices:
            p = v.co
            dists = []
            for bname, a, b in bone_segs:
                # Don't let Weapon_R pull body vertices unless explicitly overridden
                if bname.startswith("Weapon"):
                    continue
                d = _point_to_segment_dist(p, a, b)
                # Slight left/right side bias so arms/legs don't bleed across X=0
                if bname.startswith("Left") and p.x < -0.04:
                    d += 0.35
                elif bname.startswith("Right") and p.x > 0.04:
                    d += 0.35
                dists.append((d, bname))
            dists.sort(key=lambda x: x[0])
            top = dists[:4]
            min_d = top[0][0]
            weights = []
            total = 0.0
            for d, bname in top:
                w = math.exp(-sharpness * (d - min_d))
                if w > 0.02:
                    weights.append((bname, w))
                    total += w
            for bname, w in weights:
                vgs[bname].add([v.index], w / max(total, 1e-6), "REPLACE")


# ------------------------------------------------------------------ animation & export

def clear_pose(arm):
    for pb in arm.pose.bones:
        pb.rotation_mode = "XYZ"
        pb.rotation_euler = (0.0, 0.0, 0.0)
        pb.location = (0.0, 0.0, 0.0)


def set_rot(arm, bname, rx, ry, rz, frame):
    pb = arm.pose.bones.get(bname)
    if pb:
        pb.rotation_mode = "XYZ"
        pb.rotation_euler = (math.radians(rx), math.radians(ry), math.radians(rz))
        pb.keyframe_insert(data_path="rotation_euler", frame=frame)


def set_loc(arm, bname, lx, ly, lz, frame):
    pb = arm.pose.bones.get(bname)
    if pb:
        pb.location = (lx, ly, lz)
        pb.keyframe_insert(data_path="location", frame=frame)


def bake_nla_clip(arm, name, n_frames, pose_fn):
    if arm.animation_data is None:
        arm.animation_data_create()
    act = bpy.data.actions.new(name=name)
    arm.animation_data.action = act
    clear_pose(arm)
    for f in range(1, n_frames + 1):
        t = (f - 1) / max(n_frames - 1, 1)
        pose_fn(arm, t, f)
    track = arm.animation_data.nla_tracks.new()
    track.name = name
    strip = track.strips.new(name, start=1, action=act)
    strip.action_frame_start = 1
    strip.action_frame_end = n_frames
    arm.animation_data.action = None
    clear_pose(arm)


def count_tris(meshes):
    total = 0
    per_obj = {}
    for o in meshes:
        me = o.data
        me.calc_loop_triangles()
        n = len(me.loop_triangles)
        per_obj[o.name] = n
        total += n
    return total, per_obj


def render_eevee_previews(prefix, height_m=2.0):
    """Render front & 3/4 EEVEE studio previews in neutral A-pose (never saves scene changes)."""
    ensure_dirs()
    # Temporarily disable NLA evaluation so previews show clean rest A-pose
    nla_states = []
    for o in bpy.data.objects:
        if o.type == "ARMATURE" and o.animation_data:
            nla_states.append((o, o.animation_data.use_nla))
            o.animation_data.use_nla = False
            clear_pose(o)
    bpy.context.view_layer.update()

    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 900
    scene.render.resolution_y = 1100
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "Standard"

    if scene.world is None:
        scene.world = bpy.data.worlds.new("PreviewWorld")
    scene.world.use_nodes = True
    bg = scene.world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.06, 0.07, 0.10, 1.0)
        bg.inputs["Strength"].default_value = 0.65

    def aim(obj, loc, tgt):
        obj.location = Vector(loc)
        d = Vector(tgt) - Vector(loc)
        obj.rotation_mode = "QUATERNION"
        obj.rotation_quaternion = d.to_track_quat("-Z", "Y")

    tmp_objs = []
    lights = [
        ("PREV_Key", (-2.8, -3.4, 3.2), (0, 0, height_m * 0.52), 260.0, (1.0, 0.96, 0.92)),
        ("PREV_Fill", (2.8, -2.5, 1.8), (0, 0, height_m * 0.50), 120.0, (0.76, 0.88, 1.0)),
        ("PREV_Rim", (0.4, 3.6, 2.6), (0, 0, height_m * 0.58), 220.0, (0.45, 0.95, 1.0)),
    ]
    for lname, loc, tgt, energy, col in lights:
        ld = bpy.data.lights.new(lname, type="AREA")
        ld.energy = energy
        ld.color = col
        ld.size = 2.4
        lo = bpy.data.objects.new(lname, ld)
        scene.collection.objects.link(lo)
        aim(lo, loc, tgt)
        tmp_objs.append(lo)

    cd = bpy.data.cameras.new("PREV_CAM")
    cam = bpy.data.objects.new("PREV_CAM", cd)
    scene.collection.objects.link(cam)
    scene.camera = cam
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = height_m * 1.25
    tmp_objs.append(cam)

    D = 8.0
    zc = height_m * 0.52
    out_paths = {}
    for vname, loc in [("front", (0.0, -D, zc)), ("tq", (-D * 0.68, -D * 0.73, zc))]:
        aim(cam, loc, (0.0, 0.0, zc))
        p = PREV_DIR / f"{prefix}_{vname}.png"
        scene.render.filepath = str(p)
        bpy.ops.render.render(write_still=True)
        out_paths[vname] = p
        print("RENDERED PREVIEW", p)

    # Clean up temporary preview lights/camera so they aren't exported
    for o in tmp_objs:
        bpy.data.objects.remove(o, do_unlink=True)
    # Restore NLA state for glTF export
    for o, st in nla_states:
        o.animation_data.use_nla = st
    return out_paths


def export_enemy_glb(arm_obj, meshes, glb_path):
    glb_path = pathlib.Path(glb_path)
    glb_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    arm_obj.select_set(True)
    bpy.context.view_layer.objects.active = arm_obj
    for m in meshes:
        m.select_set(True)

    bpy.ops.export_scene.gltf(
        filepath=str(glb_path),
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_def_bones=False,
        export_animations=True,
        export_animation_mode="NLA_TRACKS",
        export_materials="EXPORT",
        export_image_format="AUTO",
    )
    print("EXPORTED GLB", glb_path, "size:", glb_path.stat().st_size, "bytes")
    return glb_path.stat().st_size
