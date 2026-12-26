extends SceneTree
## Actual Godot mesh/material/collision audit. Not a rendered image comparison.
const Data=preload("res://scripts/chronology_data.gd")
const Reach=preload("res://scripts/chronology_reach.gd")
var n:=0
var passed:=0
var g:Node
var p:CharacterBody3D
func _initialize():call_deferred("run")
func ck(label:String,ok:bool)->void:
 n+=1
 if ok:passed+=1
 print(("PASS " if ok else "FAIL ")+label)
func ticks(count:int)->void:
 for i in range(count):await physics_frame
func ray(at:Vector3,above:float=5.,below:float=1.)->Dictionary:
 return p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*above,at-Vector3.UP*below,1,[p.get_rid()]))
func meshes(node:Node,stats:Dictionary)->void:
 if node is MeshInstance3D and node.mesh:
  stats.meshes+=1
  if node.visibility_range_begin<=0.:
   for i in range(node.mesh.get_surface_count()):
    var ar=node.mesh.surface_get_arrays(i)
    if ar.is_empty():continue
    var verts:PackedVector3Array=ar[Mesh.ARRAY_VERTEX];var ids=ar[Mesh.ARRAY_INDEX]
    stats.triangles+=int((ids.size() if ids!=null and not ids.is_empty() else verts.size())/3)
 if node is StaticBody3D:stats.solids+=1
 for child in node.get_children():meshes(child,stats)
func run()->void:
 g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame;g.start_game(false);await ticks(30)
 p=g.player;var f=g.world.frontiers;var r=f.realms
 p.position=Vector3(66,1,80);await ticks(240)
 p.set_physics_process(false);p.position=Vector3(156,0.3,680);p.velocity=Vector3.ZERO
 await ticks(380);p.set_physics_process(true);await ticks(6)
 var m=r.reach.market
 ck("all nine built forecourts",is_instance_valid(m) and m.courts.size()==9 and m.queue.is_empty())
 if not is_instance_valid(m):quit(1);return
 var shapes:Dictionary={}
 var total_near:=0;var max_near:=0;var total_solids:=0;var total_meshes:=0
 for d in Data.ALL_REALMS:
  var q=m.courts[d.id];var root0:Node3D=q.root
  var roof:MeshInstance3D=root0.get_node("CultureRoof_"+q.culture.roof)
  var ar=roof.mesh.surface_get_arrays(0)
  var verts:PackedVector3Array=ar[Mesh.ARRAY_VERTEX]
  var uv:PackedVector2Array=ar[Mesh.ARRAY_TEX_UV];var normals:PackedVector3Array=ar[Mesh.ARRAY_NORMAL]
  shapes[hash(verts)]=true
  var box=roof.mesh.get_aabb()
  ck(d.id+" unique roof shape and actual UV/normal coverage",verts.size()>=1200 and uv.size()==verts.size() and normals.size()==verts.size() and box.size.x>=8.3 and box.size.z>=4.6)
  var material:StandardMaterial3D=roof.material_override
  if q.culture.roof in ["tent","wave"]:
   var colors:PackedColorArray=ar[Mesh.ARRAY_COLOR]
   ck(d.id+" original cloth panels have authored vertex colours",material.vertex_color_use_as_albedo and colors.size()==verts.size() and colors[0]!=colors[36])
  else:
   ck(d.id+" verified preexisting PBR roof textures",material.albedo_texture!=null and material.normal_enabled and material.normal_texture!=null and material.roughness_texture!=null)
  var floor0:MeshInstance3D=root0.get_node("ConformingCourtPaving")
  var floor_mat:StandardMaterial3D=floor0.material_override
  ck(d.id+" fitted patterned PBR ground",floor_mat.albedo_texture!=null and floor_mat.normal_enabled and floor_mat.vertex_color_use_as_albedo)
  var support_hits:=0
  for x in [-3.75,3.75]:
   for z in [1.2,4.65]:
    var gp=q.center+Vector3(x,Reach.ground_height(q.center.x+x,q.center.z+z),z)
    var hit=ray(gp)
    if not hit.is_empty() and root0.is_ancestor_of(hit.collider) and hit.position.y>gp.y+2.4:support_hits+=1
  ck(d.id+" four solid architectural posts",support_hits==4)
  var clear:=0;var gate=Data.gate_pos(d)
  for x in [-2.,0.,2.]:
   for z in [-18.,-12.,-7.]:
    var at=Vector3(gate.x+x,Reach.ground_height(gate.x+x,gate.z+z),gate.z+z)
    var hit=ray(at,2.,1.)
    if not hit.is_empty() and not root0.is_ancestor_of(hit.collider) and absf(hit.position.y-at.y)<.35:clear+=1
  ck(d.id+" central gate approach remains clear of new civic collision",clear==9)
  var stats={"meshes":0,"triangles":0,"solids":0};meshes(root0,stats)
  ck(d.id+" bounded native court geometry",stats.triangles<30000 and stats.solids<=15 and stats.meshes<70)
  total_near+=stats.triangles;max_near=maxi(max_near,stats.triangles);total_solids+=stats.solids;total_meshes+=stats.meshes
  print("CIVIC_GEOMETRY ",d.id," ",stats)
 ck("nine distinct actual mesh shapes",shapes.size()==9)
 print("P23_CIVIC_GEOMETRY ",passed,"/",n," mesh_nodes=",total_meshes," near_triangles_total=",total_near," max_court=",max_near," solids=",total_solids)
 g.queue_free();await process_frame;await process_frame;quit(n-passed)
