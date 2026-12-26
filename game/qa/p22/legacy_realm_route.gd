extends SceneTree
const Map=preload("res://scripts/frontier_map.gd")
const Reach=preload("res://scripts/chronology_reach.gd")
const Profile=preload("res://scripts/frontier_profile.gd")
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
 var inside=realms.active
 for j in range(370):
  if inside and not realms.active:
   p.move_touch=Vector2.ZERO;print("LEFT_EARLY ",p.position," hp=",f.hp," defeats=",realms.defeats," falls=",f.spawn_falls," hazards=",realms.hazard_hits);return false
  if Vector2(x-p.position.x,z-p.position.z).length()<tol:
   p.move_touch=Vector2.ZERO;await ticks(4);print("REACHED ",Vector2(x,z)," ",p.position);return true
  var before:Vector3=p.position
  gaze(x,z);p.move_touch=Vector2(0,.95);await ticks(8);moved+=p.position.distance_to(before)
 p.move_touch=Vector2.ZERO;print("BLOCKED ",Vector2(x,z)," ",p.position);return false
func enter(d:Dictionary)->bool:
 var at=Data.gate_pos(d)
 if not await walk(at.x,at.z-3.5,.45):return false
 var g=realms.gates[d.id]
 aim(at+g.facade.gate_point);await ticks(3)
 if realms.interaction()!="REQUEST ENTRY":return false
 game._listen_witness();await ticks(5)
 if realms.interaction()!="OPEN":return false
 game._listen_witness();await ticks(5)
 for i in range(45):
  if realms.active and not realms.building_realm and g.opening>.98:break
  await ticks(20)
 if not realms.active or realms.building_realm:return false
 return await walk(at.x,at.z+5.0,.6) and realms.crossed_threshold
func fight()->bool:
 var a=realms.guardian
 for j in range(50):
  if realms.guardian_down:return true
  if not is_instance_valid(a) or not realms.active:return false
  aim(a.position+Vector3.UP*a.stature*.56);await ticks(2)
  var hit=p._ray(52)
  if not hit.is_empty() and hit.collider==a and p.power_cooldown<=0:p.cast_shear()
  await ticks(16)
  if not realms.active:return false
  if a.position.distance_to(p.position)<8.5:
   p.move_touch=Vector2(.75 if j%2==0 else -.75,-.65);await ticks(20);p.move_touch=Vector2.ZERO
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
 p.position=Vector3(66,1,80);await ticks(240)
 # Approach and archive-record fixtures only. All actual guardian, seal,
 # door, claim and return actions inside each district use player motor.
 for d in Data.LEGACY_REALMS:
  for id in d.req:f.profile.complete_anomaly(id,false)
 for d in [Data.LEGACY_REALMS[1],Data.LEGACY_REALMS[2]]:
  var at=Data.gate_pos(d)
  p.set_physics_process(false);p.position=Vector3(at.x,Reach.ground_height(at.x,at.z-11.)+.25,at.z-11.);p.velocity=Vector3.ZERO
  await ticks(280);p.set_physics_process(true);await ticks(6)
  ck(d.id+" actual guard OPEN and initial crossing",await enter(d) and realms.active and realms.crossed_threshold)
  if not realms.active:continue
  ck(d.id+" approach guardian",await walk(at.x,at.z+12.,.9))
  ck(d.id+" actual aimed guardian defeat",await fight())
  for i in range(d.sites.size()):
   if not realms.active:break
   var q:Vector2=d.sites[i]
   if d.id=="cairn":
    # The two live red fault strips start at z=13. Read the arena and use
    # the safe southern crossing rather than walking repeatedly into damage.
    if not await walk(p.position.x,at.z+9.5,.85):break
    if not await walk(at.x+q.x,at.z+9.5,.85):break
   elif not await walk(at.x,at.z+q.y-2.4,.85):break
   ck(d.id+" earned seal "+str(i),await seal(i))
  if not realms.active:continue
  ck(d.id+" complete seals before reward",realms.seals_found.size()==d.sites.size())
  if await walk(at.x,at.z+47.5,.7):
   aim(at+Vector3(0,1.8,50));await ticks(5);print("CLAIM ",d.id," ",realms.interaction());game._listen_witness();await ticks(6)
  ck(d.id+" earned unique truth via input",f.profile.realm_rewards.has(d.id) and not f.profile.complete_realm(d.id,false))
  await walk(at.x,at.z+5,.75)
  for j in range(280):
   if not realms.active:break
   p.turn(Vector2(-wrapf(0.0-p.look_yaw,-PI,PI)/p.sensitivity,p.look_pitch/p.sensitivity));p.move_touch=Vector2(0,.95);await ticks(4)
  p.move_touch=Vector2.ZERO;await ticks(8)
  ck(d.id+" actual return crossing",not realms.active and Vector2(p.position.x-at.x,p.position.z-at.z).length()<24.)
 ck("both earned records persisted",f.profile.persist()==OK)
 var restore=Profile.new();restore.load_profile()
 ck("fresh save read contains both earned truths",restore.realm_rewards.has("verdant") and restore.realm_rewards.has("cairn"))
 ck("no defeat or fallback fall",realms.defeats==0 and f.spawn_falls==0)
 print("P22_LEGACY_REALM_ROUTE ",passed,"/",n," native_walk_m=",moved," entries=",realms.entries," exits=",realms.exits," hits=",realms.real_hits," rewards=",restore.realm_rewards.keys())
 game.queue_free();await process_frame;await process_frame;quit(n-passed)
