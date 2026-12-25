"""Offline render of exported actual Godot realm scene geometry. Uses Blender
Cycles with review lighting; terrain ShaderMaterial was substituted in the
export-only copy by its actual base and normal images. Not gameplay pixels."""
import bpy,math,pathlib
from mathutils import Vector
root=pathlib.Path.cwd();out=root/'qa/p12b/layout-review-astral-repair';out.mkdir(exist_ok=True)
schemes={
 'tide':((.045,.17,.20),(.66,.91,.92),(.27,.75,.79)),
 'mirage':((.34,.19,.09),(1.,.85,.55),(.93,.64,.32)),
 'astral':((.09,.12,.25),(.75,.86,1.),(.47,.64,.9))
}
def reconstruct_terrain_material(name):
 # Godot shader uses vertex color R/G as layer weights, not RGB tint. GLTF
 # standard material exported with vertex colors incorrectly multiplied them as
 # RGB, so this offline review reconstructs the documented blend. Native
 # game shader remains unchanged and still needs GPU visual verification.
 target=bpy.data.objects.get('TerrainRender')
 if not target:return
 mat=bpy.data.materials.new('Review terrain layer approximation');mat.use_nodes=True
 nodes=mat.node_tree.nodes;links=mat.node_tree.links;nodes.clear()
 output=nodes.new('ShaderNodeOutputMaterial');bs=nodes.new('ShaderNodeBsdfPrincipled');links.new(bs.outputs['BSDF'],output.inputs['Surface'])
 uv=nodes.new('ShaderNodeTexCoord');vc=nodes.new('ShaderNodeVertexColor');vc.layer_name='Color';split=nodes.new('ShaderNodeSeparateColor');links.new(vc.outputs['Color'],split.inputs['Color'])
 recipe={'tide':['damp_beach_sand','cobblestone_floor_04','seaworn_sandstone_brick'],'mirage':['sand_01','red_sandstone_pavement','large_sandstone_blocks'],'astral':['snow_01','snow_03','marble_cliff_01']}[name]
 texroot=root/'assets/textures/p12b'
 ground=texroot/recipe[0]/'Diffuse.jpg'
 path=texroot/recipe[1]/'Diffuse.jpg'
 rock=texroot/recipe[2]/'Diffuse.jpg'
 def image(p):
  n=nodes.new('ShaderNodeTexImage');n.image=bpy.data.images.load(str(p),check_existing=True);links.new(uv.outputs['UV'],n.inputs['Vector']);return n
 g=image(ground);p=image(path);r=image(rock)
 mix=nodes.new('ShaderNodeMixRGB');links.new(split.outputs['Red'],mix.inputs[0]);links.new(g.outputs['Color'],mix.inputs[1]);links.new(p.outputs['Color'],mix.inputs[2])
 m2=nodes.new('ShaderNodeMixRGB');links.new(split.outputs['Green'],m2.inputs[0]);links.new(mix.outputs[0],m2.inputs[1]);links.new(r.outputs['Color'],m2.inputs[2])
 links.new(m2.outputs[0],bs.inputs['Base Color'])
 normal=image(texroot/recipe[0]/'nor_gl.jpg');normal.image.colorspace_settings.name='Non-Color';norm=nodes.new('ShaderNodeNormalMap');links.new(normal.outputs['Color'],norm.inputs['Color']);links.new(norm.outputs['Normal'],bs.inputs['Normal'])
 rough=image(texroot/recipe[0]/'Rough.jpg');rough.image.colorspace_settings.name='Non-Color';links.new(rough.outputs['Color'],bs.inputs['Roughness'])
 target.data.materials.clear();target.data.materials.append(mat)
for name,(sky,sun,fill) in schemes.items():
 if name!="astral":continue
 path=root/'qa/p12b/layout-astral-repair-blender'/(name+'.glb')
 if not path.exists():continue
 bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=str(path))
 reconstruct_terrain_material(name)
 scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.device='CPU';scene.cycles.samples=12;scene.cycles.use_denoising=False
 scene.render.resolution_x=800;scene.render.resolution_y=510;scene.render.resolution_percentage=100
 scene.world=bpy.data.worlds.new('Review atmosphere');scene.world.use_nodes=True;scene.world.node_tree.nodes['Background'].inputs[0].default_value=(*sky,1);scene.world.node_tree.nodes['Background'].inputs[1].default_value=.65
 sun_data=bpy.data.lights.new('Review sun','SUN');sun_data.energy=2.2;sun_data.color=sun;sun_data.angle=.16
 sun_obj=bpy.data.objects.new('Review sun',sun_data);scene.collection.objects.link(sun_obj);sun_obj.rotation_euler=(.65,-.8,-.4)
 area_data=bpy.data.lights.new('Review fill','AREA');area_data.energy=1500;area_data.size=25;area_data.color=fill
 area_obj=bpy.data.objects.new('Review fill',area_data);scene.collection.objects.link(area_obj);area_obj.location=(7,-28,20);area_obj.rotation_euler=(Vector((0,-26,0))-area_obj.location).to_track_quat('-Z','Y').to_euler()
 scene.view_settings.view_transform='AgX'
 for suffix,cam,target,lens in [('entry',(2,-3.5,2.4),(0,-25,2.0),28),('court',{'tide':(-19,-7,5.0),'mirage':(17,-12,6.5),'astral':(9,-25,8.5)}[name],{'tide':(-27,-16,1.2),'mirage':(25,-25,2.3),'astral':(18,-36,5.0)}[name],28)]:
  bpy.ops.object.camera_add(location=cam);camera=bpy.context.object;camera.rotation_euler=(Vector(target)-camera.location).to_track_quat('-Z','Y').to_euler();camera.data.lens=lens;camera.data.clip_end=250;scene.camera=camera
  scene.render.filepath=str(out/(name+'-'+suffix+'.png'));scene.render.image_settings.file_format='PNG';bpy.ops.render.render(write_still=True)
  print("RENDERED_ACTUAL_LAYOUT_OFFLINE",name,suffix,flush=True)
