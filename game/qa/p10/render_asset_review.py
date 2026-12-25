"""Offline Blender Cycles renders of the actual runtime GLBs. Not Godot
screenshots and not concept art; the model geometry/materials are imported
from the shipped kit. No audio."""
import bpy, math, pathlib
from mathutils import Vector,Matrix
root=pathlib.Path.cwd();out=root/'qa/p10/art-review'
reviews=[
 ('01-industrial',['modular_industrial_pipes_01'],[('pipe_run',(-2.5,0),3.4),('pipe_bend',(0,0),2.0),('pipe_valve',(2.6,0),1.8)],(.075,.105,.13)),
 ('02-verdant',['root_cluster_01','boulder_01'],[('ancient_roots',(-1.4,0),1.9),('weathered_boulder',(3.3,.5),2.7)],(.075,.12,.08)),
 ('03-cairn',['modular_fort_01','boulder_01'],[('fort_tower',(-4.2,1.5),5.0),('fort_gate',(1.1,0),4.3),('fort_wall',(5.7,2.0),3.9),('weathered_boulder',(1.3,-3.6),1.8)],(.15,.095,.065))
]
for name,families,spec,bg in reviews:
 bpy.ops.wm.read_factory_settings(use_empty=True)
 for fam in families:bpy.ops.import_scene.gltf(filepath=str(root/'assets/models/p10'/(fam+'-kit.glb')))
 selection=[]
 for slug,loc,h in spec:
  obj=bpy.data.objects[slug+'_LOD0'];scale=h/obj.dimensions.z;obj.scale*=scale;obj.location=(loc[0],loc[1],.02);selection.append(obj)
 for obj in list(bpy.context.scene.objects):
  if obj not in selection:bpy.data.objects.remove(obj,do_unlink=True)
 bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,0))
 mat=bpy.data.materials.new('Backdrop');mat.diffuse_color=(*bg,1);bpy.context.object.data.materials.append(mat)
 scene=bpy.context.scene
 scene.render.engine='CYCLES';scene.cycles.device='CPU';scene.cycles.samples=48;scene.cycles.use_denoising=False
 scene.render.resolution_x=1000;scene.render.resolution_y=650;scene.render.resolution_percentage=100
 scene.world=bpy.data.worlds.new('Studio');scene.world.color=(.30,.30,.30)
 # soft key, fill and narrow rim; static asset study, not game lighting.
 def area(loc,energy,size,color,target):
  d=bpy.data.lights.new('Area','AREA');d.energy=energy;d.shape='DISK';d.size=size;d.color=color
  o=bpy.data.objects.new('Area',d);scene.collection.objects.link(o);o.location=loc;o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler()
 if name.startswith('03'):target=(.9,.4,2.2);cam=(10,-17,11);lens=46
 else:target=(.5,0,1.3);cam=(6.5,-11,6.0);lens=43
 area((2,-5,9),1700,7,(1,.89,.77),target);area((-7,-1,6),900,7,(.59,.76,1),target);area((2,7,7),1400,5,(.64,.93,1),target)
 bpy.ops.object.camera_add(location=cam);camera=bpy.context.object;camera.rotation_euler=(Vector(target)-camera.location).to_track_quat('-Z','Y').to_euler();camera.data.lens=lens;scene.camera=camera
 scene.view_settings.view_transform='AgX';scene.render.image_settings.file_format='PNG';scene.render.filepath=str(out/(name+'.png'))
 bpy.ops.render.render(write_still=True)
 print('REVIEW_RENDER',name,flush=True)
