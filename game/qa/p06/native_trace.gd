extends SceneTree
## Actual wall-clock 90s native balanced rendering, real movement (no teleports).
## Mesa software driver is not a representative Android GPU.
const M=preload("res://scripts/frontier_map.gd")
var game:Node
var player:Node
var f:Node
func _initialize()->void:call_deferred("run")
func quant(samples:Array[float],q:float)->float:
 return samples[clampi(ceili(samples.size()*q)-1,0,samples.size()-1)] if not samples.is_empty() else -1
func run()->void:
 game=load("res://scenes/Main.tscn").instantiate();root.add_child(game)
 for i in range(4):await process_frame
 game.start_game(false);game.set_quality(false)
 for i in range(6):await process_frame
 player=game.player;f=game.world.frontiers
 var waypoints=[Vector2(3,35),Vector2(3,43),Vector2(11,43),Vector2(11,65),Vector2(33,65),Vector2(48,65),Vector2(50,80),Vector2(65,80),Vector2(87,M.route_z(87))]
 for x in range(99,538,11):waypoints.append(Vector2(x,M.route_z(x)))
 var index=0;var frames:Array[float]=[];var distance=0.0;var max_draws=0;var max_primitives=0;var max_vram=0;var long_frames=0
 var start=Time.get_ticks_usec();var last=start;var lastp=player.position
 while Time.get_ticks_usec()-start<90000000:
  if index<waypoints.size():
   var dest:Vector2=waypoints[index];var off=dest-Vector2(player.position.x,player.position.z)
   if off.length()<1.35:index+=1
   else:
    var d=Vector3(off.x,0,off.y).normalized()
    player.turn(Vector2(-wrapf(atan2(-d.x,-d.z)-player.look_yaw,-PI,PI)/player.sensitivity,player.look_pitch/player.sensitivity))
    player.move_touch=Vector2(0,.88)
  else:player.move_touch=Vector2.ZERO
  await process_frame
  var now=Time.get_ticks_usec();var dt=float(now-last)/1000.0;last=now;frames.append(dt)
  if dt>100:long_frames+=1
  if dt>500:print("FRAME_STALL ",JSON.stringify({"ms":dt,"s":float(now-start)/1000000,"player":str(player.position),"region":f.current_region,"director_us":f.max_frame_work_us,"stream_us":f.stream_last_us,"pending":f.pending_prop_count,"resident_rigs":f.combat.resources.size(),"asset_queue":f.assets.pending.size(),"vram":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)}))
  distance+=player.position.distance_to(lastp);lastp=player.position
  if frames.size()%5==0:
   max_draws=maxi(max_draws,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
   max_primitives=maxi(max_primitives,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
   max_vram=maxi(max_vram,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED))
  if frames.size()%100==0:print("NATIVE_PERF_PROGRESS frames=",frames.size()," real_s=",float(now-start)/1000000," player=",player.position," wp=",index)
 player.move_touch=Vector2.ZERO
 frames.sort()
 var result={"wall_s":float(Time.get_ticks_usec()-start)/1000000,"frames":frames.size(),"p50_ms":quant(frames,.5),"p95_ms":quant(frames,.95),"p99_ms":quant(frames,.99),"max_ms":frames[-1],"over_100ms":long_frames,"distance_m":distance,"position":str(player.position),"waypoints":index,"max_draws":max_draws,"max_primitives":max_primitives,"max_vram_bytes":max_vram,"peak_chunks":f.peak_active if is_instance_valid(f) else 0,"director_max_us":f.max_frame_work_us if is_instance_valid(f) else 0,"renderer":RenderingServer.get_video_adapter_name(),"quality":"balanced","combat_model_peak":f.combat.peak_resident_models,"combat_evictions":f.combat.evicted_models}
 print("NATIVE_FRAMES "+JSON.stringify(result))
 game.queue_free();await process_frame;quit()
