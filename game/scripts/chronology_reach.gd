extends Node3D
## Accord Reach: actual adjacent terrain, not a map of teleport destinations.
## All coordinates are metre-space shared with Breakwater and the Frontier.
const Map = preload("res://scripts/frontier_map.gd")
const Data = preload("res://scripts/chronology_data.gd")
const Land = preload("res://scripts/chronology_landscape.gd")
const X0 := 76.0
const X1 := 556.0
const Z0 := 640.0
const Z1 := 1380.0
const ROW_Z := [700.0,940.0,1180.0]
const COL_X := [156.0,316.0,476.0]
const SIDEROADS := [82.0,236.0,396.0,550.0]
var ready_ground := false
var surface: StaticBody3D
var surfaces:Array[StaticBody3D]=[]
var started:=false
var xs:Array[float]=[]
var zs:Array[float]=[]
var terrain_jobs:Array[Vector2i]=[]
var ground_material:StandardMaterial3D
var max_slice_us:=0
var total_build_us:=0
const PATCH:=24
var frontier: Node
var world:Node3D
var player:CharacterBody3D
var active:=true
const Actor=preload("res://scripts/rift_actor.gd")
var residents:Dictionary={}
var resident_defs:Array[Dictionary]=[]
var resident_loads:Dictionary={}
var resident_resources:Dictionary={}
var selected_resident:=""
var market:Node3D
var peak_residents:=0
var dialogue_count:=0
var gate_markers: Array[Node3D] = []
var waystations: Array[Node3D] = []
var fence_material: StandardMaterial3D
var paths := 0
var terrain_faces := 0
static func contains(p:Vector3)->bool:
 return p.x>=X0 and p.x<=X1 and p.z>=Z0 and p.z<=Z1
static func at_index(i:int)->Vector3:
 return Vector3(COL_X[i%3],0,ROW_Z[i/3])
static func ground_height(x:float,z:float)->float:
 # Exact original seam sample only where it contributes; all distant
 # patches avoid the more expensive historical terrain equation.
 var blend=smoothstep(Z0,Z0+36.0,z)
 var minor=.24*sin((x-X0)*.046)*sin((z-Z0)*.04)*smoothstep(Z0+36.,Z0+57.,z)
 for row in ROW_Z:
  var dz=absf(z-row)
  if dz>=10.0:continue
  for col in COL_X:
   if absf(x-col)<58.0:minor*=smoothstep(3.5,10.,dz);break
 if z>=Z0+36.0:return minor
 return lerpf(Map.height(x,Z0),minor,blend)
static func plot_contains(x:float,z:float)->bool:
 for d in Data.ALL_REALMS:
  var a=Data.gate_pos(d);var e=Data.extent(d.id)
  if x>a.x-e.x and x<a.x+e.x and z>a.z-3.0 and z<a.z+e.y:return true
 return false
static func path_distance(x:float,z:float)->float:
 var dist=INF
 for lane in SIDEROADS:dist=minf(dist,absf(x-lane))
 for row in ROW_Z:dist=minf(dist,absf(z-(row-20.0)))
 if z<ROW_Z[0]-20.0:
  for x0 in COL_X:dist=minf(dist,absf(x-x0))
 for d in Data.ALL_REALMS:
  var a=Data.gate_pos(d)
  if z>=a.z-20.0 and z<a.z+1.0:dist=minf(dist,absf(x-a.x))
 return dist
func _material(tint:Color, tex:String, rough:float=.84)->StandardMaterial3D:
 var m=StandardMaterial3D.new();m.albedo_color=tint;m.roughness=rough
 var path="res://assets/textures/frontiers/"+tex
 m.albedo_texture=load(path+"_Diffuse.jpg")
 m.normal_enabled=true;m.normal_texture=load(path+"_nor_gl.jpg");m.normal_scale=.6
 m.uv1_triplanar=true;m.uv1_scale=Vector3(.31,.31,.31)
 return m
func _surface_tint(x:float,z:float)->Color:
 var p=path_distance(x,z)
 var region=clampi(floori((x-X0)/160.0),0,2)
 var colors=[Color(.58,.66,.70),Color(.53,.64,.43),Color(.79,.58,.39)]
 var road=Color(.73,.69,.60)
 return road.lerp(colors[region],smoothstep(4.7,10.2,p))
func _prepare_terrain()->void:
 # 4m lattice with precise plot boundaries. Build small native collision
 # patches over successive physics frames before the player reaches the road.
 for i in range(121):xs.append(X0+4.0*i)
 for i in range(186):zs.append(Z0+4.0*i)
 for d in Data.ALL_REALMS:
  var a=Data.gate_pos(d);var e=Data.extent(d.id)
  for x in [a.x-e.x,a.x+e.x]:
   if not xs.has(x):xs.append(x)
  for z in [a.z-3.,a.z+e.y]:
   if not zs.has(z):zs.append(z)
 xs.sort();zs.sort()
 ground_material=_material(Color.WHITE,"gravel_ground_01")
 ground_material.vertex_color_use_as_albedo=true;ground_material.uv1_triplanar=false
 for j in range(0,zs.size()-1,PATCH):
  for i in range(0,xs.size()-1,PATCH):terrain_jobs.append(Vector2i(i,j))
 terrain_jobs.sort_custom(func(a:Vector2i,b:Vector2i):return a.y<b.y or (a.y==b.y and a.x<b.x))
func _mesh_patch(job:Vector2i)->void:
 var endx=mini(job.x+PATCH,xs.size()-1);var endz=mini(job.y+PATCH,zs.size()-1)
 var width=endx-job.x+1
 var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in range(job.y,endz+1):
  for i in range(job.x,endx+1):
   var x=xs[i];var z=zs[j]
   st.set_color(_surface_tint(x,z));st.set_uv(Vector2(x,z)*.20)
   st.add_vertex(Vector3(x,ground_height(x,z),z))
 var faces:=0
 for j in range(job.y,endz):
  for i in range(job.x,endx):
   if plot_contains((xs[i]+xs[i+1])*.5,(zs[j]+zs[j+1])*.5):continue
   var a=(j-job.y)*width+(i-job.x);var b=a+1;var c=a+width;var d=c+1
   for index in [a,b,c,b,d,c]:st.add_index(index)
   faces+=2
 if faces==0:return
 terrain_faces+=faces
 st.generate_normals();st.generate_tangents()
 var mesh=st.commit()
 var body=StaticBody3D.new();body.name="ReachTerrain_%d_%d"%[job.x,job.y];add_child(body);surfaces.append(body)
 if not is_instance_valid(surface):surface=body
 var instance=MeshInstance3D.new();instance.mesh=mesh;instance.material_override=ground_material;body.add_child(instance)
 var shape=CollisionShape3D.new();shape.shape=mesh.create_trimesh_shape();body.add_child(shape)
func build_forecourt_apron(gate_root:Node3D,d:Dictionary)->void:
 # Reach terrain intentionally excludes the realm plot from z=-3 onward.
 # The entrance sill only covers |x| <= 4.25. Join the two uncovered
 # exterior strips to the exact existing terrain edge before the interior
 # is built. No door, guard or interior collider is changed.
 var at=Data.gate_pos(d)
 var extent=Data.extent(String(d.id)).x
 if extent<=4.25 or not is_instance_valid(ground_material):return
 for side in [-1.,1.]:
  var x0=-extent if side<0 else 4.25
  var x1=-4.25 if side<0 else extent
  var nx=maxi(1,ceili((x1-x0)/4.0))
  var mesh:=SurfaceTool.new()
  mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
  for j in range(4):
   var z=-3.0+float(j)
   for i in range(nx+1):
    var x=lerpf(x0,x1,float(i)/float(nx))
    var wx=at.x+x
    var wz=at.z+z
    mesh.set_color(_surface_tint(wx,wz))
    mesh.set_uv(Vector2(wx,wz)*.20)
    mesh.add_vertex(Vector3(x,ground_height(wx,wz)-at.y,z))
  for j in range(3):
   for i in range(nx):
    var a=j*(nx+1)+i
    for v in [a,a+1,a+nx+1,a+1,a+nx+2,a+nx+1]:mesh.add_index(v)
  mesh.generate_normals();mesh.generate_tangents()
  var baked=mesh.commit()
  var body:=StaticBody3D.new()
  body.name="ForecourtApronLeft" if side<0 else "ForecourtApronRight"
  body.collision_layer=1;body.collision_mask=0
  body.set_meta("fortress_apron",String(d.id))
  gate_root.add_child(body)
  var visual:=MeshInstance3D.new();visual.mesh=baked;visual.material_override=ground_material
  body.add_child(visual)
  var collision:=CollisionShape3D.new();collision.shape=baked.create_trimesh_shape()
  body.add_child(collision)

func advance()->void:
 if ready_ground or not started:return
 var begin=Time.get_ticks_usec()
 if not terrain_jobs.is_empty():
  var job=terrain_jobs.pop_front();_mesh_patch(job)
 else:_build_roads()
 var elapsed=Time.get_ticks_usec()-begin
 max_slice_us=maxi(max_slice_us,elapsed);total_build_us+=elapsed
func _box(root:Node3D,p:Vector3,size0:Vector3,material:Material,solid:bool=false)->Node3D:
 var n=StaticBody3D.new() if solid else Node3D.new()
 n.position=p;root.add_child(n)
 var m=MeshInstance3D.new();var mesh=BoxMesh.new();mesh.size=size0;m.mesh=mesh;m.material_override=material;n.add_child(m)
 if solid:
  var c=CollisionShape3D.new();var shape=BoxShape3D.new();shape.size=size0;c.shape=shape;n.add_child(c)
 return n
func _label(root:Node3D,pos:Vector3,title:String,color:Color)->Label3D:
 var l=Label3D.new();l.position=pos;l.text=title;l.font_size=34;l.pixel_size=.013;l.outline_size=8;l.modulate=color
 l.billboard=BaseMaterial3D.BILLBOARD_ENABLED;l.visibility_range_end=80.;root.add_child(l);return l
func setup(f:Node)->void:
 if started:return
 frontier=f;world=f.world;player=f.player;name="AccordReach";started=true
 _prepare_terrain()
func _build_roads()->void:
 fence_material=_material(Color(.63,.60,.53),"rock_ground_02")
 # Boundary is real, visible masonry. The old frontier join at Z0 is open.
 for x in [X0+.45,X1-.45]:
  _box(self,Vector3(x,1.35,(Z0+Z1)*.5),Vector3(.8,2.7,Z1-Z0),fence_material,true)
 _box(self,Vector3((X0+X1)*.5,1.35,Z1-.4),Vector3(X1-X0,2.7,.8),fence_material,true)
 # Road furniture and distinct field-station landmarks. One batch per material,
 # no hundreds of individual draw calls along the long inter-district roads.
 var posts:Array[Transform3D]=[]
 var lights:Array[Transform3D]=[]
 var pole_mesh=BoxMesh.new();pole_mesh.size=Vector3(.36,1.35,.36)
 var cap_mesh=BoxMesh.new();cap_mesh.size=Vector3(.48,.20,.48)
 for lane in SIDEROADS:
  for z in range(668,1360,26):
   for side in [-1.,1.]:
    var x=lane+side*5.0
    if x<X0+1 or x>X1-1 or plot_contains(x,z):continue
    var y=ground_height(x,z)
    posts.append(Transform3D(Basis.IDENTITY,Vector3(x,y+.67,z)))
    lights.append(Transform3D(Basis.IDENTITY,Vector3(x,y+1.4,z)))
 _batch(pole_mesh,posts,fence_material)
 var cap=StandardMaterial3D.new();cap.albedo_color=Color(.72,.58,.38);cap.emission_enabled=true;cap.emission=Color(.5,.25,.09);cap.emission_energy_multiplier=.45
 _batch(cap_mesh,lights,cap)
 for j in range(3):
  var row=ROW_Z[j]
  for k in range(2):
   var x=236.0+160.*k
   _waystation(Vector3(x,ground_height(x,row-20.0),row-20.),j,k)
 for d in Data.ALL_REALMS:
  var a=Data.gate_pos(d)
  var r=Node3D.new();r.name="Waymarker_"+d.id;r.position=Vector3(a.x+7,ground_height(a.x+7,a.z-12.),a.z-12.);add_child(r);gate_markers.append(r)
  var metal=StandardMaterial3D.new();metal.albedo_color=d.color.darkened(.25);metal.metallic=.35;metal.roughness=.58
  _box(r,Vector3(0,1.3,0),Vector3(.28,2.6,.28),fence_material,true)
  _box(r,Vector3(0,2.55,0),Vector3(2.2,.58,.18),metal)
  var nameplate=_label(r,Vector3(0,2.55,-.10),d.name,Color(.91,.87,.75))
  nameplate.billboard=BaseMaterial3D.BILLBOARD_DISABLED;nameplate.rotation.y=PI
  nameplate.pixel_size=.0036;nameplate.font_size=27;nameplate.outline_size=2;nameplate.visibility_range_end=32.
 ready_ground=true
 market=load("res://scripts/chronology_market.gd").new()
 add_child(market);market.setup(self)
 print("ACCORD_REACH terrain_faces=",terrain_faces," native_patches=",surfaces.size()," waystations=",waystations.size()," waymarkers=",gate_markers.size()," prior_max_slice_us=",max_slice_us)
func _batch(mesh:Mesh,transforms:Array[Transform3D],material:Material)->void:
 if transforms.is_empty():return
 var mm=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=transforms.size()
 for i in range(transforms.size()):mm.set_instance_transform(i,transforms[i])
 var n=MultiMeshInstance3D.new();n.multimesh=mm;n.material_override=material;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(n)
func _waystation(at:Vector3,row:int,column:int)->void:
 # Offset to the side of the road. Real preserved walking lane and physical
 # market counters (not scenery dragged across the critical path).
 var root=Node3D.new();root.name="ReachStation_%d_%d"%[row,column];root.position=at+Vector3(-10,0,-10)
 root.position.y=ground_height(root.position.x,root.position.z);add_child(root);waystations.append(root)
 var timber=StandardMaterial3D.new();timber.albedo_color=Color(.26,.19,.13);timber.roughness=.9
 var canopy=StandardMaterial3D.new();canopy.albedo_color=[Color(.32,.47,.61),Color(.42,.59,.32),Color(.65,.33,.22)][row];canopy.roughness=.92
 for side in [-1.,1.]:
  for z in [-2.,2.]:_box(root,Vector3(side*2.6,1.6,z),Vector3(.22,3.2,.22),timber,true)
 _box(root,Vector3(0,3.15,0),Vector3(6.0,.16,5.0),canopy)
 _box(root,Vector3(0,.55,.8),Vector3(5.1,1.1,1.0),timber,true)
 # Replace generic cubes with the validated licensed modular prop kit.
 world.field_art.place(root,"barrel_03",Vector3(-3.25,0,1.),.92,0.15,true)
 world.field_art.place(root,"barrel_03",Vector3(3.15,0,1.4),.74,-.2,true)
 world.field_art.place(root,"book_encyclopedia_set_01",Vector3(-1.3,1.1,.8),.33,.2,false)
 world.field_art.place(root,"brass_diya_lantern",Vector3(.2,1.1,.8),.38,0.,false)
 world.field_art.place(root,"vintage_radio_transceiver",Vector3(1.5,1.1,.8),.32,.15,false)
 var names=["Caravan rest","Chronicle exchange","Oath wayhouse"]
 _label(root,Vector3(0,3.8,0),names[row],Color(.91,.86,.71))
 # Two residents are actual collision-aware Animated Actor nodes, streamed
 # in on approach. Their testimony offers useful directions, never quest credit.
 var people=[
  ["Archivist Avel","rift-detail-factory-worker-character","The first three fortresses each require both local historic records. Visit the archive sites in the Frontier before requesting entry."],
  ["Caravan keeper Toma","rift-detail-fantasy-dwarf-king","The common roads reach every fortress. Follow the banners and ask the guards; a closed gate is not a wall to jump over."],
  ["Cartographer Ilyra","rift-detail-female-elf-warrior","Each second-row fortress requires the truth of its earlier castle. The Drowned Atlas, Library and White Meridian have different trials."],
  ["Lantern keeper Sen","rift-detail-factory-worker-character","To win the library's trust, restore the older orchard truth. The gates remember your actual completed records."],
  ["Envoy Rovan","rift-detail-female-elf-warrior","The distant citadels require the six core truths, a Concord covenant and the corresponding southern culture record."],
  ["Mason Dren","rift-detail-fantasy-dwarf-king","The last Oath Vault has three keepers. Your seal is earned through victory, not the price of a gate."]
 ]
 var person=people[row*2+column]
 var at0=root.position+Vector3(-2.2,0,-2.7)
 at0.y=ground_height(at0.x,at0.z)+.10
 resident_defs.append({"id":"station_%d_%d_keeper"%[row,column],"name":person[0],"slug":person[1],"line":person[2],"position":at0,"stature":1.60 if person[1].contains("dwarf") else 1.77})
 var at1=root.position+Vector3(2.1,0,-3.1)
 at1.y=ground_height(at1.x,at1.z)+.10
 resident_defs.append({"id":"station_%d_%d_traveler"%[row,column],"name":["Traveling smith","Traveling scholar","Traveling sentinel"][row],"slug":people[row*2+(1-column)][1],"line":person[2],"position":at1,"stature":1.73})
func ensure_resident_rig(slug:String)->bool:
 if resident_resources.has(slug):return true
 var path="res://assets/models/"+slug+".glb"
 if not resident_loads.has(slug):
  var err=ResourceLoader.load_threaded_request(path,"PackedScene")
  if err==OK or err==ERR_BUSY:resident_loads[slug]=path
  return false
 var status=ResourceLoader.load_threaded_get_status(path)
 if status==ResourceLoader.THREAD_LOAD_FAILED or status==ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
  resident_loads.erase(slug);return false
 if status!=ResourceLoader.THREAD_LOAD_LOADED:return false
 resident_resources[slug]=ResourceLoader.load_threaded_get(path)
 resident_loads.erase(slug)
 return resident_resources[slug]!=null
func tick_residents(_dt:float)->void:
 if not ready_ground or not is_instance_valid(player):return
 if is_instance_valid(market):market.tick(_dt)
 for id in residents.keys():
  var actor=residents[id]
  if not is_instance_valid(actor):residents.erase(id);continue
  if actor.position.distance_to(player.position)>65.0:
   actor.queue_free();residents.erase(id)
 for d in resident_defs:
  if residents.has(d.id) or d.position.distance_to(player.position)>43.0:continue
  if not ensure_resident_rig(d.slug):continue
  var actor=Actor.new();actor.arena=self;actor.slug=d.slug;actor.faction="civilian";actor.role="civilian"
  actor.display_name=d.name;actor.stature=d.stature;actor.width=.78;actor.speed=1.35;actor.max_hp=75.;actor.expedition=true;actor.position=d.position
  actor.set_meta("reach_resident",true);actor.expedition_id=d.id
  add_child(actor);residents[d.id]=actor
  peak_residents=maxi(peak_residents,residents.size())
  break
func nearest_hostile(_pos:Vector3)->CharacterBody3D:return null
func fall_height(_a:CharacterBody3D)->float:return -4.
func actor_fell(a:CharacterBody3D)->void:
 residents.erase(a.expedition_id);a.queue_free()
func interaction()->String:
 selected_resident=""
 if not ready_ground:return ""
 var best:=4.3
 for id in residents:
  var a:CharacterBody3D=residents[id]
  if not is_instance_valid(a):continue
  var at=a.global_position+Vector3.UP*a.stature*.72
  var off=at-player.camera.global_position;var distance=off.length()
  if distance>=best or distance<.01 or (-player.camera.global_basis.z).dot(off.normalized())<.55:continue
  var ray=PhysicsRayQueryParameters3D.create(player.camera.global_position,at,1,[player.get_rid(),a.get_rid()])
  if not world.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():continue
  best=distance;selected_resident=id
 if not selected_resident.is_empty():return "SPEAK"
 return market.interaction() if is_instance_valid(market) else ""
func speak()->Dictionary:
 if interaction().is_empty():return {}
 if selected_resident.is_empty() and is_instance_valid(market):return market.speak()
 for d in resident_defs:
  if d.id==selected_resident:
   dialogue_count+=1;return {"name":d.name,"line":d.line}
 return {}


func _exit_tree()->void:
 for path in resident_loads.values():
  if ResourceLoader.load_threaded_get_status(path) in [ResourceLoader.THREAD_LOAD_IN_PROGRESS,ResourceLoader.THREAD_LOAD_LOADED]:
   ResourceLoader.load_threaded_get(path)
 resident_loads.clear();resident_resources.clear()
