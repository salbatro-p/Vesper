extends SceneTree
# Explicit pose fixtures exercise the live motor and viewmodel, without
# touching user's save. Real beam activation and attachment are checked.
func _initialize():call_deferred("run")
func ticks(n:int):
 for i in range(n):await physics_frame
func check_socket(s:Node3D,h:Node3D)->float:
 return (s.position+s.basis.y*.5).distance_to(h.transform*Vector3(0,-.158,0))
func run():
 var g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame;g.start_game(false);await ticks(30);var p=g.player
 var good=0
 for i in range(6):
  p.mode=i;await ticks(25)
  var dist=check_socket(p.right_sleeve,p.hand)
  var left=check_socket(p.left_sleeve,p.left_hand)
  var valid=dist<.0002 and left<.0002 and p.right_sleeve.get_child_count()==8
  if valid:good+=1
  print("ARM_LINK ",i," right=",dist," left=",left," ",("PASS" if valid else "FAIL"))
 p.mode=4;p.power_cooldown=0;p.begin_shear();await ticks(4)
 var beam=p.shearing and p.left_sleeve.visible and check_socket(p.left_sleeve,p.left_hand)<.0002
 if beam:good+=1
 print("ARM_LINK SHEAR ",beam)
 p.end_shear();await ticks(4)
 var hide=not p.left_sleeve.visible
 if hide:good+=1
 print("ARM_LINK RELEASE ",hide)
 print("P19_ARM_LINK ",good,"/8")
 g.queue_free();await process_frame;await process_frame;quit(8-good)
