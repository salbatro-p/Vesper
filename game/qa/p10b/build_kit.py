"""Blender headless CC0 facade composites, foliage and power box.
Preserve source UVs and materials. Exact original author staging is in source_assets."""
import bpy,pathlib,json,mathutils,bmesh
root=pathlib.Path.cwd();src=root/'source_assets/p10b';out=root/'assets/models/p10b'
manifest=[]
def reset(family):
 bpy.ops.wm.read_factory_settings(use_empty=True)
 bpy.ops.import_scene.gltf(filepath=str(src/family/(family+'.gltf')))
def normalized(orig,shift=None):
 mesh=orig.data.copy();mesh.transform(orig.matrix_world)
 pts=[v.co.copy() for v in mesh.vertices];lo=mathutils.Vector([min(v[j] for v in pts) for j in range(3)]);hi=mathutils.Vector([max(v[j] for v in pts) for j in range(3)])
 if shift is None:shift=mathutils.Vector(((lo.x+hi.x)/2,(lo.y+hi.y)/2,lo.z))
 mesh.transform(mathutils.Matrix.Translation(-shift))
 return mesh,[lo,hi],shift
def join_meshes(meshes,slug):
 objs=[]
 for data,offset in meshes:
  o=bpy.data.objects.new(slug+'_component',data);bpy.context.collection.objects.link(o);o.location=offset;objs.append(o)
 bpy.ops.object.select_all(action='DESELECT')
 for o in objs:o.select_set(True)
 bpy.context.view_layer.objects.active=objs[0];bpy.ops.object.join()
 o=bpy.context.active_object;data=o.data.copy();data.transform(o.matrix_world);bpy.data.objects.remove(o,do_unlink=True);return data
def variant(mesh,slug,budgets,family):
 counts=[];nodes=[]
 for j,budget in enumerate(budgets):
  o=bpy.data.objects.new(slug+f'_LOD{j}',mesh.copy());bpy.context.collection.objects.link(o)
  bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
  o.data.calc_loop_triangles();count=len(o.data.loop_triangles)
  if count>budget:
   m=o.modifiers.new('reduce for mobile','DECIMATE');m.ratio=budget/count;bpy.ops.object.modifier_apply(modifier=m.name)
  o.data.calc_loop_triangles();counts.append(len(o.data.loop_triangles));nodes.append(o)
 manifest.append({'family':family,'slug':slug,'triangles':counts,'material_slots':len(mesh.materials),'uv_layers':len(mesh.uv_layers),'dimensions_blender':[round(v,4) for v in nodes[0].dimensions]})
 return nodes
def export(family,nodes):
 bpy.ops.object.select_all(action='DESELECT')
 for o in nodes:o.select_set(True)
 path=out/(family+'-kit.glb');bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',use_selection=True,export_apply=True,export_yup=True,export_materials='EXPORT')
 print('EXPORTED',family,path.stat().st_size)
def make_facade():
 family='modular_factory_facade';reset(family);keep=[]
 for slug,wall,window in [
  ('factory_blank','wall_standard_standard_01',None),
  ('factory_window','wall_window_centered_large_01','window_centered_large_01'),
  ('factory_tall','wall_window_tall_large_01','window_tall_large_01')]:
  base,bounds,shift=normalized(bpy.data.objects[wall])
  if window:
   w,wb,ws=normalized(bpy.data.objects[window])
   h=wb[1].z-wb[0].z
   # Fit to centered authored opening and matching facade thickness.
   base=join_meshes([(base,(0,0,0)),(w,(0,-.03,(3.0-h)*.5))],slug)
  keep+=variant(base,slug,[5000,1800,350],family)
 for slug,name in [('factory_cornice','cornice02_standard_standard_01'),('factory_dado','dado_standard_standard_01')]:
  mesh,_,_=normalized(bpy.data.objects[name]);keep+=variant(mesh,slug,[200,100,30],family)
 export(family,keep)
def make_fern():
 family='fern_02';reset(family);keep=[]
 for i,n in enumerate(['fern_02_a','fern_02_b','fern_02_c','fern_02_d']):
  mesh,_,_=normalized(bpy.data.objects[n]);keep+=variant(mesh,'fern_'+str(i),[2400,800 if i in [1,2] else 450,220],family)
 export(family,keep)
def make_powerbox():
 family='power_box_01';reset(family)
 objects=[bpy.data.objects[n] for n in ['power_box_01_box','power_box_01_door']]
 pts=[o.matrix_world@v.co for o in objects for v in o.data.vertices]
 lo=mathutils.Vector([min(v[j] for v in pts) for j in range(3)]);hi=mathutils.Vector([max(v[j] for v in pts) for j in range(3)])
 shift=mathutils.Vector(((lo.x+hi.x)/2,(lo.y+hi.y)/2,lo.z))
 mesh=join_meshes([(normalized(o,shift)[0],(0,0,0)) for o in objects],'power_console')
 export(family,variant(mesh,'power_console',[8500,2600,650],family))
make_facade();make_fern();make_powerbox()
(out/'KIT_MANIFEST.json').write_text(json.dumps(manifest,indent=2))
print('KIT COMPLETE',len(manifest))
