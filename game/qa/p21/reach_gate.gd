extends SceneTree
## Actual native movement and guard interaction. Initial QA pose at historic
## road z=610 and later task prerequisite fixtures are explicitly labelled.
## No player position writes after initial setup; no portal/teleport shortcuts.
const Data=preload("res://scripts/chronology_data.gd")
const Map=preload("res://scripts/frontier_map.gd")
const Reach=preload("res://scripts/chronology_reach.gd")
var game:Node
var p:CharacterBody3D
var f:Node
var realms:Node
var passed:=0
var checks:=0
var moved:=0.
var max_step:=0.
var largest_step:Dictionary={}
var abnormal_steps:Array=[]
var step_times:Array[float]=[]
var route_points:Array=[]
var failure_count:=0
func _initialize()->void:call_deferred("run")
func ck(label:String,ok:bool)->void:
 checks+=1
 if ok:passed+=1
 else:failure_count+=1
 print(("PASS " if ok else "FAIL ")+label)
func ticks(k:int,track:bool=true)->void:
 for j in range(k):
  var a=p.position if is_instance_valid(p) else Vector3.ZERO
  var begin=Time.get_ticks_usec()
  await physics_frame
  if track and is_instance_valid(p):
   var delta=a.distance_to(p.position)
   if delta>max_step:
    max_step=delta;largest_step={"before":str(a),"after":str(p.position),"realm":realms.realm.get("id",""),"fall_count":f.spawn_falls}
   if delta>2.0:abnormal_steps.append({"before":str(a),"after":str(p.position),"realm":realms.realm.get("id",""),"fall_count":f.spawn_falls})
   moved+=delta
   step_times.append(float(Time.get_ticks_usec()-begin)/1000.)
func aim(at:Vector3)->void:
 var v=(at-p.camera.global_position).normalized()
 p.turn(Vector2(-wrapf(atan2(-v.x,-v.z)-p.look_yaw,-PI,PI)/p.sensitivity,-(asin(v.y)-p.look_pitch)/p.sensitivity))
func walk(x:float,z:float,tol:float=.65,limit:int=2200)->bool:
 var stalled:=0
 var last:=p.position
 for j in range(limit):
  if j%10==0:
   if p.position.distance_to(last)<.12:stalled+=1
   else:stalled=0
   last=p.position
   if stalled>8:break
  var off=Vector3(x-p.position.x,0,z-p.position.z)
  if j%80==0:print("WALK",j," target=",Vector2(x,z)," position=",p.position," floor=",p.is_on_floor())
  if off.length()<tol:
   p.move_touch=Vector2.ZERO;await ticks(6)
   route_points.append({"x":p.position.x,"y":p.position.y,"z":p.position.z})
   return true
  var v=off.normalized()
  p.turn(Vector2(-wrapf(atan2(-v.x,-v.z)-p.look_yaw,-PI,PI)/p.sensitivity,p.look_pitch/p.sensitivity))
  p.move_touch=Vector2(0,1.0)
  await ticks(8)
 p.move_touch=Vector2.ZERO
 print("BLOCKED target=",Vector2(x,z)," actual=",p.position," realm=",realms.realm.get("id",""))
 return false
func action(g:Dictionary)->String:
 aim(g.root.position+g.facade.gate_point)
 await ticks(4)
 var a=realms.interaction()
 if not a.is_empty():
  game._update_witness_target()
  if game.hud._fortress_prompt():
   var touch=InputEventScreenTouch.new();touch.index=3;touch.pressed=true
   touch.position=game.hud.ui_offset+game.hud._fortress_prompt_rect().get_center()*game.hud.ui_scale
   game.hud._input(touch)
   touch.pressed=false;game.hud._input(touch)
  else:game._listen_witness()
 await ticks(4)
 return a
func seed_requirement(d:Dictionary)->void:
 # Tests guard logic against earned profile contracts, not campaign completion.
 for id in d.req:f.profile.complete_anomaly(id,false)
 if d.has("previous"):
  if not f.profile.realm_rewards.has(d.previous):
   var old=Data.get_realm(d.previous)
   for a in old.req:f.profile.complete_anomaly(a,false)
   if old.has("previous") and not f.profile.realm_rewards.has(old.previous):f.profile.complete_realm(old.previous,false)
   f.profile.complete_realm(old.id,false)
 if Data.second(d.id):
  for q in Data.REALMS:
   for id in q.req:f.profile.complete_anomaly(id,false)
   f.profile.complete_realm(q.id,false)
  f.profile.select_concord("free",false)
  for q in Map.SOUTHLINE_POIS:f.profile.complete_southline(q.id,false)
func gate_route(d:Dictionary,index:int)->bool:
 var at=Data.gate_pos(d)
 if index%3==0 and index>0:
  # Side road passes all previous physical enclosures, never their interiors.
  if not await walk(82.,at.z-260.):return false
  if not await walk(82.,at.z-20.):return false
 if not await walk(at.x,at.z-20.):return false
 if not await walk(at.x,at.z-3.3,.4):return false
 var g=realms.gates[d.id]
 if index==0:
  ck("locked actual door reports requirements",await action(g)=="CHECK REQUIREMENTS" and not g.approved)
  # Walk into the solid closed leaf, then measure actual collision.
  aim(at+Vector3(0,1.6,3))
  p.move_touch=Vector2(0,1.0);await ticks(85);p.move_touch=Vector2.ZERO;await ticks(8)
  ck("locked native motor stopped outside and no entry",p.position.z<at.z-.35 and not realms.active and p.is_on_floor())
  if not await walk(at.x,at.z-3.3,.4):return false
 seed_requirement(d)
 ck(d.id+" guard eligibility from actual records",Data.eligible(d,f.profile.anomalies,f.profile.realm_rewards,f.profile.southline_rewards,f.profile.concord))
 ck(d.id+" native guard check",await action(g)=="REQUEST ENTRY" and g.approved and not realms.active)
 var before=p.position
 ck(d.id+" OPEN prompt after guard approval",await action(g)=="OPEN")
 for j in range(32):
  if realms.active and float(g.opening)>.98:break
  await ticks(25)
 ck(d.id+" door physically opens without relocation",realms.active and float(g.opening)>.98 and before.distance_to(p.position)<.65)
 if not realms.active:return false
 ck(d.id+" active geometry at adjacent real-world coordinate",realms.ORIGIN.distance_to(at)<.01 and realms.realm_root.position.distance_to(at)<.01)
 ck(d.id+" motor crosses actual doorway",await walk(at.x,at.z+5.,.5) and realms.crossed_threshold)
 # Look at the actual world, not a second isolated arena.
 ck(d.id+" entry preserves world position and native floor",p.position.distance_to(at+Vector3(0,0,5))<2.3 and p.is_on_floor())
 if not await walk(at.x,at.z-21.,.7):return false
 ck(d.id+" walked out and unloaded only after leaving",not realms.active and p.position.z<at.z-18.)
 if not f.profile.realm_rewards.has(d.id):
  # Fixture intentionally advances the prerequisite for the next door only.
  f.profile.complete_realm(d.id,false)
 return true
func talk_at_first_station()->bool:
 if not await walk(218.,680.,.7):return false
 if not await walk(218.,664.5,.65):return false
 var d=realms.reach.resident_defs[0]
 if not await walk(d.position.x,d.position.z-2.4,.6):return false
 for j in range(12):
  if realms.reach.residents.has(d.id):break
  await ticks(15)
 var actor=realms.reach.residents.get(d.id)
 if not is_instance_valid(actor):return false
 var before=f.profile.realm_rewards.size()
 # Resident wanders around a real local position; aim and approach the
 # currently visible actor, not a simulated dialogue-state write.
 aim(actor.global_position+Vector3.UP*actor.stature*.72)
 await ticks(4)
 var a=realms.interaction()
 if a!="SPEAK":return false
 game._listen_witness();await ticks(4)
 var ok=realms.reach.dialogue_count>0 and f.profile.realm_rewards.size()==before and actor.animation.is_playing()
 if not await walk(218.,664.5,.7):return false
 if not await walk(218.,680.,.7):return false
 return ok
func run()->void:
 game=load("res://scenes/Main.tscn").instantiate();root.add_child(game);await process_frame
 game.start_game(false);await process_frame
 p=game.player;f=game.world.frontiers;realms=f.realms
 p.position=Vector3(66,1,80);await ticks(300,false)
 ck("existing Frontier enters",f.active and f.prepared)
 # Single explicitly logged QA starting placement, then continuous walking.
 p.position=Map.world_point(156.,610.,1.0);p.velocity=Vector3.ZERO
 await ticks(300,false)
 ck("all nine adjoining fortress facades exist",realms.gates.size()==9 and realms.reach.ready_ground)
 ck("old-world to shared road natural movement",await walk(156.,680.,.7) and p.is_on_floor() and p.position.z>640.)
 for i in range(9):
  var d=Data.ALL_REALMS[i]
  if not await gate_route(d,i):
   ck(d.id+" connected route complete",false);break
  ck(d.id+" connected route complete",true)
  if i==0:ck("inhabited waystation actual dialogue, native animation and no unearned reward",await talk_at_first_station())
 ck("all nine physical entry and exit crossings",realms.entries==9 and realms.exits==9 and realms.physical_crossings==9)
 ck("nine earned guard approvals only",realms.gate_checks==9)
 ck("twelve authored residents, streamed local population",realms.reach.resident_defs.size()==12 and realms.reach.peak_residents>=2 and realms.reach.peak_residents<=6)
 ck("no warp during walking or gate activation",max_step<2.0 and moved>900.0 and realms.defeats==0 and f.spawn_falls==0)
 step_times.sort()
 var p95=step_times[int((step_times.size()-1)*.95)] if not step_times.is_empty() else 0.
 var p99=step_times[int((step_times.size()-1)*.99)] if not step_times.is_empty() else 0.
 var maxms=step_times.back() if not step_times.is_empty() else 0.
 var result={"largest_step":largest_step,"abnormal_steps":abnormal_steps,"fallback_falls":f.spawn_falls,"terrain_max_slice_us":realms.reach.max_slice_us,"terrain_total_build_us":realms.reach.total_build_us,"fortress_build_us":realms.fortress_build_us,"entry_build_us":realms.entry_build_us,"entry_max_slice_us":realms.entry_max_slice_us,"peak_residents":realms.reach.peak_residents,"passed":passed,"checks":checks,"distance_m":moved,"max_step_m":max_step,"entries":realms.entries,"exits":realms.exits,"guard_checks":realms.gate_checks,"defeats":realms.defeats,"p95_cpu_step_ms":p95,"p99_cpu_step_ms":p99,"max_cpu_step_ms":maxms,"steps":step_times.size(),"waypoints":route_points,"fixture":"single initial pose + earned-record fixtures, no full campaign"}
 print("P21_REACH ",JSON.stringify(result))
 var out=OS.get_environment("VESPER_REACH_QA")
 if not out.is_empty():
  var file=FileAccess.open(out,FileAccess.WRITE)
  if file:file.store_string(JSON.stringify(result,"  "))
 game.queue_free();await process_frame;await process_frame
 quit(checks-passed)
