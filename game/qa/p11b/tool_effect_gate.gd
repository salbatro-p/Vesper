extends SceneTree
const Data=preload("res://scripts/chronology_data.gd")
const Land=preload("res://scripts/chronology_landscape.gd")
const Profile=preload("res://scripts/frontier_profile.gd")
var g:Node
var p:Node
var f:Node
var r:Node
var n:=0
var good:=0
func _initialize()->void:call_deferred("run")
func ck(s:String,v:bool)->void:
 n+=1
 if v:good+=1
 print(("PASS " if v else "FAIL ")+s)
func ticks(k:int)->void:
 for i in range(k):await physics_frame
func aim(at:Vector3)->void:
 var v=(at-p.camera.global_position).normalized()
 p.turn(Vector2(-wrapf(atan2(-v.x,-v.z)-p.look_yaw,-PI,PI)/p.sensitivity,-(asin(v.y)-p.look_pitch)/p.sensitivity))
func enter_fixture(id:String)->void:
 if r.active:r._leave(true);await ticks(12)
 r.dressing.request(id)
 for i in range(500):
  r.dressing.poll()
  if r.dressing.ready(id):break
  await process_frame
 r._enter(Data.get_realm(id));await ticks(20)
func run()->void:
 g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame;g.start_game(false);await ticks(30);p=g.player;f=g.world.frontiers;r=f.realms
 p.position=Vector3(66,1,80);await ticks(170)
 for d in Data.LEGACY_REALMS:
  for id in d.req:f.profile.complete_anomaly(id,false)
  f.profile.complete_realm(d.id,false)
 # Tests are explicit fixtures; actual earned path is verified separately.
 var blocked=Profile.new();blocked.anomalies=f.profile.anomalies.duplicate();blocked.realm_rewards=f.profile.realm_rewards.duplicate();blocked.blocked=true
 ck("failed atomic grant rolls back unearned tool",not blocked.grant_realm_tool("beam_collimator",true) and blocked.realm_tools.is_empty())
 ck("failed testimony save rolls back discovery",not blocked.record_realm_lore("mirage",true) and blocked.realm_lore.is_empty())
 await enter_fixture("mirage")
 # Direct native target in unobstructed actual central corridor. Old 52m
 # ray stops short, earned collimator's 60m ray reaches the same target.
 var a=r.population.members.watch;a.set_physics_process(false)
 a.position=Vector3(2000,Land.height("mirage",0,62)+.1,62)
 p.position=Vector3(2000,Land.height("mirage",0,6)+.1,6);p.velocity=Vector3.ZERO;await ticks(8)
 aim(a.position+Vector3.UP*a.stature*.57);await ticks(2)
 var near=p._ray(52.0);var far=p._ray(60.0)
 print("DISTANCE ",p.camera.global_position.distance_to(a.position)," short=",near.get("collider")," long=",far.get("collider"))
 ck("actual unobstructed actor is beyond old ray but inside new ray",near.get("collider")!=a and far.get("collider")==a)
 var hp=a.hp
 p.power_cooldown=0.;p.shear_heat=0.;p.shear_overheated=false;p.cast_shear();await ticks(3)
 ck("old beam does not damage beyond range",a.hp==hp)
 ck("collimator effect grant fixture",f.profile.grant_realm_tool("beam_collimator",false))
 p.power_cooldown=0.;p.cast_shear();await ticks(3)
 ck("new beam actually damages native actor with aimed player input",a.hp<hp and p.shear_end.distance_to(a.position+Vector3.UP*a.stature*.57)<1.1)
 await enter_fixture("astral")
 p.position=Vector3(2000,Land.height("astral",0,40)+.1,40);p.velocity=Vector3.ZERO;r.clock=6.0;await ticks(3)
 var before=absf(p.realm_flow.x);print("WIND BEFORE ",before)
 ck("unmodified native high ridge flow is real",before>.30)
 f.profile.grant_realm_tool("ridge_harness",false);r.clock=6.0;await ticks(3)
 var after=absf(p.realm_flow.x);print("WIND AFTER ",after)
 ck("harness applies actual reduced crosswind velocity",absf(after/maxf(before,.01)-.35)<.035)
 r._leave(true);await ticks(5)
 print("P11B_TOOL_EFFECT_GATE ",good,"/",n)
 g.queue_free();await process_frame;await process_frame;quit(n-good)
