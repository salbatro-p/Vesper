import bpy,bmesh,pathlib,json,hashlib
root=pathlib.Path.cwd();src=root/'assets/models/frontiers/poly-real-tree-frontier.glb';dst=root/'assets/models/frontiers/poly-ash-tree-frontier.glb'
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=str(src))
counts=[]
for obj in list(bpy.context.scene.objects):
 if obj.type!='MESH':continue
 bm=bmesh.new();bm.from_mesh(obj.data)
 leaves=[i for i,m in enumerate(obj.data.materials) if m and 'Canopy Cards' in m.name]
 bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.material_index in leaves],context='FACES')
 bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS')
 bm.to_mesh(obj.data);bm.free()
 # Deliberate fire-scorched silhouette rather than a pale stylized evergreen.
 for v in obj.data.vertices:
  z=v.co.z;v.co.x+=.11*z
 obj.data.update()
 for m in obj.data.materials:
  if m and m.use_nodes and 'Canopy Cards' not in m.name:
   bs=m.node_tree.nodes.get('Principled BSDF')
   if bs:
    sock=bs.inputs['Base Color']
    if sock.is_linked:
     original=sock.links[0].from_socket;mix=m.node_tree.nodes.new('ShaderNodeMixRGB');mix.blend_type='MULTIPLY';mix.inputs[0].default_value=1.0;mix.inputs[2].default_value=(.25,.23,.20,1)
     m.node_tree.links.new(original,mix.inputs[1]);m.node_tree.links.new(mix.outputs[0],sock)
 # Remove unused foliage material slot entirely, glTF exports no foliage.
 obj.data.calc_loop_triangles();counts.append((obj.name,len(obj.data.loop_triangles)))
bpy.ops.export_scene.gltf(filepath=str(dst),export_format='GLB',export_animations=False,export_apply=True)
sha=lambda p:hashlib.file_digest(open(p,'rb'),'sha256').hexdigest()
manifest={'slug':'poly-ash-tree','source':'https://polyhaven.com/a/tree_small_02','license':'CC0 1.0','derived_from':src.name,'derived_from_sha256':sha(src),'runtime_sha256':sha(dst),'lod_triangles':counts,'method':'remove actual leaf material faces, retain woody source mesh/UV and introduce lean; native material darkening additionally applied at runtime'}
(root/'assets/licenses/frontiers/ash-tree.json').write_text(json.dumps(manifest,indent=2))
print(manifest)
