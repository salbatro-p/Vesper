extends SceneTree
const Kit=preload("res://scripts/chronology_fortresses.gd")
const Data=preload("res://scripts/chronology_data.gd")
var passed:=0
var checks:=0
var stage:Node3D
func _initialize()->void:call_deferred("run")
func ck(label:String,good:bool)->void:
 checks+=1;passed+=1 if good else 0
 print(("PASS " if good else "FAIL ")+label)
func ticks(n:int)->void:
 for i in range(n):await physics_frame
func ray(a:Vector3,b:Vector3,exclude:Array[RID]=[])->Dictionary:
 return stage.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1,exclude))
func run()->void:
 stage=Node3D.new();root.add_child(stage)
 var kit=Kit.new()
 for d in Data.ALL_REALMS:
  var id:String=d.id
  var gate:=Node3D.new();stage.add_child(gate)
  var f=kit.build(gate,d)
  await ticks(4)
  var assets=true
  for g in f.guards:assets=assets and bool(g.get_meta("licensed_model",false))
  ck(id+" licensed guards present",f.guards.size()==2 and assets)
  var animated=true
  for g in f.guards:
   var anim=g.get_meta("guard_animation",null)
   animated=animated and is_instance_valid(anim) and anim is AnimationPlayer and anim.is_playing()
  ck(id+" both guards use native idle clips",animated)
  kit.set_near(f,false)
  var dormant=true
  for g in f.guards:
   var anim=g.get_meta("guard_animation",null)
   dormant=dormant and not g.visible and is_instance_valid(anim) and not anim.active
  ck(id+" far guards stop rendering and animation",dormant)
  kit.set_near(f,true)
  var wake_ok=true
  for g in f.guards:
   var anim=g.get_meta("guard_animation",null)
   wake_ok=wake_ok and g.visible and is_instance_valid(anim) and anim.active
  ck(id+" near guards resume rendering and animation",wake_ok)
  ck(id+" distinct configured wall texture and culture",f.culture==id and f.wall_material.albedo_texture!=null)
  ck(id+" visual detail complete",int(f.detail_instances)>=100 and f.leaves.size()==2)
  var closed=true
  for x in [-2.65,-1.25,0.,1.25,2.65]:
   var hit=ray(Vector3(x,1.5,-4),Vector3(x,1.5,4))
   closed=closed and not hit.is_empty() and hit.collider.get_meta("fortress_door",false)
  ck(id+" full closed aperture stops five rays",closed)
  var style=Kit.STYLES[id];var shoulder=ray(Vector3(2.74,float(style.spring)+float(style.rise)*.92,-4),Vector3(2.74,float(style.spring)+float(style.rise)*.92,4))
  ck(id+" arch shoulders are physical masonry",not shoulder.is_empty() and shoulder.collider.get_meta("fortress_solid",false))
  var w=float(f.half_width)-2.0
  var wing=ray(Vector3(w,1.5,-6),Vector3(w,1.5,6))
  ck(id+" side enclosure prevents bypass",not wing.is_empty() and wing.collider.get_meta("fortress_solid",false))
  var body:=CharacterBody3D.new();stage.add_child(body);body.position=Vector3(0,1.,-4.0);body.collision_layer=2;body.collision_mask=1
  var shape:=CapsuleShape3D.new();shape.radius=.38;shape.height=1.8
  var cs:=CollisionShape3D.new();cs.shape=shape;body.add_child(cs)
  await ticks(2)
  for i in range(40):
   body.move_and_collide(Vector3(0,0,.2))
   await physics_frame
  ck(id+" actual motor blocked by locked doors",body.position.z<-.3 and body.position.z> -1.0)
  var before=body.position
  kit.set_open_fraction(f,.2);await ticks(3)
  ck(id+" physical leaf yaw progresses",absf(f.leaves[0].rotation.y)>0.2 and absf(f.leaves[0].rotation.y)<.5)
  kit.set_open_fraction(f,1.);await ticks(4)
  var clear=true
  for x in [-2.2,-1.,0.,1.,2.2]:
   clear=clear and ray(Vector3(x,1.5,-4),Vector3(x,1.5,4),[body.get_rid()]).is_empty()
  ck(id+" opened aperture clear in five ray directions",clear)
  for i in range(75):
   body.move_and_collide(Vector3(0,0,.15))
   await physics_frame
  ck(id+" normal collision motor traverses doorway",body.position.z>4. and before.z<-.3)
  kit.set_open_fraction(f,0.);await ticks(3)
  ck(id+" closing restores physical blockade",not ray(Vector3(0,1.5,-4),Vector3(0,1.5,4),[body.get_rid()]).is_empty())
  print("FORTRESS ",id," details=",f.detail_instances," width=",f.half_width*2," closed_z=",before.z," passage_z=",body.position.z," material=",f.wall_material.resource_name)
  body.queue_free();gate.queue_free();await ticks(3)
  # Remote fortresses do not instantiate any licensed character models.
  var lazy_gate:=Node3D.new();stage.add_child(lazy_gate)
  var lazy=kit.build(lazy_gate,d,null,false)
  ck(id+" remote castle keeps guard aim points but no actors",lazy.guard_points.size()==2 and lazy.guards.is_empty() and not lazy.guards_created)
  kit.set_near(lazy,false);ck(id+" remote tick does not allocate guards",lazy.guards.is_empty())
  kit.set_near(lazy,true)
  var start_guards=lazy.guards.duplicate()
  var lazy_anim=true
  for g in lazy.guards:
   var anim=g.get_meta("guard_animation",null);lazy_anim=lazy_anim and is_instance_valid(anim) and anim.is_playing()
  ck(id+" entering near range allocates two animated guards",lazy.guards_created and lazy.guards.size()==2 and lazy_anim)
  kit.set_near(lazy,false);kit.set_near(lazy,true)
  ck(id+" revisit reuses exact same guards not duplicates",lazy.guards==start_guards)
  lazy_gate.queue_free();await ticks(3)
 print("P21 FORTRESSES ",passed,"/",checks)
 quit(0 if passed==checks else 1)
