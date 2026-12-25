extends SceneTree
var main:Node
var count:=0
var failed:=0
func _initialize()->void:call_deferred("run")
func ck(s:String,ok:bool)->void:
    count+=1
    if ok:print("PASS ",s)
    else:failed+=1;push_error("FAIL "+s)
func touch(h:Control,i:int,at:Vector2,pressed:bool)->void:
    var e:=InputEventScreenTouch.new();e.index=i;e.position=at;e.pressed=pressed;h._input(e)
func drag(h:Control,i:int,at:Vector2,relative:Vector2)->void:
    var e:=InputEventScreenDrag.new();e.index=i;e.position=at;e.relative=relative;h._input(e)
func ticks(n:int)->void:
    for i in range(n):await physics_frame
func run()->void:
    main=load("res://scenes/Main.tscn").instantiate();root.add_child(main);await process_frame
    # Actual menu Button signal routes into the new game entry.
    main.hud.menu_buttons[1].pressed.emit()
    await ticks(45)
    ck("real Explore menu Button starts free roam",main.state=="play" and main.player.input_enabled and not main.story_run)
    var h=main.hud;var p=main.player
    print("HUD SIZE ",h.size," root ",root.size)
    var center=Vector2(h.size.x*.09,h.size.y*.79)
    var old=p.position
    touch(h,1,center,true);drag(h,1,center+Vector2(0,-54),Vector2(0,-54));await ticks(45)
    print("MOVE CHECK ",h.touch_move," vector=",p.move_touch," delta=",p.position.distance_to(old))
    ck("touch drag drives native player movement",p.position.distance_to(old)>1.0)
    touch(h,1,center,false)
    ck("finger release clears move vector",p.move_touch==Vector2.ZERO)
    var yaw=p.look_yaw
    touch(h,2,Vector2(740,260),true);drag(h,2,Vector2(790,267),Vector2(50,7));touch(h,2,Vector2(790,267),false)
    ck("right drag changes camera yaw",absf(p.look_yaw-yaw)>.1)
    var pulse=h._chip_center(1);touch(h,3,pulse,true);touch(h,3,pulse,false)
    ck("radial Pulse chip changes power",p.mode==1)
    var action=h._primary_center();touch(h,4,action,true);await ticks(50)
    ck("hold contextual power charges",p.charging and p.charge>.5)
    touch(h,4,action,false)
    ck("release actually casts pulse",not p.charging and p.charge==0)
    touch(h,5,Vector2(112,h.size.y-250),true);touch(h,5,Vector2(112,h.size.y-250),false);await ticks(2)
    ck("touch Jump applies vertical velocity",p.velocity.y>1.5)
    touch(h,6,h._pause_center(),true)
    ck("pause touch changes state",main.state=="pause" and paused)
    main.hud.menu_buttons[0].pressed.emit()
    ck("Resume Button returns to controls",main.state=="play" and not paused)
    print("TOUCH_GATE ",count-failed,"/",count," sourced InputEvent fixtures")
    main.queue_free();await process_frame;await process_frame;call_deferred("quit",failed)
