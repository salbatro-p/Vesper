extends SceneTree
const V=preload("res://scripts/vault.gd")
const Preview=preload("res://scripts/vault_preview.gd")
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
   if a.intersection(h.menu_buttons[j].get_global_rect()).get_area()>1.0:return false
 return true
func run():
 var ids={};var shapes={}
 for i in V.ITEMS:
  ids[i.id]=true
  var node=Node3D.new();root.add_child(node);Preview.design(node,int(i.design))
  var signature=[]
  for child in node.get_children():
   if child is MeshInstance3D:signature.append(str(child.mesh.get_class())+str(child.mesh.get_aabb())+str(child.transform))
  shapes[str(signature)]=true
  ck("native mesh artifact "+i.id,signature.size()>=2)
  node.queue_free()
 ck("36 unique ids and native silhouettes",ids.size()==36 and shapes.size()==36)
 for i in range(12):ck("category %d exactly three items"%i,V.ITEMS.filter(func(k):return int(k.category)==i).size()==3)
 g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame;h=g.hud
 g.vault.credits=2000;g.vault.runs=3;g.open_vault()
 for cat in range(8,12):
  await click(h.menu_buttons[3+cat])
  ck("native click category %d"%cat,h.vault_page==cat and h.menu_buttons.size()==17)
  for j in range(3):
   var item=h.vault_visible()[j];var before=g.vault.credits
   if not g.vault.rewarded.has(item.requires):ck("unearned record prevents purchase "+item.id,h.menu_buttons[j].disabled and not g.vault.purchase(item.id) and g.vault.credits==before)
   g.vault.rewarded[item.requires]=true;g._sync_vault();h.show_state("vault");await process_frame
   await click(h.menu_buttons[j])
   ck("native purchase "+item.id,g.vault.owned.has(item.id) and g.player.upgrades.has(item.id) and g.vault.credits==before-int(item.cost))
   ck("no duplicate debit "+item.id,not g.vault.purchase(item.id) and g.vault.credits==before-int(item.cost))
 for dims in [Vector2(960,540),Vector2(1280,720),Vector2(2400,1080)]:
  h.size=dims;h._layout();await process_frame
  ck("17 buttons contained and separated "+str(dims),h.menu_buttons.size()==17 and valid_layout())
  var text_clear=true
  var width:float=h._vault_card_rect(0).size.x-32
  for item in V.ITEMS:
   var dl=h._wrap_lines(item.detail,width,15)
   var cl=h._wrap_lines(item.clue,width,12)
   if 244+(dl.size()-1)*18.75+3>299-12 or 299+(cl.size()-1)*15+3>321:text_clear=false;print("TEXT_COLLISION ",item.id," ",dl.size()," ",cl.size())
  ck("all 36 detail and clue blocks clear divider "+str(dims),text_clear)
 ck("isolated profile save",g.vault.persist()==OK)
 var v=V.new();v.load_profile()
 ck("independent profile reload all 12 records and installs",v.owned.size()==12 and v.rewarded==g.vault.rewarded and v.credits==g.vault.credits)
 g.close_vault();g.start_game(false);await ticks(30);g.player.position=Vector3(66,1,80);await ticks(180)
 var f=g.world.frontiers
 g.player.upgrades={};f.hp=100;f.recovery_point();ck("native unmodified fall penalty 18",is_equal_approx(f.hp,82.))
 g.player.upgrades={"lifeline_spool":true};f.hp=100;f.recovery_point();ck("native lifeline penalty 9",is_equal_approx(f.hp,91.))
 g.player.upgrades={};f.hp=100;f.take_damage(20,"SECOND ACT WEATHER");ck("unmodified weather 20",is_equal_approx(f.hp,80.))
 g.player.upgrades={"oath_aegis":true};f.hp=100;f.take_damage(20,"SECOND ACT WEATHER");ck("oath weather harm 17.6",is_equal_approx(f.hp,82.4))
 f.hp=60;f.recovery=0;g.player.upgrades={};await ticks(60);var plain=f.hp-60.
 f.hp=60;f.recovery=0;g.player.upgrades={"field_balm":true};await ticks(60);var balm=f.hp-60.
 ck("native balm recovery +20%% (%.3f vs %.3f)"%[balm,plain],plain>0 and absf(balm/plain-1.2)<.05)
 var fx=g.player.power_fx
 fx.low_flash=false;fx.update_shear(Vector3(0,3,0),Vector3(0,3,40),true,Vector3.FORWARD,.7,true)
 ck("two helix meshes and six pooled packets",fx.shear_filaments.size()==2 and fx.shear_packets.size()==6 and fx.shear_filaments[0].visible)
 ck("native beam midpoint and axial scale",fx.shear_filaments[0].global_position.distance_to(Vector3(0,3,20))<.001 and absf(fx.shear_filaments[0].global_basis.y.length()-40)<.001)
 fx.low_flash=true;fx.update_shear(Vector3(0,3,0),Vector3(0,3,40),true,Vector3.FORWARD,.7,true)
 ck("low flash suppresses helix and travel effects",fx.shear_filaments.all(func(x):return not x.visible) and fx.shear_packets.all(func(x):return not x.visible))
 fx.hide_shear();ck("release hides shear root",not fx.shear_root.visible)
 print("P18_ECONOMY ",passed,"/",n)
 g.queue_free();await process_frame;await process_frame;quit(n-passed)
