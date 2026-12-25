"""Offline render of exported actual Godot realm scene geometry. Uses Blender
Cycles with review lighting; terrain ShaderMaterial was substituted in the
export-only copy by its actual base and normal images. Not gameplay pixels."""
import bpy,math,pathlib
from mathutils import Vector
root=pathlib.Path.cwd();out=root/'qa/p11b/layout-review-corrected';out.mkdir(exist_ok=True)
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
 base={'tide':'rock_ground_02','mirage':'cracked_red_ground','astral':'gravel_ground_01'}[name]
 texroot=root/'assets/textures'
 ground=texroot/'frontiers'/(base+'_Diffuse.jpg')
 path=texroot/'frontier_architecture'/'rusty_metal_sheet_Diffuse.jpg' if name=='tide' else texroot/'frontier_architecture'/'metal_plate_Diffuse.jpg' if name=='astral' else texroot/'p10/volcanic_herringbone_01/Diffuse.jpg'
 rock=texroot/'frontiers'/'rock_ground_02_Diffuse.jpg'
 def image(p):
  n=nodes.new('ShaderNodeTexImage');n.image=bpy.data.images.load(str(p),check_existing=True);links.new(uv.outputs['UV'],n.inputs['Vector']);return n
 g=image(ground);p=image(path);r=image(rock)
 mix=nodes.new('ShaderNodeMixRGB');links.new(split.outputs['Red'],mix.inputs[0]);links.new(g.outputs['Color'],mix.inputs[1]);links.new(p.outputs['Color'],mix.inputs[2])
 m2=nodes.new('ShaderNodeMixRGB');links.new(split.outputs['Green'],m2.inputs[0]);links.new(mix.outputs[0],m2.inputs[1]);links.new(r.outputs['Color'],m2.inputs[2]);tint=nodes.new('ShaderNodeMixRGB');tint.blend_type='MULTIPLY';tint.inputs[0].default_value=1.;tint.inputs[2].default_value={'tide':(.44,.76,.76,1),'mirage':(1.,.86,.56,1),'astral':(.88,.96,1.,1)}[name];links.new(m2.outputs[0],tint.inputs[1]);links.new(tint.outputs[0],bs.inputs['Base Color'])
 if name=='astral':
  snow=nodes.new('ShaderNodeMixRGB');links.new(split.outputs['Red'],snow.inputs[0]);snow.inputs[1].default_value=(.56,.71,.80,1);links.new(tint.outputs[0],snow.inputs[2]);links.new(snow.outputs[0],bs.inputs['Base Color'])
 normal=image(texroot/'frontiers'/(base+'_nor_gl.jpg'));normal.image.colorspace_settings.name='Non-Color';norm=nodes.new('ShaderNodeNormalMap');links.new(normal.outputs['Color'],norm.inputs['Color']);links.new(norm.outputs['Normal'],bs.inputs['Normal']);bs.inputs['Roughness'].default_value=.82
 target.data.materials.clear();target.data.materials.append(mat)
for name,(sky,sun,fill) in schemes.items():
 path=root/'qa/p11b/layout-blender'/(name+'.glb')
 if not path.exists():continue
 bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=str(path))
 reconstruct_terrain_material(name)
 scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.device='CPU';scene.cycles.samples=24;scene.cycles.use_denoising=False
 scene.render.resolution_x=850;scene.render.resolution_y=550;scene.render.resolution_percentage=100
 scene.world=bpy.data.worlds.new('Review atmosphere');scene.world.use_nodes=True;scene.world.node_tree.nodes['Background'].inputs[0].default_value=(*sky,1);scene.world.node_tree.nodes['Background'].inputs[1].default_value=.65
 sun_data=bpy.data.lights.new('Review sun','SUN');sun_data.energy=2.2;sun_data.color=sun;sun_data.angle=.16
 sun_obj=bpy.data.objects.new('Review sun',sun_data);scene.collection.objects.link(sun_obj);sun_obj.rotation_euler=(.65,-.8,-.4)
 area_data=bpy.data.lights.new('Review fill','AREA');area_data.energy=1500;area_data.size=25;area_data.color=fill
 area_obj=bpy.data.objects.new('Review fill',area_data);scene.collection.objects.link(area_obj);area_obj.location=(7,-28,20);area_obj.rotation_euler=(Vector((0,-26,0))-area_obj.location).to_track_quat('-Z','Y').to_euler()
 scene.view_settings.view_transform='AgX'
 for suffix,cam,target,lens in [('court',{'tide':(-19,-7,5.0),'mirage':(17,-12,6.5),'astral':(9,-25,8.5)}[name],{'tide':(-27,-16,1.2),'mirage':(25,-25,2.3),'astral':(18,-36,5.0)}[name],28)]:
  bpy.ops.object.camera_add(location=cam);camera=bpy.context.object;camera.rotation_euler=(Vector(target)-camera.location).to_track_quat('-Z','Y').to_euler();camera.data.lens=lens;camera.data.clip_end=250;scene.camera=camera
  scene.render.filepath=str(out/(name+'-'+suffix+'.png'));scene.render.image_settings.file_format='PNG';bpy.ops.render.render(write_still=True)
  print("RENDERED_ACTUAL_LAYOUT_OFFLINE",name,suffix,flush=True)
