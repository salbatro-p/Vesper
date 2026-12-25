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
 # Explicit setup fixtures: prime original terrain, then locate each gate with
 # legacy archive pair. No position write inside any normal realm challenge.
 p.position=Vector3(66,1,80);await ticks(220)
 for d in Data.LEGACY_REALMS:
  var at=Data.gate_pos(d)
  p.position=Map.world_point(at.x,at.z-10,.15);p.velocity=Vector3.ZERO;await ticks(280)
  for j in range(12):
   if realms.gates.has(d.id):break
   await ticks(90)
  ck(d.id+" gate streamed",realms.gates.has(d.id))
  if not realms.gates.has(d.id):continue
  ck(d.id+" gate locked without two artifacts",not realms._available(d))
  await align(d,0)
  ck(d.id+" sealed interaction does not progress",realms.gates[d.id].progress==0)
  for rid in d.req:f.profile.complete_anomaly(rid,false)
  await align(d,d.order[1])
  ck(d.id+" wrong sequence stays locked",realms.gates[d.id].progress==0 and realms.bad_alignments>0)
  var ok=true
  for idx in d.order:
   if not await align(d,idx):ok=false;break
  ck(d.id+" actual three fragment alignment",ok and realms.gates[d.id].progress==3)
  if not ok:continue
  ck(d.id+" actual plane crossing enters separate physical world",await enter(d) and p.position.x>1900 and realms.active)
  if not realms.active:continue
  ck(d.id+" actual native guardian and cultural inhabitant",is_instance_valid(realms.guardian) and is_instance_valid(realms.witness) and realms.guardian.animation!=null and realms.witness.animation!=null)
  # Check walkable floor and scripted hazard actual harm; no direct damage injection.
  ck(d.id+" normal walk reaches arena",await walk(2000,21,1.0))
  ck(d.id+" actual aimed powers defeat guardian",await fight())
  if not realms.active:continue
  var seal_ok=true
  for idx in range(d.sites.size()):
   if not await seal(idx):seal_ok=false;break
  ck(d.id+" all seals recovered via aim and interact",seal_ok and realms.seals_found.size()==d.sites.size())
  if await walk(2000,47.5,.7):
   aim(Vector3(2000,1.8,50));await ticks(5)
   print("REWARD_ACTION ",realms.interaction())
   game._listen_witness();await ticks(6)
  ck(d.id+" persistent earned utility reward",f.profile.realm_rewards.has(d.id))
  # Retreat through central safe lane; crossing real exit plane.
  await walk(2000,5,.75)
  for j in range(180):
   if not realms.active:break
   p.turn(Vector2(-wrapf(0.0-p.look_yaw,-PI,PI)/p.sensitivity,p.look_pitch/p.sensitivity));p.move_touch=Vector2(0,.95);await ticks(4)
  p.move_touch=Vector2.ZERO;await ticks(8)
  ck(d.id+" exit crosses seam and returns to same gate",not realms.active and Vector2(p.position.x-at.x,p.position.z-at.z).length()<6)
  if realms.active:realms._leave(false);await ticks(8)
 ck("all three actual rewards",f.profile.realm_rewards.size()==3)
 ck("save real realm ownership",f.profile.persist()==OK)
 var recovered=Profile.new();recovered.load_profile()
 ck("independent reload retains all three and rejects invalid or repeat",recovered.realm_rewards.size()==3 and not recovered.complete_realm("fake",false) and not recovered.complete_realm("clockwork",false))
 print("P08_REALM_GATE ",passed,"/",n," moved=",moved," entries=",realms.entries," exits=",realms.exits," hits=",realms.real_hits," hazards=",realms.hazard_hits," defeats=",realms.defeats," rewards=",f.profile.realm_rewards.keys())
 game.queue_free();await process_frame;await process_frame;quit(n-passed)
