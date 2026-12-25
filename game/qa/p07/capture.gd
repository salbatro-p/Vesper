extends SceneTree
const Map=preload("res://scripts/frontier_map.gd")
var g:Node
var p:Node
var f:Node
func _initialize()->void:call_deferred("run")
func frames(k:int)->void:
 for i in range(k):await process_frame
func aim(at:Vector3)->void:
 var d=(at-p.camera.global_position).normalized()
 p.turn(Vector2(-wrapf(atan2(-d.x,-d.z)-p.look_yaw,-PI,PI)/p.sensitivity,-(asin(d.y)-p.look_pitch)/p.sensitivity))
func snap(name0:String)->void:
 await RenderingServer.frame_post_draw
 var im=root.get_texture().get_image()
 print("P07_NATIVE ",name0," ",im.get_size()," result=",im.save_png("res://qa/p07/visual/"+name0+".png"))
func run()->void:
 g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await frames(4);g.start_game(false);await frames(5);p=g.player;f=g.world.frontiers;g.set_quality(false)
 p.position=Vector3(66,1,80);p.velocity=Vector3.ZERO;await frames(45)
 for d in Map.POIS:
  if d.kind!="anomaly":continue
  p.position=Map.world_point(d.x,d.z-9.5,.1);p.velocity=Vector3.ZERO
  aim(Map.world_point(d.x,d.z,1.6));await frames(10)
  for i in range(150):
   if f.anomalies.sites.has(d.id) and f.queue.is_empty() and f.prop_queue.is_empty():break
   await process_frame
  aim(Map.world_point(d.x,d.z,1.4));await frames(4);await snap(d.id)
 g.open_journal();await frames(3);await snap("atlas")
 g.queue_free();await process_frame;quit()
