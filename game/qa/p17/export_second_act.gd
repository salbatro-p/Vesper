extends SceneTree
const Data=preload("res://scripts/chronology_data.gd")
var g:Node
var p:Node
var r:Node
func _initialize():call_deferred("run")
func ticks(k:int)->void:
 for i in range(k):await physics_frame
func filter(n:Node)->void:
 for child in n.get_children().duplicate():
  if child is MultiMeshInstance3D:
   if child.visibility_range_begin<=.01 and child.multimesh:
    for j in range(child.multimesh.instance_count):
     var mesh=MeshInstance3D.new();mesh.mesh=child.multimesh.mesh;mesh.material_override=child.material_override
     var xf:Transform3D=child.multimesh.get_instance_transform(j)
     if child.has_meta("authored_transforms"):xf=child.get_meta("authored_transforms")[j]
     mesh.transform=child.transform*xf;n.add_child(mesh)
   n.remove_child(child);child.free();continue
  if child is MeshInstance3D:
   if child.visibility_range_begin>.01 or "LOD1" in String(child.name) or "LOD2" in String(child.name):
    n.remove_child(child);child.free();continue
   if child.material_override is ShaderMaterial:
    var source=child.material_override;var mat=StandardMaterial3D.new();mat.roughness=.83
    if String(child.name) in ["Terrain","TerrainRender"]:
     mat.albedo_texture=source.get_shader_parameter("ground_albedo");mat.albedo_color=source.get_shader_parameter("ground_tint")
     mat.normal_enabled=true;mat.normal_texture=source.get_shader_parameter("ground_normal")
     mat.roughness_texture=source.get_shader_parameter("ground_rough")
    else:mat.albedo_color=Color(.31,.38,.42)
    child.material_override=mat
  elif child is Label3D or child is CollisionShape3D:
   n.remove_child(child);child.free();continue
  filter(child)
func run():
 g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame;g.start_game(false);await ticks(30);p=g.player;r=g.world.frontiers.realms
 p.position=Vector3(66,1,80);await ticks(210)
 var out=OS.get_environment("VESPER_REVIEW_OUT");DirAccess.make_dir_recursive_absolute(out)
 for d in Data.SECOND_REALMS:
  r.dressing.request(d.id)
  for i in range(20):
   r.dressing.poll();await ticks(50)
   if r.dressing.ready(d.id):break
  r._enter(d);await ticks(18)
  var copy=Node3D.new();copy.name=d.id
  var realm=r.realm_root.duplicate(0) as Node3D;realm.position=Vector3.ZERO;copy.add_child(realm)
  for a in r.actors:
   if not is_instance_valid(a):continue
   var actor=a.duplicate(0) as Node3D;actor.position=a.position-r.ORIGIN;copy.add_child(actor)
  filter(copy)
  var state=GLTFState.new();var doc=GLTFDocument.new();var err=doc.append_from_scene(copy,state)
  if err==OK:err=doc.write_to_filesystem(state,out+"/"+d.id+".glb")
  print("P17_GEOMETRY_EXPORT ",d.id," result=",err)
  copy.free();r._leave(true);await ticks(12)
 g.queue_free();await process_frame;await process_frame;quit()
