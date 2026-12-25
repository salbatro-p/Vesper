extends SceneTree
var g:Node
var p:Node
var r:Node
var total:=0
var passed:=0
func _initialize()->void:call_deferred("run")
func ck(s:String,ok:bool)->void:
    total+=1
    if ok:passed+=1
    print(("PASS " if ok else "FAIL ")+s)
func ticks(n:int)->void:
    for i in range(n):await physics_frame
func aim(at:Vector3)->void:
    var d=(at-p.camera.global_position).normalized()
    p.turn(Vector2(-wrapf(atan2(-d.x,-d.z)-p.look_yaw,-PI,PI)/p.sensitivity,-(asin(d.y)-p.look_pitch)/p.sensitivity))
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
    var title_ok:=await choose_native("PLAY")
    var rift_ok:=await choose_native("RIFT INCURSION") if title_ok else false
    ck("Rift launches through native title touch and Play submenu",title_ok and rift_ok)
    if not rift_ok:g.queue_free();quit(1);return
    await ticks(120)
    r=g.world.rift;p=g.player
    ck("Rift enters actual arena and spawns first wave",g.rift_mode and r.wave==1 and r.remaining()==2)
    var ally:CharacterBody3D
    var enemy:CharacterBody3D
    for a in r.actors:
        if a.faction=="ally" and a.role=="elf":ally=a
        if a.faction=="hostile" and a.role=="raider":enemy=a
    ck("allied elf and dwarf and survivor exist",r.actors.filter(func(a):return a.faction=="ally").size()==2 and r.actors.filter(func(a):return a.faction=="civilian").size()==1)
    ck("animated source rigs instantiated",is_instance_valid(ally.animation) and ally.animation.get_animation_list().size()>=7 and is_instance_valid(enemy.animation))
    var hp0=ally.hp
    ck("player damage refuses ally",not g.world.damage_at(ally,5.0,Vector3.ONE) and ally.hp==hp0)
    # Known fixture state: approach actual enemy with input, not direct damage, to verify tether.
    var old=enemy.global_position
    p.position=enemy.position+Vector3(0,0,-5.0);p.velocity=Vector3.ZERO
    await ticks(3);aim(enemy.global_position+Vector3.UP*.8);await ticks(2)
    p.tether();await ticks(20)
    ck("native Tether suspends hostile CharacterBody",p.held_actor==enemy and enemy.grabbed and enemy.global_position.distance_to(old)>.1)
    p.tether();await ticks(15)
    ck("Tether throw releases enemy and reduces HP",not is_instance_valid(p.held_actor) and not enemy.grabbed and enemy.hp<enemy.max_hp)
    # Actual damage ray through ordinary current aim. No transform of enemy.
    if not enemy.dead:
        aim(enemy.global_position+Vector3.UP*.8);p.power_cooldown=0;p.cast_shear();await ticks(10)
    ck("a real power interacts with hostile HP",enemy.hp<enemy.max_hp and r.player_hits>0 or enemy.dead)
    # Simulate hostile attack on actual nearby player, no HP writes.
    var sentinel:Node
    for a in r.actors:
        if is_instance_valid(a) and a.role=="sentinel":sentinel=a
    var h=r.hp
    if is_instance_valid(sentinel) and not sentinel.dead:
        p.position=sentinel.position+Vector3(0,0,-3.5);p.velocity=Vector3.ZERO
        await ticks(160)
    ck("hostiles can attack the player with real AI",r.hp<h or r.hostile_hits>0)
    g.pause_game();var ph=r.hp;await process_frame;await process_frame
    ck("pause freezes encounter",g.state=="pause" and paused and r.hp==ph)
    g.resume_game()
    ck("resume returns to actual fight",g.state=="play" and not paused)
    print("P21_RIFT_ENTRY_GATE ",passed,"/",total," hostile_hits=",r.hostile_hits," player_hits=",r.player_hits)
    g.queue_free();await process_frame;await process_frame;quit(total-passed)
