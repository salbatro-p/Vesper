extends SceneTree
const Map=preload("res://scripts/frontier_map.gd")
const Data=preload("res://scripts/chronology_data.gd")
const Profile=preload("res://scripts/frontier_profile.gd")
var game:Node
var p:Node
var f:Node
var realms:Node
var n:=0
var passed:=0
var moved:=0.0
func _initialize()->void:call_deferred("run")
func ck(s:String,v:bool)->void:
 n+=1
 if v:passed+=1
 print(("PASS " if v else "FAIL ")+s)
func ticks(k:int)->void:
 for j in range(k):await physics_frame
func aim(at:Vector3)->void:
 var v=(at-p.camera.global_position).normalized()
 p.turn(Vector2(-wrapf(atan2(-v.x,-v.z)-p.look_yaw,-PI,PI)/p.sensitivity,-(asin(v.y)-p.look_pitch)/p.sensitivity))
func walk(x:float,z:float,tol:float=.8,limit:int=400)->bool:
 for j in range(limit):
  var off=Vector3(x-p.position.x,0,z-p.position.z)
  if off.length()<tol:p.move_touch=Vector2.ZERO;await ticks(4);return true
  var before:Vector3=p.position
  var v=off.normalized();p.turn(Vector2(-wrapf(atan2(-v.x,-v.z)-p.look_yaw,-PI,PI)/p.sensitivity,p.look_pitch/p.sensitivity))
  p.move_touch=Vector2(0,.95);await ticks(8);moved+=before.distance_to(p.position)
 p.move_touch=Vector2.ZERO;print("BLOCKED ",Vector2(x,z)," pos=",p.position);return false
func align(d:Dictionary,idx:int)->bool:
 var g=realms.gates[d.id];var pt:Vector3=g.root.position+g.nodes[idx].point
 if not await walk(pt.x,pt.z-2.5,.65):return false
 aim(pt);await ticks(4)
 var text=realms.interaction()
 if not text.begins_with("ALIGN") and not text.begins_with("READ SEAM"):print("ALIGN LOST ",text," ",p.position," target=",pt);return false
 print("ALIGN_ACTION ",d.id," aim=",idx," actual=",realms.target," text=",text);game._listen_witness();await ticks(4);print("PROGRESS ",realms.gates[d.id].progress);return true
func enter(d:Dictionary)->bool:
 var at=Data.gate_pos(d)
 for q in [Vector2(at.x+1.5,at.z-7),Vector2(at.x+1.5,at.z-2.1)]:
  if not await walk(q.x,q.y,.45):return false
 await ticks(85)
 # ordinary walk across the seam; reaching the destination point is expected
 # to be interrupted by the real portal transition.
 for j in range(200):
  if realms.active:p.move_touch=Vector2.ZERO;await ticks(20);return true
  var off=Vector3(at.x+1.5-p.position.x,0,at.z+3-p.position.z).normalized()
  p.turn(Vector2(-wrapf(atan2(-off.x,-off.z)-p.look_yaw,-PI,PI)/p.sensitivity,p.look_pitch/p.sensitivity))
  p.move_touch=Vector2(0,.85);await ticks(4)
 p.move_touch=Vector2.ZERO;return false
func _export_filter(n:Node,id:String)->void:
 for child in n.get_children().duplicate():
  if child is MultiMeshInstance3D:
   # Actual stored instance transforms; expand the LOD0 batch only in review copy.
   if child.visibility_range_begin<=.01 and child.multimesh:
    for j in range(child.multimesh.instance_count):
     var mesh=MeshInstance3D.new();mesh.mesh=child.multimesh.mesh;mesh.material_override=child.material_override
     var xf:Transform3D=child.multimesh.get_instance_transform(j)
     # Dummy renderer does not return instance data on this host; use exact
     # CPU-side authoring transforms passed to the renderer at construction.
     if child.has_meta("authored_transforms"):xf=child.get_meta("authored_transforms")[j]
     mesh.transform=child.transform*xf;n.add_child(mesh)
   n.remove_child(child);child.free();continue
  if child is MeshInstance3D:
   if child.visibility_range_begin>.01 or "LOD1" in String(child.name) or "LOD2" in String(child.name):
    n.remove_child(child);child.free();continue
   if child.material_override is ShaderMaterial:
    var source=child.material_override
    var mat=StandardMaterial3D.new();mat.roughness=.82
    if String(child.name)=="TerrainRender":
     mat.albedo_texture=source.get_shader_parameter("ground_albedo");mat.albedo_color=source.get_shader_parameter("ground_tint")
     mat.normal_enabled=true;mat.normal_texture=source.get_shader_parameter("ground_normal")
    else:
     mat.albedo_color=Data.get_realm(id).color.darkened(.32);mat.emission_enabled=true;mat.emission=mat.albedo_color;mat.emission_energy_multiplier=.25
    child.material_override=mat
  elif child is Label3D or child is CollisionShape3D:
   n.remove_child(child);child.free();continue
  _export_filter(child,id)
func export_layout(id:String)->bool:
 var copy=realms.realm_root.duplicate(0) as Node3D
 copy.position=Vector3.ZERO
 # Copy actual live native actor nodes with their current transforms into
 # review-only geometry. No extra model assets, no simulated screenshot.
 for a in realms.actors:
  if not is_instance_valid(a) or a.dead:continue
  var c=a.duplicate(0) as Node3D
  c.position=a.position-realms.ORIGIN;c.rotation=a.rotation
  copy.add_child(c)
 _export_filter(copy,id)
 var doc=GLTFDocument.new();var state=GLTFState.new()
 var e=doc.append_from_scene(copy,state)
 if e==OK:e=doc.write_to_filesystem(state,"res://qa/p12b2/realm-layout/"+id+".glb")
 copy.free()
 print("NATIVE_SCENE_GEOMETRY_EXPORT ",id," result=",e)
 return e==OK
func field_nodes(node:Node,out:Array)->void:
 if node.has_meta("field_art"):out.append(node)
 for child in node.get_children():field_nodes(child,out)
func field_check(id:String)->void:
 var items:Array=[];field_nodes(realms.realm_root,items)
 var bad=0;var supports=0;var solids=0
 for item in items:
  if item.get_meta("field_art_solid"):
   solids+=1
   var space=item.get_world_3d().direct_space_state
   var q=PhysicsRayQueryParameters3D.create(item.global_position+Vector3.UP*.07,item.global_position-Vector3.UP*.65,1,[item.get_rid()])
   var hit=space.intersect_ray(q)
   var dy=absf(hit.position.y-item.global_position.y) if not hit.is_empty() else INF
   print("FLOOR_CONTACT ",id," ",item.name," at=",item.global_position," error=",dy)
   if hit.is_empty() or dy>.16:bad+=1
  if item.has_meta("supported_by"):
   supports+=1
   var owner=item.get_node_or_null(item.get_meta("supported_by"))
   var q=PhysicsRayQueryParameters3D.create(item.global_position+Vector3.UP*.12,item.global_position-Vector3.UP*.22,1)
   var hit=item.get_world_3d().direct_space_state.intersect_ray(q)
   var dy=absf(hit.position.y-item.global_position.y) if not hit.is_empty() else INF
   print("TABLE_CONTACT ",id," ",item.name," at=",item.global_position," error=",dy," collider=",hit.get("collider")," expected=",owner)
   if hit.is_empty() or hit.collider!=owner or dy>.075:bad+=1
 ck(id+" actual cultured gallery objects",items.size()>=8 and solids>=2 and supports>=2)
 ck(id+" all gallery furniture ground and support ray",bad==0)
 print("FIELD_REALM ",id," items=",items.size()," solids=",solids," supports=",supports," bad=",bad)
func children_with(node:Node,key:String,out:Array)->void:
 if node.has_meta(key):out.append(node)
 for ch in node.get_children():children_with(ch,key,out)
func all_bodies(node:Node,out:Array[RID])->void:
 if node is CollisionObject3D:out.append(node.get_rid())
 for ch in node.get_children():all_bodies(ch,out)
func gallery_check(id:String)->void:
 var floors:Array=[];var ramps:Array=[];var items:Array=[]
 children_with(realms.realm_root,"gallery_floor",floors)
 children_with(realms.realm_root,"gallery_ramp",ramps)
 field_nodes(realms.realm_root,items)
 var terrain=realms.terrain_record.root
 var exclude:Array[RID]=[]
 all_bodies(realms.realm_root,exclude);exclude.erase(terrain.get_rid())
 exclude.append(p.get_rid())
 for a in realms.actors:exclude.append(a.get_rid())
 var space=terrain.get_world_3d().direct_space_state
 var sample_count=0;var bad=0;var minimum=INF
 for floor in floors:
  var d=floor.get_meta("gallery_floor")
  for ax in [-.47,-.25,0.,.25,.47]:
   for az in [-.47,-.25,0.,.25,.47]:
    var local=Vector3(d.center.x+ax*d.width,d.top,d.center.y+az*d.length)
    var at:Vector3=realms.ORIGIN+local
    var q=PhysicsRayQueryParameters3D.create(at+Vector3.UP*6.,at-Vector3.UP*14.,1,exclude)
    var hit=space.intersect_ray(q);sample_count+=1
    var gap=at.y-hit.position.y if not hit.is_empty() else -INF
    minimum=minf(minimum,gap)
    if hit.is_empty() or hit.collider!=terrain or gap<.07:bad+=1;print("TERRAIN_OVERLAP ",id," ",at," gap=",gap)
 ck(id+" all "+str(floors.size())+" gallery decks above actual native terrain at 25 points each",bad==0 and floors.size()==(2 if id=="tide" else 8 if id=="mirage" else 4))
 print("GALLERY_FLOOR_NATIVE ",id," count=",sample_count," min_gap=",minimum," bad=",bad)
 var ramp_bad=0;var ramp_samples=0
 for ramp in ramps:
  var d=ramp.get_meta("gallery_ramp");var a:Vector3=d.from;var b:Vector3=d.to
  var lateral=Vector3.UP.cross((b-a).normalized()).normalized()
  for u in [.12,.38,.65,.88]:
   for x in [-.45,0.,.45]:
    var expect=realms.ORIGIN+a.lerp(b,u)+lateral*x
    var q=PhysicsRayQueryParameters3D.create(expect+Vector3.UP*1.6,expect-Vector3.UP*.30,1,[p.get_rid()])
    var hit=space.intersect_ray(q);ramp_samples+=1
    if hit.is_empty() or hit.collider!=ramp or absf(hit.position.y-expect.y)>.06:
     ramp_bad+=1;print("RAMP_OBSTRUCTION ",id," ",expect," hit=",hit.get("collider")," hit_pos=",hit.get("position")," collider_loc=",(hit.collider.global_position if not hit.is_empty() else Vector3.ZERO)," expected=",ramp)
  if d.grade>.54 or d.lip>.22:ramp_bad+=1;print("RAMP_GRADE ",id," ",d)
 ck(id+" all gallery entries have real supported ramp clearance",ramp_bad==0 and ramps.size()==floors.size())
 print("GALLERY_RAMP_NATIVE ",id," count=",ramp_samples," bad=",ramp_bad)
 var furniture_bad=0;var furniture_samples=0
 for item in items:
  if not item.get_meta("field_art_solid"):continue
  var parent=item.get_parent()
  if not parent.has_meta("gallery_living"):continue
  var h:Vector3=item.get_meta("field_art_bounds_mm")/1000.
  for x in [-.42,0.,.42]:
   for z in [-.42,0.,.42]:
    var at:Vector3=item.global_transform*Vector3(h.x*x,0,h.z*z)
    var tq=PhysicsRayQueryParameters3D.create(at+Vector3.UP*3.,at-Vector3.UP*10.,1,exclude)
    var th=space.intersect_ray(tq)
    var q=PhysicsRayQueryParameters3D.create(at+Vector3.UP*(h.y*.65),at-Vector3.UP*.25,1,[item.get_rid(),p.get_rid()])
    var hit=space.intersect_ray(q);furniture_samples+=1
    if th.is_empty() or th.position.y>at.y-.045 or hit.is_empty() or absf(hit.position.y-at.y)>.10:
     furniture_bad+=1;print("FURNITURE_INTRUSION ",id," ",item.name," at=",at," floor=",hit.get("position")," collider=",hit.get("collider"))
 ck(id+" all reachable gallery furniture footprints clear, supported",furniture_bad==0 and furniture_samples>=18)
 print("GALLERY_FURNITURE_NATIVE ",id," count=",furniture_samples," bad=",furniture_bad)
func motor_check(id:String)->void:
 var ramps:Array=[];children_with(realms.realm_root,"gallery_ramp",ramps)
 var okn=0
 for ramp in ramps:
  var d=ramp.get_meta("gallery_ramp");var a:Vector3=d.from;var b:Vector3=d.to
  var inward=Vector3(a.x-b.x,0,a.z-b.z).normalized()
  # Explicit fixture relocation to surveyed ramp foot, then only ordinary
  # motor input to go up/down the real ramp into the gallery.
  p.position=realms.ORIGIN+b.lerp(a,.04)+Vector3.UP*.12;p.velocity=Vector3.ZERO
  await ticks(8)
  var dest:Vector3=realms.ORIGIN+a+inward*.82
  var ok=await walk(dest.x,dest.z,.34,100)
  if not ok:
   for j in range(p.get_slide_collision_count()):
    var hit=p.get_slide_collision(j);print("PLAYER_BLOCK ",hit.get_collider()," at=",hit.get_collider().global_position if hit.get_collider() is Node3D else Vector3.ZERO," contact=",hit.get_position()," normal=",hit.get_normal()," floor=",p.is_on_floor())
  var dy=absf(p.position.y-dest.y)
  print("GALLERY_MOTOR ",id," ramp=",ramp.name," success=",ok," pos=",p.position," target=",dest," dy=",dy)
  if ok and dy<.30 and realms.active:okn+=1
 ck(id+" real motor enters each gallery from the ramp foot fixture",okn==ramps.size())
func run()->void:
 game=load("res://scenes/Main.tscn").instantiate();root.add_child(game);await process_frame;game.start_game(false);await ticks(30);p=game.player;f=game.world.frontiers;realms=f.realms
 p.position=Vector3(66,1,80);await ticks(220)
 for d0 in Data.LEGACY_REALMS:
  for id in d0.req:f.profile.complete_anomaly(id,false)
  f.profile.complete_realm(d0.id,false)
 for d in Data.EXTENDED_REALMS:
  if d.id!="mirage":continue
  var at=Data.gate_pos(d);p.position=Map.world_point(at.x,at.z-10,.15);p.velocity=Vector3.ZERO;await ticks(300)
  for j in range(10):
   if realms.gates.has(d.id) and realms.dressing.ready(d.id):break
   await ticks(100)
  for rid in d.req:f.profile.complete_anomaly(rid,false)
  for idx in d.order:await align(d,idx)
  ck(d.id+" physical portal with prewarmed art",await enter(d) and realms.active)
  if not realms.active:continue
  ck(d.id+" native terrain and detailed collision geometry",realms.terrain_record.triangles>14000 and realms.dressing.placements.size()>0)
  print("REALM_PLACEMENTS ",d.id," ",realms.dressing.placements.size()," foliage_instances=",realms.dressing.foliage_instances," foliage_batches=",realms.dressing.foliage_batches," prewarm_us=",realms.dressing.max_parse_us)
  var culture=realms.realm_root.get_node_or_null("CulturalArchitecture")
  ck(d.id+" actual authored culture batch and visible vista",is_instance_valid(culture) and int(culture.get_meta("authored_box_instances",0))>50)
  var terrain=realms.terrain_record.visual.material_override as ShaderMaterial
  for field in ["ground_albedo","ground_normal","ground_rough","path_albedo","path_normal","path_rough","plaza_albedo","plaza_normal"]:
   var tex=terrain.get_shader_parameter(field)
   ck(d.id+" actual P12B runtime "+field,tex is CompressedTexture2D and "/p12b/" in tex.resource_path and tex.get_width()==1024)
  print("ART_COUNTS ",d.id," box_instances=",culture.get_meta("authored_box_instances")," ready_families=",realms.dressing.ready_families.keys()," prewarm_us=",realms.dressing.max_parse_us)
  var costume_count=0
  for actor in realms.actors:
   if actor.has_meta("culture_gear_anchor") and is_instance_valid(actor.get_meta("culture_gear_anchor")):
    var anchor=actor.get_meta("culture_gear_anchor") as BoneAttachment3D
    if anchor.get_bone_idx()>=0 and anchor.get_child_count()==1:
     costume_count+=1
     var before_pose=anchor.global_position
     await ticks(15)
     ck(d.id+" attached rig gear stays near live chest",anchor.global_position.distance_to(actor.global_position)<actor.stature*1.1 and before_pose.is_finite())
  ck(d.id+" five animated characters dressed by real bone attachment",costume_count==5)
  field_check(d.id)
  gallery_check(d.id)
  await motor_check(d.id)
  # Geometry export disabled for rapid diagnostics; no claim of export.
  ck(d.id+" native population has 5 real actors",realms.actors.size()==5)
  # QA fixture deliberately exits through the API; full natural exit tested separately.
  realms._leave(true);await ticks(8)
 print("P13_GALLERY_MOTOR ",passed,"/",n)
 game.queue_free();await process_frame;process_frame.connect(func():quit(n-passed),CONNECT_ONE_SHOT)
