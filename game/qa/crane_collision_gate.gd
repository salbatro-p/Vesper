extends SceneTree
var game:Node
var total:=0
var passed:=0
func _initialize()->void:call_deferred("run")
func ck(s:String,ok:bool)->void:
    total+=1
    if ok:passed+=1
    print(("PASS " if ok else "FAIL ")+s)
func ticks(n:int)->void:
    for i in range(n):await physics_frame
func run()->void:
    game=load("res://scenes/Main.tscn").instantiate();root.add_child(game);await process_frame
    game.start_game(false);await ticks(30)
    var w=game.world;var p=game.player
    ck("two crane collision bodies exist",w.cranes.size()==2)
    var counts:Array[int]=[]
    for body in w.cranes:
        var c:CollisionShape3D=body.get_children().filter(func(n):return n is CollisionShape3D)[0]
        counts.append(c.shape.get_faces().size()/3)
    ck("each concave collision has actual visual triangles",counts[0]>1000 and counts[1]>1000)
    # Scan from inside the quay towards the visible leg, without moving the crane.
    var hit:Dictionary={}
    var chosen_from:=Vector3.ZERO
    var dest:=Vector3.ZERO
    for z in range(-50,-22):
        var a=Vector3(30,1.05,float(z));var b=Vector3(54,1.05,float(z))
        var q:=PhysicsRayQueryParameters3D.create(a,b,1,[p.get_rid()])
        var h=p.get_world_3d().direct_space_state.intersect_ray(q)
        if not h.is_empty() and h.collider==w.cranes[1] and h.position.x>33 and h.normal.x<-.45:
            hit=h;chosen_from=a;dest=b;break
    ck("native ray detects a real crane leg at walking height",not hit.is_empty())
    if not hit.is_empty():
        print("CRANE LEG CONTACT ",hit.position," normal ",hit.normal)
        # QA fixture puts player 1.6m before the detected leg, then uses normal locomotion.
        p.position=Vector3(hit.position.x-1.6,0,hit.position.z)
        p.velocity=Vector3.ZERO
        await ticks(4)
        p.turn(Vector2(-wrapf(-PI*.5-p.look_yaw,-PI,PI)/p.sensitivity,-p.look_pitch/p.sensitivity))
        p.move_touch=Vector2(0,.65)
        var native_collision:=false
        for i in range(70):
            await ticks(1)
            for j in range(p.get_slide_collision_count()):
                if p.get_slide_collision(j).get_collider()==w.cranes[1]:native_collision=true
        p.move_touch=Vector2.ZERO
        ck("native player capsule encounters crane using ordinary movement",native_collision)
        print("CRANE PLAYER FINAL ",p.position," from ",chosen_from," target ",dest)
    print("CRANE_COLLISION_GATE ",passed,"/",total," faces=",counts)
    game.queue_free();await process_frame;quit(total-passed)
