extends SceneTree
## Native physical approaches from a labeled road fixture at each district.
## No earned world truth is granted by market interactions. Saved-state
## qualification uses one explicit archive fixture, not a campaign claim.
const Data=preload("res://scripts/chronology_data.gd")
const Reach=preload("res://scripts/chronology_reach.gd")
const Profile=preload("res://scripts/frontier_profile.gd")
const Culture=preload("res://scripts/chronology_market_data.gd")
var game:Node
var p:CharacterBody3D
var f:Node
var realms:Node
var market:Node3D
var n:=0
var passed:=0
var walked:=0.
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
func walk(at:Vector3,tol:float=.60,limit:int=240)->bool:
 for i in range(limit):
  var offset=at-p.position;offset.y=0.
  if offset.length()<tol:
   p.move_touch=Vector2.ZERO;await ticks(4);return true
  var v=offset.normalized();p.turn(Vector2(-wrapf(atan2(-v.x,-v.z)-p.look_yaw,-PI,PI)/p.sensitivity,p.look_pitch/p.sensitivity))
  p.move_touch=Vector2(0,.85)
  var origin=p.position;await ticks(6);walked+=origin.distance_to(p.position)
 p.move_touch=Vector2.ZERO;print("BLOCKED ",at," ",p.position);return false
func fixture_at(q:Vector3)->void:
 p.set_physics_process(false);p.position=Vector3(q.x,Reach.ground_height(q.x,q.z)+.20,q.z);p.velocity=Vector3.ZERO
 await ticks(250);p.set_physics_process(true);await ticks(8)
func wait_court(id:String)->bool:
 for i in range(240):
  if is_instance_valid(realms.reach.market):
   market=realms.reach.market
   if market.actors.has(id+"_merchant") and market.actors.has(id+"_citizen") and market.actors.has(id+"_guard"):return true
  await ticks(3)
 return false
func floor_ray(at:Vector3)->Dictionary:
 var query=PhysicsRayQueryParameters3D.create(at+Vector3.UP*2.,at-Vector3.UP*2.,1,[p.get_rid()])
 return p.get_world_3d().direct_space_state.intersect_ray(query)
func focus(id:String)->bool:
 if not market.actors.has(id):return false
 var a=market.actors[id]
 for i in range(12):
  if not is_instance_valid(a):return false
  var approach=a.position+Vector3(0,0,-2.2)
  if p.position.distance_to(a.position)>3.5:
   if not await walk(approach,.75,80):return false
  aim(a.position+Vector3.UP*a.stature*.72);await ticks(3)
  if not market.interaction().is_empty() and market.selected==id:return true
  await ticks(6)
 return false
func tap_civic()->bool:
 game._update_witness_target()
 if not game.hud._civic_prompt():return false
 var touch=InputEventScreenTouch.new()
 touch.index=8;touch.pressed=true;touch.position=game.hud.ui_offset+game.hud._fortress_prompt_rect().get_center()*game.hud.ui_scale
 game.hud._input(touch);touch.pressed=false;game.hud._input(touch)
 await ticks(4)
 return true
func run()->void:
 game=load("res://scenes/Main.tscn").instantiate();root.add_child(game);await process_frame;game.start_game(false);await ticks(30)
 p=game.player;f=game.world.frontiers;realms=f.realms
 p.position=Vector3(66,1,80);await ticks(240)
 var d0=Data.ALL_REALMS[0];var gate0=Data.gate_pos(d0)
 await fixture_at(gate0+Vector3(0,0,-20.))
 ck("nine civic courts ready and actual native population data",is_instance_valid(realms.reach.market) and realms.reach.market.courts.size()==9 and realms.reach.market.definitions.size()==27)
 if not is_instance_valid(realms.reach.market):quit(1);return
 market=realms.reach.market
 await ticks(100)
 var culture_shapes:Dictionary={};var ground_rays:=0
 for d in Data.ALL_REALMS:
  var q=market.courts[d.id];culture_shapes[q.culture.roof]=true
  ck(d.id+" native roof, terrain overlay, and solid supports",q.built and is_instance_valid(q.root) and is_instance_valid(q.root.get_node_or_null("CultureRoof_"+q.culture.roof)) and is_instance_valid(q.root.get_node_or_null("ConformingCourtPaving")))
 ck("nine distinct roof profiles",culture_shapes.size()==9)
 var snapshot_truth=f.profile.realm_rewards.duplicate(true)
 for d in Data.ALL_REALMS:
  var at=Data.gate_pos(d);var q=market.courts[d.id]
  await fixture_at(at+Vector3(0,0,-20.))
  ck(d.id+" 3 actual streamed roles",await wait_court(d.id) and market.actors.size()<=3)
  if not market.actors.has(d.id+"_citizen"):continue
  var positions={}
  for slot in ["merchant","citizen","guard"]:
   var a=market.actors[d.id+"_"+slot];positions[slot]=a.position
   ck(d.id+" "+slot+" actual imported animation and civilian collision",a.animation!=null and a.animation.is_playing() and a.is_on_floor() and not a.receive_hit(100,Vector3.ONE,true))
  await ticks(420)
  var moved=0
  for slot in positions:
   var a=market.actors[d.id+"_"+slot]
   if a.position.distance_to(positions[slot])>.36 or int(market.memory[a.expedition_id].work)>0:moved+=1
  ck(d.id+" distinct active civic routines",moved>=2)
  for x in [-5.,0.,5.]:
   for z in [-4.,-1.]:
    var pt=q.center+Vector3(x,Reach.ground_height(q.center.x+x,q.center.z+z),z)
    var hit=floor_ray(pt);ground_rays+=1
    ck(d.id+" native walking surface "+str(Vector2(x,z)),not hit.is_empty() and absf(hit.position.y-pt.y)<.35 and hit.normal.y>.65)
  ck(d.id+" ordinary approach from common road",await walk(q.center+Vector3(0,0,-4.)) and p.is_on_floor())
  if await focus(d.id+"_citizen"):
   var before=market.dialogue_count;var touched=await tap_civic()
   ck(d.id+" native contextual touch local account",touched and market.dialogue_count==before+1 and f.profile.market_lore.has(d.id))
  else:ck(d.id+" citizen aim",false)
  if await focus(d.id+"_guard"):
   var before=market.dialogue_count;var touched=await tap_civic()
   ck(d.id+" native contextual touch road watch",touched and market.dialogue_count==before+1)
  else:ck(d.id+" guard aim",false)
  if await focus(d.id+"_merchant"):
   var before=market.dialogue_count;var touched=await tap_civic()
   ck(d.id+" native contextual touch merchant requires earned truth",touched and market.dialogue_count==before+1 and not f.profile.market_services.has(d.id))
  else:ck(d.id+" merchant aim",false)
  ck(d.id+" no unauthorized world claim or gate approval",f.profile.realm_rewards==snapshot_truth and not realms.gates[d.id].approved)
  await walk(at+Vector3(0,0,-20.))
 ck("all 27 roles and 9 accounts exercised",f.profile.market_lore.size()==9 and market.spawn_count>=27 and market.unload_count>=24)
 ck("streaming budget and no actor falls",market.peak_actors<=3 and market.falls==0)
 # Explicit earned-realm fixture to isolate a finite service and atomic save.
 for id in d0.req:f.profile.complete_anomaly(id,false)
 f.profile.complete_realm(d0.id,false)
 await fixture_at(gate0+Vector3(0,0,-20.));await wait_court(d0.id)
 market=realms.reach.market
 await walk(market.courts[d0.id].center+Vector3(0,0,-4.))
 ck("returns to known stable merchant id",await focus(d0.id+"_merchant"))
 f.hp=50.;f.recovery=60.;f.persistent=true
 f.profile.blocked=true
 ck("service shown only for qualified injured player",market.interaction()=="REDEEM HOSPITALITY")
 await tap_civic()
 ck("failed save rolls back service and vitality",not f.profile.market_services.has(d0.id) and absf(f.hp-50.)<.1)
 f.profile.blocked=false
 await focus(d0.id+"_merchant")
 await tap_civic()
 ck("one-time real earned restoration",f.profile.market_services.has(d0.id) and absf(f.hp-85.)<.2 and market.service_count==1)
 f.hp=50.;f.recovery=60.;await focus(d0.id+"_merchant");await tap_civic()
 ck("repeat visit cannot farm hospitality",market.service_count==1 and absf(f.hp-50.)<.2)
 var loaded=Profile.new();loaded.load_profile()
 ck("independent save reload preserves accounts and spent hospitality",loaded.market_lore.size()==9 and loaded.market_services.has(d0.id) and loaded.realm_rewards.size()==1)
 game.hud.locale.set_language("ar");await ticks(60)
 ck("civic mission/role/title Arabic localization",game.hud.locale.text("REDEEM HOSPITALITY")!="REDEEM HOSPITALITY" and game.hud.locale.text(Culture.get_culture("mirage").title)!=Culture.get_culture("mirage").title)
 var sign=market.courts[d0.id].label
 var mer=market.actors.get(d0.id+"_merchant")
 ck("native Arabic 3D labels use the bundled Arabic glyph font",sign.font!=null and sign.font.has_char(0x0639) and sign.text==Culture.CULTURES.clockwork.ar_title and is_instance_valid(mer) and mer.health_label.font!=null and mer.health_label.font.has_char(0x0639))
 print("P23_CIVIC_COURTS ",passed,"/",n," walk_m=",walked," courts=",market.courts.size()," roles=",market.definitions.size()," spawns=",market.spawn_count," unloads=",market.unload_count," peak=",market.peak_actors," falls=",market.falls," work=",market.work_transitions," build_us=",market.max_build_us," spawn_us=",market.max_spawn_us," meshes=",market.total_court_meshes," solid=",market.total_court_solids," rays=",ground_rays)
 game.queue_free();await process_frame;await process_frame;quit(n-passed)
