extends SceneTree
const Data=preload("res://scripts/chronology_data.gd")
const Map=preload("res://scripts/frontier_map.gd")
var g:Node
var h:Control
var n:=0
var passed:=0
func _initialize():call_deferred("run")
func ck(s:String,v:bool)->void:
 n+=1
 if v:passed+=1
 print(("PASS " if v else "FAIL ")+s)
func ticks(k:int)->void:
 for i in range(k):await physics_frame
func click(b:Button)->void:
 var pos=b.get_global_rect().get_center()
 var m=InputEventMouseMotion.new();m.position=pos;m.global_position=pos;root.push_input(m,true);await process_frame
 for down in [true,false]:
  var e=InputEventMouseButton.new();e.position=pos;e.global_position=pos;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down;root.push_input(e,true);await process_frame
func valid_layout()->bool:
 var viewport=Rect2(Vector2.ZERO,h.size)
 for i in range(h.menu_buttons.size()):
  var a=h.menu_buttons[i].get_global_rect()
  if not viewport.encloses(a):return false
  for j in range(i):
   if a.intersects(h.menu_buttons[j].get_global_rect()) and a.intersection(h.menu_buttons[j].get_global_rect()).get_area()>1.0:return false
 return true
func run():
 g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame;g.start_game(false);await ticks(30);h=g.hud
 g.player.position=Vector3(66,1,80);await ticks(180)
 var f=g.world.frontiers
 for d in Data.REALMS:
  for a in d.req:f.profile.complete_anomaly(a,false)
  f.profile.complete_realm(d.id,false)
 f.profile.select_concord("free",false)
 for d in Map.SOUTHLINE_POIS:f.profile.complete_southline(d.id,false)
 g.open_journal();await process_frame
 var b:Button
 for item in h.menu_buttons:
  if item.text.begins_with("WORLDS / "):b=item;break
 ck("correct actual nine-world navigation tab",is_instance_valid(b) and b.text=="WORLDS / 9")
 if is_instance_valid(b):await click(b)
 ck("native click opens nine selectable world entries",h.frontier_page==2 and h.menu_buttons.size()==13)
 for i in range(9):
  if h.menu_buttons.size()<=i:break
  await click(h.menu_buttons[i])
  ck("native mouse selects world "+Data.ALL_REALMS[i].id,h.world_selection==i)
 for dims in [Vector2(960,540),Vector2(1280,720),Vector2(2400,1080)]:
  h.size=dims;h._layout();await process_frame
  ck(str(dims)+" nine visible and non-overlapping rows and tabs",h.menu_buttons.size()==13 and valid_layout())
 ck("old six truth completion still intact and chapter two locked pending actual claims",f.profile.world_story_complete() and not f.profile.chapter_two_complete())
 print("P17_WORLD_LEDGER ",passed,"/",n)
 g.queue_free();await process_frame;await process_frame;quit(n-passed)
