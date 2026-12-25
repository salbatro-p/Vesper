extends SceneTree
var n:=0
var passed:=0
func _initialize()->void:call_deferred("run")
func ck(s:String,ok:bool)->void:
 n+=1
 if ok:passed+=1
 print(("PASS " if ok else "FAIL ")+s)
func find_anim(node:Node)->AnimationPlayer:
 if node is AnimationPlayer:return node
 for c in node.get_children():
  var a=find_anim(c)
  if a:return a
 return null
func find_skeleton(node:Node)->Skeleton3D:
 if node is Skeleton3D:return node
 for c in node.get_children():
  var a=find_skeleton(c)
  if a:return a
 return null
func run()->void:
 for name in ["black-humanoid-robot","factory-worker-character","female-elf-warrior","fantasy-dwarf-king","minotaur-creature","fantasy-giant-with-club"]:
  var s:PackedScene=load("res://assets/models/rift-detail-"+name+".glb")
  var a=s.instantiate();root.add_child(a);await process_frame
  var ap=find_anim(a);var sk=find_skeleton(a)
  ck(name+" has actual native Skeleton3D",is_instance_valid(sk) and sk.get_bone_count()>=16)
  ck(name+" imports all seven actual authored clips",is_instance_valid(ap) and ap.has_animation("Running_A") and ap.has_animation("Death_A") and ap.has_animation("1H_Melee_Attack_Chop") and ap.get_animation_list().size()==7)
  var before:Array[Quaternion]=[]
  ap.play("Running_A");ap.seek(.10,true);ap.advance(0)
  for i in range(sk.get_bone_count()):before.append(sk.get_bone_pose_rotation(i))
  ap.seek(.52,true);ap.advance(0)
  var changes=0
  for i in range(sk.get_bone_count()):
   if before[i].angle_to(sk.get_bone_pose_rotation(i))>.02:changes+=1
  ck(name+" actual skeletal motion changes >=3 joint poses",changes>=3)
  a.queue_free();await process_frame
 print("RIG_RUNTIME_GATE ",passed,"/",n)
 quit(n-passed)
