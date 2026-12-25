extends SceneTree
## Real progression from menu: aim, move, cast, native AI attacks. No player/actor position or HP writes.
var g:Node
var p:Node
var r:Node
func _initialize()->void:call_deferred("run")
func ticks(n:int)->void:
    for i in range(n):await physics_frame
func aim(at:Vector3)->void:
    var d=(at-p.camera.global_position).normalized()
    p.turn(Vector2(-wrapf(atan2(-d.x,-d.z)-p.look_yaw,-PI,PI)/p.sensitivity,-(asin(d.y)-p.look_pitch)/p.sensitivity))
func tap(pos:Vector2)->void:
    var e:=InputEventScreenTouch.new();e.index=10;e.position=pos;e.pressed=true;g.hud._input(e)
    e=InputEventScreenTouch.new();e.index=10;e.position=pos;e.pressed=false;g.hud._input(e)
func choose_native(label:String)->bool:
    var chosen:Button
    for item in g.hud.menu_buttons:
        if item.text==label:chosen=item;break
    if not is_instance_valid(chosen):return false
    var pt=chosen.get_global_rect().get_center()
    for down in [true,false]:
        var e:=InputEventScreenTouch.new()
        e.index=0;e.position=pt;e.pressed=down
        root.push_input(e,true)
        await process_frame;await process_frame
    return true

func run()->void:
    g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame
    if not await choose_native("PLAY") or not await choose_native("RIFT INCURSION"):
        push_error("New Play menu did not launch Rift through native touch")
        g.queue_free();quit(1);return
    await ticks(90);r=g.world.rift;p=g.player
    var casts:=0;var seen_wave:=0
    var steps:=0
    var moved:=0.0
    var prev:Vector3=p.position
    while g.state=="play" and steps<440:
        steps+=1
        moved+=p.position.distance_to(prev);prev=p.position
        if seen_wave!=r.wave:seen_wave=r.wave;print("RIFT_WAVE ",seen_wave," hp=",r.hp," score=",r.score," position=",p.position)
        var target=r.nearest_hostile(p.position)
        if not is_instance_valid(target):
            p.move_touch=Vector2.ZERO;await ticks(18);continue
        var at=target.global_position+Vector3.UP*target.stature*.60
        aim(at)
        var d=target.global_position.distance_to(p.position)
        if d>22:p.move_touch=Vector2(0,.85)
        elif d<5:p.move_touch=Vector2(.45,-.75)
        else:p.move_touch=Vector2.ZERO
        await ticks(5)
        aim(at)
        var hit=p._ray(45)
        if p.power_cooldown<=0 and not hit.is_empty() and hit.collider==target:
            # Alternate relevant powers via the actual UI selector and cast input.
            var idx=3 if casts%4==0 else 4 if casts%4==1 else 5
            tap(g.hud._chip_center(idx));tap(g.hud._primary_center());casts+=1
        await ticks(13)
    p.move_touch=Vector2.ZERO
    print("P21_RIFT_NORMAL_ROUTE state=",g.state," victory=",g.hud.rift_success," waves=",r.wave," kills=",r.kills," hp=",r.hp," casts=",casts," movement_m=",moved," player_hits=",r.player_hits," enemy_hits=",r.hostile_hits," ally_hits=",r.ally_hits," reward=",r.reward)
    var ok=g.state=="rift_end" and g.hud.rift_success and r.wave==3 and r.kills==7 and casts>=4 and r.player_hits>=4 and r.reward>0
    if not ok:push_error("Rift route did not complete")
    g.queue_free();await process_frame;await process_frame;quit(0 if ok else 1)
