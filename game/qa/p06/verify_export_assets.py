"""Verify actual Android archive contains every model and reachable material texture."""
from pathlib import Path
import json,re,sys,zipfile
apk=Path(sys.argv[1]);budget=json.loads(Path('qa/p06/export-budget.json').read_text())
log=Path('qa/p06/p06-asset-gate-final.log').read_text()
line=next(l for l in log.splitlines() if l.startswith('MODEL_TEXTURE_DEPENDENCIES '))
deps=json.loads(line.split(' ',1)[1])
required=budget['required_runtime_models'];missing=[];tex=set()
def remap(src,prefer):
 p=Path(src+'.import')
 if not p.exists():return None
 t=p.read_text()
 keys=['path.etc2','path'] if prefer else ['path']
 for k in keys:
  m=re.search(r'^'+re.escape(k)+r'="res://([^"]+)"',t,re.M)
  if m:return 'assets/'+m[1]
 return None
with zipfile.ZipFile(apk) as z:
 names=set(z.namelist())
 for m in required:
  dest=remap(m,False)
  if not dest or dest not in names:missing.append((m,dest))
  for t in deps.get('res://'+m,[]):
   if t.startswith('res://'):tex.add(t[6:])
 for t in sorted(tex):
  dest=remap(t,True)
  if not dest or dest not in names:missing.append((t,dest))
 for u in budget['excluded_dormant_models']:
  dest=remap(u,False)
  if dest in names:print('DORMANT_EXPORTED',u)
 print('APK_MODEL_TEXTURE_GATE',json.dumps({'runtime_models':len(required),'material_texture_refs':len(tex),'missing':missing,'actual_apk_bytes':apk.stat().st_size,'textures_count':sum(n.endswith('.ctex') for n in names),'etc2_count':sum(n.endswith('.etc2.ctex') for n in names),'s3tc_count':sum(n.endswith('.s3tc.ctex') for n in names),'ctex_compressed_bytes':sum(i.compress_size for i in z.infolist() if i.filename.endswith('.ctex'))}))
 if missing:sys.exit(1)
