"""Run in Blender after 25_chisel. Report dagger and katana blade intersections in NLA frames."""
import bpy,os
from pathlib import Path
from mathutils.bvhtree import BVHTree
from mathutils import Matrix
from math import radians
bpy.ops.wm.open_mainfile(filepath=str(Path(__file__).resolve().parents[1]/'blender/shadow_v040.blend'))
rig=bpy.data.objects['shadow_rig']
tracks=rig.animation_data.nla_tracks
for t in tracks:t.mute=True
dg=bpy.context.evaluated_depsgraph_get()
def tree(name):
    if name=='drawn':
        ob=bpy.data.objects['katana_drawn']
        mat=rig.pose.bones['socket_hand_R'].matrix @ Matrix.Rotation(radians(90),4,'Y') @ Matrix.Rotation(radians(-170),4,'X')
        me=ob.data
        return BVHTree.FromPolygons([mat@v.co for v in me.vertices], [p.vertices[:] for p in me.polygons if all(me.vertices[i].co.z>.24 for i in p.vertices)])
    ob=bpy.data.objects['shadow_'+name]
    obj=ob.evaluated_get(dg)
    me=obj.data
    mat=obj.matrix_world
    points=[mat@v.co for v in me.vertices]
    polys=[p.vertices[:] for p in me.polygons]
    if name.startswith('dagger'):
        s=1 if name.endswith('L') else -1
        # Cutting section only, clear of hand and guard.
        polys=[p for p in polys if all(ob.data.vertices[i].co.x*s>.745 for i in p)]
    return BVHTree.FromPolygons(points,polys)
report=[]
for t in tracks:
    if not t.name.startswith(('combo','attack','dash','run','combat','katana')): continue
    t.mute=False
    frames=range(int(t.strips[0].frame_start),int(t.strips[-1].frame_end)+1)
    hits={}
    for frame in frames:
        bpy.context.scene.frame_set(frame)
        targets={n:tree(n) for n in ['head','chest_armour','collar','body','mantle','coat']}
        if 'katana' in t.name or t.name in ('attack','dash'):
            sword=tree('drawn')
            for n,b in targets.items():
                if sword.overlap(b):hits.setdefault('sword'+n,[]).append(frame)
        if 'katana' in t.name:continue
        for side in 'LR':
            blade=tree('dagger_'+side)
            for n,b in targets.items():
                if blade.overlap(b):hits.setdefault(side+n,[]).append(frame)
    t.mute=True
    report.append((t.name,len(frames),hits))
    print('REPORT',report[-1])
Path(os.getenv('TEMP'),'contacts40.txt').write_text(repr(report))
