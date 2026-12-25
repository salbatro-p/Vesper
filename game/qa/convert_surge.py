import bpy,sys,pathlib,json,hashlib
src=pathlib.Path(sys.argv[-2]);out=pathlib.Path(sys.argv[-1]);records=[]
budgets={'modern-office-skyscraper':6500,'modern-office-building':6200,'glass-office-building':6200,'art-deco-skyscraper':6500,'black-city-car':9500,'orange-city-car':9500,'desktop-computer-monitor':1900,'office-desk-chair':4000,'wooden-office-desk':4200}
for name,cap in budgets.items():
 bpy.ops.wm.read_factory_settings(use_empty=True)
 f=src/(name+'.glb');bpy.ops.import_scene.gltf(filepath=str(f));objs=[o for o in bpy.context.scene.objects if o.type=='MESH']
 orig=sum(len(o.data.polygons) for o in objs)
 for o in objs:
  bpy.context.view_layer.objects.active=o;o.select_set(True)
  o.data.calc_loop_triangles()
  if len(o.data.loop_triangles)>max(64,cap*len(o.data.loop_triangles)/max(orig,1)):
   m=o.modifiers.new('NativeMobileLOD','DECIMATE');m.ratio=min(1,cap/max(orig,1))
   bpy.ops.object.modifier_apply(modifier=m.name)
 # original UV and texture channels retained, no source normal baking or fabricated maps
 for im in bpy.data.images:
  if im.size[0]>1024 or im.size[1]>1024:
   factor=1024/max(im.size);im.scale(max(1,int(im.size[0]*factor)),max(1,int(im.size[1]*factor)));im.pack()
 target=out/(name+'.glb');bpy.ops.export_scene.gltf(filepath=str(target),export_format='GLB',export_apply=True,export_image_format='AUTO')
 tris=0
 for o in objs:o.data.calc_loop_triangles();tris+=len(o.data.loop_triangles)
 records.append(dict(name=name,source_sha256=hashlib.sha256(f.read_bytes()).hexdigest(),runtime_sha256=hashlib.sha256(target.read_bytes()).hexdigest(),source_polygons=orig,runtime_triangles=tris,bytes=target.stat().st_size))
 print(records[-1],flush=True)
(out.parent/'licenses'/'surge_geometry.json').write_text(json.dumps(records,indent=2))
