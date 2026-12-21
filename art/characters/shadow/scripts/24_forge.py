"""Run in Blender on shadow_v038.blend. Preserve the original rig and NLA."""
import bpy
import bmesh
from math import sin, cos, pi, tau
from mathutils import Vector as V
from pathlib import Path

root = Path(__file__).resolve().parents[4]
source = root / "art/characters/shadow"
out = root / "assets/characters/shadow"
rig = bpy.data.objects["shadow_rig"]
assert len(rig.animation_data.nla_tracks) == 14
rig.animation_data.action = None
for track in rig.animation_data.nla_tracks:
    track.mute = True
for bone in rig.pose.bones:
    bone.matrix_basis.identity()
bpy.context.view_layer.update()
bpy.context.preferences.filepaths.save_version = 0
X,Y,Z = V((1,0,0)),V((0,1,0)),V((0,0,1))


def steel(name, rgb, metallic=.31, rough=.49, energy=0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    m.diffuse_color = (*rgb,1)
    shader = m.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = m.diffuse_color
    shader.inputs["Roughness"].default_value = rough
    shader.inputs["Metallic"].default_value = metallic
    if energy:
        shader.inputs["Emission Color"].default_value = m.diffuse_color
        shader.inputs["Emission Strength"].default_value = energy
    return m


black = steel("Obsidian",(.022,.014,.038),.34,.42)
plate = steel("Nightsteel",(.038,.023,.053))
edge = steel("Moonlit bevel",(.14,.092,.183),.39,.46)
shade = steel("Amethyst steel",(.067,.039,.084),.32,.52)
leather = steel("Bindings",(.017,.011,.027),.06,.69)
inlay = steel("Amethyst seam",(.205,.027,.37),.32,.34,.43)
flare = steel("Heart",(.52,.075,1),.18,.24,2.4)
white = steel("Core",(.97,.69,1),.1,.18,3.8)
crimson = steel("Crimson vein",(.96,.012,.038),.2,.34,1.65)
violet = steel("Violet vein",(.46,.075,1),.21,.36,1.34)
vs, fs, ids, weights = [], [], [], []


def loop(points,bone):
    start = len(vs)
    vs.extend(points)
    weights.extend([bone]*len(points))
    return list(range(start,len(vs)))


def face(indices, mat):
    fs.append(indices)
    ids.append(mat)


def join(a,b,mat):
    for i in range(len(a)):
        face([a[i-1],a[i],b[i],b[i-1]],mat)


def finish(name, bound=True):
    me = bpy.data.meshes.new(name+"_forged")
    me.from_pydata(vs,[],fs)
    materials = list(dict.fromkeys(ids))
    for m in materials:
        me.materials.append(m)
    for f,m in zip(me.polygons,ids):
        f.material_index = materials.index(m)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    if name=="shadow_mantle":
        for f in bm.faces:
            f.smooth = True
        for e in bm.edges:
            if e.is_manifold and (e.calc_face_angle()>.83 or e.link_faces[0].material_index!=e.link_faces[1].material_index):
                e.smooth = False
    bm.to_mesh(me)
    bm.free()
    me.update()
    obj = bpy.data.objects.new(name,me)
    bpy.context.scene.collection.objects.link(obj)
    if bound:
        obj.parent = rig
        obj.modifiers.new("Skin","ARMATURE").object = rig
        for bone in set(weights):
            assert bone in rig.data.bones
            obj.vertex_groups.new(name=bone).add([i for i,w in enumerate(weights) if w==bone],1,"REPLACE")
    vs.clear()
    fs.clear()
    ids.clear()
    weights.clear()
    return obj


def rod(p,q,r,mat,bone,r2=None,n=7):
    d = (q-p).normalized()
    u = d.cross(Y if abs(d.y)<.95 else X).normalized()
    v = d.cross(u)
    dirs = [u*cos(tau*i/n)+v*sin(tau*i/n) for i in range(n)]
    a = loop([p+r*e for e in dirs],bone)
    b = loop([q+(r if r2 is None else r2)*e for e in dirs],bone)
    face(a[::-1],mat)
    join(a,b,mat)
    face(b,mat)


def facet(points,bone,depth=.014,mat=plate,trim=edge,normal=-Y):
    # Folded shield with a dark undercut and a narrow polished bevel.
    center = sum(points,V())/len(points)
    a = loop([p-normal*.008 for p in points],bone)
    b = loop(points,bone)
    c = loop([p.lerp(center,.098)+normal*.003 for p in points],bone)
    join(a,b,black)
    join(b,c,trim)
    peak = loop([center+normal*depth*.75],bone)[0]
    for i in range(len(c)):
        face([c[i-1],c[i],peak], mat if i%3 else shade)
    face(a[::-1],black)


def panel(points,bone,side=1,depth=.014,mat=plate,trim=edge,back=False):
    facet([V((side*x,-y if back else y,z)) for x,y,z in points],bone,depth,mat,trim,Y if back else -Y)


def line(points,bone,r,mat):
    for a,b in zip(points,points[1:]):
        rod(a,b,r,mat,bone,n=5)


def remove(name):
    bpy.data.objects.remove(bpy.data.objects["shadow_"+name],do_unlink=True)


# Keep the original body, cloth weights, gloves, face and hair. Reduce the
# inflated highlights on the old shell and tuck it inside the new plates.
for o in list(bpy.data.objects):
    if o.type!="MESH" or o.parent!=rig:
        continue
    if "M_shadow_armour" in o.data.materials:
        o.data.materials[0] = black
    if o.name=="shadow_head":
        skin = o.data.materials[0].node_tree.nodes.get("Principled BSDF")
        if skin:
            skin.inputs["Roughness"].default_value = .83
    if o.name=="shadow_collar":
        o.data.materials[0] = leather
        for v in o.data.vertices:
            v.co.z -= max(0,v.co.z-1.52)*.19
            v.co.x *= 1.09
    if o.name=="shadow_coat":
        for v in o.data.vertices:
            a = max(0,1.06-v.co.z)
            v.co.x *= 1+.44*a
            v.co.y += .075*a
            v.co.z += a*(.19+.095*cos(v.co.x*16)+.032*sin(v.co.x*74))
    if o.name.startswith("shadow_leg_armour"):
        for v in o.data.vertices:
            if v.co.z>.65:
                v.co.y *= .91
    if o.name=="shadow_hair":
        for v in o.data.vertices:
            v.co.x *= .88
            v.co.z = 1.76+(v.co.z-1.76)*.88
    if o.name.startswith("shadow_pauldron"):
        for v in o.data.vertices:
            v.co.y *= .86
            v.co.z = 1.49+(v.co.z-1.49)*.76

remove("chest_emblem")
for side,arm in [(1,"Left"),(-1,"Right")]:
    for back in [False,True]:
        panel([(.004,-.145,1.409),(.079,-.134,1.474),(.166,-.069,1.506),
               (.175,-.082,1.436),(.118,-.123,1.389),(.03,-.152,1.354)],
              "UpperChest",side,.023,shade,edge,back)
        panel([(.017,-.144,1.43),(.05,-.131,1.501),(.15,-.083,1.545),
               (.127,-.112,1.492),(.07,-.151,1.456)],"UpperChest",side,.012,plate,shade,back)
        for j in range(4):
            z = 1.375-j*.069
            w = .177-j*.014
            y = -.144+.008*j
            bone = ["Chest","Chest","Spine","Spine"][j]
            panel([(.003,y,z-.036),(.069,y+.006,z+.006),(w,y*.6,z+.04),
                   (.83*w,y*.75,z-.033),(.048,y,z-.064),(.004,y,z-.107)],bone,side,.021,plate,shade,back)
            if j<3:
                line([V((side*x,-k if back else k,h)) for x,k,h in
                      [(.008,y-.004,z-.039),(.059,y-.005,z-.009),(.12-j*.008,y+.017,z+.02)]],bone,.0023,inlay)
        panel([(.001,-.138,1.014),(.049,-.133,1.079),(.172,-.087,1.146),
               (.143,-.109,1.068),(.041,-.142,1.012),(.001,-.14,.956)],"Hips",side,.013,plate,edge,back)
        # Tiered pauldrons with upswept outer horns.
        for j in range(3):
            x,z = .146+j*.037,1.516-j*.053
            bone = arm+"Shoulder" if j==0 else arm+"UpperArm"
            panel([(x,-.076,z+.024),(x+.062,-.092,z+.065),(x+.128,-.07,z+.038),
                   (x+.173,-.041,z-.033),(x+.092,-.099,z-.016),(x+.031,-.091,z-.047)],
                  bone,side,.022,shade if j==0 else plate,edge,back)
        panel([(.231,-.081,1.553),(.282,-.048,1.589),(.317,-.013,1.666),
               (.306,-.044,1.564),(.27,-.088,1.507)],arm+"Shoulder",side,.015,shade,edge,back)
        panel([(.15,-.066,1.502),(.123,-.05,1.611),(.173,-.061,1.569),
               (.198,-.093,1.514)],arm+"Shoulder",side,.013,plate,edge,back)
    panel([(.143,-.087,1.068),(.184,-.064,1.013),(.266,-.044,.827),
           (.199,-.097,.899),(.131,-.118,1.02)],"Hips",side,.021)
    panel([(.048,-.077,.919),(.134,-.089,.967),(.184,-.066,.825),
           (.138,-.093,.692),(.109,-.099,.761),(.062,-.087,.697)],arm+"UpperLeg",side,.016,plate,shade)
    panel([(.044,-.085,.552),(.102,-.114,.643),(.174,-.076,.563),
           (.151,-.092,.493),(.097,-.126,.432)],arm+"LowerLeg",side,.025,shade)
    for j in range(2):
        z = .471-j*.139
        panel([(.047,-.066,z+.042),(.101,-.106,z-.019),(.184-j*.019,-.05,z+.083),
               (.153,-.079,z-.057),(.108,-.088,z-.187),(.061,-.071,z-.086)],arm+"LowerLeg",side,.018)
    for j in range(3):
        y = -.089-.051*j
        facet([V((side*x,b,h-.019*j)) for x,b,h in [(.055,y,.099),(.107,y+.032,.138),
              (.16,y,.099),(.153,y-.049,.088),(.108,y-.063,.092),(.061,y-.052,.08)]],
              arm+"Foot",.012,plate,shade,Z)
    for j in range(3):
        x,z = .281+j*.046,1.407-j*.046
        panel([(x-.046,-.04,z+.037),(x+.027,-.063,z+.026),(x+.065,-.059,z-.034),
               (x+.041,-.062,z-.082),(x-.019,-.05,z-.031)],arm+"UpperArm",side,.014,plate,shade)
    panel([(.394,-.043,1.272),(.469,-.061,1.251),(.555,-.054,1.163),
           (.602,-.041,1.067),(.502,-.056,1.125),(.436,-.066,1.204)],arm+"LowerArm",side,.02,shade)
    panel([(.466,-.04,1.213),(.485,-.023,1.346),(.521,-.046,1.255),
           (.589,-.032,1.113)],arm+"LowerArm",side,.016)
    line([V((side*x,y,z)) for x,y,z in [(.435,-.069,1.242),(.487,-.079,1.203),(.558,-.059,1.124)]],
         arm+"LowerArm",.003,inlay)

    # Reversed tapered greaves and fluted vambraces read in the chase camera.
    for j in range(3):
        h = .471-j*.105
        panel([(.044,-.048,h),(.105,-.086,h-.033),(.163,-.056,h),
               (.134,-.083,h-.09),(.101,-.084,h-.14),(.06,-.063,h-.076)],
              arm+"LowerLeg",side,.017,plate,shade,True)
    panel([(.391,-.045,1.275),(.47,-.058,1.268),(.595,-.049,1.071),
           (.475,-.062,1.151)],arm+"LowerArm",side,.019,plate,edge,True)
    for i in range(3):
        x = .45+i*.047
        z = 1.26-i*.051
        panel([(x-.061,-.05,z-.01),(x,-.073,z+.014),(x+.024,-.062,z+.068),
               (x+.022,-.063,z-.025),(x-.014,-.067,z-.04)],arm+"LowerArm",side,.01,plate,shade)
    for j in range(3):
        z = 1.55-j*.027
        line([V((side*x,y,z+dz)) for x,y,dz in [(.021,-.11,.0),(.099,-.066,.036),(.123,.009,.051),(.074,.12,.065)]],"UpperChest",.004,shade)
for j in range(3):
    z = 1.32-j*.095
    panel([(0,-.161,z+.053),(.032,-.154,z+.004),(0,-.153,z-.072),(-.032,-.154,z+.004)],
          "Chest" if j<2 else "Spine",1,.013,shade,inlay)
finish("shadow_mantle")

# Narrow mouth, upper eyelids and wisps soften the exposed face inside the collar.
lip = steel("Lip line",(.081,.023,.033),0,.87)
line([V((x,y,z)) for x,y,z in [(-.019,-.0794,1.645),(-.007,-.0813,1.646),
      (.006,-.0815,1.646),(.019,-.0794,1.645)]],"Head",.0016,lip)
for sign in [-1,1]:
    line([V((sign*x,y,z)) for x,y,z in [(.013,-.089,1.732),(.035,-.085,1.742),(.061,-.069,1.742)]],"Head",.0021,black)
    for i in range(6):
        x = .043+i*.006
        z = 1.875-i*.016
        a = V((sign*x,-.016+i*.019,z))
        b = V((sign*(x+.03),.038+i*.014,z+.023))
        tip = V((sign*(x+.068),.084+i*.016,z+.037-i*.009))
        rod(a,b,.031,leather,"Head",.022,7)
        rod(b,tip,.022,leather,"Head",.0003,7)
    # Layered nape locks hide the scalp when seen from behind.
    for i in range(6):
        a = V((sign*(.009+i*.012),.079-i*.004,1.824))
        b = V((sign*(.009+i*.013),.115-i*.008,1.732))
        end = V((sign*(.011+i*.014),.103-i*.007,1.643+.019*sin(i*3.4)))
        rod(a,b,.032,leather,"Head",.031)
        rod(b,end,.031,leather,"Head",.0005)
finish("shadow_accents")
for n,w,h,y,mat in [(8,.09,.113,-.179,shade),(8,.074,.09,-.188,flare),(4,.028,.063,-.199,white)]:
    for i in range(n*2):
        def ray(j):
            a = j*pi/n
            k = .23 if j%2 else (.6 if n==8 and j%4 else 1.)
            return V((sin(a)*w*k,y,1.404+cos(a)*h*k))
        face(loop([V((0,y-.01,1.404)),ray(i+1),ray(i)],"UpperChest"),mat)
finish("shadow_chest_emblem")

def blade(origin, axis, up, bone, short=False, resting=False):
    axis = axis.normalized()
    up = (up-axis*axis.dot(up)).normalized()
    normal = axis.cross(up)
    glow = violet if short else inlay if resting else crimson
    length = .416 if short else 1.005
    grip = .153 if short else .275
    def q(x,y=0,z=0):
        return origin+axis*x+up*y+normal*z
    rod(q(-grip),q(.025),.016 if short else .018,leather,bone,n=12)
    for i in range(10):
        x = -grip+(i+.5)*grip/10
        rod(q(x),q(x+.005),.018 if short else .02,shade,bone,n=10)
    for i in range(7):
        x=-grip+(i+.5)*grip/7
        for j in range(10):
            def braid(k):
                a = tau*k/10
                r = .0178 if short else .02
                return q(x+(k/10-.5)*grip/7,cos(a)*r,sin(a)*r)
            rod(braid(j),braid(j+1),.0019,shade,bone,n=4)
    rod(q(-grip+.012),q(-grip-.05),.032,plate,bone,.002,8)
    rod(q(-grip),q(-grip+.009),.032,edge,bone,n=8)
    # Cross section is a raised central fuller flanked by dark flats and honed edges.
    if short:
        profile = [(0,.035,-.031),(.12,.039,-.021),(.17,.055,-.019),(.19,.034,-.022),
                   (.29,.051,-.036),(.32,.027,-.049),(.33,.028,-.067),(.38,.021,-.05),
                   (.51,.022,-.047),(.55,.034,-.044),(.57,.026,-.042),(.7,.022,-.031),
                   (.82,.032,-.014),(.91,.05,.013),(.971,.071,.053),(1,.087,.086)]
    else:
        profile = [(0,.046,-.049),(.09,.046,-.043),(.13,.064,-.041),(.16,.043,-.039),
                   (.22,.032,-.037),(.32,.031,-.035),(.46,.032,-.031),(.59,.037,-.026),
                   (.74,.045,-.018),(.84,.052,-.007),(.868,.055,-.002),(.88,.046,.002),
                   (.89,.058,.008),(.932,.065,.021),(.971,.077,.05),(1,.091,.09)]
    for sign in [-1,1]:
        prev = None
        for t,high,low in profile:
            d = sign*(.012 if not short else .009)*min(1,(1-t)*8+.025)
            centers = [(0,0),(.071,.42),(.28,.68),(.45,1),(.514,1.1),(.57,.97),(.81,.59),(1,0)]
            row = loop([q(t*length,low+(high-low)*v,d*k) for v,k in centers],bone)
            if prev:
                for j,m in enumerate([glow,edge,black,glow,shade,black,edge]):
                    if j==3 and t>.82:
                        m=plate
                    face([prev[j],row[j],row[j+1],prev[j+1]][::sign],m)
            prev = row
        def relief(coords,offset,base,bevel):
            facet([q(x,y,offset*sign) for x,y in coords],bone,.009,base,bevel,normal*sign)
        for wing in [-1,1]:
            k = .74 if short else 1
            relief([(x*k,y*k*wing) for x,y in [(-.062,.007),(-.034,.043),(-.056,.099),
                    (-.009,.067),(.012,.041),(.069,.011),(.041,-.011)]],.013,plate,edge)
            relief([(.034,.007*wing),(.132,.053*wing),(.093,.018*wing),(.14,.007*wing),(.037,-.008*wing)],.014,black,shade)
        for r,z,m in [(.046,.021,edge),(.029,.032,glow)]:
            relief([(-r,0),(0,r*.78),(r,0),(0,-r*.78)],z,m,m)
        if not short:
            points = [q(.074+i*.017,.007*sin(i*.72)+.006*cos(i*2.7)+.013*(i/34)**2,sign*.014) for i in range(35)]
            line(points,bone,.0019,glow)


for sign,side,bone in [(1,"L","LeftHand"),(-1,"R","RightHand")]:
    remove("dagger_"+side)
    axis = V((-sign,0,.47)).normalized()
    blade(V((sign*.644,-.021,1.011))+axis*.076,axis,Z,bone,True)
    finish("shadow_dagger_"+side)
remove("katana")
remove("scabbard")
blade(V((-.158,.19,1.559)),V((.475,0,-.88)),X,"UpperChest",resting=True)
finish("shadow_katana")
blade(Z*.146,Z,-Y,None)
drawn = finish("katana_drawn",False)
bpy.ops.object.select_all(action="DESELECT")
drawn.select_set(True)
bpy.context.view_layer.objects.active = drawn
bpy.ops.export_scene.gltf(filepath=str(out/"katana039.glb"),export_format="GLB",
                          use_selection=True,export_yup=True,export_animations=False)
drawn.location.x = 1.17
drawn.location.z = .49
for track in rig.animation_data.nla_tracks:
    track.mute = False
bpy.context.scene.frame_set(1)
bpy.ops.object.select_all(action="DESELECT")
rig.select_set(True)
bpy.context.view_layer.objects.active = rig
for o in bpy.data.objects:
    if o.type=="MESH" and o.parent==rig and not any(c.name=="REF" for c in o.users_collection):
        o.select_set(True)
bpy.context.view_layer.update()
bpy.ops.wm.save_as_mainfile(filepath=str(source/"blender/shadow_v039.blend"))
bpy.ops.export_scene.gltf(filepath=str(out/"shadow039.glb"),export_format="GLB",
    use_selection=True,export_texcoords=True,export_normals=True,export_materials="EXPORT",
    export_skins=True,export_animations=True,export_yup=True,export_def_bones=False,
    export_animation_mode="NLA_TRACKS",export_apply=False)
print("EXPORTED:",len(rig.animation_data.nla_tracks),"clips")
