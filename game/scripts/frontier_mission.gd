extends Node3D
const Story=preload("res://scripts/frontier_story.gd")
const Map=preload("res://scripts/frontier_map.gd")
const Arch=preload("res://scripts/frontier_architecture.gd")
var frontier:Node
var player:CharacterBody3D
var world:Node3D
var stations:Dictionary={}
var logs:Dictionary={}
var current_kind:=""
var current_id:=""
var current_text:=""
var finale_events:=0
signal transmission(title:String,line:String)
signal information(line:String)
func setup(f:Node)->void:frontier=f;player=f.player;world=f.world
func _near(p:Vector3,x:float,z:float,r:float)->bool:return Vector2(p.x-x,p.z-z).length()<r
func _physics_process(_dt:float)->void:
 if not frontier.active:
  for d in stations.values():d.root.queue_free()
  for node in logs.values():node.queue_free()
  stations.clear();logs.clear();return
 var at=player.position
 for d in Story.RELAYS:
  var pos=Map.world_point(d.x,d.z,.08)
  if not stations.has(d.id) and _near(at,d.x,d.z,50) and frontier.chunk_roots.has(Map.tile_at(pos)):
   if world.cache.has("sci-fi-computer-terminal"):_make_station(d,pos)
  if stations.has(d.id):
   if not _near(at,d.x,d.z,65) or not frontier.chunk_roots.has(Map.tile_at(pos)):
    stations[d.id].root.queue_free();stations.erase(d.id);continue
   _sync_station(d)
 for d in Story.LOGS:
  var pos=Vector3(d.x,Arch.top(Arch.site_for(d.site))+.75,d.z)
  if not logs.has(d.id) and _near(at,d.x,d.z,38) and frontier.chunk_roots.has(Map.tile_at(pos)):
   var owner_chunk=frontier.chunk_roots.get(Map.tile_at(Map.world_point(Arch.site_for(d.site).x,Arch.site_for(d.site).z)))
   if is_instance_valid(owner_chunk) and owner_chunk.complete:_make_log(d,pos)
  if logs.has(d.id):
   if not _near(at,d.x,d.z,50):
    logs[d.id].queue_free();logs.erase(d.id);continue
   logs[d.id].get_node("ArchiveLabel").text="REPLAY RECORD" if frontier.profile.records.has(d.id) else "SIGNAL RECORD"
func _box(parent:Node3D,pos:Vector3,size:Vector3,mat:Material)->MeshInstance3D:
 var n=MeshInstance3D.new();var mesh=BoxMesh.new();mesh.size=size;n.mesh=mesh;n.material_override=mat;n.position=pos;parent.add_child(n);return n
func _make_station(d:Dictionary,pos:Vector3)->void:
 var base=Node3D.new();base.name="Mission_"+d.id;base.position=pos;add_child(base)
 var body=StaticBody3D.new();body.name="RelayConsole";body.position.y=.68;body.collision_layer=1;body.collision_mask=1;base.add_child(body)
 var sh=BoxShape3D.new();sh.size=Vector3(1.02,1.36,.72);var cs=CollisionShape3D.new();cs.shape=sh;body.add_child(cs)
 var model=world.visual("sci-fi-computer-terminal",Vector3(1.02,1.36,.72));body.add_child(model)
 var mat=world._mat(Color(.21,.78,1),.34,.15,1.4)
 var beam=MeshInstance3D.new();var cylinder=CylinderMesh.new();cylinder.top_radius=.07;cylinder.bottom_radius=.24;cylinder.height=11.0;cylinder.radial_segments=12;beam.mesh=cylinder
 var bm=StandardMaterial3D.new();bm.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;bm.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;bm.albedo_color=Color(.35,.92,1,.45);beam.material_override=bm;beam.position.y=6.8;beam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;base.add_child(beam)
 var ring=MeshInstance3D.new();var torus=TorusMesh.new();torus.inner_radius=.65;torus.outer_radius=.76;torus.rings=30;torus.ring_segments=7;ring.mesh=torus;ring.material_override=mat;ring.position.y=.12;base.add_child(ring)
 var l=Label3D.new();l.name="RelayLabel";l.position.y=1.91;l.font_size=30;l.pixel_size=.009;l.billboard=BaseMaterial3D.BILLBOARD_ENABLED;l.outline_size=7;l.visibility_range_end=27;base.add_child(l)
 stations[d.id]={"root":base,"body":body,"beam":beam,"ring":ring,"label":l};_sync_station(d)
func _sync_station(d:Dictionary)->void:
 var s=stations[d.id];var synced=frontier.profile.relays.has(d.id);var ready=frontier.profile.relay_ready(d.id)
 s.beam.visible=synced;s.label.text=d.name+"\n"+("SYNCED" if synced else "READY TO SYNC" if ready else "OFFLINE / REQUIRED RELIC")
 s.label.modulate=Color(.35,1,.76) if synced else Color(.4,.86,1) if ready else Color(.95,.63,.3)
func _make_log(d:Dictionary,pos:Vector3)->void:
 var root=Node3D.new();root.name="Record_"+d.id;root.position=pos;add_child(root)
 var mat=world._mat(Color(.34,.88,1),.30,.34,1.1)
 _box(root,Vector3.ZERO,Vector3(.24,.42,.16),mat)
 var l=Label3D.new();l.name="ArchiveLabel";l.text="SIGNAL RECORD";l.position.y=.50;l.font_size=27;l.pixel_size=.008;l.outline_size=6;l.billboard=BaseMaterial3D.BILLBOARD_ENABLED;l.visibility_range_end=17;l.modulate=Color(.34,.88,1);root.add_child(l)
 logs[d.id]=root
func _select(point:Vector3,best:float,exclude:Array[RID])->float:
 var cam=player.camera;var v=point-cam.global_position;var d=v.length()
 if d>=best or d<.01 or (-cam.global_basis.z).dot(v.normalized())<.46:return INF
 var q=PhysicsRayQueryParameters3D.create(cam.global_position,point,1,exclude)
 var hit=world.get_world_3d().direct_space_state.intersect_ray(q)
 return d if hit.is_empty() else INF
func interaction()->String:
 current_id="";current_kind="";current_text=""
 if not frontier.active:return ""
 var best=4.4
 for d in Story.RELAYS:
  if not stations.has(d.id):continue
  var s=stations[d.id];var dist=_select(s.root.position+Vector3.UP*.92,best,[player.get_rid(),s.body.get_rid()])
  if dist<best:
   best=dist;current_id=d.id;current_kind="relay"
   current_text="REPLAY ARRAY" if frontier.profile.relays.has(d.id) else "SYNC ARRAY" if frontier.profile.relay_ready(d.id) else "ARRAY REQUIREMENTS"
 for d in Story.LOGS:
  if not logs.has(d.id):continue
  var dist=_select(logs[d.id].position,best,[player.get_rid()])
  if dist<best:best=dist;current_id=d.id;current_kind="record";current_text="REPLAY RECORD" if frontier.profile.records.has(d.id) else "DECODE RECORD"
 return current_text
func interact()->bool:
 if interaction().is_empty():return false
 if current_kind=="record":
  var d=Story.record(current_id)
  if not frontier.profile.records.has(d.id) and not frontier.profile.read_record(d.id,frontier.persistent):
   information.emit("RECORD NOT SAVED");return true
  transmission.emit(d.name,d.line);return true
 if current_kind=="relay":
  var d=Story.relay(current_id)
  if frontier.profile.relays.has(d.id):transmission.emit(d.name,d.line);return true
  if not frontier.profile.relay_ready(d.id):
   information.emit("REQUIRES "+String(d.require_name).to_upper()+(" + NULL & VEIL ARRAYS" if d.id=="cinder_relay" else ""));return true
  if not frontier.profile.sync_relay(d.id,frontier.persistent):information.emit("ARRAY NOT SAVED");return true
  _sync_station(d);transmission.emit(d.name,d.line)
  if frontier.profile.expedition_complete:
   finale_events+=1;information.emit("SIGNAL ZERO RESTORED / WAYFARER RESONANCE +25 HP")
   # Actual native scene effect, not a progress flag only.
   player.power_fx.burst(stations[d.id].root.position+Vector3.UP*1.6,Color(.28,.94,.84),6.0,55)
  else:information.emit("ARRAY SYNCED  %d / 3"%frontier.profile.relays.size())
  return true
 return false
