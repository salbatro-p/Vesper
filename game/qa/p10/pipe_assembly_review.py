import bpy,pathlib
from mathutils import Vector
root=pathlib.Path.cwd()
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(root/'assets/models/p10/modular_industrial_pipes_01-kit.glb'))
# Blender axis conversion: Godot x→x, Godot y→z, Godot z→-y.
objs=[];spec=[('pipe_valve',(.075,-.1275,0),.9471),('pipe_run',(0,0,.932),4.8866),('pipe_bend',(-.4902,0,5.805),3.2860)]
for name,loc,h in spec:
 o=bpy.data.objects[name+'_LOD0'];o.scale*=h/o.dimensions.z;o.location=loc;objs.append(o)
for o in list(bpy.context.scene.objects):
 if o not in objs:bpy.data.objects.remove(o,do_unlink=True)
bpy.ops.mesh.primitive_plane_add(size=160,location=(0,0,-.04));m=bpy.data.materials.new('floor');m.diffuse_color=(.045,.065,.078,1);bpy.context.object.data.materials.append(m)
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=48;scene.cycles.use_denoising=False
scene.render.resolution_x=700;scene.render.resolution_y=1000;scene.render.resolution_percentage=100
scene.world=bpy.data.worlds.new('Studio');scene.world.color=(.3,.3,.3)
def area(pos,energy,size,col):
 l=bpy.data.lights.new('key','AREA');l.energy=energy;l.size=size;l.color=col;o=bpy.data.objects.new('key',l);scene.collection.objects.link(o);o.location=pos;o.rotation_euler=(Vector((0,0,4))-o.location).to_track_quat('-Z','Y').to_euler()
area((4,-6,8),1400,5,(1,.85,.72));area((-4,-3,6),600,6,(.58,.8,1));area((1,3,9),1200,5,(.5,.9,1))
bpy.ops.object.camera_add(location=(5,-16,5.9));cam=bpy.context.object;cam.rotation_euler=(Vector((-.25,0,4.7))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.lens=50;scene.camera=cam;scene.view_settings.view_transform='AgX'
scene.render.filepath=str(root/'qa/p10/art-review/04-connected-riser.png');scene.render.image_settings.file_format='PNG';bpy.ops.render.render(write_still=True)
