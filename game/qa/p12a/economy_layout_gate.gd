extends SceneTree
const Vault=preload("res://scripts/vault.gd")
const Preview=preload("res://scripts/vault_preview.gd")
const Profile=preload("res://scripts/frontier_profile.gd")
const Data=preload("res://scripts/chronology_data.gd")
const Map=preload("res://scripts/frontier_map.gd")
var g:Node
var h:Control
var p:Node
var n:=0
var good:=0
var samples:Array=[]
func _initialize()->void:call_deferred("run")
func ck(s:String,v:bool)->void:
 n+=1
 if v:good+=1
 print(("PASS " if v else "FAIL ")+s)
func ticks(k:int)->void:
 for i in range(k):await physics_frame
func check_layout(label:String)->bool:
 var bounds=Rect2(Vector2.ZERO,h.size);var okay=true
 var boxes:Array[Rect2]=[];var rows=[]
 for b in h.menu_buttons:
  var rr=b.get_global_rect()
  if rr.position.x< -.5 or rr.position.y< -.5 or rr.end.x>bounds.end.x+.5 or rr.end.y>bounds.end.y+.5:
   print("UI_OUTSIDE ",label," ",b.text," rect=",rr," bounds=",bounds);okay=false
  for prev in boxes:
   if prev.intersects(rr.grow(-.6)):
    print("UI_OVERLAP ",label," ",b.text," rect=",rr," prev=",prev);okay=false
  boxes.append(rr)
  rows.append({"text":b.text,"rect":[rr.position.x,rr.position.y,rr.size.x,rr.size.y],"disabled":b.disabled})
 samples.append({"state":label,"size":[h.size.x,h.size.y],"logical":[h.design_size.x,h.design_size.y],"scale":h.ui_scale,"buttons":rows})
 return okay
func measure_layout()->void:
 for dim in [Vector2(960,540),Vector2(1280,720),Vector2(1920,1080),Vector2(2560,1440),Vector2(2400,1080),Vector2(1440,1080)]:
  h.size=dim;h._layout()
  for state in ["menu","pause","journal","ending","rift_end","rush_end","vault","frontier_map"]:
   h.show_state(state)
   if state=="frontier_map":h._map_page(2)
   ck("native control layout "+str(dim)+" "+state,check_layout(state))
 h.size=Vector2(1280,720);h._layout()
func gather_meshes(node:Node,out:Array[MeshInstance3D])->void:
 for child in node.get_children():
  if child is MeshInstance3D:out.append(child)
  gather_meshes(child,out)
func fingerprints()->void:
 var keys={}
 for item in Vault.ITEMS:
  var root0=Node3D.new();Preview.design(root0,int(item.design))
  var pieces=0;var vtx=0;var sig=[]
  var meshes:Array[MeshInstance3D]=[];gather_meshes(root0,meshes)
  for c in meshes:
   if c is MeshInstance3D:
    pieces+=1
    for surf in range(c.mesh.get_surface_count()):
     var a=c.mesh.surface_get_arrays(surf);vtx+=a[Mesh.ARRAY_VERTEX].size()
    sig.append([c.mesh.get_class(),str(c.position),str(c.mesh.get_aabb().size)])
  var key=JSON.stringify(sig)
  ck("native 3D product "+item.id+" unique",pieces>=3 and vtx>70 and not keys.has(key))
  keys[key]=true;root0.free()
 print("VAULT_NATIVE_GEOMETRIES ",keys.size())
func run()->void:
 var cfg=ConfigFile.new();cfg.set_value("vault","credits",1000);cfg.set_value("vault","runs",0);cfg.set_value("vault","owned",{"lattice":true,"coil":true});cfg.save(Vault.FILE)
 g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame
 h=g.hud;p=g.player
 g.vault.load_profile();g._sync_vault()
 ck("old exact save preserves balance and owned items",g.vault.credits==1000 and g.vault.owned.size()==2)
 ck("24 distinct catalog IDs, eight categories",Vault.ITEMS.size()==24 and Vault.CATEGORIES.size()==8)
 fingerprints()
 await measure_layout()
 h.show_state("menu")
 # Actual native button handler opens the store; legacy identity kept.
 g.open_vault()
 ck("actual store has 3 cards 8 tabs and two controls",g.state=="vault" and h.menu_buttons.size()==13)
 h.menu_buttons[3+6].pressed.emit()
 ck("actual fieldwork tab shows six-new-item catalog subset",h.vault_page==6 and h.vault_visible()[0].id=="survey_scope" and h.vault_visible().size()==3)
 ck("early advanced field kit button locked",h.menu_buttons[1].disabled and not g.vault.purchase("weather_mesh"))
 # Validate save failure after debit attempt: real filesystem tmp path is a
 # directory in this isolated test profile, not user data.
 var bad=Profile.new()
 for d in Data.REALMS:
  for id in d.req:bad.complete_anomaly(id,false)
  bad.complete_realm(d.id,false)
 for d in Data.EXTENDED_REALMS:
  var key={"tide":"sounding_coil","mirage":"beam_collimator","astral":"ridge_harness"}[d.id]
  bad.grant_realm_tool(key,false);bad.record_realm_lore(d.id,false)
 var orig=g.vault.credits
 var tmp=ProjectSettings.globalize_path(Vault.FILE+".tmp")
 DirAccess.make_dir_absolute(tmp)
 ck("real failed ledger save rolls back shard award",g.vault.reconcile_frontier(bad,true)==0 and g.vault.credits==orig and g.vault.rewarded.is_empty())
 ck("real failed purchase save rolls back debit and ownership",not g.vault.purchase("survey_scope",true) and g.vault.credits==orig and not g.vault.owned.has("survey_scope"))
 DirAccess.remove_absolute(tmp)
 # Native app progression fixture: prior truth/tool/lore acquisition tested
 # separately through actual player input in P11A/B.
 g.close_vault();g.start_game(false);await ticks(30)
 p=g.player;var f=g.world.frontiers
 if not is_instance_valid(f):
  await ticks(10);f=g.world.frontiers
 f.profile=bad
 p.position=Vector3(66,1,80);p.velocity=Vector3.ZERO;await ticks(150)
 ck("frontier entry fixture loads actual world mode",f.active)
 g._collect_frontier_shards();g._sync_vault()
 ck("actual progression ledger credits all six truths, six archives, three tools and three testimonies exactly once",g.vault.credits==orig+138 and g.vault.rewarded.size()==18 and g.vault.mastery()==3)
 g._collect_frontier_shards()
 ck("repeated reconciliation cannot duplicate shards",g.vault.credits==orig+138)
 ck("ledger and balance save together",g.vault.persist()==OK)
 var saved=Vault.new();saved.load_profile()
 ck("independent readback and crash-retry ledger preserves funds, no duplicate",saved.credits==orig+138 and saved.rewarded.size()==18 and saved.reconcile_frontier(bad,true)==0)
 g.pause_game();g.open_vault()
 ck("vault opens from actual paused gameplay",g.state=="vault" and paused)
 var bought:=0
 for cat in [6,7]:
  h.menu_buttons[3+cat].pressed.emit()
  ck("new category actual buttons active "+str(cat),h.vault_page==cat and h.vault_visible().size()==3 and check_layout("vault "+str(cat)))
  for i in range(3):
   var item=h.vault_visible()[i];var before=g.vault.credits
   h.menu_buttons[i].pressed.emit()
   ck("actual touchable button purchases and equips "+item.id,g.player.upgrades.get(item.id,false) and g.vault.credits==before-int(item.cost))
   bought+=1
 ck("all six new useful devices installed",bought==6 and g.vault.owned.size()==8)
 h.menu_buttons[-1].pressed.emit();ck("store return restores pause",g.state=="pause" and paused)
 h.menu_buttons[0].pressed.emit();ck("native resume unpauses play",g.state=="play" and not paused)
 # Actual HUD settings and all 6 ledger cards. Profile is a fixture with truths.
 g.open_journal();await process_frame
 ck("actual Atlas entered while playing",g.state=="frontier_map")
 if g.state!="frontier_map":quit(1);return
 h.menu_buttons[-2].pressed.emit()
 ck("world journal actual button opens six selectable rows",h.frontier_page==2 and h.menu_buttons.size()==10 and check_layout("world ledger"))
 for i in range(6):
  h.menu_buttons[i].pressed.emit()
  ck("inspect actual world detail row "+str(i),h.world_selection==i and h.frontier_realms.has(Data.REALMS[i].id))
 h.menu_buttons[-1].pressed.emit();ck("journal closes directly into play",g.state=="play" and not paused)
 # Store control geometry exported for offline schematic review, not screenshot.
 var fl=FileAccess.open("res://qa/p12a/control-layout-evidence.json",FileAccess.WRITE)
 fl.store_string(JSON.stringify(samples,"  "));fl.close()
 print("P12A_ECONOMY_LAYOUT_GATE ",good,"/",n," sample_layouts=",samples.size()," balance=",g.vault.credits)
 g.queue_free();await process_frame;await process_frame;quit(n-good)
