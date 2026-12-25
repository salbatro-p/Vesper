extends SceneTree
## Native visual composition fixture with actual world and authored architecture.
const Map=preload("res://scripts/frontier_map.gd")
const Arch=preload("res://scripts/frontier_architecture.gd")
var g:Node
var p:Node
var f:Node
var c:Node
var out="res://qa/frontiers/visual-p04-final/"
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
func place(x:float,z:float,yoff:float=.75)->void:
 p.position=Map.world_point(x,z,yoff);p.velocity=Vector3.ZERO
 await frames(6)
 # Controlled screenshot fixture stages real content, not a normal-input route.
 for i in range(120):
  if f.assets.pending.is_empty() and f.assets.request_queue.is_empty() and f.warm_old.is_empty() and f.warm_textures.is_empty() and f.texture_load_queue.is_empty() and c.warm.is_empty():break
  f._poll_warm();await process_frame
 for t in f.queue.duplicate():
  if not f.chunk_roots.has(t):f._load_chunk(t)
 f.queue.clear()
 for chunk in f.chunk_roots.values():
  for j in range(110):
   if chunk.complete or not chunk.advance_build():break
 await frames(4)
func camera_at(x:float,z:float,y:float,look:Vector3)->void:
 p.position=Vector3(x,y,z);p.velocity=Vector3.ZERO;aim(look)
 await frames(3)
func run()->void:
 g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await frames(4);g.start_game(false);await frames(5);p=g.player;f=g.world.frontiers;c=f.combat
 g.set_quality(false)
 await place(111,88);aim(Vector3(104,4.5,103));await frames(3);await snap("01-foundry-approach")
 await place(192,52)
 var d=Arch.site_for("sundered_lab");var level=Arch.top(d)
 await camera_at(192,52,Map.height(192,52)+.1,Vector3(192,level+3.0,35));await snap("02-lab-exterior")
 await camera_at(190,39,level+.03,Vector3(191,level+2.7,29));await snap("03-lab-interior-balanced")
 g.set_quality(true);await frames(4);await snap("03b-lab-interior-cinematic");g.set_quality(false)
 await place(334,52)
 d=Arch.site_for("root_shrine");level=Arch.top(d)
 await camera_at(334,50,Map.height(334,50)+.07,Vector3(334,level+3.2,35));await snap("04-root-shrine")
 await camera_at(334,39,level+.05,Vector3(334,level+2.3,30));await snap("05-shrine-interior")
 await place(503,62)
 d=Arch.site_for("giant_court");level=Arch.top(d)
 await camera_at(503,61,Map.height(503,61)+.03,Vector3(503,level+5.0,36));await snap("06-crown-court")
 print("ARCH_NATIVE_COMPLETE")
 g.queue_free();await process_frame;quit()
