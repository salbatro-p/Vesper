extends SceneTree
var main:Node
var fails:int=0
var count:int=0
func _initialize()->void:call_deferred("run")
func ck(s:String,ok:bool)->void:
    count+=1
    if ok:print("PASS ",s)
    else:fails+=1;push_error(s)
func ticks(n:int)->void:
    for i in range(n):await physics_frame
func run()->void:
    main=load("res://scenes/Main.tscn").instantiate()
    root.add_child(main);await process_frame
    main.QA=false # only this isolated Godot user profile; no owner's device or existing files.
    main.start_game(true);main._finish_intro();await ticks(30)
    var world=main.world
    var cell=world.cells[0]
    # Docking assistant test fixture: starts a real held cell 2.4m from its receiver, no transform writes after release.
    cell.position=world.relay_pos[0]+Vector3(0,1.2,2.4)
    cell.linear_velocity=Vector3.ZERO
    cell.angular_velocity=Vector3.ZERO
    main.player.position=world.relay_pos[0]+Vector3(0,0,5.4)
    main.player.velocity=Vector3.ZERO
    await ticks(2)
    var direction=(cell.global_position-main.player.camera.global_position).normalized()
    main.player.look_yaw=atan2(-direction.x,-direction.z);main.player.rotation.y=main.player.look_yaw
    main.player.look_pitch=asin(direction.y);main.player.head.rotation.x=main.player.look_pitch
    main.player.tether()
    ck("actual ray acquires cell at socket fixture",main.player.held==cell)
    ck("correct cell near socket exposes Dock action",world.can_dock(cell))
    main.player.tether()
    ck("dock transfers from held state to physical spring",main.player.held==null and world.docking.has(cell))
    await ticks(100)
    ck("actual spring docking activates relay",world.connected[0] and cell.freeze)
    var wrong=world.cells[1];wrong.position=world.relay_pos[0]+Vector3(0,1.2,1.4);wrong.linear_velocity=Vector3.ZERO
    ck("wrong cell at relay 01 cannot dock",not world.can_dock(wrong))
    await ticks(15)
    ck("wrong cell does not activate relay 02",not world.connected[1])
    ck("checkpoint file written",FileAccess.file_exists("user://vesper_chapter01.cfg"))
    main.return_menu()
    await process_frame;await process_frame;await process_frame
    ck("new title has Continue button",main.hud.menu_buttons.size()==7 and main.hud.menu_buttons[0].text.begins_with("CONTINUE"))
    main.continue_game()
    await ticks(15)
    ck("load restores correct relay and score",main.world.connected[0] and not main.world.connected[1] and main.world.score>=750 and main.state=="play")
    print("DOCK_SAVE_GATE ",count-fails,"/",count)
    main.queue_free();await process_frame;await process_frame
    call_deferred("quit",fails)
