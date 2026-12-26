extends SceneTree
# Geometry fixture only; ordinary input is validated separately.
const Data=preload("res://scripts/chronology_data.gd")
const Land=preload("res://scripts/chronology_landscape.gd")
const Reach=preload("res://scripts/chronology_reach.gd")
var g:Node
var p:Node
var r:Node
var n:=0
var passed:=0
func _initialize():call_deferred("run")
func ck(s:String,v:bool):
 n+=1
 if v:passed+=1
 print(("PASS " if v else "FAIL ")+s)
func ticks(k:int):
 for i in range(k):await physics_frame
func bodies(node:Node,list:Array[RID]):
 if node is CollisionObject3D:list.append(node.get_rid())
 for c in node.get_children():bodies(c,list)
func run():
 g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame;g.start_game(false);await ticks(30);p=g.player;r=g.world.frontiers.realms
 p.position=Vector3(66,1,80);await ticks(220)
 var all_solids=0;var all_pads=0;var all_rays=0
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
  var mons=r.realm_root.get_node("P19Monuments")
  var colliders:Array[RID]=[];bodies(mons,colliders)
  var scene_bodies:Array[RID]=[];bodies(r.realm_root,scene_bodies);scene_bodies.append(p.get_rid())
  var bad=0;var pads=0;var max_error=0.;var minimum_x=INF
  for rec in r.second_act.monument_records:
   var obj=rec.node
   if not is_instance_valid(obj) or not obj is StaticBody3D or not obj.get_rid() in colliders:bad+=1;continue
   var mesh_box=AABB()
   for c in obj.get_children():
    if c is CollisionShape3D:
     var aabb=c.global_transform*c.shape.get_debug_mesh().get_aabb()
     minimum_x=minf(minimum_x,minf(absf(aabb.position.x-r.ORIGIN.x),absf(aabb.end.x-r.ORIGIN.x)))
   if not obj.has_meta("p19_ground"):continue
   pads+=1;var v=obj.get_meta("p19_ground");var exclude=scene_bodies.duplicate();exclude.erase(obj.get_rid())
   # Native rays test four corners of the actual authored foundation, not
   # just the analytic recorded coordinates. No changes to scene collisions.
   for corner in [Vector2(-1,-1),Vector2(-1,1),Vector2(1,-1),Vector2(1,1)]:
    var at=obj.global_position+Vector3(corner.x*(float(v.width)*.5-.15),0,corner.y*(float(v.length)*.5-.15))
    at.y=float(v.top)+.2
    var hit=p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at,at-Vector3.UP*.4,1,exclude))
    all_rays+=1
    if hit.is_empty() or hit.collider!=obj:bad+=1
    else:max_error=maxf(max_error,absf(hit.position.y-float(v.top)))
    var terrain=Land.mesh_height(d.id,at.x-r.ORIGIN.x,at.z-r.ORIGIN.z)
    if terrain<float(v.bottom)-.002 or terrain>float(v.top)+.002:bad+=1
  var batch_count=0;var detail_count=0
  for c in mons.get_children():
   if c is MultiMeshInstance3D:batch_count+=1;detail_count+=c.multimesh.instance_count
  ck(d.id+" six surveyed foundations, 24 native corner rays",pads==6 and bad==0 and max_error<.001)
  ck(d.id+" all real solids remain beyond original route band, min x %.2f"%minimum_x,minimum_x>=28.0 and colliders.size()>=30)
  ck(d.id+" six spatial detail batches",batch_count==6 and detail_count>=60)
  all_pads+=pads;all_solids+=colliders.size()
  print("MONUMENT_METRICS ",d.id," pads=",pads," native_colliders=",colliders.size()," detail_instances=",detail_count," corner_error=",max_error)
  r._leave(true);await ticks(12)
 print("P22_MONUMENT_GEOMETRY_GATE ",passed,"/",n," pads=",all_pads," colliders=",all_solids," rays=",all_rays)
 g.queue_free();await process_frame;await process_frame;quit(n-passed)
