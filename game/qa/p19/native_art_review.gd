extends SceneTree
## Native viewport capture, with explicit isolated camera/credits fixtures.
## Separate ordinary-input route gates verify actual traversal and mechanics.
const Data=preload("res://scripts/chronology_data.gd")
const Land=preload("res://scripts/chronology_landscape.gd")
var g:Node
var p:Node
var r:Node
var out:String
func _initialize():call_deferred("run")
func frames(n:int)->void:
 for i in range(n):await process_frame
func snap(name:String)->void:
 await RenderingServer.frame_post_draw
 var im=root.get_texture().get_image()
 print("NATIVE_CAPTURE ",name," size=",im.get_size()," error=",im.save_png(out+"/"+name+".png"))
func aim(at:Vector3)->void:
 var d=(at-p.camera.global_position).normalized()
 p.turn(Vector2(-wrapf(atan2(-d.x,-d.z)-p.look_yaw,-PI,PI)/p.sensitivity,-(asin(d.y)-p.look_pitch)/p.sensitivity))
func camera_at(id:String,x:float,z:float,target:Vector3)->void:
 p.position=r.ORIGIN+Land.point(id,Vector3(x,.25,z));p.velocity=Vector3.ZERO
 await frames(3);aim(r.ORIGIN+target);await frames(4)
func run():
 out=OS.get_environment("VESPER_REVIEW_OUT");DirAccess.make_dir_recursive_absolute(out)
 print("REVIEW_DRIVER ",RenderingServer.get_video_adapter_name()," ",RenderingServer.get_video_adapter_vendor()," ",DisplayServer.get_name())
 g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await frames(10)
 await snap("01-main-menu")
 g.vault.credits=140;g.vault.runs=3;g.vault.rewarded["southline:salt_exchange"]=true;g.vault.rewarded["truth:tide"]=true
 g.open_vault()
 for cat in [8,9,10,11]:
  g.hud.menu_buttons[3+cat].pressed.emit();await frames(8)
  await snap("vault-%02d"%cat)
 g.close_vault();g.start_game(false);await frames(5);p=g.player;r=g.world.frontiers.realms
 var support=g.world.district.structures[3].supports[0]
 p.position=Vector3(support.position.x+1.8,0,support.position.z-7.0);p.velocity=Vector3.ZERO;await frames(2);aim(support.position);p.power_cooldown=0;p.begin_shear();await frames(5);await snap("shear-native-contact");p.end_shear()
 p.position=Vector3(66,1,80);await frames(30)
 for d in Data.SECOND_REALMS:
  r.dressing.request(d.id)
  for i in range(40):
   r.dressing.poll();await frames(2)
   if r.dressing.ready(d.id):break
  r._enter(d);await frames(15)
  var q:Vector2=d.sites[0]
  await camera_at(d.id,-19,q.y-22,Vector3(-37,Land.height(d.id,-37,q.y-9)+4.4,q.y-9));await snap(d.id+"-monument")
  await camera_at(d.id,0,10,Vector3(q.x,Land.height(d.id,q.x,q.y)+3.,q.y));await snap(d.id+"-route")
  r._leave(true);await frames(7)
 g.queue_free();await frames(3);quit()
