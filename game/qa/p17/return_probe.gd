extends SceneTree
const Data=preload("res://scripts/chronology_data.gd")
func _initialize():call_deferred("run")
func ticks(k:int):
 for i in range(k):await physics_frame
func run():
 var g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame;g.start_game(false);await ticks(30)
 var f=g.world.frontiers;var p=g.player;var realms=f.realms;p.position=Vector3(66,1,80);await ticks(190)
 realms.dressing.request("stormworks")
 for i in range(15):
  realms.dressing.poll();await ticks(50)
  if realms.dressing.ready("stormworks"):break
 # Isolated explicit geometry fixture, not a playthrough.
 realms._enter(Data.get_realm("stormworks"));await ticks(12)
 var space=p.get_world_3d().direct_space_state
 for h in [.18,.48,.90,1.4]:
  var at=Vector3(1999.985,h,26.02025)
  var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(at,at+Vector3(0,0,-5),1,[p.get_rid()]))
  print("P17_RETURN_BLOCKER ",h," -> ",hit.get("collider",null)," ",hit.get("position",Vector3.ZERO))
  if not hit.is_empty():print("PATH ",hit.collider.get_path())
 g.queue_free();await process_frame;await process_frame;quit()
