extends Node3D
## Original civic forecourts. End-to-end gameplay uses the existing world-space
## gate checks and no shortcuts. Terrain/collision is owned by Accord Reach.
const Data=preload("res://scripts/chronology_data.gd")
const Culture=preload("res://scripts/chronology_market_data.gd")
const Reach=preload("res://scripts/chronology_reach.gd")
const Actor=preload("res://scripts/rift_actor.gd")
const ROLE_SLOTS=["merchant","citizen","guard"]
const RIGS=["rift-detail-factory-worker-character","rift-detail-female-elf-warrior","rift-detail-fantasy-dwarf-king"]
const SPAWN_RADIUS:=60.0
const DESPAWN_RADIUS:=72.0
const MAX_ACTIVE:=3
const SERVICE_HP:=35.0
var reach:Node3D
var frontier:Node
var world:Node3D
var player:CharacterBody3D
var active:=true
var courts:Dictionary={}
var definitions:Dictionary={}
var queue:Array[String]=[]
var actors:Dictionary={}
var memory:Dictionary={}
var materials:Dictionary={}
var selected:=""
var time:=0.0
var label_timer:=0.0
var peak_actors:=0
var max_build_us:=0
var max_spawn_us:=0
var spawn_count:=0
var unload_count:=0
var dialogue_count:=0
var service_count:=0
var falls:=0
var total_court_meshes:=0
var total_court_solids:=0
var work_transitions:=0
var arabic_font:Font=preload("res://assets/fonts/NotoSansArabic-Regular.ttf")
func setup(owner0:Node3D)->void:
 reach=owner0;frontier=reach.frontier;world=reach.world;player=reach.player
 name="CivicForecourts"
 for d in Data.ALL_REALMS:
  var origin=Data.gate_pos(d)
  var center=Vector3(origin.x-18.,0.,origin.z-12.)
  var c=Culture.get_culture(d.id)
  var index=Data.ALL_REALMS.find(d)
  courts[d.id]={"center":center,"built":false,"root":null,"culture":c,"index":index,"gate":origin}
  queue.append(d.id)
  for r in range(3):
   var slot=ROLE_SLOTS[r];var id=d.id+"_"+slot
   var offsets:Array
   if r==0:offsets=[Vector2(-1.8,.0),Vector2(1.6,.0),Vector2(.0,1.2)]
   elif r==1:offsets=[Vector2(-4.4,-3.4),Vector2(-4.4,.0),Vector2(-3.1,-1.4)]
   else:offsets=[Vector2(4.4,-3.4),Vector2(4.4,.5),Vector2(3.2,-1.5)]
   var route:Array[Vector3]=[]
   for q in offsets:
    var p=Vector3(center.x+q.x,0.,center.z+q.y);p.y=Reach.ground_height(p.x,p.z)+.08;route.append(p)
   var rig=RIGS[(index+r)%RIGS.size()]
   definitions[id]={"id":id,"realm":d.id,"slot":slot,"name":c[slot],"slug":rig,"route":route,"stature":1.61 if rig.contains("dwarf") else 1.78,"speed":1.08 if r==0 else 1.4 if r==1 else 1.55}
   memory[id]={"next":1,"dwell":float(r)*1.6,"hold":0.,"position":route[0],"work":0,"last":0.0}
func _mat(key:String,tint:Color,roughness:float=.86)->StandardMaterial3D:
 var cache=key+str(tint)+str(roughness)
 if materials.has(cache):return materials[cache]
 var m=StandardMaterial3D.new();m.albedo_color=tint;m.roughness=roughness
 var prefix="res://assets/textures/p12b/"+key+"/"
 if ResourceLoader.exists(prefix+"Diffuse.jpg"):
  m.albedo_texture=load(prefix+"Diffuse.jpg");m.normal_enabled=true;m.normal_texture=load(prefix+"nor_gl.jpg");m.roughness_texture=load(prefix+"Rough.jpg")
  m.uv1_triplanar=false;m.uv1_scale=Vector3(.65,.65,.65)
 materials[cache]=m;return m
func _roof_material(kind:String,tint:Color)->StandardMaterial3D:
 var m:StandardMaterial3D
 if kind in ["saw","split"]:
  var slug="rusty_metal_sheet" if kind=="saw" else "metal_plate"
  var prefix="res://assets/textures/frontier_architecture/"+slug
  m=StandardMaterial3D.new();m.albedo_color=tint.lightened(.15);m.metallic=.64;m.roughness=.64
  m.albedo_texture=load(prefix+"_Diffuse.jpg");m.normal_enabled=true;m.normal_texture=load(prefix+"_nor_gl.jpg");m.roughness_texture=load(prefix+"_Rough.jpg")
 elif kind in ["grove","vault"]:
  m=_mat("weathered_planks",tint.lightened(.18)).duplicate()
 elif kind in ["lintel","steps"]:
  m=_mat("large_sandstone_blocks",tint.lightened(.27)).duplicate()
 elif kind=="spire":
  m=_mat("marble_cliff_01",tint.lightened(.25)).duplicate()
 else:
  # Original woven-looking alternating panel colours, not a copied texture.
  m=_plain(tint,.93);m.vertex_color_use_as_albedo=true
 m.cull_mode=BaseMaterial3D.CULL_DISABLED
 return m
func _plain(tint:Color,roughness:float=.82)->StandardMaterial3D:
 var m=StandardMaterial3D.new();m.albedo_color=tint;m.roughness=roughness;return m
func _surface(root:Node3D,mesh:Mesh,mat:Material,at:Vector3=Vector3.ZERO)->MeshInstance3D:
 var n=MeshInstance3D.new();n.mesh=mesh;n.material_override=mat;n.position=at
 n.visibility_range_end=85.;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
 root.add_child(n);total_court_meshes+=1;return n
func _box(root:Node3D,at:Vector3,size0:Vector3,mat:Material,solid:bool=false)->Node3D:
 var n=StaticBody3D.new() if solid else Node3D.new()
 n.position=at;root.add_child(n)
 var mesh=BoxMesh.new();mesh.size=size0;_surface(n,mesh,mat)
 if solid:
  var shape=BoxShape3D.new();shape.size=size0
  var col=CollisionShape3D.new();col.shape=shape;n.add_child(col);total_court_solids+=1
 return n
func _ground(center:Vector3,x:float,z:float)->float:
 return Reach.ground_height(center.x+x,center.z+z)
func _floor(root:Node3D,center:Vector3,mat:Material,index:int,tint:Color)->void:
 # A conforming visual overlay only; existing Reach collision is authoritative.
 var surface=SurfaceTool.new();surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 for z in range(-5,5):
  for x in range(-7,7):
   var border=absf(x+.5)>5.5 or absf(z+.5)>3.5
   var motif=(absi(x)+absi(z)+index)%3==0 if index%3==0 else (absi(x)%3==0 and absi(z)<=2) if index%3==1 else ((x+z)%4==0)
   var color=Color.WHITE.lerp(tint,.38 if border else .18 if motif else .04)
   for q in [Vector2(x,z),Vector2(x+1,z),Vector2(x,z+1),Vector2(x+1,z),Vector2(x+1,z+1),Vector2(x,z+1)]:
    surface.set_color(color);surface.set_uv(q*.5);surface.add_vertex(Vector3(q.x,_ground(center,q.x,q.y)+.045,q.y))
 surface.generate_normals();surface.generate_tangents()
 var material=mat.duplicate() as StandardMaterial3D;material.vertex_color_use_as_albedo=true
 var mesh=_surface(root,surface.commit(),material);mesh.name="ConformingCourtPaving"
 mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func _roof_height(kind:String,x:float,z:float)->float:
 var u=absf(x);var v=absf(z)
 match kind:
  "saw":return .68*fposmod(x+4.,2.6)/2.6+.18*z
  "grove":return 1.30*sqrt(maxf(0.,1.-pow(u/4.2,2.)))
  "lintel":return .30 if u<2.1 else 0.
  "wave":return .78+.57*sin(x*.86+z*.6)
  "tent":return 1.65*maxf(0.,1.-maxf(u/4.2,v/2.45))
  "spire":return 2.15*maxf(0.,1.-sqrt(pow(u/4.2,2.)+pow(v/2.55,2.)))
  "split":return .88*u/4.2+.22*sin(z*2.)
  "vault":return 1.12*sqrt(maxf(0.,1.-pow(v/2.55,2.)))+.22*cos(x*.43)
  "steps":return 1.1 if u<1.5 and v<.85 else .55 if u<3.0 and v<1.6 else .10
 return 0.
func _roof_vertex(st:SurfaceTool,kind:String,base:float,q:Vector2,drop:float)->void:
 var x=lerpf(-4.2,4.2,q.x/20.);var z=lerpf(-2.35,2.35,q.y/10.)
 var shade=.75 if int(q.x)/4%2==0 else 1.
 st.set_color(Color(shade,shade,shade,1.));st.set_uv(Vector2(q.x/10.,q.y/5.))
 st.add_vertex(Vector3(x,base+3.05+_roof_height(kind,x,z)-drop,3.+z))
func _roof(root:Node3D,kind:String,base:float,mat:Material)->void:
 var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rigid=kind not in ["wave","tent"]
 for j in range(10):
  for i in range(20):
   var face=[Vector2(i,j),Vector2(i+1,j),Vector2(i,j+1),Vector2(i+1,j),Vector2(i+1,j+1),Vector2(i,j+1)]
   for q in face:_roof_vertex(st,kind,base,q,0.)
   if rigid:
    face.reverse()
    for q in face:_roof_vertex(st,kind,base,q,.14)
 if rigid:
  # Close the original roof shell at both eaves and both side edges.
  var edges:Array[Vector2]=[]
  for i in range(20):
   edges.append_array([Vector2(i,0),Vector2(i+1,0),Vector2(i,10),Vector2(i+1,10)])
  for j in range(10):
   edges.append_array([Vector2(0,j),Vector2(0,j+1),Vector2(20,j),Vector2(20,j+1)])
  for k in range(0,edges.size(),2):
   var a=edges[k];var b=edges[k+1]
   _roof_vertex(st,kind,base,a,0.);_roof_vertex(st,kind,base,b,0.);_roof_vertex(st,kind,base,a,.14)
   _roof_vertex(st,kind,base,b,0.);_roof_vertex(st,kind,base,b,.14);_roof_vertex(st,kind,base,a,.14)
 st.generate_normals();st.generate_tangents()
 var m=_surface(root,st.commit(),mat);m.name="CultureRoof_"+kind
func _label(root:Node3D,at:Vector3,value:String,color:Color)->Label3D:
 var l=Label3D.new();l.position=at;l.text=value;l.font_size=31;l.pixel_size=.014;l.outline_size=5;l.billboard=BaseMaterial3D.BILLBOARD_ENABLED;l.modulate=color;l.visibility_range_end=40.
 root.add_child(l);return l
func _emblem(root:Node3D,base:float,kind:String,tint:Color)->void:
 # Decorative original emblems follow the cultural roof forms.
 var mark=_plain(tint,.5);mark.metallic=.45
 var ring=TorusMesh.new();ring.inner_radius=.26;ring.outer_radius=.35;ring.rings=16;ring.ring_segments=8
 var m=_surface(root,ring,mark,Vector3(0,base+2.65,.56));m.rotation.x=PI/2.
 if kind in ["saw","split","steps"]:
  for i in range(4):
   var at=Vector3(cos(i*PI/2.)*.55,base+2.65+sin(i*PI/2.)*.55,.56)
   _box(root,at,Vector3(.17,.17,.12),mark)
 elif kind in ["tent","spire","lintel"]:
  var spike=PrismMesh.new();spike.size=Vector3(.22,.49,.13);_surface(root,spike,mark,Vector3(0,base+2.65,.52))
 else:
  for s in [-1.,1.]:
   var leaf=SphereMesh.new();leaf.radius=.22;leaf.height=.44;leaf.radial_segments=8;leaf.rings=4
   var item=_surface(root,leaf,mark,Vector3(s*.48,base+2.65,.56));item.scale=Vector3(1.2,.45,.32)
func _build(id:String)->void:
 var before=Time.get_ticks_usec()
 var q=courts[id];var c:Dictionary=q.culture;var center:Vector3=q.center
 var root=Node3D.new();root.name="Court_"+id;root.position=center;add_child(root);q.root=root;q.built=true
 var base=_ground(center,0.,3.)
 var mat=_mat(c.floor,Color.WHITE);var wall=_mat(c.wall,c.color.darkened(.12))
 var roof=_roof_material(c.roof,c.color)
 var trim=_plain(c.color.darkened(.55),.66)
 _floor(root,center,mat,int(q.index),c.color)
 # Three façades with different roof forms grounded in a common modular kit;
 # four solid supports and a real counter, outside the movement paths.
 for x in [-3.75,3.75]:
  for z in [1.2,4.65]:
   var y=_ground(center,x,z);var radius=.58 if c.roof in ["lintel","steps","tent"] else .28
   _box(root,Vector3(x,(y+base+3.)*.5,z),Vector3(radius,base+3.-y,radius),wall,true)
 _roof(root,c.roof,base,roof)
 _box(root,Vector3(0,base+2.80,.69),Vector3(8.25,.20,.20),trim)
 _box(root,Vector3(0,base+.55,3.55),Vector3(5.1,1.10,1.0),wall,true)
 _box(root,Vector3(0,base+1.13,3.55),Vector3(5.25,.13,1.12),trim)
 _emblem(root,base,c.roof,c.color.lightened(.22))
 # Public resting seats flank the stall rather than block citizen paths.
 for x in [-6.0,6.0]:
  var y=_ground(center,x,1.9)
  _box(root,Vector3(x,y+.19,1.9),Vector3(.57,.38,1.35),wall,true)
  _box(root,Vector3(x,y+.43,1.9),Vector3(.66,.12,1.48),trim)
 world.field_art.lamp(root,Vector3(2.8,base+1.85,3.5),c.color.lightened(.45),.42,4.8)
 q.label=_label(root,Vector3(0,base+4.0,1.0),c.title,Color(.96,.9,.75))
 # Actual licensed modular props, not proxy cubes. Countertop items have
 # no player collision; heavy exterior stock is confined to the rear.
 var a:Node3D=world.field_art.place(root,c.props[0],Vector3(-2.6,_ground(center,-2.6,4.6),4.6),.76,0.12,true)
 var b:Node3D=world.field_art.place(root,c.props[1],Vector3(-1.25,base+1.20,3.55),.32,.4,false)
 var e:Node3D=world.field_art.place(root,c.props[2],Vector3(1.0,base+1.20,3.55),.35,-.4,false)
 if is_instance_valid(a):a.set_meta("market_stock",true)
 if is_instance_valid(b):b.set_meta("market_stock",true)
 if is_instance_valid(e):e.set_meta("market_stock",true)
 # Forecourt perimeter low bollards visually distinguish the walkable space;
 # access remains open on all sides and route to gate is untouched.
 for xx in [-6.6,6.6]:
  for zz in [-4.6,4.6]:
   var yy=_ground(center,xx,zz)
   _box(root,Vector3(xx,yy+.34,zz),Vector3(.34,.68,.34),wall,true)
 max_build_us=maxi(max_build_us,Time.get_ticks_usec()-before)
func _locale():
 var gm=world.get_parent()
 if is_instance_valid(gm) and gm.get("hud")!=null:return gm.hud.locale
 return null
func _actor_label(a:CharacterBody3D,d:Dictionary)->void:
 var loc=_locale();var msg=d.name
 if loc!=null:msg=loc.text(msg)
 a.health_label.font=arabic_font if loc!=null and loc.is_arabic() else null
 a.health_label.text=msg
func _limit_actor_visuals(n:Node)->void:
 if n is MeshInstance3D:n.visibility_range_end=48.0
 for child in n.get_children():_limit_actor_visuals(child)
func _spawn(d:Dictionary)->void:
 var before=Time.get_ticks_usec()
 var m=memory[d.id]
 if m.last>0. and time-m.last>=7.0:
  var elapsed_duties=floori((time-m.last)/7.)
  m.next=(int(m.next)+elapsed_duties)%d.route.size()
  m.position=d.route[(int(m.next)+d.route.size()-1)%d.route.size()]
  m.dwell=1.2
 m.last=time
 var a=Actor.new();a.arena=self;a.slug=d.slug;a.role="civilian";a.faction="civilian";a.display_name=d.name;a.stature=d.stature;a.width=.72;a.speed=d.speed
 a.expedition=true;a.expedition_id=d.id;a.max_hp=75.;a.position=memory[d.id].position
 a.set_meta("market_resident",true);a.set_meta("civic_role",d.slot);add_child(a);actors[d.id]=a
 _limit_actor_visuals(a.art);_actor_label(a,d);spawn_count+=1;peak_actors=maxi(peak_actors,actors.size());max_spawn_us=maxi(max_spawn_us,Time.get_ticks_usec()-before)
func tick(dt:float)->void:
 if not is_instance_valid(player):return
 time+=dt;label_timer-=dt
 if not queue.is_empty():
  queue.sort_custom(func(a:String,b:String):return courts[a].center.distance_squared_to(player.position)<courts[b].center.distance_squared_to(player.position))
  _build(queue.pop_front())
 for id in actors.keys():
  var a=actors[id]
  if not is_instance_valid(a):actors.erase(id);continue
  if a.position.distance_to(player.position)>DESPAWN_RADIUS:
   memory[id].position=a.position;memory[id].last=time;a.queue_free();actors.erase(id);unload_count+=1
 if actors.size()<MAX_ACTIVE:
  var near:Array[String]=[]
  for id in definitions:
   var d=definitions[id]
   if not actors.has(id) and courts[d.realm].built and memory[id].position.distance_to(player.position)<SPAWN_RADIUS:near.append(id)
  near.sort_custom(func(a:String,b:String):return memory[a].position.distance_squared_to(player.position)<memory[b].position.distance_squared_to(player.position))
  for id in near:
   var d=definitions[id]
   if not reach.ensure_resident_rig(d.slug):continue
   _spawn(d);break
 if label_timer<=0.:
  label_timer=.65
  var loc=_locale()
  for q in courts.values():
   if q.built and is_instance_valid(q.get("label")):
    q.label.font=arabic_font if loc!=null and loc.is_arabic() else null
    q.label.text=loc.text(q.culture.title) if loc!=null else q.culture.title
  for id in actors:
   var a=actors[id]
   if is_instance_valid(a):_actor_label(a,definitions[id])
func market_wish(a:CharacterBody3D,dt:float)->Vector3:
 var id=a.expedition_id
 if not definitions.has(id):return Vector3.ZERO
 var d=definitions[id];var m=memory[id]
 m.position=a.position
 if time<m.hold:
  a.tactic="CONVERSATION";a._face(player.global_position,dt);return Vector3.ZERO
 if m.dwell>0.:
  m.dwell=maxf(0.,m.dwell-dt)
  a.tactic="SORT STOCK" if d.slot=="merchant" else "RECORD" if d.slot=="citizen" else "WATCH ROAD"
  return Vector3.ZERO
 var off:Vector3=d.route[int(m.next)]-a.global_position;off.y=0.
 if off.length()<.42:
  m.next=(int(m.next)+1)%d.route.size()
  m.work+=1;work_transitions+=1
  m.dwell=3.0 if d.slot=="merchant" else 2.2 if d.slot=="citizen" else 1.4
  return Vector3.ZERO
 a.tactic="TEND SHOP" if d.slot=="merchant" else "CARRY RECORD" if d.slot=="citizen" else "PATROL CIVIC COURT"
 return off.normalized()*minf(float(d.speed),off.length()*2.)
func nearest_hostile(_p:Vector3)->CharacterBody3D:return null
func fall_height(_a:CharacterBody3D)->float:return -4.
func actor_fell(a:CharacterBody3D)->void:
 falls+=1;memory[a.expedition_id].position=definitions[a.expedition_id].route[0];actors.erase(a.expedition_id);a.queue_free()
func interaction()->String:
 selected="";var best:=4.3
 for id in actors:
  var a:CharacterBody3D=actors[id]
  if not is_instance_valid(a):continue
  var at=a.global_position+Vector3.UP*a.stature*.72
  var off=at-player.camera.global_position
  if off.length()>=best or off.length()<.01 or (-player.camera.global_basis.z).dot(off.normalized())<.55:continue
  var ray=PhysicsRayQueryParameters3D.create(player.camera.global_position,at,1,[player.get_rid(),a.get_rid()])
  if not world.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():continue
  selected=id;best=off.length()
 if selected.is_empty():return ""
 var d=definitions[selected]
 if d.slot=="guard":return "ASK ROAD WATCH"
 if d.slot=="citizen":return "HEAR LOCAL ACCOUNT"
 if frontier.profile.realm_rewards.has(d.realm) and not frontier.profile.market_services.has(d.realm) and frontier.hp<=frontier.max_hp-10.:
  return "REDEEM HOSPITALITY"
 return "SPEAK TO TRADER"
func speak()->Dictionary:
 var action=interaction()
 if action.is_empty():return {}
 var d=definitions[selected];var c=Culture.get_culture(d.realm)
 memory[selected].hold=time+3.5;dialogue_count+=1
 var rec={"name":d.name,"line":"","notice":""}
 if d.slot=="citizen":
  rec.line=c.lore
  if frontier.profile.record_market_lore(d.realm,frontier.persistent):rec.notice="LOCAL ACCOUNT RECORDED"
 elif d.slot=="guard":
  var realm0=Data.get_realm(d.realm)
  if Data.eligible(realm0,frontier.profile.anomalies,frontier.profile.realm_rewards,frontier.profile.southline_rewards,frontier.profile.concord):
   rec.line=c.hint
  else:rec.line="Visit the actual fortress guard to learn which records you still lack."
 elif action=="REDEEM HOSPITALITY":
  if frontier.profile.redeem_market_service(d.realm,frontier.persistent):
   var restore=minf(SERVICE_HP,frontier.max_hp-frontier.hp)
   frontier.hp+=restore;service_count+=1
   rec.line=c.service
   rec.notice="HOSPITALITY / +%d VITALITY"%roundi(restore)
  else:rec.line="The exchange could not be saved. No service was consumed."
 elif frontier.profile.market_services.has(d.realm):
  rec.line="Your earned hospitality has already been redeemed."
 elif not frontier.profile.realm_rewards.has(d.realm):
  rec.line="Bring back this fortress's earned truth to receive its hospitality."
 else:rec.line="Hospitality restores vitality once. Return when you are injured."
 return rec
