extends SceneTree
const Map=preload("res://scripts/frontier_map.gd")
var game:Node
var p:Node
var f:Node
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
func aim(at:Vector3)->void:
 var v=(at-p.camera.global_position).normalized()
 p.turn(Vector2(-wrapf(atan2(-v.x,-v.z)-p.look_yaw,-PI,PI)/p.sensitivity,-(asin(v.y)-p.look_pitch)/p.sensitivity))
func gaze(x:float,z:float)->void:
 var v=Vector3(x-p.position.x,0,z-p.position.z).normalized()
 p.turn(Vector2(-wrapf(atan2(-v.x,-v.z)-p.look_yaw,-PI,PI)/p.sensitivity,p.look_pitch/p.sensitivity))
func walk(x:float,z:float,tol:float=1.3)->bool:
 for j in range(370):
  if Vector2(x-p.position.x,z-p.position.z).length()<tol:
   p.move_touch=Vector2.ZERO;await ticks(4);print("REACHED ",Vector2(x,z)," ",p.position);return true
  var before:Vector3=p.position
  gaze(x,z);p.move_touch=Vector2(0,.95);await ticks(8);moved+=p.position.distance_to(before)
 p.move_touch=Vector2.ZERO;print("BLOCKED ",Vector2(x,z)," ",p.position);return false
func run()->void:
 game=load("res://scenes/Main.tscn").instantiate();root.add_child(game);await process_frame
 game.start_game(false);await ticks(30);p=game.player;f=game.world.frontiers
 var ok=true
 for q in [Vector2(3,35),Vector2(3,43),Vector2(11,43),Vector2(11,65),Vector2(33,65),Vector2(48,65),Vector2(50,80),Vector2(65,80),Vector2(87,Map.route_z(87)),Vector2(105,Map.route_z(105)),Vector2(123,Map.route_z(123)),Vector2(123,108),Vector2(123,137),Vector2(123,160),Vector2(123,190),Vector2(123,201),Vector2(133,201),Vector2(133,207)]:
  if not await walk(q.x,q.y):ok=false;break
 ck("walk through actual pass into doubled world, no teleport",ok and p.position.z>200 and f.active and f.spawn_falls==0)
 if not ok:quit(1);return
 await ticks(180)
 var a=f.anomalies
 ck("site streamed and discovered",a.sites.has("signal_vault") and f.discovered.has("signal_vault"))
 if not a.sites.has("signal_vault"):quit(1);return
 var s=a.sites.signal_vault
 var target:Vector3=s.root.position+s.targets[0].point
 for j in range(3):
  for i in range(250):
   aim(target);await ticks(1)
   if a.interaction()=="SYNC PULSE" and a._green(a._def("signal_vault")) and floori(a.time/3.4)!=a.trials.signal_vault.last_pulse:
    game._listen_witness();await ticks(3);break
 ck("three timed interactions unlock actual persistent reward",f.profile.anomalies.has("signal_vault") and a.successes==1)
 var hp=f.hp;f.take_damage(10,"ION SURGE")
 ck("reward changes actual damage",absf(hp-f.hp-8.0)<.01)
 # go around central console and take southern road.
 ok=true
 for q in [Vector2(133,201),Vector2(123,201),Vector2(123,220),Vector2(123,233),Vector2(133,233),Vector2(133,Map.south_route_z(133)),Vector2(150,Map.south_route_z(150)),Vector2(165,Map.south_route_z(165)),Vector2(180,Map.south_route_z(180)),Vector2(189,Map.south_route_z(189)),Vector2(189,260)]:
  if not await walk(q.x,q.y):ok=false;break
 ck("south trail reaches second historic site",ok and p.position.z>255)
 ck("bounded active physics chunks",f.peak_active<=25 and f.stream_unloads>0)
 ck("map contains two-fold physical terrain",Map.COLS*Map.ROWS==150 and Map.contains(189,271) and f.proxies.size()==150)
 print("P07_SOUTH_ROUTE ",passed,"/",n," distance=",moved," hp=",f.hp," actual=",p.position," max_chunks=",f.peak_active," discovered=",f.discovered.keys()," rewards=",f.profile.anomalies.keys())
 game.queue_free();await process_frame;await process_frame;quit(n-passed)
