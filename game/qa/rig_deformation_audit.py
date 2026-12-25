import bpy,sys,pathlib,json,numpy as np
root=pathlib.Path(sys.argv[-1])
records=[]
for f in sorted(root.glob('rift-detail-*.glb')):
 bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=str(f))
 arm=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
 mesh=next(o for o in bpy.context.scene.objects if o.type=='MESH')
 arm.animation_data.use_nla=False;arm.animation_data.action=None
 for b in arm.pose.bones:b.matrix_basis.identity()
 dg=bpy.context.evaluated_depsgraph_get()
 m=mesh.evaluated_get(dg).to_mesh();base=np.array([v.co[:] for v in m.vertices]);edges=np.array([e.vertices[:] for e in m.edges]);mesh.evaluated_get(dg).to_mesh_clear()
 orig=np.linalg.norm(base[edges[:,0]]-base[edges[:,1]],axis=1);valid=orig>0.00025
 worst=0;compressed=0;unique=np.zeros(len(edges),dtype=bool);clips=[]
 for a in bpy.data.actions:
  arm.animation_data.action=a
  lo,hi=a.frame_range;local=0;maxratio=0
  for frame in np.linspace(lo,hi,7):
   bpy.context.scene.frame_set(int(frame));dg=bpy.context.evaluated_depsgraph_get()
   ev=mesh.evaluated_get(dg);m=ev.to_mesh()
   pos=np.array([v.co[:] for v in m.vertices]);ev.to_mesh_clear()
   lens=np.linalg.norm(pos[edges[:,0]]-pos[edges[:,1]],axis=1)
   ratio=np.ones(len(edges));ratio[valid]=lens[valid]/orig[valid]
   mask=valid & ((ratio>1.8)|(ratio<.45));unique|=mask
   local=max(local,int(mask.sum()));worst=max(worst,int(mask.sum()));maxratio=max(maxratio,float(ratio[valid].max()))
  clips.append({'clip':a.name,'worst_edges':local,'max_ratio':round(maxratio,3)})
 r={'model':f.stem,'vertices':len(base),'edges':int(valid.sum()),'worst_pose_edges':worst,'unique_severe_edges':int(unique.sum()),'ratio_percent':round(float(unique.sum()/valid.sum()*100),3),'clips':clips}
 records.append(r);print(f.name,r['ratio_percent'],worst,flush=True)
(root.parent.parent/'qa'/'0.4-rig-deformation-audit.json').write_text(json.dumps(records,indent=2))
