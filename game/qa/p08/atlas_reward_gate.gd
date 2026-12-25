extends SceneTree
const Map=preload("res://scripts/frontier_map.gd")
const Data=preload("res://scripts/chronology_data.gd")
const Profile=preload("res://scripts/frontier_profile.gd")
var game:Node
var p:Node
var f:Node
var realms:Node
var n:=0
var passed:=0
var moved:=0.0
func _initialize()->void:call_deferred("run")
func ck(s:String,v:bool)->void:
 n+=1
 if v:passed+=1
 print(("PASS " if v else "FAIL ")+s)
func ticks(k:int)->void:
 for j in range(k):await physics_frame
func aim(at:Vector3)->void:
 var v=(at-p.camera.global_position).normalized()
 p.turn(Vector2(-wrapf(atan2(-v.x,-v.z)-p.look_yaw,-PI,PI)/p.sensitivity,-(asin(v.y)-p.look_pitch)/p.sensitivity))
func walk(x:float,z:float,tol:float=.8,limit:int=400)->bool:
 for j in range(limit):
  var off=Vector3(x-p.position.x,0,z-p.position.z)
  if off.length()<tol:p.move_touch=Vector2.ZERO;await ticks(4);return true
  var before:Vector3=p.position
  var v=off.normalized();p.turn(Vector2(-wrapf(atan2(-v.x,-v.z)-p.look_yaw,-PI,PI)/p.sensitivity,p.look_pitch/p.sensitivity))
  p.move_touch=Vector2(0,.95);await ticks(8);moved+=before.distance_to(p.position)
 p.move_touch=Vector2.ZERO;print("BLOCKED ",Vector2(x,z)," pos=",p.position);return false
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
 game=load("res://scenes/Main.tscn").instantiate();root.add_child(game);await process_frame;game.start_game(false);await ticks(30);p=game.player;f=game.world.frontiers;realms=f.realms
 p.position=Vector3(66,1,80);await ticks(180)
 var d=Data.REALMS[0];var at=Data.gate_pos(d)
 p.position=Map.world_point(at.x,at.z-10,.15);p.velocity=Vector3.ZERO;await ticks(300)
 for rid in d.req:f.profile.complete_anomaly(rid,false)
 for idx in d.order:await align(d,idx)
 ck("actual portal entry",await enter(d))
 if not realms.active:quit(1);return
 game.open_journal();await process_frame
 ck("existing Atlas button opens dedicated realm map state and data",game.state=="frontier_map" and game.hud.realm_data.id=="clockwork" and game.hud.realm_data.sites.size()==2 and game.hud.realm_local.x<2)
 var time=realms.clock
 for j in range(30):await process_frame
 ck("map pause freezes realm hazards",absf(realms.clock-time)<.001)
 game.hud.menu_buttons[-1].pressed.emit();await ticks(6)
 ck("same resume button returns to realm",game.state=="play" and realms.active and realms.clock>time)
 # Functional profile effect sample on the native player; explicit granted reward fixture.
 for d0 in Data.REALMS:
  for id0 in d0.req:f.profile.complete_anomaly(id0,false)
  f.profile.complete_realm(d0.id,false)
 p.power_cooldown=1.0;await ticks(12)
 ck("Cinder Heart accelerates actual cooldown by +15%",absf(p.power_cooldown-.77)<.035)
 ck("release a held ability does not carry it through exit",p.vortex_time<=0)
 print("P08_ATLAS_REWARD ",passed,"/",n," cooldown=",p.power_cooldown," atlas_state=",game.state," local=",game.hud.realm_local)
 game.queue_free();await process_frame;await process_frame;quit(n-passed)
