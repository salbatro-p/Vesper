extends SceneTree
## Native engine + input gate, isolated profile. Combat/ceiling fixtures are not campaign play.
var game:Node
var p:CharacterBody3D
var h:Control
var checks:=0
var passes:=0
var events:Array[String]=[]
func _initialize():call_deferred("run")
func ck(label:String,ok:bool)->void:
 checks+=1;passes+=1 if ok else 0
 print(("PASS " if ok else "FAIL ")+label)
func ticks(n:int)->void:
 for i in range(n):await physics_frame
func touch(at:Vector2,index:int,pressed:bool)->void:
 var e:=InputEventScreenTouch.new();e.index=index;e.position=at*h.ui_scale+h.ui_offset;e.pressed=pressed
 root.push_input(e,true)
func tap(at:Vector2,index:int=9)->void:
 touch(at,index,true);touch(at,index,false)
func drag(at:Vector2,index:int,relative:Vector2)->void:
 var e:=InputEventScreenDrag.new();e.index=index;e.position=at*h.ui_scale+h.ui_offset;e.relative=relative*h.ui_scale
 root.push_input(e,true)
func aim(at:Vector3)->void:
 var d=(at-p.camera.global_position).normalized()
 p.turn(Vector2(-wrapf(atan2(-d.x,-d.z)-p.look_yaw,-PI,PI)/p.sensitivity,-(asin(d.y)-p.look_pitch)/p.sensitivity))
func solid(at:Vector3,sz:Vector3)->StaticBody3D:
 var b:=StaticBody3D.new();b.collision_layer=1;b.position=at
 var c:=CollisionShape3D.new();var shape:=BoxShape3D.new();shape.size=sz;c.shape=shape;b.add_child(c);game.world.add_child(b);return b
func run()->void:
 game=load("res://scenes/Main.tscn").instantiate();root.add_child(game);await process_frame
 game.start_rift();await ticks(90);p=game.player;h=game.hud
 p.ability_used.connect(func(s):events.append(s))
 var joy_sprint=false;var joy_crouch=false
 for e in InputMap.action_get_events("sprint"):
  if e is InputEventJoypadButton and e.button_index==JOY_BUTTON_LEFT_STICK:joy_sprint=true
 for e in InputMap.action_get_events("crouch"):
  if e is InputEventJoypadButton and e.button_index==JOY_BUTTON_RIGHT_STICK:joy_crouch=true
 ck("controller sprint and crouch are independently mapped",joy_sprint and joy_crouch)
 ck("native six weapon slots exactly replace Hook with Knife",p.ability_names==["TETHER","NOVA","KNIFE","VORTEX","SHEAR","ARC"])
 ck("FPP camera active and both hands visible in neutral",p.camera.current and p.hand.visible and p.left_hand.visible)
 var oldsize=h.size
 for dims in [Vector2(960,540),Vector2(1280,720),Vector2(1920,1080),Vector2(2400,1080)]:
  h.size=dims;h._layout()
  var centers=[h._jump_center(),h._hook_center(),h._sprint_center(),h._crouch_center(),h._primary_center()]
  var radii=[35.,35.,35.,35.,66.]
  var clear=true
  for i in range(centers.size()):
   var c:Vector2=centers[i];var r:float=radii[i]
   clear=clear and Rect2(Vector2.ZERO,h.design_size).encloses(Rect2(c-Vector2.ONE*r,Vector2.ONE*2*r))
   for j in range(i):clear=clear and c.distance_to(centers[j])>r+radii[j]
  for i in range(6):
   var c:Vector2=h._chip_center(i)
   for j in range(centers.size()):clear=clear and c.distance_to(centers[j])>33+radii[j]
  ck("nonoverlapping control hit regions "+str(dims),clear)
 h.size=oldsize;h._layout()
 var safe_area=h._safe_rect_for(h.size,Vector2(2400,1080),Rect2(120,36,2180,1000))
 h._apply_safe_layout(safe_area)
 var safe_controls=true
 for c in [h._move_center(),h._jump_center(),h._hook_center(),h._sprint_center(),h._crouch_center(),h._primary_center(),h._pause_center(),h._chip_center(0),h._chip_center(5)]:
  var physical=c*h.ui_scale+h.ui_offset
  safe_controls=safe_controls and safe_area.has_point(physical) and h.to_design(physical).distance_to(c)<.01
 ck("simulated display cutout maps all controls into safe viewport",safe_controls and h.ui_offset.x>0 and h.ui_offset.y>0)
 ck("asymmetric safe area does not move camera aim reticle", (h._reticle_center()*h.ui_scale+h.ui_offset).distance_to(h.size*.5)<.01 and Rect2(Vector2.ZERO,h.design_size).encloses(h._fortress_prompt_rect()))
 tap(h._chip_center(3))
 ck("real touch still selects Vortex with safe-area offset",p.mode==3)
 p.select_mode(0)
 h._layout()
 h.locale.set_language("ar")
 ck("Arabic Knife bag and mobility labels available",h.locale.text("KNIFE")!="KNIFE" and h.locale.text("WEAPONS BAG")!="WEAPONS BAG" and h.locale.text("CROUCH")!="CROUCH")
 h.locale.set_language("en")
 # Spawn/position fixture to isolate collision tests. Actual input and physics below.
 p.position=Vector3(0,.04,130);p.velocity=Vector3.ZERO;await ticks(10)
 var a=game.world.rift.nearest_hostile(p.position)
 ck("native hostile exists",is_instance_valid(a))
 if not is_instance_valid(a):quit(1);return
 a.set_physics_process(false)
 a.position=p.position+Vector3(0,0,7);await ticks(4)
 aim(a.global_position+Vector3.UP*a.stature*.55)
 await ticks(2)
 var hit=p._ray(20.)
 ck("aim ray reaches actual hostile",not hit.is_empty() and hit.collider==a)
 tap(h._chip_center(2));await ticks(2)
 ck("tap third chip selects Knife and visible viewmodel",p.mode==2 and p.knife_view.visible)
 var view=p.camera.get_viewport().get_visible_rect().size
 var grip=p.camera.unproject_position(p.knife_view.to_global(Vector3.ZERO))
 var tip=p.camera.unproject_position(p.knife_view.to_global(Vector3(0,.63,0)))
 var left=p.camera.unproject_position(p.left_hand.global_position)
 print("P24_FPP_SCREEN size=",view," grip=",grip," tip=",tip," left=",left)
 ck("projected grip and tip occupy the right side, left hand on left",grip.x>view.x*.5 and grip.x<view.x and tip.x>view.x*.5 and tip.x<view.x and tip.y>=0 and grip.y<view.y and grip.y>tip.y and left.x<view.x*.5 and left.y>view.y*.5)
 var health:float=a.hp+a.guard
 tap(h._primary_center());await ticks(1)
 ck("primary actually launches single game projectile",p.knife_in_flight and events.count("KNIFE")==1)
 tap(h._primary_center());await ticks(20)
 ck("hit damages hostile once and projectile is deleted",a.hp+a.guard<health and events.count("KNIFE_HIT")==1 and not p.knife_in_flight)
 ck("second tap during flight was rejected",events.count("KNIFE")==1)
 await ticks(40)
 var wall=solid((p.global_position+a.global_position)*.5+Vector3.UP*1.0,Vector3(4,3,.4));await ticks(3)
 aim(a.global_position+Vector3.UP*a.stature*.55);await ticks(2)
 health=a.hp+a.guard
 tap(h._primary_center());await ticks(20)
 ck("wall blocks thrown Knife with no enemy damage",is_equal_approx(a.hp+a.guard,health) and events.count("KNIFE_HIT")==1)
 await ticks(40)
 aim(wall.global_position);tap(h._hook_center());await ticks(2)
 ck("Hook actual traversal activates independently without changing Knife selection",p.grapple_on and p.mode==2 and events.has("ANCHOR"))
 tap(h._hook_center());await ticks(2)
 ck("Hook release cancels traversal",not p.grapple_on and p.mode==2)
 wall.queue_free();await ticks(3)
 a.position+=Vector3(100,0,100);await ticks(3)
 var ally:CharacterBody3D
 for candidate in game.world.rift.actors:
  if is_instance_valid(candidate) and candidate.faction!="hostile":
   ally=candidate;break
 ck("native allied character exists",is_instance_valid(ally))
 if is_instance_valid(ally):
  ally.set_physics_process(false);ally.position=p.position+Vector3(0,0,6);await ticks(4)
  aim(ally.global_position+Vector3.UP*ally.stature*.55);await ticks(2)
  var ah:float=ally.hp
  var ally_ray=p._ray(20.)
  ck("neutral/allied body actually intercepts ray",not ally_ray.is_empty() and ally_ray.collider==ally)
  tap(h._primary_center());await ticks(20)
  ck("Knife cannot damage allied actor",is_equal_approx(ah,ally.hp) and not p.knife_in_flight)
  ally.position+=Vector3(100,0,100)
 await ticks(40)
 aim(p.camera.global_position+Vector3.UP*60.0+Vector3.FORWARD*12)
 tap(h._primary_center());await ticks(75)
 ck("missed Knife expires and returns ready view with no phantom hit",not p.knife_in_flight and p.knife_view.visible and events.count("KNIFE_HIT")==1)
 # Isolated level floor for physics movement. No modifications to production collisions.
 var floor=solid(Vector3(0,11.5,130),Vector3(30,1,30))
 p.position=Vector3(0,12.03,130);p.velocity=Vector3.ZERO;await ticks(20)
 var stand_y:float=p.head.position.y
 tap(h._crouch_center());await ticks(30)
 ck("touch crouch reduces actual capsule and camera height",p.crouched and absf(p.body_shape.shape.height-1.12)<.01 and p.head.position.y<stand_y-.40)
 var ceiling=solid(p.position+Vector3.UP*1.42,Vector3(3,.25,3));await ticks(2)
 tap(h._crouch_center());await ticks(8)
 ck("ceiling prevents unsafe stand",p.crouched)
 ceiling.queue_free();await ticks(25)
 ck("standing restores full capsule after ceiling removed",not p.crouched and p.body_shape.shape.height>1.7)
 var j=h._move_center();touch(j,1,true);drag(j+Vector2(0,-60),1,Vector2(0,-60));await ticks(30)
 var normal_speed=Vector2(p.velocity.x,p.velocity.z).length()
 touch(h._sprint_center(),2,true);await ticks(33)
 var fast_speed=Vector2(p.velocity.x,p.velocity.z).length()
 ck("multitouch movement/sprint accelerates actual body",p.sprint_touch and p.sprint_active and fast_speed>normal_speed+1.0 and p.stamina<1.)
 touch(h._sprint_center(),2,false);touch(j,1,false);await ticks(20)
 ck("release clears sprint and movement",not p.sprint_touch and not p.sprint_active and p.move_touch==Vector2.ZERO)
 tap(h._jump_center());await ticks(2)
 ck("right-hand Jump produces actual upward velocity",p.velocity.y>1.5)
 touch(h._sprint_center(),4,true);game.pause_game();await process_frame
 ck("pause resets sprint touch",not p.sprint_touch and not p.sprint_active and h.touch_sprint==-1)
 game.resume_game();await ticks(2)
 # New gesture lifecycle checks: second finger must not steal charge;
 # switch/cancel must not cast a latent Nova.
 tap(h._chip_center(1));touch(h._primary_center(),3,true);await ticks(18)
 touch(h._primary_center(),4,true);touch(h._primary_center(),4,false);await ticks(4)
 ck("second finger cannot steal held primary gesture",h.touch_primary==3 and p.charging)
 var prior=events.count("PULSE")
 tap(h._chip_center(2),5);touch(h._primary_center(),3,false);await ticks(2)
 ck("changing weapon cancels charge without accidental Nova",not p.charging and p.charge==0. and events.count("PULSE")==prior)
 tap(h._chip_center(1));touch(h._primary_center(),3,true);await ticks(18)
 var canceled=InputEventScreenTouch.new();canceled.index=3;canceled.position=h._primary_center()*h.ui_scale+h.ui_offset;canceled.pressed=false;canceled.canceled=true;root.push_input(canceled,true);await ticks(2)
 ck("system-cancelled touch never casts retained charge",not p.charging and p.charge==0. and events.count("PULSE")==prior)
 print("P24_FPP ",passes,"/",checks," movement_speed=",normal_speed," sprint_speed=",fast_speed," events=",events)
 game.queue_free();await process_frame;await process_frame;quit(checks-passes)
