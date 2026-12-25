extends SceneTree
var g:Node
var r:Node
var p:Node
var total:=0
var passed:=0
func _initialize()->void:call_deferred("run")
func ticks(n:int)->void:
 for i in range(n):await physics_frame
func ck(s:String,ok:bool)->void:
 total+=1
 if ok:passed+=1
 print(("PASS " if ok else "FAIL ")+s)
func wave_fixture()->void:
 for a in r.actors.duplicate():
  if is_instance_valid(a) and a.faction=="hostile" and not a.dead:a.receive_hit(a.max_hp+a.guard+100,Vector3.ZERO,true)
 await ticks(5);r.wave_wait=.01;await ticks(3)
func run()->void:
 g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame;g.start_rift();await ticks(95);r=g.world.rift;p=g.player
 await wave_fixture()
 var beast:CharacterBody3D
 for a in r.actors:
  if is_instance_valid(a) and a.role=="beast" and not a.dead:beast=a
 ck("wave 2 uses actual detailed minotaur rig",is_instance_valid(beast) and beast.slug=="rift-detail-minotaur-creature")
 if is_instance_valid(beast):
  p.position=beast.position+Vector3(0,0,-7.0);p.velocity=Vector3.ZERO
  var before=beast.position
  await ticks(150)
  ck("minotaur performs real charge state and moves",beast.charge_events>0 and beast.position.distance_to(before)>1.0)
 await wave_fixture()
 var giant:CharacterBody3D
 for a in r.actors:
  if is_instance_valid(a) and not a.dead and a.role=="giant":giant=a
 ck("wave 3 creates physically tall detailed giant",is_instance_valid(giant) and giant.stature>4 and giant.slug=="rift-detail-fantasy-giant-with-club")
 if is_instance_valid(giant):
  var hp0=giant.hp;var guard0=giant.guard
  g.world.damage_at(giant,1.0,Vector3(1,0,0))
  ck("titan shield absorbs actual game damage before health",giant.hp==hp0 and giant.guard<guard0)
  g.world.damage_at(giant,4.0,Vector3(1,0,0))
  ck("breaking shield then reduces native actor hit points",giant.guard==0 and giant.hp<hp0)
 print("RIFT_BEHAVIOUR_GATE ",passed,"/",total," known fixtures separate from normal route")
 g.queue_free();await process_frame;quit(total-passed)
