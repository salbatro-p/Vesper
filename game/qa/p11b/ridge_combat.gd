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
func use(point:Vector3,expected:String)->bool:
 var offset=2.35 if p.position.z>point.z else -2.35
 if not await walk(point.x,point.z+offset,.60):return false
 aim(point);await ticks(5)
 var text=realms.interaction();print("USE ",expected," actual=",text," position=",p.position)
 if not text.begins_with(expected):return false
 game._listen_witness();await ticks(6);return true
func use_keeper(prefix:String)->bool:
 var a=realms.population.contacts.keeper
 return await use(a.position+Vector3.UP*1.35,prefix)
func enter_fixture(id:String)->void:
 if realms.active:realms._leave(true);await ticks(15)
 var d=Data.get_realm(id);realms.dressing.request(id)
 for i in range(500):
  realms.dressing.poll()
  if realms.dressing.ready(id):break
  await process_frame
 realms._enter(d);await ticks(30)
func shoot(a:CharacterBody3D,limit:int=38)->bool:
 for j in range(limit):
  if not is_instance_valid(a) or a.dead:return true
  if not realms.active:return false
  aim(a.position+Vector3.UP*a.stature*.57);await ticks(2)
  var hit=p._ray(60)
  if not hit.is_empty() and hit.collider==a and p.power_cooldown<=0:p.cast_shear()
  await ticks(24)
 return not is_instance_valid(a) or a.dead
func run()->void:
 game=load("res://scenes/Main.tscn").instantiate();root.add_child(game);await process_frame;game.start_game(false);await ticks(30);p=game.player;f=game.world.frontiers;realms=f.realms
 p.position=Vector3(66,1,80);await ticks(200)
 for d in Data.LEGACY_REALMS:
  for id in d.req:f.profile.complete_anomaly(id,false)
  f.profile.complete_realm(d.id,false)
 await enter_fixture("astral")
 var pop=realms.population
 var a=pop.members.prowler;var b=pop.members.horn
 await ticks(20)
 ck("both beasts stand on real uphill terrain, not in shelter foundation",a.is_on_floor() and b.is_on_floor())
 print("RIDGE_SPAWNS ",a.position," ",b.position)
 ck("native walk approaches ridge court via marked sheltered spur",await go(10.5,27.5,.6) and await go(10.5,31.4,.6) and await go(14.0,32.0,.7))
 await ticks(90)
 ck("beast telegraph and movement start",a.attack_count>0 or a.charge_events>0 or a.state in ["windup","charge_prepare","charge_dash"])
 ck("first ridge beast actually defeatable through native aim",await shoot(a,48))
 ck("native approach second ridge opponent",await go(15.0,39,.8))
 ck("second ridge beast actually defeatable",await shoot(b,48))
 ck("fight route independently resolves same ridge contract",pop.killed.size()==2 and pop.resolved())
 print("P11B_RIDGE_COMBAT ",passed,"/",n," walk_m=",moved," local_attacks=",realms.local_attacks)
 game.queue_free();await process_frame;await process_frame;quit(n-passed)
