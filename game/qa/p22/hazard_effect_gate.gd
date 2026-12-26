extends SceneTree
const Data=preload("res://scripts/chronology_data.gd")
const Land=preload("res://scripts/chronology_landscape.gd")
const Reach=preload("res://scripts/chronology_reach.gd")
const Profile=preload("res://scripts/frontier_profile.gd")
var game:Node
var f:Node
var p:Node
var r:Node
var n:=0
var passed:=0
func _initialize()->void:call_deferred("run")
func ck(s:String,ok:bool)->void:
 n+=1
 if ok:passed+=1
 print(("PASS " if ok else "FAIL ")+s)
func ticks(k:int)->void:
 for i in range(k):await physics_frame
func put(x:float,z:float)->void:
 p.position=r.ORIGIN+Vector3(x,Land.height(r.realm.id,x,z)+.1,z)
 p.velocity=Vector3.ZERO
func enter_fixture(id:String)->void:
 if r.active:r._leave(true);await ticks(14)
 var d=Data.get_realm(id);var at=Data.gate_pos(d)
 p.set_physics_process(false);p.position=Vector3(at.x,Reach.ground_height(at.x,at.z-7.)+.25,at.z-7.);p.velocity=Vector3.ZERO
 await ticks(280);p.set_physics_process(true);await ticks(6)
 r.dressing.request(id)
 for i in range(200):
  r.dressing.poll()
  if r.dressing.ready(id):break
  await process_frame
 r._enter(d)
 while r.building_realm:await process_frame
 # Hazard-only fixture: enter the already-built district without recording a real doorway crossing.
 r.crossed_threshold=true;put(0,5.);await ticks(6)
func run()->void:
 game=load("res://scenes/Main.tscn").instantiate();root.add_child(game);await process_frame;game.start_game(false);await ticks(30);p=game.player;f=game.world.frontiers;r=f.realms
 p.position=Vector3(66,1,80);await ticks(160)
 # Explicit hazard fixtures, separate from earned portal/route test.
 await enter_fixture("tide")
 put(0,26.0);await ticks(10)
 var before:Vector3=p.position;var hp=f.hp
 await ticks(80)
 ck("native tide current actually displaces player",p.position.x>before.x+.6 and r.extension.current_ticks>0)
 ck("native submerged current causes damage",f.hp<hp-.1 and r.hazard_hits>0)
 print("CURRENT_DELTA ",p.position-before," hp_loss=",hp-f.hp)
 # Emergency ramp at x=35, use normal movement north from canal.
 put(35,31);await ticks(5)
 p.look_yaw=PI;p.rotation.y=PI;p.move_touch=Vector2(0,.95)
 await ticks(130);p.move_touch=Vector2.ZERO;await ticks(5)
 ck("rescue ramp supports actual motor escape",p.position.z-r.ORIGIN.z>38 and p.position.y>-.5)
 # Fixture grants prerequisites to isolate utility effects, never player-route credit.
 for d in Data.LEGACY_REALMS:
  for id in d.req:f.profile.complete_anomaly(id,false)
  f.profile.complete_realm(d.id,false)
 f.profile.complete_realm("tide",false)
 f.hp=100.;f.max_hp=200.;f.recovery=0.;await ticks(60)
 ck("tide truth accelerates real realm vitality regen",absf(f.hp-103.75)<.20)
 await enter_fixture("mirage")
 put(26,37);await ticks(6);r.clock=8.5
 hp=f.hp;await ticks(40)
 ck("exposed mirage reflects damage in active phase",f.hp<hp-.1)
 print("MIRAGE_LOSS ",hp-f.hp)
 f.profile.complete_realm("mirage",false)
 ck("prism reward changes actual native shear heat factor",absf(p._chronology_heat_factor()-.8)<.01)
 p.shear_heat=0.;p.power_cooldown=0.;p.shear_overheated=false;p.cast_shear()
 ck("prism changes actual cast heat increment",absf(p.shear_heat-.096)<.005)
 await enter_fixture("astral")
 put(0,40);await ticks(5)
 r.clock=5.8;before=p.position;await ticks(55)
 ck("mountain gust changes real standing player movement",absf(p.position.x-before.x)>.35 and r.extension.gusts>0)
 print("WIND_DELTA ",p.position-before)
 f.profile.complete_realm("astral",false)
 hp=f.hp;f.take_damage(20,"ASTRAL WIND")
 ck("astral truth reduces real environmental damage by 15%",absf(hp-f.hp-17.0)<.015)
 f.hp=90;f.take_damage(20,"OTHER")
 ck("astral truth does not reduce unrelated damage",absf(f.hp-70.)<.01)
 # Re-enter completed tide from fixture; bridge must restore from earned ledger.
 await enter_fixture("tide")
 ck("reclaimed world retains unlocked return routes",r.claimed and r.extension.bridge_ready.size()==2 and r.extension.ready)
 r._leave(true);await ticks(8)
 ck("environmental motion cleared after return",p.realm_flow==Vector2.ZERO)
 print("P22_HAZARD_EFFECT ",passed,"/",n)
 game.queue_free();await process_frame;await process_frame;quit(n-passed)
