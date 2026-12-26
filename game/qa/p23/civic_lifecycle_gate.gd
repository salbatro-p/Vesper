extends SceneTree
## Normal runtime configuration and isolated fresh profile. Inter-district
## approach is a fixture; all menu and civic actions use real entry points.
const Profile=preload("res://scripts/frontier_profile.gd")
const Data=preload("res://scripts/chronology_data.gd")
const Reach=preload("res://scripts/chronology_reach.gd")
var game:Node
var p:CharacterBody3D
var f:Node
var market:Node3D
var n:=0
var passed:=0
func _initialize():call_deferred("run")
func ck(s:String,v:bool)->void:
 n+=1
 if v:passed+=1
 print(("PASS " if v else "FAIL ")+s)
func ticks(k:int)->void:
 for i in range(k):await physics_frame
func frames(k:int)->void:
 for i in range(k):await process_frame
func approach()->void:
 p=game.player;f=game.world.frontiers
 p.position=Vector3(66,1,80);await ticks(220)
 var at=Data.gate_pos(Data.ALL_REALMS[0])
 p.set_physics_process(false);p.position=Vector3(at.x-18.,Reach.ground_height(at.x-18.,at.z-15.5)+.25,at.z-15.5);p.velocity=Vector3.ZERO
 await ticks(340);p.set_physics_process(true);await ticks(6)
 market=f.realms.reach.market
 for i in range(150):
  if market.actors.has("clockwork_citizen"):break
  await ticks(3)
func run()->void:
 if FileAccess.file_exists(Profile.FILE):
  print("FAIL expected fresh profile");quit(2);return
 game=load("res://scenes/Main.tscn").instantiate();root.add_child(game);await process_frame
 game.start_game(false);await ticks(30);await approach()
 ck("normal gameplay profile is persistent and three court roles streamed",f.persistent and market.actors.size()==3)
 var a=market.actors.get("clockwork_citizen")
 ck("stable native citizen exists",is_instance_valid(a))
 if not is_instance_valid(a):quit(1);return
 # Labeled local focus fixture; actual touch request and save path.
 p.position=a.position+Vector3(0,.02,-2.5);p.velocity=Vector3.ZERO;await ticks(3)
 var v=(a.position+Vector3.UP*a.stature*.72-p.camera.global_position).normalized()
 p.turn(Vector2(-wrapf(atan2(-v.x,-v.z)-p.look_yaw,-PI,PI)/p.sensitivity,-(asin(v.y)-p.look_pitch)/p.sensitivity));await ticks(3)
 game._update_witness_target()
 ck("native civic context aimed at historian",game.hud._civic_prompt() and market.selected=="clockwork_citizen")
 var touch=InputEventScreenTouch.new();touch.index=8;touch.pressed=true
 touch.position=game.hud.ui_offset+game.hud._fortress_prompt_rect().get_center()*game.hud.ui_scale
 game.hud._input(touch);touch.pressed=false;game.hud._input(touch);await ticks(3)
 ck("actual touch persisted local account",f.profile.market_lore.has("clockwork") and FileAccess.file_exists(Profile.FILE))
 game.pause_game();var t=market.time;var pos=a.position
 await frames(40)
 ck("pause stops civic schedule and actor movement",game.state=="pause" and absf(market.time-t)<.001 and a.position.distance_to(pos)<.001)
 game.resume_game();await ticks(30)
 ck("resume advances schedule",game.state=="play" and market.time>t+.2)
 var old_market=market;var old_world=game.world
 game.pause_game();game.return_menu();await frames(14)
 ck("title disposes prior streamed court and world",game.state=="menu" and not is_instance_valid(old_market) and not is_instance_valid(old_world))
 game.start_game(false);await ticks(30);await approach()
 ck("new runtime reloads real civic record and keeps one roster",f.profile.market_lore.has("clockwork") and market.actors.size()==3 and market.definitions.size()==27)
 ck("market never grants realm truth or service on conversation",f.profile.realm_rewards.is_empty() and f.profile.market_services.is_empty())
 print("P23_CIVIC_LIFECYCLE ",passed,"/",n)
 game.queue_free();await frames(4);quit(n-passed)
