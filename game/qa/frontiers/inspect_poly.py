import bpy,pathlib
for f in sorted(pathlib.Path('source_assets/frontiers/polyhaven').rglob('*.gltf')):
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
 bpy.ops.import_scene.gltf(filepath=str(f.resolve()))
 print('POLY',f.name,flush=True)
 for o in bpy.context.scene.objects:
  if o.type=='MESH':
   o.data.calc_loop_triangles()
   print(o.name,len(o.data.vertices),len(o.data.loop_triangles),'materials',[m.name for m in o.data.materials], 'dimensions',list(o.dimensions),flush=True)
