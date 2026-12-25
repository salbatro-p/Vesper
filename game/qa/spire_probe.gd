extends SceneTree
var g:Node
var p:Node
var passed:=0
var n:=0
func _initialize()->void:call_deferred("run")
func ticks(k:int)->void:
    for i in range(k):await physics_frame
func check(s:String,v:bool)->void:
    n+=1;if v:passed+=1
    print(("PASS " if v else "FAIL ")+s)
func run()->void:
    g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame;g.start_rush();await ticks(35)
    p=g.player;var d=g.world.district;var s=d.structures[3]
    var roof:StaticBody3D=s.roof;var start:Vector3=roof.global_position
    check("licensed mesh is actual upper spire",roof.get_meta("model_slug","")=="modern-office-skyscraper")
    for i in [0,2]:
        var b:StaticBody3D=s.supports[i]
        var target:Vector3=b.global_position
        p.position=Vector3(target.x,0,target.z-5.0);p.velocity=Vector3.ZERO
        await ticks(4)
        var dir=(target-p.camera.global_position).normalized()
        p.turn(Vector2(-wrapf(atan2(-dir.x,-dir.z)-p.look_yaw,-PI,PI)/p.sensitivity,-(asin(dir.y)-p.look_pitch)/p.sensitivity))
        await ticks(2)
        var ray=p._ray(52.0)
        check("native Shear ray sees seam support %s"%i,not ray.is_empty() and ray.collider==b)
        p.power_cooldown=0;p.cast_shear()
        for tt in range(25):
            await ticks(1)
            if i==2 and tt<15:
                for debris in d.get_children():
                    if debris is RigidBody3D and debris.name.begins_with("Detached_ROOF") and debris.get_meta("extent",Vector3.ZERO).y>8:
                        print("SPIRE_TICK ",tt," pos=",debris.global_position," v=",debris.linear_velocity," angular=",debris.angular_velocity," mass=",debris.mass)

        check("support actually detached %s"%i,not is_instance_valid(b))
    await ticks(150)
    var found:RigidBody3D
    for b in d.get_children():
        if b is RigidBody3D and b.name.begins_with("Detached_ROOF") and b.get_meta("extent",Vector3.ZERO).y>8:found=b;break
    check("upper section became native rigid body",not is_instance_valid(roof) and is_instance_valid(found))
    if is_instance_valid(found):
        print("SPIRE displ ",found.global_position.distance_to(start)," pos=",found.global_position," rotation=",found.rotation)
        check("upper section falls or tilts measurably",(found.global_position.distance_to(start)>.5 or found.rotation.length()>.15) and found.global_position.distance_to(start)<58.0 and found.linear_velocity.length()<35.0 and found.global_position.y<45.0)
    print("SPIRE_GATE ",passed,"/",n)
    g.queue_free();await process_frame;quit(n-passed)
