"""Adapt native glTF for Blender 4.3 without pretending hidden meshes were visible.
Original GLBs untouched; remove render geometry from nodes explicitly invisible
under KHR_node_visibility, then remove only that unsupported extension."""
import json,struct,hashlib,pathlib,sys
src=pathlib.Path(sys.argv[1]);dst=pathlib.Path(sys.argv[2]);dst.mkdir(exist_ok=True)
for p in sorted(src.glob('*.glb')):
    with p.open('rb') as f:
        magic,version,total=struct.unpack('<4sII',f.read(12));assert magic==b'glTF' and version==2
        n,typ=struct.unpack('<I4s',f.read(8));assert typ==b'JSON'
        data=json.loads(f.read(n));rest=f.read()
    nodes=data['nodes'];hidden=set()
    def mark(i):
        if i in hidden:return
        hidden.add(i)
        for child in nodes[i].get('children',[]):mark(child)
    for i,n in enumerate(nodes):
        if n.get('extensions',{}).get('KHR_node_visibility',{}).get('visible') is False:mark(i)
    for i,n in enumerate(nodes):
        if i in hidden:n.pop('mesh',None);n.pop('camera',None)
        if 'KHR_node_visibility' in n.get('extensions',{}):
            n['extensions'].pop('KHR_node_visibility')
            if not n['extensions']:n.pop('extensions')
    for k in ('extensionsUsed','extensionsRequired'):
        if k in data:data[k]=[x for x in data[k] if x!='KHR_node_visibility']
    raw=json.dumps(data,separators=(',',':')).encode()
    raw+=b' '*((-len(raw))%4)
    target=dst/p.name
    with target.open('wb') as f:f.write(struct.pack('<4sII',b'glTF',2,12+8+len(raw)+len(rest)));f.write(struct.pack('<I4s',len(raw),b'JSON'));f.write(raw);f.write(rest)
    print(p.name,'hidden meshes/nodes respected',len(hidden),'native sha',hashlib.file_digest(p.open('rb'),'sha256').hexdigest(),'review sha',hashlib.file_digest(target.open('rb'),'sha256').hexdigest())
