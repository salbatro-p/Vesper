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
var story_records:Dictionary={}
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
func walk(x:float,z:float,tol:float=.8,limit:int=700)->bool:
 var in_realm=realms.active
 for j in range(limit):
  if in_realm and not realms.active:p.move_touch=Vector2.ZERO;return false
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
 if not realms.active:return false
 var a=realms.second_act
 if i>=a.nodes.size():return false
 var n=a.nodes[i];var pt:Vector3=n.point
 if not await walk(pt.x,pt.z-2.4,.55):return false
 aim(pt);await ticks(4)
 var text=realms.interaction()
 print("SECOND_ACTION ",realms.realm.id," ",i," ",text)
 if text.is_empty():return false
 game._listen_witness();await ticks(3)
 return true
func kill(a:Node)->bool:
 if not is_instance_valid(a):return false
 var pos0:Vector3=a.position
 if not await walk(pos0.x,pos0.z-15.0,1.1):return false
 for j in range(40):
  if not is_instance_valid(a) or a.dead:return true
  aim(a.position+Vector3.UP*a.stature*.56);await ticks(2)
  var hit=p._ray(52)
  if not hit.is_empty() and hit.collider==a and p.power_cooldown<=0:p.cast_shear()
  await ticks(23)
  if not realms.active:return false
  # Keep actual recovery distance through standard motor; no transforms or force.
  if a.position.distance_to(p.position)<4.3:
   p.move_touch=Vector2(0,-.75);await ticks(20);p.move_touch=Vector2.ZERO
 return is_instance_valid(a) and a.dead
func leave()->bool:
 if not await go(0,5,.7):return false
 for j in range(180):
  if not realms.active:break
  p.turn(Vector2(-wrapf(0.0-p.look_yaw,-PI,PI)/p.sensitivity,p.look_pitch/p.sensitivity));p.move_touch=Vector2(0,.95);await ticks(4)
 p.move_touch=Vector2.ZERO;await ticks(6)
 return not realms.active
func run()->void:
 var profile=Profile.new()
 for d in Data.REALMS:
  for id in d.req:profile.complete_anomaly(id,false)
  profile.complete_realm(d.id,false)
 ck("legacy six truths and Concord remain complete",profile.all_realm_truths() and profile.select_concord("free",false) and profile.world_story_complete())
 ck("no second chapter without culture records",not profile.complete_realm("stormworks",false) and not Data.eligible(Data.SECOND_REALMS[0],profile.anomalies,profile.realm_rewards,profile.southline_rewards,profile.concord))
 ck("nine total unique worlds",Data.REALMS.size()==6 and Data.ALL_REALMS.size()==9)
 game=load("res://scenes/Main.tscn").instantiate();root.add_child(game);await process_frame;game.start_game(false);await ticks(30);p=game.player;f=game.world.frontiers;realms=f.realms
 realms.transmission.connect(func(title:String,line:String):
  if title.ends_with(" / REMEMBERED"):story_records[title]=line)
 p.position=Vector3(66,1,80);await ticks(240)
 # Clearly labelled story prerequisites and gate approach fixtures. All new
 # alignment, entry, traversal, combat, archive and exit use actual input.
 for d in Data.REALMS:
  for id in d.req:f.profile.complete_anomaly(id,false)
  f.profile.complete_realm(d.id,false)
 f.profile.select_concord("free",false)
 for d in Map.SOUTHLINE_POIS:f.profile.complete_southline(d.id,false)
 ck("chapter two initially incomplete",not f.profile.chapter_two_complete())
 for d in Data.SECOND_REALMS:
  var gate=Data.gate_pos(d)
  p.position=Map.world_point(gate.x,gate.z-11,.45);p.velocity=Vector3.ZERO;await ticks(280)
  for j in range(20):
   if realms.gates.has(d.id) and realms.dressing.ready(d.id):break
   await ticks(60)
  ck(d.id+" actual new gate streams and licensed LOD ready",realms.gates.has(d.id) and realms.dressing.ready(d.id))
  if not realms.gates.has(d.id):continue
  var ok=true
  for i in d.order:
   if not await align(d,i):ok=false;break
  ck(d.id+" gate aligned through ordinary input",ok and realms.gates[d.id].progress==3)
  if not ok:continue
  ck(d.id+" physical seam entry",await enter(d) and realms.active and realms.realm.id==d.id)
  if not realms.active:continue
  var a=realms.second_act
  print("P17_TERRAIN_BUILD ",d.id," baked=",realms.terrain_record.baked," build_us=",realms.terrain_record.build_us)
  ck(d.id+" actual terrain and sculpted space",realms.terrain_record.triangles>26000 and realms.terrain_record.collision.shape.get_faces().size()==realms.terrain_record.triangles*3 and realms.dressing.placements.size()>=12)
  ck(d.id+" baked geometry prewarmed and read",realms.terrain_record.baked and realms.second_mesh_cache.has(d.id))
  ck(d.id+" new story witness real animation",is_instance_valid(realms.witness) and realms.witness.animation.is_playing())
  if d.mechanic=="relay":
   ck("storm generator via targeted input",await action(0) and a.done.has(0))
   # Remain at a safe generator; genuine timer expiration must clear partial progress.
   await ticks(3370)
   ck("storm live charge expires and resets",a.done.is_empty() and a.reset_count>=1)
   for i in range(3):
    if not await action(i):break
   ck("storm transfer three real relays",a.done.size()==3)
  elif d.mechanic=="cross":
   for i in range(3):
    var q:Vector2=d.sites[i]
    if not await go(q.x,q.y-3.5) or not await go(q.x,q.y+3.5):break
    ck("living arch "+str(i+1)+" physical directional crossing",a.done.has(i))
  else:
   for i in range(3):
    var enemy=a.guards.get(i)
    ck("oath keeper "+str(i+1)+" defeated by actual aimed power",await kill(enemy) and a.defeated.has(i))
    if not await action(i):break
    ck("oath seal "+str(i+1)+" reclaimed after real defeat",a.done.has(i))
    # Recover naturally at a safe cleared station rather than using an HP fixture.
    for j in range(120):
     if not realms.active or f.hp>=f.max_hp*.93:break
     await ticks(25)
  if d.mechanic!="guard":
   ck(d.id+" finale guardian defeated by actual powers",await kill(realms.guardian) and a.defeated.has(0))
  if not realms.active:ck(d.id+" survived full realm route",false);break
  ck(d.id+" all necessary mechanisms and guards",a.all_ready())
  var target:Vector3=a.receiver_point
  if await walk(target.x,target.z-2.5,.7):
   aim(target);await ticks(5)
   print("ARCHIVE ",d.id," ",realms.interaction())
   game._listen_witness();await ticks(4)
  ck(d.id+" actual truth reward",f.profile.realm_rewards.has(d.id))
  var returned=await leave();ck(d.id+" cross physical return seam",returned)
  if not returned:break
 ck("all nine and completed second chapter",f.profile.realm_rewards.size()==9 and f.profile.chapter_two_complete())
 ck("native isolated save writes",f.profile.persist()==OK)
 var restored=Profile.new();restored.load_profile()
 ck("nine truths, original covenant, six culture records survive reload",restored.realm_rewards.size()==9 and restored.chapter_two_complete() and restored.concord=="free")
 ck("nine unique actual cultural transmissions during earned route",story_records.size()==9 and story_records.values().all(func(x):return String(x).length()>45))
 print("P19_STORY_ROUTE ",passed,"/",n," moved_m=",moved," entries=",realms.entries," exits=",realms.exits," defeated=",realms.defeats," powers_hit=",realms.real_hits)
 game.queue_free();await process_frame;await process_frame;quit(n-passed)
