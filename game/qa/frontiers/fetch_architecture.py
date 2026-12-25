import urllib.request, json, pathlib, hashlib, concurrent.futures
from PIL import Image
root=pathlib.Path('assets/textures/frontier_architecture');root.mkdir(exist_ok=True)
assets=['rusty_metal_sheet','metal_plate','mossy_stone_wall','rock_wall_08']
def get(url):
 return urllib.request.urlopen(urllib.request.Request(url,headers={'User-Agent':'Mozilla/5.0'}),timeout=35).read()
def grab(a):
 meta=json.loads(get('https://api.polyhaven.com/files/'+a))
 rows=[]
 for kind in ['Diffuse','nor_gl','Rough']:
  data=meta[kind]['1k']['jpg'];body=get(data['url']); assert hashlib.md5(body).hexdigest()==data['md5']
  name=a+'_'+kind+'.jpg';file=root/name;file.write_bytes(body)
  with Image.open(file) as im:im.verify()
  rows.append(dict(file=name,source=data['url'],asset_page='https://polyhaven.com/a/'+a,license='CC0 1.0',md5=data['md5'],sha256=hashlib.sha256(body).hexdigest()))
 return rows
with concurrent.futures.ThreadPoolExecutor(max_workers=3) as ex: results=list(ex.map(grab,assets))
pathlib.Path('assets/licenses/frontiers/architecture-textures.json').write_text(json.dumps(sum(results,[]),indent=2))
print('Verified maps',len(sum(results,[])))
