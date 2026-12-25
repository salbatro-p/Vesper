import urllib.request,json,hashlib,pathlib,concurrent.futures
root=pathlib.Path.cwd()
ids=['cobblestone_floor_04','weathered_planks','damp_beach_sand','sand_01','red_sandstone_pavement','large_sandstone_blocks','snow_01','snow_03','marble_cliff_01','seaworn_sandstone_brick']
catalog=json.load(open('/tmp/vesper-textures.json'))
def fetch(url): 
 req=urllib.request.Request(url,headers={'User-Agent':'VESPER asset production/1.0'})
 with urllib.request.urlopen(req,timeout=45) as res:return res.read()
def acquire(name):
 j=json.loads(fetch('https://api.polyhaven.com/files/'+name))
 print(name,list(j),flush=True)
 out=root/'assets/textures/p12b'/name;out.mkdir(parents=True,exist_ok=True)
 record={'license':'CC0-1.0','license_url':'https://polyhaven.com/license','asset_url':'https://polyhaven.com/a/'+name,'publisher_metadata':catalog[name],'files':{}}
 for suffix,keys in [('Diffuse',['diff','Diffuse']),('nor_gl',['nor_gl']),('Rough',['rough','Rough'])]:
  key=next(k for k in keys if k in j)
  f=j[key]['1k']['jpg'];data=fetch(f['url'])
  assert hashlib.md5(data).hexdigest()==f['md5'],(name,key)
  path=out/(suffix+'.jpg');path.write_bytes(data)
  record['files'][str(path.relative_to(root))]={'url':f['url'],'md5':f['md5'],'sha256':hashlib.sha256(data).hexdigest(),'size':len(data)}
 return name,record
records={}
with concurrent.futures.ThreadPoolExecutor(max_workers=5) as ex:
 for f in concurrent.futures.as_completed([ex.submit(acquire,n) for n in ids]):
  try:k,v=f.result();records[k]=v;print('VERIFIED',k,flush=True)
  except Exception as e:print('FAIL',repr(e),flush=True)
  (root/'source_assets/p12b/SOURCE_MANIFEST.json').write_text(json.dumps(records,indent=2))
