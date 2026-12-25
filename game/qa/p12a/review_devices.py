"""Render actual exported Godot device meshes in Blender, not native game pixels."""
import bpy,pathlib,math
from mathutils import Vector
root=pathlib.Path.cwd();out=root/'qa/p12a/device-review';out.mkdir(exist_ok=True)
colors={'survey_scope':(.47,.88,.8),'weather_mesh':(.49,.76,.91),'airbrake':(.86,.68,.30),'phase_battery':(.66,.46,1),'heat_sink':(.38,.88,.91),'mass_coil':(.97,.55,.28)}
for name,col in colors.items():
 bpy.ops.wm.read_factory_settings(use_empty=True)
 bpy.ops.import_scene.gltf(filepath=str(root/'qa/p12a/device-layout'/(name+'.glb')))
 s=bpy.context.scene;s.render.engine='CYCLES';s.cycles.device='CPU';s.cycles.samples=24;s.cycles.use_denoising=False
 s.render.resolution_x=480;s.render.resolution_y=360;s.render.resolution_percentage=100
 s.world=bpy.data.worlds.new('vault');s.world.use_nodes=True;s.world.node_tree.nodes['Background'].inputs[0].default_value=(.035,.055,.08,1);s.world.node_tree.nodes['Background'].inputs[1].default_value=.8
 def area(name,pos,power,c,size):
  data=bpy.data.lights.new(name,'AREA');data.energy=power;data.color=c;data.size=size
  o=bpy.data.objects.new(name,data);s.collection.objects.link(o);o.location=pos;o.rotation_euler=(-o.location).to_track_quat('-Z','Y').to_euler()
 area('Key',(2,-3,3),350,(.80,.94,1),3)
 area('Accent',(-2,-1,.9),220,col,2)
 area('Rim',(0,2,2.4),370,(.68,.80,1),2)
 # Native Godot coordinates map Y up to Blender Z up; stage camera sees front of design.
 bpy.ops.object.camera_add(location=(1.8,-3.1,1.55));cam=bpy.context.object;cam.rotation_euler=(-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=1.75;s.camera=cam
 s.view_settings.view_transform='AgX'
 s.render.image_settings.file_format='PNG';s.render.filepath=str(out/(name+'.png'))
 bpy.ops.render.render(write_still=True)
 print("OFFLINE_DEVICE_RENDER",name,flush=True)
