"""Actual bounded native scene geometry, offline Blender raster with approximate review lighting."""
import bpy, pathlib,math
from mathutils import Vector
root=pathlib.Path.cwd();out=root/'qa/p12b2/layout-review-corrected'
schemes={
 'quay':((.27,.34,.45),(.99,.82,.60),(.75,.86,1.),(2,4,2.1),(.2,-1.9,1.05)),
 'surge':((.25,.31,.39),(1.,.82,.60),(.7,.83,1.),(1.5,3.5,2.1),(-2.3,-1.0,1.1)),
 'rift':((.17,.18,.30),(.97,.74,.53),(.58,.67,1.),(1.2,4.0,2.2),(-2.65,1.,1.2))}
for name,(sky,sun,fill,cam,target) in schemes.items():
 if name!='rift':continue
 path=root/'qa/p12b2/layout-final-blender'/(name+'.glb')
 if not path.exists():continue
 bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=str(path))
 scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.device='CPU';scene.cycles.samples=16;scene.cycles.use_denoising=False
 scene.render.resolution_x=800;scene.render.resolution_y=510;scene.render.resolution_percentage=100
 scene.world=bpy.data.worlds.new('Review atmosphere');scene.world.use_nodes=True;scene.world.node_tree.nodes['Background'].inputs[0].default_value=(*sky,1);scene.world.node_tree.nodes['Background'].inputs[1].default_value=.8
 d=bpy.data.lights.new('Review sun','SUN');d.energy=2.2;d.color=sun;d.angle=.25;o=bpy.data.objects.new('Review sun',d);scene.collection.objects.link(o);o.rotation_euler=(.5,-.8,-.4)
 d=bpy.data.lights.new('Review fill','AREA');d.energy=450;d.size=11;d.color=fill;o=bpy.data.objects.new('Review fill',d);scene.collection.objects.link(o);o.location=Vector(cam)+Vector((0,0,5));o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler()
 scene.view_settings.view_transform='AgX'
 bpy.ops.object.camera_add(location=cam);camera=bpy.context.object;camera.rotation_euler=(Vector(target)-camera.location).to_track_quat('-Z','Y').to_euler();camera.data.lens=32;camera.data.clip_end=180;scene.camera=camera
 scene.render.filepath=str(out/(name+'-field.png'));scene.render.image_settings.file_format='PNG';bpy.ops.render.render(write_still=True);print('RENDERED_NATIVE_GEOMETRY_OFFLINE',name,flush=True)
