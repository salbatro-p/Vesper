extends SceneTree
## Native gameplay raster fixtures of real attack phases, measured in engine.
## The camera/player setup and wave advancement here are fixtures, not a route.
var g:Node
var p:Node
var r:Node
var out:String
var checks:=0
var captures:=0
func _initialize()->void:call_deferred("run")
func ticks(n:int)->void:
 for _i in range(n):await physics_frame
func aim(at:Vector3)->void:
 var d=(at-p.camera.global_position).normalized()
 p.turn(Vector2(-wrapf(atan2(-d.x,-d.z)-p.look_yaw,-PI,PI)/p.sensitivity,-(asin(d.y)-p.look_pitch)/p.sensitivity))
func role(name:String)->CharacterBody3D:
 for a in r.actors:
  if is_instance_valid(a) and not a.dead and a.faction=="hostile" and a.role==name:return a
 return null
func advance_wave()->void:
 for a in r.actors.duplicate():
  if is_instance_valid(a) and a.faction=="hostile" and not a.dead:a.receive_hit(a.max_hp+a.guard+100,Vector3.ZERO,true)
 await ticks(8);r.wave_wait=.01;await ticks(9)
func watch(a:CharacterBody3D,dist:float,wanted:String,delay:int,shot:String)->bool:
 if not is_instance_valid(a):
  print("FAIL missing actor ",shot);return false
 # Camera approach only. The actor's own state, physics, attack and warning
 # are never assigned here. Isolate the chosen actor from other attacks.
 for other in r.actors:
  if is_instance_valid(other) and other!=a:other.set_physics_process(false)
 p.release(false);p.grapple_on=false;p.position=a.global_position+Vector3(0,.05,-dist);p.velocity=Vector3.ZERO
 for _i in range(160):
  if a.state==wanted:break
  aim(a.global_position+Vector3.UP*a.stature*.46)
  await physics_frame
 if a.state!=wanted:
  print("FAIL expected ",wanted," actual ",a.state," ",shot);return false
 for _i in range(delay):
  aim(a.global_position+Vector3.UP*a.stature*.45)
  await physics_frame
 if a.state!=wanted:
  print("FAIL phase expired before capture ",shot," actual ",a.state);return false
 await RenderingServer.frame_post_draw
 var im=root.get_texture().get_image()
 checks+=1
 var rc:int=im.save_png(out.path_join(shot+".png"))
 if rc==OK and im.get_width()>0:captures+=1
 print("NATIVE_ENEMY_RASTER ",shot," state=",a.state," clip=",a.current_clip," beam=",a.telegraph_beam.visible," arc=",a.telegraph.visible," size=",im.get_size()," rc=",rc)
 return rc==OK
func run()->void:
 out=OS.get_environment("VESPER_ENEMY_REVIEW_OUTPUT")
 if out.is_empty() or DisplayServer.get_name()=="headless":
  print("FAIL requires real native raster and explicit output dir");quit(1);return
 DirAccess.make_dir_recursive_absolute(out)
 g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame
 g.start_rift();p=g.player;r=g.world.rift;r.wave_wait=.02;await ticks(12)
 var a=role("sentinel")
 var ok=await watch(a,6.0,"windup",32,"01-sentinel-locked-beam")
 await advance_wave()
 a=role("beast")
 ok=(await watch(a,6.8,"charge_prepare",25,"02-beast-brace")) and ok
 await advance_wave()
 a=role("giant")
 ok=(await watch(a,4.7,"windup",43,"03-titan-sector")) and ok
 if is_instance_valid(a):
  for _i in range(150):
   if a.state=="recover":break
   aim(a.position+Vector3.UP*a.stature*.45);await physics_frame
  if a.state=="recover":
   await RenderingServer.frame_post_draw
   var im=root.get_texture().get_image();checks+=1
   if im.save_png(out.path_join("04-titan-recovery.png"))==OK:captures+=1
   print("NATIVE_ENEMY_RASTER 04-titan-recovery state=",a.state," clip=",a.current_clip)
 print("P21_ENEMY_RASTER ",captures,"/",checks," actual native Godot raster, placement fixtures")
 g.queue_free();await process_frame;await process_frame;quit(0 if ok and captures==4 else 1)
