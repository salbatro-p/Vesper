extends SceneTree
const Art=preload("res://scripts/field_art.gd")
const Data=preload("res://scripts/chronology_data.gd")
const Map=preload("res://scripts/frontier_map.gd")
var n:=0;var passed:=0
var game:Node
func _initialize():call_deferred("run")
func ck(s:String,v:bool):
 n+=1
 if v:passed+=1
 print(("PASS " if v else "FAIL ")+s)
func ticks(k:int):
 for i in range(k):await physics_frame
func tri(mesh:Mesh)->int:
 var count=0
 for i in range(mesh.get_surface_count()):
  var a=mesh.surface_get_arrays(i);count+=a[Mesh.ARRAY_INDEX].size()/3 if a[Mesh.ARRAY_INDEX] else a[Mesh.ARRAY_VERTEX].size()/3
 return count
func art_nodes(node:Node,out:Array)->void:
 if node.has_meta("field_art"):out.append(node)
 for ch in node.get_children():art_nodes(ch,out)
func check_group(g:Node,title:String)->void:
 var items:Array=[];art_nodes(g,items)
 ck(title+" actual art populated",items.size()>=4)
 var solid_count=0;var support_count=0;var bad=0
 for item in items:
  if item.get_meta("field_art_solid"):
   solid_count+=1
   if not item.has_node("MatchedCollision") or not item is StaticBody3D:bad+=1
  if item.has_meta("supported_by"):
   support_count+=1
   var support=item.get_node_or_null(item.get_meta("supported_by"))
   var space=item.get_world_3d().direct_space_state
   var q=PhysicsRayQueryParameters3D.create(item.global_position+Vector3.UP*.12,item.global_position-Vector3.UP*.22,1)
   var hit=space.intersect_ray(q)
   var error=absf((hit.position as Vector3).y-item.global_position.y) if not hit.is_empty() else INF
   print("MESH_SUPPORT ",item.name," ",item.global_position," collider=",hit.get("collider")," error=",error)
   if hit.is_empty() or hit.collider!=support or error>.075:bad+=1
 ck(title+" physical furniture + mesh support",solid_count>0 and support_count>0 and bad==0)
 print("FIELD_GROUP ",title," count=",items.size()," solids=",solid_count," support=",support_count," bad=",bad)
func load_art()->void:
 var art=Art.new()
 for slug in Art.ASSETS:
  ck(slug+" loads native",art.ensure(slug))
  if not art.kits.has(slug):continue
  var a=art.kits[slug].variants
  var counts=[tri(a[0].mesh),tri(a[1].mesh),tri(a[2].mesh)]
  ck(slug+" true 3 LODs",counts[0]>=counts[1] and counts[1]>=counts[2] and counts[2]>0 and counts[0]>counts[2])
  var ok=true
  for j in range(3):
   var mapped=0
   for k in range(a[j].mesh.get_surface_count()):
    var m=a[j].mesh.surface_get_material(k);var ar=a[j].mesh.surface_get_arrays(k)
    if m is StandardMaterial3D and m.albedo_texture and m.normal_texture and m.normal_enabled and ar[Mesh.ARRAY_TEX_UV] and not ar[Mesh.ARRAY_TEX_UV].is_empty():mapped+=1
   ok=ok and mapped>0
  ck(slug+" native PBR UV across LODs",ok)
  print("FIELD_LOD ",slug," counts=",counts," meters=",art.kits[slug].bounds.size)
 var files=DirAccess.get_files_at("res://assets/models/p12b2")
 var texture_count=0;var texture_ok=true
 for f in files:
  if not (f.ends_with(".jpg.import") or f.ends_with(".png.import")):continue
  var meta=FileAccess.get_file_as_string("res://assets/models/p12b2/"+f);texture_count+=1
  texture_ok=texture_ok and "compress/mode=2" in meta and "mipmaps/generate=true" in meta and "path.etc2" in meta
 ck("all "+str(texture_count)+" extracted PBR textures native ETC2/S3TC compressed mipmapped",texture_count>=20 and texture_ok)
func run():
 load_art()
 game=load("res://scenes/Main.tscn").instantiate();root.add_child(game);await process_frame;await ticks(5)
 var w=game.world
 check_group(w.get_node("QuayLivingStations"),"main Quay")
 check_group(w.get_node("BreakwaterServiceCorners"),"Surge")
 var b0=w.get_node("QuayLivingStations/DispatchCircuit/RelayStatus_0").get_child(0).material_override
 var b1=w.get_node("QuayLivingStations/DispatchCircuit/RelayStatus_1").get_child(0).material_override
 ck("dispatch board begins with true disconnected circuit",b0.albedo_color.r>.7 and b1.albedo_color.r>.7)
 w.restore_relays([true,false,false])
 ck("dispatch board reflects real restored relay state, not static mockup",b0.albedo_color.is_equal_approx(w.CYAN) and b1.albedo_color.r>.7 and w.connected==[true,false,false])
 game.start_rift();await ticks(5)
 check_group(w.get_node("RiftRefugeStation"),"Rift")
 print("FIELD_MEM_RESOURCE_COUNT ",w.field_art.kits.size()," support_cache=",w.field_art.support_cache.size()," load_us=",w.field_art.load_us)
 print("P12B2_FIELD_GATE ",passed,"/",n)
 game.queue_free();await process_frame;quit(n-passed)
