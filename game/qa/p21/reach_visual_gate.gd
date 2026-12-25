extends SceneTree
## Actual Godot renderer from the integrated world (QA initial poses only).
## This is not a physical Android screenshot or complete story playthrough.
const Data=preload("res://scripts/chronology_data.gd")
const Reach=preload("res://scripts/chronology_reach.gd")
var game:Node
var p:Node
var f:Node
var realms:Node
var saved:=0
var out:String
func _initialize()->void:call_deferred("run")
func frames(k:int)->void:
 for i in range(k):await physics_frame
func aim(point:Vector3)->void:
 var v=(point-p.camera.global_position).normalized()
 p.turn(Vector2(-wrapf(atan2(-v.x,-v.z)-p.look_yaw,-PI,PI)/p.sensitivity,-(asin(v.y)-p.look_pitch)/p.sensitivity))
func snap(name0:String)->void:
 RenderingServer.render_loop_enabled=true
 for i in range(5):await process_frame
 await RenderingServer.frame_post_draw
 var im=root.get_texture().get_image()
 var status=im.save_png(out+"/"+name0+".png")
 if status==OK:saved+=1
 print("REACH_RASTER ",name0," ",im.get_size()," err=",status)
 RenderingServer.render_loop_enabled=false
func walk(at:Vector3,steps:int=120)->bool:
 for i in range(steps):
  var off=Vector3(at.x-p.position.x,0,at.z-p.position.z)
  if off.length()<.5:p.move_touch=Vector2.ZERO;await frames(4);return true
  var v=off.normalized()
  p.turn(Vector2(-wrapf(atan2(-v.x,-v.z)-p.look_yaw,-PI,PI)/p.sensitivity,p.look_pitch/p.sensitivity));p.move_touch=Vector2(0,.9)
  await frames(4)
 p.move_touch=Vector2.ZERO;return false
func tap_gate()->void:
 game._update_witness_target()
 var e=InputEventScreenTouch.new();e.index=6;e.pressed=true
 e.position=game.hud.ui_offset+game.hud._fortress_prompt_rect().get_center()*game.hud.ui_scale
 game.hud._input(e);e.pressed=false;game.hud._input(e)
func run()->void:
 out=OS.get_environment("VESPER_REACH_RASTER")
 if out.is_empty():quit(2);return
 DirAccess.make_dir_recursive_absolute(out)
 RenderingServer.render_loop_enabled=false
 game=load("res://scenes/Main.tscn").instantiate();root.add_child(game);await process_frame
 game.start_game(false);await process_frame;p=game.player;f=game.world.frontiers;realms=f.realms
 p.position=Vector3(66,1,80);await frames(130)
 var d=Data.get_realm("mirage");var at=Data.gate_pos(d)
 p.set_physics_process(false);p.position=Vector3(at.x,Reach.ground_height(at.x,at.z-15)+.08,at.z-15.);p.velocity=Vector3.ZERO
 await frames(180)
 p.set_physics_process(true);await frames(4)
 aim(at+Vector3.UP*6.5);await frames(3)
 await snap("01-mirage-actual-approach")
 if not await walk(at+Vector3(0,0,-3.7)):print("FAIL approach");quit(3);return
 aim(at+Vector3.UP*1.7-Vector3.FORWARD*.0);await frames(3);game._update_witness_target()
 print("LOCKED_PROMPT ",game.hud.interaction_label)
 await snap("02-mirage-locked")
 # Fixture prerequisites only: actual guard and OPEN actions still use touch.
 for id in d.req:f.profile.complete_anomaly(id,false)
 f.profile.complete_realm("verdant",false)
 await frames(4);tap_gate();await frames(4);game._update_witness_target()
 print("CLEARED_PROMPT ",game.hud.interaction_label)
 await snap("03-mirage-open-prompt")
 # Arabic contextual prompt on the same native UI.
 game.hud.locale.set_language("ar");game.hud._layout();await frames(3)
 game._update_witness_target();await snap("04-mirage-arabic-prompt")
 tap_gate()
 for i in range(45):
  if realms.active and not realms.building_realm and realms.gates[d.id].opening>.98:break
  await frames(16)
 aim(at+Vector3.UP*2.4);await frames(3)
 await snap("05-mirage-physical-open")
 if not await walk(at+Vector3(0,0,7),180):print("FAIL entry");quit(4);return
 aim(at+Vector3(0,2.7,40));await frames(4)
 await snap("06-mirage-inside")
 game.open_journal();game.hud._map_page(3);await frames(3)
 await snap("07-reach-atlas-ar")
 game.hud.locale.set_language("en");game.hud._layout();await frames(3)
 await snap("08-reach-atlas-en")
 print("P21_REACH_RASTER ",saved,"/8 physical_entry=",realms.crossed_threshold)
 var valid=saved==8 and realms.crossed_threshold
 game.queue_free();await process_frame;await process_frame;quit(0 if valid else 1)
