"""Run from repository root using Blender --background --factory-startup --python.
Metres, Z up in Blender, Y up in glTF. All module origins sit on the ground.
"""
from pathlib import Path
from math import sin, cos, pi, tau, sqrt, radians
from random import Random
import bpy
import bmesh
from mathutils import Vector as V, noise

root = Path(__file__).resolve().parents[3]
out = root / "assets/models/frozen_alps"
out.mkdir(exist_ok=True, parents=True)
src = Path(__file__).parent
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = "METRIC"
bpy.context.preferences.filepaths.save_version = 0
rng = Random(3824)
rand = rng.uniform
Z = V((0, 0, 1))
X = V((1, 0, 0))
Y = V((0, 1, 0))
mats = {}
verts, faces, slots = [], [], []
parts = []


def material(name, rgb, rough=.82, metal=0):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*rgb, 1)
    m.use_nodes = True
    node = m.node_tree.nodes.get("Principled BSDF")
    node.inputs["Base Color"].default_value = m.diffuse_color
    node.inputs["Roughness"].default_value = rough
    node.inputs["Metallic"].default_value = metal
    mats[name] = m
    return name


slate = material("schist", (.11, .145, .18))
stone = material("basalt", (.12, .17, .22))
trim = material("pewter", (.22, .27, .31), .42, .42)
bronze = material("tarnish", (.31, .183, .073), .44, .62)
dark = material("iron", (.024, .032, .04), .5, .36)
pine = material("balsam", (.013, .05, .044))
spray = material("tips", (.036, .097, .083))
snow = material("rime", (.61, .73, .81))
wood = material("larch", (.118, .064, .037))
oak = material("oak", (.174, .097, .056))
hemp = material("hemp", (.29, .19, .096))
ice = material("blue_ice", (.077, .29, .4), .24)


def ring(points):
    idx = len(verts)
    verts.extend(points)
    return list(range(idx, len(verts)))


def face(ids, mat):
    faces.append(ids)
    slots.append(mat)


def loft(rows, mat, close=True):
    last = None
    for row in rows:
        cur = ring(row)
        if last is None:
            if close:
                face(cur[::-1], mat)
        else:
            for i in range(len(row)):
                face([last[i-1], last[i], cur[i], cur[i-1]], mat)
        last = cur
    if close:
        face(last, mat)


def tube(a, b, r, mat, n=7, top=None):
    a, b = V(a), V(b)
    axis = (b-a).normalized()
    u = axis.cross(Z if abs(axis.z) < .96 else Y).normalized()
    v = axis.cross(u)
    dirs = [u*cos(i*tau/n)+v*sin(i*tau/n) for i in range(n)]
    loft([[c+d*k for d in dirs] for c,k in [(a,r),(b,r if top is None else top)]],mat)


def box(center, dims, mat, turn=0):
    x,y,z = [d*.5 for d in dims]
    u, v = V((cos(turn),sin(turn),0)), V((-sin(turn),cos(turn),0))
    loft([[V(center)+u*i*x+v*j*y+h*Z for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]]
          for h in [-z,z]], mat)


def finish(name, bevel=0, smooth=False):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    names = list(dict.fromkeys(slots))
    for key in names:
        mesh.materials.append(mats[key])
    for f, key in zip(mesh.polygons, slots):
        f.material_index = names.index(key)
        f.use_smooth = smooth
    mesh.update()
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    if name.startswith("crag"):
        for edge in bm.edges:
            if edge.is_manifold and edge.calc_face_angle() > radians(39):
                edge.smooth = False
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    scene.collection.objects.link(obj)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    if bevel:
        mod = obj.modifiers.new("Weathered arrises", "BEVEL")
        mod.width = bevel
        mod.segments = 1
        mod.angle_limit = radians(35)
        mod.use_clamp_overlap = False
        bpy.ops.object.modifier_apply(modifier=mod.name)
    obj.data.calc_loop_triangles()
    print(name, len(obj.data.loop_triangles), "triangles", flush=True)
    bpy.ops.export_scene.gltf(filepath=str(out / (name+".glb")), export_format="GLB",
                              use_selection=True, export_yup=True, export_apply=True,
                              export_animations=False, export_cameras=False, export_lights=False)
    parts.append(obj)
    verts.clear()
    faces.clear()
    slots.clear()


def escarpment(base, rx, ry, height, tilt, sides=20, layers=15, frozen=False):
    # Angular strata, continuous fractures along the grain, finer chipped facets.
    phase = rand(0, tau)
    rough = rand(0, 8)
    directions = []
    for i in range(sides):
        a = tau*i/sides + phase
        radial = rand(.86,1.11) * (1 + .09*sin(5*a+phase))
        dirs = [abs(d)**.73 * (1 if d > 0 else -1) for d in [cos(a),sin(a)]]
        directions.append(V((rx*dirs[0],ry*dirs[1],0))*radial)
    rows = []
    for j in range(layers+1):
        t = j/layers
        row = []
        for d in directions:
            q = d + Z*height*t
            broad = noise.noise(q*.91 + X*rough)
            chip = noise.noise(q*3.5 + Y*rough)
            seam = sin(22*t + d.x*.8 + rough)
            k = (1.07 - .27*t + .21*broad + .094*chip - .15*max(seam,0)**5)
            if frozen:
                k = (1-t**.74)*(.98+.22*broad)+.075 + .045*chip
            elif j == layers:
                k *= .70
            h = height*t + (.14*broad + .07*chip + .17*d.x) * min(1,height*.39)
            row.append(V(base) + d*k + V(tilt)*t + Z*h)
        rows.append(row)
    loft(rows, ice if frozen else slate)


for i in range(3):
    for j in range(5):
        x = (j-2)*.91
        h = rand(4.3,6.4)
        escarpment((x,rand(-.32,.32),-1.9), rand(.79,1.34), rand(1.04,1.56), h, (-.46,.35,0))
    for j in range(9):
        escarpment((rand(-2.5,2.5),rand(-1.61,-.96),-1.75), rand(.36,.87),.71,rand(1.8,4.48),(-.38,.22,0),10,8)
    finish("crag_%d"%i, smooth=True)

for j in range(19):
    a = rand(0,tau)
    r = rand(.24,1.49)
    escarpment((cos(a)*r,sin(a)*r*.63,-.33),rand(.17,.54),rand(.21,.51),
               (1.85-r)*rand(1.65,2.82),(.07*cos(a),.11*sin(a),0),10,9,True)
finish("icefall",smooth=True)

for i in range(34):
    r = rand(.08,.34)
    escarpment((rand(-1.65,1.65),rand(-.74,.74),-.15),r,r*.72,r*rand(.66,1.54)+.08,(.06,.03,0),6,3)
finish("scree")


def portal():
    for side in [-1,1]:
        x = side*2.02
        for h,w,d,mat in [(0,1.35,.24,stone),(.24,1.18,.19,trim),(.43,1.04,.32,stone),
                          (.75,1.1,.09,bronze),(.84,.86,2.6,stone),(3.44,1.05,.14,trim),
                          (3.58,1.16,.18,stone),(3.76,1.21,.08,bronze),(3.84,.98,.35,stone)]:
            box((x,0,h+d/2),(w,w,d),mat)
        for dx in [-.32,0,.32]:
            for dy in [-.466,.466]:
                tube((x+dx,dy,.84),(x+dx,dy,3.46),.122,trim,8)
                for z in [.9,1.04,3.17,3.32]:
                    tube((x+dx,dy,z),(x+dx,dy,z+.065),.153,bronze,8)
        for dx in [-.4,.4]:
            for dy in [-.4,.4]:
                tube((x+dx,dy,4.16),(x+dx,dy,5.37),.192,trim,4,.022)
        tube((x,0,4.16),(x,0,6.02),.635,stone,8,.062)
        for z in range(4):
            r = .65-z*.124
            tube((x,0,4.18+z*.37),(x,0,4.29+z*.37),r,trim,8,r-.047)
        tube((x,0,5.96),(x,0,6.39),.116,bronze,6,.01)
        # Two circular segments form a pointed opening. Independent wedge stones.
        def arch(t, radius, y):
            return V((side*(radius*cos(t)-.75),y,3.48+radius*sin(t)))
        limit = 1.293
        for inner,outer,depth,mat in [(2.28,2.78,.39,stone),(2.19,2.28,.42,trim),
                                      (2.84,3.00,.43,trim),(2.77,2.84,.46,bronze)]:
            for j in range(11):
                a,b = (j+.012)*limit/11,(j+.988)*limit/11
                loft([[arch(a,inner,y),arch(a,outer,y),arch(b,outer,y),arch(b,inner,y)]
                      for y in [-depth,depth]],mat)
        for j in range(7):
            a,b = j*limit/7,(j+1)*limit/7
            tube(arch(a,3.02,0),arch(b,3.02,0),.132,snow,8)
            at = arch(a,2.21,-.37)
            tube(at,at-Z*rand(.11,.49),.046,ice,6,.004)
    for dy in [-.5,.5]:
        for i in range(12):
            a,b = i*tau/12,(i+1)*tau/12
            tube((.33*cos(a),dy,5.86+.33*sin(a)),(.33*cos(b),dy,5.86+.33*sin(b)),.053,bronze,6)
        for i in range(6):
            a = i*tau/6
            tube((0,dy,5.86),(.31*cos(a),dy,5.86+.31*sin(a)),.042,trim,5)
    tube((0,0,5.92),(0,0,6.84),.21,dark,8,.017)
    finish("frost_gate",.012)


portal()

def fir(seed):
    # Drooping primary boughs break into tapered sprays, with snow only on
    # upward-facing portions. The gaps between whorls keep the trunk visible.
    tube((0,0,-.46),(0,0,7.56),.22,wood,10,.021)
    for i in range(15):
        h = 1.15+i*.416
        length = (7.65-h)**.76*.53
        for j in range(9):
            a = (j+rand(-.33,.33))*tau/9 + i*.83
            axis = V((cos(a),sin(a),0))
            side = Z.cross(axis)
            start = h*Z
            d = axis*length*rand(.68,1.12)
            drop = rand(.25,.59)*length
            def bough(t):
                return start + d*t - drop*Z*sin(t*1.82)
            tube(start,bough(.75),.039,wood,5,.014)
            load = rand(.27,1)
            for k in range(7):
                t = .12+k*.127
                base = bough(t)
                for s in [-1,1]:
                    reach = side*s*length*(1-t*.75)*rand(.16,.34)
                    tip = bough(t+.23) + reach - Z*length*rand(.04,.21)
                    mid = base.lerp(tip,.57) + Z*.033
                    w = d*.091
                    def puff(c, span, height):
                        return [c-span,c+Z*height,c+span,c-Z*height*.67]
                    loft([puff(base,w*.48,.04),puff(mid,w,.066),puff(tip,w*.022,.003)],
                         pine if k<5 else spray)
                    # Individual needle fans protrude from the sides of each spray.
                    for l in range(3):
                        q = base.lerp(tip,l*.18+.22)
                        edge = w*(1.35 if l%2 else -1.18)
                        end = q + edge + (tip-base)*.47 - Z*.059
                        face(ring([q,q+w*.48,end,q-w*.48]),pine)
                    if rng.random() < load:
                        loft([puff(base+Z*.054,w*.48,.03),puff(mid+Z*.06,w*.91,.071),
                              puff(tip.lerp(mid,.41)+Z*.045,w*.21,.021)], snow)
    finish("fir_%d"%seed,smooth=True)


for i in range(2):
    fir(i)


# Twelve metre deck along local X. The walking surface stays level for combat.
for i in range(38):
    x = -6+(i+.5)*12/38
    width = rand(3.34,3.54)
    y = rand(-.094,.094)
    box((x,y,-.07+rand(-.011,.011)),(.299,width,.16),rng.choice([wood,oak]),rand(-.012,.012))
    for side in [-1,1]:
        tube((x,side*1.34,0),(x,side*1.34,.032),.036,dark,6)
    for j in range(4):
        a = rand(-1.53,1)
        box((x+rand(-.137,.137),a,.016),(.009,rand(.11,.54),.006),wood)
for side in [-1,1]:
    y = 1.51*side
    tube((-6,y,-.19),(6,y,-.19),.094,hemp,8)
    for j in range(9):
        x = -6+j*1.5
        if j%4 == 0:
            tube((x,y,-.52),(x,y,1.68),.146,wood,8,.119)
            for i in range(5):
                tube((x,y,1.12+i*.059),(x,y,1.18+i*.059),.153,hemp,8)
        else:
            tube((x,y,-.22),(x,y,1.27-.38*sin(j*pi/4)**2),.037,hemp,6)
    for i in range(48):
        def rail(n):
            return V((-6+n*.25,y,1.27-.38*sin(n*pi/24)**2))
        tube(rail(i),rail(i+1),.051,hemp,7)
finish("rope_span",.004)


# A fluted waystone with inset luminous strokes and a caged beacon.
lumen = material("aether", (.05,.37,.87))
for z,w,h,key in [(0,.93,.16,stone),(.16,.79,.16,trim),(.32,.69,.16,stone),
                   (.48,.56,1.7,stone),(2.18,.65,.12,bronze),(2.3,.8,.12,trim)]:
    box((0,0,z+h/2),(w,w,h),key)
for x in [-.254,.254]:
    for y in [-.254,.254]:
        tube((x,y,.45),(x,y,2.2),.052,trim,6)
        tube((x,y,2.39),(x,y,2.94),.061,bronze,6,.018)
for sign in [-1,1]:
    for k in range(4):
        z = .68 + .38*k
        y = sign*.293
        tube((0,y,z-.12),(0,y,z+.15),.017,lumen,5)
        for i in [-1,1]:
            tube((0,y,z),(.13*i,y,z+.1*(-1)**k),.016,lumen,5)
    for z in [.54,2.1]:
        box((0,sign*.29,z),(.37,.025,.03),lumen)
tube((0,0,2.43),(0,0,2.71),.09,lumen,6,.216)
tube((0,0,2.71),(0,0,3.09),.216,lumen,6,.012)
finish("rime_beacon",.005)

# Icicles rooted in a broken ledge, plus mineral runoff along the wall.
for j in range(35):
    x = (j-17)*.102
    y = rand(-.29,.18)
    h = rand(.28,1.69)*(1+.22*sin(x*6))
    tube((x,y,0),(x+.032,y-.045,-h),rand(.061,.164),ice,7,.008)
for i in range(9):
    x = (i-4)*.37
    escarpment((x,.09,-.17),.46,.39,rand(.3,.52),(.04,0,0),8,4)
finish("frozen_fringe",smooth=True)

cloth = material("oxblood",(.42,.016,.013))
tube((0,0,-.16),(0,0,2.26),.052,wood,8,.031)
tube((0,0,2.23),(0,0,2.52),.071,bronze,6,.006)
for z in [.18,.83,1.41,2.14]:
    tube((0,0,z),(0,0,z+.065),.066,bronze,8)
for i in range(16):
    def section(j):
        t = j/16
        y = .11*sin(t*6)-.05*sin(t*11)
        z = 2.12 - .27*t
        return [V((.87*t,y+dy,z+dz)) for dy,dz in
                [(0,0),(.017,0),(.017,-.62*(1-t*.83)),(0,-.62*(1-t*.83))]]
    loft([section(i),section(i+1)],cloth)
finish("trail_pennant")

# Spaced gallery for editing. Every GLB was exported at the local origin.
for obj, place in zip(parts,[(-10,6),(-3,6),(4,6),(10,6),(10,1),(-1,-1),(-10,-2),(-6,-2),(6,-6),(4,-1),(8,-1),(11,-1)]):
    obj.location.xy = place
cam = bpy.data.cameras.new("Survey")
camera = bpy.data.objects.new("Survey",cam)
scene.collection.objects.link(camera)
camera.location = (5,-35,24)
camera.rotation_euler = (V((0,0,2))-camera.location).to_track_quat("-Z","Y").to_euler()
cam.type = "ORTHO"
cam.ortho_scale = 30
scene.camera = camera
scene.render.engine = "BLENDER_WORKBENCH"
scene.display.shading.color_type = "MATERIAL"
scene.display.shading.show_cavity = True
scene.display.shading.cavity_type = "BOTH"
scene.render.resolution_x = 1440
scene.render.resolution_y = 810
scene.render.resolution_percentage = 100
scene.render.filepath = str(src/"kit.png")
bpy.ops.wm.save_as_mainfile(filepath=str(src/"alps_v001.blend"))
bpy.ops.render.render(write_still=True)
