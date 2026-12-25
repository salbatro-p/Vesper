extends SceneTree
var main:Node
var p:Node
var passed:=0
var total:=0
func _initialize()->void:call_deferred("run")
func ck(s:String,ok:bool)->void:
    total+=1
    if ok:passed+=1
    print(("PASS " if ok else "FAIL ")+s)
func ticks(n:int)->void:
    for i in range(n):await physics_frame
func aim(point:Vector3)->void:
    var d=(point-p.camera.global_position).normalized()
    p.turn(Vector2(-wrapf(atan2(-d.x,-d.z)-p.look_yaw,-PI,PI)/p.sensitivity,-(asin(d.y)-p.look_pitch)/p.sensitivity))
func approach(w:Node)->void:
    for i in range(140):
        aim(w.global_position+Vector3(0,1.18,0))
        if p.global_position.distance_to(w.global_position)<2.65:break
        p.move_touch=Vector2(0,.65)
        await ticks(6)
    p.move_touch=Vector2.ZERO
    await ticks(6);aim(w.global_position+Vector3(0,1.18,0));await ticks(2)
func tap(h:Control,pos:Vector2)->void:
    var e:=InputEventScreenTouch.new();e.index=4;e.position=pos;e.pressed=true;h._input(e)
    e=InputEventScreenTouch.new();e.index=4;e.position=pos;e.pressed=false;h._input(e)
func run()->void:
    main=load("res://scenes/Main.tscn").instantiate();root.add_child(main);await process_frame
    main.QA=false # isolated test profile only
    main.start_game(true);main._finish_intro();await ticks(45);p=main.player
    var w=main.world.witnesses[0]
    var start=w.position
    ck("three actual witness bodies exist",main.world.witnesses.size()==3)
    ck("distant witness is not interactable",not main.hud.interaction_available)
    main._listen_witness()
    ck("out-of-range input cannot decode record",main.story.witnesses.count(true)==0)
    await ticks(45)
    ck("witness patrol moves physically",start.distance_to(w.position)>.10)
    await approach(w)
    ck("normal locomotion reaches witness and Listen appears",main.hud.interaction_available and main.witness_target==w)
    var blocker:=StaticBody3D.new();var shape:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(1.5,2.2,1.5);shape.shape=box;blocker.add_child(shape)
    blocker.position=(p.global_position+w.global_position)*.5+Vector3(0,1.0,0);main.world.add_child(blocker)
    await ticks(3);main._listen_witness()
    ck("solid obstruction prevents remote decode",main.story.witnesses.count(true)==0)
    blocker.queue_free();await ticks(5)
    var score=main.world.score
    tap(main.hud,main.hud._listen_center())
    ck("actual touch event decodes first witness",main.story.witnesses[0] and w.recorded and main.world.score==score+300)
    tap(main.hud,main.hud._listen_center())
    ck("replay does not duplicate score",main.world.score==score+300)
    ck("optional recording does not alter relay progress",main.world.connected.count(true)==0)
    tap(main.hud,main.hud._journal_center())
    ck("journal touch opens paused readable archive",main.state=="journal" and paused and main.hud.witness_records[0])
    main.hud.menu_buttons[0].pressed.emit()
    ck("journal back restores movement",main.state=="play" and not paused and p.input_enabled)
    main.return_menu();await process_frame;await process_frame;await process_frame
    main.continue_game();await ticks(15)
    ck("independent reload restores archive and score",main.story.witnesses[0] and main.world.witnesses[0].recorded and main.world.score==score+300)
    ck("undiscovered records remain locked",main.story.witnesses.count(true)==1)
    # Fixture verifies story branch without asserting normal route; no progression state changes to owner's save.
    var old=main.story.ending_text()
    for i in range(3):main.story.witnesses[i]=true
    ck("three archived testimonies change narrative ending",old!=main.story.ending_text() and main.story.ending_text().contains("other Rayan"))
    print("WITNESS_GATE ",passed,"/",total," player-position=",main.player.position," fixture obstruction only")
    main.queue_free();await process_frame;await process_frame;quit(total-passed)
