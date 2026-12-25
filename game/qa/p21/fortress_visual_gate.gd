extends SceneTree
## Native lit raster of the same fortress nodes used by the runtime. Independent
## geometry inspection fixture: not a gameplay screenshot or mobile benchmark.
const Kit=preload("res://scripts/chronology_fortresses.gd")
const Data=preload("res://scripts/chronology_data.gd")
func _initialize()->void:call_deferred("run")
func frames(n:int)->void:
 for j in range(n):await process_frame
func capture(out:String)->void:
 await RenderingServer.frame_post_draw
 var img=root.get_texture().get_image()
 var rc=img.save_png(out)
 print("NATIVE_RASTER ",out.get_file()," ",img.get_width(),"x",img.get_height()," save=",rc)
func run()->void:
 var target=OS.get_environment("VESPER_FORTRESS_RASTERS")
 if target.is_empty():quit(2);return
 DirAccess.make_dir_recursive_absolute(target)
 var stage:=Node3D.new();root.add_child(stage)
 var env:=WorldEnvironment.new();env.environment=Environment.new()
 env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color(.44,.58,.72)
 env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color(.77,.82,.91);env.environment.ambient_light_energy=.85
 stage.add_child(env)
 var light:=DirectionalLight3D.new();light.light_energy=1.15;light.light_color=Color(1,.92,.77);light.shadow_enabled=true;stage.add_child(light);light.position=Vector3(-18,24,-25);light.look_at(Vector3.ZERO)
 var floor0:=MeshInstance3D.new();var plane:=PlaneMesh.new();plane.size=Vector2(160,160);floor0.mesh=plane
 var floor_mat:=StandardMaterial3D.new();floor_mat.albedo_color=Color(.79,.65,.46);floor_mat.roughness=.94;floor_mat.albedo_texture=load("res://assets/textures/p12b/damp_beach_sand/Diffuse.jpg");floor_mat.uv1_scale=Vector3(38,38,1);floor0.material_override=floor_mat;stage.add_child(floor0)
 var camera:=Camera3D.new();camera.fov=66;camera.current=true;stage.add_child(camera)
 var kit=Kit.new()
 for d in Data.ALL_REALMS:
  var gate:=Node3D.new();stage.add_child(gate);var f=kit.build(gate,d,null,false)
  kit.set_near(f,true)
  env.environment.background_color=d.fog.lightened(.42)
  camera.position=Vector3(0,2.4,-22.8);camera.look_at(Vector3(0,7.4,0))
  await frames(10);await capture(target+"/"+d.id+"-approach.png")
  if d.id=="mirage":
   camera.position=Vector3(0,1.85,-11.3);camera.look_at(Vector3(0,5.0,0))
   await frames(6);await capture(target+"/mirage-close.png")
  kit.set_open_fraction(f,1.)
  camera.position=Vector3(8.2,3.6,-33.5);camera.look_at(Vector3(0,7.8,0))
  await frames(8);await capture(target+"/"+d.id+"-open.png")
  gate.queue_free();await frames(3)
 print("NATIVE FORTRESS RASTERS 19")
 quit()
