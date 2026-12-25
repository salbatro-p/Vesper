import pathlib,struct,json,hashlib
dest=pathlib.Path('qa/p12b2/realm-review-blender')
for name in ['tide','mirage','astral']:
 p=pathlib.Path('qa/p12b2/realm-layout-final' if name=='tide' else 'qa/p12b2/realm-layout')/(name+'.glb')
 b=p.read_bytes();magic,ver,total=struct.unpack_from('<III',b,0);n,t=struct.unpack_from('<II',b,12);doc=json.loads(b[20:20+n]);rest=b[20+n:];hidden=0
 for node in doc.get('nodes',[]):
  ext=node.get('extensions',{});v=ext.pop('KHR_node_visibility',None)
  if v and not v.get('visible',True):node.pop('mesh',None);hidden+=1
  if not ext:node.pop('extensions',None)
 for k in ['extensionsUsed','extensionsRequired']:
  if k in doc:doc[k]=[x for x in doc[k] if x!='KHR_node_visibility']
 j=json.dumps(doc,separators=(',',':')).encode();j+=b' '*((-len(j))%4)
 (dest/p.name).write_bytes(struct.pack('<III',magic,ver,12+8+len(j)+len(rest))+struct.pack('<II',len(j),t)+j+rest)
 print(p.name,'hidden nodes omitted',hidden,'BIN verified',hashlib.sha256(rest).hexdigest())
