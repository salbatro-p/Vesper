"""Run Blender headless from project root. CC0 inputs verified by SOURCE_MANIFEST.
All source material channels and UVs kept. Normalize portable origin, make
named shared-material LOD pieces; original input untouched."""
import bpy, pathlib, json, mathutils, bmesh
root=pathlib.Path.cwd();src=root/'source_assets/p10';out=root/'assets/models/p10'
SETS={
 'boulder_01':{'boulder_01':('weathered_boulder',18000,4500,1000)},
 'root_cluster_01':{'root_cluster_01':('ancient_roots',26000,6000,1500)},
 'modular_industrial_pipes_01':{
 'modular_industrial_pipes_01_pipe02':('pipe_run',650,400,180),
 'modular_industrial_pipes_01_pipe03':('pipe_bend',1000,600,220),
 'modular_industrial_pipes_01_pipe08':('pipe_valve',5800,2300,650)},
 'modular_fort_01':{
 'modular_fort_01_tower_round':('fort_tower',4800,2200,700),
 'modular_fort_01_wall_thin_gate_01':('fort_gate',1400,1000,430),
 'modular_fort_01_wall_walkway_straight_01':('fort_walkway',2700,1200,450),
 'modular_fort_01_wall_thick_straight_01':('fort_wall',2400,1200,420)}
}
rec=[]
for family,selected in SETS.items():
 bpy.ops.wm.read_factory_settings(use_empty=True)
 bpy.ops.import_scene.gltf(filepath=str(src/family/(family+'.gltf')))
 keep=[]
 for orig_name,(slug,b0,b1,b2) in selected.items():
  src_obj=bpy.data.objects[orig_name]
  original=src_obj.data.copy()
  original.transform(src_obj.matrix_world)
  if family=="boulder_01":
   # Scan export duplicates vertices at triangle/material seams. Weld only
   # mathematically coincident points; loop UVs remain independent.
   bm=bmesh.new();bm.from_mesh(original);bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=0.000015);bm.to_mesh(original);bm.free();original.update()
  verts=[v.co.copy() for v in original.vertices]
  lo=mathutils.Vector([min(v[i] for v in verts) for i in range(3)])
  hi=mathutils.Vector([max(v[i] for v in verts) for i in range(3)])
  shift=mathutils.Vector(((lo.x+hi.x)*.5,(lo.y+hi.y)*.5,lo.z))
  original.transform(mathutils.Matrix.Translation(-shift))
  counts=[];bounds=[]
  for j,budget in enumerate((b0,b1,b2)):
   data=original.copy();o=bpy.data.objects.new(f'{slug}_LOD{j}',data);bpy.context.collection.objects.link(o)
   bpy.context.view_layer.objects.active=o;bpy.ops.object.select_all(action='DESELECT');o.select_set(True)
   data.calc_loop_triangles();count=len(data.loop_triangles)
   if count>budget:
    m=o.modifiers.new('Mobile QEM reduction','DECIMATE');m.ratio=budget/count
    bpy.ops.object.modifier_apply(modifier=m.name)
   o.data.calc_loop_triangles();counts.append(len(o.data.loop_triangles))
   coords=[v.co for v in o.data.vertices];mi=[min(v[i] for v in coords) for i in range(3)];ma=[max(v[i] for v in coords) for i in range(3)]
   bounds.append([mi,ma]);keep.append(o)
  rec.append({'family':family,'slug':slug,'source_triangles':len(src_obj.data.polygons),'original_dimensions_blender':[(hi-lo)[i] for i in range(3)],'lod_triangles':counts,'bounds_blender':bounds,'material_count':len(original.materials),'uv_layers':len(original.uv_layers)})
 bpy.ops.object.select_all(action='DESELECT')
 for o in keep:o.select_set(True)
 path=out/(family+'-kit.glb')
 bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',use_selection=True,export_apply=True,export_yup=True,export_materials='EXPORT')
 print('EXPORTED',family,path.stat().st_size)
(out/'KIT_GEOMETRY_MANIFEST.json').write_text(json.dumps(rec,indent=2))
print('FINISHED',len(rec),'native art variants')
