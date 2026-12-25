extends SceneTree
## Controlled placement to isolate native attacks and P02 interactions.
## Not proof of natural route or finished art. Never writes actor transforms.
const Map=preload("res://scripts/frontier_map.gd")
var g:Node
var p:Node
var f:Node
var c:Node
var n:=0
var passed:=0
func _initialize()->void:call_deferred("run")
func ck(s:String,b:bool)->void:
 n+=1
 if b:passed+=1
 print(("PASS " if b else "FAIL ")+s)
func ticks(k:int)->void:
 for i in range(k):await physics_frame
func aim(at:Vector3)->void:
 var d=(at-p.camera.global_position).normalized()
 p.turn(Vector2(-wrapf(atan2(-d.x,-d.z)-p.look_yaw,-PI,PI)/p.sensitivity,-(asin(d.y)-p.look_pitch)/p.sensitivity))
func place(x:float,z:float)->void:
 p.position=Map.world_point(x,z,.7);p.velocity=Vector3.ZERO
 await ticks(250)
func run()->void:
 g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame
 g.start_game(false);await ticks(15);p=g.player;f=g.world.frontiers;c=f.combat
 await place(102,87)
 var a=c.actors.get("null_scout")
 ck("loaded actual sentinel actor",is_instance_valid(a))
 if not is_instance_valid(a):quit(1);return
 ck("native walk and ranged animation clips",a.animation.has_animation("Walking_A") and a.animation.has_animation("1H_Ranged_Shoot"))
 await place(116,83)
 var before=c.hostile_hits
 await ticks(160)
 print("SENTINEL hp=",f.hp," hostile_hits=",c.hostile_hits," actor=",a.position," state=",a.state)
 ck("sentinel actual attack reduces vitality",c.hostile_hits>before and f.hp<f.max_hp)
 # Stream to Veil, test native charge/real contact without scripted damage.
 await place(259,87)
 var b=c.actors.get("veil_hunter")
 ck("veil hunter spawns, Ion patrol retires",is_instance_valid(b) and not c.actors.has("null_scout") and c.unload_count>0)
 if is_instance_valid(b):
  ck("beast has charge animation",b.animation.has_animation("Charge_Prepare"))
  var charge=b.charge_events
  await ticks(210)
  print("BEAST charges=",b.charge_events," position=",b.position," state=",b.state," hp=",f.hp)
  ck("beast enters actual charge state",b.charge_events>charge or b.charge_events>0)
 # Giant in different terrain; reject Tether suspension.
 await place(493,69)
 var boss=c.actors.get("crown_titan")
 ck("Crown titan native model and guard",is_instance_valid(boss) and boss.guard_max>90 and boss.stature>=5)
 if is_instance_valid(boss):
  aim(boss.position+Vector3.UP*2.5);await ticks(2);p.tether();await ticks(15)
  ck("Titan resists Tether and remains unsuspended",not boss.grabbed and p.held_actor!=boss)
  print("TITAN pos=",boss.position," guard=",boss.guard," animated=",boss.current_clip," hp=",boss.hp)
 # Return and confirm no duplicate, native patrol lifecycle.
 await place(102,87)
 ck("Ion revisit restores same encounter with bounded actor count",c.actors.has("null_scout") and c.max_actors<=4)
 print("GUARDIAN_FIXTURE ",passed,"/",n," spawns=",c.spawn_count," unloads=",c.unload_count," peak=",c.max_actors)
 g.queue_free();await process_frame;await process_frame;quit(n-passed)
