extends SceneTree
## Native visual inspection fixture; natural input expedition tested independently.
const Map=preload("res://scripts/frontier_map.gd")
var g:Node
var p:Node
var f:Node
var out="res://qa/frontiers/visual/"
func _initialize()->void:call_deferred("run")
func frames(n:int)->void:
    for i in range(n):await process_frame
func snap(name:String)->void:
    await RenderingServer.frame_post_draw
    var im=root.get_texture().get_image()
    print("FRONTIER_CAPTURE ",name," ",im.get_size()," error=",im.save_png(out+name+".png")," loaded=",f.chunk_roots.size())
func gaze(at:Vector3)->void:
    var d=(at-p.camera.global_position).normalized()
    p.turn(Vector2(-wrapf(atan2(-d.x,-d.z)-p.look_yaw,-PI,PI)/p.sensitivity,-(asin(d.y)-p.look_pitch)/p.sensitivity))
func place(x:float,z:float,target:Vector3)->void:
    p.position=Map.world_point(x,z,1.0) if x>=76 else Vector3(x,1,z)
    p.velocity=Vector3.ZERO
    # Rendering fixture: finish the real staged builder directly after the streaming
    # transition, so software rendering does not spend hundreds of frames waiting.
    # Native traversal and timed streaming are tested separately, not claimed here.
    await frames(4)
    for i in range(25):
        if f.assets.pending.is_empty() and f.warm_old.is_empty():break
        f._poll_warm();await process_frame
    for t in f.queue.duplicate():
        if not f.chunk_roots.has(t):f._load_chunk(t)
    f.queue.clear()
    for chunk in f.chunk_roots.values():
        for j in range(70):
            if chunk.complete:break
            if not chunk.advance_build():break
    await process_frame
    gaze(target);await frames(5)
func run()->void:
    g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await frames(5);g.start_game(false);await frames(5);p=g.player;f=g.world.frontiers
    g.set_quality(false)
    await place(48,80,Vector3(103,3,80));await snap("01-physical-gate")
    await place(116,81,Map.world_point(145,112,3));await snap("02-foundry")
    await place(152,95,Map.world_point(145,112,4));await snap("03-storm-heart")
    await place(252,80,Map.world_point(289,83,2));await snap("04-veil-entry")
    await place(277,98,Map.world_point(285,117,5));await snap("05-whisper-pool")
    await place(324,61,Map.world_point(334,43,4));await snap("06-root-shrine")
    await place(411,80,Map.world_point(454,84,2));await snap("07-cinder-pass")
    await place(482,74,Map.world_point(503,50,5));await snap("08-giant-court")
    # Actual opened map. Use no synthetic discovery flags; fixture positions cause observed visits.
    g.open_journal();await frames(5);await snap("09-atlas")
    print("FRONTIER_VISUAL_COMPLETE real Godot native renderer, positioning fixtures only")
    g.queue_free();await process_frame;quit()
