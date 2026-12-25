extends SceneTree
## Scripted normal-input route from the actual spawn. No positions/velocities of player or cargo written by QA.
var game:Node
var p:Node
var fails:=0
var assertions:=0
func _initialize()->void:call_deferred("run")
func ck(s:String,ok:bool)->void:
    assertions+=1
    print(("PASS " if ok else "FAIL ")+s)
    if not ok:fails+=1
func ticks(n:int)->void:
    for i in range(n):await physics_frame
func gaze(point:Vector3)->void:
    var d=(point-p.camera.global_position).normalized()
    var want_yaw=atan2(-d.x,-d.z);var want_pitch=asin(d.y)
    # Use the production look input, not direct camera transforms.
    var ydiff=wrapf(want_yaw-p.look_yaw,-PI,PI)
    var pdiff=want_pitch-p.look_pitch
    p.turn(Vector2(-ydiff/p.sensitivity,-pdiff/p.sensitivity))
func walk_to(dest:Vector3,tolerance:float=1.0)->bool:
    var began:Vector3=p.position
    for it in range(190):
        if game.completed:return true
        var flat=Vector3(dest.x-p.position.x,0,dest.z-p.position.z)
        if flat.length()<tolerance:
            p.move_touch=Vector2.ZERO
            await ticks(8)
            print("WALK reached ",dest," actual ",p.position)
            return true
        gaze(Vector3(dest.x,p.camera.global_position.y,dest.z))
        p.move_touch=Vector2(0,0.87)
        await ticks(12)
    p.move_touch=Vector2.ZERO
    print("WALK blocked ",dest," actual ",p.position," from ",began)
    return false
func obtain_and_deliver(i:int,route:Array[Vector3],carry_route:Array[Vector3])->bool:
    for point in route:
        if not await walk_to(point):return false
    var cell=game.world.cells[i]
    if not await walk_to(cell.position,3.3):return false
    gaze(cell.global_position)
    await ticks(2);p.tether()
    if p.held!=cell:
        print("TETHER failed to acquire cell ",i," target=",p.target," player ",p.position," cell ",cell.position)
        return false
    await ticks(35)
    for point in carry_route:
        if not await walk_to(point):return false
    var socket:Vector3=game.world.relay_pos[i]+Vector3(0,.95,0)
    gaze(socket)
    # Step towards socket; if blocked, walk a small arc around the target to obtain clear line of sight.
    for j in range(120):
        if not is_instance_valid(p.held):return false
        if game.world.can_dock(cell):
            p.move_touch=Vector2.ZERO;p.tether();await ticks(145)
            print("DOCK ",i," result=",game.world.connected[i]," player ",p.position)
            return game.world.connected[i]
        var t=Vector3(socket.x-p.position.x,0,socket.z-p.position.z)
        gaze(socket)
        if j>25 and game.world.dock_state(cell)=="blocked":
            p.move_touch=Vector2(.40 if j<65 else -.40,.08 if t.length()>4.2 else 0.0)
        else:p.move_touch=Vector2(0,.25) if t.length()>4.2 else Vector2.ZERO
        await ticks(8)
    p.move_touch=Vector2.ZERO
    print("DOCK blocked ",i," cell ",cell.position," target ",socket)
    return false
func witness(i:int,route:Array[Vector3])->bool:
    for point in route:
        if not await walk_to(point):return false
    var unit=game.world.witnesses[i]
    if not await walk_to(unit.home,2.6):return false
    gaze(unit.global_position+Vector3(0,1.18,0));await ticks(3)
    if not game.hud.interaction_available:return false
    var e:=InputEventScreenTouch.new();e.index=8;e.pressed=true;e.position=game.hud._listen_center();game.hud._input(e)
    e=InputEventScreenTouch.new();e.index=8;e.pressed=false;e.position=game.hud._listen_center();game.hud._input(e)
    await ticks(3)
    print("WITNESS ",i," decoded=",game.story.witnesses[i]," position=",p.position)
    return game.story.witnesses[i]

func touch_button(b:Button)->void:
    var e=InputEventScreenTouch.new();e.index=2;e.position=b.get_global_rect().get_center();e.pressed=true;game.hud._input(e)
    e.pressed=false;game.hud._input(e)
    await process_frame
func run()->void:
    game=load("res://scenes/Main.tscn").instantiate()
    root.add_child(game);await process_frame
    await touch_button(game.hud.menu_buttons[0])
    ck("PLAY opens actual mode submenu",game.hud.frontdoor_page=="play")
    await touch_button(game.hud.menu_buttons[0])
    ck("BEGIN JOURNEY opens native intro",game.state=="intro")
    # Intro skip is a supported action; build begins at the real player spawn.
    game.hud.intro_skip.emit()
    await ticks(60)
    p=game.player
    ck("new story starts at actual spawn",game.state=="play" and p.position.distance_to(game.world.spawn)<1.4)
    ck("first witness reached by normal controls",await witness(0,[Vector3(-7,0,18)]))
    var ok=await obtain_and_deliver(0,[Vector3(-2,0,16),Vector3(-5,0,10)],[Vector3(-5,0,-1),Vector3(-5,0,-5)])
    ck("relay 1 via normal locomotion, aim, Tether and Dock",ok)
    if ok:
        ck("second witness reached by normal controls",await witness(1,[Vector3(0,0,-2),Vector3(7,0,-1)]))
        ok=await obtain_and_deliver(1,[Vector3(0,0,-10),Vector3(8,0,-15)],[Vector3(10,0,-22),Vector3(16,0,-26)])
        ck("relay 2 via normal controls",ok)
    if ok:
        ck("third witness reached by normal controls",await witness(2,[Vector3(8,0,-30),Vector3(0,0,-31),Vector3(-8,0,-34)]))
        ok=await obtain_and_deliver(2,[Vector3(8,0,-30),Vector3(0,0,-30),Vector3(-13,0,-30)],[Vector3(-19,0,-35),Vector3(-23,0,-39)])
        ck("relay 3 via normal controls",ok)
    if ok:
        await ticks(130)
        ok=await walk_to(Vector3(0,0,-45.8),.7)
        if ok:ok=await walk_to(Vector3(0,1.04,-53),1.1)
        await ticks(20)
        print("FINALE POSITION ",p.position)
        ck("chapter reveal after walking up beacon ramp",ok and game.completed and p.position.y>.70)
        ck("complete witness ending displayed",game.story.witnesses.count(true)==3 and game.hud.ending_copy.contains("other Rayan"))
    var completed0=game.completed
    ck("actual clean profile checkpoint exists",FileAccess.file_exists("user://vesper_chapter01.cfg"))
    game.queue_free();await process_frame;await process_frame
    game=load("res://scenes/Main.tscn").instantiate();root.add_child(game);await process_frame
    await touch_button(game.hud.menu_buttons[0])
    ck("clean relaunch exposes Continue",game.hud.can_continue and game.hud.menu_buttons[0].text=="CONTINUE JOURNEY")
    await touch_button(game.hud.menu_buttons[0]);await ticks(10)
    ck("Chapter I completion and witnesses persisted; Chapter II opens",game.completed and game.world.connected.count(true)==3 and game.story.witnesses.count(true)==3 and is_instance_valid(game.world.frontiers) and game.state=="play")
    print("P21_CHAPTER1_RELAUNCH ",assertions-fails,"/",assertions," completed=",completed0," native normal-input route, not blind human")
    game.queue_free();await process_frame;await process_frame;call_deferred("quit",fails)
