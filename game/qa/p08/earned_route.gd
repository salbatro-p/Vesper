extends SceneTree
const Map=preload("res://scripts/frontier_map.gd")
const Data=preload("res://scripts/chronology_data.gd")
var realms:Node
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
func align(d:Dictionary,idx:int)->bool:
 var g=realms.gates[d.id];var pt:Vector3=g.root.position+g.nodes[idx].point
 if not await walk(pt.x,pt.z-2.5,.65):return false
 aim(pt);await ticks(4)
 var text=realms.interaction()
 if not text.begins_with("ALIGN") and not text.begins_with("READ SEAM"):print("ALIGN LOST ",text," ",p.position," target=",pt);return false
 print("ALIGN_ACTION ",d.id," aim=",idx," actual=",realms.target," text=",text);game._listen_witness();await ticks(4);print("PROGRESS ",realms.gates[d.id].progress);return true
func enter(d:Dictionary)->bool:
 var at=Data.gate_pos(d)
 for q in [Vector2(at.x+1.5,at.z-7),Vector2(at.x+1.5,at.z-2.1)]:
  if not await walk(q.x,q.y,.45):return false
 await ticks(85)
 # ordinary walk across the seam; reaching the destination point is expected
 # to be interrupted by the real portal transition.
 for j in range(200):
  if realms.active:p.move_touch=Vector2.ZERO;await ticks(20);return true
  var off=Vector3(at.x+1.5-p.position.x,0,at.z+3-p.position.z).normalized()
  p.turn(Vector2(-wrapf(atan2(-off.x,-off.z)-p.look_yaw,-PI,PI)/p.sensitivity,p.look_pitch/p.sensitivity))
  p.move_touch=Vector2(0,.85);await ticks(4)
 p.move_touch=Vector2.ZERO;return false
func fight()->bool:
 var a=realms.guardian
 for j in range(24):
  if realms.guardian_down:return true
  if not is_instance_valid(a) or not realms.active:return false
  aim(a.position+Vector3.UP*a.stature*.56);await ticks(2)
  var hit=p._ray(52)
  if not hit.is_empty() and hit.collider==a and p.power_cooldown<=0:p.cast_shear()
  await ticks(26)
 return realms.guardian_down
func seal(i:int)->bool:
 var s=realms.seals[i];var pt:Vector3=s.point
 if not await walk(pt.x,pt.z-2.4,.7):return false
 aim(pt);await ticks(4)
 if not realms.interaction().begins_with("RECOVER"):print("NO SEAL ",i," ",p.position," ",realms.interaction());return false
 game._listen_witness();await ticks(3);return realms.seals_found.has(i)
func run()->void:
 game=load("res://scenes/Main.tscn").instantiate();root.add_child(game);await process_frame
 game.start_game(false);await ticks(30);p=game.player;f=game.world.frontiers;realms=f.realms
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
 # go around central console and take southern road.
 ok=true
 for q in [Vector2(133,201),Vector2(123,201),Vector2(123,220),Vector2(123,233),Vector2(133,233),Vector2(133,Map.south_route_z(133)),Vector2(150,Map.south_route_z(150)),Vector2(165,Map.south_route_z(165)),Vector2(180,Map.south_route_z(180)),Vector2(189,Map.south_route_z(189)),Vector2(189,260)]:
  if not await walk(q.x,q.y):ok=false;break
 ck("south trail reaches second historic site",ok and p.position.z>255)
 ck("bounded active physics chunks",f.peak_active<=25 and f.stream_unloads>0)
 ck("map contains two-fold physical terrain",Map.COLS*Map.ROWS==150 and Map.contains(189,271) and f.proxies.size()==150)
 if not ok:quit(1);return
 await ticks(100)
 ck("second archive streamed",a.sites.has("echo_silo"))
 if not a.sites.has("echo_silo"):quit(1);return
 var archive=a.sites.echo_silo
 for idx in [1,2,0]:
  var pt:Vector3=archive.root.position+archive.targets[idx].point
  if not await walk(pt.x,pt.z-2.5,.8):ok=false;break
  aim(pt);await ticks(3)
  if a.interaction()=="TOUCH SYMBOL":game._listen_witness();await ticks(3)
 ck("second artifact earned, rather than fixture granted",f.profile.anomalies.has("echo_silo") and a.successes==2)
 if not f.profile.anomalies.has("echo_silo"):quit(1);return
 var d=Data.REALMS[0];var at=Data.gate_pos(d)
 for q in [Vector2(189,260),Vector2(189,Map.south_route_z(189)),Vector2(180,Map.south_route_z(180)),Vector2(165,Map.south_route_z(165)),Vector2(at.x,at.z-8.0)]:
  if not await walk(q.x,q.y,.9):ok=false;break
 ck("gate reached organically after two earned archives",ok and realms.gates.has(d.id))
 if not realms.gates.has(d.id):quit(1);return
 for idx in d.order:
  if not await align(d,idx):ok=false;break
 ck("native chronological fragment sequence",ok and realms.gates[d.id].progress==3)
 ck("physical walk through opened seam",await enter(d) and realms.active)
 if not realms.active:quit(1);return
 ck("walk inside separate realm",await walk(2000,21,1.0))
 ck("guardian defeated with real aimed ability",await fight())
 for idx in range(d.sites.size()):
  if not await seal(idx):ok=false;break
 ck("both real realm objectives recovered",ok and realms.seals_found.size()==d.sites.size())
 if await walk(2000,47.5,.7):
  aim(Vector3(2000,1.8,50));await ticks(5);game._listen_witness();await ticks(6)
 ck("earned Chronometer from realm",f.profile.realm_rewards.has(d.id))
 await walk(2000,5,.75)
 for j in range(180):
  if not realms.active:break
  p.turn(Vector2(-wrapf(0.0-p.look_yaw,-PI,PI)/p.sensitivity,p.look_pitch/p.sensitivity));p.move_touch=Vector2(0,.95);await ticks(4)
 p.move_touch=Vector2.ZERO;await ticks(8)
 ck("returns to same gate via real crossing",not realms.active and Vector2(p.position.x-at.x,p.position.z-at.z).length()<6)
 ck("no death or debug relocation in entire route",realms.defeats==0 and f.spawn_falls==0)
 print("P08_EARNED_ROUTE ",passed,"/",n," input_walk_m=",moved," physical_transitions=",realms.entries,"/",realms.exits," hp=",f.hp," powers_hit=",realms.real_hits," hazards=",realms.hazard_hits," rewards=",f.profile.realm_rewards.keys())
 game.queue_free();await process_frame;await process_frame;quit(n-passed)
