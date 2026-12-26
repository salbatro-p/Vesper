extends SceneTree
## Native geometry and motor test for the uncovered exterior approach band.
## Fixture relocations between gates, not a full campaign.
const D=preload("res://scripts/chronology_data.gd")
const Reach=preload("res://scripts/chronology_reach.gd")
var n:=0
var passed:=0
func _initialize():call_deferred("run")
func ticks(k:int):
 for i in range(k):await physics_frame
func ck(label:String,v:bool)->void:
 n+=1;passed+=1 if v else 0;print(("PASS " if v else "FAIL ")+label)
func ray(p:CharacterBody3D,at:Vector3)->Dictionary:
 return p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.7,at-Vector3.UP*1.5,1,[p.get_rid()]))
func run():
 var g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame
 g.start_game(false);await ticks(30)
 var p=g.player;var realms=g.world.frontiers.realms
 p.position=Vector3(66,1,80);await ticks(180);p.set_physics_process(false)
 p.position=Vector3(316,.15,932.4);await ticks(380)
 var gaps=0;var sample_count=0;var apron_hits=0;var seam_max=0.
 ck("all nine actual adjacent gate roots built",realms.gates.size()==9)
 for d in D.ALL_REALMS:
  var at=D.gate_pos(d)
  var gate=realms.gates[d.id]
  var left=gate.root.get_node_or_null("ForecourtApronLeft");var right=gate.root.get_node_or_null("ForecourtApronRight")
  ck(d.id+" two aprons share original Reach ground material",is_instance_valid(left) and is_instance_valid(right) and left.get_child(0).material_override==realms.reach.ground_material and right.get_child(0).material_override==realms.reach.ground_material)
  var local_gaps=0
  for x in [-8.,-6.,-5.,-4.5,4.5,5.,6.,8.,-D.extent(d.id).x+1.,D.extent(d.id).x-1.]:
   for z in [-2.5,-1.5,-.5]:
    sample_count+=1
    var hit=ray(p,at+Vector3(x,0,z))
    if hit.is_empty():local_gaps+=1;gaps+=1
    elif hit.collider.has_meta("fortress_apron"):apron_hits+=1
   var before=ray(p,at+Vector3(x,0,-3.05));var after=ray(p,at+Vector3(x,0,-2.95))
   if not before.is_empty() and not after.is_empty():seam_max=maxf(seam_max,absf(before.position.y-after.position.y))
  ck(d.id+" no uncovered exterior rays",local_gaps==0)
  var center=ray(p,at+Vector3(0,0,-1.5))
  ck(d.id+" original threshold retained",not center.is_empty() and center.collider.name=="FortressThreshold")
  # Outside apron extent behind midpoint, physical shape is strictly the front strip.
  var bounded=true
  for b in [left,right]:
   if not is_instance_valid(b):bounded=false;continue
   var mesh=b.get_child(0).mesh;var a=mesh.get_aabb()
   bounded=bounded and absf(a.position.z+3.)<.005 and absf(a.end.z)<.005 and b.get_child(1).shape is ConcavePolygonShape3D
  ck(d.id+" apron strictly exterior, actual concave collider",bounded)
 ck("samples supported and seam height below 4 cm",gaps==0 and apron_hits>200 and seam_max<.04)
 # An actual character motor crosses the former Mirage flank gap, with no
 # change to character or gate collisions. Start before the terrain seam.
 var at=D.gate_pos(D.get_realm("mirage"))
 for side in [-1.,1.]:
  # x=6 is physically blocked by the existing sandstone tower; retain
  # that wall rather than weakening collision to make a test pass.
  p.position=at+Vector3(side*6.,.08,-5.0);p.velocity=Vector3.ZERO;p.look_yaw=PI;p.rotation.y=PI;p.look_pitch=0.;p.head.rotation.x=0.
  p.set_physics_process(true);await ticks(10)
  p.move_touch=Vector2(0,.65);var struck=[]
  for tick0 in range(43):
   await physics_frame
   for c in range(p.get_slide_collision_count()):
    var h=p.get_slide_collision(c)
    if absf(h.get_normal().y)<.5 and is_instance_valid(h.get_collider()):struck.append(str(h.get_collider().name))
  p.move_touch=Vector2.ZERO;await ticks(6)
  ck("tower approach remains physically blocked "+str(side),p.position.z-at.z< -2.9 and p.position.y>-.10 and p.is_on_floor() and not struck.is_empty())
  print("MIRAGE_BLOCKED ",side," end=",p.position-at," wall=",struck)
  p.set_physics_process(false)
  # The exterior wings extend much farther than the towers. x=18 is a
  # genuinely walkable path across the seam, clear of the market poles.
  p.position=at+Vector3(side*18.,.08,-5.0);p.velocity=Vector3.ZERO
  p.set_physics_process(true);await ticks(10)
  p.move_touch=Vector2(0,.65);await ticks(45)
  p.move_touch=Vector2.ZERO;await ticks(6)
  ck("normal capsule crosses unobstructed former Mirage gap flank "+str(side),p.position.z-at.z> -2.9 and p.position.y>-.10 and p.is_on_floor())
  print("MIRAGE_FLANK ",side," end=",p.position-at," floor=",p.is_on_floor())
  p.set_physics_process(false)
 print("P25_FORECOURT ",passed,"/",n," rays=",sample_count," apron_hits=",apron_hits," gaps=",gaps," max_seam_delta_m=",seam_max)
 g.queue_free();await process_frame;quit(n-passed)
