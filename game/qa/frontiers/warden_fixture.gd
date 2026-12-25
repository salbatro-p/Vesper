extends SceneTree
## Controlled unlocked-relic fixture for the second companion (normal earned
## Scout and expedition finale are covered by independent natural-input routes).
const Map=preload("res://scripts/frontier_map.gd")
const Enc=preload("res://scripts/frontier_encounters.gd")
const Arch=preload("res://scripts/frontier_architecture.gd")
var g:Node
var p:Node
var f:Node
var c:Node
var n:=0
var passed:=0
func _initialize()->void:call_deferred("run")
func ticks(k:int)->void:
 for i in range(k):await physics_frame
func ck(s:String,b:bool)->void:
 n+=1
 if b:passed+=1
 print(("PASS " if b else "FAIL ")+s)
func unlock(id:String)->void:
 var d=Enc.get_def(id);f.profile.defeat(id,Map.world_point(d.x,d.z,.6),false);f.profile.claim(id,false)
func aim(at:Vector3)->void:
 var d=(at-p.camera.global_position).normalized()
 p.turn(Vector2(-wrapf(atan2(-d.x,-d.z)-p.look_yaw,-PI,PI)/p.sensitivity,-(asin(d.y)-p.look_pitch)/p.sensitivity))
func press_r()->void:
 var e=InputEventAction.new();e.action="listen";e.pressed=true;g.hud._input(e);await ticks(10)
func walk(x:float,z:float)->bool:
 for i in range(120):
  if Vector2(x-p.position.x,z-p.position.z).length()<1.1:p.move_touch=Vector2.ZERO;await ticks(5);return true
  aim(Vector3(x,p.camera.global_position.y,z));p.move_touch=Vector2(0,.82);await ticks(8)
 p.move_touch=Vector2.ZERO;return false
func place(x:float,z:float)->void:
 p.position=Map.world_point(x,z,.55);p.velocity=Vector3.ZERO;await ticks(420)
func run()->void:
 g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame;g.start_game(false);await ticks(30);p=g.player;f=g.world.frontiers;c=f.combat
 await place(90,80)
 unlock("null_scout");unlock("arc_keeper");f.profile.bond(false)
 unlock("veil_hunter")
 ck("second companion needs two distinct earned relics",not f.profile.bond_warden(false))
 unlock("root_oracle")
 await place(334,43.8)
 # Look away from optional record and towards open shrine approach.
 aim(Map.world_point(334,50,1));await ticks(5)
 print("WARDEN ACTION ",c.interaction()," pos=",p.position)
 ck("visible Warden bond at actual Shrine",c.interaction()=="BOND WARDEN")
 await press_r()
 for i in range(12):
  if is_instance_valid(c.warden):break
  await ticks(60)
 ck("actual second nonhuman companion spawns, scout switched off",is_instance_valid(c.warden) and c.warden.role=="beast" and not f.profile.scout_active and f.profile.warden_active and not is_instance_valid(c.scout))
 if is_instance_valid(c.warden):
  ck("Warden has distinct melee role, health and actual animation",c.warden.attack_damage==31 and c.warden.max_hp==205 and c.warden.animation.has_animation("Charge_Prepare"))
  ck("cannot target or harm bonded warden using player damage",not g.world.damage_at(c.warden,3,Vector3.ZERO))
 var before=c.warden_hits
 await place(344,88)
 # Real combat fixture: position the player in the open clearing after native spawn.
 # No actor position/health write; Warden follows and attacks by native AI.
 if c.warden_hits==before:
  p.position=Map.world_point(352,95,.5);p.velocity=Vector3.ZERO;await ticks(350)
 print("WARDEN TARGETS ",c.actors.keys()," beast_state=",c.warden.state if is_instance_valid(c.warden) else "gone")
 print("WARDEN ASSIST hits=",c.warden_hits-before," Warden=",c.warden.position if is_instance_valid(c.warden) else Vector3.INF," player=",p.position)
 ck("Warden actual attack on hostile",c.warden_hits>before)
 await place(334,43.8);aim(Map.world_point(334,50,1));await ticks(6)
 ck("recall is available at real shrine",c.interaction()=="RECALL WARDEN")
 await press_r();await ticks(20)
 ck("recall removes animal body",not f.profile.warden_active and not is_instance_valid(c.warden))
 # Record interaction: genuine position on native architecture floor.
 var log0=f.mission.logs.get("root_record")
 if is_instance_valid(log0):
  p.position=Vector3(334,Arch.top(Arch.site_for("root_shrine"))+.05,33.9);p.velocity=Vector3.ZERO;await ticks(10)
  aim(log0.position);await ticks(3);print("LOG_ACTION ",c.interaction())
  ck("optional native shrine record offers decode",c.interaction()=="DECODE RECORD")
  await press_r();ck("optional record stored from input",f.profile.records.has("root_record"))
 else:ck("optional shrine record instantiated",false)
 print("WARDEN_FIXTURE ",passed,"/",n," actual_warden_hits=",c.warden_hits)
 g.queue_free();await process_frame;await process_frame;quit(n-passed)
