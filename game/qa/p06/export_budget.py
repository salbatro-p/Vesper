"""Conservative export exclusion for dormant GLBs and byte-identical aliases.
No file is deleted. Dynamic runtime paths are included via source literal audit."""
from pathlib import Path
import json,struct
roots=Path('assets/models')
src='\n'.join(p.read_text(errors='ignore') for p in Path('scripts').glob('*.gd'))
test='\n'.join(p.read_text(errors='ignore') for p in Path('qa').rglob('*.gd') if p.name!='asset_gate.gd')
models=list(roots.rglob('*.glb'))
unused=[p for p in models if p.stem.removesuffix('-frontier') not in src and p.stem.removesuffix('-frontier') not in test]
# Validate there are no new unreviewed dynamic selectors.
allowed={'rift-Knight','rift-Rogue','rift-Mage','rift-Barbarian','rift-Skeleton_Minion','rift-Rogue_Hooded','bristlecone-pine-tree-frontier','tall-green-pine-tree-frontier'}
assert set(p.stem for p in unused)==allowed,[(str(p),p.stem) for p in unused]
used_texture_paths=set()
for p in models:
 if p in unused:continue
 b=p.read_bytes();n=struct.unpack_from('<I',b,12)[0];d=json.loads(b[20:20+n])
 for im in d.get('images',[]):
  if 'uri' in im:used_texture_paths.add(str((p.parent/im['uri']).resolve()))
  elif 'bufferView' in im:
   ext={'image/jpeg':'.jpg','image/png':'.png'}.get(im.get('mimeType',''),'')
   used_texture_paths.add(str((p.parent/(p.stem+'_'+im.get('name','')+ext)).resolve()))
excludes=set(str(p) for p in unused)
audit=json.loads(Path('qa/p06/texture-audit.json').read_text())
aliases=json.loads(Path('qa/p06/shared-image-manifest.json').read_text())
old_aliases={im['old'] for row in aliases for im in row['image_aliases']}
for row in audit['textures']:
 p=Path(row['path'])
 if str(p.resolve()) in used_texture_paths:continue
 if any(p.parent==u.parent and p.name.startswith(u.stem+'_') for u in unused) or str(p) in old_aliases or p.name.startswith('rift-detail-forest-troll_'):
  excludes.add(str(p))
# Godot exports all runtime resources by default, explicit exact paths excluded.
preset=Path('export_presets.cfg');s=preset.read_text()
s=s.replace('exclude_filter="qa/*,source_assets/*,*.md"','exclude_filter="qa/*,source_assets/*,*.md,'+','.join(sorted(excludes))+'"')
preset.write_text(s)
Path('qa/p06/export-budget.json').write_text(json.dumps({'excluded_dormant_models':[str(p) for p in unused],'excluded_assets':sorted(excludes),'required_runtime_models':[str(p) for p in models if p not in unused],'method':'literal runtime slug and QA audit, preserve all source, explicitly protected canonical image refs'},indent=2))
print('excluded',len(excludes),'including',len(unused),'dormant GLBs; runtime models',len(models)-len(unused))
