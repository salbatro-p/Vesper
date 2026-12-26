extends SceneTree
## Explicit geometry fixture (not a playthrough). Native collision, furniture
## support, and exact baked mesh data across all three second-act worlds.
const Data=preload("res://scripts/chronology_data.gd")
const Land=preload("res://scripts/chronology_landscape.gd")
const Reach=preload("res://scripts/chronology_reach.gd")
var n:=0
var passed:=0
var g:Node
var p:Node
var r:Node
func _initialize():call_deferred("run")
func ticks(k:int)->void:
 for i in range(k):await physics_frame
func ck(s:String,v:bool)->void:
 n+=1
 if v:passed+=1
 print(("PASS " if v else "FAIL ")+s)
func collect(node:Node,key:String,list:Array)->void:
 if node.has_meta(key):list.append(node)
 for ch in node.get_children():collect(ch,key,list)
func bodies(node:Node,list:Array[RID])->void:
 if node is CollisionObject3D:list.append(node.get_rid())
 for ch in node.get_children():bodies(ch,list)
func run()->void:
 g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame;g.start_game(false);await ticks(30);p=g.player;r=g.world.frontiers.realms
 p.position=Vector3(66,1,80);await ticks(220)
 var ray_count=0;var prop_count=0;var ramp_count=0
 for d in Data.SECOND_REALMS:
  var gate_at=Data.gate_pos(d)
  p.set_physics_process(false);p.position=Vector3(gate_at.x,Reach.ground_height(gate_at.x,gate_at.z-5.0)+.25,gate_at.z-5.0);p.velocity=Vector3.ZERO
  await ticks(280);p.set_physics_process(true);await ticks(6)
  r.dressing.request(d.id)
  for j in range(20):
   r.dressing.poll();await ticks(45)
   if r.dressing.ready(d.id):break
  r._enter(d)
  while r.building_realm:await process_frame
  await ticks(6)
  var scene=r.realm_root
  var exclude:Array[RID]=[p.get_rid()]
  bodies(scene,exclude);exclude.erase(r.terrain_record.root.get_rid())
  for a in r.actors:exclude.append(a.get_rid())
  var max_err=0.0;var missing=0
  for z in range(4,int(d.extent.y)-2,6):
   for x in [-22.4,-10.1,-.5,0.,8.3,21.7]:
    var at=r.ORIGIN+Vector3(x,50,z)
    var hit=p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at,at-Vector3.UP*65,1,exclude))
    ray_count+=1
    if hit.is_empty():missing+=1
    else:max_err=maxf(max_err,absf(hit.position.y-Land.mesh_height(d.id,x,z)))
  ck(d.id+" actual baked terrain ray match < 1 mm: "+str(max_err),missing==0 and max_err<.001)
  var ramps:Array=[];collect(scene,"second_art_ramp",ramps);var bad=0
  for ramp in ramps:
   var v=ramp.get_meta("second_art_ramp");ramp_count+=1
   print("P17_RAMP ",d.id," ",v)
   if v.grade>.54 or v.lip>.22:bad+=1
  ck(d.id+" six surveyed feasible ramps",ramps.size()==6 and bad==0)
  var details:Array=[];collect(scene,"field_art",details);var support_errors=0
  for obj in details:
   prop_count+=1
   if obj.has_meta("supported_by"):
    var expected=obj.get_node_or_null(obj.get_meta("supported_by"))
    var hit=p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(obj.global_position+Vector3.UP*.07,obj.global_position-Vector3.UP*.20,1))
    if hit.is_empty() or hit.collider!=expected or absf(hit.position.y-obj.global_position.y)>.08:
     support_errors+=1;print("P17_SUPPORT_ERROR ",d.id," ",obj.name," ",hit)
   elif obj.get_meta("field_art_solid",false):
    var hit=p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(obj.global_position+Vector3.UP*.07,obj.global_position-Vector3.UP*.4,1,[obj.get_rid()]))
    if hit.is_empty() or absf(hit.position.y-obj.global_position.y)>.12:
     support_errors+=1;print("P17_FLOOR_ERROR ",d.id," ",obj.name," ",hit)
  ck(d.id+" real support for "+str(details.size())+" detail objects",details.size()>=12 and support_errors==0)
  r._leave(true);await ticks(10)
 print("P22_SECOND_GEOMETRY_GATE ",passed,"/",n," rays=",ray_count," ramps=",ramp_count," props=",prop_count)
 g.queue_free();await process_frame;await process_frame;quit(n-passed)
