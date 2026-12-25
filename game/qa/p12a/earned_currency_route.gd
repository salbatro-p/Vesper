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
const Land=preload("res://scripts/chronology_landscape.gd")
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

func go(x:float,z:float,tol:float=.55)->bool:return await walk(2000+x,z,tol)
func action(i:int)->bool:
 var n=realms.extension.nodes[i];var pt:Vector3=n.point
 if not await walk(pt.x,pt.z-2.4,.55):return false
 aim(pt);await ticks(4)
 var a=realms.interaction();print("MECHANISM ",realms.realm.id," i=",i," actual=",p.position," action=",a)
 if a.is_empty():return false
 game._listen_witness();await ticks(3)
 return true
func ray_floor(x:float,z:float)->float:
 var r=PhysicsRayQueryParameters3D.create(Vector3(2000+x,30,z),Vector3(2000+x,-8,z),1,[p.get_rid()])
 var hit=game.world.get_world_3d().direct_space_state.intersect_ray(r)
 return float(hit.position.y) if not hit.is_empty() else INF
func return_walk(d:Dictionary)->bool:
 if d.id=="tide":
  if not await go(7,68):return false
  if not await go(7,53):return false
  if not await go(-6,39):return false
  if not await go(-6,24):return false
 if not await go(0,5,.6):return false
 for j in range(180):
  if not realms.active:break
  p.turn(Vector2(-wrapf(0.0-p.look_yaw,-PI,PI)/p.sensitivity,p.look_pitch/p.sensitivity));p.move_touch=Vector2(0,.95);await ticks(4)
 p.move_touch=Vector2.ZERO;await ticks(8)
 return not realms.active
func mechanism_run(d:Dictionary)->bool:
 var ext=realms.extension
 if d.id=="tide":
  ck("tide bridge collision absent before valve",ray_floor(-6,31)<-2.5 and ext.bridges[0].position.y< -2.8)
  ck("turn lower lock via aimed input",await action(0) and ext.bridge_motion.has(0))
  await ticks(25)
  ck("bridge lifts visibly but collider remains disabled during motion",ext.bridges[0].position.y> -3.0 and ext.bridges[0].position.y<0 and ray_floor(-6,31)< -2.5)
  await ticks(90)
  ck("actual bridge collider supports crossing",absf(ray_floor(-6,31))<.08 and ext.bridges[0].visible)
  if not await go(-6,24) or not await go(-6,40):return false
  ck("first canal crossed by motor input",p.position.z>39 and p.position.y>-.2)
  ck("turn upper lock via aimed input",await action(1) and ext.bridge_motion.has(1))
  await ticks(110)
  ck("upper deck reaches collision-ready state",ext.bridge_ready.has(1))
  if not await go(7,53) or not await go(7,69):return false
  ck("second canal crossed by motor input",p.position.z>68 and p.position.y>-.2)
 elif d.id=="mirage":
  ck("library slab obstructs real center route before lenses",is_instance_valid(ext.gate))
  for i in range(3):
   var ok=false
   for j in range(4):
    if not await action(i):return false
    if ext.circuit.has(i):ok=true;break
   ck("lens "+str(i+1)+" rotated in real world",ok)
   if not ok:return false
  await ticks(8)
  ck("three real mirrors open chamber",ext.ready and not is_instance_valid(ext.gate))
 elif d.id=="astral":
  for i in range(3):
   if not await action(i):return false
   if i==0:
    # Leave the calibration radius by normal movement: a failed scan must reset.
    if not await go(-6,19):return false
    ck("leaving first star resets incomplete scan",ext.failures>=1 and not ext.circuit.has(0))
    if not await action(i):return false
   await ticks(250)
   ck("station "+str(i+1)+" calibrated with actual time near pillar",ext.circuit.has(i))
   if not ext.circuit.has(i):return false
  ck("physical high ridge climbed",p.position.y>7.0 and ext.gusts>0)
 return ext.ready
func run()->void:
 game=load("res://scenes/Main.tscn").instantiate();root.add_child(game);await process_frame;game.start_game(false);await ticks(30);p=game.player;f=game.world.frontiers;realms=f.realms
 p.position=Vector3(66,1,80);await ticks(220)
 # Portal-approach setup fixture only. Earned input inside all new worlds
 # never writes position or mechanism state.
 for d in Data.LEGACY_REALMS:
  for rid in d.req:f.profile.complete_anomaly(rid,false)
 ck("no main closure before any world truth",not f.profile.all_realm_truths())
 for d in Data.EXTENDED_REALMS:
  var at=Data.gate_pos(d)
  p.position=Map.world_point(at.x,at.z-10,.15);p.velocity=Vector3.ZERO;await ticks(280)
  for j in range(12):
   if realms.gates.has(d.id):break
   await ticks(90)
  ck(d.id+" new gate streamed",realms.gates.has(d.id))
  if not realms.gates.has(d.id):continue
  ck(d.id+" predecessor is mandatory",not realms._available(d) and not f.profile.complete_realm(d.id,false))
  f.profile.complete_realm(d.previous,false)
  ck(d.id+" predecessor unlocks eligibility",realms._available(d))
  var ok=true
  for idx in d.order:
   if not await align(d,idx):ok=false;break
  ck(d.id+" distinct real ritual alignment",ok and realms.gates[d.id].progress==3)
  if not ok:continue
  ck(d.id+" input plane crossing enters world",await enter(d) and realms.active and realms.realm.id==d.id)
  if not realms.active:continue
  var vertices=int(realms.terrain_record.vertices);var ext=Data.extent(d.id)
  ck(d.id+" wider and longer native collision mesh",vertices>7000 and realms.terrain_record.collision.shape.get_faces().size()==int(realms.terrain_record.triangles)*3)
  ck(d.id+" real rigged cultural witness",is_instance_valid(realms.witness) and realms.witness.animation!=null)
  game.open_journal();await process_frame
  ck(d.id+" atlas has correct world data and no cloned guardian",game.hud.realm_data.id==d.id and game.hud.realm_data.extent==ext and not game.hud.realm_guardian.is_finite())
  game.hud.menu_buttons[-1].pressed.emit();await ticks(6)
  var before=moved
  var success=await mechanism_run(d)
  ck(d.id+" native unique mechanism completion",success and realms.active)
  if success and realms.active:
   var t=Data.terminal(d.id)
   if await go(t.x,t.y-3.0,.52):
    aim(realms.extension.reward_point);await ticks(4)
    print("RECLAIM_ACTION ",d.id," ",realms.interaction()," player=",p.position)
    game._listen_witness();await ticks(6)
   ck(d.id+" real input grants distinct truth once",f.profile.realm_rewards.has(d.id) and not f.profile.complete_realm(d.id,false))
   await ticks(52)
   ck(d.id+" actual earned truth reaches Vault credit ledger",game.vault.rewarded.has("truth:"+d.id))
   var credited=game.vault.credits
   game._collect_frontier_shards();game._collect_frontier_shards()
   ck(d.id+" no duplicate currency on repeated real-world ledger sync",game.vault.credits==credited)
   ck(d.id+" return through actual seam",await return_walk(d))
  print("NEW_WORLD_WALK ",d.id," metres=",moved-before," hp=",f.hp," hazards=",realms.hazard_hits)
  if realms.active:realms._leave(false);await ticks(8)
 ck("all six actual and fixture prerequisite truths present",f.profile.realm_rewards.size()==Data.REALMS.size())
 ck("full campaign still requires covenant",f.profile.all_realm_truths() and not f.profile.world_story_complete())
 ck("six truths enable closure",f.profile.select_concord("reunite",false) and f.profile.world_story_complete())
 ck("new and old reward ledger persisted",f.profile.persist()==OK)
 var restored=Profile.new();restored.load_profile()
 ck("independent save reload all six and chosen covenant",restored.realm_rewards.size()==6 and restored.concord=="reunite")
 print("P12A_EARNED_CURRENCY_ROUTE ",passed,"/",n," walk_m=",moved," entries=",realms.entries," exits=",realms.exits," rewards=",restored.realm_rewards.keys())
 game.queue_free();await process_frame;await process_frame;quit(n-passed)
