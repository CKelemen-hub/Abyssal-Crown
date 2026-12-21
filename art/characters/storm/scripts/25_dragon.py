"""Twin Dragon Ascension. Blender Z up. Head looks along local X."""
import bpy,bmesh
from pathlib import Path
from math import cos,sin,pi,tau
from mathutils import Vector as V
root=Path(__file__).resolve().parents[4]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
X,Y,Z=V((1,0,0)),V((0,1,0)),V((0,0,1))
deep=(.008,.038,.094)
jade=(.014,.29,.32)
sea=(.016,.58,.62)
mint=(.17,.92,.82)
ice=(.68,1,1)
indigo=(.084,.072,.34)
pts,polys,colors=[],[],[]
def tube(path,radii,paint,sides=8,ratio=1,axis=Z):
    start=len(pts)
    for i,p in enumerate(path):
        t=(path[min(len(path)-1,i+1)]-path[max(i-1,0)]).normalized()
        a=t.cross(axis)
        if a.length<.01:a=t.cross(Y)
        a.normalize()
        b=a.cross(t)
        r=radii[i]
        for j in range(sides):
            ang=tau*j/sides
            pts.append(p+r*(a*cos(ang)+b*ratio*sin(ang)))
            col=paint[i] if isinstance(paint,list) else paint
            strength=.52+.48*(.5+.5*sin(ang))**2
            colors.append(tuple(k*strength for k in col)+(1,))
            if i:
                k=start+i*sides+j
                l=start+i*sides+(j+1)%sides
                polys.append([k-sides,l-sides,l,k])
    polys.append(list(range(start,start+sides)))
    polys.append(list(range(len(pts)-1,len(pts)-sides-1,-1)))
def wisp(p,q,r,s,width,tint,axis=Z,ratio=.5):
    path=[]
    for i in range(9):
        t=i/8
        path.append(p*(1-t)**3+3*q*(1-t)**2*t+3*r*(1-t)*t*t+s*t**3)
    tube(path,[width*k for k in (.18,.72,1,.92,.69,.47,.26,.11,.008)],tint,6,ratio,axis)
def coil(t):
    angle=-pi/2-(1-t)*6.4
    rad=1.55+1.34*sin(2.04*t)
    return V((rad*cos(angle),rad*sin(angle),.45+3.1*t+.52*sin(4*t)))
def radius(t):return .035+.53*min(1,t*2.6)+.067*sin(t*11)
tube([coil(i/150) for i in range(151)],[radius(i/150) for i in range(151)],jade,24)
# Overlapping opalescent crescents, individually laid around the helix.
for i in range(34):
    t=.18+i*.024
    p=coil(t)
    f=(coil(t+.001)-p).normalized()
    a=f.cross(Z).normalized()
    up=a.cross(f)
    for j in range(11):
        h=(j-5)*.365+(i%2)*.18
        n=a*sin(h)+up*cos(h)
        v=a*cos(h)-up*sin(h)
        r=radius(t)
        c=p+n*(r+.012)
        tube([c+v*(u*r*.218)+f*((u*u-.5)*.168)-n*(u*u*.014) for u in [-1,-.6,0,.6,1]],
             [.004,.021,.036,.021,.004],sea if j%3 else mint,4)
for i in range(26):
    t=.12+i*.033
    p=coil(t)
    f=(coil(t+.001)-p).normalized()
    for j in [-1,0,1]:
        n=(Z+f.cross(Z)*j*.75).normalized()
        c=p+n*radius(t)*.67
        wisp(c,c+n*.57-f*.18,c+n*.24-f*.69,c+n*(.44+.18*sin(i*3))-f*(1.08+.36*cos(i)),
             .21 if not j else .145,[jade,sea,sea,mint,mint,mint,ice,mint,sea],f.cross(n),.65)
# Forked horns, face, underjaw and swept temple streamers.
origin=coil(1)
def H(x,y,z):return origin+X*x+Y*y+Z*z
tube([H(x,0,z) for x,z in [(-.31,0),(0,.04),(.39,.13),(.69,.16),(1.05,.24),(1.32,.32),(1.53,.31)]],
     [.42,.61,.58,.41,.32,.36,.21],[jade,jade,jade,deep,jade,jade,deep],16,.82)
tube([H(.21,0,-.17),H(.64,0,-.36),H(1.32,0,-.27),H(1.48,0,-.19)],[.32,.29,.2,.03],sea,12,.46)
for s in [-1,1]:
    def P(x,y,z):return H(x,s*y,z)
    for j in range(9):
        h=j*.62
        a=P(.38,.28+.16*cos(h),.34*sin(h))
        wisp(a,P(-.25,.85,.7*sin(h)),P(-.96,.49+.26*cos(h),.91*sin(h)),
             P(-1.63-.42*cos(h*2),.68+.41*cos(h),.82*sin(h)+.26),.25,
             [deep,jade,sea,mint,mint,ice,mint,mint,sea],Y,.56)
    tube([P(.22,.29,.32),P(-.25,.54,.61),P(-1.12,.83,.97),P(-1.82,1.08,1.45)],
        [.17,.125,.067,.004],[deep,indigo,indigo,ice])
    tube([P(-.55,.66,.77),P(-.77,.77,1.27),P(-.91,.87,1.54)],[.065,.036,.004],indigo)
    for j in range(2):
        y=.53+j*.064
        tube([P(.22,y,.31),P(.47,y,.26),P(.77,.40,.19)],[.01,.155-j*.062,.014],deep if not j else ice,10,.61)
    wisp(P(.87,.33,.23),P(.39,.62,.52),P(.13,.63,.4),P(-.48,.76,.56),.13,mint)
    wisp(P(1.36,.18,.36),P(.91,.39,.48),P(.81,.37,.22),P(.51,.44,.28),.078,sea)
    tube([P(1.19,.24,.49),P(1.32,.22,.52),P(1.42,.17,.51)],[.009,.066,.009],deep)
    wisp(P(.25,.16,.42),P(.51,.08,.63),P(1.1,.11,.37),P(1.45,.105,.54),.065,sea)
    for j in range(6):
        x=.66+.14*j
        tube([P(x,.28,-.016+j*.019),P(x-.062,.275,-.156+j*.018-.11*(j==4))],[.06,.003],ice,6)
    path=[P(1.27-2.91*t*t,.26+.99*sin(t*2.73),.18-.64*sin(t*pi)+.18*sin(7*t)) for t in [i/31 for i in range(32)]]
    tube(path,[.031*(1-i/33) for i in range(32)],mint,6)
    for j in range(4):
        wisp(P(.73,.2,-.36),P(.49,.25,-.61),P(.18,.28,-.44),P(-.16-j*.19,.19,-.74+j*.14),.076,mint)
    # Elbow, wrist and three hooked talons.
    wrist=P(-.59,1.02,-.93)
    tube([P(-1.2,.1,0),P(-1.42,.69,-.48),P(-1.33,.88,-.61),wrist],[.23,.185,.14,.1],jade,10)
    for j in [-1,0,1]:
        tube([wrist,P(-.4,1.05+j*.1,-.91),P(-.21,1.07+j*.17,-.94),P(-.15,1.08+j*.18,-1.095)],[.081,.063,.047,.004],[jade,sea,mint,ice])
me=bpy.data.meshes.new('Undertow')
me.from_pydata(pts,[],polys)
bm=bmesh.new()
bm.from_mesh(me)
bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
bm.to_mesh(me)
bm.free()
for f in me.polygons:f.use_smooth=True
attr=me.color_attributes.new(name='Tide',type='FLOAT_COLOR',domain='POINT')
for v,col in zip(attr.data,colors):v.color=col
me.color_attributes.active_color=attr
ob=bpy.data.objects.new('Ascension',me)
bpy.context.scene.collection.objects.link(ob)
bpy.context.view_layer.objects.active=ob
ob.select_set(True)
bpy.ops.wm.save_as_mainfile(filepath=str(root/'art/characters/storm/blender/dragon_v040.blend'))
bpy.ops.export_scene.gltf(filepath=str(root/'assets/models/vfx/dragon040.glb'),export_vertex_color='ACTIVE',export_animations=False)
print('EXPORTED',len(pts))
