extends SceneTree
## Native Godot headless physics/UI gate. Specific interactions use explicit starting fixtures.
var main:Node
var checks:=0
var fails:=0
func check(name:String,ok:bool)->void:
    checks+=1
    if ok:print("PASS ",name)
    else:fails+=1;push_error("FAIL "+name)
func ticks(n:int)->void:
    for i in range(n):await physics_frame
func _initialize()->void:
    call_deferred("run")
func aim(p:Node, target:Vector3)->void:
    var d=(target-p.camera.global_position).normalized()
    p.look_yaw=atan2(-d.x,-d.z)
    p.rotation.y=p.look_yaw
    p.look_pitch=asin(d.y)
    p.head.rotation.x=p.look_pitch
func run()->void:
    main=load("res://scenes/Main.tscn").instantiate()
    root.add_child(main)
    await process_frame
    var w=main.world
    var p=main.player
    check("fresh title includes Story, Explore, Quality, Surge, Vault and Rift",main.hud.menu_buttons.size()==6 and main.state=="menu")
    check("external scene instances and 3 distinct cells",w.cache.size()>=15 and w.cells.size()==3)
    main.start_game(true)
    check("story opening transmission",main.state=="intro" and main.story.intro_index==1 and main.hud.speaker.contains("VESPER"))
    main._finish_intro()
    await ticks(70)
    check("new playable controller lands on pier",main.state=="play" and p.input_enabled and p.is_on_floor())
    var start:Vector3=p.position;p.move_touch=Vector2(0,1)
    await ticks(45);p.move_touch=Vector2.ZERO
    check("analog joystick moves character",p.position.distance_to(start)>2.5)
    # True physics tether fixture: place player at a clear point next to the existing delivery van.
    var car:RigidBody3D=null
    for b in w.props:
        if is_instance_valid(b) and b.get_meta("label","")=="Delivery van":car=b;break
    check("real native rigid vehicle and CCD",car!=null and car.continuous_cd)
    p.position=car.position+Vector3(0,-car.position.y,5.0);p.velocity=Vector3.ZERO
    await ticks(3);aim(p,car.global_position)
    p.tether()
    check("ray picks actual rigid body",p.held==car)
    var old_y:float=car.position.y
    p.look_pitch=.25;p.head.rotation.x=.25
    await ticks(70)
    check("spring raises vehicle without assigning transform",car.position.y>old_y+.30)
    p.tether()
    await ticks(2)
    print("throw_velocity ",car.linear_velocity.length()," held=",p.held)
    check("throw disengages and applies impulse",p.held==null and car.linear_velocity.length()>8.0)
    await ticks(20)
    # Native glass contact fixture. Place one existing crate clear of the sheet and propel it with a real impulse.
    var glass=w.glass_cells[0]
    # Isolated test projectile created using same production rigid-body builder; actual existing glass.
    var crate:RigidBody3D=w.rigid_model("wooden-crate","QA contact crate",glass.position+Vector3(0,-.35,-2.2),Vector3(.7,.7,.7),9.0)
    crate.gravity_scale=0
    await ticks(1)
    crate.body_entered.connect(func(other):print("QA CONTACT ",other.name," at ",crate.position," speed ",crate.linear_velocity.length()))
    crate.linear_velocity=Vector3.ZERO
    crate.apply_central_impulse(Vector3(0,0,16)*crate.mass)
    await ticks(45)
    print("glass_valid ",is_instance_valid(glass)," crate_position ",crate.position," impact_speed ",crate.get_meta("impact_speed",0))
    check("physical high-energy contact breaks glass",not is_instance_valid(glass) and w.score>=150)
    # All three real Area3D receivers: explicit fixture at mouth, then actual falling cell contact.
    for i in range(3):
        var cell:RigidBody3D=w.cells[i]
        cell.position=w.relay_pos[i]+Vector3(0,1.25,.25)
        cell.sleeping=false
        cell.linear_velocity=Vector3.ZERO
        await ticks(20)
        check("relay %d reads native overlapping correct cell"%(i+1),w.connected[i])
    check("three relays trigger narrative objective",main.story.delivered==3 and main.hud.objective.contains("Vesper Array"))
    await ticks(130)
    check("beacon gate rises physically",w.gate.position.y>7)
    main.pause_game()
    check("pause stops player and SceneTree",main.state=="pause" and paused and not p.input_enabled)
    main.set_quality(false)
    check("balanced graphic control changes renderer scale",root.scaling_3d_scale<.8)
    main.resume_game()
    check("resume releases pause",main.state=="play" and not paused and p.input_enabled)
    # pulse test on free local crate fixture, actual physics force.
    if is_instance_valid(crate):
        crate.gravity_scale=1
        p.position=Vector3(2,0,18);p.velocity=Vector3.ZERO
        crate.position=p.position+Vector3(3,.8,0);crate.linear_velocity=Vector3.ZERO
        p.begin_pulse();await ticks(55);p.end_pulse();await ticks(8)
        check("charged pulse applies native impulse",crate.linear_velocity.length()>1.5)
    # reach final terrace fixture checks final chapter reveal; not blind playthrough.
    p.position=Vector3(0,1.1,-53)
    await process_frame;await process_frame
    check("chapter ending activates from beacon proximity",main.completed and main.state=="ending")
    print("VESPER_GATE ",checks-fails,"/",checks," failures=",fails," fixture-based, not full blind playthrough")
    main.queue_free()
    await process_frame
    await process_frame
    call_deferred("quit",fails)
