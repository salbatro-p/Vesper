extends SceneTree
## Current nine-world ledger. Old P17 test remains unchanged.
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
func frames(k:int)->void:
 for i in range(k):await process_frame
func ticks(k:int)->void:
 for i in range(k):await physics_frame
func tap(b:Button)->void:
 var pos=b.get_global_rect().get_center()
 for down in [true,false]:
  var event=InputEventScreenTouch.new();event.index=0;event.position=pos;event.pressed=down
  root.push_input(event,true);await frames(2)
func valid_layout()->bool:
 var viewport=Rect2(Vector2.ZERO,h.size)
 for i in range(h.menu_buttons.size()):
  var b=h.menu_buttons[i]
  var a=b.get_global_rect()
  if i<9 and absf(a.position.x-34.*h.ui_scale)>2.:
   print("ROW_ALIGNMENT ",i," rect=",a);return false
  if not viewport.encloses(a):
   print("OUTSIDE ",i," ",b.text," rect=",a," bounds=",viewport);return false
  if b.get_theme_font("font").get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,b.get_theme_font_size("font_size")).x>b.size.x-8.:
   print("CLIPPED ",i," ",b.text);return false
  if a.size.y<39*h.ui_scale:
   print("SMALL ",i," ",b.text," rect=",a," min=",39*h.ui_scale);return false
  for j in range(i):
   if a.intersection(h.menu_buttons[j].get_global_rect()).get_area()>1.0:
    print("OVERLAP ",i," ",j," ",b.text," rect=",a," other=",h.menu_buttons[j].get_global_rect());return false
 return true
func capture(name:String)->void:
 var out=OS.get_environment("VESPER_P22_VISUALS")
 if out.is_empty() or DisplayServer.get_name()=="headless":return
 DirAccess.make_dir_recursive_absolute(out)
 await frames(6)
 var image=root.get_texture().get_image()
 var rc=image.save_png(out.path_join(name+".png"))
 ck("native raster "+name,rc==OK and image.get_width()>0)
func find_button(label:String)->Button:
 for b in h.menu_buttons:
  if b.text==h.locale.text(label):return b
 return null
func run()->void:
 g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame;g.start_game(false);await ticks(30);h=g.hud
 g.player.position=Vector3(66,1,80);await ticks(180)
 var f=g.world.frontiers
 for d in Data.REALMS:
  for a in d.req:f.profile.complete_anomaly(a,false)
  f.profile.complete_realm(d.id,false)
 f.profile.select_concord("free",false)
 for d in Map.SOUTHLINE_POIS:f.profile.complete_southline(d.id,false)
 g.open_journal();await process_frame
 for lang in ["en","ar"]:
  ck("language stored "+lang,h.locale.set_language(lang))
  h.show_state("frontier_map");await frames(2)
  var b=find_button("WORLDS")
  ck("actual Worlds tab "+lang,is_instance_valid(b))
  if is_instance_valid(b):await tap(b)
  ck("nine selectable entries and five navigation controls "+lang,h.frontier_page==2 and h.menu_buttons.size()==14)
  if h.menu_buttons.size()!=14:continue
  for i in range(9):
   await tap(h.menu_buttons[i])
   ck(lang+" native touch selects "+Data.ALL_REALMS[i].id,h.world_selection==i)
  for dims in [Vector2(960,540),Vector2(1280,720),Vector2(2400,1080)]:
   if DisplayServer.get_name()!="headless":root.size=Vector2i(dims);await frames(5)
   h.size=dims;h._layout();await frames(2)
   ck(lang+" "+str(dims)+" all 14 controls inside non-overlapping",h.menu_buttons.size()==14 and valid_layout())
   if dims==Vector2(1280,720):await capture(lang+"-world-ledger")
  if lang=="ar":
   var localized_all=true
   for i in range(9):
    var original=Data.ALL_REALMS[i].name;var translated=h.locale.text(original);var b0=h.menu_buttons[i]
    if translated==original or not b0.text.contains(translated) or b0.tooltip_text in ["TRUTH RESTORED","FORTRESS CLEARED","SEALED"]:localized_all=false
   ck("all nine localized names and status tooltips",localized_all)
   for s in ["0/3 LENSES  •  RESTORE MECHANISMS","1/2 LOCKS  •  ARCHIVE OPEN","2/3 STARS  •  TRUTH RESTORED","2/2 SEALS  •  GUARDIAN DOWN","1/3 MECHANISMS  •  0/1 GUARDS • CHARGE 22s"]:
    var tr=h.locale.text(s)
    ck("Arabic status: "+s,tr!=s and not tr.contains("LENSES") and not tr.contains("LOCKS") and not tr.contains("STARS") and not tr.contains("SEALS") and not tr.contains("GUARDS") and not tr.contains("CHARGE"))
  var fort=find_button("FORTRESSES")
  ck(lang+" fortresses map tab real button",is_instance_valid(fort))
  if is_instance_valid(fort):await tap(fort)
  ck(lang+" native map tab selection",h.frontier_page==3)
 ck("old six truth completion still intact and chapter two locked pending actual claims",f.profile.world_story_complete() and not f.profile.chapter_two_complete())
 var back=find_button("BACK TO PLAY")
 if is_instance_valid(back):await tap(back)
 ck("real touch returns to play",g.state=="play")
 print("P22_WORLD_LEDGER ",passed,"/",n)
 g.queue_free();await frames(3);quit(n-passed)
