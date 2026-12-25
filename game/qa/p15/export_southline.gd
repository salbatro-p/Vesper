extends SceneTree
## Exports actual runtime geometry for offline art inspection. No fake gameplay screenshot.
const Map=preload("res://scripts/frontier_map.gd")
var g:Node
var p:Node
var f:Node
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
    if String(child.name)=="Terrain":
     mat.albedo_texture=source.get_shader_parameter("ground_albedo");mat.albedo_color=source.get_shader_parameter("ground_tint")
     mat.normal_enabled=true;mat.normal_texture=source.get_shader_parameter("ground_normal")
     mat.roughness_texture=source.get_shader_parameter("ground_rough")
    else:mat.albedo_color=Color(.31,.38,.42)
    child.material_override=mat
  elif child is Label3D or child is CollisionShape3D:
   n.remove_child(child);child.free();continue
  filter(child)
func run()->void:
 g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame;g.start_game(false);await ticks(30);p=g.player;f=g.world.frontiers
 p.position=Vector3(66,1,80);await ticks(240)
 var out=OS.get_environment("VESPER_REVIEW_OUT");DirAccess.make_dir_recursive_absolute(out)
 for i in [0,2,4]:
  var d=Map.SOUTHLINE_POIS[i]
  var center=Map.world_point(d.x,d.z)
  p.position=center+Vector3(-3,.6,-6);p.velocity=Vector3.ZERO;await ticks(300)
  var t=Map.tile_at(center)
  for j in range(24):
   if f.chunk_roots.has(t) and f.chunk_roots[t].complete and f.southline.sites.has(d.id):break
   await ticks(60)
  var copy=Node3D.new();copy.name="Southline_"+d.id;var count=0
  for tile in f.chunk_roots:
   if absi(tile.x-t.x)>1 or absi(tile.y-t.y)>1:continue
   var native=f.chunk_roots[tile]
   if not native.complete:continue
   var chunk=native.duplicate(0) as Node3D;chunk.position=native.position-center;copy.add_child(chunk);count+=1
  if f.southline.sites.has(d.id):
   var site=f.southline.sites[d.id].root.duplicate(0) as Node3D;site.position=Vector3.ZERO;copy.add_child(site)
  filter(copy)
  var doc=GLTFDocument.new();var state=GLTFState.new();var err=doc.append_from_scene(copy,state)
  if err==OK:err=doc.write_to_filesystem(state,out+"/"+d.id+".glb")
  print("P15_GEOMETRY ",d.id," chunks=",count," error=",err)
  copy.free()
 g.queue_free();await process_frame;await process_frame;quit()
