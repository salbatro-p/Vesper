extends SceneTree
## Native visual composition fixture with actual world and authored architecture.
const Map=preload("res://scripts/frontier_map.gd")
const Enc=preload("res://scripts/frontier_encounters.gd")
const Arch=preload("res://scripts/frontier_architecture.gd")
var g:Node
var p:Node
var f:Node
var c:Node
var out="res://qa/frontiers/visual-p04-releasecheck/"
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
func unlock(id:String)->void:
 var d=Enc.get_def(id);f.profile.defeat(id,Map.world_point(d.x,d.z,.6),false);f.profile.claim(id,false)
func clean_hud()->void:g.hud.notice_time=0;g.hud.line_time=0
func run()->void:
 g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await frames(4);g.start_game(false);await frames(5);p=g.player;f=g.world.frontiers;c=f.combat
 g.set_quality(true)
 await place(334,51)
 var d=Arch.site_for("root_shrine");var level=Arch.top(d)
 await camera_at(334,50,Map.height(334,50)+.07,Vector3(334,level+3.2,35));clean_hud();await snap("01-shrine-wedge")
 # Fixture-only unlocked relics for native visual corroboration; no false
 # gameplay claim. Warden attack/recall tested independently.
 unlock("veil_hunter");unlock("root_oracle");f.profile.bond_warden(false)
 await camera_at(334,42.8,level+.05,Vector3(334,level+1.5,37))
 await frames(12)
 if is_instance_valid(c.warden):
  aim(c.warden.position+Vector3.UP*1.6);await frames(3);clean_hud();await snap("02-warden")
 else:print("WARDEN CAPTURE NOT READY")
 await place(503,62)
 d=Arch.site_for("giant_court");level=Arch.top(d)
 await camera_at(503,61,Map.height(503,61)+.03,Vector3(503,level+5.0,36));clean_hud();await snap("03-court-wedge")
 await place(537,81)
 unlock("arc_keeper");unlock("crown_titan");f.profile.sync_relay("ion_relay",false);f.profile.sync_relay("grove_relay",false);f.profile.sync_relay("cinder_relay",false)
 await frames(8);aim(Map.world_point(540,83.2,4));await frames(3);clean_hud();await snap("04-relay-finale-visual-fixture")
 print("P04_FINAL_NATIVE_VISUAL")
 g.queue_free();await process_frame;quit()
