extends SceneTree
const Map=preload("res://scripts/frontier_map.gd")
var p:Node
var g:Node
var f:Node
var passed:=0
var total:=0
var moved:=0.0
func _initialize():call_deferred("run")
func ticks(k:int)->void:
    for i in range(k):await physics_frame
func walk(px:float,z:float)->bool:
    for i in range(650):
        var diff=Vector3(px-p.position.x,0,z-p.position.z)
        if diff.length()<1.0:p.move_touch=Vector2.ZERO;await ticks(5);return true
        var prev:Vector3=p.position;var v=diff.normalized()
        p.turn(Vector2(-wrapf(atan2(-v.x,-v.z)-p.look_yaw,-PI,PI)/p.sensitivity,p.look_pitch/p.sensitivity))
        p.move_touch=Vector2(0,.8);await ticks(5);moved+=Vector2(prev.x-p.position.x,prev.z-p.position.z).length()
    p.move_touch=Vector2.ZERO;return false
func run()->void:
    g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame;g.start_game(false);await ticks(30);p=g.player;f=g.world.frontiers
    p.position=Vector3(66,1,80);await ticks(180)
    for px in Map.SOUTHLINE_PASSES:
        # Distinct geographical fixture at the previously playable road, then continuous input.
        p.position=Map.world_point(px,280,1.0);p.velocity=Vector3.ZERO;await ticks(250)
        var falls=f.spawn_falls
        var ok=await walk(px,364)
        total+=1
        if ok and falls==f.spawn_falls:passed+=1
        print(("PASS " if ok and falls==f.spawn_falls else "FAIL ")+"native player crossed passage "+str(px)+" at "+str(p.position))
    print("P15_PASS_ROUTES ",passed,"/",total," ordinary_motion_m=",moved," falls=",f.spawn_falls)
    g.queue_free();await process_frame;await process_frame;quit(total-passed)
