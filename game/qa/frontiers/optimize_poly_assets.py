"""Poly Haven high-detail woods -> measured woody LODs + foliage cards sampled from real source leaves.
Run in Blender 4.3 with numpy and PIL available. Original source retained unchanged.
"""
import bpy, numpy as np, pathlib, json, hashlib, math, random, tempfile, shutil
from mathutils import Vector
root=pathlib.Path.cwd(); source=root/'source_assets/frontiers/polyhaven'; outdir=root/'assets/models/frontiers'
records=[]
def clear():
    bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
def active(o):
    bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
def apply_world(o):
    m=o.matrix_world.copy();o.parent=None;o.matrix_world=m;active(o);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
def decimate(o,ratio):
    active(o);m=o.modifiers.new('visual LOD budget','DECIMATE');m.ratio=ratio;bpy.ops.object.modifier_apply(modifier=m.name)
def count(o):
    o.data.calc_loop_triangles();return len(o.data.loop_triangles)
def duplicate(o,name,ratio):
    x=o.copy();x.data=o.data.copy();bpy.context.collection.objects.link(x);x.name=name;decimate(x,ratio);return x
def bottom_normalize(o):
    v=[x.co for x in o.data.vertices]
    lo=Vector(tuple(min(x[i] for x in v) for i in range(3)));hi=Vector(tuple(max(x[i] for x in v) for i in range(3)))
    center=(lo+hi)*.5;center.z=lo.z
    for x in o.data.vertices:x.co-=center
    return lo,hi
def export_all(slug):
    dst=outdir/(slug+'-frontier.glb')
    bpy.ops.export_scene.gltf(filepath=str(dst.resolve()),export_format='GLB',export_animations=False,export_apply=True)
    return dst
def sha(path):return hashlib.file_digest(open(path,'rb'),'sha256').hexdigest()
# Rocks: isolate actual scanned specimens 1 and 4 rather than using a spherical generic boulder.
rock_file=source/'rock_moss_set_01/rock_moss_set_01_1k.gltf'
for ix in [1,4]:
    clear();bpy.ops.import_scene.gltf(filepath=str(rock_file.resolve()))
    keep=next(o for o in bpy.context.scene.objects if o.type=='MESH' and o.name.endswith('rock%02d'%ix))
    for o in list(bpy.context.scene.objects):
        if o!=keep and o.type=='MESH':bpy.data.objects.remove(o,do_unlink=True)
    apply_world(keep);lo,hi=bottom_normalize(keep);orig=count(keep)
    lods=[]
    for i,ratio in enumerate([.75,.22,.06]):
        o=duplicate(keep,'LOD'+str(i),ratio);lods.append(count(o))
    bpy.data.objects.remove(keep,do_unlink=True)
    slug='poly-moss-rock-%02d'%ix;dst=export_all(slug)
    records.append({'slug':slug,'source':'https://polyhaven.com/a/rock_moss_set_01','license':'CC0 1.0','source_gltf_sha256':sha(rock_file),'runtime_sha256':sha(dst),'original_triangles':orig,'lod_triangles':lods});print('POLY_ROCK',slug,orig,lods,flush=True)
# Exact real tree woody mesh + deterministic sampled foliage atlas cards.
tree_file=source/'tree_small_02/tree_small_02_1k.gltf';data=json.loads(tree_file.read_text())
raw=np.memmap(tree_file.parent/data['buffers'][0]['uri'],mode='r',dtype=np.uint8)
def accessor(i):
    a=data['accessors'][i];v=data['bufferViews'][a['bufferView']]
    t={5126:np.float32,5125:np.uint32,5123:np.uint16}[a['componentType']]
    dim={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
    item=np.dtype(t).itemsize
    return np.ndarray((a['count'],dim),dtype=t,buffer=raw,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',item*dim),item))
prims=data['meshes'][0]['primitives']
leaf=next(p for p in prims if data['materials'][p['material']]['name'].endswith('leaves'))
positions=accessor(leaf['attributes']['POSITION']);normals=accessor(leaf['attributes']['NORMAL'])
bounds=[]
for p in prims:
    a=data['accessors'][p['attributes']['POSITION']]
    bounds.append((np.array(a['min']),np.array(a['max'])))
lo=np.min([v[0] for v in bounds],axis=0);hi=np.max([v[1] for v in bounds],axis=0);base=np.array([(lo[0]+hi[0])*.5,lo[1],(lo[2]+hi[2])*.5])
rng=np.random.default_rng(8624);idx=rng.choice(len(positions),62000,replace=False)
# Voxel selection retains the original canopy distribution without forcing millions of triangles.
sample=positions[idx]-base;sample_norm=normals[idx]
def cards_for(n,seed):
    rng0=np.random.default_rng(seed);pick=rng0.permutation(len(sample))
    cell={};vox=.045 if n>2000 else .085 if n>700 else .15
    for i in pick:
        key=tuple(np.floor(sample[i]/vox).astype(int))
        if key not in cell:cell[key]=i
        if len(cell)>=n:break
    return list(cell.values())
# Import only the woody primitive geometry; temporary descriptor references unchanged source buffer.
wood=json.loads(tree_file.read_text());wood['meshes'][0]['primitives']=[p for p in prims if p!=leaf]
tmp=tree_file.parent/'tree_temp_wood.gltf';tmp.write_text(json.dumps(wood))
clear();bpy.ops.import_scene.gltf(filepath=str(tmp.resolve()));tmp.unlink()
trunk=next(o for o in bpy.context.scene.objects if o.type=='MESH');apply_world(trunk)
offset=Vector((float(base[0]),-float(base[2]),float(base[1])))
for v in trunk.data.vertices:v.co-=offset
# Actual licensed leaf atlas is cropped to two recognizable leaves. Alpha from black background.
atlas_path=root/'assets/textures/frontiers/poly_tree_cards.png'
# Pre-generated by external PIL script; import, pack and use alpha scissor at runtime.
img=bpy.data.images.load(str(atlas_path.resolve()),check_existing=True);img.pack()
mat=bpy.data.materials.new('PolyHaven Leaf Canopy Cards');mat.use_nodes=True
nodes=mat.node_tree.nodes;bs=nodes.get('Principled BSDF');tex=nodes.new('ShaderNodeTexImage');tex.image=img
mat.node_tree.links.new(tex.outputs['Color'],bs.inputs['Base Color']);mat.node_tree.links.new(tex.outputs['Alpha'],bs.inputs['Alpha'])
bs.inputs['Roughness'].default_value=.84;mat.surface_render_method='DITHERED';mat.use_backface_culling=False
def create_canopy(name,n,size,seed):
    verts=[];faces=[];uvs=[]
    rng1=random.Random(seed)
    for i in cards_for(n,seed):
        p=sample[i];normal0=sample_norm[i];pos=Vector((float(p[0]),-float(p[2]),float(p[1])))
        N=Vector((float(normal0[0]),-float(normal0[2]),float(normal0[1]))).normalized()
        if N.length<.01:N=Vector((0,0,1))
        arb=Vector((0,0,1)) if abs(N.z)<.92 else Vector((1,0,0))
        a=N.cross(arb).normalized();b=N.cross(a).normalized();ang=rng1.uniform(0,math.tau)
        A=a*math.cos(ang)+b*math.sin(ang);B=N.cross(A).normalized()
        w=size*rng1.uniform(.66,1.24);h=w*.57
        q=len(verts);verts.extend([pos-A*w-B*h,pos+A*w-B*h,pos+A*w+B*h,pos-A*w+B*h])
        faces.append((q,q+1,q+2,q+3))
        k=rng1.randrange(2);uvs.append([(k*.5,.0),((k+1)*.5,.0),((k+1)*.5,1.0),(k*.5,1.0)])
    mesh=bpy.data.meshes.new(name);mesh.from_pydata(verts,[],faces);mesh.update()
    uv=mesh.uv_layers.new(name='UVMap')
    for poly,coords in zip(mesh.polygons,uvs):
        for li,c in zip(poly.loop_indices,coords):uv.data[li].uv=c
    obj=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(obj);obj.data.materials.append(mat);return obj
orig_wood=count(trunk);lods=[]
for i,(ratio,n,size) in enumerate([(.09,3600,.085),(.012,1200,.14),(.004,380,.235)]):
    wo=duplicate(trunk,'LOD'+str(i),ratio);leaf_obj=create_canopy('Leaves'+str(i),n,size,42+i)
    active(wo);leaf_obj.select_set(True);bpy.ops.object.join();wo.name='LOD'+str(i)
    lods.append(count(wo))
bpy.data.objects.remove(trunk,do_unlink=True)
dst=export_all('poly-real-tree')
records.append({'slug':'poly-real-tree','source':'https://polyhaven.com/a/tree_small_02','license':'CC0 1.0','source_gltf_sha256':sha(tree_file),'runtime_sha256':sha(dst),'original_wood_triangles':orig_wood,'source_leaf_vertices':len(positions),'lod_triangles':lods,'method':'real woody source decimated, foliage cards sampled from exact original leaf vertices and licensed atlas, no fabricated source quality claim'})
print('POLY_TREE',orig_wood,lods,flush=True)
(root/'assets/licenses/frontiers/poly-model-manifest.json').write_text(json.dumps(records,indent=2))
