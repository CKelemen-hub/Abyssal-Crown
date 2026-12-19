"""Shadow Stage 2, step 06d: weapon blocks (sword, scabbard, tassel, daggers).

Run on the latest version:
  blender --background art/characters/shadow/blender/shadow_v###.blend \
      --python art/characters/shadow/scripts/06d_weapons.py
Replaces the WEAPONS objects and saves the next version.

Every weapon is built in its own local frame: origin at the grip point (the
guard for the sword and scabbard), local +Z along the blade towards the tip,
local +X towards the cutting edge, flats facing local +-Y. The object is then
placed with its matrix, so Stage 5 can parent it to a socket without
re-modelling.

Sizes (shadow-tech.md 1.5, shadow.md 7.2):
- Fang knives (daggers): 0.63 m in all: pommel spike 4 cm, grip 11 cm,
  guard 3 cm, curved single-edged blade 0.45 m, 5 cm wide at the base.
  A mirrored pair. shadow_dagger_R sits in the right fist in reverse grip, the
  blade coming out of the little-finger side, angled back towards the elbow on
  the outer side of the forearm; shadow_dagger_L stands beside his left foot
  for the review (no sheaths in the design; hand sockets come with the rig).
- Sword: 1.30 m: fang pommel 7 cm, grip 0.28 m, broken-ring guard 0.14 m
  across, single-edged blade 0.95 m. Sheathed on the back.
- Scabbard: 1.00 m, the blade outline grown by about 5 mm, pointed chape.
- Tassel: 0.25 m cord from the pommel with a stone, hanging straight down.

Back carry: the plan's numbers can't all hold with a 1.00 m scabbard (60
degrees with the mouth at 1.58 m puts the tip at 0.71 m, not 0.80 m), so the
pommel position wins: pommel at about (-0.31, 1.90), scabbard mouth behind the
right shoulder at about 1.58 m, 65 degrees from horizontal, tip behind and
just outside the left hip at about 0.68 m. The depth behind the back and the
lean are fitted to the body, coat and guards with a 1.2 cm gap (fit_back_offset).
"""

import bpy
import math
import sys
import pathlib

from mathutils import Vector, Matrix

HERE = pathlib.Path(__file__).resolve()
ROOT = HERE.parents[4]
sys.path.insert(0, str(ROOT / "art" / "scripts"))
import blend_io as io  # noqa: E402
import shape_utils as su  # noqa: E402

CID = "shadow"
STEEL = (0.62, 0.66, 0.74, 1.0)
SCABBARD_COLOR = (0.36, 0.37, 0.43, 1.0)
TASSEL_COLOR = (0.42, 0.30, 0.34, 1.0)

SWORD_ANGLE = 65.0
SWORD_MOUTH_XZ = (-0.162, 1.583)
BACK_CLEARANCE = 0.012      # gap between scabbard and body/coat (back armour fills it in Stage 3)
FIT_OBJECTS = ("shadow_body", "shadow_coat", "shadow_belt", "shadow_collar",
               "shadow_pauldron_L", "shadow_pauldron_R", "shadow_pauldron_spike_L", "shadow_pauldron_spike_R")
DAGGER_GRIP_ANGLE = 55.0    # from the across-the-fist line towards the elbow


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

    def ngon(self, r, flat=True, flip=False):
        self.face(r[::-1] if flip else r, flat)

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


def tube(mb, z0, z1, r0, r1, n=8, ry_scale=1.0, cap0=True, cap1=True, segs=1):
    rings = []
    for k in range(segs + 1):
        t = k / segs
        z, r = z0 + (z1 - z0) * t, r0 + (r1 - r0) * t
        rings.append(mb.add([Vector((r * math.cos(2 * math.pi * q / n),
                                     r * ry_scale * math.sin(2 * math.pi * q / n), z)) for q in range(n)]))
    for a, b in zip(rings[:-1], rings[1:]):
        mb.bridge(a, b)
    if cap0:
        mb.ngon(rings[0], flip=True)
    if cap1:
        mb.ngon(rings[-1])
    return rings


def blade_section(c, w, t, z):
    """6-point single-edged section: edge at +X, flat spine at -X."""
    e, s = c + w * 0.5, c - w * 0.5
    return [Vector((e, 0, z)), Vector((c + w * 0.10, t / 2, z)), Vector((s + w * 0.08, t / 2, z)),
            Vector((s, 0, z)), Vector((s + w * 0.08, -t / 2, z)), Vector((c + w * 0.10, -t / 2, z))]


def build_blade(mb, z0, length, w0, t0, curve, nseg, tip_shape):
    rings = []
    for k in range(nseg):
        s = k / nseg
        c = curve * s * s
        w = max(w0 * (1.0 - s ** tip_shape), w0 * 0.06)
        rings.append(mb.add(blade_section(c, w, t0 * (1.0 - 0.55 * s), z0 + length * s)))
    for a, b in zip(rings[:-1], rings[1:]):
        mb.bridge(a, b, flat=True)
    tip = mb.add([Vector((curve + w0 * 0.08, 0, z0 + length))])[0]
    mb.fan(rings[-1], tip, flat=True)
    mb.ngon(rings[0], flip=True)


def build_dagger(side_name, matrix, mirror):
    mb = MeshBuilder()
    r = tube(mb, -0.055, -0.055, 0.0150, 0.0150, n=8, cap0=False, cap1=False)[0]
    tip = mb.add([Vector((0.004, 0, -0.095))])[0]
    mb.fan(r, tip, flip=True)                                    # pommel spike 4 cm
    tube(mb, -0.055, 0.055, 0.0135, 0.0125, n=8, ry_scale=0.85, cap0=False, cap1=False, segs=2)  # grip
    g = []
    for z in (0.055, 0.085):                                     # guard 3 cm
        g.append(mb.add([Vector((0.048, 0, z)), Vector((0.020, 0.013, z)), Vector((-0.020, 0.013, z)),
                         Vector((-0.040, 0, z)), Vector((-0.020, -0.013, z)), Vector((0.020, -0.013, z))]))
    mb.bridge(g[0], g[1], flat=True)
    mb.ngon(g[0], flip=True)
    mb.ngon(g[1])
    build_blade(mb, 0.085, 0.45, 0.050, 0.008, curve=0.034, nseg=10, tip_shape=1.4)
    if mirror:
        mb.mirror_x()
    return mb.to_object("shadow_dagger_%s" % side_name, "WEAPONS", STEEL, matrix)


def build_sword(matrix):
    mb = MeshBuilder()
    pr = tube(mb, -0.280, -0.300, 0.0185, 0.0200, n=8, cap0=False, cap1=False)
    tip = mb.add([Vector((0.010, 0, -0.350))])[0]
    mb.fan(pr[-1], tip, flip=True)                               # fang pommel 7 cm
    tube(mb, -0.280, -0.012, 0.0165, 0.0160, n=8, ry_scale=0.85, cap0=True, cap1=False, segs=3)  # grip
    # broken-ring guard: annulus 0.14 m across, wedge missing on the spine side
    n, gap = 26, math.radians(38.0)
    a0, span = math.pi + gap / 2, 2 * math.pi - gap
    rings = []
    for z in (-0.012, 0.012):
        outer = [Vector((0.070 * math.cos(a0 + span * k / n), 0.070 * math.sin(a0 + span * k / n), z)) for k in range(n + 1)]
        inner = [Vector((0.024 * math.cos(a0 + span * k / n), 0.024 * math.sin(a0 + span * k / n), z)) for k in range(n + 1)]
        rings.append((mb.add(outer), mb.add(inner)))
    (o0, i0), (o1, i1) = rings
    mb.bridge(o0, o1, closed=False)
    mb.bridge(i1, i0, closed=False)
    for k in range(n):
        mb.face((o1[k], o1[k + 1], i1[k + 1], i1[k]), flat=True)
        mb.face((o0[k + 1], o0[k], i0[k], i0[k + 1]), flat=True)
    mb.face((o0[0], i0[0], i1[0], o1[0]), flat=True)
    mb.face((o1[-1], i1[-1], i0[-1], o0[-1]), flat=True)
    tube(mb, -0.012, 0.030, 0.026, 0.024, n=8, ry_scale=0.5)     # blade collar
    build_blade(mb, 0.0, 0.95, 0.040, 0.009, curve=-0.018, nseg=14, tip_shape=6.0)
    return mb.to_object("shadow_sword", "WEAPONS", STEEL, matrix)


def build_scabbard(matrix):
    mb = MeshBuilder()
    rings = []
    nseg = 12
    for k in range(nseg + 1):
        s = k / nseg
        z = 0.014 + (1.00 - 0.014) * s
        bs = min(z / 0.95, 1.0)
        c = -0.018 * bs * bs
        w = 0.040 * max(1.0 - bs ** 6.0, 0.10) + 0.010
        if s > 0.92:
            w *= 1.0 - (s - 0.92) / 0.08 * 0.75
        t = 0.024 * (1.0 - 0.35 * s) + (0.006 if k == 0 else 0.0)
        w += 0.006 if k == 0 else 0.0
        pts = []
        for q in range(10):
            a = 2 * math.pi * q / 10
            pts.append(Vector((c + 0.002 + w / 2 * su.spow(math.cos(a), 2.6),
                               t / 2 * su.spow(math.sin(a), 2.6), z)))
        rings.append(mb.add(pts))
    for a, b in zip(rings[:-1], rings[1:]):
        mb.bridge(a, b)
    mb.ngon(rings[0], flip=True)
    tip = mb.add([Vector((-0.012, 0, 1.03))])[0]
    mb.fan(rings[-1], tip)
    return mb.to_object("shadow_scabbard", "WEAPONS", SCABBARD_COLOR, matrix)


def build_tassel(top_world):
    mb = MeshBuilder()
    rings = []
    for k in range(6):
        z = -0.20 * k / 5
        sway = 0.012 * math.sin(k / 5 * math.pi)
        rings.append(mb.add([Vector((sway + 0.004 * math.cos(2 * math.pi * q / 6),
                                     0.004 * math.sin(2 * math.pi * q / 6), z)) for q in range(6)]))
    for a, b in zip(rings[:-1], rings[1:]):
        mb.bridge(a, b)
    mb.ngon(rings[0], flip=True)
    mb.ngon(rings[-1])
    c = Vector((0.0, 0, -0.225))                                 # stone
    s = mb.add([c + Vector((0, 0, 0.025)), c + Vector((0.014, 0, 0)), c + Vector((0, 0.014, 0)),
                c + Vector((-0.014, 0, 0)), c + Vector((0, -0.014, 0)), c + Vector((0, 0, -0.025))])
    for k in range(4):
        a, b = s[1 + k], s[1 + (k + 1) % 4]
        mb.face((s[0], a, b), flat=True)
        mb.face((s[5], b, a), flat=True)
    return mb.to_object("shadow_sword_tassel", "WEAPONS", TASSEL_COLOR, Matrix.Translation(top_world))


def fit_back_offset(ang):
    """Distance behind the body for the scabbard: y = y0 + k * s along it.

    Samples the evaluated body, coat, belt, collar and guards under the
    scabbard's path and picks the closest straight line that keeps
    BACK_CLEARANCE everywhere, with the guard ring (0.07 m radius, spanning
    +-0.07 m in depth) clear of the shoulder.
    """
    import numpy as np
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
    for s in np.linspace(0.03, 1.0, 40):
        hw = 0.5 * (0.040 * max(1.0 - min(s / 0.95, 1.0) ** 6.0, 0.10) + 0.010) + 0.006
        sel = (np.abs(along - s) < 0.03) & (np.abs(across) < hw)
        if sel.any():
            ss.append(s)
            req.append(P[sel, 1].max() + 0.5 * 0.024 * (1.0 - 0.35 * s) + BACK_CLEARANCE)
    ss, req = np.array(ss), np.array(req)
    sel = (np.abs(along) < 0.02) & (np.abs(across) < 0.072)
    req_guard = (P[sel, 1].max() + 0.070 + 0.006) if sel.any() else 0.0
    best = None
    for y0 in np.arange(0.06, 0.32, 0.002):
        if y0 < req_guard:
            continue
        for k in np.arange(-0.20, 0.30, 0.005):
            y = y0 + k * ss
            if (y >= req).all():
                cost = float((y - req).sum())
                if best is None or cost < best[0]:
                    best = (cost, float(y0), float(k))
    if best is None:
        print("FIT FAILED, using defaults")
        return 0.17, 0.065
    print("BACK FIT y0 %.3f lean %.3f (guard needs %.3f)" % (best[1], best[2], req_guard))
    return best[1], best[2]


def main():
    io.check_opened_latest(CID)
    io.remove_objects_with_prefix("shadow_dagger")
    for n in ("shadow_sword", "shadow_scabbard", "shadow_sword_tassel"):
        io.remove_object(n)
    stray = bpy.data.collections.get("Collection")
    if stray and not stray.objects and not stray.children:
        bpy.data.collections.remove(stray)

    ang = math.radians(SWORD_ANGLE)
    y0, lean = fit_back_offset(ang)
    d = Vector((math.cos(ang), lean, -math.sin(ang))).normalized()
    up = Vector((math.sin(ang), 0.0, math.cos(ang)))
    m_sword = frame(Vector((SWORD_MOUTH_XZ[0], y0, SWORD_MOUTH_XZ[1])), d, up)
    build_sword(m_sword)
    build_scabbard(m_sword)
    build_tassel(m_sword @ Vector((0, 0, -0.300)))

    h = bpy.data.objects["shadow_hand_R"]
    gc, ga, bd = Vector(h["grip_center"]), Vector(h["grip_axis"]), Vector(h["blade_dir"])
    th = math.radians(DAGGER_GRIP_ANGLE)
    a = (ga * math.cos(th) + bd * math.sin(th)).normalized()
    build_dagger("R", frame(gc, a, ga - a * ga.dot(a)), mirror=False)
    build_dagger("L", frame(Vector((0.50, 0.02, 0.095)), Vector((0, 0, 1)), Vector((-1, 0, 0))), mirror=True)

    io.save_next(CID, __file__, "weapon blocks: sword, scabbard, tassel on the back; fang knives")


if __name__ == "__main__":
    main()
