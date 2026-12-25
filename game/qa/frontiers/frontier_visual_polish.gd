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
    await place(148,90,Map.world_point(145,112,4));await snap("01-ion-storm-heart")
    await place(254,80,Map.world_point(285,83,2));await snap("02-veil-real-tree")
    await place(498,62,Map.world_point(503,43,6));await snap("03-cinder-giant-court")
    # Actual opened map. Use no synthetic discovery flags; fixture positions cause observed visits.
    g.open_journal();await frames(5);await snap("04-atlas")
    print("FRONTIER_VISUAL_COMPLETE real Godot native renderer, positioning fixtures only")
    g.queue_free();await process_frame;quit()
