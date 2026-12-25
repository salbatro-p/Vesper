import bpy,sys,pathlib
from mathutils import Vector
p=pathlib.Path(sys.argv[sys.argv.index('--')+1])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(p/'artifacts.glb'))
sc=bpy.context.scene
sc.render.engine="CYCLES";sc.cycles.device="CPU";sc.cycles.samples=24;sc.cycles.use_denoising=False
sc.render.resolution_x=1280;sc.render.resolution_y=960;sc.render.resolution_percentage=100
sc.world=bpy.data.worlds.new("Review");sc.world.use_nodes=True;sc.world.node_tree.nodes["Background"].inputs[0].default_value=(.08,.13,.19,1);sc.world.node_tree.nodes["Background"].inputs[1].default_value=.65
bpy.ops.mesh.primitive_plane_add(size=22,location=(5.25,-3.7,-.17));mat=bpy.data.materials.new("Neutral slate");mat.diffuse_color=(.025,.037,.052,1);bpy.context.object.data.materials.append(mat)
for name,pos,energy,color in [('Key',(1,-4,10),1700,(.75,.86,1)),('Fill',(12,2,7),900,(1,.61,.32)),('Rim',(5,-11,7),1200,(.45,.88,1))]:
 l=bpy.data.lights.new(name,'AREA');l.energy=energy;l.color=color;l.shape='DISK';l.size=6;obj=bpy.data.objects.new(name,l);sc.collection.objects.link(obj);obj.location=pos;obj.rotation_euler=(Vector((5.25,-3.7,1))-obj.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=(5.25,-12.8,19));cam=bpy.context.object;cam.rotation_euler=(Vector((5.25,-3.7,1))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=14.5;sc.camera=cam;sc.view_settings.view_transform='AgX'
sc.render.image_settings.file_format='PNG';sc.render.filepath=str(p/'artifacts-offline.png');bpy.ops.render.render(write_still=True)
