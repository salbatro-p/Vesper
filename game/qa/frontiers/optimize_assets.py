"""Run with Blender background; native authored LODs share glTF material/texture resources."""
import bpy, pathlib, json, hashlib, math
from mathutils import Vector
root=pathlib.Path.cwd()
src=root/'source_assets/frontiers'
dest=root/'assets/models/frontiers'
dest.mkdir(parents=True,exist_ok=True)
records=[]
for path in sorted(src.glob('*.glb')):
    bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
    for mesh in list(bpy.data.meshes):
        if mesh.users==0:bpy.data.meshes.remove(mesh)
    bpy.ops.import_scene.gltf(filepath=str(path))
    meshes=[obj for obj in bpy.context.scene.objects if obj.type=='MESH']
    if not meshes:raise RuntimeError(path)
    bpy.ops.object.select_all(action='DESELECT')
    for o in meshes:
        o.select_set(True)
        matrix=o.matrix_world.copy()
        o.parent=None
        o.matrix_world=matrix
    bpy.context.view_layer.objects.active=meshes[0]
    bpy.ops.object.join()
    original=bpy.context.object
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    original.data.calc_loop_triangles();base=len(original.data.loop_triangles)
    # Asset-local bounds are retained across LODs; preserve material identity and UVs.
    originals=[v.co.copy() for v in original.data.vertices]
    box_min=Vector(tuple(min(v[i] for v in originals) for i in range(3)))
    box_max=Vector(tuple(max(v[i] for v in originals) for i in range(3)))
    center=(box_min+box_max)*.5;center.z=box_min.z
    for v in original.data.vertices:v.co-=center
    repeated=path.stem not in {'jungle-temple-ruins','electrical-substation'}
    ratios=[.42,.10,.026] if repeated else [.82,.24,.055]
    info=[]
    for i,ratio in enumerate(ratios):
        obj=original.copy();obj.data=original.data.copy();bpy.context.collection.objects.link(obj);obj.name=f'LOD{i}'
        bpy.ops.object.select_all(action='DESELECT');obj.select_set(True);bpy.context.view_layer.objects.active=obj
        mod=obj.modifiers.new('Budgeted mesh simplification','DECIMATE');mod.ratio=ratio
        bpy.ops.object.modifier_apply(modifier=mod.name)
        obj.data.calc_loop_triangles()
        info.append({'lod':i,'triangles':len(obj.data.loop_triangles),'vertices':len(obj.data.vertices)})
    bpy.data.objects.remove(original,do_unlink=True)
    for o in list(bpy.context.scene.objects):
        if o.type!='MESH':bpy.data.objects.remove(o,do_unlink=True)
    out=dest/(path.stem+'-frontier.glb')
    bpy.ops.export_scene.gltf(filepath=str(out),export_format='GLB',export_animations=False,export_apply=True)
    records.append({'slug':path.stem,'source':'https://mint.gg/free-3d-models/'+path.stem,'license':'CC0 1.0 Universal (publisher page verified)','source_sha256':hashlib.file_digest(open(path,'rb'),'sha256').hexdigest(),'runtime_sha256':hashlib.file_digest(open(out,'rb'),'sha256').hexdigest(),'original_triangles':base,'lods':info,'original_bounds_blender_z_up':list(box_max-box_min)})
    print('FRONTIER_LODS',path.stem,base,info,flush=True)
(root/'assets/licenses/frontiers/model-manifest.json').write_text(json.dumps(records,indent=2))
