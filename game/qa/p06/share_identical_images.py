"""Externalize only byte-identical extracted texture duplicates; never alter geometry or animation."""
from pathlib import Path
import json,struct,os,hashlib
data=json.loads(Path('qa/p06/texture-audit.json').read_text())
# Open-source derived files retained; deterministic canonical selection by path.
aliases={}
for group in data['duplicate_groups']:
 canonical=sorted(group)[0]
 for old in group:
  if old!=canonical:aliases[old]=canonical
records=[]
for p in sorted(Path('assets/models').rglob('*.glb')):
 b=p.read_bytes();n=struct.unpack_from('<I',b,12)[0];d=json.loads(b[20:20+n]);binchunk=b[20+n:];changes=[]
 for im in d.get('images',[]):
  name=im.get('name','')
  ext={'image/jpeg':'.jpg','image/png':'.png'}.get(im.get('mimeType',''),'')
  path=str(p.parent/(p.stem+'_'+name+ext))
  if path not in aliases:continue
  canon=aliases[path]
  assert hashlib.sha256(Path(path).read_bytes()).digest()==hashlib.sha256(Path(canon).read_bytes()).digest()
  changes.append({'image':name,'old':path,'canonical':canon})
  im.pop('bufferView',None);im.pop('mimeType',None);im['uri']=os.path.relpath(canon,p.parent)
 if changes:
  js=json.dumps(d,separators=(',',':')).encode();js+=b' '*((-len(js))%4)
  new=struct.pack('<4sII',b'glTF',2,20+len(js)+len(binchunk))+struct.pack('<I4s',len(js),b'JSON')+js+binchunk
  assert new[-len(binchunk):]==binchunk
  p.write_bytes(new)
  records.append({'model':str(p),'image_aliases':changes,'unchanged_bin_sha256':hashlib.sha256(binchunk).hexdigest()})
Path('qa/p06/shared-image-manifest.json').write_text(json.dumps(records,indent=2))
print('rewrote',len(records),'GLB, alias',sum(len(r['image_aliases']) for r in records),'images')
