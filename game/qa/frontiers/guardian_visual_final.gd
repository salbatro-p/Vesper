extends SceneTree
## Native rendering fixture, no claim of independent playthrough.
const Enc=preload("res://scripts/frontier_encounters.gd")
const Map=preload("res://scripts/frontier_map.gd")
var g:Node
var p:Node
var f:Node
var c:Node
func _initialize()->void:call_deferred("run")
func frames(k:int)->void:
 for i in range(k):await process_frame
func aim(at:Vector3)->void:
 var d=(at-p.camera.global_position).normalized()
 p.turn(Vector2(-wrapf(atan2(-d.x,-d.z)-p.look_yaw,-PI,PI)/p.sensitivity,-(asin(d.y)-p.look_pitch)/p.sensitivity))
func snap(name0:String)->void:
 await RenderingServer.frame_post_draw
 var image=root.get_texture().get_image()
 print("GUARDIAN_NATIVE_CAPTURE ",name0," ",image.get_size()," result=",image.save_png("res://qa/frontiers/visual-p02-final/"+name0+".png"))
func place(x:float,z:float)->void:
 p.position=Map.world_point(x,z,.8);p.velocity=Vector3.ZERO;await frames(6)
 for i in range(25):
  if f.assets.pending.is_empty() and f.warm_old.is_empty() and c.warm.is_empty():break
  f._poll_warm();await process_frame
 for t in f.queue.duplicate():
  if not f.chunk_roots.has(t):f._load_chunk(t)
 f.queue.clear()
 for chunk in f.chunk_roots.values():
  for j in range(70):
   if chunk.complete or not chunk.advance_build():break
 await frames(16)
func actor_view(id:String,label:String)->void:
 var a=c.actors.get(id)
 if not is_instance_valid(a):
  # Native isolated visual fixture: same runtime actor factory, same terrain coordinates.
  # Natural spawning verified independently by guardian_fixture.gd.
  var d=Enc.get_def(id)
  var point=Map.world_point(d.x,d.z,.15)
  a=c._spawn(d,point,"hostile")
  print("FIXTURE ACTOR ",id," ",point)
  await frames(4)
 aim(a.position+Vector3.UP*a.stature*.55);await frames(5);await snap(label)
func run()->void:
 g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await frames(5);g.start_game(false);await frames(5);p=g.player;f=g.world.frontiers;c=f.combat
 g.set_quality(false)
 await place(110,87);await actor_view("null_scout","01-null-scout")
 await place(263,91);await actor_view("veil_hunter","02-veil-hunter")
 await place(501,71);await actor_view("crown_titan","03-crown-titan")
 # Actual map and archive buttons; no fabricated ownership.
 g.open_journal();await frames(3);await snap("04-terrain-atlas")
 for b in g.hud.menu_buttons:
  if "RELIC ARCHIVE" in b.text:b.pressed.emit();break
 await frames(3);await snap("05-relic-archive")
 print("GUARDIAN_VISUAL_DONE")
 g.queue_free();await process_frame;quit()
