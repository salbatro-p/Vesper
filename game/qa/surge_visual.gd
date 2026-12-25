extends SceneTree
var g:Node
var p:Node
var w:Node
var out="res://qa/visual-0.3/"
func _initialize()->void:call_deferred("run")
func frames(n:int)->void:
    for i in range(n):await process_frame
func snap(name:String)->void:
    await RenderingServer.frame_post_draw
    var im=root.get_texture().get_image()
    print("CAPTURE ",name," ",im.get_size()," error=",im.save_png(out+name+".png"))
func aim(at:Vector3)->void:
    var d=(at-p.camera.global_position).normalized()
    p.turn(Vector2(-wrapf(atan2(-d.x,-d.z)-p.look_yaw,-PI,PI)/p.sensitivity,-(asin(d.y)-p.look_pitch)/p.sensitivity))
func fixture(pos:Vector3,look:Vector3)->void:
    p.release(false);p.grapple_on=false;p.position=pos;p.velocity=Vector3.ZERO
    await frames(3);aim(look);await frames(2)
func run()->void:
    g=load("res://scenes/Main.tscn").instantiate();root.add_child(g)
    await frames(10);await snap("01-title")
    g.start_rush();await frames(8);p=g.player;w=g.world
    await snap("02-city")
    var van:RigidBody3D
    for b in w.props:
        if is_instance_valid(b) and b.get_meta("label","")=="Breakwater van":van=b;break
    aim(van.global_position);p.tether();await frames(25);await snap("03-tether")
    p.release(false)
    await fixture(Vector3(-8,0,49),Vector3(-19,3,58))
    p.begin_pulse();await frames(38);await snap("04-nova-charge")
    p.end_pulse();await frames(3);await snap("05-nova-wave")
    await fixture(Vector3(-4,0,57),Vector3(3,1.2,72))
    p.power_cooldown=0;p.cast_vortex();await frames(10);await snap("06-vortex")
    await fixture(Vector3(0,1,94),Vector3(0,7,106))
    p.power_cooldown=0;p.cast_shear();await frames(1);await snap("07-shear")
    p.power_cooldown=0;p.cast_arc();await frames(2);await snap("08-arc")
    await frames(8)
    g._rush_tick(g.rush_left+1.0)
    await frames(3);await snap("09-score")
    g.open_vault();await frames(5);await snap("10-vault")
    print("VISUAL_SURGE_COMPLETE native desktop fixture captures; normal 90s route tested separately")
    g.queue_free();await process_frame;quit()
