extends SceneTree
var main:Node
var out="res://qa/visual-0.2/"
func _initialize()->void:call_deferred("run")
func frames(n:int)->void:
    for i in range(n):await process_frame
func snap(name:String)->void:
    await RenderingServer.frame_post_draw
    var im=root.get_texture().get_image()
    print("CAPTURE ",name," ",im.get_size()," error=",im.save_png(out+name+".png"))
func aim(p:Node,point:Vector3)->void:
    var d=(point-p.camera.global_position).normalized()
    p.turn(Vector2(-wrapf(atan2(-d.x,-d.z)-p.look_yaw,-PI,PI)/p.sensitivity,-(asin(d.y)-p.look_pitch)/p.sensitivity))
func measure(tag:String)->void:
    await frames(15)
    var samples:Array[float]=[]
    var last:=Time.get_ticks_usec()
    for i in range(60):
        await RenderingServer.frame_post_draw
        var t=Time.get_ticks_usec();samples.append(float(t-last)/1000.0);last=t
    samples.sort()
    print("DESKTOP_SOFTWARE_METRIC ",tag," n=",samples.size()," p50_ms=",samples[30]," p95_ms=",samples[56]," p99_ms=",samples[59]," max_ms=",samples[59]," draws=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," prim=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
func run()->void:
    main=load("res://scenes/Main.tscn").instantiate();root.add_child(main)
    await frames(14);await snap("01-title")
    main.start_game(true);await frames(8);await snap("02-intro")
    main._finish_intro();await frames(20);await snap("03-play")
    var p=main.player;var w=main.world.witnesses[0]
    # Matched close-range camera fixture: no claim this is natural approach.
    p.position=Vector3(-8.6,0,18.0);p.velocity=Vector3.ZERO
    await frames(8);aim(p,w.global_position+Vector3(0,1.18,0));await frames(8);await snap("04-witness")
    if main.hud.interaction_available:main.hud.listen_requested.emit()
    await frames(8);await snap("05-recording")
    main.open_journal();await frames(4);await snap("06-journal")
    main.close_journal();await frames(6)
    p.position=Vector3(0,0,20);p.velocity=Vector3.ZERO;aim(p,Vector3(0,1.6,-38));await frames(10)
    await measure("cinematic")
    main.set_quality(false);await frames(20);await measure("balanced")
    main.set_quality(true)
    p.position=Vector3(51,0,-16);p.velocity=Vector3.ZERO;aim(p,Vector3(77,4,-45));await frames(10);await snap("07-coast")
    print("VISUAL_02_COMPLETE native desktop capture, not phone")
    main.queue_free();await process_frame;quit()
