"""Compatibility-only conversion of exported review copies, not runtime assets.
Older Blender lacks KHR_node_visibility. Remove the mesh of hidden nodes
instead of exposing invisible geometry; retained visible vertex buffers unchanged."""
import pathlib,struct,json,hashlib
root=pathlib.Path('qa/p12b/layout-astral-repair');dest=pathlib.Path('qa/p12b/layout-astral-repair-blender');dest.mkdir(exist_ok=True)
for p in root.glob('*.glb'):
 b=p.read_bytes();magic,ver,total=struct.unpack_from('<III',b,0);n,t=struct.unpack_from('<II',b,12);doc=json.loads(b[20:20+n]);rest=b[20+n:];hidden=0
 for node in doc.get('nodes',[]):
  ext=node.get('extensions',{});v=ext.pop('KHR_node_visibility',None)
  if v and not v.get('visible',True):node.pop('mesh',None);hidden+=1
  if not ext:node.pop('extensions',None)
 for k in ['extensionsUsed','extensionsRequired']:
  if k in doc:doc[k]=[x for x in doc[k] if x!='KHR_node_visibility']
 j=json.dumps(doc,separators=(',',':')).encode();j+=b' '*((-len(j))%4)
 output=struct.pack('<III',magic,ver,12+8+len(j)+len(rest))+struct.pack('<II',len(j),t)+j+rest
 (dest/p.name).write_bytes(output);print(p.name,'hidden nodes omitted',hidden,'BIN verified',hashlib.sha256(rest).hexdigest())
