extends SceneTree
## QA fixture setup jumps to each geographical region; actual interactions, walking
## and reward application afterward use the normal game path. NOT a full playthrough.
const Map=preload("res://scripts/frontier_map.gd")
const Profile=preload("res://scripts/frontier_profile.gd")
var g:Node
var p:Node
var f:Node
var a:Node
var n:=0
var passed:=0
func _initialize()->void:call_deferred("run")
func ck(s:String,v:bool)->void:
 n+=1;if v:passed+=1
 print(("PASS " if v else "FAIL ")+s)
func ticks(k:int)->void:
 for j in range(k):await physics_frame
func aim(at:Vector3)->void:
 var v=(at-p.camera.global_position).normalized()
 p.turn(Vector2(-wrapf(atan2(-v.x,-v.z)-p.look_yaw,-PI,PI)/p.sensitivity,-(asin(v.y)-p.look_pitch)/p.sensitivity))
func walk(at:Vector3,tol:float=1.0)->bool:
 for j in range(230):
  var diff=Vector3(at.x-p.position.x,0,at.z-p.position.z)
  if diff.length()<tol:p.move_touch=Vector2.ZERO;await ticks(4);return true
  var v=diff.normalized()
  p.turn(Vector2(-wrapf(atan2(-v.x,-v.z)-p.look_yaw,-PI,PI)/p.sensitivity,p.look_pitch/p.sensitivity))
  p.move_touch=Vector2(0,.75);await ticks(7)
 p.move_touch=Vector2.ZERO;return false
func approach(d:Dictionary,idx:int)->bool:
 var s=a.sites[d.id];var target:Vector3=s.root.position+s.targets[idx].point
 var at=Vector3(target.x,target.y,target.z-2.5)
 if not await walk(at):return false
 aim(target);await ticks(3)
 return a.interaction()!="" and a.target_id==d.id and a.target_index==idx
func run()->void:
 g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame;g.start_game(false);await ticks(30);p=g.player;f=g.world.frontiers;a=f.anomalies
 p.position=Vector3(66,1,80);p.velocity=Vector3.ZERO;await ticks(140)
 for d in Map.POIS:
  if d.kind!="anomaly":continue
  # Explicit fixture relocation, not claim of ordinary travel between sites.
  p.position=Map.world_point(d.x,d.z-8,.6);p.velocity=Vector3.ZERO;await ticks(300)
  for wait in range(24):
   if a.sites.has(d.id):break
   await ticks(75)
  ck(d.id+" streamed physical heritage",a.sites.has(d.id) and a.sites[d.id].root.has_node("HeritageMonument"))
  if not a.sites.has(d.id):continue
  var site=a.sites[d.id].root
  var pad=site.get_node_or_null("HeritageWorkFoundation")
  ck(d.id+" field work station actually placed on authored terrain",is_instance_valid(pad) and pad.get_child_count()>=2)
  if d.trial=="pulse":
   var approach_ok=await approach(d,0);ck(d.id+" LOS interaction",approach_ok)
   if not approach_ok:continue
   for k in range(3):
    for j in range(280):
     var cycle=floori((a.time+d.region*.66)/3.4)
     if a._green(d) and cycle!=a.trials[d.id].last_pulse:g._listen_witness();await ticks(2);break
     await ticks(1)
  elif d.trial=="sequence":
   var order=[1,2,0] if d.region==0 else [2,0,1]
   if await approach(d,order[1]):g._listen_witness()
   ck(d.id+" incorrect symbol does not advance",a.trials[d.id].progress==0)
   for idx in order:
    if await approach(d,idx):g._listen_witness();await ticks(4)
    else:print("BLOCKED SYMBOL ",d.id," ",idx," ",p.position)
  else:
   if await approach(d,0):g._listen_witness()
   ck(d.id+" begins moving resonance",a.trials[d.id].started)
   for j in range(380):
    if f.profile.anomalies.has(d.id):break
    var target:Vector3=a.sites[d.id].root.position+a.sites[d.id].root.get_node("Resonance").position
    var diff=Vector3(target.x-p.position.x,0,target.z-p.position.z)
    if diff.length()>.55:
     var v=diff.normalized();p.turn(Vector2(-wrapf(atan2(-v.x,-v.z)-p.look_yaw,-PI,PI)/p.sensitivity,p.look_pitch/p.sensitivity));p.move_touch=Vector2(0,.52)
    else:p.move_touch=Vector2.ZERO
    await ticks(4)
   p.move_touch=Vector2.ZERO
  ck(d.id+" reward earned by native interaction",f.profile.anomalies.has(d.id))
 await ticks(10)
 ck("six rewards and six unique sites",f.profile.anomalies.size()==6 and a.successes==6)
 ck("Cairn Heart actual health increase",f.max_hp>=135)
 ck("profile writes isolated test save",f.profile.persist()==OK)
 var restored=Profile.new();restored.load_profile()
 ck("six earned rewards survive independent reload",restored.anomalies==f.profile.anomalies and restored.anomalies.size()==6)
 ck("invalid and repeat reward rejected",not restored.complete_anomaly("fake",false) and not restored.complete_anomaly("signal_vault",false))
 print("P12B2_HERITAGE_ROUTE ",passed,"/",n," rewards=",f.profile.anomalies.keys()," actual=",p.position)
 g.queue_free();await process_frame;await process_frame;quit(n-passed)
