extends SceneTree
## Native movement into danger, then no attacks. No HP/timer/transform writes.
var g:Node
var p:Node
var r:Node
func _initialize()->void:call_deferred("run")
func ticks(n:int)->void:
    for i in range(n):await physics_frame
func aim(at:Vector3)->void:
    var d=(at-p.camera.global_position).normalized()
    p.turn(Vector2(-wrapf(atan2(-d.x,-d.z)-p.look_yaw,-PI,PI)/p.sensitivity,-(asin(d.y)-p.look_pitch)/p.sensitivity))
func run()->void:
    g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame;g.start_rift();await ticks(95)
    p=g.player;r=g.world.rift;var old_vault=g.vault.credits
    for i in range(720):
        if g.state!="play":break
        var target=r.nearest_hostile(p.position)
        if is_instance_valid(target):
            aim(target.global_position+Vector3.UP*.7)
            p.move_touch=Vector2(0,.60) if p.position.distance_to(target.position)>2.2 else Vector2.ZERO
        await ticks(10)
    p.move_touch=Vector2.ZERO
    var lost=g.state=="rift_end" and not g.hud.rift_success and r.hostile_hits>0 and g.vault.credits==old_vault
    print("RIFT_LOSS ",lost," hp=",r.hp," actual_hits=",r.hostile_hits," wave=",r.wave," reward=",r.reward)
    if lost:
        g.hud.menu_buttons[0].pressed.emit();await process_frame;await process_frame;await ticks(90)
    var retry=lost and g.state=="play" and g.world.rift.hp==g.world.rift.max_hp and g.world.rift.kills==0
    print("RIFT_RETRY ",retry," fresh encounter")
    g.queue_free();await process_frame;quit(0 if lost and retry else 1)
