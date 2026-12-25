extends SceneTree
## Produce actual native Godot-rendered item thumbnails from runtime geometry.
const Art=preload("res://scripts/frontier_relic_art.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
 var viewport=SubViewport.new();viewport.size=Vector2i(256,256);viewport.transparent_bg=true
 viewport.own_world_3d=true;viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS;viewport.msaa_3d=Viewport.MSAA_4X
 root.add_child(viewport)
 var env=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color(0,0,0,0)
 env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color(.60,.70,.86);env.environment.ambient_light_energy=.8
 viewport.add_child(env)
 var light=DirectionalLight3D.new();light.rotation_degrees=Vector3(-35,-30,0);light.light_energy=1.7;viewport.add_child(light)
 var fill=DirectionalLight3D.new();fill.rotation_degrees=Vector3(-30,145,0);fill.light_color=Color(.28,.65,1);fill.light_energy=.8;viewport.add_child(fill)
 var camera=Camera3D.new();camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=1.30;viewport.add_child(camera);camera.position=Vector3(1.8,1.35,2.5);camera.look_at(Vector3(0,.04,0));camera.current=true
 for i in range(9):
  var art=Art.create(i);viewport.add_child(art)
  for j in range(3):await process_frame
  await RenderingServer.frame_post_draw
  var im=viewport.get_texture().get_image();print("RELIC_RENDER ",i," ",im.save_png("res://assets/textures/frontier_relics/relic_%02d.png"%i))
  art.queue_free();await process_frame
 viewport.queue_free();await process_frame;quit()
