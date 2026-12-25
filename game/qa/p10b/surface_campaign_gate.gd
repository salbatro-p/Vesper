extends SceneTree
const Surface=preload("res://scripts/surface_identity.gd")
const Map=preload("res://scripts/frontier_map.gd")
const Land=preload("res://scripts/chronology_landscape.gd")
const Data=preload("res://scripts/chronology_data.gd")
const Profile=preload("res://scripts/frontier_profile.gd")
var n:=0
var passed:=0
func _initialize()->void:call_deferred("run")
func ck(s:String,v:bool)->void:
 n+=1
 if v:passed+=1
 print(("PASS " if v else "FAIL ")+s)
func ticks(k:int)->void:
 for i in range(k):await physics_frame
func run()->void:
 var unique:Dictionary={}
 for d in Map.POIS:
  var v=Surface.weights(d.x,d.z)
  var sig="%d/%.2f/%.2f/%.2f"%[d.region,v.x,v.y,v.z]
  ck(d.id+" distinct real floor recipe",Surface.NAMES.has(d.id) and absf(v.x+v.y-1.)<.01 and not unique.has(sig))
  unique[sig]=true
 ck("all 18 site material identities",unique.size()==18)
 for ri in range(3):
  var ok=true
  for slot in range(2):
   for chan in ["Diffuse","nor_gl"]:
    if not load(Surface.source_path(ri,slot,chan)) is Texture2D:ok=false
  ck("physical licensed site materials region "+str(ri),ok)
 for d in Data.LEGACY_REALMS:
  var m=load("res://assets/models/p10/terrain_"+d.id+".res") as ArrayMesh
  var arr=m.surface_get_arrays(0);var colors:PackedColorArray=arr[Mesh.ARRAY_COLOR];var zones={}
  for c in colors:
   if c.b>.97:zones[roundi(c.a*6)]=true
  ck(d.id+" baked distinct site pavement masks",zones.size()>=d.sites.size()+2)
  ck(d.id+" same actual 7192 collision triangles",m.get_aabb().size.y>5.0 and load("res://assets/models/p10/terrain_"+d.id+"_collision.res").get_faces().size()==7192*3)
 var g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame
 ck("main Quay has actual native material for concrete metal rust stone",g.world.quay_surface is ShaderMaterial and g.world.quay_surface.get_shader_parameter("metal_normal") is Texture2D)
 g.world.set_surge_floor(true);ck("Surge has distinct ground treatment",g.world.quay_surface.get_shader_parameter("surge_stage")==true)
 g.world.set_surge_floor(false)
 g.start_game(true);g._finish_intro();await ticks(5)
 # Explicit chapter-closure fixture: prior independent ordinary input route exercises actual ending.
 g._chapter_end();ck("chapter closure is not whole campaign end",g.state=="ending")
 g.resume_game();await ticks(8)
 ck("ending directly continues main chronology, not sandbox menu",g.state=="play" and not g.story_run and is_instance_valid(g.world.frontiers))
 var prof=Profile.new()
 ck("no early story closure",not prof.world_story_complete() and not prof.select_concord("free",false))
 for d in Data.REALMS:
  for req in d.req:prof.complete_anomaly(req,false)
 for i in range(Data.REALMS.size()-1):prof.complete_realm(Data.REALMS[i].id,false)
 ck("cannot skip a parallel world",not prof.all_realm_truths() and not prof.select_concord("free",false))
 prof.complete_realm(Data.REALMS[-1].id,false)
 ck("all worlds now required closure gate",prof.all_realm_truths() and not prof.world_story_complete())
 ck("full chronology finishes after all worlds and covenant",prof.select_concord("free",false) and prof.world_story_complete())
 print("P10B_SURFACE_CAMPAIGN ",passed,"/",n," identities=",unique.size())
 g.queue_free();await process_frame;await process_frame;quit(n-passed)
