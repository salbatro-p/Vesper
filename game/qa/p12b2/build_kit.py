"""Preserve publisher geometry, textures and transforms in mobile LOD variants."""
import bpy,pathlib,json,mathutils,hashlib
root=pathlib.Path.cwd();src=root/'source_assets/p12b2';out=root/'assets/models/p12b2'
manifest=[]
families={'industrial_storage_cart':[9000,3000,800],'barrel_03':[6500,2200,550],'book_encyclopedia_set_01':[3500,1200,350],'brass_diya_lantern':[5500,1800,450],'chinese_console_table':[7000,2200,600],'vintage_radio_transceiver':[9000,3000,800],'industrial_wall_sconce':[4500,1500,400]}
for family, budgets in families.items():
 if family not in json.loads((src/'MODEL_SOURCE_MANIFEST.json').read_text()):continue
 bpy.ops.wm.read_factory_settings(use_empty=True)
 bpy.ops.import_scene.gltf(filepath=str(src/family/(family+'.gltf')))
 objs=[o for o in bpy.context.scene.objects if o.type=='MESH']
 # Join in world space then put bottom-centered common pivot in origin.
 bpy.ops.object.select_all(action='DESELECT')
 for o in objs:o.select_set(True)
 bpy.context.view_layer.objects.active=objs[0];bpy.ops.object.join()
 o=bpy.context.object;mesh=o.data.copy();mesh.transform(o.matrix_world)
 pts=[v.co for v in mesh.vertices];lo=mathutils.Vector([min(v[j] for v in pts) for j in range(3)]);hi=mathutils.Vector([max(v[j] for v in pts) for j in range(3)])
 mesh.transform(mathutils.Matrix.Translation(-mathutils.Vector(((lo.x+hi.x)/2,(lo.y+hi.y)/2,lo.z))))
 nodes=[];counts=[]
 for j,budget in enumerate(budgets):
  x=bpy.data.objects.new(family+'_LOD'+str(j),mesh.copy());bpy.context.collection.objects.link(x)
  bpy.ops.object.select_all(action='DESELECT');x.select_set(True);bpy.context.view_layer.objects.active=x
  x.data.calc_loop_triangles();count=len(x.data.loop_triangles)
  if count>budget:
   m=x.modifiers.new('Mobile LOD','DECIMATE');m.ratio=budget/count;bpy.ops.object.modifier_apply(modifier=m.name)
  x.data.calc_loop_triangles();counts.append(len(x.data.loop_triangles));nodes.append(x)
 bpy.ops.object.select_all(action='DESELECT')
 for x in nodes:x.select_set(True)
 path=out/(family+'-kit.glb');bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',use_selection=True,export_apply=True,export_yup=True,export_materials='EXPORT')
 manifest.append({'family':family,'triangles':counts,'dimensions_blender':list(hi-lo),'material_slots':len(mesh.materials),'sha256':hashlib.sha256(path.read_bytes()).hexdigest()})
(out/'KIT_MANIFEST.json').write_text(json.dumps(manifest,indent=2));print('P12B KIT',manifest,flush=True)
