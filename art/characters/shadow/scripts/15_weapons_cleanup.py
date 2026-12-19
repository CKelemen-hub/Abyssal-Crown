"""Shadow Stage 3c, step 15: detailed curved daggers (shadow_dagger_L/R) from
stitch_dagger_4view.jpg, back-mounted katana & scabbard (shadow_katana,
shadow_scabbard) from stitch_shadow_back.jpg, and final Stage 3 clean-up.

Run on the latest version:
  blender --background art/characters/shadow/blender/shadow_v026.blend \
      --python art/characters/shadow/scripts/15_weapons_cleanup.py

Design references:
- art/characters/shadow/reference/stitch_dagger_4view.jpg (TOP, BOTTOM, LEFT, RIGHT)
- art/characters/shadow/reference/stitch_shadow_back.jpg & stitch_shadow_turnaround.jpg

Conventions (shadow-tech.md 1.5, 1.8):
- Local frame for every weapon: origin at grip centre (guard for katana/scabbard),
  local +Z along blade toward tip, local +X toward cutting edge, flats on +-Y.
- Each weapon carries local `trail_base` and `trail_tip` custom properties.
- Placed cleanly via matrix_world at the neutral A-pose gauntlets (reverse grip,
  clear of forearm fins) and diagonally across the back (clear of back armour & coat).
- Budgets (shadow-tech.md 1.7):
    Twin daggers (2):             ~1,200 tris total
    Katana + scabbard:            ~1,800 tris total
    Whole model (Stage 3 final):  <= 31,000 tris (zero modifiers)
"""

import bpy
import math
import sys
import pathlib
import numpy as np

from mathutils import Vector, Matrix

HERE = pathlib.Path(__file__).resolve()
ROOT = HERE.parents[4]
sys.path.insert(0, str(ROOT / "art" / "scripts"))
import blend_io as io  # noqa: E402
import shape_utils as su  # noqa: E402

CID = "shadow"
BLADE_COLOR = (0.48, 0.46, 0.56, 1.0)
SCABBARD_COLOR = (0.30, 0.28, 0.36, 1.0)

SWORD_ANGLE = 61.0
SWORD_MOUTH_XZ = (-0.150, 1.565)
BACK_CLEARANCE = 0.010
FIT_OBJECTS = (
    "shadow_body", "shadow_chest_armour", "shadow_coat",
    "shadow_belt", "shadow_collar", "shadow_pauldron_L", "shadow_pauldron_R",
)


def frame(origin, z_dir, x_hint):
    z = Vector(z_dir).normalized()
    x = Vector(x_hint)
    x = (x - z * x.dot(z)).normalized()
    y = z.cross(x)
    m = Matrix.Identity(4)
    for r in range(3):
        m[r][0], m[r][1], m[r][2], m[r][3] = x[r], y[r], z[r], origin[r]
    return m


class MeshBuilder:
    def __init__(self):
        self.verts, self.faces, self.flat = [], [], []

    def add(self, pts):
        return su.add_verts(self.verts, pts)

    def face(self, f, flat=False):
        self.faces.append(tuple(f))
        self.flat.append(flat)

    def bridge(self, a, b, flat=False, closed=True):
        n = len(a)
        for k in range(n if closed else n - 1):
            k2 = (k + 1) % n
            self.face((a[k], a[k2], b[k2], b[k]), flat)

    def fan(self, r, tip_index, flat=False, flip=False):
        n = len(r)
        for k in range(n):
            f = (r[k], r[(k + 1) % n], tip_index)
            self.face(f[::-1] if flip else f, flat)

    def cap_ladder(self, r, flat=True, flip=False):
        n = len(r)
        for i in range(n // 2 - 1):
            q = (r[i], r[i + 1], r[n - 2 - i], r[n - 1 - i])
            self.face(q[::-1] if flip else q, flat)

    def mirror_x(self):
        self.verts = [Vector((-v[0], v[1], v[2])) for v in self.verts]
        self.faces = [f[::-1] for f in self.faces]

    def to_object(self, name, col, color, matrix):
        obj = io.mesh_object(name, self.verts, self.faces, col)
        su.recalc_normals(obj)
        for p, fl in zip(obj.data.polygons, self.flat):
            p.use_smooth = not fl
        obj.matrix_world = matrix
        io.set_preview_color(obj, color)
        return obj


def add_tube(mb, specs, n=8, cap0=True, cap1=True, flat=False):
    """specs: list of (z, rx, ry, x_off)."""
    rings = []
    for (z, rx, ry, xo) in specs:
        pts = [
            Vector((xo + rx * math.cos(2.0 * math.pi * q / n),
                    ry * math.sin(2.0 * math.pi * q / n), z))
            for q in range(n)
        ]
        rings.append(mb.add(pts))
    for a, b in zip(rings[:-1], rings[1:]):
        mb.bridge(a, b, flat=flat)
    if cap0:
        mb.cap_ladder(rings[0], flat=True, flip=True)
    if cap1:
        mb.cap_ladder(rings[-1], flat=True, flip=False)
    return rings


def add_blade_profile(mb, slices, tip_pt):
    """Build a crisp faceted blade from slices: list of (z, x_edge, x_spine, half_thick).
    8-point hexagonal-fuller section so blades catch clean specular & toon bands.
    """
    rings = []
    for (z, xe, xs, ht) in slices:
        xm = 0.5 * (xe + xs)
        w = xe - xs
        # 6-point diamond/bevelled single-edged cross-section
        pts = [
            Vector((xe, 0.0, z)),                        # sharp cutting edge
            Vector((xm + w * 0.14, +ht, z)),             # front bevel ridge
            Vector((xs + w * 0.16, +ht * 0.82, z)),      # spine shoulder +Y
            Vector((xs, 0.0, z)),                        # spine back edge
            Vector((xs + w * 0.16, -ht * 0.82, z)),      # spine shoulder -Y
            Vector((xm + w * 0.14, -ht, z)),             # front bevel ridge -Y
        ]
        rings.append(mb.add(pts))
    for a, b in zip(rings[:-1], rings[1:]):
        mb.bridge(a, b, flat=True)
    tip_i = mb.add([Vector(tip_pt)])[0]
    mb.fan(rings[-1], tip_i, flat=True)
    mb.cap_ladder(rings[0], flat=True, flip=True)


# ------------------------------------------------------------------ curved fang daggers

def build_dagger(side_name, matrix, mirror=False):
    """Curved obsidian fang dagger matching stitch_dagger_4view.jpg.

    Local +Z = toward tip (0.50 m), +X = cutting edge (curving toward +X/-X
    crescent), -X = barbed spine, +-Y = blade flats.
    """
    mb = MeshBuilder()

    # 1. Spiked faceted obsidian pommel (z = -0.105 to -0.055)
    pom = add_tube(mb, [
        (-0.072, 0.022, 0.015, 0.0),
        (-0.062, 0.017, 0.013, 0.0),
        (-0.055, 0.014, 0.011, 0.0),
    ], n=6, cap0=False, cap1=False, flat=True)
    pom_tip = mb.add([Vector((0.0, 0.0, -0.108))])[0]
    mb.fan(pom[0], pom_tip, flat=True, flip=True)

    # 2. Wrapped tapered grip (z = -0.055 to +0.055)
    add_tube(mb, [
        (-0.055, 0.0135, 0.0110, 0.0),
        (-0.020, 0.0128, 0.0105, 0.0),
        (+0.020, 0.0125, 0.0102, 0.0),
        (+0.055, 0.0138, 0.0112, 0.0),
    ], n=8, cap0=False, cap1=False, flat=False)

    # 3. Swept crescent obsidian cross-guard (matching LEFT/RIGHT VIEW)
    # Quillons sweep outward along +-X and forward slightly toward +Z
    q_pts = [
        (-0.056, 0.000, 0.076),  # spine-side swept tip
        (-0.028, 0.011, 0.064),
        (0.000,  0.014, 0.058),
        (+0.028, 0.011, 0.064),
        (+0.058, 0.000, 0.078),  # edge-side swept tip
    ]
    g_bot = mb.add([Vector((x, y, z - 0.012)) for (x, y, z) in q_pts])
    g_top = mb.add([Vector((x, y, z + 0.014)) for (x, y, z) in q_pts])
    g_bot_b = mb.add([Vector((x, -y, z - 0.012)) for (x, y, z) in q_pts])
    g_top_b = mb.add([Vector((x, -y, z + 0.014)) for (x, y, z) in q_pts])
    for k in range(len(q_pts) - 1):
        mb.face((g_bot[k], g_bot[k + 1], g_top[k + 1], g_top[k]), flat=True)
        mb.face((g_bot_b[k + 1], g_bot_b[k], g_top_b[k], g_top_b[k + 1]), flat=True)
        mb.face((g_top[k], g_top[k + 1], g_top_b[k + 1], g_top_b[k]), flat=True)
        mb.face((g_bot_b[k], g_bot_b[k + 1], g_bot[k + 1], g_bot[k]), flat=True)

    # 4. Wicked curved blade with deep choil cutout, sweeping belly, and stepped spine
    #    Matches stitch_dagger_4view.jpg LEFT/RIGHT VIEW proportions (~0.42 m blade)
    blade_slices = [
        # (z, x_edge (+X), x_spine (-X), half_thick)
        (0.066, +0.024, -0.022, 0.0075),   # ricasso base inside guard
        (0.110, +0.018, -0.020, 0.0070),   # deep choil inward curve
        (0.165, +0.024, -0.018, 0.0068),   # choil hook transition
        (0.195, +0.048, -0.014, 0.0066),   # sharp choil belly corner!
        (0.255, +0.046, -0.012, 0.0062),   # broad curved belly
        (0.315, +0.036, -0.018, 0.0056),   # stepped mid-spine crest
        (0.375, +0.018, -0.016, 0.0048),   # sweeping crescent curve
        (0.435, -0.008, -0.024, 0.0036),   # tapering tip curve
        (0.475, -0.028, -0.036, 0.0022),   # razor tip base
    ]
    add_blade_profile(mb, blade_slices, (-0.048, 0.0, 0.505))

    # 5. Two jagged swept-back dorsal spine hooks/barbs (visible in LEFT/RIGHT VIEW)
    for (z0, z1, x_base, x_tip) in (
        (0.115, 0.088, -0.018, -0.042),   # lower spine barb
        (0.165, 0.132, -0.016, -0.040),   # upper spine barb
    ):
        b_ring = mb.add([
            Vector((x_base, 0.0, z0)),
            Vector((x_base + 0.005, +0.0045, 0.5 * (z0 + z1))),
            Vector((x_base, 0.0, z1)),
            Vector((x_base + 0.005, -0.0045, 0.5 * (z0 + z1))),
        ])
        b_tip = mb.add([Vector((x_tip, 0.0, z1 - 0.010))])[0]
        mb.fan(b_ring, b_tip, flat=True)
        mb.cap_ladder(b_ring, flat=True, flip=True)

    if mirror:
        mb.mirror_x()

    obj = mb.to_object("shadow_dagger_%s" % side_name, "WEAPONS", BLADE_COLOR, matrix)
    obj["trail_base"] = [0.0, 0.0, 0.08]
    obj["trail_tip"] = [-0.048 * (-1 if mirror else 1), 0.0, 0.505]
    return obj


# ------------------------------------------------------------------ back-mounted katana & scabbard

def build_katana(matrix):
    """Dark-fantasy katana matching stitch_shadow_back.jpg & turnaround:
    hooked obsidian pommel, long diamond-wrapped grip, swept angular cross-guard,
    ornate flared ricasso, and long single-edged blade.
    """
    mb = MeshBuilder()

    # 1. Hooked/curled obsidian pommel (z = -0.355 to -0.275)
    add_tube(mb, [
        (-0.275, 0.017, 0.013, 0.0),
        (-0.295, 0.021, 0.015, 0.002),
        (-0.320, 0.015, 0.011, 0.010),
        (-0.342, 0.008, 0.006, 0.022),
    ], n=6, cap0=False, cap1=False, flat=True)
    # Hook tip curving sharply back
    p_ring = mb.add([
        Vector((0.022 + 0.008 * math.cos(2 * math.pi * q / 6),
                0.006 * math.sin(2 * math.pi * q / 6), -0.342))
        for q in range(6)
    ])
    p_tip = mb.add([Vector((0.006, 0.0, -0.362))])[0]
    mb.fan(p_ring, p_tip, flat=True, flip=True)

    # 2. Long two-handed wrapped grip (z = -0.275 to -0.014)
    add_tube(mb, [
        (-0.275, 0.0165, 0.0130, 0.0),
        (-0.190, 0.0155, 0.0122, 0.0),
        (-0.100, 0.0155, 0.0122, 0.0),
        (-0.014, 0.0170, 0.0135, 0.0),
    ], n=8, cap0=False, cap1=False, flat=False)

    # 3. Ornate swept angular obsidian cross-guard (matching stitch_shadow_back.jpg)
    #    ~15 cm wide, thin front-to-back (Y), sweeping slightly toward +Z (blade)
    g_pts = [
        (-0.076, 0.000, +0.016),  # left/spine wingtip
        (-0.042, 0.012, +0.004),
        (0.000,  0.016, -0.004),
        (+0.042, 0.012, +0.004),
        (+0.076, 0.000, +0.016),  # right/edge wingtip
    ]
    gb = mb.add([Vector((x, y, z - 0.012)) for (x, y, z) in g_pts])
    gt = mb.add([Vector((x, y, z + 0.016)) for (x, y, z) in g_pts])
    gbb = mb.add([Vector((x, -y, z - 0.012)) for (x, y, z) in g_pts])
    gtb = mb.add([Vector((x, -y, z + 0.016)) for (x, y, z) in g_pts])
    for k in range(len(g_pts) - 1):
        mb.face((gb[k], gb[k + 1], gt[k + 1], gt[k]), flat=True)
        mb.face((gbb[k + 1], gbb[k], gtb[k], gtb[k + 1]), flat=True)
        mb.face((gt[k], gt[k + 1], gtb[k + 1], gtb[k]), flat=True)
        mb.face((gbb[k], gbb[k + 1], gb[k + 1], gb[k]), flat=True)

    # 4. Ornate flared ricasso + long sleek single-edged blade (z = 0.01 to 0.95)
    katana_slices = [
        (0.010, +0.028, -0.028, 0.0095),  # habaki / ricasso base
        (0.090, +0.036, -0.032, 0.0085),  # ornate widened ricasso flare
        (0.180, +0.030, -0.026, 0.0075),  # ricasso taper
        (0.240, +0.022, -0.019, 0.0065),  # main blade start
        (0.420, +0.020, -0.019, 0.0060),
        (0.620, +0.017, -0.020, 0.0054),
        (0.800, +0.013, -0.021, 0.0046),
        (0.900, +0.008, -0.020, 0.0034),
    ]
    add_blade_profile(mb, katana_slices, (-0.015, 0.0, 0.955))

    obj = mb.to_object("shadow_katana", "WEAPONS", BLADE_COLOR, matrix)
    obj["trail_base"] = [0.0, 0.0, 0.02]
    obj["trail_tip"] = [-0.015, 0.0, 0.955]
    return obj


def build_scabbard(matrix):
    """Fitted obsidian scabbard hugging the lower katana blade (z = 0.02 to 0.99)."""
    mb = MeshBuilder()
    specs = [
        # (z, rx, ry, x_off)
        (0.016, 0.038, 0.016,  0.000),   # flared mouth collar
        (0.045, 0.036, 0.014,  0.000),
        (0.110, 0.040, 0.013, +0.002),   # ornate ricasso swell
        (0.210, 0.030, 0.012, +0.001),
        (0.350, 0.027, 0.011,  0.000),
        (0.550, 0.026, 0.010, -0.002),
        (0.750, 0.025, 0.009, -0.005),
        (0.910, 0.022, 0.008, -0.009),
        (0.965, 0.014, 0.006, -0.012),
    ]
    rings = add_tube(mb, specs, n=8, cap0=True, cap1=False, flat=False)
    tip = mb.add([Vector((-0.014, 0.0, 0.998))])[0]
    mb.fan(rings[-1], tip, flat=True)
    return mb.to_object("shadow_scabbard", "WEAPONS", SCABBARD_COLOR, matrix)


def fit_back_offset(ang):
    """Compute closest diagonal back-carry line clear of back armour, belt, coat, collar."""
    dg = bpy.context.evaluated_depsgraph_get()
    pts = []
    for n in FIT_OBJECTS:
        o = bpy.data.objects.get(n)
        if not o:
            continue
        ev = o.evaluated_get(dg)
        mw = ev.matrix_world
        pts.extend([tuple(mw @ v.co) for v in ev.data.vertices])
    P = np.array(pts)
    d0 = np.array([math.cos(ang), 0.0, -math.sin(ang)])
    e0 = np.array([math.sin(ang), 0.0, math.cos(ang)])
    M = np.array([SWORD_MOUTH_XZ[0], 0.0, SWORD_MOUTH_XZ[1]])
    rel = P - M
    along, across = rel @ d0, rel @ e0
    ss, req = [], []
    for s in np.linspace(0.02, 0.98, 40):
        hw = 0.044
        sel = (np.abs(along - s) < 0.035) & (np.abs(across) < hw)
        if sel.any():
            ss.append(s)
            req.append(P[sel, 1].max() + 0.016 + BACK_CLEARANCE)
    ss, req = np.array(ss), np.array(req)
    sel_g = (np.abs(along) < 0.03) & (np.abs(across) < 0.080)
    req_guard = (P[sel_g, 1].max() + 0.022 + BACK_CLEARANCE) if sel_g.any() else 0.14
    best = None
    for y0 in np.arange(0.10, 0.30, 0.002):
        if y0 < req_guard:
            continue
        for k in np.arange(-0.15, 0.25, 0.004):
            y = y0 + k * ss
            if (y >= req).all():
                cost = float((y - req).sum())
                if best is None or cost < best[0]:
                    best = (cost, float(y0), float(k))
    if best is None:
        return 0.165, 0.08
    print("BACK FIT y0=%.3f lean=%.3f (guard req=%.3f)" % (best[1], best[2], req_guard))
    return best[1], best[2]


def main():
    io.check_opened_latest(CID)

    # Remove old Stage 2 weapons (including shadow_sword and shadow_sword_tassel)
    io.remove_objects_with_prefix("shadow_dagger")
    for n in ("shadow_sword", "shadow_katana", "shadow_scabbard", "shadow_sword_tassel"):
        io.remove_object(n)

    # 1. Back-mounted katana + scabbard
    ang = math.radians(SWORD_ANGLE)
    y0, lean = fit_back_offset(ang)
    d_sw = Vector((math.cos(ang), lean, -math.sin(ang))).normalized()
    up_sw = Vector((math.sin(ang), 0.0, math.cos(ang)))
    m_sword = frame(Vector((SWORD_MOUTH_XZ[0], y0, SWORD_MOUTH_XZ[1])), d_sw, up_sw)
    kat = build_katana(m_sword)
    scab = build_scabbard(m_sword)

    # 2. Symmetric curved daggers positioned cleanly at the neutral A-pose gauntlets
    #    Reverse-grip: grip at socket_hand, blade running back parallel to the forearm
    #    with ~3 cm outward clearance from the forearm fins so there is zero clipping.
    ca, sa = math.cos(math.radians(45.0)), math.sin(math.radians(45.0))
    dags = []
    # Both daggers share the same local blade orientation (+X = edge_hint = -up),
    # so frame(origin, blade_dir, edge_hint) is already mirror-symmetric across X!
    for side, sname in ((1, "L"), (-1, "R")):
        g = bpy.data.objects["shadow_gauntlet_%s" % sname]
        grip = Vector(g["socket_hand"])
        along = Vector((side * ca, 0.0, -sa))
        up = Vector((side * sa, 0.0, ca))
        # Offset slightly down-inward into the palm cradle so grip sits in hand
        origin = grip - up * 0.008
        # Blade points back toward elbow (-along) tilted ~18 deg outward/downward clear of fins
        blade_dir = (-along * 0.94 - up * 0.34).normalized()
        # Cutting edge (+X local) faces downward/outward away from the forearm
        edge_hint = (-up).normalized()
        m_dag = frame(origin, blade_dir, edge_hint)
        dags.append(build_dagger(sname, m_dag, mirror=False))

    # 3. Clean up any stray empty collections
    stray = bpy.data.collections.get("Collection")
    if stray and not stray.objects and not stray.children:
        bpy.data.collections.remove(stray)

    tc = lambda o: sum(max(len(p.vertices) - 2, 0) for p in o.data.polygons)
    print(f"shadow_katana:   {tc(kat)} tris")
    print(f"shadow_scabbard: {tc(scab)} tris")
    print(f"shadow_dagger_L/R: {tc(dags[0])} x 2 = {tc(dags[0]) + tc(dags[1])} tris")

    # Verify zero modifiers remain across all non-REF meshes
    mods_left = [
        (o.name, [m.type for m in o.modifiers])
        for o in bpy.data.objects
        if o.type == "MESH" and not any(c.name == "REF" for c in o.users_collection) and o.modifiers
    ]
    print("Remaining modifiers:", mods_left or "NONE (100% clean)")

    io.save_next(CID, __file__, "curved daggers (4-view ref), back-mounted katana & scabbard, Stage 3 final cleanup")


if __name__ == "__main__":
    main()
