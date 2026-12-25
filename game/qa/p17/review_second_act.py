"""Matched offline Blender overview from actual native geometry, not gameplay raster."""
import bpy,sys,pathlib
from mathutils import Vector
root=pathlib.Path(sys.argv[sys.argv.index("--")+1])
styles={
 "stormworks":((.18,.30,.43),(.75,.88,1.0),(-20,0,9),(-3,-39,3)),
 "silva":((.18,.38,.29),(.83,1,.68),(-23,-7,11),(-4,-42,4)),
 "embervault":((.5,.20,.12),(1,.73,.37),(-23,-3,10),(-4,-45,4))
}
for name,(sky,sun,cam,target) in styles.items():
 path=root/(name+".glb")
 if not path.exists():continue
 bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=str(path))
 scene=bpy.context.scene;scene.render.engine="CYCLES";scene.cycles.device="CPU";scene.cycles.samples=14;scene.cycles.use_denoising=False
 scene.render.threads_mode="FIXED";scene.render.threads=3
 scene.render.resolution_x=960;scene.render.resolution_y=540;scene.render.resolution_percentage=100
 scene.world=bpy.data.worlds.new("Offline inspection sky");scene.world.use_nodes=True;scene.world.node_tree.nodes["Background"].inputs[0].default_value=(*sky,1);scene.world.node_tree.nodes["Background"].inputs[1].default_value=.8
 light=bpy.data.lights.new("Review key","SUN");light.energy=2.4;light.color=sun;light.angle=.10
 obj=bpy.data.objects.new("Review key",light);scene.collection.objects.link(obj);obj.rotation_euler=(.58,-.65,-.38)
 bpy.ops.object.camera_add(location=cam);camera=bpy.context.object;camera.rotation_euler=(Vector(target)-camera.location).to_track_quat("-Z","Y").to_euler();camera.data.lens=28;camera.data.clip_end=240;scene.camera=camera
 scene.view_settings.view_transform="AgX"
 scene.render.image_settings.file_format="PNG";scene.render.filepath=str(root/(name+"-offline.png"))
 bpy.ops.render.render(write_still=True);print("OFFLINE_GEOMETRY_REVIEW",name,flush=True)
