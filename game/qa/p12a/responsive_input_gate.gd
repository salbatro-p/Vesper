extends SceneTree
var g:Node
var h:Control
var p:Node
var n:=0
var good:=0
func _initialize()->void:call_deferred("run")
func ck(s:String,v:bool)->void:
 n+=1
 if v:good+=1
 print(("PASS " if v else "FAIL ")+s)
func ticks(k:int)->void:
 for i in range(k):await physics_frame
func mouse_click(b:Button)->void:
 var pos=b.get_global_rect().get_center()
 var m=InputEventMouseMotion.new();m.position=pos;m.global_position=pos;root.push_input(m,true);await process_frame
 print("MOUSE_TARGET ",b.text," pos=",pos," viewport=",root.get_visible_rect()," hover=",root.gui_get_hovered_control())
 var e=InputEventMouseButton.new();e.position=pos;e.global_position=pos;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;root.push_input(e,true);await process_frame
 e=InputEventMouseButton.new();e.position=pos;e.global_position=pos;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=false;root.push_input(e,true);await process_frame
func touch(i:int,logical:Vector2,pressed:bool)->void:
 var e=InputEventScreenTouch.new();e.index=i;e.position=logical*h.ui_scale+h.ui_offset;e.pressed=pressed;h._input(e)
func drag(i:int,logical:Vector2,rel:Vector2)->void:
 var e=InputEventScreenDrag.new();e.index=i;e.position=logical*h.ui_scale+h.ui_offset;e.relative=rel*h.ui_scale;h._input(e)
func run()->void:
 g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame
 h=g.hud;g.vault.credits=100;g.vault.runs=3;g._sync_vault();g.open_vault();await process_frame
 # Native viewport GUI dispatch via actual position/event, not signal emit.
 await mouse_click(h.menu_buttons[3+6])
 ck("real mouse GUI dispatch selects Fieldwork tab",h.vault_page==6)
 if h.vault_page==6:
  await mouse_click(h.menu_buttons[0])
  ck("real mouse GUI dispatch purchases and equips survey scope",g.vault.owned.has("survey_scope") and g.player.upgrades.has("survey_scope") and g.vault.credits==84)
 else:ck("real mouse GUI purchase",false)
 await mouse_click(h.menu_buttons[-1])
 ck("real back button exits Vault",g.state=="menu")
 if g.state!="menu":g.close_vault()
 g.start_game(false);await ticks(45)
 p=g.player
 for dims in [Vector2(960,540),Vector2(1280,720),Vector2(2400,1080)]:
  h.size=dims;h._layout()
  var j=Vector2(125,h.design_size.y-122)
  var before=p.position
  touch(1,j,true);drag(1,j+Vector2(0,-54),Vector2(0,-54));await ticks(20)
  ck(str(dims)+" scaled joystick actually moves player",p.position.distance_to(before)>.45 and p.move_touch.y>.7)
  touch(1,j,false);ck(str(dims)+" release resets movement",p.move_touch==Vector2.ZERO)
  var aim0=p.look_yaw
  var q=Vector2(h.design_size.x*.64,h.design_size.y*.45)
  touch(2,q,true);drag(2,q+Vector2(45,3),Vector2(45,3));touch(2,q+Vector2(45,3),false)
  ck(str(dims)+" scaled camera motion works",absf(p.look_yaw-aim0)>.08)
  touch(3,h._chip_center(4),true);touch(3,h._chip_center(4),false)
  ck(str(dims)+" scaled Shear control target works",p.mode==4)
  touch(4,h._pause_center(),true)
  ck(str(dims)+" scaled pause works",g.state=="pause")
  g.resume_game();await ticks(2)
  ck(str(dims)+" resume restores active input",g.state=="play" and p.input_enabled and not paused)
 print("P12A_RESPONSIVE_INPUT_GATE ",good,"/",n)
 g.queue_free();await process_frame;await process_frame;quit(n-good)
