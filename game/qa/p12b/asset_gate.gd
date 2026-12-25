extends SceneTree
const Dress=preload("res://scripts/chronology_dressing.gd")
const Land=preload("res://scripts/chronology_landscape.gd")
var n:=0;var passed:=0
func _initialize():call_deferred("run")
func ck(s:String,v:bool):
 n+=1
 if v:passed+=1
 print(("PASS " if v else "FAIL ")+s)
func tri(mesh:Mesh)->int:
 var count=0
 for i in range(mesh.get_surface_count()):
  var a=mesh.surface_get_arrays(i);count+=a[Mesh.ARRAY_INDEX].size()/3 if a[Mesh.ARRAY_INDEX] else a[Mesh.ARRAY_VERTEX].size()/3
 return count
func run():
 var d=Dress.new()
 for id in ["tide","mirage","astral"]:d.request(id)
 for i in range(6000):
  d.poll()
  if d.ready("tide") and d.ready("mirage") and d.ready("astral"):break
  await process_frame
 ck("three actual threaded art kits, no failures",d.ready("tide") and d.ready("mirage") and d.ready("astral") and d.failures.is_empty())
 var holder=Node3D.new();root.add_child(holder)
 for slug in ["bronze_whale_statue","wooden_bookshelf_worn","rock_face_01"]:
  var a=d.cache[slug];var counts=[tri(a[0].mesh),tri(a[1].mesh),tri(a[2].mesh)]
  ck(slug+" LOD chain",counts[0]>=counts[1] and counts[1]>=counts[2] and counts[2]>0 and counts[0]>counts[2])
  var valid=true
  for j in range(3):
   for k in range(a[j].mesh.get_surface_count()):
    var ar=a[j].mesh.surface_get_arrays(k);var mat=a[j].mesh.surface_get_material(k)
    valid=valid and ar[Mesh.ARRAY_TEX_UV]!=null and not ar[Mesh.ARRAY_TEX_UV].is_empty() and mat is StandardMaterial3D and mat.albedo_texture!=null and mat.normal_enabled and mat.normal_texture!=null
  ck(slug+" UV and actual PBR maps on each LOD",valid)
  var node=d.place(holder,"mirage",slug,Vector3(0,0,0),2.2,0.,true,false)
  ck(slug+" real mesh collision and LOD children",node.has_node("MatchedCollision") and node.has_node("Visual_LOD0") and node.has_node("Visual_LOD1") and node.has_node("Visual_LOD2"))
  print("P12B_NATIVE_LOD ",slug," ",counts)
  node.queue_free();await process_frame
 var families=["damp_beach_sand","cobblestone_floor_04","seaworn_sandstone_brick","weathered_planks","sand_01","red_sandstone_pavement","large_sandstone_blocks","snow_01","snow_03","marble_cliff_01"]
 for slug in families:
  for suffix in ["Diffuse","nor_gl","Rough"]:
   var ref="res://assets/textures/p12b/"+slug+"/"+suffix+".jpg"
   var t=load(ref)
   var sidecar=FileAccess.get_file_as_string(ref+".import")
   ck(slug+" "+suffix+" 1K compressed + mipmaps",t is CompressedTexture2D and t.get_width()==1024 and t.get_height()==1024 and "compress/mode=2" in sidecar and "mipmaps/generate=true" in sidecar and "etc2" in sidecar)
 print("P12B_ASSET_GATE ",passed,"/",n)
 d.drain();holder.queue_free();await process_frame;quit(n-passed)
