extends SceneTree
## Ordinary input route from Quay to three array finale, no player/actor transform writes.
const Story=preload("res://scripts/frontier_story.gd")
const Map=preload("res://scripts/frontier_map.gd")
var g:Node
var p:Node
var f:Node
var c:Node
var n:=0
var passed:=0
var casts:=0
var distance_walked:=0.0
func _initialize()->void:call_deferred("run")
func ck(s:String,v:bool)->void:
 n+=1
 if v:passed+=1
 print(("PASS " if v else "FAIL ")+s)
func ticks(k:int)->void:
 for i in range(k):await physics_frame
func aim(at:Vector3)->void:
 var d=(at-p.camera.global_position).normalized()
 p.turn(Vector2(-wrapf(atan2(-d.x,-d.z)-p.look_yaw,-PI,PI)/p.sensitivity,-(asin(d.y)-p.look_pitch)/p.sensitivity))
func walk(x:float,z:float,tol:float=1.25)->bool:
 for i in range(250):
  var d=Vector2(x-p.position.x,z-p.position.z)
  if d.length()<tol:p.move_touch=Vector2.ZERO;await ticks(4);return true
  var before:Vector3=p.position
  aim(Vector3(x,p.camera.global_position.y,z));p.move_touch=Vector2(0,.91);await ticks(8)
  distance_walked+=p.position.distance_to(before)
 p.move_touch=Vector2.ZERO;print("WALK BLOCKED ",Vector2(x,z)," pos=",p.position);return false
func battle(id:String)->bool:
 for i in range(330):
  if f.profile.status(id)=="pending" or f.profile.owned(id):p.move_touch=Vector2.ZERO;return true
  var a=c.actors.get(id)
  if not is_instance_valid(a):await ticks(12);continue
  var at=a.position+Vector3.UP*a.stature*.55
  aim(at)
  var dist=p.position.distance_to(a.position)
  if dist>17:p.move_touch=Vector2(0,.75)
  elif dist<5:p.move_touch=Vector2(.28,-.55)
  else:p.move_touch=Vector2.ZERO
  await ticks(6)
  aim(a.position+Vector3.UP*a.stature*.55)
  var hit=p._ray(45.0)
  if p.power_cooldown<=0 and not hit.is_empty() and hit.collider==a:
   if casts%2==0:p.cast_arc()
   else:p.cast_shear()
   casts+=1
  await ticks(16)
 p.move_touch=Vector2.ZERO
 print("BATTLE FAILED ",id," state=",f.profile.status(id)," pos=",p.position)
 return false
func claim(id:String)->bool:
 var point:Vector3=f.profile.encounters[id].point
 # Approach using normal movement, don't step directly into the model.
 if not await walk(point.x,point.z,2.1):return false
 await ticks(20)
 aim(point+Vector3.UP*.2);await ticks(4)
 print("CLAIM ACTION ",c.interaction()," pos=",p.position," point=",point)
 var event=InputEventAction.new();event.action="listen";event.pressed=true;g.hud._input(event)
 await ticks(10)
 return f.profile.owned(id)
func road(to_x:float)->bool:
 var x=p.position.x
 if not await walk(x,Map.route_z(x),1.4):
  print("TREE/COVER DETOUR from ",p.position)
  var z0=p.position.z
  if await walk(x+6.0,z0,1.3):
   x=x+6.0
   if not await walk(x,Map.route_z(x),1.4):return false
  elif await walk(x-6.0,z0,1.3):
   x=x-6.0
   if not await walk(x,Map.route_z(x),1.4):return false
  else:return false
 var count=0
 while absf(x-to_x)>1.5 and count<50:
  count+=1
  x=move_toward(x,to_x,11)
  if not await walk(x,Map.route_z(x),1.4):return false
  # Optional encounters can be cleared by actual aim/fire; not a forced progression gate.
  var a=c.nearest_hostile(p.position)
  if is_instance_valid(a) and a.position.distance_to(p.position)<12 and f.hp<f.max_hp*.75:
   await battle(a.expedition_id)
 return true
func press_r()->void:
 var e=InputEventAction.new();e.action="listen";e.pressed=true;g.hud._input(e);await ticks(10)
func sync(id:String)->bool:
 var d=Story.relay(id)
 if not await walk(d.x-1.8,d.z,1.0):return false
 await ticks(20)
 if not f.mission.stations.has(id):return false
 var station=f.mission.stations[id].root
 aim(station.position+Vector3.UP*.92);await ticks(3)
 print("ARRAY ACTION ",id," ",c.interaction()," pos=",p.position)
 await press_r()
 return f.profile.relays.has(id)
func run()->void:
 g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame
 g.start_game(false);await ticks(30);p=g.player;f=g.world.frontiers;c=f.combat
 var path_ok=true
 for q in [Vector2(3,35),Vector2(3,43),Vector2(11,43),Vector2(11,65),Vector2(33,65),Vector2(48,65),Vector2(50,80),Vector2(65,80),Vector2(87,Map.route_z(87)),Vector2(103,Map.route_z(103)),Vector2(143,Map.route_z(143))]:
  if not await walk(q.x,q.y):path_ok=false;break
 ck("ordinary input reaches Foundry",path_ok and f.current_region==0)
 if not path_ok:quit(1);return
 ck("road to lab",await road(183))
 ck("Lab Remnant defeated in actual combat",await battle("lab_remnant"))
 if f.profile.status("lab_remnant")!="pending":quit(1);return
 ck("Lab Relay Cell recovered via interaction",await claim("lab_remnant"))
 # Ordinary movement, no placement or combat bypass. Approach lab from the south.
 ck("approach the lab from south",await walk(192,50,1.0))
 ck("walk through real lab entrance",await walk(192,40.8,.55))
 ck("cross real lab interior",await walk(192,36,.55))
 ck("return to mezzanine base",await walk(192,41.95,.35) and await walk(197.4,41.95,.35))
 ck("ascend real mezzanine ramp",await walk(197.4,36,.55))
 ck("upper floor reached",await walk(197.4,32.4,.55) and p.position.y>2.6 and p.is_on_floor())
 print("LAB_EARNED_INTERIOR ",passed,"/",n," walk_m=",distance_walked," hp=",f.hp," casts=",casts," pos=",p.position," defeats=",f.spawn_falls)
 p.move_touch=Vector2.ZERO;g.queue_free();await process_frame;quit(n-passed)
