extends SceneTree
## Native visual composition fixture with actual world and authored architecture.
const Map=preload("res://scripts/frontier_map.gd")
const Arch=preload("res://scripts/frontier_architecture.gd")
var g:Node
var p:Node
var f:Node
var c:Node
var out="res://qa/p06/matched-visual/"
func _initialize()->void:call_deferred("run")
func frames(k:int)->void:
 for i in range(k):await process_frame
func aim(at:Vector3)->void:
 var d=(at-p.camera.global_position).normalized()
 p.turn(Vector2(-wrapf(atan2(-d.x,-d.z)-p.look_yaw,-PI,PI)/p.sensitivity,-(asin(d.y)-p.look_pitch)/p.sensitivity))
func snap(name0:String)->void:
 await RenderingServer.frame_post_draw
 var im=root.get_texture().get_image()
 print("ARCH_NATIVE_CAPTURE ",name0," ",im.get_size()," result=",im.save_png(out+name0+".png")," active=",f.chunk_roots.size())
 # Same fixed viewpoint, 30 actual rendered-frame wall-time samples after settling.
 var durations:Array[float]=[];var draw_peak=0;var primitives=0;var memory=0
 for i in range(30):
  var start=Time.get_ticks_usec()
  await process_frame
  durations.append(float(Time.get_ticks_usec()-start)/1000.0)
  draw_peak=maxi(draw_peak,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
  primitives=maxi(primitives,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
  memory=maxi(memory,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED))
 durations.sort()
 print("MATCHED_FRAME ",JSON.stringify({"view":name0,"frames":30,"p50_ms":durations[14],"p95_ms":durations[28],"max_ms":durations[29],"draws_peak":draw_peak,"primitives_peak":primitives,"vram_bytes":memory,"resident_rigs":c.resources.size(),"position":str(p.position),"yaw":p.look_yaw,"pitch":p.look_pitch,"hp":f.hp}))
func place(x:float,z:float,yoff:float=.75)->void:
 p.position=Map.world_point(x,z,yoff);p.velocity=Vector3.ZERO
 await frames(6)
 # Controlled screenshot fixture stages real content, not a normal-input route.
 for i in range(120):
  if f.assets.pending.is_empty() and f.assets.request_queue.is_empty() and f.warm_old.is_empty() and f.old_load_queue.is_empty() and f.warm_textures.is_empty() and f.texture_load_queue.is_empty() and c.warm.is_empty():break
  f._poll_warm();await process_frame
 for t in f.queue.duplicate():
  if not f.chunk_roots.has(t):f._load_chunk(t)
 f.queue.clear()
 for chunk in f.chunk_roots.values():
  for j in range(110):
   if chunk.complete or not chunk.advance_build():break
 await frames(8)
func camera_at(x:float,z:float,y:float,look:Vector3)->void:
 p.position=Vector3(x,y,z);p.velocity=Vector3.ZERO;aim(look)
 await frames(3)
func run()->void:
 g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await frames(4);g.start_game(false);await frames(5);p=g.player;f=g.world.frontiers;c=f.combat
 g.set_quality(false)
 await place(192,52)
 var d=Arch.site_for("sundered_lab");var level=Arch.top(d)
 await camera_at(192,52,Map.height(192,52)+.1,Vector3(192,level+5,27));await snap("world-01-foundry-backdrop")
 await place(334,52)
 d=Arch.site_for("root_shrine");level=Arch.top(d)
 await camera_at(334,50,Map.height(334,50)+.07,Vector3(334,level+5,26));await snap("world-02-veil-backdrop")
 await place(503,62)
 d=Arch.site_for("giant_court");level=Arch.top(d)
 await camera_at(503,61,Map.height(503,61)+.03,Vector3(503,level+5,27));await snap("world-03-crown-backdrop")
 print("ARCH_NATIVE_COMPLETE")
 g.queue_free();await process_frame;quit()
