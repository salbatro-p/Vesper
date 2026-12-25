extends SceneTree
## Controlled Stormworks A/B CPU benchmark. Fixture enters exactly same
## world; subsequent 125 simulated seconds use ordinary analog input. This is
## not GPU frame time or Android performance.
const Data=preload("res://scripts/chronology_data.gd")
var g:Node
var p:Node
func _initialize():call_deferred("run")
func ticks(k:int):
 for i in range(k):await physics_frame
func q(a:Array,t:float)->float:return a[clampi(ceili(a.size()*t)-1,0,a.size()-1)]
func run():
 g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame;g.start_game(false);await ticks(30);p=g.player
 var f=g.world.frontiers;var r=f.realms
 p.position=Vector3(66,1,80);await ticks(200)
 r.dressing.request("stormworks")
 for j in range(20):
  r.dressing.poll();await ticks(45)
  if r.dressing.ready("stormworks"):break
 var start=Time.get_ticks_usec()
 r._enter(Data.SECOND_REALMS[0]);var entry_us=Time.get_ticks_usec()-start;await ticks(30)
 var goals=[Vector3(2000,0,100),Vector3(2000,0,8)]
 var idx=0;var walked=0.;var previous:Vector3=p.position;var samples=[];var last=Time.get_ticks_usec()
 for i in range(7500):
  var d:Vector3=goals[idx]-p.position;d.y=0.
  if d.length()<.9:idx=1-idx;d=goals[idx]-p.position;d.y=0.
  if d.length()>.05:
   var v=d.normalized();p.turn(Vector2(-wrapf(atan2(-v.x,-v.z)-p.look_yaw,-PI,PI)/p.sensitivity,p.look_pitch/p.sensitivity))
   p.move_touch=Vector2(0,.9)
  await physics_frame
  var now=Time.get_ticks_usec();samples.append(float(now-last)/1000.);last=now
  walked+=Vector2(p.position.x-previous.x,p.position.z-previous.z).length();previous=p.position
 p.move_touch=Vector2.ZERO;samples.sort()
 var spicy=0
 for ms in samples:
  if ms>100:spicy+=1
 var summary={"sim_seconds":125,"steps":samples.size(),"entry_us":entry_us,"distance_m":walked,"p50_ms":q(samples,.50),"p95_ms":q(samples,.95),"p99_ms":q(samples,.99),"max_ms":samples[-1],"over100_ms":spicy,"native_static_memory":Performance.get_monitor(Performance.MEMORY_STATIC),"nodes":Performance.get_monitor(Performance.OBJECT_NODE_COUNT),"active":r.active,"defeats":r.defeats}
 print("P19_REALM_BENCH ",JSON.stringify(summary))
 var valid=r.active and r.defeats==0 and walked>450.
 g.queue_free();await process_frame;await process_frame;quit(0 if valid else 1)
