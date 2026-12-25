extends SceneTree
## Native architecture acceptance fixture: initial player placements isolate sites;
## walking thereafter uses the real game controller and native collision.
const Map=preload("res://scripts/frontier_map.gd")
const Arch=preload("res://scripts/frontier_architecture.gd")
const Enc=preload("res://scripts/frontier_encounters.gd")
var g:Node
var p:Node
var f:Node
var n:=0
var passed:=0
func _initialize()->void:call_deferred("run")
func ck(s:String,b:bool)->void:
 n+=1
 if b:passed+=1
 print(("PASS " if b else "FAIL ")+s)
func ticks(k:int)->void:
 for i in range(k):await physics_frame
func find_site(d:Dictionary)->Array:
 var chunk=f.chunk_roots.get(Map.tile_at(Map.world_point(d.x,d.z)))
 if not is_instance_valid(chunk):return []
 var out=[]
 for node in chunk.get_children():
  if node.get_meta("site_id","")==d.id:out.append(node)
 return out
func stage(d:Dictionary)->Array:
 p.position=Map.world_point(d.x,d.z+d.half_z+6.8,.5);p.velocity=Vector3.ZERO
 for i in range(18):
  await ticks(50)
  var nodes=find_site(d)
  if nodes.size()==d.phases:return nodes
 return find_site(d)
func gaze(x:float,z:float)->void:
 var dir=Vector3(x-p.position.x,0,z-p.position.z).normalized()
 p.turn(Vector2(-wrapf(atan2(-dir.x,-dir.z)-p.look_yaw,-PI,PI)/p.sensitivity,p.look_pitch/p.sensitivity))
func walk(x:float,z:float,tol:=.7)->bool:
 for i in range(100):
  if Vector2(x-p.position.x,z-p.position.z).length()<tol:p.move_touch=Vector2.ZERO;await ticks(4);print("SITE_WALK ",p.position);return true
  gaze(x,z);p.move_touch=Vector2(0,.62);await ticks(8)
 p.move_touch=Vector2.ZERO;print("SITE_BLOCKED ",p.position," desired=",Vector2(x,z));return false
func native_ray(a:Vector3,b:Vector3)->Dictionary:
 return p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1,[p.get_rid()]))
func run()->void:
 g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame;g.start_game(false);await ticks(30);p=g.player;f=g.world.frontiers
 f.damaged.connect(func(amount:float,kind:String):print("ARCH_DAMAGE ",amount," ",kind," hp=",f.hp," pos=",p.position))
 # Separate post-combat architecture fixture. Public profile API, QA-only,
 # no production edits, no player invulnerability, no disabled collision.
 for d in Enc.DEFS:
  if not f.profile.owned(d.id):
   var pos=Map.world_point(d.x,d.z)
   if f.profile.status(d.id).is_empty():f.profile.defeat(d.id,pos,false)
   f.profile.claim(d.id,false)
 print("QA_ONLY PRE-CLEARED encounter count=",f.profile.encounters.size())
 # Warm from a valid gate position first; direct placement outside initial bridge corridor is invalid.
 p.position=Map.world_point(89,80,.75);p.velocity=Vector3.ZERO
 for j in range(12):
  await ticks(60)
  if f.prepared and f.chunk_roots.has(Map.tile_at(p.position)):break
 for d in Arch.SITES:
  var nodes=await stage(d)
  var parts=0;var shapes=0;var surfaces=0
  for node in nodes:
   parts+=int(node.get_meta("parts",0));shapes+=int(node.get_meta("shapes",0))
   for c in node.get_children():
    if c is MeshInstance3D:surfaces+=1
  print("ARCH_SITE ",d.id," phases=",nodes.size()," parts=",parts," shape_count=",shapes," mesh_batches=",surfaces," floor=",Arch.top(d)," player=",p.position)
  ck(str(d.id)+" native phased visual/physical architecture",nodes.size()==d.phases and shapes>12 and parts>34 and surfaces>=d.phases)
  if nodes.size()!=d.phases:continue
  var y=Arch.top(d)
  var top_hit=native_ray(Vector3(d.x,y+2,d.z),Vector3(d.x,y-2,d.z))
  ck(str(d.id)+" actual foundation floor",not top_hit.is_empty() and absf(top_hit.position.y-y)<.10)
  if d.kind=="lab":
   ck("lab walk through entrance via physical ramp",await walk(d.x,d.z+5.8) and p.position.y>=y-.1 and p.is_on_floor())
   ck("lab actual open interior traversal",await walk(d.x,d.z+1.0) and p.is_on_floor())
   ck("lab enters base of mezzanine",await walk(d.x,d.z+6.95,.35) and await walk(d.x+5.4,d.z+6.95,.35))
   ck("lab real walkable upper ramp",await walk(d.x+5.4,d.z+1.0))
   ck("lab upper deck above ground",await walk(d.x+5.4,d.z-2.6) and p.is_on_floor() and p.position.y>y+2.35)
   var ray=native_ray(Vector3(d.x,y+1.0,d.z-4),Vector3(d.x,y+1.0,d.z-10))
   ck("actual rear wall blocks horizontal ray",not ray.is_empty() and ray.collider.name=="PhysicalStructure")
  if d.kind in ["shrine","court"]:
   var arc_faces=0
   for node in nodes:
    for child in node.get_children():
     if child is MeshInstance3D and String(child.name).ends_with("_arch"):arc_faces+=child.mesh.get_faces().size()/3
   print("WEDGE_VISIBLE_MESH_FACES ",d.id," ",arc_faces)
   ck("indexed rendered arch wedge geometry exists",arc_faces>150)
  if d.kind=="shrine":
   ck("shrine open arch approach",await walk(d.x,d.z+4.1) and p.position.y>=y-.1)
   ck("shrine altar accessible",await walk(d.x,d.z-1.5) and p.position.y>=y-.1)
  if d.kind=="court":
   ck("Crown court entrance and real floor",await walk(d.x,d.z+4.5) and p.position.y>=y-.1)
 print("ARCHITECTURE_FIXTURE ",passed,"/",n," director_max_us=",f.max_frame_work_us," prop_max_us=",f.max_prop_us)
 g.queue_free();await process_frame;await process_frame;quit(n-passed)
