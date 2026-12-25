extends SceneTree
const Map=preload("res://scripts/frontier_map.gd")
const Data=preload("res://scripts/chronology_data.gd")
const Profile=preload("res://scripts/frontier_profile.gd")
const Council=preload("res://scripts/chronicle_concord.gd")
var g:Node
var p:Node
var f:Node
var c:Node
var n:=0
var passed:=0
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
func walk(x:float,z:float)->bool:
 for j in range(380):
  var diff=Vector3(x-p.position.x,0,z-p.position.z)
  if diff.length()<.65:p.move_touch=Vector2.ZERO;await ticks(3);return true
  var v=diff.normalized()
  p.turn(Vector2(-wrapf(atan2(-v.x,-v.z)-p.look_yaw,-PI,PI)/p.sensitivity,p.look_pitch/p.sensitivity));p.move_touch=Vector2(0,.85);await ticks(7)
 p.move_touch=Vector2.ZERO;return false
func select(i:int,confirm:bool=true)->bool:
 var pt:Vector3=c.root.position+c.nodes[i].point
 if not await walk(pt.x,pt.z-2.3):return false
 aim(pt);await ticks(4)
 print("CONCORD ACTION ",c.interaction(),"  index=",c.choice," actual=",p.position)
 g._listen_witness();await ticks(4)
 if confirm:g._listen_witness();await ticks(4)
 return f.profile.concord==Council.CHOICES[i].id
func run()->void:
 g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame;g.start_game(false);await ticks(30);p=g.player;f=g.world.frontiers;c=f.concord
 p.position=Vector3(66,1,80);await ticks(140)
 p.position=Map.world_point(Council.X,Council.Z-6,.1);p.velocity=Vector3.ZERO;await ticks(300)
 ck("physical concord shrine streamed",is_instance_valid(c.root))
 if not is_instance_valid(c.root):quit(1);return
 await select(0,true)
 ck("no choices before all echoes are earned",f.profile.concord=="" and not f.profile.select_concord("shelter",false))
 # Explicit fixture sets earned rewards to exercise main-story ending independently.
 for d in Data.REALMS:
  for id in d.req:f.profile.complete_anomaly(id,false)
  f.profile.complete_realm(d.id,false)
 ck("all six truths required for the main ending",f.profile.realm_rewards.size()==Data.REALMS.size())
 await ticks(6)
 await select(0,false)
 ck("first interaction previews without applying choice",f.profile.concord=="" and c.pending==0)
 g._listen_witness();await ticks(6)
 ck("confirmation applies Keeper covenant",f.profile.concord=="shelter")
 var hp=f.hp;f.take_damage(20,"TEST");await ticks(1)
 ck("Keeper changes damage by actual 10%",absf(hp-f.hp-18.0)<.02)
 var before=f.max_hp
 ck("second covenant chosen through actual input",await select(1))
 await ticks(8)
 ck("Weaver changes max HP and excludes Keeper",absf(f.max_hp-before-10.0)<.02 and f.profile.concord=="reunite")
 hp=f.hp;f.take_damage(10,"TEST");await ticks(1)
 ck("Keeper damage reduction no longer active",absf(hp-f.hp-10.0)<.02)
 ck("third covenant selected through actual input",await select(2))
 ck("Weaver bonus removed after switch",absf(f.max_hp-before)<.02)
 ck("persistent choice writes",f.profile.persist()==OK)
 var r=Profile.new();r.load_profile()
 ck("independent save restore preserves only final selection",r.concord=="free" and r.realm_rewards.size()==Data.REALMS.size())
 r.blocked=true
 ck("failed write cannot change active covenant",not r.select_concord("shelter",true) and r.concord=="free")
 ck("invalid covenant rejected",not r.select_concord("bogus",false))
 print("P09_CONCORD_GATE ",passed,"/",n," selection=",r.concord," actual_hp=",f.hp," max_hp=",f.max_hp)
 g.queue_free();await process_frame;await process_frame;quit(n-passed)
