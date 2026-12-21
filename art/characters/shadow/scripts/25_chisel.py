"""Blender 5.3, run from root. Keep the 039 rig and weight groups."""
from pathlib import Path
import bpy, bmesh, numpy as np
from math import exp, sin
from mathutils import Vector
root=Path(__file__).resolve().parents[4]
source=root/'art/characters/shadow'
out=root/'assets/characters/shadow'
bpy.ops.wm.open_mainfile(filepath=str(source/'blender/shadow_v039.blend'))
bpy.context.preferences.filepaths.save_version=0
objects=bpy.data.objects
rig=objects['shadow_rig']
rig.data.pose_position='REST'
drawn=objects['katana_drawn']
drawn.location=(0,0,0)
bpy.context.view_layer.update()

# Local falloff strokes in bind coordinates. Pin eyelid line and mouth corners.
head=objects['shadow_head']
for v in head.data.vertices:
    x,y,z=v.co
    if y>-.027: continue
    a=abs(x)
    def stroke(cx,cz,w,h):
        return exp(-((a-cx)/w)**2-((z-cz)/h)**2)
    v.co.x*=1-.104*stroke(.046,1.628,.042,.036)+.054*stroke(.045,1.688,.025,.021)
    v.co.y+=.0028*stroke(.031,1.721,.021,.009)-.0042*stroke(.034,1.69,.023,.013)
    v.co.y-=.004*stroke(0,1.67,.008,.016)+.003*stroke(.022,1.744,.019,.007)
    v.co.y+=.0022*stroke(0,1.632,.018,.004)-.002*stroke(0,1.614,.02,.011)
    v.co.z-=.005*stroke(0,1.602,.021,.016)
for f in head.data.polygons: f.use_smooth=True
# Painted lip shadow, brow and nose planes, warm cheek glaze.
def paint(obj, colors):
    attr=obj.data.color_attributes.new(name='Glaze',type='FLOAT_COLOR',domain='POINT')
    attr.data.foreach_set('color',np.array(colors,dtype=np.float32).ravel())
    obj.data.color_attributes.active_color=attr
skin=[]
for v in head.data.vertices:
    x,y,z=v.co
    a=abs(x)
    blush=stroke(.04,1.687,.026,.017)+.55*stroke(0,1.667,.012,.008)
    lip=stroke(0,1.644,.02,.005)
    dark=.38*stroke(.034,1.731,.04,.013)+.28*stroke(0,1.661,.014,.004)
    skin.append((1-dark,.91-.24*blush-.42*lip-dark,.83-.2*blush-.26*lip-dark,1))
paint(head,skin)
# Isolate the face from the old atlas seam under the nose.
m=bpy.data.materials.new('Porcelain')
m.use_nodes=True
bs=m.node_tree.nodes.get('Principled BSDF')
bs.inputs['Base Color'].default_value=(.73,.50,.43,1)
bs.inputs['Roughness'].default_value=.78
head.data.materials[0]=m
for e in head.data.edges:e.use_edge_sharp=False
if head.data.has_custom_normals:
    bpy.context.view_layer.objects.active=head
    bpy.ops.mesh.customdata_custom_splitnormals_clear()
for v in head.data.vertices:
    x,y,z=v.co
    if y<-.064:
        v.co.y-=.0035*exp(-((z-1.675)/.018)**2-(x/.009)**2)

# Paint a shared steel sheet. Layer curved brush tracks, blue glazes and
# broken glints. UV projection follows each separate plate or blade face.
n=1024
y,x=np.mgrid[:n,:n]/n
rng=np.random.default_rng(71)
u=x+.19*y+.023*np.sin(11*y+4*x)
value=.76+.13*np.cos(13*u)+.08*np.sin(35*u+6*y)
value+=.51*np.exp(-((u-.31)/.043)**2)+.35*np.exp(-((u-.84)/.08)**2)
value+=.026*rng.normal(size=x.shape)
for i in range(370):
    cx,cy=rng.random(2)
    d=(y-cy)/rng.uniform(.009,.15)
    cross=(u-cx-.13*cy-.018*d)/rng.uniform(.0006,.003)
    value+=rng.uniform(-.18,.33)*np.maximum(0,1-d*d-cross*cross)
def sheet(name,base):
    im=bpy.data.images.new(name,width=n,height=n,alpha=False)
    rgba=np.ones((n,n,4),np.float32)
    for i,c in enumerate(base):
        rgba[:,:,i]=(np.maximum(.001,c*(value+.045*i*np.cos(9*y)))**(1/2.2)).clip(0,1)
    im.pixels.foreach_set(rgba.ravel())
    im.pack()
    return im
for key,base in [('Nightsteel',(.044,.029,.059)),('Amethyst steel',(.07,.042,.092)),
                 ('Moonlit bevel',(.19,.135,.245)),('Obsidian',(.024,.014,.034))]:
    m=bpy.data.materials[key]
    tree=m.node_tree
    bs=tree.nodes.get('Principled BSDF')
    tex=tree.nodes.new('ShaderNodeTexImage')
    tex.image=sheet(key.replace(' ','_')+'_steel',base)
    tex.location=(-500,300)
    tree.links.new(tex.outputs['Color'],bs.inputs['Base Color'])
    bs.inputs['Metallic'].default_value=.48
    bs.inputs['Roughness'].default_value=.38
for name in ('shadow_mantle','shadow_katana','shadow_dagger_L','shadow_dagger_R','katana_drawn'):
    ob=objects[name]
    me=ob.data
    bm=bmesh.new()
    bm.from_mesh(me)
    bm.normal_update()
    if name=='shadow_mantle':
        # Flute the hand-placed shield profiles. Keep tips and undercuts
        # sharp and roll each center into a convex, continuous highlight.
        for v in list(bm.verts):
            if len(v.link_faces)<4 or not all(len(f.verts)==3 for f in v.link_faces): continue
            ring=[e.other_vert(v) for e in v.link_edges]
            if max((v.co-q.co).length for q in ring)<.024:continue
            v.co+=v.normal*.004
            v.co.z+=.003
            for f in v.link_faces:
                f.smooth=True
                f.material_index=me.materials.find('Nightsteel')
            for e in v.link_edges:e.smooth=True
        edges=[e for e in bm.edges if e.is_manifold and e.calc_face_angle()>.71 and e.calc_length()>.024]
        bmesh.ops.bevel(bm,geom=edges,offset=.0016,segments=2,affect='EDGES',clamp_overlap=True)
    bm.normal_update()
    uv=bm.loops.layers.uv.verify()
    for f in bm.faces:
        axis=max(range(3),key=lambda k:abs(f.normal[k]))
        for l in f.loops:
            p=l.vert.co
            l[uv].uv=(.5+2.1*p[1 if axis==0 else 0],2.6*p[1 if axis==2 else 2])
    bm.to_mesh(me)
    bm.free()
    me.update()
# Forward fighting grip, rotate about the closed palm rather than the wrist.
from mathutils import Matrix
from math import radians
for sign,side in [(1,'L'),(-1,'R')]:
    pivot=Vector((sign*.644,-.021,1.011))
    rot=Matrix.Rotation(radians(-170*sign),3,'Y') @ Matrix.Rotation(radians(-20 if sign==1 else 8),3,'Z')
    for v in objects['shadow_dagger_'+side].data.vertices:
        v.co=pivot+rot@(v.co-pivot)
    print('REPORT',pivot+rot@Vector((-sign*.069,0,.032)),pivot+rot@Vector((-sign*.408,0,.288)))
rig.data.pose_position='POSE'
bpy.context.view_layer.update()

bpy.ops.object.select_all(action="DESELECT")
drawn.select_set(True)
bpy.context.view_layer.objects.active = drawn
bpy.ops.export_scene.gltf(filepath=str(out/"katana040.glb"),export_format="GLB",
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
bpy.ops.wm.save_as_mainfile(filepath=str(source/"blender/shadow_v040.blend"))
bpy.ops.export_scene.gltf(filepath=str(out/"shadow040.glb"),export_format="GLB",
    use_selection=True,export_texcoords=True,export_normals=True,export_materials="EXPORT",
    export_vertex_color="ACTIVE",export_skins=True,export_animations=True,export_yup=True,export_def_bones=False,
    export_animation_mode="NLA_TRACKS",export_apply=False)
print("EXPORTED:",len(rig.animation_data.nla_tracks),"clips")
