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
func fight()->bool:
 var a=realms.guardian
 for j in range(24):
  if realms.guardian_down:return true
  if not is_instance_valid(a) or not realms.active:return false
  aim(a.position+Vector3.UP*a.stature*.56);await ticks(2)
  var hit=p._ray(52)
  if not hit.is_empty() and hit.collider==a and p.power_cooldown<=0:p.cast_shear()
  await ticks(26)
 return realms.guardian_down
func seal(i:int)->bool:
 var s=realms.seals[i];var pt:Vector3=s.point
 if not await walk(pt.x,pt.z-2.4,.7):return false
 aim(pt);await ticks(4)
 if not realms.interaction().begins_with("RECOVER"):print("NO SEAL ",i," ",p.position," ",realms.interaction());return false
 game._listen_witness();await ticks(3);return realms.seals_found.has(i)
func _export_filter(n:Node,id:String)->void:
 for child in n.get_children().duplicate():
  if child is MultiMeshInstance3D:
   # Actual stored instance transforms; expand the LOD0 batch only in review copy.
   if child.visibility_range_begin<=.01 and child.multimesh:
    for j in range(child.multimesh.instance_count):
     var mesh=MeshInstance3D.new();mesh.mesh=child.multimesh.mesh;mesh.material_override=child.material_override
     mesh.transform=child.transform*child.multimesh.get_instance_transform(j);n.add_child(mesh)
   n.remove_child(child);child.free();continue
  if child is MeshInstance3D:
   if child.visibility_range_begin>.01 or "LOD1" in String(child.name) or "LOD2" in String(child.name):
    n.remove_child(child);child.free();continue
   if child.material_override is ShaderMaterial:
    var source=child.material_override
    var mat=StandardMaterial3D.new();mat.roughness=.82
    if String(child.name)=="TerrainRender":
     mat.albedo_texture=source.get_shader_parameter("ground_albedo")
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
 _export_filter(copy,id)
 var doc=GLTFDocument.new();var state=GLTFState.new()
 var e=doc.append_from_scene(copy,state)
 if e==OK:e=doc.write_to_filesystem(state,"res://qa/p10b/layout/"+id+".glb")
 copy.free()
 print("NATIVE_SCENE_GEOMETRY_EXPORT ",id," result=",e)
 return e==OK
func run()->void:
 game=load("res://scenes/Main.tscn").instantiate();root.add_child(game);await process_frame;game.start_game(false);await ticks(30);p=game.player;f=game.world.frontiers;realms=f.realms
 p.position=Vector3(66,1,80);await ticks(220)
 for d in Data.REALMS:
  var at=Data.gate_pos(d);p.position=Map.world_point(at.x,at.z-10,.15);p.velocity=Vector3.ZERO;await ticks(300)
  for j in range(10):
   if realms.gates.has(d.id) and realms.dressing.ready(d.id):break
   await ticks(100)
  for rid in d.req:f.profile.complete_anomaly(rid,false)
  for idx in d.order:await align(d,idx)
  ck(d.id+" physical portal with prewarmed art",await enter(d) and realms.active)
  if not realms.active:continue
  ck(d.id+" native terrain and detailed collision geometry",realms.terrain_record.triangles==7192 and realms.dressing.placements.size()>0)
  print("REALM_PLACEMENTS ",d.id," ",realms.dressing.placements.size()," foliage_instances=",realms.dressing.foliage_instances," foliage_batches=",realms.dressing.foliage_batches," prewarm_us=",realms.dressing.max_parse_us)
  ck(d.id+" native layout GLB export",export_layout(d.id))
  # QA fixture deliberately exits through the API; full natural exit tested separately.
  realms._leave(true);await ticks(8)
 print("P10B_LAYOUT_EXPORT ",passed,"/",n)
 game.queue_free();await process_frame;process_frame.connect(func():quit(n-passed),CONNECT_ONE_SHOT)
