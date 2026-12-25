extends Node3D
## One bounded separate physical environment at a time. Real entrance/exit
## plane crossing, no debug relocation on normal play. Profile rewards are atomic.
const Data=preload("res://scripts/chronology_data.gd")
const Land=preload("res://scripts/chronology_landscape.gd")
const Dressing=preload("res://scripts/chronology_dressing.gd")
var dressing=Dressing.new()
const Extension=preload("res://scripts/chronology_extension.gd")
var extension=Extension.new()
const SecondAct=preload("res://scripts/chronology_second_act.gd")
var second_act=SecondAct.new()
const Population=preload("res://scripts/chronology_population.gd")
var population=Population.new()
var per_actor_attack:Dictionary={}
var hit_feedback:Dictionary={}
var local_attacks:=0
var terrain_record:Dictionary={}
var second_mesh_warm:Dictionary={}
var second_mesh_cache:Dictionary={}
var ring_center:=Vector2.ZERO
var next_ring_update:=0.0
const Map=preload("res://scripts/frontier_map.gd")
const Actor=preload("res://scripts/rift_actor.gd")
const ShaderFold=preload("res://assets/shaders/chronology_fold.gdshader")
const ORIGIN=Vector3(2000,0,0)
var frontier:Node
var world:Node3D
var player:CharacterBody3D
var gates:Dictionary={}
var active:=false
var realm:Dictionary={}
var realm_root:Node3D
var actors:Array[CharacterBody3D]=[]
var guardian:CharacterBody3D
var witness:CharacterBody3D
var seals:Array=[]
var seals_found:Dictionary={}
var guardian_down:=false
var claimed:=false
var gateway_return:Vector3
var previous_z:=0.0
var return_previous:=0.0
var clock:=0.0
var cooldown:=0.0
var hazard_cd:=0.0
var hazard_meshes:Array[MeshInstance3D]=[]
var target:Dictionary={}
var status_text:=""
var entries:=0
var exits:=0
var defeats:=0
var real_hits:=0
var hazard_hits:=0
var bad_alignments:=0
const TESTIMONIES={
 "clockwork":"I thought the Orchard caused the collapse. But the final chime contains our own workers' voices from before we built the clocks. Someone folded their warning backwards. We were the ones who locked ourselves inside.",
 "verdant":"The machines were not our enemy. The roots remember the giant's last oath. We kept the seed alive by hiding a single future, and mistook every other possible future for a threat.",
 "cairn":"The first sun did not die. The three nations heard the same warning at different moments and each sealed its own door. The thing beneath the seams feeds on isolation, not on time. Carry our oath into the White Meridian.",
 "tide":"Our charts show the same refugees reaching different centuries. It is not time that has erased them: the closed seams divided their memories. The Compass will keep you steady as you return.",
 "mirage":"Three lenses project three true histories. None can replace the others. A single account of the catastrophe is itself a trap. Carry this Cipher; you need every truth.",
 "stormworks":"The storm cities did not generate power by stealing time. They shared it over three bridges. The first catastrophe began when someone broke that agreement; this core reconnects the living signal.",
 "silva":"The forest remembers every traveler, not just one chosen ruler. The arches keep the nomads' promise: nobody is excluded from the routes between worlds.",
 "embervault":"The titans made an oath that no era could be sacrificed to protect another. The nine truths now agree. The seal is not a weapon against another civilization but a promise that each history will survive.",
 "astral":"The observatory measured a space outside all six histories. The seam does not need to imprison them. At the Concord, your covenant will determine whether they share their futures. Take our Anchor."
}
signal information(message:String)
signal transmission(title:String,line:String)

func setup(f:Node)->void:frontier=f;world=f.world;player=f.player;extension.setup(self);population.setup(self);second_act.setup(self)
func _exit_tree()->void:dressing.drain()
func _flat(a:Vector3,b:Vector3)->float:return Vector2(a.x-b.x,a.z-b.z).length()
func _mat(c:Color,rough:float=.68,metal:float=.18,emission:float=0.0)->StandardMaterial3D:return world._mat(c,rough,metal,emission)
func _mesh(root:Node3D,mesh:Mesh,p:Vector3,m:Material)->MeshInstance3D:
 var n=MeshInstance3D.new();n.mesh=mesh;n.position=p;n.material_override=m;root.add_child(n);return n
func _box(root:Node3D,p:Vector3,size:Vector3,m:Material,solid:bool=false,yaw:float=0.0)->Node3D:
 var n:Node3D
 if solid:n=StaticBody3D.new()
 else:n=Node3D.new()
 n.position=p;n.rotation.y=yaw;root.add_child(n)
 var geo=BoxMesh.new();geo.size=size;_mesh(n,geo,Vector3.ZERO,m)
 if solid:
  var sh=BoxShape3D.new();sh.size=size;var col=CollisionShape3D.new();col.shape=sh;n.add_child(col)
 return n
func _label(root:Node3D,p:Vector3,line:String,c:Color,size0:int=33)->Label3D:
 var n=Label3D.new();n.position=p;n.text=line;n.font_size=size0;n.pixel_size=.012;n.billboard=BaseMaterial3D.BILLBOARD_ENABLED;n.outline_size=8;n.modulate=c;n.visibility_range_end=46;root.add_child(n);return n
func _column(root:Node3D,p:Vector3,r:float,h:float,m:Material,sides:int=6)->Node3D:
 var b=StaticBody3D.new();b.position=p+Vector3.UP*h*.5;root.add_child(b)
 var geo=CylinderMesh.new();geo.top_radius=r*.55;geo.bottom_radius=r;geo.height=h;geo.radial_segments=sides
 _mesh(b,geo,Vector3.ZERO,m)
 var shp=CylinderShape3D.new();shp.radius=r;shp.height=h;var col=CollisionShape3D.new();col.shape=shp;b.add_child(col);return b
func _model(root:Node3D,slug:String,p:Vector3,sz:Vector3,yaw:float=0.0)->Node3D:
 if not world.cache.has(slug):return null
 var b=StaticBody3D.new();b.position=Land.point(realm.id,p)+Vector3.UP*sz.y*.5;b.rotation.y=yaw;root.add_child(b)
 b.add_child(world.visual(slug,sz))
 var sh=BoxShape3D.new();sh.size=sz;var col=CollisionShape3D.new();col.shape=sh;b.add_child(col)
 return b
func _fold(root:Node3D,p:Vector3,c:Color)->Dictionary:
 var seam=Node3D.new();seam.position=p;root.add_child(seam)
 var mat=ShaderMaterial.new();mat.shader=ShaderFold;mat.set_shader_parameter("tint",c);mat.set_shader_parameter("opening",0.0)
 var surface=QuadMesh.new();surface.size=Vector2(4.5,5.4)
 var window=_mesh(seam,surface,Vector3.UP*2.7,mat);window.visible=false
 var shards:Array[Node3D]=[]
 for j in range(6):
  var piece=Node3D.new();seam.add_child(piece);shards.append(piece)
  var geom=PrismMesh.new();geom.size=Vector3(.85,2.25,.34)
  _mesh(piece,geom,Vector3.ZERO,_mat(Color(.10,.17,.23).lerp(c,.18),.34,.72))
  var light=PrismMesh.new();light.size=Vector3(.15,1.9,.40);_mesh(piece,light,Vector3.ZERO,_mat(c,.2,.2,2.0))
 return {"root":seam,"window":window,"mat":mat,"pieces":shards}
func _animate_fold(f:Dictionary,amount:float)->void:
 f.window.visible=amount>.22;f.mat.set_shader_parameter("opening",amount)
 for j in range(6):
  var piece:Node3D=f.pieces[j];var side=-1.0 if j<3 else 1.0;var tier=float(j%3)
  var collapsed=Vector3(side*(.75+.18*tier),1.2+tier*.96,.12*sin(clock*1.2+j))
  var erected=Vector3(side*(2.4+.13*sin(tier)),.9+tier*1.78,0)
  piece.position=collapsed.lerp(erected,amount)
  piece.rotation=Vector3(0.0,side*(1.1-amount*.95),side*(.75-amount*.7)+sin(clock*1.1+j)*.08*(1.0-amount))
func _available(d:Dictionary)->bool:return Data.eligible(d,frontier.profile.anomalies,frontier.profile.realm_rewards,frontier.profile.southline_rewards,frontier.profile.concord)
func _create_gate(d:Dictionary)->void:
 var r=Node3D.new();r.name="Chronology_"+d.id;r.position=Data.gate_pos(d);add_child(r)
 var title=_label(r,Vector3(0,5.9,0),d.name,d.color)
 var fold=_fold(r,Vector3.ZERO,d.color)
 var nodes:Array=[]
 var stone=_mat(Color(.13,.18,.21),.56,.49)
 for j in range(3):
  var pos=Vector3((j-1)*3.2,0,-4.6)
  pos.y=Map.height(r.position.x+pos.x,r.position.z+pos.z)-r.position.y
  var column=_column(r,pos,.42,1.05,stone,6)
  var prism=PrismMesh.new();prism.size=Vector3(.60,.96,.54);var gem=_mesh(r,prism,pos+Vector3.UP*1.52,_mat(d.color,.3,.25,1.2));gem.rotation.y=.7*j
  var mark=_label(r,pos+Vector3.UP*2.2,Data.gate_names(d)[d.order.find(j)],d.color,24)
  nodes.append({"point":pos+Vector3.UP*1.45,"body":column,"gem":gem,"label":mark})
 gates[d.id]={"root":r,"fold":fold,"title":title,"nodes":nodes,"progress":0,"opening":0.0,"prev":player.position.z-r.position.z}
func _request_second_terrain(id:String)->void:
 if second_mesh_cache.has(id) or second_mesh_warm.has(id):return
 var paths={"mesh":Land.terrain_path(id),"collision":Land.terrain_path(id,true)}
 if not ResourceLoader.exists(paths.mesh) or not ResourceLoader.exists(paths.collision):return
 var accepted=true
 for path in paths.values():
  if ResourceLoader.load_threaded_request(path)!=OK:accepted=false
 if accepted:second_mesh_warm[id]=paths
func _poll_second_terrain()->void:
 for id in second_mesh_warm.keys():
  var paths=second_mesh_warm[id]
  if ResourceLoader.load_threaded_get_status(paths.mesh)==ResourceLoader.THREAD_LOAD_LOADED and ResourceLoader.load_threaded_get_status(paths.collision)==ResourceLoader.THREAD_LOAD_LOADED:
   second_mesh_cache[id]={"mesh":ResourceLoader.load_threaded_get(paths.mesh),"collision":ResourceLoader.load_threaded_get(paths.collision)}
   second_mesh_warm.erase(id)
  elif ResourceLoader.load_threaded_get_status(paths.mesh)==ResourceLoader.THREAD_LOAD_FAILED or ResourceLoader.load_threaded_get_status(paths.collision)==ResourceLoader.THREAD_LOAD_FAILED:
   second_mesh_warm.erase(id)
func _second_ready(id:String)->bool:
 return not Data.second(id) or not ResourceLoader.exists(Land.terrain_path(id)) or not ResourceLoader.exists(Land.terrain_path(id,true)) or second_mesh_cache.has(id)
func _physics_process(dt:float)->void:
 clock+=dt;_poll_second_terrain()
 dressing.advance(dt,String(realm.get("id","")) if active else "")
 dressing.poll()
 if active:
  _tick_realm(dt);return
 if not frontier.active:return
 for d in Data.ALL_REALMS:
  var at=Data.gate_pos(d);var dist=_flat(player.position,at)
  # Never warm locked second-tier ecosystems; avoid evicting shared LODs
  # simply because adjacent gates are nearby.
  if dist<62 and (not Data.extended(d.id) or _available(d)):
   dressing.request(d.id)
   if Data.second(d.id):_request_second_terrain(d.id)
  if not gates.has(d.id) and dist<45 and frontier.chunk_roots.has(Map.tile_at(at)):_create_gate(d)
  if not gates.has(d.id):continue
  var g=gates[d.id]
  if dist>60:
   g.root.queue_free();gates.erase(d.id);continue
  var ready=_available(d) and g.progress==3 and dressing.ready(d.id) and _second_ready(d.id)
  g.opening=move_toward(float(g.opening),1.0 if ready else 0.0,dt*.83)
  _animate_fold(g.fold,g.opening)
  g.title.text=d.name+"\n"+("WALK THROUGH THE SEAM" if g.opening>.95 else "PREPARING REALM" if g.progress==3 and not dressing.ready(d.id) else "ALIGN "+ " → ".join(Data.gate_names(d))+"  %d/3"%g.progress if _available(d) else ("COMPLETE CONCORD + "+d.southline_req.replace("_"," ").to_upper() if Data.second(d.id) else "RECLAIM "+Data.get_realm(d.previous).name if d.has("previous") else "RECOVER BOTH LOCAL HISTORIC ARCHIVES"))
  for j in range(3):
   var gem:MeshInstance3D=g.nodes[j].gem;gem.rotation.y+=dt*.5
   gem.scale=Vector3.ONE*(1.22 if d.order.find(j)<g.progress else .83)
  var z=player.position.z-at.z
  # Crossing is deliberate and directional; merely nearby or pressing twice does not enter.
  if ready and g.opening>.95 and g.prev<0 and z>=0 and absf(player.position.x-at.x)<1.95 and absf(player.position.y-at.y)<2.7:
   _enter(d);return
  g.prev=z
func _visible(point:Vector3,body:Node3D=null)->bool:
 var vec=point-player.camera.global_position
 if vec.length()>(5.125 if player.upgrades.get("rite_link",false) else 4.1) or vec.length()<.01 or (-player.camera.global_basis.z).dot(vec.normalized())<.50:return false
 var exclude:Array[RID]=[player.get_rid()]
 if is_instance_valid(body) and body is CollisionObject3D:exclude.append(body.get_rid())
 return world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(player.camera.global_position,point,1,exclude)).is_empty()
func interaction()->String:
 target={}
 if active:
  if is_instance_valid(witness) and not witness.dead and _visible(witness.position+Vector3.UP*1.4,witness):
   target={"kind":"witness"};return "SPEAK TO "+realm.witness_name
  if Data.second(realm.id):
   var second_action=second_act.interaction()
   if not second_action.is_empty():target={"kind":"second"}
   return second_action
  if Data.extended(realm.id):
   var action=extension.interaction()
   if not action.is_empty():target={"kind":"extension"};return action
   action=population.interaction()
   if not action.is_empty():target={"kind":"population"}
   return action
  for i in range(seals.size()):
   var s=seals[i]
   if not seals_found.has(i) and _visible(s.point,s.body):
    target={"kind":"seal","index":i};return "RECOVER "+realm.symbols[i]
  if guardian_down and seals_found.size()==seals.size() and not claimed and _visible(ORIGIN+Vector3(0,1.8,50)):
   target={"kind":"reward"};return "RECLAIM "+realm.reward.split(" / ")[0]
  return ""
 var best:float=-INF
 var action:String=""
 for d in Data.ALL_REALMS:
  if not gates.has(d.id):continue
  var g=gates[d.id]
  for i in range(3):
   var point:Vector3=g.root.position+g.nodes[i].point
   if _visible(point,g.nodes[i].body):
    var off=point-player.camera.global_position
    var score=(-player.camera.global_basis.z).dot(off.normalized())-off.length()*.028
    if score>best:
     best=score;target={"kind":"align","id":d.id,"index":i}
     action="ALIGN "+Data.gate_names(d)[d.order.find(i)] if _available(d) else "READ SEAM REQUIREMENTS"
 return action
func interact()->bool:
 if interaction().is_empty():return false
 match target.kind:
  "align":
   var d=Data.get_realm(target.id);var g=gates[d.id]
   if not _available(d):information.emit("SEALED / CONCORD AND SOUTHLINE RECORD REQUIRED" if Data.second(d.id) else "SEALED / PRECEDING WORLD TRUTH REQUIRED" if d.has("previous") else "SEALED / TWO LOCAL HISTORIC ARCHIVES REQUIRED");return true
   if g.progress==3:return true
   if target.index==d.order[g.progress]:
    g.progress+=1;information.emit("CHRONOLOGY ALIGNED  %d/3"%g.progress)
    if g.progress==3:transmission.emit(d.era,"The fragments are aligned. Walk through the folding seam to enter the echo.")
   else:g.progress=0;bad_alignments+=1;information.emit("TIME FRACTURE / BEGIN WITH "+Data.gate_names(d)[0])
  "witness":transmission.emit(realm.witness_name,TESTIMONIES[realm.id] if guardian_down or claimed else realm.witness_line)
  "extension":return extension.interact()
  "second":return second_act.interact()
  "population":return population.interact()
  "seal":
   var i=int(target.index)
   if realm.id=="verdant" and i!=seals_found.size():information.emit("MEMORY ORDER / SEED → ROOT → BLOOM");return true
   seals_found[i]=true;seals[i].gem.visible=false;seals[i].label.text="RESTORED";information.emit("RECOVERED  "+realm.symbols[i])
   player.power_fx.burst(seals[i].point,realm.color,2.1,16)
  "reward":
   if frontier.profile.complete_realm(realm.id,frontier.persistent):
    claimed=true
    if realm.id=="verdant":frontier.max_hp+=20.0;frontier.hp=minf(frontier.max_hp,frontier.hp+20.0)
    information.emit("RECLAIMED / "+realm.reward);transmission.emit(realm.witness_name,TESTIMONIES[realm.id])
   else:information.emit("REWARD NOT SAVED / TRY AGAIN")
 return true
func _enter(d:Dictionary)->void:
 realm=d;active=true;entries+=1;clock=0;cooldown=0;hazard_cd=0;next_ring_update=0;dressing.clear_placements();guardian_down=false;claimed=frontier.profile.realm_rewards.has(d.id);seals_found.clear()
 gateway_return=Data.gate_pos(d)+Vector3(1.5,.2,-2.8)
 gateway_return.y=Map.height(gateway_return.x,gateway_return.z)+.15
 player.release(false);player.grapple_on=false;player.velocity=Vector3.ZERO;player.realm_flow=Vector2.ZERO
 player.vortex_time=0;player.power_fx.end_vortex()
 _build_realm()
 player.position=ORIGIN+Land.point(d.id,Vector3(0,.15,3.5));return_previous=player.position.z
 # Same environment family, distinct color/lighting. Return recovers original region.
 var sky=frontier.sky_material
 if is_instance_valid(sky):
  sky.set_shader_parameter("zenith",d.sky);sky.set_shader_parameter("horizon",d.fog);sky.set_shader_parameter("sun_color",d.color);sky.set_shader_parameter("sun_dir",Vector3(.38,.28,.52))
 var env=world.world_environment.environment;env.ambient_light_color=d.fog.lightened(.2);env.ambient_light_energy=.75;env.fog_light_color=d.fog;env.fog_density=.009;world.sun.light_color=d.color;world.sun.light_energy=.72
 if Data.second(d.id):
  world.sun.light_color=Color(.72,.85,1.) if d.id=="stormworks" else Color(.81,.92,.60) if d.id=="silva" else Color(1.,.68,.36)
  world.sun.light_energy=.80 if d.id=="stormworks" else .95 if d.id=="silva" else .87
  env.ambient_light_color=d.fog.lightened(.23);env.ambient_light_energy=.55;env.fog_density=.011
  world.sun.rotation_degrees=Vector3(-28,112,0) if d.id=="stormworks" else Vector3(-42,135,0) if d.id=="silva" else Vector3(-18,-62,0)
 elif Data.extended(d.id):
  world.sun.light_color=Color(.76,.89,1.) if d.id=="tide" else Color(1.,.92,.77) if d.id=="mirage" else Color(.86,.91,1.)
  world.sun.light_energy=1.21 if d.id=="mirage" else 1.14
  env.ambient_light_color=Color(.53,.70,.78) if d.id=="tide" else Color(.80,.64,.44) if d.id=="mirage" else Color(.61,.70,.91)
  env.ambient_light_energy=.72
  env.fog_density=.005 if d.id=="tide" else .006 if d.id=="mirage" else .007
  world.sun.rotation_degrees=Vector3(-34,125,0) if d.id=="tide" else Vector3(-47,65,0) if d.id=="mirage" else Vector3(-24,-50,0)
 transmission.emit(d.era,d.lore)
func _hazard_material(c:Color,k:float)->ShaderMaterial:
 var m=ShaderMaterial.new();m.shader=preload("res://assets/shaders/chronology_hazard.gdshader");m.set_shader_parameter("tone",c);m.set_shader_parameter("kind",k);return m
func _factory_panel(at:Vector3,yaw:float,slug:String="factory_window")->void:
 dressing.place(realm_root,realm.id,slug,at,3.0,yaw,true,false)
func _factory_wing(side:int,z:float,metal:Material)->void:
 # Actual facade tiles, windows and cornices compose one 9x12m enclosed building.
 # Foundation covers the terrain grade; no giant invisible volume.
 var x=side*23.0
 var level=Land.height(realm.id,x,z)
 var low=level
 for dx in [-4.5,4.5]:
  for dz in [-6.0,6.0]:low=minf(low,Land.height(realm.id,x+dx,z+dz))
 _box(realm_root,Vector3(x,(level+low-.45)*.5,z),Vector3(9.15,level-low+.45,12.15),metal,true)
 var y=level
 for sx in [-1,1]:
  for j in range(4):
   var zz=z-4.5+j*3.0
   for row in range(2):
    var slug="factory_window" if (j+row)%3!=0 else "factory_tall"
    _factory_panel(Vector3(x+sx*4.5,y+row*3.0,zz),PI*.5*float(sx),slug)
   dressing.place(realm_root,realm.id,"factory_cornice",Vector3(x+sx*4.5,y+6.0,zz),.16,PI*.5*float(sx),false,false)
 for sz in [-1,1]:
  for j in range(3):
   var xx=x-3.0+j*3.0
   for row in range(2):
    _factory_panel(Vector3(xx,y+row*3.0,z+sz*6.0),0.0 if sz<0 else PI,"factory_blank" if j==1 and row==0 else "factory_window")
 _box(realm_root,Vector3(x,y+6.17,z),Vector3(9.5,.32,12.5),metal,true)
 # Real power boxes in foreground at reachable height; stop decorative clutter in the central corridor.
 dressing.place(realm_root,realm.id,"power_console",Vector3(x-side*5.1,y+.66,z-3.0),.9,PI*.5*side,true,false)
func _engine_hall(metal:Material,glow:Material)->void:
 # Major rear focal point: brick engine facade, actual open center passage,
 # visible upper structure connected to side pillars.
 for side in [-1,1]:
  for j in range(4):
   var x=side*(4.5+j*3.0)
   for row in range(3):
    _factory_panel(Vector3(x,float(row)*3.0,54.8),0,"factory_tall" if row==1 else "factory_window" if row==2 else "factory_blank")
   dressing.place(realm_root,realm.id,"factory_cornice",Vector3(x,9,54.8),.16,0,false,false)
  dressing.pipe_riser(realm_root,realm.id,Vector3(side*4.8,0,53),0 if side>0 else PI)
 for x in [-1.5,1.5]:
  _factory_panel(Vector3(x,6.0,54.8),0,"factory_tall")
 _box(realm_root,Vector3(0,6.0,54.5),Vector3(6,.4,1.6),metal,true)
 _box(realm_root,Vector3(0,9.2,55),Vector3(32.0,.32,2.4),metal,true)
 _label(realm_root,Vector3(0,6.45,53.8),"E S C A P E M E N T  /  C H A M B E R",realm.color,29)
 for side in [-1,1]:
  _box(realm_root,Vector3(side*3.1,3.1,54.4),Vector3(.16,5.0,.2),glow)
func _precise_model(parent:Node3D,slug:String,p:Vector3,sz:Vector3,yaw:float=0.0)->Node3D:
 var b=StaticBody3D.new();b.position=Land.point(realm.id,p)+Vector3.UP*sz.y*.5;b.rotation.y=yaw;parent.add_child(b)
 var art=world.visual(slug,sz);b.add_child(art)
 var faces=PackedVector3Array();world._mesh_faces(art,Transform3D.IDENTITY,faces)
 if not faces.is_empty():
  var col=CollisionShape3D.new();var sh=ConcavePolygonShape3D.new();sh.set_faces(faces);sh.backface_collision=true;col.shape=sh;b.add_child(col)
 return b
func _build_realm()->void:
 realm_root=Node3D.new();realm_root.name="ActualRealm_"+realm.id;realm_root.position=ORIGIN;add_child(realm_root)
 var c:Color=realm.color
 if Data.extended(realm.id):
  _build_extended();return
 var base=_mat([Color(.17,.25,.30),Color(.14,.27,.19),Color(.30,.16,.095)][Data.REALMS.find(realm)],.82,.14)
 # Existing texture assets (native licensed art) retain original textures.
 var tex= ["gravel_ground_01","forest_leaves_02","cracked_red_ground"][Data.REALMS.find(realm)]
 base.albedo_texture=load("res://assets/textures/frontiers/"+tex+"_Diffuse.jpg");base.uv1_triplanar=true;base.uv1_scale=Vector3(.32,.32,.32)
 var metal=_mat(c.darkened(.68),.36,.65);var glow=_mat(c,.26,.3,1.4)
 terrain_record=Land.build(realm.id,realm_root)
 for s in [-1,1]:
  _box(realm_root,Vector3(s*29,1,28),Vector3(.8,2,62),metal,true)
 _box(realm_root,Vector3(0,1,59),Vector3(58,2,.8),metal,true)
 _box(realm_root,Vector3(0,1,-3),Vector3(58,2,.8),metal,true)
 var f=_fold(realm_root,Vector3.ZERO,c);_animate_fold(f,1.0)
 _label(realm_root,Vector3(0,5.8,0),"RETURN SEAM",c)
 _label(realm_root,Vector3(0,5,54),realm.name,c)
 _vista(realm_root,base,metal,glow)
 preload("res://scripts/chronology_culture_art.gd").new().build(self)
 if realm.id=="clockwork":
  for s in [-1,1]:
   for j in range(4):
    var z=10.0+j*13.0
    if j%2==0:_factory_wing(s,z,metal)
    else:dressing.place(realm_root,realm.id,"weathered_boulder",Vector3(s*25,0,z),3.6,.5+j,true)
    dressing.pipe_riser(realm_root,realm.id,Vector3(s*17.8,0,z+2.5),0.0 if s>0 else PI)
    _column(realm_root,Land.point(realm.id,Vector3(s*9,0,z+4)),.8,5.6+j*.6,metal,8)
  _engine_hall(metal,glow)
  for z in [13.0,28.0,43.0]:
   var m=_hazard_material(c,0.0);var h=_box(realm_root,Vector3(0,.045,z),Vector3(45,.06,1.75),m).get_child(0) as MeshInstance3D;hazard_meshes.append(h)
 elif realm.id=="verdant":
  for s in [-1,1]:
   for j in range(5):
    var z=7.0+j*10.0;var x=s*(20.0+2.4*sin(j*2.0))
    var at=Land.point(realm.id,Vector3(x,0,z));frontier.assets.hero_model(realm_root,"poly-real-tree",at,13.5+j%3,0.7*j,true)
    _model(realm_root,"quartz-crystal-cluster",Vector3(s*25,0,z+4),Vector3(2.5,3.3,2.5),j*.4)
    if j%2==0:dressing.place(realm_root,realm.id,"ancient_roots",Vector3(s*23,-.24,z-2.8),1.05,j*.65,true)
    else:dressing.place(realm_root,realm.id,"weathered_boulder",Vector3(s*25,0,z-3.0),2.8,j*.7,true)
  dressing.fern_meadow(realm_root,realm.id)
  for side in [-1,1]:
   var x=side*10.5
   frontier.assets.hero_model(realm_root,"poly-real-tree",Land.point(realm.id,Vector3(x,0,53.0)),17.8,side*.6,true)
   dressing.place(realm_root,realm.id,"ancient_roots",Vector3(x,-.25,50.2),1.55,side*.9,true)
   _model(realm_root,"quartz-crystal-cluster",Vector3(side*6.3,0,53),Vector3(2.4,5.2,2.4),.4)
  _precise_model(realm_root,"stone-archway",Vector3(0,0,55.0),Vector3(8.5,10.5,2.5),0)
  var m=_mat(Color(.39,.95,.44),.45,.1,1.0);m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;m.cull_mode=BaseMaterial3D.CULL_DISABLED
  ring_center=Vector2(0,25)
  hazard_meshes.append(_mesh(realm_root,Land.hazard_ring(realm.id,ring_center,4.6,5.2),Vector3.ZERO,m))
 else:
  for s in [-1,1]:
   for j in range(4):
    var z=8+j*14
    if j%2==0:dressing.place(realm_root,realm.id,"fort_tower",Vector3(s*24,0,z),7.5,s*.4,true)
    else:dressing.place(realm_root,realm.id,"fort_wall",Vector3(s*24,0,z),5.5,0.0,true)
    dressing.place(realm_root,realm.id,"weathered_boulder",Vector3(s*19,0,z+3),3.0+float(j)*.4,j*.45,true)
    _model(realm_root,"ancient-egyptian-obelisk",Vector3(s*9,0,z+6),Vector3(2.4,11.0,2.4),j*.3)
  dressing.place(realm_root,realm.id,"fort_gate",Vector3(0,0,54),5.5,PI*.5,true)
  for side in [-1,1]:
   dressing.place(realm_root,realm.id,"fort_wall",Vector3(side*7.2,0,54),5.5,PI*.5,true)
   dressing.place(realm_root,realm.id,"fort_tower",Vector3(side*14.1,0,54),7.2,0,true)
  dressing.place(realm_root,realm.id,"fort_walkway",Vector3(20,0,49),4.7,0.0,true)
  for x in [-6.0,6.0]:
   var m=_hazard_material(c,1.0);var h=_box(realm_root,Vector3(x,.06,31),Vector3(2.8,.06,36),m).get_child(0) as MeshInstance3D;hazard_meshes.append(h)
 # A grounded cultural work alcove near the arrival, outside the ritual
 # route. Unique context, no additional reward/quest state.
 var q0=Vector2(12.,5.)
 var low=INF;var high=-INF
 for dx in [-1.6,1.6]:
  for dz in [-.9,.9]:
   var yy=Land.height(realm.id,q0.x+dx,q0.y+dz);low=minf(low,yy);high=maxf(high,yy)
 var y0=high+.10;var h0=maxf(.24,y0-low+.12)
 _box(realm_root,Vector3(q0.x,y0-h0*.5,q0.y),Vector3(3.2,h0,1.8),base,true)
 var at0=Vector3(q0.x,y0,q0.y)
 if realm.id=="clockwork":world.field_art.workbench(realm_root,at0,PI)
 else:world.field_art.desk(realm_root,at0,"archive",PI)
 _label(realm_root,at0+Vector3.UP*1.75,"TIMEKEEPER'S BENCH" if realm.id=="clockwork" else "GARDENER'S MEMORY DESK" if realm.id=="verdant" else "OATH CARVER'S RECORD",c,23)
 for j in range(realm.sites.size()):
  var q:Vector2=realm.sites[j];var pos=Land.point(realm.id,Vector3(q.x,0,q.y))
  var body=_column(realm_root,pos,.70,1.3,metal,6)
  var gem=PrismMesh.new();gem.size=Vector3(.8,1.25,.8);var art=_mesh(realm_root,gem,pos+Vector3.UP*1.9,glow)
  var label=_label(realm_root,pos+Vector3.UP*2.8,realm.symbols[j],c)
  seals.append({"point":ORIGIN+pos+Vector3.UP*1.85,"body":body,"gem":art,"label":label})
 var trophy=PrismMesh.new();trophy.size=Vector3(1.8,2.8,1.1);_mesh(realm_root,trophy,Vector3(0,2.5,50),glow)
 _label(realm_root,Vector3(0,4.4,50),"RECLAMATION / SEALS + GUARDIAN",c)
 witness=_spawn("civilian","civilian",realm.witness,realm.witness_name,Vector3(-5,0,8),1.65,75.0,2.0,1.0,0.0,.70)
 guardian=_spawn("hostile",realm.role,realm.slug,realm.guardian,Vector3(0,0,38),realm.size,realm.hp,realm.speed,realm.reach,realm.damage,realm.windup)
func _build_extended()->void:
 var ext=Data.extent(realm.id)
 var border_skin="seaworn_sandstone_brick" if realm.id=="tide" else "large_sandstone_blocks" if realm.id=="mirage" else "marble_cliff_01"
 if Data.second(realm.id):
  border_skin="seaworn_sandstone_brick" if realm.id=="stormworks" else "cobblestone_floor_04" if realm.id=="silva" else "large_sandstone_blocks"
 var border_tint=Color.WHITE if not Data.second(realm.id) else Color(.44,.54,.59) if realm.id=="stormworks" else Color(.40,.48,.29) if realm.id=="silva" else Color(.61,.34,.20)
 var metal=_mat(border_tint,.86,.0)
 var tex="res://assets/textures/p12b/"+border_skin+"/"
 metal.albedo_texture=load(tex+"Diffuse.jpg");metal.normal_enabled=true;metal.normal_texture=load(tex+"nor_gl.jpg");metal.roughness_texture=load(tex+"Rough.jpg");metal.uv1_triplanar=true;metal.uv1_scale=Vector3(.38,.38,.38)
 terrain_record=Land.build(realm.id,realm_root,second_mesh_cache.get(realm.id,{}))
 # Bound the authored environment with physical low perimeter walls segmented
 # along the grade, not invisible clipping through a canyon.
 for side in [-1,1]:
  for j in range(ceili((ext.y+3.)/5.0)):
   var z=minf(ext.y-2.,-1.+j*5.)
   var y=Land.height(realm.id,side*ext.x,z)
   _box(realm_root,Vector3(side*(ext.x-.3),y+1.3,z),Vector3(.65,2.6,5.5),metal,true)
 for j in range(ceili(ext.x*2/5.0)):
  var x=-ext.x+2.5+j*5.
  for z in [-3.,ext.y]:
   var y=Land.height(realm.id,x,z)
   _box(realm_root,Vector3(x,y+1.3,z),Vector3(5.3,2.6,.7),metal,true)
 var f=_fold(realm_root,Vector3.ZERO,realm.color);_animate_fold(f,1.0)
 _label(realm_root,Vector3(0,5.8,0),"RETURN SEAM",realm.color)
 if Data.second(realm.id):second_act.build();return
 extension.build()
 preload("res://scripts/chronology_culture_art.gd").new().build(self)
 population.spawn()

func _vista(root:Node3D,base:Material,metal:Material,glow:Material)->void:
 var ri=Data.REALMS.find(realm)
 # Layered outer skyline, different profile for each historical culture.
 var surface=SurfaceTool.new();surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 for side in [-1,1]:
  for layer in range(2):
   var x0=side*(35.0+float(layer)*19.0)
   for j in range(20):
    var z=-10.0+j*4.0
    var h0:float
    var h1:float
    if ri==0:
     h0=5.0+float((j*7+layer*3)%7)*2.5+float(layer)*8
     h1=5.0+float(((j+1)*7+layer*3)%9)*2.5+float(layer)*8
    elif ri==1:
     h0=11.0+8.0*absf(sin(j*.68+layer))+float(layer)*8
     h1=11.0+8.0*absf(sin((j+1)*.68+layer))+float(layer)*8
    else:
     h0=13.0+15.0*pow(absf(sin(j*.87+layer)),3.0)+float(layer)*12
     h1=13.0+15.0*pow(absf(sin((j+1)*.87+layer)),3.0)+float(layer)*12
    var a=Vector3(x0,-.2,z);var b=Vector3(x0,-.2,z+4.0)
    var c=Vector3(x0+side*3.5,h0,z+1.0);var d=Vector3(x0+side*3.5,h1,z+4.0)
    for v in [a,c,b,b,c,d] if side<0 else [a,b,c,b,d,c]:surface.add_vertex(v)
 surface.generate_normals()
 var ridge=surface.commit();var mat=_mat(realm.fog.darkened(.35),.9,.13);mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 _mesh(root,ridge,Vector3.ZERO,mat)
 # Culture-specific silhouette high above the walkable floor, never hiding obstacles.
 if ri==0:
  for s in [-1,1]:
   var hub=Node3D.new();hub.position=Vector3(s*24,10.5,52);root.add_child(hub)
   var ring=TorusMesh.new();ring.inner_radius=4.7;ring.outer_radius=5.4;ring.rings=40;ring.ring_segments=7
   var wheel=_mesh(hub,ring,Vector3.ZERO,metal);wheel.rotation.x=PI*.5
   for j in range(12):
    var a=float(j)*TAU/12.0
    var tooth=_box(hub,Vector3(cos(a)*5.6,sin(a)*5.6,0),Vector3(.65,1.05,.40),metal);tooth.rotation.z=a-PI*.5
    var spoke=_box(hub,Vector3(cos(a)*2.25,sin(a)*2.25,0),Vector3(.12,4.5,.14),glow);spoke.rotation.z=a-PI*.5
 elif ri==1:
  var seed=PrismMesh.new();seed.size=Vector3(.38,1.8,.38)
  var mm=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=seed;mm.instance_count=30
  for j in range(30):
   var x=(-1.0 if j%2==0 else 1.0)*(12.0+float(j%6)*2.8)
   var z=5.0+float(j%10)*5.1
   var y=8.5+3.4*sin(j*.87)
   mm.set_instance_transform(j,Transform3D(Basis.from_euler(Vector3(.15*sin(j),j*.45,.4*cos(j))),Vector3(x,y,z)))
  var gl=MultiMeshInstance3D.new();gl.multimesh=mm;gl.material_override=glow;gl.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;root.add_child(gl)
 else:
  # A fractured "sun" made of high crag-like fragments over the distant cairn.
  var sun_root=Node3D.new();sun_root.position=Vector3(0,21,66);root.add_child(sun_root)
  var rim=TorusMesh.new();rim.inner_radius=7.6;rim.outer_radius=8.2;rim.rings=64;rim.ring_segments=9
  var corona=_mesh(sun_root,rim,Vector3.ZERO,_mat(Color(.94,.24,.055),.42,.23,.7));corona.rotation.x=PI*.5
  var disc=SphereMesh.new();disc.radius=5.7;disc.height=11.4;disc.radial_segments=32;disc.rings=16
  var dark=_mesh(sun_root,disc,Vector3(0,0,1.0),_mat(Color(.09,.028,.017),.62,.14));dark.scale.z=.22
  for j in range(9):
   var a=j*TAU/9.0;var pos=Vector3(cos(a)*9.0,21.0+sin(a)*9.0,64.0)
   var piece=dressing.place(root,realm.id,"weathered_boulder",pos,2.2+float(j%3)*.45,j*.5,false,false)
   if is_instance_valid(piece):piece.rotation.z=a+PI*.5
 # Low lane marks guide without a minimap; no collision or performance-heavy lights.
 for j in range(10):
  var z=6.0+j*5.0
  for s in [-1,1]:
   if ri==0:_box(root,Vector3(s*3.8,.018,z),Vector3(.18,.02,1.8),glow)
   elif ri==1:
    var p=PrismMesh.new();p.size=Vector3(.44,.12,.60);_mesh(root,p,Vector3(s*4.6,.07,z),glow)
   else:
    var p=PrismMesh.new();p.size=Vector3(.9,.10,1.05);_mesh(root,p,Vector3(s*3.8,.07,z),metal)
func _spawn(faction0:String,role0:String,slug0:String,name0:String,p:Vector3,size0:float,hp0:float,speed0:float,reach0:float,damage0:float,windup0:float)->CharacterBody3D:
 var a=Actor.new();a.arena=self;a.faction=faction0;a.role=role0;a.slug=slug0;a.display_name=name0;a.position=ORIGIN+Land.point(realm.id,p)
 a.stature=size0;a.width=size0*.55;a.max_hp=hp0;a.speed=speed0;a.reach=reach0;a.attack_damage=damage0;a.windup_duration=windup0;a.expedition=true;a.patrol_radius=3.0
 if role0 in ["sentinel","mage"]:a.attack_clip="1H_Ranged_Shoot"
 elif role0=="giant":a.attack_clip="2H_Melee_Attack_Chop"
 add_child(a);a.set_meta("realm_actor",true)
 if Data.extended(realm.id):preload("res://scripts/chronology_costume.gd").apply(a,realm.id)
 if Data.second(realm.id):a._tint_art(a.art,realm.color.lightened(.4))
 actors.append(a);a.defeated.connect(_defeated);return a
func _tick_realm(dt:float)->void:
 cooldown=maxf(0,cooldown-dt);hazard_cd=maxf(0,hazard_cd-dt)
 var pos=player.position-ORIGIN
 var danger=false
 if Data.extended(realm.id):
  if Data.second(realm.id):second_act.tick(dt,pos)
  else:extension.tick(dt,pos);population.tick(dt)
  frontier.recovery=maxf(0,frontier.recovery-dt)
  if frontier.recovery<=0:frontier.hp=minf(frontier.max_hp,frontier.hp+3.0*dt*(1.25 if frontier.profile.realm_rewards.has("tide") else 1.0)*(1.2 if player.upgrades.get("field_balm",false) else 1.0))
  var extent=Data.extent(realm.id)
  if frontier.hp<=0 or pos.y< -5.5 or absf(pos.x)>extent.x+4.0 or pos.z>extent.y+5.0 or pos.z< -8.0:
   defeats+=1;_leave(false);return
  if return_previous>0 and pos.z<=0 and absf(pos.x)<1.95 and pos.y<2.7:_leave(true);return
  return_previous=pos.z;return
 if realm.id=="clockwork":
  for j in range(hazard_meshes.size()):
   var h=hazard_meshes[j];var on=fposmod(clock+j*1.1,5.4)<2.1
   h.visible=on or fposmod(clock+j*1.1,5.4)>4.6
   h.material_override.set_shader_parameter("live",1.0 if on else 0.0);h.material_override.set_shader_parameter("arming",1.0 if not on else 0.0)
   if on and absf(pos.z-h.get_parent().position.z)<.95 and absf(pos.x)<22.5:danger=true
 elif realm.id=="verdant":
  var h=hazard_meshes[0]
  if clock>=next_ring_update:
   next_ring_update=clock+.08;ring_center=Vector2(13.0*sin(clock*.42),26.0+8.0*cos(clock*.31))
   h.mesh=Land.hazard_ring(realm.id,ring_center,4.6,5.2)
  danger=Vector2(pos.x,pos.z).distance_to(ring_center)<5.1
 else:
  for j in range(hazard_meshes.size()):
   var h=hazard_meshes[j];var phase=fposmod(clock+j*2.2,6.0);h.visible=phase<2.7
   h.material_override.set_shader_parameter("live",1.0 if phase<1.7 else 0.0);h.material_override.set_shader_parameter("arming",1.0 if phase>=1.7 else 0.0)
   if phase<1.7 and absf(pos.x-h.get_parent().position.x)<1.45 and pos.z>13 and pos.z<49:danger=true
 if danger and pos.y<Land.height(realm.id,pos.x,pos.z)+2.0 and hazard_cd<=0:
  hazard_cd=.9;hazard_hits+=1;frontier.take_damage(10.0 if realm.id=="verdant" else 13.0,"CHRONOLOGY HAZARD")
 frontier.recovery=maxf(0,frontier.recovery-dt)
 if frontier.recovery<=0:frontier.hp=minf(frontier.max_hp,frontier.hp+3.0*dt*(1.25 if frontier.profile.realm_rewards.has("tide") else 1.0)*(1.2 if player.upgrades.get("field_balm",false) else 1.0))
 status_text="%s  •  %d/%d SEALS  •  %s"%[realm.name,seals_found.size(),seals.size(),"RECLAIMED" if claimed else "GUARDIAN DOWN" if guardian_down else "GUARDIAN ACTIVE"]
 frontier.danger_label="MOVE / TEMPORAL HAZARD" if danger else ""
 if frontier.hp<=0 or pos.y< -4.0 or absf(pos.x)>36.0 or pos.z>66.0 or pos.z< -8.0:
  defeats+=1;_leave(false);return
 if return_previous>0 and pos.z<=0 and absf(pos.x)<1.95 and pos.y<2.7:_leave(true);return
 return_previous=pos.z

func _leave(success:bool)->void:
 player.release(false);player.grapple_on=false;player.velocity=Vector3.ZERO;player.realm_flow=Vector2.ZERO
 player.vortex_time=0;player.power_fx.end_vortex()
 for a in actors:
  if is_instance_valid(a):a.queue_free()
 actors.clear();guardian=null;witness=null;per_actor_attack.clear();hit_feedback.clear();population.reset()
 if is_instance_valid(realm_root):realm_root.queue_free()
 seals.clear();hazard_meshes.clear();seals_found.clear();dressing.clear_placements();terrain_record.clear();extension.reset();second_act.reset()
 if Data.second(realm.id):second_mesh_cache.erase(realm.id)
 active=false;exits+=1
 player.position=gateway_return
 frontier.last_safe=gateway_return+Vector3.UP*.6
 frontier.hp=frontier.max_hp if not success else maxf(1,frontier.hp)
 frontier.recovery=0;frontier.danger_label="";frontier._update_lighting(frontier.current_region)
 information.emit("RETURNED TO FRONTIER" if success else "REALM LOST / RETRY AT THE SEAM")
 realm={};status_text=""
func nearest_hostile(from:Vector3)->CharacterBody3D:
 var best:CharacterBody3D
 var dist=INF
 for a in actors:
  if not is_instance_valid(a) or a.dead or a.faction!="hostile":continue
  var dd=_flat(a.position,from)
  if dd<dist:best=a;dist=dd
 return best
func target_for(a:CharacterBody3D)->Node3D:
 if not active or a.faction!="hostile":return null
 if a.get_meta("realm_precinct",false):
  if population.target_allowed(a,player) and _flat(a.position,player.position)<14.0 and (a._clear_line(player) or a.state=="chase"):return player
  return null
 return player if _flat(a.position,player.position)<22 else null
func patrol_target(a:CharacterBody3D)->Vector3:
 if a.get_meta("realm_precinct",false) and not population.inside(a.position):return a.patrol_center
 return a.patrol_center+Vector3(sin(clock*.35)*a.patrol_radius,0,cos(clock*.35)*a.patrol_radius)
func constrain_actor_wish(a:CharacterBody3D,wish:Vector3,dt:float)->Vector3:
 return population.constrain(a,wish,dt)
func adjust_actor_hit(a:CharacterBody3D,amount:float)->float:
 return population.adjust_hit(a,amount) if a.get_meta("realm_precinct",false) else amount
func fall_height(_a:CharacterBody3D)->float:return -4.0
func actor_fell(a:CharacterBody3D)->void:
 if is_instance_valid(a):a.position=a.patrol_center+Vector3.UP*.2;a.velocity=Vector3.ZERO;a.knock=Vector3.ZERO
func perform_attack(a:CharacterBody3D,target0:Node3D)->void:
 if not active or target0!=player or a.faction!="hostile" or a.dead:return
 if a.global_position.distance_to(player.global_position)>a.reach+.65 or not a._clear_line(player):return
 if a.get_meta("realm_precinct",false):
  if not population.target_allowed(a,player) or clock<float(per_actor_attack.get(a.get_instance_id(),-1.)):return
  per_actor_attack[a.get_instance_id()]=clock+.45;local_attacks+=1
 else:
  if cooldown>0:return
  cooldown=.45
 frontier.take_damage(a.attack_damage,a.display_name)
 if a.role=="sentinel":player.power_fx.beam(a.global_position+Vector3.UP*a.stature*.65,player.global_position+Vector3.UP,realm.color,.07)
 else:player.power_fx.burst(a.position+Vector3.UP*.5,realm.color,3.0 if a.get_meta("realm_precinct",false) else 4.0,24)
 player.velocity+=(player.position-a.position).normalized()*2.0
func player_damage(a:Node,amount:float,force:Vector3)->bool:
 if not active or not is_instance_valid(a) or a.arena!=self or a.faction!="hostile" or a.dead:return false
 if a.receive_hit(amount*34.0*(1.15 if frontier.profile.realm_rewards.has("clockwork") else 1.0)*(1.10 if frontier.profile.concord=="free" else 1.0)*(1.10 if frontier.profile.realm_rewards.has("embervault") else 1.0),force,true):
  real_hits+=1
  if a.get_meta("realm_precinct",false):
   population.local_hits+=1
   var id=a.get_instance_id()
   if clock>=float(hit_feedback.get(id,-1.)):
    hit_feedback[id]=clock+.23
    var kind=String(a.get_meta("realm_enemy_id",""))
    var tint=Color(.35,.92,1.) if realm.id=="tide" else Color(1.,.66,.22) if realm.id=="mirage" else Color(.73,.76,1.)
    player.power_fx.burst(a.position+Vector3.UP*a.stature*.58,tint,1.15 if a.guard>0 else 1.9,8 if a.guard>0 else 13)
  return true
 return false
func wave_damage(center:Vector3,radius:float,amount:float)->int:
 if not active:return 0
 var count=0
 for a in actors:
  if not is_instance_valid(a) or a.dead or a.faction!="hostile":continue
  var off=a.global_position+Vector3.UP*a.stature*.45-center
  if off.length()>radius:continue
  var ray=PhysicsRayQueryParameters3D.create(center,a.global_position+Vector3.UP*a.stature*.45,1,[player.get_rid(),a.get_rid()])
  if not world.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():continue
  count+=int(player_damage(a,amount*(1.0-off.length()/radius*.45),off.normalized()*9.0))
 return count
func vortex_pull(center:Vector3,radius:float,dt:float)->void:
 if not active:return
 for a in actors:
  if not is_instance_valid(a) or a.dead or a.grabbed or a.faction!="hostile":continue
  var off=center-a.position
  if off.length()>radius or off.length()<.4:continue
  if a.get_meta("realm_precinct",false):
   var ray=PhysicsRayQueryParameters3D.create(center,a.position+Vector3.UP*a.stature*.45,1,[player.get_rid(),a.get_rid()])
   if not world.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():continue
  a.knock=(a.knock+off.normalized()*dt*(7.0 if a.role=="giant" else 20.0)).limit_length(10)
func _defeated(a:CharacterBody3D)->void:
 if Data.second(realm.id):second_act.on_defeat(a);return
 if a==guardian:
  guardian_down=true;information.emit("GUARDIAN DEFEATED / RECLAIM THE HISTORIC HEART")
 elif a.has_meta("realm_enemy_id"):population.on_defeat(a)
