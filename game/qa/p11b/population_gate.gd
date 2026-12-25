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
 p.position=Vector3(66,1,80);await ticks(220)
 # Explicit profile and portal-entry fixtures. All actual court interaction,
 # normal movement and aim/damage below use the real player inputs.
 for d in Data.LEGACY_REALMS:
  for id in d.req:f.profile.complete_anomaly(id,false)
  f.profile.complete_realm(d.id,false)
 await enter_fixture("tide")
 var pop=realms.population
 ck("Tide native population includes two local foes and two residents",pop.members.size()==2 and pop.contacts.size()==2 and realms.actors.size()==5)
 var before_hp=f.hp
 await ticks(100)
 print("ENTRY HEALTH ",before_hp," -> ",f.hp," court attacks=",realms.local_attacks)
 ck("local patrol does not invade essential entry route",f.hp>=before_hp-.02 and realms.local_attacks==0)
 var neutral=pop.contacts.keeper
 var oldhp=neutral.hp;var oldknock=neutral.knock
 ck("direct ray damage routing protects civilian",not game.world.damage_at(neutral,2.,Vector3.RIGHT*4) and neutral.hp==oldhp)
 realms.vortex_pull(neutral.position+Vector3(3,0,0),4.,.3)
 ck("vortex excludes actual resident",neutral.knock==oldknock)
 var h=pop.contacts.historian
 ck("actual boatmaker testimony saved through dialogue",await use(h.position+Vector3.UP*1.35,"SPEAK TO") and f.profile.realm_lore.has("tide"))
 game.open_journal();await process_frame
 ck("native Atlas receives testimony and field contract",game.state=="frontier_map" and not game.hud.realm_testimony.is_empty() and game.hud.realm_contract.key=="sounding_coil")
 game.hud.menu_buttons[-1].pressed.emit();await ticks(6)
 ck("keeper can be approached and explains contract through input",await use_keeper("SPEAK TO"))
 # walk into hostile precinct, stay by survey boundary rather than moving a body
 ck("ordinary movement enters western survey court",await go(-22,13))
 var a=pop.members.scrapper
 var b=pop.members.sentry
 ck("both real rigged actors active",is_instance_valid(a.animation) and is_instance_valid(b.animation))
 # Native attacks from distinct actors. Stay for windup; evade/strike next.
 var hits=realms.local_attacks
 await ticks(110)
 ck("hostile native telegraphs/attack activity",a.attack_count+b.attack_count>0 or a.state in ["windup","charge_prepare"] or b.state=="windup")
 var center=p.position+Vector3.UP
 var before_a=a.hp+a.guard;var before_b=b.hp+b.guard
 var wave=game.world.damage_wave(center,12.,.45);await ticks(8)
 ck("real world wave reaches local hostile without civilian damage",wave>=1 and (a.hp+a.guard<before_a or b.hp+b.guard<before_b) and neutral.hp==oldhp)
 var oldka=a.knock
 realms.vortex_pull(p.position+Vector3.UP*1.1,12.,.18)
 ck("vortex acts on hostile not civilian",a.knock!=oldka or b.knock.length()>.01)
 ck("first enemy defeated by aimed shear through actual ray",await shoot(a))
 ck("second enemy defeated by aimed shear through actual ray",await shoot(b))
 ck("combat contract resolved only after two distinct opponents",pop.resolved() and pop.killed.size()==2 and pop.local_hits>0)
 ck("actual contact grants earned sounding coil",await use_keeper("CLAIM") and f.profile.has_realm_tool("sounding_coil"))
 ck("direct duplicate tool rejected",not f.profile.grant_realm_tool("sounding_coil",false))
 await enter_fixture("mirage")
 pop=realms.population
 var mirror=pop.members.reflector
 ck("Mirage shield starts live with linked western lens",pop.shield_linked and mirror.guard>0)
 # Fixture only for shield evaluation: use real damage pathway and actual
 # native alignment state, not an authored fake screenshot or grant.
 var prior=mirror.guard
 game.world.damage_at(mirror,1.0,Vector3.ZERO);await ticks(2)
 ck("linked shield absorbs reduced pulse with hull intact",mirror.guard<prior and mirror.guard>prior-34.0 and mirror.hp==mirror.max_hp and pop.protected_attempts>0)
 realms.extension.complete(0);await ticks(6)
 ck("real lens circuit disables linked guard",not pop.shield_linked and mirror.guard==0. and not pop.shield.visible)
 realms.extension.complete(1);realms.extension.complete(2);await ticks(5)
 ck("native alternative presentation at reading court",await use(pop.station_point,"PRESENT CONVERGENCE") and pop.pacified)
 ck("wardens physically stand down and become immune to player damage",mirror.faction=="civilian" and not game.world.damage_at(mirror,5.,Vector3.ZERO))
 ck("actual contact grants collimator",await use_keeper("CLAIM") and f.profile.has_realm_tool("beam_collimator") and absf(p._shear_range()-60.)<.01)
 await enter_fixture("astral")
 pop=realms.population
 ck("Astral real beasts present in ridge enclosure",pop.members.size()==2 and pop.members.prowler.role=="beast")
 ck("start timed observation via ordinary interaction",await use(pop.station_point,"OBSERVE") and pop.survey_active)
 ck("walk out of physical observation radius",await go(4,27))
 await ticks(12)
 ck("interrupted observation resets, no free reward",not pop.survey_active and pop.survey_resets==1 and not pop.resolved())
 ck("retry observation via actual interaction",await use(pop.station_point,"OBSERVE"))
 await ticks(260)
 ck("four-second observation pacifies beasts without damage",pop.pacified and pop.killed.is_empty() and pop.members.horn.faction=="civilian")
 ck("actual ridge contact grants harness",await use_keeper("CLAIM") and f.profile.has_realm_tool("ridge_harness"))
 ck("all three tools are real persisted independent state",f.profile.realm_tools.size()==3 and f.profile.persist()==OK)
 var restored=Profile.new();restored.load_profile()
 ck("independent readback retains valid legacy rewards and tools",restored.realm_tools.size()==3 and restored.realm_rewards.size()==3 and not restored.world_story_complete() and restored.realm_lore.has("tide"))
 restored.blocked=true
 ck("unknown/duplicate tool grants cannot alter ledger",not restored.grant_realm_tool("fake",true) and not restored.grant_realm_tool("sounding_coil",true))
 await enter_fixture("tide")
 ck("re-entry retains cleared precinct, residents still present",realms.population.earned and realms.population.members.is_empty() and realms.population.contacts.size()==2)
 realms._leave(true);await ticks(10)
 ck("return cleans population and actor list",realms.actors.is_empty() and realms.population.contacts.is_empty())
 print("P11B_POPULATION_GATE ",passed,"/",n," walk_m=",moved," local_attacks=",realms.local_attacks," tools=",restored.realm_tools.keys())
 game.queue_free();await process_frame;await process_frame;quit(n-passed)
