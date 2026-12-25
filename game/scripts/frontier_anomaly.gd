extends Node3D
## Six historic archives are required by the all-world campaign closure. No paid rewards.
const Map=preload("res://scripts/frontier_map.gd")
const LORE={
 "signal_vault":["AGE IV / THE CLOCKWORK CONSORTIUM","The foundries stored lightning in crystal drums. Workers encoded a safe phase so the vault would open without a discharge.","Surge Baffle / 20% less Ion surge damage"],
 "echo_silo":["AGE V / THE SILENT CARTOGRAPHERS","When the sky network failed, the cartographers buried a three-part transmission. Read its symbols from dawn to dusk.","Echo Lens / +8% expedition damage"],
 "glass_grove":["AGE II / THE ORCHARD CITIES","The glass singers built their gardens to breathe on schedules. Follow the moving resonance to revive a living seed.","Verdant Mantle / 20% less spore damage"],
 "moon_archive":["AGE I / THE NIGHT SCRIBES","Before the machines, moon scribes recorded tides in stone harmonics. Their last cipher survived in three pillars.","Moon Cipher / 25% faster recovery"],
 "ash_observatory":["AGE III / THE BRASS ASTRONOMERS","Their observatory predicted the first firefall. Match the pulse of its remaining aperture to reveal a heat-resistant seal.","Thermal Seal / 20% less fissure damage"],
 "hollow_cairn":["AGE ZERO / THE COLOSSAL KEEPERS","The oldest builders left no writing. Their cairns remember footsteps through echoes. Walk the resonance until the heart awakens.","Cairn Heart / +15 maximum health"]
}
var frontier:Node
var player:CharacterBody3D
var world:Node3D
const HERITAGE={
 "signal_vault":["sci-fi-power-generator",Vector3(4.1,4.2,4.0),0.0],
 "echo_silo":["ancient-ruins",Vector3(8.0,6.2,6.0),.4],
 "glass_grove":["quartz-crystal-cluster",Vector3(3.8,5.8,3.8),.5],
 "moon_archive":["ancient-egyptian-obelisk",Vector3(2.2,10.0,2.2),.1],
 "ash_observatory":["sci-fi-computer-terminal",Vector3(2.8,3.5,2.3),.8],
 "hollow_cairn":["castle-ruins",Vector3(8.5,9.5,6.5),-.4]
}
var sites:Dictionary={}
var trials:Dictionary={}
var target_id:=""
var target_index:=-1
var time:=0.0
var successes:=0
var mistimed:=0
var abandoned:=0
signal information(message:String)
signal transmission(title:String,line:String)
func setup(f:Node)->void:frontier=f;player=f.player;world=f.world
func _flat(a:Vector3,b:Vector3)->float:return Vector2(a.x-b.x,a.z-b.z).length()
func _mesh(parent:Node3D,mesh:Mesh,at:Vector3,mat:Material)->MeshInstance3D:
 var m=MeshInstance3D.new();m.mesh=mesh;m.position=at;m.material_override=mat;parent.add_child(m);return m
func _ring(parent:Node3D,at:Vector3,r:float,mat:Material)->MeshInstance3D:
 var t=TorusMesh.new();t.inner_radius=r-.14;t.outer_radius=r;t.rings=40;t.ring_segments=7
 return _mesh(parent,t,at,mat)
func _label(parent:Node3D,at:Vector3,line:String,col:Color)->Label3D:
 var l=Label3D.new();l.text=line;l.position=at;l.modulate=col;l.font_size=34;l.pixel_size=.011;l.outline_size=7;l.billboard=BaseMaterial3D.BILLBOARD_ENABLED;l.visibility_range_end=32;parent.add_child(l);return l
func _pillar(root:Node3D,at:Vector3,radius:float,height:float,mat:Material,sides:int=8)->Node3D:
 var b=StaticBody3D.new();b.position=at+Vector3.UP*height*.5;root.add_child(b)
 var shape=CylinderShape3D.new();shape.radius=radius;shape.height=height
 var c=CollisionShape3D.new();c.shape=shape;b.add_child(c)
 var mesh=CylinderMesh.new();mesh.top_radius=radius*.72;mesh.bottom_radius=radius;mesh.height=height;mesh.radial_segments=sides
 _mesh(b,mesh,Vector3.ZERO,mat);return b
func _build(d:Dictionary)->void:
 var root=Node3D.new();root.name="Anomaly_"+d.id;root.position=Map.world_point(d.x,d.z);add_child(root)
 var c:Color=Map.REGIONS[d.region].color
 var stone=world._mat([Color(.12,.20,.25),Color(.28,.36,.23),Color(.36,.20,.12)][d.region],.78,.13)
 var metal=world._mat([Color(.26,.38,.44),Color(.58,.57,.34),Color(.68,.40,.19)][d.region],.38,.62)
 var light=world._mat(c,.24,.16,1.6)
 var status=world._mat(Color(.19,.45,.56),.3,.2,1.6)
 var label=_label(root,Vector3(0,3.45,0),d.name,c)
 var targets:Array=[]
 # Six site silhouettes, using three visually readable mechanics and culture-specific architecture.
 if d.trial=="sequence":
  var order=[1,2,0] if d.region==0 else [2,0,1]
  for j in range(3):
   var pos=Vector3((j-1)*3.3,0,0)
   pos.y=Map.height(d.x+pos.x,d.z)-root.position.y
   var p=_pillar(root,pos,.62,1.18,stone,6 if d.region==1 else 8)
   var gem=PrismMesh.new();gem.size=Vector3(.68,.9,.68);_mesh(root,gem,pos+Vector3.UP*1.57,metal).rotation.y=j*.7
   _ring(root,pos+Vector3.UP*.11,1.15,light)
   _label(root,pos+Vector3.UP*2.2,["DAWN","ZENITH","DUSK"][order.find(j)],c)
   targets.append({"point":pos+Vector3.UP*1.45,"body":p})
  for j in range(5):
   if j==2:continue # central southern approach must remain physically open
   var ang=PI+float(j)*PI/4.0
   var pos=Vector3(cos(ang)*5.8,0,sin(ang)*5.8)
   pos.y=Map.height(d.x+pos.x,d.z+pos.z)-root.position.y
   _pillar(root,pos,.42,2.4+float(j%3)*.5,stone)
 elif d.trial=="pulse":
  var body=_pillar(root,Vector3.ZERO,.74,1.45,stone)
  var g=SphereMesh.new();g.radius=.66;g.height=1.32;g.radial_segments=20;g.rings=10
  _mesh(root,g,Vector3.UP*1.9,status)
  for j in range(3):
   var r=_ring(root,Vector3.UP*1.9,1.03+float(j)*.29,metal);r.rotation=Vector3(j*.8,.5,j*.6)
  for j in range(4):
   var a=TAU*j/4.0+.785
   var pos=Vector3(cos(a)*4.7,0,sin(a)*4.7)
   pos.y=Map.height(d.x+pos.x,d.z+pos.z)-root.position.y
   _pillar(root,pos,.47,2.8,metal,12 if d.region==0 else 6)
  targets.append({"point":Vector3.UP*1.9,"body":body})
 else:
  # Huge open circular architecture, no colliders on the path.
  for j in range(7):
   var a=TAU*j/7.0
   var pos=Vector3(cos(a)*6.4,0,sin(a)*6.4)
   pos.y=Map.height(d.x+pos.x,d.z+pos.z)-root.position.y
   _pillar(root,pos,.50,2.8+1.5*sin(a)*sin(a),stone,5 if d.region==2 else 8)
  var halo=_ring(root,Vector3.UP*.12,2.15,status);halo.name="Resonance"
  targets.append({"point":Vector3.UP*.75,"body":null})
 # Real licensed PBR props behind the active plaza, with matched collision
 # only on a dedicated side clearing; central path never intersects them.
 var heritage=HERITAGE[d.id]
 if world.cache.has(heritage[0]):
  var xx=float(d.x)+11.0;var zz=float(d.z)-10.0
  var center=Map.world_point(xx,zz)-root.position
  var b=StaticBody3D.new();b.name="HeritageMonument";b.position=center+Vector3.UP*heritage[1].y*.5;b.rotation.y=heritage[2];root.add_child(b)
  var model=world.visual(heritage[0],heritage[1]);b.add_child(model)
  var sh=BoxShape3D.new();sh.size=heritage[1];var col=CollisionShape3D.new();col.shape=sh;b.add_child(col)
 # One grounded heritage work area on the opposite side from the primary
 # monument and outside the active puzzle radius. Geometry is local and
 # removed with the streamed site, including its support collision.
 var story_names={"signal_vault":"COIL SERVICE","echo_silo":"SIGNAL RECORDS","glass_grove":"BOTANICAL NOTES","moon_archive":"NIGHT SCRIBES","ash_observatory":"APERTURE RECORDS","hollow_cairn":"KEEPER'S RECORD"}
 var center:Vector2=world.field_art.HISTORIC_STATIONS[d.id]
 var low=INF;var high=-INF
 for dx in [-1.55,0.,1.55]:
  for dz in [-.88,0.,.88]:
   var yy=Map.height(d.x+center.x+dx,d.z+center.y+dz)-root.position.y;low=minf(low,yy);high=maxf(high,yy)
 if high-low<1.25:
  var top=high+.12;var height0=maxf(.24,top-low+.15)
  var pad=StaticBody3D.new();pad.name="HeritageWorkFoundation";pad.position=Vector3(center.x,top-height0*.5,center.y);root.add_child(pad)
  var box=BoxMesh.new();box.size=Vector3(3.1,height0,1.76)
  var skin=world._mat(Color.WHITE,.88,.04)
  var tex="res://assets/textures/p12b/"+("cobblestone_floor_04" if d.region==0 else "red_sandstone_pavement" if d.region==1 else "large_sandstone_blocks")+"/"
  skin.albedo_texture=load(tex+"Diffuse.jpg");skin.normal_enabled=true;skin.normal_texture=load(tex+"nor_gl.jpg");skin.roughness_texture=load(tex+"Rough.jpg");skin.uv1_triplanar=true;skin.uv1_scale=Vector3(.35,.35,.35)
  _mesh(pad,box,Vector3.ZERO,skin);var col=CollisionShape3D.new();var sh=BoxShape3D.new();sh.size=box.size;col.shape=sh;pad.add_child(col)
  var at=Vector3(center.x,top,center.y)
  if d.id in ["signal_vault","ash_observatory"]:world.field_art.workbench(root,at,PI*.5)
  else:world.field_art.desk(root,at,"survey" if d.id=="echo_silo" else "archive",0.)
  _label(root,at+Vector3.UP*1.7,story_names[d.id],c)
 sites[d.id]={"root":root,"label":label,"targets":targets,"status":status}
func _physics_process(dt:float)->void:
 time+=dt
 if not frontier.active:
  for s in sites.values():s.root.queue_free()
  sites.clear();trials.clear();return
 for d in Map.POIS:
  if d.kind!="anomaly":continue
  var at=Map.world_point(d.x,d.z);var dist=_flat(player.position,at)
  if not sites.has(d.id) and dist<42 and frontier.chunk_roots.has(Map.tile_at(at)) and world.cache.has(HERITAGE[d.id][0]):_build(d)
  if not sites.has(d.id):continue
  if dist>53:
   sites[d.id].root.queue_free();sites.erase(d.id);trials.erase(d.id);continue
  var s=sites[d.id]
  if not trials.has(d.id):trials[d.id]={"progress":0,"started":false,"hold":0.0,"last_pulse":-1}
  if frontier.profile.anomalies.has(d.id):s.label.text=d.name+" / REVEALED";s.status.albedo_color=Color(.28,1,.67);continue
  var t=trials[d.id]
  if d.trial=="pulse":
   var green=_green(d);s.status.albedo_color=Color(.28,1,.67) if green else Color(.9,.28,.12)
   s.status.emission=s.status.albedo_color
   s.label.text=d.name+"\n"+("SYNC NOW" if green else "WAIT FOR GREEN")+"  %d/3"%t.progress
  elif d.trial=="sequence":s.label.text=d.name+"\nDAWN → ZENITH → DUSK  %d/3"%t.progress
  else:
   var halo=s.root.get_node("Resonance")
   var phase=time*.38
   var offset=Vector3(cos(phase)*2.8,0,sin(phase)*2.8)
   offset.y=Map.height(d.x+offset.x,d.z+offset.z)-at.y+.13;halo.position=offset
   if t.started:
    if dist>12:t.started=false;t.hold=0.0;abandoned+=1
    elif _flat(player.position,s.root.position+offset)<2.0:t.hold+=dt
    else:t.hold=maxf(0,t.hold-dt*.7)
    if t.hold>=6.0:_finish(d);continue
   s.label.text=d.name+"\n"+("FOLLOW THE RING  %d%%"%int(t.hold/6.0*100.0) if t.started else "APPROACH / ATTUNE")
func _green(d:Dictionary)->bool:return fposmod(time+float(d.region)*.66,3.4)<1.0
func interaction()->String:
 target_id="";target_index=-1
 if not frontier.active:return ""
 var best=4.0;var cam=player.camera
 for d in Map.POIS:
  if d.kind!="anomaly" or not sites.has(d.id) or not trials.has(d.id):continue
  var s=sites[d.id]
  if d.trial=="hold" and trials[d.id].started and not frontier.profile.anomalies.has(d.id):continue
  for idx in range(s.targets.size()):
   var info=s.targets[idx];var point:Vector3=s.root.position+info.point
   var vec=point-cam.global_position;var dist=vec.length()
   if dist>=best or dist<.01 or (-cam.global_basis.z).dot(vec.normalized())<.50:continue
   var excludes:Array[RID]=[player.get_rid()]
   if is_instance_valid(info.body):excludes.append(info.body.get_rid())
   if not world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position,point,1,excludes)).is_empty():continue
   best=dist;target_id=d.id;target_index=idx
 if target_id.is_empty():return ""
 if frontier.profile.anomalies.has(target_id):return "READ ANCIENT RECORD"
 var d=_def(target_id)
 return "ATTUNE / FOLLOW RING" if d.trial=="hold" else "TOUCH SYMBOL" if d.trial=="sequence" else "SYNC PULSE"
func _def(id:String)->Dictionary:
 for d in Map.POIS:
  if d.id==id:return d
 return {}
func interact()->bool:
 if interaction().is_empty():return false
 var d=_def(target_id);var t=trials[target_id]
 if frontier.profile.anomalies.has(d.id):transmission.emit(LORE[d.id][0],LORE[d.id][1]);return true
 if d.trial=="hold":
  t.started=true;t.hold=0.0;information.emit("FOLLOW THE MOVING RING / KEEP RESONANCE");return true
 if d.trial=="pulse":
  var cycle=floori((time+float(d.region)*.66)/3.4)
  if not _green(d):mistimed+=1;t.progress=maxi(0,t.progress-1);information.emit("OUT OF PHASE / WAIT FOR GREEN");return true
  if cycle==t.last_pulse:information.emit("AWAIT NEXT PULSE");return true
  t.last_pulse=cycle;t.progress+=1
 else:
  var order=[1,2,0] if d.region==0 else [2,0,1]
  if target_index!=order[t.progress]:t.progress=0;mistimed+=1;information.emit("CIPHER RESET / DAWN → ZENITH → DUSK");return true
  t.progress+=1
 if t.progress==3:_finish(d)
 else:information.emit("RESONANCE %d / 3"%t.progress)
 return true
func _finish(d:Dictionary)->void:
 if not frontier.profile.complete_anomaly(d.id,frontier.persistent):
  trials.erase(d.id);information.emit("RECORD NOT SAVED");return
 successes+=1
 information.emit("REVEALED / "+LORE[d.id][2])
 transmission.emit(LORE[d.id][0],LORE[d.id][1])
 player.power_fx.burst(sites[d.id].root.position+Vector3.UP*1.4,Map.REGIONS[d.region].color,3.5,32)
