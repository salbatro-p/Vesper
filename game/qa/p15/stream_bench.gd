extends SceneTree
## 125 seconds of simulated native touch motor on the same historical route.
## Fixed-FPS headless wall step times, not device FPS/GPU timings.
const Map=preload("res://scripts/frontier_map.gd")
var g:Node
var f:Node
var p:Node
func _initialize():call_deferred("run")
func ticks(k:int)->void:
 for i in range(k):await physics_frame
func q(a:Array,quantile:float)->float:return a[clampi(ceili(a.size()*quantile)-1,0,a.size()-1)]
func run()->void:
 g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame;g.start_game(false);await ticks(35);p=g.player;f=g.world.frontiers
 p.position=Vector3(66,1,80);await ticks(180)
 p.position=Map.world_point(156,Map.south_route_z(156),.6);p.velocity=Vector3.ZERO;await ticks(300)
 var path:Array=[]
 for x in range(168,477,12):path.append(Vector2(x,Map.south_route_z(x)))
 for x in range(464,155,-12):path.append(Vector2(x,Map.south_route_z(x)))
 var idx=0;var moved=0.0;var samples:Array=[];var last=Time.get_ticks_usec();var previous:Vector3=p.position;var builds=f.stream_total_builds;var unloads=f.stream_unloads
 for i in range(7500):
  var goal:Vector2=path[idx]
  var off=Vector3(goal.x-p.position.x,0,goal.y-p.position.z)
  if off.length()<.9:idx=(idx+1)%path.size();goal=path[idx];off=Vector3(goal.x-p.position.x,0,goal.y-p.position.z)
  if off.length()>.05:
   var v=off.normalized()
   p.turn(Vector2(-wrapf(atan2(-v.x,-v.z)-p.look_yaw,-PI,PI)/p.sensitivity,p.look_pitch/p.sensitivity))
   p.move_touch=Vector2(0,.90)
  await physics_frame
  var now=Time.get_ticks_usec();samples.append(float(now-last)/1000.0);last=now
  moved+=Vector2(previous.x-p.position.x,previous.z-p.position.z).length();previous=p.position
 p.move_touch=Vector2.ZERO;samples.sort()
 var spikes=0
 for ms in samples:
  if ms>100:spikes+=1
 var report={"sim_seconds":125,"steps":samples.size(),"wall_step_p50_ms":q(samples,.50),"wall_step_p95_ms":q(samples,.95),"wall_step_p99_ms":q(samples,.99),"wall_step_max_ms":samples[-1],"over_100ms":spikes,"distance_m":moved,"chunks_built":f.stream_total_builds-builds,"chunks_unloaded":f.stream_unloads-unloads,"peak_active":f.peak_active,"max_native_chunk_build_us":f.stream_max_us,"static_memory_bytes":Performance.get_monitor(Performance.MEMORY_STATIC),"node_count":Performance.get_monitor(Performance.OBJECT_NODE_COUNT),"falls":f.spawn_falls,"mode":"headless fixed-fps, not real device FPS"}
 print("P15_STREAM_BENCH "+JSON.stringify(report))
 var ok=moved>200 and f.spawn_falls==0
 g.queue_free();await process_frame;await process_frame;quit(0 if ok else 1)
