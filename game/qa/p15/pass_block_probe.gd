extends SceneTree
const Map=preload("res://scripts/frontier_map.gd")
var g:Node
var p:Node
var f:Node
func _initialize():call_deferred("run")
func ticks(k:int)->void:
 for i in range(k):await physics_frame
func run()->void:
 g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame;g.start_game(false);await ticks(30);p=g.player;f=g.world.frontiers;p.position=Vector3(66,1,80);await ticks(180)
 p.position=Map.world_point(476,280,1.0);p.velocity=Vector3.ZERO;await ticks(250)
 p.turn(Vector2(-wrapf(PI-p.look_yaw,-PI,PI)/p.sensitivity,p.look_pitch/p.sensitivity));p.move_touch=Vector2(0,.8);await ticks(200);p.move_touch=Vector2.ZERO
 print("PLAYER ",p.position," FLOOR ",p.is_on_floor())
 var space=p.get_world_3d().direct_space_state
 for h in [.2,.5,1.0,1.5]:
  var at=p.position+Vector3.UP*h
  var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(at,at+Vector3(0,0,5),1,[p.get_rid()]))
  print("RAY ",h," -> ",hit.get("collider",null)," at ",hit.get("position",Vector3.ZERO))
 for z in range(280,291):print("HEIGHT ",z," ",Map.height(476,z))
 g.queue_free();await process_frame;await process_frame;quit()
