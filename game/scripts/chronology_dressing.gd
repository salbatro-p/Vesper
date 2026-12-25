extends RefCounted
## CC0 production meshes processed in Blender to shared-material LODs.
## Source, checksums, license and build script are kept with the project.
const Land=preload("res://scripts/chronology_landscape.gd")
const FAMILIES={
 "bronze_whale_statue":"bronze_whale_statue","wooden_bookshelf_worn":"wooden_bookshelf_worn","rock_face_01":"rock_face_01",
 "pipe_run":"modular_industrial_pipes_01","pipe_bend":"modular_industrial_pipes_01","pipe_valve":"modular_industrial_pipes_01",
 "weathered_boulder":"boulder_01","ancient_roots":"root_cluster_01",
 "fort_gate":"modular_fort_01","fort_tower":"modular_fort_01","fort_walkway":"modular_fort_01","fort_wall":"modular_fort_01",
 "factory_blank":"modular_factory_facade","factory_window":"modular_factory_facade","factory_tall":"modular_factory_facade","factory_cornice":"modular_factory_facade","factory_dado":"modular_factory_facade",
 "fern_0":"fern_02","fern_1":"fern_02","fern_2":"fern_02","fern_3":"fern_02","power_console":"power_box_01"
}
const NEED={
 "clockwork":["modular_industrial_pipes_01","boulder_01","modular_factory_facade","power_box_01"],
 "verdant":["root_cluster_01","boulder_01","fern_02"],
 "cairn":["modular_fort_01","boulder_01"],
 "tide":["modular_industrial_pipes_01","boulder_01","power_box_01","bronze_whale_statue"],
 "mirage":["modular_fort_01","boulder_01","wooden_bookshelf_worn"],
 "astral":["boulder_01","modular_industrial_pipes_01","power_box_01","rock_face_01"],
 "stormworks":["modular_industrial_pipes_01","modular_factory_facade","power_box_01","boulder_01"],
 "silva":["root_cluster_01","boulder_01","fern_02"],
 "embervault":["modular_fort_01","rock_face_01","boulder_01"]
}
const P12_FAMILIES=["bronze_whale_statue","wooden_bookshelf_worn","rock_face_01"]
const NEW_FAMILIES=["modular_factory_facade","fern_02","power_box_01"]
var cache:Dictionary={}
var foliage_batches:=0
var foliage_instances:=0
var warm:Dictionary={}
var ready_families:Dictionary={}
var failures:Dictionary={}
var placements:Array[Dictionary]=[]
var max_parse_us:=0
var requests:=0
var cache_clock:=0.0
var last_seen:Dictionary={}
var evictions:=0
var peak_families:=0
const EVICT_AFTER:=16.0
func advance(dt:float,active_id:String)->void:
 cache_clock+=dt
 if not active_id.is_empty():
  for family in NEED[active_id]:last_seen[family]=cache_clock
 for family in ready_families.keys():
  if cache_clock-float(last_seen.get(family,-1000.0))<=EVICT_AFTER:continue
  for slug in FAMILIES:
   if FAMILIES[slug]==family:cache.erase(slug)
  ready_families.erase(family);evictions+=1

func request(id:String)->void:
 for family in NEED[id]:
  last_seen[family]=cache_clock
  if ready_families.has(family) or warm.has(family) or failures.has(family):continue
  var path=("res://assets/models/p12b/" if family in P12_FAMILIES else "res://assets/models/p10b/" if family in NEW_FAMILIES else "res://assets/models/p10/")+family+"-kit.glb"
  if ResourceLoader.load_threaded_request(path,"PackedScene",false)==OK:warm[family]=path;requests+=1
  else:failures[family]="request failed";push_error("P10 model preload failed "+family)
func poll()->void:
 for family in warm.keys():
  var path:String=warm[family]
  var status=ResourceLoader.load_threaded_get_status(path)
  if status==ResourceLoader.THREAD_LOAD_LOADED:
   var start=Time.get_ticks_usec();var scene=ResourceLoader.load_threaded_get(path) as PackedScene
   if scene:
    var root=scene.instantiate();_collect(root,Transform3D.IDENTITY);root.free()
    var valid=true
    for slug in FAMILIES:
     if FAMILIES[slug]!=family:continue
     if not cache.has(slug) or cache[slug].size()!=3:valid=false
    if valid:ready_families[family]=true;peak_families=maxi(peak_families,ready_families.size())
    else:failures[family]="missing LOD";push_error("P10 missing imported LOD "+family)
   else:failures[family]="invalid PackedScene"
   warm.erase(family);max_parse_us=maxi(max_parse_us,Time.get_ticks_usec()-start);break
  if status==ResourceLoader.THREAD_LOAD_FAILED:
   failures[family]="load failed";warm.erase(family);push_error("P10 art load failed "+family);break
func _collect(n:Node,xf:Transform3D)->void:
 var local=xf
 if n is Node3D:local=xf*n.transform
 if n is MeshInstance3D and n.mesh:
  var title=String(n.name)
  var idx=title.rfind("_LOD")
  if idx>=0:
   var slug=title.substr(0,idx);var lod=int(title.substr(idx+4))
   if FAMILIES.has(slug) and lod in [0,1,2]:
    if not cache.has(slug):cache[slug]={}
    if slug.begins_with("fern_"):
     for i in range(n.mesh.get_surface_count()):
      var mat=n.mesh.surface_get_material(i)
      if mat is StandardMaterial3D:mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR;mat.alpha_scissor_threshold=.36;mat.cull_mode=BaseMaterial3D.CULL_DISABLED
    cache[slug][lod]={"mesh":n.mesh,"transform":local}
 for child in n.get_children():_collect(child,local)
func ready(id:String)->bool:
 for family in NEED[id]:
  if not ready_families.has(family):return false
 return true
func drain()->void:
 for f in warm.keys():
  if ResourceLoader.load_threaded_get_status(warm[f]) in [ResourceLoader.THREAD_LOAD_LOADED,ResourceLoader.THREAD_LOAD_IN_PROGRESS]:ResourceLoader.load_threaded_get(warm[f])
 warm.clear()
func clear_placements()->void:placements.clear();foliage_instances=0;foliage_batches=0
func place(parent:Node3D,id:String,slug:String,p:Vector3,height0:float,yaw:float=0.0,solid:bool=true,ground_relative:bool=true)->Node3D:
 if not cache.has(slug) or cache[slug].size()!=3:return null
 var variants:Dictionary=cache[slug];var a=variants[0]
 var bounds:AABB=a.transform*a.mesh.get_aabb()
 var scale0=height0/maxf(.01,bounds.size.y)
 var body:Node3D=StaticBody3D.new() if solid else Node3D.new()
 body.name=slug;body.position=Land.point(id,p) if ground_relative else p;body.rotation.y=yaw;body.scale=Vector3.ONE*scale0;parent.add_child(body)
 # Source exported bottom-centered. Shared LOD transforms and collision use one pivot.
 for j in range(3):
  var m=MeshInstance3D.new();m.name="Visual_LOD"+str(j);m.mesh=variants[j].mesh;m.transform=variants[j].transform
  var near=13.0 if slug in ["weathered_boulder","ancient_roots"] else 22.0
  var mid=32.0 if slug in ["weathered_boulder","ancient_roots"] else 49.0
  m.visibility_range_begin=[0.0,near,mid][j];m.visibility_range_end=[near,mid,125.0][j]
  m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if j<2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  body.add_child(m)
 if solid:
  # High-detail scanned roots/boulder use thousands of triangles, while
  # architecture preserves exact source arch opening and stairs.
  var lod=1 if slug in ["weathered_boulder","ancient_roots"] else 0
  var col=CollisionShape3D.new();col.name="MatchedCollision";col.shape=variants[lod].mesh.create_trimesh_shape();col.shape.backface_collision=true;col.transform=variants[lod].transform;body.add_child(col)
 placements.append({"slug":slug,"node":body,"height":height0,"solid":solid})
 return body

func pipe_riser(parent:Node3D,id:String,at:Vector3,yaw:float)->void:
 var base=Land.point(id,at);var rot=Basis(Vector3.UP,yaw)
 # 2.5x common scale. Actual valve outlet center is (-.030,.379,-.051)
 # in normalized Godot coordinates, so translate it into the run axis.
 place(parent,id,"pipe_valve",base+rot*Vector3(.075,0,.1275),.9471,yaw,true,false)
 place(parent,id,"pipe_run",base+Vector3.UP*.932,4.8866,yaw,true,false)
 place(parent,id,"pipe_bend",base+Vector3.UP*5.805+rot*Vector3(-.4902,0,0),3.2860,yaw,true,false)

## Foliage: deterministic visible clusters, no tiny colliders on soft fronds.
## Spatial batches limit LOD/culling to actual 18m vegetation sections.
func fern_meadow(parent:Node3D,id:String)->void:
 var rng=RandomNumberGenerator.new();rng.seed=719032
 for side in [-1,1]:
  for section in range(3):
   var grouped:Dictionary={}
   for i in range(40):
    var x=side*rng.randf_range(5.6,25.8);var z=5.0+section*16.0+rng.randf_range(0,15.0)
    var dist=Land.corridor(id,x,z)
    if dist<2.9 or dist>16.0:continue
    var dx=Land.height(id,x+.3,z)-Land.height(id,x-.3,z)
    var dz=Land.height(id,x,z+.3)-Land.height(id,x,z-.3)
    if Vector2(dx,dz).length()>.54:continue
    var slug="fern_"+str(rng.randi_range(0,3));var a=cache[slug][0];var bounds:AABB=a.transform*a.mesh.get_aabb()
    var scale0=rng.randf_range(.35,.78)/maxf(bounds.size.y,.01)
    var tr=Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*scale0),Land.point(id,Vector3(x,-.02,z)))
    if not grouped.has(slug):grouped[slug]=[]
    grouped[slug].append(tr);foliage_instances+=1
   for slug in grouped:
    var transforms:Array=grouped[slug]
    for j in range(3):
     var variant=cache[slug][j];var mm=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=variant.mesh;mm.instance_count=transforms.size()
     for i in range(transforms.size()):mm.set_instance_transform(i,transforms[i]*variant.transform)
     var node=MultiMeshInstance3D.new();node.multimesh=mm;node.name="Ferns_%d_%d_%s_LOD%d"%[side,section,slug,j]
     node.visibility_range_begin=[0.0,16.0,35.0][j];node.visibility_range_end=[16.0,35.0,70.0][j]
     node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if j==0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
     parent.add_child(node);foliage_batches+=1
