extends SceneTree
## Cancellation sweep at different build slices; native fixture, isolated save.
const Data=preload("res://scripts/chronology_data.gd")
var game:Node
var realms:Node
var checks:=0
var passed:=0
func _initialize():call_deferred("run")
func ck(label:String,b:bool)->void:
 checks+=1
 if b:passed+=1
 print(("PASS " if b else "FAIL ")+label)
func frames(n:int)->void:
 for i in range(n):await process_frame
func setup()->void:
 game=load("res://scenes/Main.tscn").instantiate()
 root.add_child(game);await process_frame
 game.start_game(false)
 for i in range(30):await physics_frame
 realms=game.world.frontiers.realms
func warm(d:Dictionary)->void:
 realms.dressing.request(d.id)
 for i in range(240):
  realms.dressing.poll()
  if realms.dressing.ready(d.id):break
  await process_frame
func drain()->bool:
 for i in range(700):
  if not realms.building_realm:return true
  await process_frame
 return false
func run()->void:
 await setup()
 var records:Dictionary=realms.frontier.profile.realm_rewards.duplicate(true)
 var attempted:=0
 for d in Data.ALL_REALMS:
  await warm(d)
  for depth in [0,3,7]:
   realms._enter(d)
   await frames(depth)
   if not realms.building_realm:
    # Some shorter builds legitimately finish before this depth.
    if realms.active:realms._leave(true)
    await frames(4)
    print("FINISHED_BEFORE_SLICE ",d.id," ",depth)
    continue
   attempted+=1
   var partial=realms.realm_root
   realms._leave(true)
   var ok=await drain()
   await frames(4)
   ck(d.id+" cancel slice "+str(depth),ok and not realms.active and not is_instance_valid(partial) and realms.actors.is_empty() and realms.hazard_meshes.is_empty() and realms.terrain_record.is_empty() and realms.realm.is_empty())
   ck(d.id+" unchanged rewards "+str(depth),realms.frontier.profile.realm_rewards==records)
 ck("at least two cancellation depths per realm on average",attempted>=18)
 var d=Data.SECOND_REALMS[0]
 await warm(d);realms._enter(d);await frames(3)
 game.pause_game()
 ck("pause during active build",game.state=="pause" and get_tree_paused())
 ck("build settles while paused",await drain() and realms.active)
 game.resume_game()
 ck("resume retains active realm",game.state=="play" and realms.active and not realms.building_realm)
 realms._leave(true);await frames(3)
 await warm(d);realms._enter(d);await frames(3)
 var old=game;game.queue_free()
 await frames(8)
 ck("direct scene tree teardown during nested build",not is_instance_valid(old))
 await setup()
 ck("new independent scene after forced teardown",game.state=="play" and not realms.active)
 var clock=Data.REALMS[0];await warm(clock);realms._enter(clock)
 ck("new scene builds realm after teardown",await drain() and realms.active and is_instance_valid(realms.realm_root))
 realms._leave(true);await frames(3)
 print("P22_DEPTH_GATE ",passed,"/",checks," attempts=",attempted)
 game.queue_free();await frames(3);quit(checks-passed)
func get_tree_paused()->bool:return paused
