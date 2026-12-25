extends SceneTree
## Natural no-power free exploration on marked main route. Does not stand in
## optional hazards, does not write actor or player transforms, keeps original failed
## unarmed hazard-dwell gate intact.
const M=preload("res://scripts/frontier_map.gd")
var g:Node
var p:Node
var f:Node
var moved:=0.0
var cache_samples:Array=[]
func _initialize()->void:call_deferred("run")
func ticks(n:int)->void:
 for i in range(n):await physics_frame
func walk(x:float,z:float)->bool:
 for i in range(160):
  var d=Vector2(x-p.position.x,z-p.position.z)
  if d.length()<1.3:p.move_touch=Vector2.ZERO;return true
  var dir=Vector3(d.x,0,d.y).normalized()
  p.turn(Vector2(-wrapf(atan2(-dir.x,-dir.z)-p.look_yaw,-PI,PI)/p.sensitivity,p.look_pitch/p.sensitivity))
  var prev=p.position
  p.move_touch=Vector2(0,.99);await ticks(8)
  moved+=prev.distance_to(p.position)
 p.move_touch=Vector2.ZERO;print("NO POWER BLOCK ",x," ",z," actual=",p.position);return false
func run()->void:
 g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame;g.start_game(false);await ticks(30);p=g.player;f=g.world.frontiers
 var ok=true
 for pt in [Vector2(3,35),Vector2(3,43),Vector2(11,43),Vector2(11,65),Vector2(33,65),Vector2(48,65),Vector2(50,80),Vector2(65,80),Vector2(87,M.route_z(87))]:
  if not await walk(pt.x,pt.y):ok=false;break
 if ok:
  for x in range(99,538,11):
   if not await walk(x,M.route_z(x)):ok=false;break
 if ok:ok=await walk(537,M.route_z(537))
 var forward_ok=ok
 var far_keys=f.combat.resources.keys()
 cache_samples.append({"at":"Crown","keys":far_keys,"evicted":f.combat.evicted_models})
 if ok:
  for x in range(526,86,-11):
   if not await walk(x,M.route_z(x)):ok=false;break
 cache_samples.append({"at":"Ion return","keys":f.combat.resources.keys(),"evicted":f.combat.evicted_models})
 print("CACHE_ROUTE ",JSON.stringify({"forward":forward_ok,"return":ok,"samples":cache_samples,"peak":f.combat.peak_resident_models,"unique_catalog":f.combat.load_plan.size(),"evictions":f.combat.evicted_models,"distance":moved,"falls":f.spawn_falls,"hp":f.hp}))
 print("UNARMED_SAFE_ROUTE ",ok," distance=",moved," player=",p.position," health=",f.hp," falls_or_defeats=",f.spawn_falls," powers_hit=",f.combat.player_hits," visited=",f.visits.size())
 ok=ok and p.position.x<100 and f.visits.size()==3 and f.combat.evicted_models>0 and f.combat.peak_resident_models<f.combat.load_plan.size() and f.combat.player_hits==0 and f.spawn_falls==0
 g.queue_free();await process_frame;await process_frame;quit(0 if ok else 1)
