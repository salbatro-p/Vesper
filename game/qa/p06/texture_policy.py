"""P06: non-destructive import policy. Original 0.6 archive stays immutable."""
from pathlib import Path
from PIL import Image
import hashlib,json,re,collections,struct
root=Path('assets/models')
src='\n'.join(p.read_text(errors='ignore') for p in Path('scripts').glob('*.gd'))
# Audit actual import files and identical source bytes; retain original image files.
groups=collections.defaultdict(list);audit=[];count=0
for f in sorted(root.rglob('*.import')):
 if f.name.endswith('.glb.import'):continue
 p=Path(str(f)[:-7])
 if not p.exists() or p.suffix.lower() not in ['.png','.jpg','.jpeg']:continue
 t=f.read_text()
 if 'importer="texture"' not in t:continue
 im=Image.open(p)
 role='normal' if ('_normal.' in p.name or '_nor_gl_' in p.name) else 'other'
 if role=='other' and 'poly_tree_cards' in p.name:role='cutout'
 h=hashlib.sha256(p.read_bytes()).hexdigest()
 groups[(h,role)].append(str(p))
 audit.append(dict(path=str(p),width=im.width,height=im.height,mode=im.mode,role=role,sha256=h,previous_mode=re.search(r'compress/mode=(\d+)',t)[1]))
 # Preserve original dimensions. Hardware-compatible ETC2 + desktop S3TC.
 t=re.sub(r'compress/mode=\d+','compress/mode=2',t)
 t=re.sub(r'compress/normal_map=\d+', 'compress/normal_map=1' if role=='normal' else 'compress/normal_map=2',t)
 t=re.sub(r'detect_3d/compress_to=\d+','detect_3d/compress_to=0',t)
 if role=='cutout':
  t=t.replace('mipmaps/preserve_alpha_test_coverage=false','mipmaps/preserve_alpha_test_coverage=true').replace('mipmaps/alpha_test_threshold=0.5','mipmaps/alpha_test_threshold=0.43')
 f.write_text(t);count+=1
report={'policy':'VRAM compression; full source dimensions; explicit normal-map channels and foliage alpha coverage','textures':audit,'duplicate_groups':[v for v in groups.values() if len(v)>1]}
Path('qa/p06/texture-audit.json').write_text(json.dumps(report,indent=2))
print('policy',count,'textures,',len(report['duplicate_groups']),'duplicate file groups')
