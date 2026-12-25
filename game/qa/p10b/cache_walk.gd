extends SceneTree
const Map=preload("res://scripts/frontier_map.gd")
const Data=preload("res://scripts/chronology_data.gd")
var game:Node
var p:Node
var f:Node
var d:RefCounted
var n:=0
var passed:=0
var moved:=0.0
func _initialize()->void:call_deferred("run")
func ck(s:String,v:bool)->void:
 n+=1
 if v:passed+=1
 print(("PASS " if v else "FAIL ")+s)
func ticks(k:int)->void:
 for i in range(k):await physics_frame
func walk(x:float,z:float,tol:float=1.0)->bool:
 for j in range(440):
  var diff=Vector3(x-p.position.x,0,z-p.position.z)
  if diff.length()<tol:p.move_touch=Vector2.ZERO;await ticks(4);return true
  var before:Vector3=p.position;var v=diff.normalized()
  p.turn(Vector2(-wrapf(atan2(-v.x,-v.z)-p.look_yaw,-PI,PI)/p.sensitivity,p.look_pitch/p.sensitivity))
  p.move_touch=Vector2(0,.95);await ticks(8);moved+=before.distance_to(p.position)
 p.move_touch=Vector2.ZERO;print("BLOCKED ",Vector2(x,z)," actual=",p.position);return false
func run()->void:
 game=load("res://scenes/Main.tscn").instantiate();root.add_child(game);await process_frame;game.start_game(false);await ticks(30);p=game.player;f=game.world.frontiers;d=f.realms.dressing
 # geographic setup fixture only, then continuous real motor route
 p.position=Vector3(66,1,80);await ticks(160)
 p.position=Map.world_point(156,Map.south_route_z(156),.2);p.velocity=Vector3.ZERO;await ticks(300)
 ck("initial near-gate kit prefetch",d.ready("clockwork"))
 var ok=true
 for x in range(168,325,12):
  if not await walk(x,Map.south_route_z(x)):ok=false;break
 ck("ordinary motor crosses south ridge to second culture",ok and p.position.x>313)
 # Actual gameplay time at second gate; allow the spatial TTL to expire.
 await ticks(240)
 ck("verdant kit warms and shared boulder remains",d.ready("verdant") and d.ready_families.has("boulder_01"))
 ck("old industrial family evicted when not used",not d.ready_families.has("modular_industrial_pipes_01") and not d.ready_families.has("modular_factory_facade") and not d.ready_families.has("power_box_01") and d.evictions>=3)
 ck("no loading failures and bounded families",d.failures.is_empty() and d.ready_families.size()<=3)
 print("P10B_CACHE_WALK ",passed,"/",n," walk_m=",moved," clock=",d.cache_clock," evictions=",d.evictions," resident=",d.ready_families.keys()," peak=",d.peak_families)
 game.queue_free();await process_frame;await process_frame;quit(n-passed)
