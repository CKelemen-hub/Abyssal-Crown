"""Shadow Stage 2, step 04: simple hands (shadow_hand_L, shadow_hand_R).

Run on the latest version:
  blender --background art/characters/shadow/blender/shadow_v###.blend \
      --python art/characters/shadow/scripts/04_hands.py
Replaces the hand objects and saves the next version.

Each hand: a boxy palm lofted from the wrist to the knuckles, four fingers of
three tapered segments and a thumb, slightly smoothed. The wrists continue the
A-pose arms of shadow_body (shoulder joint, 45 degrees down, 0.60 m to the
wrist), so the hand sits on the end of the arm.

- Left hand: neutral A-pose, palm facing down and in, fingers relaxed.
- Right hand: a loose fist turned palm-back, holding the right dagger in
  reverse grip (the blade then lies along the top of the forearm, where it
  reads from the front and from the game camera). This is a display pose for
  the Stage 2 review only: Stage 3 builds both gauntlet hands in the neutral
  pose and the grip comes from the rig in Stage 5.
The grip frame is stored on shadow_hand_R as custom properties (grip_center,
grip_axis, blade_dir) for the weapon step.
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

SHOULDER = Vector((0.178, 0.0, 1.497))  # from 02_body.py
APOSE_DEG = 45.0
WRIST_T = 0.60

# palm rings: distance from the wrist, width (thumb to little finger), thickness
PALM = [(-0.012, 0.050, 0.030), (0.000, 0.056, 0.028), (0.030, 0.078, 0.030),
        (0.065, 0.086, 0.028), (0.092, 0.084, 0.022)]
PALM_LEN = 0.092
# fingers: side offset at the knuckle, segment lengths, base radius, spread (deg)
FINGERS = [
    ("index", 0.029, (0.040, 0.025, 0.021), 0.0090, 5.0),
    ("middle", 0.009, (0.044, 0.028, 0.022), 0.0092, 1.0),
    ("ring", -0.011, (0.041, 0.026, 0.021), 0.0087, -4.0),
    ("little", -0.029, (0.032, 0.020, 0.018), 0.0078, -9.0),
]
CURL_RELAXED = (14.0, 22.0, 14.0)
CURL_FIST = (82.0, 98.0, 62.0)


def rot_about(v, axis, ang):
    return v * math.cos(ang) + axis.cross(v) * math.sin(ang) + axis * axis.dot(v) * (1 - math.cos(ang))


def ring_pts(c, side, up, w, h, n=8, ex=2.2):
    pts = []
    for k in range(n):
        a = 2 * math.pi * k / n
        cs, sn = math.cos(a), math.sin(a)
        ps = math.copysign(abs(cs) ** (2 / ex), cs)
        pu = math.copysign(abs(sn) ** (2 / ex), sn)
        pts.append(c + side * (w * ps) + up * (h * pu))
    return pts


class Mesh:
    def __init__(self):
        self.v, self.f = [], []

    def add_ring(self, pts):
        i0 = len(self.v)
        self.v.extend(pts)
        return list(range(i0, i0 + len(pts)))

    def bridge(self, a, b):
        n = len(a)
        for k in range(n):
            self.f.append((a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]))

    def cap(self, r, flip=False):
        n = len(r)
        for i in range(n // 2 - 1):
            q = (r[i], r[i + 1], r[n - 2 - i], r[n - 1 - i])
            self.f.append(q[::-1] if flip else q)


def build_hand(side_sign, pose):
    m = Mesh()
    ca, sa = math.cos(math.radians(APOSE_DEG)), math.sin(math.radians(APOSE_DEG))
    along = Vector((side_sign * ca, 0.0, -sa))
    up = Vector((side_sign * sa, 0.0, ca))        # back of the hand
    thumb = Vector((0.0, -1.0, 0.0))              # thumb side (forward)
    if pose == "fist":
        # turn palm-back: back of the hand faces forward, thumb points down-in
        up = Vector((0.0, -1.0, 0.0))
        thumb = (along.cross(up)) * (-1 if side_sign < 0 else 1)
        thumb.normalize()
        if thumb.z > 0:
            thumb = -thumb
    wrist = SHOULDER.copy()
    wrist.x *= side_sign
    wrist = wrist + along * WRIST_T

    # palm
    prev = None
    first = None
    for (s, w, h) in PALM:
        c = wrist + along * s
        r = m.add_ring(ring_pts(c, thumb, up, w / 2, h / 2, n=12, ex=3.0))
        if prev is None:
            first = r
        else:
            m.bridge(prev, r)
        prev = r
    m.cap(first, flip=True)
    m.cap(prev)

    curl = CURL_FIST if pose == "fist" else CURL_RELAXED
    knuckle = wrist + along * PALM_LEN
    for (name, off, lens, rad, spread) in FINGERS:
        arch = -0.004 * (abs(off) / 0.03) ** 2
        base = knuckle + thumb * off + up * arch - along * 0.006
        fa, fu, fs = along.copy(), up.copy(), thumb.copy()
        sp = math.radians(spread) * (0.4 if pose == "fist" else 1.0)
        fa = rot_about(fa, fu, sp)
        fs = rot_about(fs, fu, sp)
        pts, frames = [base], [(fa, fu, fs)]
        p = base
        for j, L in enumerate(lens):
            ang = math.radians(curl[j])
            fa = rot_about(fa, fs, -ang)   # bend towards the palm
            fu = rot_about(fu, fs, -ang)
            p = p + fa * L
            pts.append(p)
            frames.append((fa, fu, fs))
        build_tube(m, pts, frames, rad)

    # thumb: rooted inside the palm near the wrist on the thumb side, angled
    # forward and towards the palm, then curling towards the fingers (relaxed)
    # or across the front of the curled fingers (fist)
    tb = wrist + along * 0.018 + thumb * 0.022 - up * 0.004
    if pose == "fist":
        fa = (along * 0.80 + thumb * 0.25 - up * 0.55).normalized()
        tcurl = (20.0, 35.0, 25.0)
        towards = -up + along * 0.2
    else:
        fa = (along * 0.80 + thumb * 0.42 - up * 0.22).normalized()
        tcurl = (10.0, 16.0, 12.0)
        towards = along - up * 0.5
    fu = (up - fa * fa.dot(up)).normalized()
    fs = fa.cross(fu).normalized()
    pts, frames = [tb], [(fa, fu, fs)]
    p = tb
    for j, L in enumerate((0.042, 0.031, 0.025)):
        ang = math.radians(tcurl[j])
        k = fa.cross(towards.normalized())
        if k.length > 1e-6:
            k.normalize()
            fa = rot_about(fa, k, ang)
            fu = rot_about(fu, k, ang)
            fs = rot_about(fs, k, ang)
        p = p + fa * L
        pts.append(p)
        frames.append((fa, fu, fs))
    build_tube(m, pts, frames, 0.0115)

    name = "shadow_hand_%s" % ("L" if side_sign > 0 else "R")
    obj = io.mesh_object(name, [tuple(v) for v in m.v], m.f, "BODY")
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(obj.data)
    bm.free()
    io.add_subsurf(obj, 1)
    if pose == "fist":
        grip = wrist + along * 0.078 - up * 0.004 - (up.cross(along)).normalized() * 0.0
        # the grip runs through the fist from the thumb side to the little-finger side
        obj["grip_center"] = list(wrist + along * 0.080 + up * 0.002)
        obj["grip_axis"] = list(-thumb)          # towards the little finger
        obj["blade_dir"] = list(-along)          # back along the forearm, to the elbow
        obj["blade_up"] = list(-thumb)           # blade sits on the little-finger side
    return obj


def build_tube(m, pts, frames, rad):
    n = len(pts)
    rings = []
    for i in range(n):
        fa, fu, fs = frames[i]
        if 0 < i < n - 1:
            fa2, fu2, fs2 = frames[i + 1]
            fu = (fu + fu2).normalized()
            fs = (fs + fs2).normalized()
        t = i / (n - 1)
        r = rad * (1.0 - 0.25 * t)
        rings.append(m.add_ring(ring_pts(pts[i], fs, fu, r, r * 0.88)))
        if i < n - 1:
            # mid-segment ring keeps the joints readable
            mid = (pts[i] + pts[i + 1]) / 2
            fa2, fu2, fs2 = frames[i + 1]
            r2 = rad * (1.0 - 0.25 * (i + 0.5) / (n - 1)) * 0.97
            rings.append(m.add_ring(ring_pts(mid, fs2, fu2, r2, r2 * 0.86)))
    # rounded tip
    fa, fu, fs = frames[-1]
    tip = pts[-1] + fa * rad * 0.55
    rt = rad * 0.75 * 0.6
    rings.append(m.add_ring(ring_pts(tip, fs, fu, rt, rt * 0.85)))
    for a, b in zip(rings[:-1], rings[1:]):
        m.bridge(a, b)
    m.cap(rings[0], flip=True)
    m.cap(rings[-1])


def main():
    io.check_opened_latest(CID)
    build_hand(1, "relaxed")
    build_hand(-1, "fist")
    io.save_next(CID, __file__, "simple hands: left relaxed, right loose fist (dagger display grip)")


if __name__ == "__main__":
    main()
