extends SceneTree
const Map=preload("res://scripts/frontier_map.gd")
const Enc=preload("res://scripts/frontier_encounters.gd")
var n:=0
var passed:=0
var g:Node
var p:Node
var f:Node
var spoke:=""
func _initialize():call_deferred("run")
func ticks(k:int)->void:
 for i in range(k):await physics_frame
func ck(s:String,v:bool)->void:
 n+=1
 if v:passed+=1
 print(("PASS " if v else "FAIL ")+s)
func descendants(node:Node,values:Array)->void:
 for child in node.get_children():
  if child.has_meta("field_art"):values.append(child)
  descendants(child,values)
func aim(at:Vector3)->void:
 var v:Vector3=(at-p.camera.global_position).normalized()
 p.turn(Vector2(-wrapf(atan2(-v.x,-v.z)-p.look_yaw,-PI,PI)/p.sensitivity,-(asin(v.y)-p.look_pitch)/p.sensitivity))
func walk(at:Vector3,tol:float=.8)->bool:
 for i in range(240):
  var diff=Vector3(at.x-p.position.x,0,at.z-p.position.z)
  if diff.length()<tol:p.move_touch=Vector2.ZERO;await ticks(5);return true
  var v=diff.normalized()
  p.turn(Vector2(-wrapf(atan2(-v.x,-v.z)-p.look_yaw,-PI,PI)/p.sensitivity,p.look_pitch/p.sensitivity));p.move_touch=Vector2(0,.7);await ticks(6)
 p.move_touch=Vector2.ZERO
 print("GALLERY_BLOCK target=",at," player=",p.position," floor=",p.is_on_floor())
 var v=Vector3(at.x-p.position.x,0,at.z-p.position.z).normalized()
 for h in [.18,.48,.9]:
  var from=p.position+Vector3.UP*h
  var hit=p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from,from+v*2.4,1,[p.get_rid()]))
  if not hit.is_empty():print("CONTACT ",h," ",hit.collider.get_path()," ",hit.position)
 return false
func run()->void:
 g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame;g.start_game(false);await ticks(30);p=g.player;f=g.world.frontiers
 f.witness_spoke.connect(func(name0:String,_line:String):spoke=name0)
 p.position=Vector3(66,1,80);await ticks(240)
 var total=0;var support_errors=0
 for d in Map.SOUTHLINE_POIS:
  p.position=Map.world_point(d.x,d.z-7,.7);p.velocity=Vector3.ZERO;await ticks(320)
  for j in range(12):
   if f.southline.sites.has(d.id):break
   await ticks(60)
  var ok=f.southline.sites.has(d.id)
  ck(d.id+" culture site actually streamed",ok)
  if not ok:continue
  var site=f.southline.sites[d.id].root
  var culture=site.get_node_or_null("CultureArt")
  ck(d.id+" authored galleries and distinct material architecture",is_instance_valid(culture) and culture.get_child_count()>25)
  var details=[];descendants(culture,details);var bad=0
  for obj in details:
   total+=1
   if obj.has_meta("supported_by"):
    var expected=obj.get_node_or_null(obj.get_meta("supported_by"))
    var hit=p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(obj.global_position+Vector3.UP*.07,obj.global_position-Vector3.UP*.20,1))
    if hit.is_empty() or hit.collider!=expected or absf(hit.position.y-obj.global_position.y)>.08:
     print("TABLE_ERROR ",d.id," ",obj.name," ",hit);bad+=1
   elif obj.get_meta("field_art_solid"):
    var hit=p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(obj.global_position+Vector3.UP*.07,obj.global_position-Vector3.UP*.40,1,[obj.get_rid()]))
    if hit.is_empty() or absf(hit.position.y-obj.global_position.y)>.12:
     print("FLOOR_ERROR ",d.id," ",obj.name," ",hit);bad+=1
  support_errors+=bad
  ck(d.id+" actual objects and native support contacts",details.size()>=8 and bad==0)
  for child in culture.get_children():
   if child.has_meta("culture_ramp"):print("ACTUAL_RAMP ",d.id," ",child.get_meta("culture_ramp"))
  for side in [-1,1]:
   var entry=Map.world_point(d.x+side*7,d.z-2.1)
   var arrived=await walk(entry,.55)
   if arrived:arrived=await walk(Map.world_point(d.x+side*7,d.z+2.0),.55)
   ck(d.id+" real gallery ramp and entry "+str(side),arrived and p.is_on_floor())
   # Walk back through the same ramp, not transform.
   if arrived:await walk(entry,.55)
  if d.requires=="":
   var id=["saltwright_nara","iris_healer","forge_keeper"][d.region]
   ck(d.id+" animated cultural resident spawned",f.combat.witnesses.has(id) and is_instance_valid(f.combat.witnesses[id]))
   if f.combat.witnesses.has(id):
    var w=f.combat.witnesses[id]
    ck(d.id+" resident has genuine mesh animation state",is_instance_valid(w) and w.faction=="civilian" and w.stature>1.0 and is_instance_valid(w.animation) and w.animation.is_playing() and not w.current_clip.is_empty())
    var done=await walk(w.position+Vector3(2.0,0,0))
    if done:aim(w.position+Vector3.UP*w.stature*.6);await ticks(4);g._listen_witness();await ticks(2)
    ck(d.id+" normal movement and targeted dialogue",done and spoke==w.display_name)
 ck("verified six sites with at least 48 actual art props",total>=48 and support_errors==0)
 print("P16_CULTURE_ART ",passed,"/",n," props=",total," supports_failed=",support_errors)
 g.queue_free();await process_frame;await process_frame;quit(n-passed)
