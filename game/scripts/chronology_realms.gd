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
# Dynamic physical district origin. Shared world coordinates, not the former
# off-map 2km teleport arena.
var ORIGIN:=Vector3.ZERO
const Reach=preload("res://scripts/chronology_reach.gd")
var reach=Reach.new()
var fortress_kit:RefCounted
var facade_order:Array[String]=[]
var crossed_threshold:=false
var entered_once:=false
var gate_checks:=0
var physical_crossings:=0
var entry_build_us:Dictionary={}
var fortress_build_us:Dictionary={}
var entry_max_slice_us:Dictionary={}
var building_realm:=false
# A realm build owns the mutable state until it unwinds. A cancellation must
# never destroy a node or clear the realm dictionary while a builder can resume.
var build_cancel_requested:=false
var build_cancel_success:=true
var build_cancel_count:=0
var lighting_tween:Tween
var entry_slice_peak:=0
var entry_slice_start:=0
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

func setup(f:Node)->void:
 frontier=f;world=f.world;player=f.player;extension.setup(self);population.setup(self);second_act.setup(self)
 fortress_kit=load("res://scripts/chronology_fortresses.gd").new()
 add_child(reach)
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
 var begin=Time.get_ticks_usec()
 var r=Node3D.new();r.name="Fortress_"+d.id;r.position=Data.gate_pos(d);add_child(r)
 var facade:Dictionary=fortress_kit.build(r,d,frontier,false)
 var mat:Material=facade.get("wall_material",facade.get("stone_material",_mat(d.color.darkened(.6),.9,.0)))
 var ext=Data.extent(d.id)
 # Native gate threshold remains under the closed door even before the
 # interior is loaded. Without it the capsule fell into the unbuilt plot.
 var sill=_box(r,Vector3(0,-.15,-1.0),Vector3(8.5,.38,6.0),mat,true)
 sill.name="FortressThreshold"
 reach.build_forecourt_apron(r,d)
 # Tall enclosing walls join the entrance wings. No hidden collider in the
 # approach and no way to access a locked interior by walking around.
 for side in [-1.,1.]:
  var y=4.3
  _box(r,Vector3(side*ext.x,y,(ext.y-2.)*.5),Vector3(1.,8.6,ext.y+4.),mat,true)
 _box(r,Vector3(0,4.3,ext.y+.2),Vector3(ext.x*2.+1.,8.6,1.),mat,true)
 var title=_label(r,Vector3(0,7.4,-1.),d.name,d.color,34)
 title.visibility_range_begin=14.;title.visibility_range_end=70.;title.pixel_size=.0065
 gates[d.id]={"root":r,"facade":facade,"title":title,"approved":false,"opening":0.0,"requested":false}
 facade_order.append(d.id)
 fortress_build_us[d.id]=Time.get_ticks_usec()-begin
func _ensure_reach()->void:
 if not reach.started:reach.setup(frontier)
 if not reach.ready_ground:
  reach.advance();return
 # Build exactly one facade per tick; nearer structures first so distant
 # silhouettes don't monopolize the frame during a walk toward the district.
 if gates.size()>=Data.ALL_REALMS.size():return
 var nearest={}
 var distance=INF
 for d in Data.ALL_REALMS:
  if gates.has(d.id):continue
  var dist=_flat(player.position,Data.gate_pos(d))
  if dist<distance:distance=dist;nearest=d
 if not nearest.is_empty():_create_gate(nearest)
func _requirements(d:Dictionary)->Array[String]:
 return Data.missing_requirements(d,frontier.profile.anomalies,frontier.profile.realm_rewards,frontier.profile.southline_rewards,frontier.profile.concord)
func _gate_motion(g:Dictionary,dt:float)->void:
 var target_fraction=1.0 if bool(g.requested) and bool(g.approved) else 0.0
 g.opening=move_toward(float(g.opening),target_fraction,dt*.72)
 fortress_kit.set_open_fraction(g.facade,g.opening)
func _fortress_label(d:Dictionary,g:Dictionary)->void:
 # No large floating tutorial text over the door; the native HUD provides
 # one contextual objective and the actual touch OPEN action.
 g.title.text=d.name
 g.title.modulate=d.color if _available(d) else Color(.72,.71,.65)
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
 reach.tick_residents(dt)
 dressing.advance(dt,String(realm.get("id","")) if active else "")
 dressing.poll()
 if active:
  if building_realm:
   # While doors are closed, moving away cancels the prepared entry.
   if not build_cancel_requested and gates.has(realm.id) and gates[realm.id].requested and _flat(player.position,ORIGIN)>18.0:_leave(true)
   return
  if gates.has(realm.id):
   var g=gates[realm.id];_gate_motion(g,dt);_fortress_label(realm,g)
  _tick_realm(dt);return
 if not frontier.active:return
 if player.position.z>480.0 or reach.started:
  _ensure_reach()
 for d in Data.ALL_REALMS:
  var at=Data.gate_pos(d);var dist=_flat(player.position,at)
  # Warm only the district being approached; no nine full ecosystems at once.
  if dist<82 and _available(d):
   dressing.request(d.id)
   if Data.second(d.id):_request_second_terrain(d.id)
  if not gates.has(d.id):continue
  var g=gates[d.id]
  fortress_kit.set_near(g.facade,dist<95.)
  if not g.requested:
   if g.opening>0.0:_gate_motion(g,dt)
   _fortress_label(d,g);continue
  if dist>18.0 or not _available(d):
   g.requested=false;g.approved=false;_gate_motion(g,dt);continue
  if dressing.ready(d.id) and _second_ready(d.id):
   _enter(d);return
  _fortress_label(d,g)
func _visible(point:Vector3,body:Node3D=null)->bool:
 var vec=point-player.camera.global_position
 if vec.length()>(5.125 if player.upgrades.get("rite_link",false) else 4.1) or vec.length()<.01 or (-player.camera.global_basis.z).dot(vec.normalized())<.50:return false
 var exclude:Array[RID]=[player.get_rid()]
 if is_instance_valid(body) and body is CollisionObject3D:exclude.append(body.get_rid())
 return world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(player.camera.global_position,point,1,exclude)).is_empty()
func _gate_visible(point:Vector3,exclude_extra:Array)->bool:
 var vec=point-player.camera.global_position
 var limit=5.8 if player.upgrades.get("rite_link",false) else 5.0
 if vec.length()>limit or vec.length()<.01 or (-player.camera.global_basis.z).dot(vec.normalized())<.48:return false
 var exclude:Array[RID]=[player.get_rid()]
 for body in exclude_extra:
  if is_instance_valid(body) and body is CollisionObject3D:exclude.append(body.get_rid())
 return world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(player.camera.global_position,point,1,exclude)).is_empty()
func interaction()->String:
 target={}
 if building_realm:return ""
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
  if _flat(player.position,g.root.position)>9.0:continue
  # No remote toggle or task bypass. Aim at a guard or the actual doorway.
  var points:Array=g.facade.get("guard_points",[]).duplicate()
  points.append(g.facade.get("gate_point",Vector3(0,1.6,-.4)))
  for q in points:
   var point:Vector3=g.root.position+q
   var exclude:Array=g.facade.get("door_bodies",[]).duplicate()
   exclude.append_array(g.facade.get("guards",[]))
   if not _gate_visible(point,exclude):continue
   var off=point-player.camera.global_position
   var score=(-player.camera.global_basis.z).dot(off.normalized())-off.length()*.03
   if score<=best:continue
   best=score
   target={"kind":"fortress","id":d.id}
   action="CHECK REQUIREMENTS" if not _available(d) else "OPEN" if g.approved else "REQUEST ENTRY"
 if action.is_empty():
  var resident_action=reach.interaction()
  if not resident_action.is_empty():target={"kind":"road_resident"};return resident_action
 return action
func interact()->bool:
 if interaction().is_empty():return false
 match target.kind:
  "fortress":
   var d=Data.get_realm(target.id);var g=gates[d.id]
   if not _available(d):
    g.approved=false;g.requested=false
    transmission.emit(d.witness_name,"Entry is sealed. Complete: "+", ".join(_requirements(d))+".")
    information.emit("FORTRESS LOCKED / COMPLETE REQUIRED TASKS")
    return true
   if not g.approved:
    g.approved=true;gate_checks+=1
    transmission.emit(d.witness_name,"Your records are verified. You may open the gate and walk into "+d.name+".")
    information.emit("FORTRESS CLEARED / OPEN")
    return true
   g.requested=true
   dressing.request(d.id)
   if Data.second(d.id):_request_second_terrain(d.id)
   information.emit("OPENING FORTRESS")
  "road_resident":
   var record=reach.speak()
   if not record.is_empty():
    transmission.emit(record.name,record.line)
    if not String(record.get("notice","")).is_empty():information.emit(record.notice)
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
 if active or building_realm:return
 build_cancel_requested=false
 build_cancel_success=true
 realm=d;active=true;ORIGIN=Data.gate_pos(d);crossed_threshold=false;entered_once=false;clock=0;cooldown=0;hazard_cd=0;next_ring_update=0;dressing.clear_placements();guardian_down=false;claimed=frontier.profile.realm_rewards.has(d.id);seals_found.clear()
 gateway_return=ORIGIN+Vector3(0,.25,-7.0)
 gateway_return.y=Reach.ground_height(gateway_return.x,gateway_return.z)+.15
 player.release(false);player.grapple_on=false;player.velocity=Vector3.ZERO;player.realm_flow=Vector2.ZERO
 player.vortex_time=0;player.power_fx.end_vortex()
 building_realm=true
 var begin=Time.get_ticks_usec()
 entry_slice_start=begin;entry_slice_peak=0
 if gates.has(d.id):gates[d.id].title.text=d.name
 await _build_realm()
 if build_cancelled():
  building_realm=false
  if build_cancel_requested and is_inside_tree():
   build_cancel_count+=1
   _leave(build_cancel_success)
  return
 entry_slice_peak=maxi(entry_slice_peak,Time.get_ticks_usec()-entry_slice_start)
 entry_build_us[d.id]=Time.get_ticks_usec()-begin
 entry_max_slice_us[d.id]=entry_slice_peak
 building_realm=false
 print("ACCORD_ENTRY ",d.id," build_us=",entry_build_us[d.id]," max_slice_us=",entry_slice_peak)
 return_previous=player.position.z-ORIGIN.z
 transmission.emit(d.era,d.lore)
func _apply_realm_lighting(d:Dictionary)->void:
 # All districts share the same sky and directional sunlight. Apply a
 # subdued local colour grade only after crossing, smoothly, instead of
 # teleport-like orange/white sky changes while standing on the common road.
 if lighting_tween and lighting_tween.is_valid():lighting_tween.kill()
 var env=world.world_environment.environment
 var hues={
  "clockwork":Color(.79,.87,.94),"verdant":Color(.94,.96,.80),"cairn":Color(1.,.85,.68),
  "tide":Color(.81,.91,.95),"mirage":Color(1.,.91,.76),"astral":Color(.83,.89,1.),
  "stormworks":Color(.78,.86,.94),"silva":Color(.88,.94,.77),"embervault":Color(1.,.84,.66)}
 lighting_tween=create_tween();lighting_tween.set_parallel(true)
 lighting_tween.tween_property(world.sun,"light_color",hues[d.id],.9)
 lighting_tween.tween_property(world.sun,"light_energy",.86 if d.id=="mirage" else .90,.9)
 lighting_tween.tween_property(env,"ambient_light_color",env.ambient_light_color.lerp(d.fog.lightened(.2),.25),.9)
 lighting_tween.tween_property(env,"ambient_light_energy",.50,.9)
 lighting_tween.tween_property(env,"fog_light_color",env.fog_light_color.lerp(d.fog,.24),.9)
 lighting_tween.tween_property(env,"fog_density",.0045 if d.id=="tide" else .0036,.9)
func build_cancelled()->bool:
 if build_cancel_requested or not is_inside_tree() or not is_instance_valid(realm_root):return true
 var cursor:Node=self
 while is_instance_valid(cursor):
  if cursor.is_queued_for_deletion():return true
  cursor=cursor.get_parent()
 return realm_root.is_queued_for_deletion()
func _yield_build()->bool:
 if build_cancelled():return false
 entry_slice_peak=maxi(entry_slice_peak,Time.get_ticks_usec()-entry_slice_start)
 await get_tree().process_frame
 entry_slice_start=Time.get_ticks_usec()
 return not build_cancelled()
func cancel_build_and_wait()->void:
 if not building_realm:return
 _leave(true)
 while building_realm and is_inside_tree():
  await get_tree().process_frame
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
  await _build_extended();return
 var base=_mat([Color(.17,.25,.30),Color(.14,.27,.19),Color(.30,.16,.095)][Data.REALMS.find(realm)],.82,.14)
 # Existing texture assets (native licensed art) retain original textures.
 var tex= ["gravel_ground_01","forest_leaves_02","cracked_red_ground"][Data.REALMS.find(realm)]
 base.albedo_texture=load("res://assets/textures/frontiers/"+tex+"_Diffuse.jpg");base.uv1_triplanar=true;base.uv1_scale=Vector3(.32,.32,.32)
 var metal=_mat(c.darkened(.68),.36,.65);var glow=_mat(c,.26,.3,1.4)
 terrain_record=Land.build(realm.id,realm_root)
 if not await _yield_build():return
 for s in [-1,1]:
  _box(realm_root,Vector3(s*29,1,28),Vector3(.8,2,62),metal,true)
 _box(realm_root,Vector3(0,1,59),Vector3(58,2,.8),metal,true)
 _label(realm_root,Vector3(0,5,54),realm.name,c)
 _vista(realm_root,base,metal,glow)
 if not await _yield_build():return
 await preload("res://scripts/chronology_culture_art.gd").new().build(self,true)
 if build_cancelled():return
 if not await _yield_build():return
 if realm.id=="clockwork":
  for s in [-1,1]:
   for j in range(4):
    var z=10.0+j*13.0
    if j%2==0:_factory_wing(s,z,metal)
    else:dressing.place(realm_root,realm.id,"weathered_boulder",Vector3(s*25,0,z),3.6,.5+j,true)
    dressing.pipe_riser(realm_root,realm.id,Vector3(s*17.8,0,z+2.5),0.0 if s>0 else PI)
    _column(realm_root,Land.point(realm.id,Vector3(s*9,0,z+4)),.8,5.6+j*.6,metal,8)
    if not await _yield_build():return
  _engine_hall(metal,glow)
  if not await _yield_build():return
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
    if not await _yield_build():return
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
    if not await _yield_build():return
  dressing.place(realm_root,realm.id,"fort_gate",Vector3(0,0,54),5.5,PI*.5,true)
  for side in [-1,1]:
   dressing.place(realm_root,realm.id,"fort_wall",Vector3(side*7.2,0,54),5.5,PI*.5,true)
   dressing.place(realm_root,realm.id,"fort_tower",Vector3(side*14.1,0,54),7.2,0,true)
  dressing.place(realm_root,realm.id,"fort_walkway",Vector3(20,0,49),4.7,0.0,true)
  for x in [-6.0,6.0]:
   var m=_hazard_material(c,1.0);var h=_box(realm_root,Vector3(x,.06,31),Vector3(2.8,.06,36),m).get_child(0) as MeshInstance3D;hazard_meshes.append(h)
 # A grounded cultural work alcove near the arrival, outside the ritual
 # route. Unique context, no additional reward/quest state.
 if not await _yield_build():return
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
 if not await _yield_build():return
 witness=_spawn("civilian","civilian",realm.witness,realm.witness_name,Vector3(-5,0,8),1.65,75.0,2.0,1.0,0.0,.70)
 if not await _yield_build():return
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
 if not await _yield_build():return
 # Bound the authored environment with physical low perimeter walls segmented
 # along the grade, not invisible clipping through a canyon.
 for side in [-1,1]:
  for j in range(ceili((ext.y+3.)/5.0)):
   var z=minf(ext.y-2.,-1.+j*5.)
   var y=Land.height(realm.id,side*ext.x,z)
   _box(realm_root,Vector3(side*(ext.x-.3),y+1.3,z),Vector3(.65,2.6,5.5),metal,true)
 for j in range(ceili(ext.x*2/5.0)):
  var x=-ext.x+2.5+j*5.
  for z in [ext.y]:
   var y=Land.height(realm.id,x,z)
   _box(realm_root,Vector3(x,y+1.3,z),Vector3(5.3,2.6,.7),metal,true)
 if not await _yield_build():return
 if Data.second(realm.id):
  await second_act.build(true);return
 await extension.build(true)
 if build_cancelled():return
 await preload("res://scripts/chronology_culture_art.gd").new().build(self,true)
 if build_cancelled():return
 await population.spawn(true)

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
 # A real continuous crossing, not a position write. During opening the
 # player can retreat; nothing is awarded for approaching or pressing OPEN.
 var g:Dictionary=gates.get(realm.id,{})
 if not crossed_threshold:
  if absf(pos.x)<3.5 and pos.z>=.1 and (g.is_empty() or g.opening>.76):
   crossed_threshold=true;entered_once=true;entries+=1;physical_crossings+=1;return_previous=pos.z
   _apply_realm_lighting(realm)
   information.emit("ENTER / "+realm.name)
  elif pos.z< -15.0 or absf(pos.x)>12.0:
   _leave(true);return
  else:
   return_previous=pos.z;return
 if pos.z< -4.2 and absf(pos.x)<4.0:
  crossed_threshold=false;exits+=1;return_previous=pos.z
  if lighting_tween and lighting_tween.is_valid():lighting_tween.kill()
  frontier._update_lighting(frontier.current_region)
  information.emit("RETURN TO THE COMMON ROAD")
  return

 var danger=false
 if Data.extended(realm.id):
  if Data.second(realm.id):second_act.tick(dt,pos)
  else:extension.tick(dt,pos);population.tick(dt)
  frontier.recovery=maxf(0,frontier.recovery-dt)
  if frontier.recovery<=0:frontier.hp=minf(frontier.max_hp,frontier.hp+3.0*dt*(1.25 if frontier.profile.realm_rewards.has("tide") else 1.0)*(1.2 if player.upgrades.get("field_balm",false) else 1.0))
  var extent=Data.extent(realm.id)
  if frontier.hp<=0 or pos.y< -5.5 or absf(pos.x)>extent.x+4.0 or pos.z>extent.y+5.0 or pos.z< -16.0:
   defeats+=1;_leave(false);return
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
 if frontier.hp<=0 or pos.y< -4.0 or absf(pos.x)>36.0 or pos.z>66.0 or pos.z< -16.0:
  defeats+=1;_leave(false);return
 return_previous=pos.z

func _leave(success:bool)->void:
 if not active:return
 if building_realm:
  build_cancel_requested=true
  build_cancel_success=build_cancel_success and success
  if gates.has(realm.id):gates[realm.id].requested=false
  return
 player.release(false);player.grapple_on=false;player.velocity=Vector3.ZERO;player.realm_flow=Vector2.ZERO
 player.vortex_time=0;player.power_fx.end_vortex()
 for a in actors:
  if is_instance_valid(a):a.queue_free()
 actors.clear();guardian=null;witness=null;per_actor_attack.clear();hit_feedback.clear();population.reset()
 if is_instance_valid(realm_root):realm_root.queue_free()
 seals.clear();hazard_meshes.clear();seals_found.clear();dressing.clear_placements();terrain_record.clear();extension.reset();second_act.reset()
 if Data.second(realm.id):second_mesh_cache.erase(realm.id)
 if gates.has(realm.id):gates[realm.id].requested=false
 active=false
 if lighting_tween and lighting_tween.is_valid():lighting_tween.kill()
 if not success:
  # Genuine defeat recovery only. Normal return leaves the player's precise
  # world position unchanged, even across different districts.
  player.position=gateway_return
  frontier.last_safe=gateway_return+Vector3.UP*.6
 crossed_threshold=false;entered_once=false
 frontier.hp=frontier.max_hp if not success else maxf(1,frontier.hp)
 frontier.recovery=0;frontier.danger_label="";frontier._update_lighting(frontier.current_region)
 information.emit("RETURNED TO COMMON ROAD" if success else "REALM LOST / RETRY AT THE FORTRESS")
 realm={};status_text="";build_cancel_requested=false;build_cancel_success=true
func nearest_hostile(from:Vector3)->CharacterBody3D:
 var best:CharacterBody3D
 var dist=INF
 for a in actors:
  if not is_instance_valid(a) or a.dead or a.faction!="hostile":continue
  var dd=_flat(a.position,from)
  if dd<dist:best=a;dist=dd
 return best
func target_for(a:CharacterBody3D)->Node3D:
 if not active or not crossed_threshold or a.faction!="hostile":return null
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
