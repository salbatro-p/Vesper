extends SceneTree
const Land=preload("res://scripts/chronology_landscape.gd")
const Dress=preload("res://scripts/chronology_dressing.gd")
var count:=0
var passed:=0
func _initialize()->void:call_deferred("run")
func ck(s:String,v:bool)->void:
 count+=1
 if v:passed+=1
 print(("PASS " if v else "FAIL ")+s)
func ticks(k:int)->void:
 for i in range(k):await physics_frame
func triangles(m:Mesh)->int:
 var total=0
 for i in range(m.get_surface_count()):
  var a=m.surface_get_arrays(i);var indices:PackedInt32Array=a[Mesh.ARRAY_INDEX]
  total+=int(indices.size()/3) if indices.size()>0 else int(a[Mesh.ARRAY_VERTEX].size()/3)
 return total
func run()->void:
 var parent=Node3D.new();root.add_child(parent)
 var all_samples=0;var max_error=0.0
 for id in ["clockwork","verdant","cairn"]:
  var terrain=Land.build(id,parent);await ticks(4)
  var mesh:Mesh=terrain.visual.mesh;var bounds=mesh.get_aabb()
  ck(id+" actual non-flat terrain relief",bounds.size.y>5.0 and triangles(mesh)==7192)
  ck(id+" exact baked render/collision triangle count",terrain.collision.shape.get_faces().size()==7192*3)
  ck(id+" terrain has native PBR shader and texture resources",terrain.visual.material_override is ShaderMaterial and terrain.visual.material_override.get_shader_parameter("ground_albedo") is Texture2D and terrain.visual.material_override.get_shader_parameter("path_normal") is Texture2D)
  var own_samples=0;var own_max=0.0;var miss=0
  var space=parent.get_world_3d().direct_space_state
  for x in range(-25,26,5):
   for z in range(2,55,4):
    var ray=PhysicsRayQueryParameters3D.create(Vector3(x,16,z),Vector3(x,-10,z),1)
    var hit=space.intersect_ray(ray)
    if hit.is_empty() or hit.collider!=terrain.root:miss+=1;continue
    var err=absf(hit.position.y-Land.height(id,x,z));own_max=maxf(err,own_max);own_samples+=1
  max_error=maxf(max_error,own_max);all_samples+=own_samples
  ck(id+" raycast terrain matches exact sampled surface",miss==0 and own_max<.025)
  ck(id+" critical central route remains walkable flat",absf(Land.height(id,0,21))<.02 and absf(Land.height(id,0,3.5))<.02 and absf(Land.height(id,0,47.5))<.02)
  print("TERRAIN ",id," samples=",own_samples," misses=",miss," max_error=",own_max," bounds=",bounds)
  terrain.root.queue_free();await ticks(3)
 var d=Dress.new()
 for id in ["clockwork","verdant","cairn"]:d.request(id)
 for i in range(4000):
  d.poll()
  if d.ready("clockwork") and d.ready("verdant") and d.ready("cairn"):break
  await process_frame
 ck("seven runtime families ready, no source fallback",d.ready_families.size()==7 and d.failures.is_empty() and d.cache.size()==19)
 for slug in d.cache.keys():
  var a=d.cache[slug]
  var counts=[triangles(a[0].mesh),triangles(a[1].mesh),triangles(a[2].mesh)]
  ck(slug+" three nonincreasing actual native LOD meshes (tiny trim exempt)",counts[0]>=counts[1] and counts[1]>=counts[2] and counts[2]>0 and (counts[0]>counts[2] or counts[0]<32))
  var materials=0;var uv_ok=true
  for i in range(a[0].mesh.get_surface_count()):
   var mat=a[0].mesh.surface_get_material(i)
   if mat is StandardMaterial3D and mat.albedo_texture and mat.normal_enabled and mat.normal_texture:materials+=1
   var arr=a[0].mesh.surface_get_arrays(i)
   if arr[Mesh.ARRAY_TEX_UV]==null or arr[Mesh.ARRAY_TEX_UV].is_empty():uv_ok=false
  ck(slug+" licensed actual textured native geometry",materials>0 and uv_ok)
  print("ASSET ",slug," triangles=",counts," textured_surfaces=",materials)
 var gate=d.place(parent,"cairn","fort_gate",Vector3(0,0,0),5.5,0.0,true);await ticks(4)
 ck("fort gate has native collider + three LODs",is_instance_valid(gate) and gate.has_node("MatchedCollision") and gate.has_node("Visual_LOD2"))
 if is_instance_valid(gate):
  var space=parent.get_world_3d().direct_space_state
  var ray=PhysicsRayQueryParameters3D.create(Vector3(-4,1.2,0),Vector3(4,1.2,0),1)
  var hit=space.intersect_ray(ray)
  ck("fort arch central opening is not blocked by box collider",hit.is_empty())
  var p2=PhysicsRayQueryParameters3D.create(Vector3(-4,4.4,0),Vector3(4,4.4,0),1)
  ck("fort arch upper structure retains collision",not space.intersect_ray(p2).is_empty())
 print("P10B_LANDSCAPE_GATE ",passed,"/",count," terrain_samples=",all_samples," max_error=",max_error," requests=",d.requests," max_parse_us=",d.max_parse_us)
 d.drain();parent.queue_free();await process_frame;quit(count-passed)
