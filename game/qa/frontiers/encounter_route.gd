extends SceneTree
## Ordinary exploration input to discover and battle two Ion guardians.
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
func run()->void:
 g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame
 g.start_game(false);await ticks(30);p=g.player;f=g.world.frontiers;c=f.combat
 var path_ok=true
 for q in [Vector2(3,35),Vector2(3,43),Vector2(11,43),Vector2(11,65),Vector2(33,65),Vector2(48,65),Vector2(50,80),Vector2(65,80),Vector2(87,Map.route_z(87)),Vector2(93,Map.route_z(93))]:
  if not await walk(q.x,q.y):path_ok=false;break
 ck("natural input over original bridge to Ion Foundry",path_ok and f.current_region==0)
 if not path_ok:quit(1);return
 await ticks(180)
 var a=c.actors.get("null_scout")
 ck("scout spawns natively and is animated",is_instance_valid(a) and is_instance_valid(a.animation))
 if not is_instance_valid(a):quit(1);return
 var at:Vector3=a.position;await ticks(180)
 print("ACTOR MOTION ",at," -> ",a.position," state=",a.state," radius=",a.patrol_radius," animation=",a.current_clip)
 await walk(103,Map.route_z(103))
 ck("scout patrol or chase genuinely moves",a.position.distance_to(at)>.2)
 ck("first guardian defeated through real aimed powers",await battle("null_scout"))
 if f.profile.status("null_scout")!="pending":quit(1);return
 ck("unique claim at visible pickup through R",await claim("null_scout"))
 if not f.profile.owned("null_scout"):quit(1);return
 ck("no duplicate claim",not f.profile.claim("null_scout",false))
 ck("bond requires keeper relic",not f.profile.bond(false))
 var route=await walk(143,Map.route_z(143))
 ck("walk to keeper arena",route)
 ck("keeper defeated through aimed powers",await battle("arc_keeper"))
 if f.profile.status("arc_keeper")!="pending":quit(1);return
 ck("second unique pickup through R",await claim("arc_keeper"))
 ck("return to switchyard via normal walk",await walk(108,80,2.0))
 await ticks(5)
 print("BOND ACTION ",c.interaction()," status=",f.profile.status("null_scout"))
 var event=InputEventAction.new();event.action="listen";event.pressed=true;g.hud._input(event)
 await ticks(150)
 ck("conditional bond activates actual scout",f.profile.status("null_scout")=="bonded" and is_instance_valid(c.scout))
 if is_instance_valid(c.scout):
  var before:Vector3=c.scout.position
  await walk(135,Map.route_z(135));await ticks(120)
  print("SCOUT FOLLOW before=",before," pos=",c.scout.position if is_instance_valid(c.scout) else Vector3.INF," player=",p.position," state=",c.scout.state if is_instance_valid(c.scout) else "missing")
  ck("scout follows real walking player",is_instance_valid(c.scout) and c.scout.position.distance_to(before)>8 and c.scout.position.distance_to(p.position)<14)
 ck("exactly two unique rewards no respawn",c.kills==2 and not c.actors.has("null_scout") and not c.actors.has("arc_keeper"))
 var pre=c.ally_hits
 var lab_path=await walk(175,Map.route_z(175))
 if lab_path:lab_path=await walk(180,70)
 print("LAB_APPROACH ",lab_path," player=",p.position," scout=",c.scout.position if is_instance_valid(c.scout) else Vector3.INF," hostile=",c.actors.has("lab_remnant"))
 await ticks(240)
 print("SCOUT_ASSIST hits=",c.ally_hits-pre," scout=",c.scout.position if is_instance_valid(c.scout) else Vector3.INF," state=",c.scout.state if is_instance_valid(c.scout) else "missing"," hp=",f.hp)
 ck("bonded scout actually damages a hostile in live combat",c.ally_hits>pre)
 g.open_journal()
 var archive=false
 for button in g.hud.menu_buttons:
  if "RELIC ARCHIVE" in button.text:button.pressed.emit();archive=g.hud.frontier_archive;break
 ck("archive via existing Atlas button",g.state=="frontier_map" and archive)
 g.hud.menu_buttons[-1].pressed.emit()
 ck("archive returns to active exploration",g.state=="play" and not paused)
 print("FRONTIER_ENCOUNTER_ROUTE ",passed,"/",n," walk_m=",distance_walked," casts=",casts," hostile_hits=",c.hostile_hits," player_hits=",c.player_hits," spawns=",c.spawn_count," hp=",f.hp)
 g.queue_free();await process_frame;await process_frame;quit(n-passed)
