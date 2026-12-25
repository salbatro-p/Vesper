extends SceneTree
var game:Node
var total:=0
var pass_count:=0
func _initialize()->void:call_deferred("run")
func ticks(n:int)->void:
    for i in range(n):await physics_frame
func ck(s:String,ok:bool)->void:
    total+=1
    if ok:pass_count+=1
    print(("PASS " if ok else "FAIL ")+s)
func run()->void:
    game=load("res://scenes/Main.tscn").instantiate();root.add_child(game);await process_frame
    game.start_game(true);game._finish_intro();await ticks(30)
    var w=game.world;var p=game.player;var cell=w.cells[0]
    cell.position=w.relay_pos[0]+Vector3(0,1.2,2.4);cell.linear_velocity=Vector3.ZERO
    p.position=w.relay_pos[0]+Vector3(0,0,5.4);p.velocity=Vector3.ZERO
    await ticks(2)
    var d=(cell.global_position-p.camera.global_position).normalized()
    p.turn(Vector2(-wrapf(atan2(-d.x,-d.z)-p.look_yaw,-PI,PI)/p.sensitivity,-(asin(d.y)-p.look_pitch)/p.sensitivity))
    p.tether()
    ck("native ray captures the real echo cell",p.held==cell)
    var block:=StaticBody3D.new();var c:=CollisionShape3D.new();var shape:=BoxShape3D.new();shape.size=Vector3(.75,2.0,.35);c.shape=shape;block.add_child(c);block.position=w.relay_pos[0]+Vector3(0,1.0,1.25);w.add_child(block)
    await ticks(2)
    ck("solid blocks the socket line",w.dock_state(cell)=="blocked")
    p.tether()
    ck("blocked Dock keeps cell held instead of throwing",p.held==cell and not w.connected[0])
    block.queue_free();await ticks(4)
    ck("removing fixture obstruction restores valid Dock",w.can_dock(cell))
    p.tether();await ticks(120)
    ck("physical docking after clear path activates relay",w.connected[0] and cell.freeze)
    print("DOCK_OBSTRUCTION_GATE ",pass_count,"/",total)
    game.queue_free();await process_frame;quit(total-pass_count)
