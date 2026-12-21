"""Bind copies of ST-R 006 and SP-R 018 to the animated gameplay skeletons."""
import bpy,sys
from pathlib import Path
from math import exp,sin,cos,pi
root=Path(__file__).resolve().parents[4]
src=root/'art/characters/storm'
out=root/'assets/characters/storm'

def bind(o,rig,hero):
    part=o.name.split('_',1)[1]
    o.parent=rig
    o.vertex_groups.clear()
    o.modifiers.clear()
    o.modifiers.new('Deform','ARMATURE').object=rig
    groups={}
    def chain(z,names,seams,width=.06):
        for j,h in enumerate(seams):
            if z>h+width:return [(names[j],1)]
            if z>h-width:
                a=.5+.5*(z-h)/width
                a=a*a*(3-2*a)
                return [(names[j],a),(names[j+1],1-a)]
        return [(names[-1],1)]
    for v in o.data.vertices:
        x,y,z=v.co
        side='Left' if x>0 else 'Right'
        a=abs(x)
        if part.startswith(('head','ear','hair','blindfold')):
            w=[('Head',1)]
        elif part=='ponytail':
            w=chain(z,['Ponytail_0'+str(j) for j in range(1,5)],[1.77,1.59,1.24],.08)
        elif part=='spectral':
            w=chain(z,['Tail_0'+str(j) for j in range(1,5)],[.7,.46,.24],.09)
        elif part.startswith(('glove','hand','gauntlet','armband','sleeve','haori_sleeve','dragon')) or (part=='body' and a>.155 and z>1.12):
            h=1.262 if hero else 1.176
            w=chain((z-a+h+(.421 if hero else .324))*.5,[side+k for k in ('UpperArm','LowerArm','Hand')],[h,1.071 if hero else .994],.045)
            if part.startswith('haori_sleeve'):w=[(side+'UpperArm',1)]
        elif part.startswith(('greave','boot','hakama_leg')):
            w=chain(z,['Hips',side+'UpperLeg',side+'LowerLeg',side+'Foot'],[.96,.51,.1],.05)
        elif part.startswith('panel_front'):
            w=chain(z,['Hips','TabardFront_01','TabardFront_02','TabardFront_03'],[.92,.71,.49])
        elif part.startswith(('fur','necklace','brooch')):
            w=[('UpperChest',1)]
        elif hero:
            w=chain(z,['UpperChest','Chest','Spine','Hips'],[1.4,1.24,1.09])
        else:
            w=chain(z,['Neck','Chest','Spine','Hips'],[1.47,1.28,1.12])
        for key,val in w:
            if key not in groups:
                assert key in rig.data.bones,key
                groups[key]=o.vertex_groups.new(name=key)
            groups[key].add([v.index],val,'REPLACE')

def run(hero):
    name='storm' if hero else 'spirit'
    folder=src/('rebuild' if hero else 'spirit_rebuild')
    base=folder/('storm_r006.blend' if hero else 'spirit_r018.blend')
    bpy.ops.wm.open_mainfile(filepath=str(src/'blender'/('storm_v015.blend' if hero else 'spirit_v011.blend')))
    bpy.context.preferences.filepaths.save_version=0
    rig=bpy.data.objects[name+'_rig']
    rig.data.pose_position='REST'
    for ob in list(bpy.data.objects):
        if ob==rig:continue
        if hero and ob.name=='storm_arm_shell':
            ob.name='storm_dragon'
            arm=ob
        else:bpy.data.objects.remove(ob,do_unlink=True)
    with bpy.data.libraries.load(str(base),link=False) as (a,b):
        b.objects=[s for s in a.objects if s.startswith(name+'_') and not 'rig' in s]
    parts=[]
    for o in b.objects:
        if o.type!='MESH':continue
        bpy.context.scene.collection.objects.link(o)
        parts.append(o)
    if hero:parts.append(arm)
    mats={}
    for ob in parts:
        k=ob.get('mat_set','metal') if hero else ob.data.materials[0].name.split('_')[-1] if ob.data.materials and ob.data.materials[0] else 'outfit'
        if hero:k={'top':'cloth_top','bottom':'cloth_bottom'}.get(k,k)
        if ob.name in ['storm_dragon','storm_hand_R']:k='current'
        if ob.name=='spirit_hair_ornament':k='hair'
        if k not in mats:
            m=bpy.data.materials.new(name+'040_'+k)
            mats[k]=m
            m.use_nodes=True
            nt=m.node_tree
            bs=nt.nodes.get('Principled BSDF')
            bs.inputs['Roughness'].default_value=.37 if k=='metal' else .64
            bs.inputs['Metallic'].default_value=.54 if k=='metal' else .06
            if k in ('spectral','current'):
                bs.inputs['Base Color'].default_value=(.02,.32,.42,1)
                bs.inputs['Emission Color'].default_value=(.02,.78,.9,1)
                bs.inputs['Emission Strength'].default_value=.22 if hero else .23
                if not hero:
                    bs.inputs['Alpha'].default_value=.31
                    m.surface_render_method='BLENDED'
            else:
                for channel,port in [('basecolor','Base Color'),('emissive','Emission Color')]:
                    file=folder/'textures'/(name+'_'+k+'_'+channel+('_4k' if hero else '')+'.png')
                    if not file.exists():
                        assert channel!='basecolor',file
                        continue
                    tex=nt.nodes.new('ShaderNodeTexImage')
                    tex.image=bpy.data.images.load(str(file))
                    tex.location=(-460,250 if channel=='basecolor' else -100)
                    nt.links.new(tex.outputs['Color'],bs.inputs[port])
                    if channel=='emissive':bs.inputs['Emission Strength'].default_value=.7
        ob.data.materials.clear()
        ob.data.materials.append(mats[k])
        # Soft painted shadows and tapered spectral hem.
        attr=ob.data.color_attributes.new(name='Wash',type='FLOAT_COLOR',domain='POINT')
        ob.data.color_attributes.active_color=attr
        for v in ob.data.vertices:
            x,y,z=v.co
            c=(1,1,1)
            if k=='skin':
                c=(.84,.61,.52)
                if ob.name.endswith('_head') and y<-.03:
                    a=abs(x)
                    def dab(cx,cz,w,h):
                        return exp(-((a-cx)/w)**2-((z-cz)/h)**2)
                    lips=dab(0,1.627 if hero else 1.553,.023 if hero else .015,.006)
                    eyes=0 if hero else dab(.031,1.625+.14*a,.023,.008)
                    blush=dab(.04,1.66 if hero else 1.6,.025,.018)
                    nose=dab(.007,1.659 if hero else 1.585,.01,.003)
                    c=(.85-.58*lips-.68*eyes-.39*nose,.63-.60*lips-.45*eyes-.16*blush-.33*nose,.54-.45*lips-.31*eyes-.12*blush-.25*nose)
                    if hero and z<1.67:v.co.x*=1-.14*dab(.05,1.6,.05,.05)
            elif k=='hair':
                c=(.61,.65,.76) if hero else (.42,.72,.78)
                if ob.name=='spirit_ponytail':
                    v.co.x+=.18*sin((1.77-z)*4.5)
                    v.co.y+=.1*max(0,1.7-z)
                if ob.name=='storm_hair' and z>1.835:
                    v.co.x-=.084*((z-1.835)/.12)**1.5
                    v.co.y+=.036*(z-1.835)/.12
            elif k=='spectral':
                t=max(0,min(1,(.84-z)/.65))
                v.co.x=x*(1-.73*t)+.19*sin(t*5)*t
                v.co.y+=t*t*.16
                v.co.z-=t*(.05+.13*cos(x*34+y*13))
                c=(.5,.87,1)
            elif k=='current':c=(.22,.46,.62)
            elif k=='cloth_top':c=(.54,.63,.79)
            attr.data[v.index].color=(*[max(.015,a) for a in c],1)
        bind(ob,rig,hero)
    rig.data.pose_position='POSE'
    bpy.context.scene.frame_set(1)
    bpy.ops.object.select_all(action='DESELECT')
    bpy.context.view_layer.objects.active=rig
    for o in [rig]+parts:o.select_set(True)
    bpy.context.view_layer.update()
    bpy.ops.wm.save_as_mainfile(filepath=str(src/'blender'/(name+'_v040.blend')))
    bpy.ops.export_scene.gltf(filepath=str(out/(name+'040.glb')),export_format='GLB',use_selection=True,
        export_vertex_color='ACTIVE',export_yup=True,export_def_bones=False,export_animations=True,export_animation_mode='NLA_TRACKS',export_materials='EXPORT')
    print('EXPORTED',name,len(parts),len(rig.animation_data.nla_tracks))
for name in sys.argv[sys.argv.index('--')+1:]:run(name=='storm')
