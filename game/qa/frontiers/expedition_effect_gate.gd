extends SceneTree
## Controlled profile fixture: native effect calculations and witness interactions.
## Separate from earned rewards, already tested in ordinary-input encounter_route.
const Map=preload("res://scripts/frontier_map.gd")
const Enc=preload("res://scripts/frontier_encounters.gd")
var g:Node
var p:Node
var f:Node
var c:Node
var n:=0
var passed:=0
var spoken:=""
func _initialize()->void:call_deferred("run")
func ck(s:String,b:bool)->void:
 n+=1
 if b:passed+=1
 print(("PASS " if b else "FAIL ")+s)
func ticks(k:int)->void:
 for i in range(k):await physics_frame
func aim(at:Vector3)->void:
 var d=(at-p.camera.global_position).normalized()
 p.turn(Vector2(-wrapf(atan2(-d.x,-d.z)-p.look_yaw,-PI,PI)/p.sensitivity,-(asin(d.y)-p.look_pitch)/p.sensitivity))
func unlock(id:String)->void:
 var d=Enc.get_def(id);f.profile.defeat(id,Map.world_point(d.x,d.z,.6),false);f.profile.claim(id,false)
func run()->void:
 g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame;g.start_game(false);await ticks(15)
 p=g.player;f=g.world.frontiers;c=f.combat
 f.witness_spoke.connect(func(name0:String,line:String):spoken=name0+" "+line)
 p.position=Map.world_point(92,75,.6);p.velocity=Vector3.ZERO;await ticks(250)
 for i in range(12):
  if c.witnesses.has("keeper_lyra"):break
  await ticks(60)
 print("WITNESS PROBE warm=",c.warm.keys()," resources=",c.resources.keys()," witnesses=",c.witnesses.keys()," active=",f.active," chunk=",f.chunk_roots.has(Map.tile_at(Map.world_point(100,75)))," player=",p.position," point=",c._spawn_point(Map.world_point(100,75),Enc.WITNESSES[0]))
 var w=c.witnesses.get("keeper_lyra")
 ck("neutral named witness instantiated in real world",is_instance_valid(w) and w.faction=="civilian")
 if is_instance_valid(w):
  p.position=w.position+Vector3(2.5,.2,0);p.velocity=Vector3.ZERO
  await ticks(8);aim(w.position+Vector3.UP*w.stature*.6);await ticks(2)
  ck("contextual Speak shown through physical ray",c.interaction()=="SPEAK")
  var e=InputEventAction.new();e.action="listen";e.pressed=true;g.hud._input(e);await ticks(2)
  ck("witness actual dialogue signal routed to HUD","LYRA" in spoken and "insulator" in spoken)
  ck("neutral cannot be harmed with power",not g.world.damage_at(w,3,Vector3.ZERO))
 var before=f.hp
 f.take_damage(20,"ION SURGE");var baseline=before-f.hp
 unlock("arc_keeper");before=f.hp;f.take_damage(20,"ION SURGE")
 ck("Arc Insulator reduces same native hazard hit by 25%",absf((before-f.hp)/baseline-.75)<.001)
 unlock("lab_remnant");f.take_damage(1,"QA");ck("Relay Cell reduces recovery delay",absf(f.recovery-1.95)<.05)
 unlock("veil_hunter");unlock("crown_titan");await ticks(2)
 ck("Heart and Sigil add 55 HP to real cap",absf(f.max_hp-175)<.01)
 unlock("null_scout");f.profile.bond(false);await ticks(90)
 ck("actual bonded scout spawned",is_instance_valid(c.scout))
 if is_instance_valid(c.scout):
  var original=c.scout.attack_damage
  unlock("root_oracle");await ticks(3)
  ck("Living Rune immediately increases active scout damage",c.scout.attack_damage>original)
  # Recalling through real switchyard action; no ledger-only success.
  p.position=Map.world_point(108,80,.5);p.velocity=Vector3.ZERO;await ticks(4)
  aim(Map.world_point(106,80,1));await ticks(2)
  ck("Recall offered at actual switchyard",c.interaction()=="RECALL SCOUT")
  c.interact();await ticks(12);ck("Recall removes active body",not f.profile.scout_active and not is_instance_valid(c.scout))
 print("EXPEDITION_EFFECT_GATE ",passed,"/",n)
 g.queue_free();await process_frame;await process_frame;quit(n-passed)
