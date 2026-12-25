import urllib.request,json,hashlib,pathlib,concurrent.futures
root=pathlib.Path.cwd();catalog=json.load(open('/tmp/vesper-models.json'))
def fetch(url):
 with urllib.request.urlopen(urllib.request.Request(url,headers={'User-Agent':'VESPER asset production/1.0'}),timeout=45) as res:return res.read()
def acquire(name):
 j=json.loads(fetch('https://api.polyhaven.com/files/'+name));o=j['gltf']['1k']['gltf'];fs={name+'.gltf':o,**o['include']}
 dest=root/'source_assets/p12b2'/name;dest.mkdir(exist_ok=True,parents=True)
 def one(item):
  k,f=item;assert f["size"]<35_000_000,(name,k,f["size"]);data=fetch(f['url']);assert hashlib.md5(data).hexdigest()==f['md5'];p=dest/k;p.parent.mkdir(exist_ok=True,parents=True);p.write_bytes(data)
  return k,{'url':f['url'],'md5':f['md5'],'sha256':hashlib.sha256(data).hexdigest(),'bytes':len(data)}
 with concurrent.futures.ThreadPoolExecutor(max_workers=5) as ex:rec=dict(ex.map(one,fs.items()))
 print('VERIFIED MODEL',name,len(rec),flush=True)
 return name,{'license':'CC0-1.0','license_url':'https://polyhaven.com/license','asset_url':'https://polyhaven.com/a/'+name,'publisher_metadata':catalog[name],'files':rec}
names=['industrial_storage_cart','barrel_03','book_encyclopedia_set_01','brass_diya_lantern','chinese_console_table','vintage_radio_transceiver','industrial_wall_sconce']
records={}
with concurrent.futures.ThreadPoolExecutor(max_workers=3) as ex:
 for f in concurrent.futures.as_completed([ex.submit(acquire,n) for n in names]):
  try:k,v=f.result();records[k]=v
  except Exception as e:print('FAILED',repr(e),flush=True)
  (root/'source_assets/p12b2/MODEL_SOURCE_MANIFEST.json').write_text(json.dumps(records,indent=2))
