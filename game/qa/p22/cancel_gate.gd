extends SceneTree
## Native failure reproduction, not a playthrough.
const Data=preload("res://scripts/chronology_data.gd")
var n:=0
var passed:=0
var g:Node
var r:Node
var p:Node
func _initialize()->void:call_deferred("run")
func ck(label:String,ok:bool)->void:
 n+=1
 if ok:passed+=1
 print(("PASS " if ok else "FAIL ")+label)
func ticks(count:int)->void:
 for i in range(count):await physics_frame
func idle(count:int)->void:
 for i in range(count):await process_frame
func wait_built(max_frames:int=360)->bool:
 for i in range(max_frames):
  if not is_instance_valid(r) or not r.building_realm:return true
  await process_frame
 return false
func setup()->void:
 g=load("res://scenes/Main.tscn").instantiate()
 root.add_child(g)
 await process_frame
 g.start_game(false)
 await ticks(30)
 p=g.player;r=g.world.frontiers.realms
func warm(d:Dictionary)->void:
 r.dressing.request(d.id)
 for j in range(120):
  r.dressing.poll()
  if r.dressing.ready(d.id):break
  await process_frame
func run()->void:
 await setup()
 var rewards0:Dictionary=r.frontier.profile.realm_rewards.duplicate(true)
 var initial_pos:Vector3=p.position
 for d in [Data.REALMS[0],Data.EXTENDED_REALMS[0],Data.SECOND_REALMS[0]]:
  await warm(d)
  r._enter(d)
  ck(d.id+" actual incremental construction active",r.active and r.building_realm)
  await process_frame
  var old_root:Node=r.realm_root
  r._leave(true)
  # A second enter while the first constructor owns resources must not alias.
  r._enter(Data.SECOND_REALMS[-1])
  ck(d.id+" old build retains ownership until drained",r.realm.get("id","")==d.id or not r.active)
  ck(d.id+" build cancellation ends",await wait_built())
  await idle(5)
  ck(d.id+" no active world or live partial root after cancellation",not r.active and r.realm.is_empty() and not is_instance_valid(old_root))
  ck(d.id+" no reward and no position warp",r.frontier.profile.realm_rewards==rewards0 and p.position.distance_to(initial_pos)<1.5)
  ck(d.id+" no stale seals/actors/terrain",r.actors.is_empty() and r.seals.is_empty() and r.terrain_record.is_empty())
 # Real production route: return to title while staged build in flight.
 var last=Data.SECOND_REALMS[1]
 await warm(last)
 r._enter(last)
 ck("return-menu interrupt starts while building",r.building_realm)
 var old_world:Node=g.world
 g.pause_game()
 g.return_menu()
 for j in range(400):
  await process_frame
  if is_instance_valid(g.world) and g.world!=old_world and not is_instance_valid(old_world):break
 ck("menu rebuilt without former world",g.state=="menu" and is_instance_valid(g.world) and not is_instance_valid(old_world))
 g.start_game(false)
 await ticks(30);r=g.world.frontiers.realms;p=g.player
 ck("fresh Free Exploration starts after interrupted load",g.state=="play" and is_instance_valid(r) and not r.active)
 var again=Data.REALMS[0]
 await warm(again)
 r._enter(again)
 ck("subsequent realm can fully build",await wait_built(500) and r.active and not r.realm.is_empty())
 if r.active:r._leave(true)
 await idle(8)
 ck("subsequent realm cleans up normally",not r.active and r.actors.is_empty())
 print("P22_CANCEL_GATE ",passed,"/",n)
 g.queue_free();await idle(4);quit(n-passed)
