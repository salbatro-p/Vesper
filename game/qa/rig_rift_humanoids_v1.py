"""Candidate rigs for CC0 static meshes. Explicit landmarks; native GLB skin+animation.
Validate actual deformation visually before declaring final character art.
"""
import bpy,sys,pathlib,math,json,hashlib
from mathutils import Vector
src=pathlib.Path(sys.argv[-2]);out=pathlib.Path(sys.argv[-1]);out.mkdir(exist_ok=True)
# Landmark values normalized to each source height; inspected front and side projections.
# x body center, pelvis z, shoulder z, shoulder x, elbow z/x, wrist z/x, knee z, head lower z, hip width
specs={
'black-humanoid-robot':(0,.46,.79,.17,.61,.25,.42,.29,.23,.81,.105),
'factory-worker-character':(0,.45,.765,.15,.62,.205,.49,.23,.235,.81,.090),
'female-elf-warrior':(.055,.47,.785,.15,.65,.215,.51,.25,.235,.84,.083),
'fantasy-dwarf-king':(-.025,.40,.71,.195,.55,.275,.42,.30,.19,.76,.118),
'fantasy-giant-with-club':(.045,.41,.73,.19,.57,.265,.43,.30,.22,.80,.105),
'minotaur-creature':(0,.43,.735,.205,.56,.285,.40,.31,.22,.77,.11),
'forest-troll':(.005,.47,.75,.205,.53,.30,.33,.325,.23,.80,.12),
}
results=[]
for name,(cx,pz,sz,sx,ez,ex,wz,wx,kz,hz,hx) in specs.items():
 bpy.ops.wm.read_factory_settings(use_empty=True)
 f=src/(name+'.glb');bpy.ops.import_scene.gltf(filepath=str(f))
 objs=[o for o in bpy.context.scene.objects if o.type=='MESH']
 if not objs:raise RuntimeError(name+' no mesh')
 bpy.ops.object.select_all(action='DESELECT')
 for o in objs:o.select_set(True)
 bpy.context.view_layer.objects.active=objs[0]
 bpy.ops.object.join();mesh=bpy.context.object;mesh.name=name+'_skin'
 bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 lo=Vector(tuple(min(v.co[i] for v in mesh.data.vertices) for i in range(3)))
 hi=Vector(tuple(max(v.co[i] for v in mesh.data.vertices) for i in range(3)))
 h=hi.z-lo.z;center=(lo+hi)*.5
 for v in mesh.data.vertices:
  v.co=Vector(((v.co.x-center.x)/h,(v.co.y-center.y)/h,(v.co.z-lo.z)/h))
 # Rest skeleton positions. Blender Z up; inspected asset faces -Y.
 armdata=bpy.data.armatures.new(name+'_rig');arm=bpy.data.objects.new(name+'_rig',armdata);bpy.context.collection.objects.link(arm)
 bpy.context.view_layer.objects.active=arm;arm.select_set(True);mesh.select_set(False);bpy.ops.object.mode_set(mode='EDIT')
 bones={}
 def bone(n,head,tail,parent=None):
  b=armdata.edit_bones.new(n);b.head=head;b.tail=tail
  if parent:b.parent=armdata.edit_bones[parent]
  bones[n]=(Vector(head),Vector(tail))
 bone('Root',(cx,0,0),(cx,0,.12))
 bone('Pelvis',(cx,.025,pz-.075),(cx,.015,pz+.065),'Root')
 bone('Spine',(cx,.015,pz+.065),(cx,0,sz-.11),'Pelvis')
 bone('Chest',(cx,0,sz-.11),(cx,-.015,hz-.045),'Spine')
 bone('Head',(cx,-.015,hz-.045),(cx,-.04,min(.98,hz+.13)),'Chest')
 for side,sign in [('L',-1),('R',1)]:
  s=sign
  bone('UpperArm_'+side,(cx+s*sx,-.005,sz),(cx+s*ex,-.015,ez),'Chest')
  bone('Forearm_'+side,(cx+s*ex,-.015,ez),(cx+s*wx,-.045,wz),'UpperArm_'+side)
  bone('Hand_'+side,(cx+s*wx,-.045,wz),(cx+s*(wx+.012),-.058,wz-.07),'Forearm_'+side)
  bone('Thigh_'+side,(cx+s*hx,.015,pz),(cx+s*hx,-.025,kz),'Pelvis')
  bone('Shin_'+side,(cx+s*hx,-.025,kz),(cx+s*hx,.005,.055),'Thigh_'+side)
  bone('Foot_'+side,(cx+s*hx,.005,.055),(cx+s*hx,-.10,.035),'Shin_'+side)
 bpy.ops.object.mode_set(mode='OBJECT')
 groups={n:mesh.vertex_groups.new(name=n) for n in bones if n!='Root'}
 def distance(v,a,b):
  d=b-a;t=max(0,min(1,(v-a).dot(d)/max(d.length_squared,1e-8)));return (v-(a+d*t)).length
 for v in mesh.data.vertices:
  x,y,z=v.co;u=x-cx;side='L' if u<0 else 'R';ax=abs(u)
  # Cohesive head/cape/hand weighting and separate leg sides; soft transitions at shoulder and hip.
  if z>hz-.025 and (ax<.23 or name=='minotaur-creature'):
   candidates=['Head','Chest']
  elif z<pz-.105 and ax<.205:
   candidates=['Thigh_'+side,'Shin_'+side,'Foot_'+side,'Pelvis']
  elif ax>sx*.95 and z>max(.18,wz-.16) and z<hz+.04:
   candidates=['UpperArm_'+side,'Forearm_'+side,'Hand_'+side,'Chest']
  elif ax>.235 and z<max(.53,wz+.08) and name in ('female-elf-warrior','fantasy-dwarf-king','fantasy-giant-with-club','minotaur-creature','forest-troll'):
   candidates=['Hand_'+side,'Forearm_'+side]
  else:
   candidates=['Pelvis','Spine','Chest','Head','UpperArm_'+side,'Thigh_'+side]
  ds=sorted((distance(v.co,*bones[n]),n) for n in candidates)[:3]
  weights=[math.exp(-((d-ds[0][0])/.055)**2)/(d+.022)**1.4 for d,n in ds];s=sum(weights)
  for (_,n),w in zip(ds,weights):
   if w/s>.001:groups[n].add([v.index],w/s,'REPLACE')
 mod=mesh.modifiers.new('Rift_Skin','ARMATURE');mod.object=arm;mesh.parent=arm
 arm.animation_data_create()
 for b in arm.pose.bones:b.rotation_mode='XYZ'
 action_names=[]
 def action(title,duration,fn):
  a=bpy.data.actions.new(title);a.use_fake_user=True;arm.animation_data.action=a
  for frame in range(1,duration+2,3):
   t=(frame-1)/duration
   for b in arm.pose.bones:
    b.rotation_euler=(0,0,0);b.location=(0,0,0)
   fn(t)
   for b in arm.pose.bones:
    b.keyframe_insert('rotation_euler',frame=frame);b.keyframe_insert('location',frame=frame)
  action_names.append(title)
 def rot(n,x=0,y=0,z=0):arm.pose.bones[n].rotation_euler=(x,y,z)
 def idle(t):
  rot('Chest',.025*math.sin(t*math.tau),.025*math.cos(t*math.tau),0);rot('Head',0,.045*math.sin(t*math.tau),0)
 def run(t):
  s=math.sin(t*math.tau)
  for side,k in [('L',1),('R',-1)]:
   rot('Thigh_'+side,.49*s*k);rot('Shin_'+side,-.31*max(0,s*k));rot('Foot_'+side,.16*s*k)
   rot('UpperArm_'+side,-.36*s*k);rot('Forearm_'+side,-.13)
  rot('Chest',.12,0,.055*s)
 def attack(t):
  q=math.sin(math.pi*t)
  rot('Chest',.20*q,0,.07*q);rot('UpperArm_R',-.82*q,.36*q,-.22*q);rot('Forearm_R',-.48*q);rot('UpperArm_L',.32*q)
  rot('Thigh_L',.15*q);rot('Thigh_R',-.15*q)
 def hit(t):rot('Chest',-.18*math.sin(math.pi*t));rot('Head',-.13*math.sin(math.pi*t))
 def death(t):rot('Root',math.pi*.47*min(1,t*1.1));rot('Chest',.20)
 action('Idle',48,idle);action('Running_A',30,run);action('1H_Melee_Attack_Chop',36,attack);action('1H_Ranged_Shoot',36,attack);action('2H_Melee_Attack_Chop',45,attack);action('Hit_A',21,hit);action('Death_A',42,death)
 arm.animation_data.action=None
 for b in arm.pose.bones:b.rotation_euler=(0,0,0);b.location=(0,0,0)
 bpy.context.scene.frame_set(1)
 bpy.ops.object.select_all(action='DESELECT');mesh.select_set(True);arm.select_set(True);bpy.context.view_layer.objects.active=arm
 dst=out/('rift-detail-'+name+'.glb')
 bpy.ops.export_scene.gltf(filepath=str(dst),export_format='GLB',use_selection=True,export_animations=True,export_animation_mode='ACTIONS',export_apply=False)
 data=dst.read_bytes()
 results.append(dict(name=name,source_sha256=hashlib.sha256(f.read_bytes()).hexdigest(),runtime_sha256=hashlib.sha256(data).hexdigest(),vertices=len(mesh.data.vertices),bones=len(bones),clips=action_names,weighting='candidate explicit local joints, gaussian blended skin; visual acceptance separate'))
 print(results[-1],flush=True)
(out.parent/'licenses'/'rift'/'detailed-rig-candidates.json').write_text(json.dumps(results,indent=2))
