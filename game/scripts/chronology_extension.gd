extends RefCounted
## Three cultures with authored routes and three different physical mechanisms.
## The shared seam manages entry/exit, save and player input; the actual trials
## do not reuse the seals-and-guardian loop.
const D=preload("res://scripts/chronology_data.gd")
const L=preload("res://scripts/chronology_landscape.gd")
var r:Node3D
var nodes:Array[Dictionary]=[]
var bridges:Array[Node3D]=[]
var bridge_ready:Dictionary={}
var bridge_motion:Dictionary={}
var receiver:Node3D
var reward_point:=Vector3.ZERO
var receiver_label:Label3D
var selected:=-1
var scan:=-1
var scan_time:=0.0
var wind_phase:=0.0
var gusts:=0
var failures:=0
var current_ticks:=0
var circuit:Dictionary={}
var current_cd:=0.0
var gate:Node3D
var metal:Material
var ivory:Material
var glow:Material
var light:Material
var success_mat:Material
var ready:=false
func setup(owner0:Node3D)->void:r=owner0
func reset()->void:
 nodes.clear();bridges.clear();bridge_ready.clear();bridge_motion.clear();circuit.clear();receiver=null;receiver_label=null;gate=null;selected=-1;scan=-1;scan_time=0;wind_phase=0;gusts=0;failures=0;current_ticks=0;current_cd=0;ready=false
func local(v:Vector2,y:float=0.0)->Vector3:return L.point(r.realm.id,Vector3(v.x,y,v.y))
func skin(c:Color,rough:float,metallic:float,tex:String)->StandardMaterial3D:
 var m=r._mat(c,rough,metallic)
 if ResourceLoader.exists(tex):m.albedo_texture=load(tex);m.uv1_triplanar=true;m.uv1_scale=Vector3(.45,.45,.45)
 return m
func ring(p:Vector3,rad:float,mat:Material,vertical:bool=false)->MeshInstance3D:
 var m=TorusMesh.new();m.inner_radius=rad*.91;m.outer_radius=rad;m.rings=32;m.ring_segments=8
 var n:MeshInstance3D=r._mesh(r.realm_root,m,p,mat)
 if vertical:n.rotation.x=PI*.5
 return n
func beam(parent:Node3D,a:Vector3,b:Vector3,mat:Material,width:float=.09)->Node3D:
 var diff=b-a
 var n:Node3D=r._box(parent,(a+b)*.5,Vector3(width,width,diff.length()),mat,false)
 n.basis=Basis.looking_at(diff.normalized(),Vector3.UP if absf(diff.normalized().dot(Vector3.UP))<.98 else Vector3.RIGHT)
 return n
func build(incremental:bool=false)->void:
 reset()
 var c:Color=r.realm.color
 metal=skin(c.darkened(.62),.55,.52,"res://assets/textures/frontier_architecture/rusty_metal_sheet_Diffuse.jpg")
 ivory=skin(Color(.83,.76,.58) if r.realm.id=="mirage" else Color(.66,.78,.83),.78,.10,"res://assets/textures/frontier_architecture/rock_wall_08_Diffuse.jpg")
 # Real culture-specific surface materials, normal and roughness maps.
 var key="seaworn_sandstone_brick" if r.realm.id=="tide" else "large_sandstone_blocks" if r.realm.id=="mirage" else "marble_cliff_01"
 var path="res://assets/textures/p12b/"+key+"/"
 ivory.albedo_color=Color.WHITE;ivory.albedo_texture=load(path+"Diffuse.jpg");ivory.normal_enabled=true;ivory.normal_texture=load(path+"nor_gl.jpg");ivory.roughness_texture=load(path+"Rough.jpg")
 glow=r._mat(c,.24,.30,1.3)
 light=r._mat(Color(.95,.75,.34),.38,.18,.65)
 success_mat=r._mat(Color(.35,1,.67),.30,.2,1.35)
 match r.realm.id:
  "tide":await build_tide(incremental)
  "mirage":await build_mirage(incremental)
  "astral":await build_astral(incremental)
 if incremental and (not is_instance_valid(r) or not await r._yield_build()):return
 var t=D.terminal(r.realm.id)
 var p=local(t)
 # Central archive: a genuine solid foundation, two distinct ring layers
 # and a readable interaction point rather than a floating pickup.
 r._box(r.realm_root,p+Vector3.UP*.25,Vector3(6,.5,4.8),ivory,true)
 receiver=r._column(r.realm_root,p+Vector3.UP*.5,.75,1.5,metal,10)
 reward_point=r.ORIGIN+p+Vector3.UP*2.2
 ring(p+Vector3.UP*2.45,1.18,glow,true)
 ring(p+Vector3.UP*2.45,1.75,metal,true)
 receiver_label=r._label(r.realm_root,p+Vector3.UP*4.3,"ARCHIVE LOCKED",r.realm.color,30)
 if r.claimed:
  for i in range(nodes.size()):complete(i)
  ready=true
  if is_instance_valid(gate):gate.queue_free();gate=null
 # Inhabitants retain imported rigs and visible speech; no hostile king cloned
 # merely to give the new areas an identical fight.
 if incremental and (not is_instance_valid(r) or not await r._yield_build()):return
 r.witness=r._spawn("civilian","civilian",r.realm.witness,r.realm.witness_name,Vector3(-5,0,8),1.65,75.,2.,1.,0.,.7)

func scenery(slug:String,p:Vector3,size0:Vector3,yaw:float=0.0)->Node3D:
 var art:Node3D=r.world.visual(slug,size0)
 art.position=p;art.rotation.y=yaw;r.realm_root.add_child(art)
 return art
func roofed_gallery(center:Vector2,width:float,length0:float,material:Material)->void:
 var profile=L.gallery_profile(r.realm.id,center,width,length0)
 var y:float=profile.floor;var low:float=profile.low-.18
 # Matched native floor, all terrain triangles conservatively below it.
 var floor_body=r._box(r.realm_root,Vector3(center.x,(low+y)*.5,center.y),Vector3(width,y-low,length0),ivory,true)
 floor_body.name="SurveyedGalleryFloor"
 floor_body.set_meta("gallery_floor",{"center":center,"width":width,"length":length0,"top":y})
 var e:Dictionary=profile.entry
 if not e.is_empty():
  var from=Vector3(e.edge.x,y,e.edge.y)
  var to=from+Vector3(e.direction.x*e.reach,e.end-y,e.direction.y*e.reach)
  var vz=(to-from).normalized();var vx=Vector3.UP.cross(vz).normalized();var vy=vz.cross(vx).normalized()
  var ramp=r._box(r.realm_root,(from+to)*.5-vy*.10,Vector3(1.5,.20,from.distance_to(to)),ivory,true)
  ramp.basis=Basis(vx,vy,vz);ramp.name="SurveyedGalleryRamp"
  ramp.set_meta("gallery_ramp",{"from":from,"to":to,"grade":e.grade,"lip":e.lip})
 for side in [-1,1]:
  for j in range(4):
   var z=center.y-length0*.5+1.1+j*(length0-2.2)/3.
   r._column(r.realm_root,Vector3(center.x+side*(width*.5-.8),y,z),.52,4.2,material,12)
  r._box(r.realm_root,Vector3(center.x+side*(width*.5-.35),y+4.45,center.y),Vector3(.6,.85,length0),metal,true)
 r._box(r.realm_root,Vector3(center.x,y+4.18,center.y),Vector3(width,.40,length0),ivory,true)
 r._box(r.realm_root,Vector3(center.x,y+4.63,center.y),Vector3(width*.73,.44,length0*.96),material,true)
 r.world.field_art.realm_gallery(r.realm_root,r.realm.id,center,y)
func build_tide(incremental:bool=false)->void:
 var water=ShaderMaterial.new();water.shader=preload("res://assets/shaders/tide_archive_water.gdshader")
 for i in range(2):
  var z=[31.,60.][i]
  var w=PlaneMesh.new();w.size=Vector2(79.5,12)
  r._mesh(r.realm_root,w,Vector3(0,-.80,z),water)
  # The real deck starts below the water and rises under the sluice mechanism.
  # Canal walls on both banks and deck support retain collision; no teleport.
  var x=[-6.,7.][i]
  var deck=Node3D.new();deck.name="LockBridge"+str(i);r.realm_root.add_child(deck)
  var deck_wood=r._mat(Color.WHITE,.75,.0)
  deck_wood.albedo_texture=load("res://assets/textures/p12b/weathered_planks/Diffuse.jpg");deck_wood.normal_enabled=true;deck_wood.normal_texture=load("res://assets/textures/p12b/weathered_planks/nor_gl.jpg");deck_wood.roughness_texture=load("res://assets/textures/p12b/weathered_planks/Rough.jpg");deck_wood.uv1_triplanar=true;deck_wood.uv1_scale=Vector3(.55,.55,.55)
  r._box(deck,Vector3(x,-.17,z),Vector3(5.4,.34,15.),deck_wood,true)
  for k in [-1,1]:
   r._box(deck,Vector3(x+k*2.65,.58,z),Vector3(.24,1.12,15),ivory,true)
   for j in range(6):
    r._column(deck,Vector3(x+k*2.55,0,z-6.5+j*2.6),.17,1.1,metal,8)
  deck.position.y=-3.0
  for b in deck.get_children():
   if b is StaticBody3D:b.collision_layer=0
  bridges.append(deck)
  # Vertical sluice towers surround the canal without narrowing the central walk.
  for side in [-1,1]:
   for j in range(4):
    var px=side*(17.+5.3*j)
    r._column(r.realm_root,Vector3(px,0,z-7.7),.8,4.8+j*.4,ivory,12)
    r.dressing.place(r.realm_root,r.realm.id,"weathered_boulder",Vector3(px,0,z+8.7),2.0+j*.25,j*.6,true)
   r.dressing.pipe_riser(r.realm_root,r.realm.id,Vector3(side*24,0,z-10),0)
  var site=local(r.realm.sites[i])
  var post=r._column(r.realm_root,site,.66,1.45,metal,12)
  var wheel=ring(site+Vector3.UP*1.65,.85,light,true)
  for k in range(4):
   var a=k*TAU/4.0
   beam(wheel,Vector3.ZERO,Vector3(cos(a)*.73,0,sin(a)*.73),light,.075)
  var label=r._label(r.realm_root,site+Vector3.UP*3.0,"LOCK "+str(i+1)+" / CLOSED",r.realm.color,27)
  nodes.append({"point":r.ORIGIN+site+Vector3.UP*1.55,"body":post,"art":wheel,"label":label,"i":i})
  # Canal side railing at the boundary prevents dropping around the bridge.
  for side in [-1,1]:
   r._box(r.realm_root,Vector3(side*39.4,.3,z),Vector3(.8,4.8,15.4),metal,true)
  for bank in [-1,1]:r._label(r.realm_root,local(Vector2(34,z+bank*8.),2.4),"RESCUE RAMP",r.realm.color,22)
  if incremental and (not is_instance_valid(r) or not await r._yield_build()):return
 # Flooded docks, grounded ship silhouette and a coastal beacon create
 # an immediately distinguishable skyline. These are outside the playable boundary.
 scenery("cargo-container-ship",Vector3(-54,-2.8,49),Vector3(13,12,46),-.13)
 scenery("red-lighthouse",Vector3(48,9,77),Vector3(6,19,6),0)
 for side in [-1,1]:
  roofed_gallery(Vector2(side*29,43),9.,11.,metal)
  if incremental and (not is_instance_valid(r) or not await r._yield_build()):return
  for j in range(3):
   var p=local(Vector2(side*31,12.+j*3.5))
   scenery("harbor-mooring-bollard",p+Vector3.UP*.6,Vector3(1.15,1.2,.85),j*.4)
 # Historical archive pieces and quay-like colonnade define the destination.
 for side in [-1,1]:
  for j in range(4):
   var p=local(Vector2(side*(7.+j*4.),80.))
   r._column(r.realm_root,p,.65,6.2+j*.35,ivory,10)
   r.dressing.place(r.realm_root,r.realm.id,"power_console",p+Vector3(1,0,2.5),1.2,0,true,false)
 for side in [-1,1]:
  for j in range(4):
   var x=side*(5.8+j*4.0)
   var at=local(Vector2(x,88))
   r._column(r.realm_root,at,.76,6.8-at.y,ivory,12)
 # Lintel supported by both colonnades, central archive access stays open.
 r._box(r.realm_root,Vector3(0,7.1,88),Vector3(42,.6,2.8),ivory,true)

func build_mirage(incremental:bool=false)->void:
 # Angled library wings and stone colonnades surround courtyards.
 # Each lens beam is physically oriented toward a visible receiver.
 for i in range(3):
  var q:Vector2=r.realm.sites[i]
  var p=local(q)
  var body=r._column(r.realm_root,p,.78,1.3,ivory,10)
  var swivel=Node3D.new();swivel.position=p+Vector3.UP*1.8;r.realm_root.add_child(swivel)
  var disk=CylinderMesh.new();disk.top_radius=.74;disk.bottom_radius=.74;disk.height=.10;disk.radial_segments=32
  var pane:MeshInstance3D=r._mesh(swivel,disk,Vector3.ZERO,glow);pane.rotation.x=PI*.5
  var frame=TorusMesh.new();frame.inner_radius=.73;frame.outer_radius=.86;frame.rings=32;frame.ring_segments=8
  var f:MeshInstance3D=r._mesh(swivel,frame,Vector3.ZERO,metal);f.rotation.x=PI*.5
  var dest=local(Vector2(q.x+(-1 if q.x>0 else 1)*9.,q.y+4.5),1.8)
  var rx=r._column(r.realm_root,dest-Vector3.UP*1.8,.60,1.4,metal,8)
  var receiver_ring=ring(dest,.74,light,true)
  var label=r._label(r.realm_root,p+Vector3.UP*3.4,"LENS "+str(i+1)+" / TURN TO RECEIVER",r.realm.color,25)
  var a=p+Vector3.UP*1.8
  var actual=beam(r.realm_root,a,a+Vector3(0,0,5),glow,.11)
  var target_dir=(dest-a).normalized()
  nodes.append({"point":r.ORIGIN+a,"body":body,"art":swivel,"label":label,"beam":actual,"receiver_ring":receiver_ring,"dst":dest,"dir":target_dir,"step":0,"goal":[2,1,3][i]})
  set_lens(i,0)
  for side in [-1,1]:
   for j in range(3):
    var col=local(Vector2(side*(29.+j*3.1),q.y-6.+j*4.2))
    r._column(r.realm_root,col,.62,5.5+float(j)*1.2,ivory,12)
    # The old transverse walls crossed the raised gallery approach.
    # Move the SAME native visual+solid mesh into an aligned outer
    # perimeter buttress row. No collision flags are disabled.
    r.dressing.place(r.realm_root,r.realm.id,"fort_wall",Vector3(side*42.3,0,q.y+float(j)*6.8),4.2,0,true)
  r.dressing.place(r.realm_root,r.realm.id,"weathered_boulder",Vector3(q.x*1.65,0,q.y+8),3.3,.8*i,true)
  if incremental and (not is_instance_valid(r) or not await r._yield_build()):return
 # Roofed wings, actual colonnades and ancient carved stone markers rather
 # than an empty, repeated arena. Side architecture frames the active lenses.
 for side in [-1,1]:
  for z in [13.,35.,59.,78.]:
   roofed_gallery(Vector2(side*33,z),9,10.8,ivory)
   if incremental and (not is_instance_valid(r) or not await r._yield_build()):return
  scenery("ancient-egyptian-obelisk",Vector3(side*47,9,68),Vector3(4.2,18,4.2),.25*side)
  scenery("ancient-ruins",Vector3(side*49,4.5,96),Vector3(13,10,18),.4*side)
 # Real chamber door: a visible collision slab in a portal. Side passages
 # remain open but the archive cannot be claimed without all aligned mirrors.
 var y=L.height(r.realm.id,0,86)
 gate=r._box(r.realm_root,Vector3(0,y+2.4,86),Vector3(5.0,4.8,.65),metal,true)
 for side in [-1,1]:
  r.dressing.place(r.realm_root,r.realm.id,"fort_tower",Vector3(side*10,0,89),8.,0,true)
  r._box(r.realm_root,Vector3(side*8.2,y+2.8,86),Vector3(11.4,5.6,1.1),ivory,true)
 r._box(r.realm_root,Vector3(0,y+5.5,86),Vector3(28,.7,2.2),ivory,true)
 for j in range(5):
  ring(Vector3(0,10.+j*.55,100),2.6+j*.75,glow,true)
func set_lens(i:int,step:int)->void:
 var n=nodes[i];n.step=posmod(step,4)
 var a:Vector3=n.point-r.ORIGIN
 var dst:Vector3=n.dst
 var good=n.step==n.goal
 var ang=float(n.step-n.goal)*PI*.5
 var direction:Vector3=n.dir.rotated(Vector3.UP,ang)
 var b=dst if good else a+direction*6.0
 n.art.look_at(r.realm_root.to_global(b),Vector3.UP)
 var beam_node:Node3D=n.beam
 beam_node.position=(a+b)*.5;beam_node.scale.z=a.distance_to(b)/5.0
 beam_node.look_at(r.realm_root.to_global(b),Vector3.UP)
 n.label.text="LENS "+str(i+1)+(" / ALIGNED" if good else " / REORIENT")
 n.beam.get_child(0).material_override=success_mat if good else glow
 n.receiver_ring.material_override=success_mat if good else light
 if good:circuit[i]=true
 else:circuit.erase(i)
 if circuit.size()==nodes.size() and nodes.size()==3:
  if is_instance_valid(gate):gate.queue_free();gate=null
  ready=true
 else:ready=false

func build_astral(incremental:bool=false)->void:
 # Gradual uphill terrain is authored by the native mesh, with surveyed
 # star stations and low stone windbreaks at protected clearings.
 for i in range(3):
  var q:Vector2=r.realm.sites[i]
  var p=local(q)
  var post=r._column(r.realm_root,p,.63,1.7,metal,10)
  var art=ring(p+Vector3.UP*2.4,1.30,glow,true)
  var base=ring(p+Vector3.UP*.08,3.2,light,false)
  var label=r._label(r.realm_root,p+Vector3.UP*4.0,"STAR "+str(i+1)+" / UNCALIBRATED",r.realm.color,25)
  nodes.append({"point":r.ORIGIN+p+Vector3.UP*1.8,"body":post,"art":art,"label":label,"base":base})
  for side in [-1,1]:
   var x=side*13.0
   var at=local(Vector2(x,q.y))
   r.dressing.place(r.realm_root,r.realm.id,"weathered_boulder",Vector3(x,0,q.y),4.8,.9*i,true)
   r._box(r.realm_root,at+Vector3.UP*.8,Vector3(3.4,1.6,5.4),ivory,true)
   r.dressing.place(r.realm_root,r.realm.id,"power_console",at+Vector3(0,0,-3.6),1.1,0,true,false)
  for j in range(3):
   var at=local(Vector2((-1 if j%2==0 else 1)*(20.+j*4.),q.y-8+j*5))
   r.dressing.place(r.realm_root,r.realm.id,"weathered_boulder",at,5.4+j*1.4,.6*j,true,false)
  if incremental and (not is_instance_valid(r) or not await r._yield_build()):return
 # Snow line observatory installations, actual shelters and instrument wings.
 for side in [-1,1]:
  roofed_gallery(Vector2(side*22,38),8.,10.5,metal)
  roofed_gallery(Vector2(side*22,89),8.,11.5,metal)
  if incremental and (not is_instance_valid(r) or not await r._yield_build()):return
  var at=local(Vector2(side*26,102))
  scenery("satellite-dish-antenna",at+Vector3.UP*3.2,Vector3(6.8,6.4,7.4),side*.8)
  scenery("satellite-dish-antenna",Vector3(side*44,18,106),Vector3(14,11,12),side*.4)
 var p=local(Vector2(0,109))
 var observatory=Node3D.new();observatory.position=p+Vector3.UP*7;r.realm_root.add_child(observatory)
 for j in range(3):
  var tor=TorusMesh.new();tor.inner_radius=3.5+j*.9;tor.outer_radius=3.75+j*.9;tor.rings=48;tor.ring_segments=9
  var a:MeshInstance3D=r._mesh(observatory,tor,Vector3.ZERO,metal if j%2==0 else glow);a.rotation=Vector3(.6+j*.55,j*.8,1.1*j)
 for side in [-1,1]:
  r._column(r.realm_root,local(Vector2(side*7,107)),.85,7.,ivory,10)
func complete(i:int)->void:
 if i<0 or i>=nodes.size():return
 var n=nodes[i]
 circuit[i]=true
 match r.realm.id:
  "tide":
   var deck=bridges[i];deck.position.y=0.0;deck.visible=true
   for child in deck.get_children():
    if child is StaticBody3D:child.collision_layer=1
   bridge_ready[i]=true;n.art.rotation.z=PI*.5;n.label.text="LOCK "+str(i+1)+" / OPEN"
  "mirage":set_lens(i,n.goal)
  "astral":
   n.art.material_override=success_mat;n.base.material_override=success_mat;n.label.text="STAR "+str(i+1)+" / FIXED"
 ready=circuit.size()==nodes.size()
 if ready and is_instance_valid(receiver_label):receiver_label.text="ARCHIVE / RECLAIM TRUTH"

func interaction()->String:
 selected=-1
 for i in range(nodes.size()):
  var n=nodes[i]
  if r.realm.id!="mirage" and circuit.has(i):continue
  if r.realm.id=="tide" and bridge_motion.has(i):continue
  if ready and r.claimed:break
  if r._visible(n.point,n.body):
   selected=i
   if r.realm.id=="tide":return "TURN LOCK WHEEL"
   if r.realm.id=="mirage":return "TURN PRISM LENS"
   return "CALIBRATE STAR" if scan!=i else "HOLD POSITION / CALIBRATING"
 if not r.claimed and r._visible(reward_point,receiver):
  selected=nodes.size()
  return "RECLAIM "+r.realm.reward.split(" / ")[0] if ready else "READ SEALED ARCHIVE"
 return ""
func interact()->bool:
 if selected<0:return false
 if selected==nodes.size():
  if not ready:r.information.emit("ARCHIVE REQUIRES EVERY LOCAL MECHANISM");return true
  if not r.claimed and r.frontier.profile.complete_realm(r.realm.id,r.frontier.persistent):
   r.claimed=true;receiver_label.text="TRUTH RESTORED";r.information.emit("RECLAIMED / "+r.realm.reward)
   r.transmission.emit(r.realm.witness_name, r.TESTIMONIES[r.realm.id])
   r.player.power_fx.burst(reward_point,r.realm.color,3.4,28)
  return true
 match r.realm.id:
  "tide":
   if selected==1 and not bridge_ready.has(0):r.information.emit("OPEN THE LOWER LOCK FIRST");return true
   bridge_motion[selected]=0.0;nodes[selected].label.text="LOCK "+str(selected+1)+" / RAISING";r.information.emit("LOCK PRESSURE RELEASED / BRIDGE RISING")
  "mirage":
   if ready:r.information.emit("CONVERGENCE FIXED / THE ARCHIVE IS OPEN");return true
   set_lens(selected,nodes[selected].step+1)
   if ready:receiver_label.text="ARCHIVE / RECLAIM TRUTH"
   r.information.emit("LENSES ALIGNED %d / 3"%circuit.size())
  "astral":
   if selected!=circuit.size():r.information.emit("FOLLOW THE STAR STATIONS IN ASCENDING ORDER");return true
   if scan!=selected:scan=selected;scan_time=0.;r.information.emit("STAY NEAR THE PILLAR UNTIL FIXED")
 return true
func tick(dt:float,pos:Vector3)->void:
 var danger=false
 var msg=""
 current_cd=maxf(0.,current_cd-dt)
 r.player.realm_flow=Vector2.ZERO
 match r.realm.id:
  "tide":
   for i in bridge_motion.keys():
    var f=minf(1.,float(bridge_motion[i])+dt/1.45)
    bridge_motion[i]=f;bridges[i].position.y=lerpf(-3.,0.,smoothstep(0.,1.,f))
    nodes[i].art.rotate_z(dt*2.5)
    if f>=1.:
     complete(i);bridge_motion.erase(i);r.information.emit("BRIDGE LOCKED IN PLACE / CROSS NOW")
   var dist=minf(absf(pos.z-31.),absf(pos.z-60.))
   if dist<5.2 and pos.y<-.48:
    danger=true;msg="FLOOD CURRENT / RETURN TO THE BANK";current_ticks+=1
    r.player.realm_flow=Vector2(2.45*(.35 if r.frontier.profile.has_realm_tool("sounding_coil") else 1.0),0.)
  "mirage":
   var phase=fposmod(r.clock,11.0)
   var exposed=absf(pos.x)>10 and absf(pos.x)<30 and pos.z>12 and pos.z<81
   danger=phase>7.0 and exposed and L.corridor(r.realm.id,pos.x,pos.z)>4.1
   if danger:msg="SCORCHING REFLECTION / SEEK STONE PATH"
  "astral":
   wind_phase=fposmod(r.clock,8.5)
   var exposed=pos.z>17 and pos.z<100 and absf(pos.x)<11 and pos.y<L.height(r.realm.id,pos.x,pos.z)+2.0
   var sheltered=false
   for n in nodes:
    if Vector2(pos.x,pos.z).distance_to(Vector2(n.point.x-r.ORIGIN.x,n.point.z-r.ORIGIN.z))<3.9:sheltered=true
   if wind_phase>5.2 and exposed and not sheltered:
    gusts+=1;msg="CROSSWIND / BRACE OR SHELTER"
    # Player acceleration competes with this real capped velocity impulse.
    r.player.realm_flow=Vector2((1.55*sin(r.clock*.65)+.55)*(.35 if r.frontier.profile.has_realm_tool("ridge_harness") else 1.0),0.)
   if scan>=0:
    var n=nodes[scan]
    if Vector2(pos.x,pos.z).distance_to(Vector2(n.point.x-r.ORIGIN.x,n.point.z-r.ORIGIN.z))>3.9:
     n.label.text="STAR "+str(scan+1)+" / RESTART";scan=-1;scan_time=0.;failures+=1
    else:
     scan_time+=dt;n.label.text="CALIBRATING "+str(int(minf(scan_time/3.2,1.)*100.))+"%"
     if scan_time>=3.2:
      complete(scan);scan=-1;scan_time=0.;r.information.emit("STAR FIXED")
   danger=wind_phase>7.1 and exposed and absf(pos.x)>7.3
 if danger and current_cd<=0.:
  current_cd=1.0;r.hazard_hits+=1
  r.frontier.take_damage(10.0,"TIDE CURRENT" if r.realm.id=="tide" else "SUN MIRAGE" if r.realm.id=="mirage" else "ASTRAL WIND")
 r.frontier.danger_label=msg
 r.status_text="%s  •  %d/%d %s  •  %s"%[r.realm.name,circuit.size(),nodes.size(),"LOCKS" if r.realm.id=="tide" else "LENSES" if r.realm.id=="mirage" else "STARS","TRUTH RESTORED" if r.claimed else "ARCHIVE OPEN" if ready else "RESTORE MECHANISMS"]
