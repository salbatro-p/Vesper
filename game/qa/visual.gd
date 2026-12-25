extends SceneTree
var main:Node
var out:String="res://qa/"
func _initialize()->void:call_deferred("run")
func wait_frames(n:int)->void:
    for i in range(n):await process_frame
func snap(name:String)->void:
    await RenderingServer.frame_post_draw
    var image=root.get_texture().get_image()
    var err=image.save_png(out+name+".png")
    print("CAPTURE ",name," ",image.get_size()," error=",err)
func aim(p:Node,target:Vector3)->void:
    var d=(target-p.camera.global_position).normalized()
    p.look_yaw=atan2(-d.x,-d.z);p.rotation.y=p.look_yaw;p.look_pitch=asin(d.y);p.head.rotation.x=p.look_pitch
func run()->void:
    main=load("res://scenes/Main.tscn").instantiate()
    root.add_child(main)
    await wait_frames(12);await snap("01-title")
    main.start_game(true)
    await wait_frames(8);await snap("02-intro")
    main._finish_intro()
    await wait_frames(30);await snap("03-play")
    var p=main.player
    var car:RigidBody3D
    for b in main.world.props:
        if is_instance_valid(b) and b.get_meta("label","")=="Delivery van":car=b;break
    p.position=car.position+Vector3(0,-car.position.y,5.5)
    p.velocity=Vector3.ZERO
    await wait_frames(3);aim(p,car.position);p.tether()
    p.look_pitch=.12;p.head.rotation.x=.12
    await wait_frames(42);await snap("04-tether")
    p.tether()
    await wait_frames(12);await snap("05-throw")
    main.pause_game()
    await wait_frames(5);await snap("06-pause")
    main.resume_game()
    p.position=Vector3(-11,0,1);p.velocity=Vector3.ZERO
    aim(p,Vector3(-22,2,-12))
    await wait_frames(4);await snap("07-exploration")
    print("VISUAL_COMPLETE native Godot desktop framebuffer, labelled interaction fixtures")
    main.queue_free();await process_frame;quit()
