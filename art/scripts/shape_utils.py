"""Small geometry helpers shared by block-out and modelling scripts.

All functions append to plain vertex/face lists (mathutils Vectors or tuples),
so a script can build several parts into one mesh and create the object once
with blend_io.mesh_object().
"""

import math

from mathutils import Vector


def spow(t, n):
    """Signed power used for superellipse rings (n = 2 is a circle)."""
    return math.copysign(abs(t) ** (2.0 / n), t)


def ring(center, ax_a, ax_b, ra, rb, n=8, ex=2.0, phase=0.0):
    pts = []
    for k in range(n):
        a = 2 * math.pi * k / n + phase
        pts.append(center + ax_a * (ra * spow(math.cos(a), ex)) + ax_b * (rb * spow(math.sin(a), ex)))
    return pts


def add_verts(verts, pts):
    i0 = len(verts)
    verts.extend(pts)
    return list(range(i0, i0 + len(pts)))


def bridge(faces, a, b, closed=True):
    n = len(a)
    for k in range(n if closed else n - 1):
        k2 = (k + 1) % n
        faces.append((a[k], a[k2], b[k2], b[k]))


def cap_ladder(faces, r, flip=False):
    n = len(r)
    for i in range(n // 2 - 1):
        q = (r[i], r[i + 1], r[n - 2 - i], r[n - 1 - i])
        faces.append(q[::-1] if flip else q)


def grid_faces(faces, idx, closed_u=False):
    """idx[i][j] vertex indices; quads between neighbours."""
    nu, nv = len(idx), len(idx[0])
    for i in range(nu if closed_u else nu - 1):
        i2 = (i + 1) % nu
        for j in range(nv - 1):
            faces.append((idx[i][j], idx[i2][j], idx[i2][j + 1], idx[i][j + 1]))


def cubic(p0, p1, p2, p3, s):
    u = 1 - s
    return u ** 3 * p0 + 3 * u * u * s * p1 + 3 * u * s * s * p2 + s ** 3 * p3


def cubic_tan(p0, p1, p2, p3, s):
    u = 1 - s
    return (3 * u * u * (p1 - p0) + 6 * u * s * (p2 - p1) + 3 * s * s * (p3 - p2)).normalized()


def blade(verts, faces, pts4, width, thick, up_hint, nseg=10, nring=8,
          taper_w=0.8, taper_h=0.5, tip_extra=0.0):
    """Tapered lens-section blade along a cubic curve, closed, pointed tip.

    up_hint: function(point, tangent) -> Vector giving the thin (thickness)
    direction, or a fixed Vector.
    """
    p0, p1, p2, p3 = [Vector(p) for p in pts4]
    rings = []
    for k in range(nseg):
        s = k / nseg
        p = cubic(p0, p1, p2, p3, s)
        tan = cubic_tan(p0, p1, p2, p3, s)
        up = up_hint(p, tan) if callable(up_hint) else Vector(up_hint)
        up = (up - tan * up.dot(tan)).normalized()
        wide = tan.cross(up).normalized()
        w = width / 2 * (1 - s) ** taper_w
        h = thick / 2 * max((1 - s) ** taper_h, 0.12)
        r = []
        for q in range(nring):
            a = 2 * math.pi * q / nring
            ca, sa = math.cos(a), math.sin(a)
            r.append(p + wide * (w * math.copysign(abs(ca) ** 0.8, ca))
                     + up * (h * math.copysign(abs(sa) ** 1.3, sa)))
        rings.append(add_verts(verts, r))
    tip = len(verts)
    verts.append(p3 + cubic_tan(p0, p1, p2, p3, 1.0) * tip_extra)
    for a, b in zip(rings[:-1], rings[1:]):
        bridge(faces, a, b)
    for q in range(nring):
        faces.append((rings[-1][q], rings[-1][(q + 1) % nring], tip))
    cap_ladder(faces, rings[0], flip=True)


def smoothstep(e0, e1, x):
    t = max(0.0, min(1.0, (x - e0) / (e1 - e0)))
    return t * t * (3 - 2 * t)


def recalc_normals(obj):
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.update()
