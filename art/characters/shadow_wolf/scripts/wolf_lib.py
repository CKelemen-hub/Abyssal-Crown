"""Shared geometry and landmarks for the Shadow Wolf step scripts (SW-2 on).

Import at the top of a step script:
    import sys, pathlib
    sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
    import wolf_lib as W

Coordinates: metres, Z up, the wolf faces -Y, origin on the floor at the centre
of the four paws. Its left side is +X (suffix _L). Landmarks were measured on
reference/crops/side.png (3.4 mm per pixel, withers 0.85 m) and front.png
(3.2 mm per pixel); see docs/characters/shadow_wolf-tech.md.
"""
import math
import pathlib
import sys

import bpy
from mathutils import Vector as V

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[2] / "scripts"))   # art/scripts
import blend_io as io      # noqa: E402
import shape_utils as su   # noqa: E402

CID = "shadow_wolf"

# Preview colours (Workbench object colour; materials come in Stage 4).
C_BODY = (0.62, 0.61, 0.64, 1.0)
C_FUR = (0.50, 0.49, 0.54, 1.0)
C_CLAW = (0.22, 0.22, 0.26, 1.0)
C_GLOW = (0.30, 0.86, 0.84, 1.0)
C_NOSE = (0.18, 0.18, 0.21, 1.0)
C_ARMOUR = (0.40, 0.42, 0.52, 1.0)
C_FLAME = (0.52, 0.36, 0.78, 1.0)


def open_latest_check():
    io.check_opened_latest(CID)


def frame_for(t, up_hint):
    t = t.normalized()
    up = up_hint - t * up_hint.dot(t)
    if up.length < 1e-5:
        alt = V((0, -1, 0)) if abs(t.y) < 0.9 else V((0, 0, 1))
        up = alt - t * alt.dot(t)
    up.normalize()
    side = t.cross(up).normalized()
    return side, up


def ring2(c, side, up, w, top, bot, n, ex):
    """Superellipse ring with separate upper and lower half-heights."""
    pts = []
    for k in range(n):
        a = 2 * math.pi * k / n
        ca, sa = math.cos(a), math.sin(a)
        h = top if sa >= 0 else bot
        pts.append(c + side * (w * su.spow(ca, ex)) + up * (h * su.spow(sa, ex)))
    return pts


def loft(verts, faces, st, n=12, ex=2.0, up_hint=(0, 0, 1), cap0=0.0, cap1=0.0):
    """Closed tube through stations {c, w, t, b | h, ex, up}; rounded end caps.

    cap0 / cap1: how far the rounded cap sticks out past the first / last ring
    (0 = flat cap).
    """
    rings, frames = [], []
    m = len(st)
    for i, s in enumerate(st):
        c = V(s["c"])
        if i == 0:
            t = V(st[1]["c"]) - c
        elif i == m - 1:
            t = c - V(st[i - 1]["c"])
        else:
            t = V(st[i + 1]["c"]) - V(st[i - 1]["c"])
        side, up = frame_for(t, V(s.get("up", up_hint)))
        top = s.get("t", s.get("h"))
        bot = s.get("b", s.get("h"))
        rings.append(su.add_verts(verts, ring2(c, side, up, s["w"], top, bot, n, s.get("ex", ex))))
        frames.append((c, t.normalized(), side, up, s["w"], top, bot, s.get("ex", ex)))
    for a, b in zip(rings[:-1], rings[1:]):
        su.bridge(faces, a, b)

    def cap(r, fr, d, sign):
        c, t, side, up, w, top, bot, e = fr
        if d <= 0:
            su.cap_ladder(faces, r)
            return
        mid = su.add_verts(verts, ring2(c + t * (sign * d * 0.62), side, up, w * 0.72, top * 0.72, bot * 0.72, n, e))
        su.bridge(faces, r, mid)
        pole = len(verts)
        verts.append(c + t * (sign * d))
        for k in range(n):
            faces.append((mid[k], mid[(k + 1) % n], pole))

    cap(rings[0], frames[0], cap0, -1.0)
    cap(rings[-1], frames[-1], cap1, 1.0)
    return rings


def ellipsoid(verts, faces, c, r, rot=None, nu=8, nv=6):
    """Low-poly ellipsoid; r = (rx, ry, rz); rot = 3x3 Matrix for the local axes."""
    c = V(c)

    def tr(p):
        return c + (rot @ p if rot is not None else p)

    rings = []
    for j in range(1, nv):
        el = -math.pi / 2 + math.pi * j / nv
        pts = [tr(V((r[0] * math.cos(el) * math.cos(2 * math.pi * i / nu),
                     r[1] * math.cos(el) * math.sin(2 * math.pi * i / nu),
                     r[2] * math.sin(el)))) for i in range(nu)]
        rings.append(su.add_verts(verts, pts))
    bot = len(verts)
    verts.append(tr(V((0, 0, -r[2]))))
    top = len(verts)
    verts.append(tr(V((0, 0, r[2]))))
    for a, b in zip(rings[:-1], rings[1:]):
        su.bridge(faces, a, b)
    for i in range(nu):
        faces.append((rings[0][(i + 1) % nu], rings[0][i], bot))
        faces.append((rings[-1][i], rings[-1][(i + 1) % nu], top))


def tuft(verts, faces, root, direction, length, width, flat, thick=None, bend=(0, 0, 0),
         nseg=4, nring=6, taper_w=0.9):
    """A pointed fur lock, claw, fang or spike (lens section) from root along direction.

    flat: the thin direction (usually the surface normal); bend: offset of the tip.
    """
    d = V(direction).normalized()
    root = V(root)
    b = V(bend)
    p1 = root + d * (length * 0.35)
    p2 = root + d * (length * 0.70) + b * 0.55
    p3 = root + d * length + b
    su.blade(verts, faces, (root, p1, p2, p3), width, thick or width * 0.38, V(flat),
             nseg=nseg, nring=nring, taper_w=taper_w, taper_h=0.6)


def shell(verts, faces, fn, nu, nv):
    """Closed plate between fn(u, v, 0) (outer) and fn(u, v, 1) (inner), u, v in 0..1."""
    O = [[0] * nv for _ in range(nu)]
    I = [[0] * nv for _ in range(nu)]
    for i in range(nu):
        for j in range(nv):
            u, v = i / (nu - 1), j / (nv - 1)
            O[i][j] = len(verts)
            verts.append(fn(u, v, 0))
            I[i][j] = len(verts)
            verts.append(fn(u, v, 1))
    su.grid_faces(faces, O)
    su.grid_faces(faces, I)
    for i in range(nu - 1):
        for j in (0, nv - 1):
            faces.append((O[i][j], O[i + 1][j], I[i + 1][j], I[i][j]))
    for j in range(nv - 1):
        for i in (0, nu - 1):
            faces.append((O[i][j], O[i][j + 1], I[i][j + 1], I[i][j]))


def build(name, verts, faces, col, color, subsurf=0, smooth=True, recalc=True):
    """Create (or replace) the object, fix normals, set the preview colour.

    recalc=False keeps the face winding as built (two-sheet cards)."""
    obj = io.mesh_object(name, verts, faces, col, smooth=smooth)
    if recalc:
        su.recalc_normals(obj)
    io.set_preview_color(obj, color)
    if subsurf:
        io.add_subsurf(obj, subsurf)
    return obj


def lerp(a, b, t):
    return a + (b - a) * t


def mirror_x(p, sgn):
    return V((p[0] * sgn, p[1], p[2]))
