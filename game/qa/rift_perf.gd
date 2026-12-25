extends SceneTree
var g:Node
func _initialize()->void:call_deferred("run")
func sample(tag:String,cinematic:bool)->void:
    g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame
    g.start_rift();g.set_quality(cinematic);g.world.rift.wave_wait=.02
    for i in range(14):await RenderingServer.frame_post_draw
    var ms:Array[float]=[];var last=Time.get_ticks_usec()
    for i in range(40):
        await RenderingServer.frame_post_draw
        var now=Time.get_ticks_usec();ms.append(float(now-last)/1000.0);last=now
    ms.sort()
    print("RIFT_DESKTOP_METRIC ",tag," n=40 p50_ms=",ms[19]," p95_ms=",ms[37]," max_ms=",ms[39]," draws=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," primitives=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
    g.queue_free();await process_frame
func run()->void:
    await sample("balanced",false)
    await sample("cinematic",true)
    quit()
