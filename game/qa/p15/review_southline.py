"""Review exact scene exported from Godot; shader/lighting approximation, not native raster."""
import bpy,sys,os,pathlib
from mathutils import Vector
root=pathlib.Path(sys.argv[sys.argv.index("--")+1])
schemes={"salt_exchange":((.26,.43,.53),(.90,.92,1.0)), "iris_court":((.29,.42,.36),(1.0,.88,.73)), "glass_furnace":((.42,.20,.13),(1.0,.70,.48))}
for name,(sky,sun) in schemes.items():
 p=root/(name+".glb")
 if not p.exists(): print("MISSING",p,flush=True);continue
 bpy.ops.wm.read_factory_settings(use_empty=True)
 bpy.ops.import_scene.gltf(filepath=str(p))
 scene=bpy.context.scene;scene.render.engine="CYCLES";scene.cycles.device="CPU";scene.cycles.samples=12;scene.cycles.use_denoising=False
 scene.render.threads_mode="FIXED";scene.render.threads=3
 scene.render.resolution_x=800;scene.render.resolution_y=500;scene.render.resolution_percentage=100
 scene.world=bpy.data.worlds.new("Offline inspection sky");scene.world.use_nodes=True
 scene.world.node_tree.nodes["Background"].inputs[0].default_value=(*sky,1);scene.world.node_tree.nodes["Background"].inputs[1].default_value=.75
 light=bpy.data.lights.new("Inspection sun","SUN");light.energy=2.3;light.color=sun;light.angle=.12
 obj=bpy.data.objects.new("Inspection sun",light);scene.collection.objects.link(obj);obj.rotation_euler=(.58,-.6,-.5)
 bpy.ops.object.camera_add(location=(-9,14,6.4));camera=bpy.context.object
 camera.rotation_euler=(Vector((8,-5,2.4))-camera.location).to_track_quat("-Z","Y").to_euler();camera.data.lens=29;camera.data.clip_end=150;scene.camera=camera
 scene.view_settings.view_transform="AgX"
 scene.render.image_settings.file_format="PNG";scene.render.filepath=str(root/(name+"-offline.png"))
 bpy.ops.render.render(write_still=True)
 print("OFFLINE_GEOMETRY_REVIEW",name,flush=True)
