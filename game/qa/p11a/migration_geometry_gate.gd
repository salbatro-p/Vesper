extends SceneTree
const Data=preload("res://scripts/chronology_data.gd")
const Land=preload("res://scripts/chronology_landscape.gd")
const Profile=preload("res://scripts/frontier_profile.gd")
var p:=0
var n:=0
func _initialize()->void:call_deferred("run")
func ck(s:String,ok:bool)->void:
 n+=1
 if ok:p+=1
 print(("PASS " if ok else "FAIL ")+s)
func run()->void:
 var cfg=ConfigFile.new();cfg.set_value("frontier","version",1);cfg.set_value("frontier","discovered",{})
 var anomalies={};var rewards={}
 for d in Data.LEGACY_REALMS:
  rewards[d.id]=true
  for id in d.req:anomalies[id]=true
 cfg.set_value("frontier","anomalies",anomalies);cfg.set_value("frontier","realm_rewards",rewards);cfg.set_value("frontier","concord","free")
 ck("isolated authentic legacy schema written",cfg.save(Profile.FILE)==OK)
 var prof=Profile.new();prof.load_profile()
 ck("legacy three rewards and existing covenant survive",prof.realm_rewards.size()==3 and prof.concord=="free")
 ck("previously earned choice not erased, but closure requires new worlds",not prof.world_story_complete() and not prof.select_concord("shelter",false))
 ck("cannot invent a missing world",not prof.complete_realm("not_real",false))
 for d in Data.EXTENDED_REALMS:ck(d.id+" prior archives and predecessor recognized",Data.eligible(d,prof.anomalies,prof.realm_rewards))
 var copy=Profile.new();copy.anomalies=anomalies.duplicate();ck("cannot grant extended without predecessor",not copy.complete_realm("tide",false))
 var sampled:=0
 var max_err:=0.0
 for d in Data.EXTENDED_REALMS:
  var m=load("res://assets/models/p10/terrain_"+d.id+".res") as ArrayMesh
  var col=load("res://assets/models/p10/terrain_"+d.id+"_collision.res") as ConcavePolygonShape3D
  var arr=m.surface_get_arrays(0);var expected=Land.arrays(d.id)
  var v:PackedVector3Array=arr[Mesh.ARRAY_VERTEX];var ids:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
  ck(d.id+" baked source and actual collider consistent",v==expected[Mesh.ARRAY_VERTEX] and ids==expected[Mesh.ARRAY_INDEX] and col.get_faces().size()==ids.size())
  var z={}
  for c in arr[Mesh.ARRAY_COLOR]:
   if c.b>.97:z[roundi(c.a*6)]=true
  ck(d.id+" distinct site pavement masks",z.size()>=d.sites.size()+2)
  var stage=Node3D.new();root.add_child(stage)
  var body=StaticBody3D.new();stage.add_child(body);var collision=CollisionShape3D.new();collision.shape=col;body.add_child(collision)
  await physics_frame;await physics_frame
  var ext=Data.extent(d.id);var ok=true
  for x in range(-int(ext.x)+3,int(ext.x)-2,6):
   for z0 in range(1,int(ext.y)-1,7):
    var hit=stage.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,40,z0),Vector3(x,-10,z0),1))
    sampled+=1
    if hit.is_empty():ok=false;continue
    var err=absf(hit.position.y-Land.height(d.id,x,z0));max_err=maxf(max_err,err)
    if err>.001:ok=false
  ck(d.id+" actual rays match native terrain at samples",ok)
  stage.queue_free();await process_frame;await physics_frame
  ck(d.id+" reward upgraded profile truth",prof.complete_realm(d.id,false))
 ck("all six truths preserve previous covenant and close story",prof.world_story_complete() and prof.concord=="free")
 ck("upgrade save round trip",prof.persist()==OK)
 var again=Profile.new();again.load_profile()
 ck("new save restores all six and prior covenant",again.realm_rewards.size()==6 and again.concord=="free" and again.world_story_complete())
 print("P11A_MIGRATION_GEOMETRY ",p,"/",n," rays=",sampled," max_error_m=",max_err)
 quit(n-p)
