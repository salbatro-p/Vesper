extends SceneTree
## Inspects actual imported PackedScene texture resources, not raw glTF metadata.
var checked:=0
var errors:=0
var textures:Dictionary={}
var formats:Dictionary={}
var aliases:Dictionary={}
var model_textures:Dictionary={}
func _initialize()->void:call_deferred("run")
func check_model(path:String)->void:
 var scene=load(path) as PackedScene
 if scene==null:errors+=1;print("FAIL_MODEL ",path);return
 var node=scene.instantiate()
 var count=walk(node,path)
 if count<1:errors+=1;print("FAIL_MESH ",path)
 else:checked+=1
 node.free()
func walk(n:Node,source:String)->int:
 var mesh_count=0
 if n is MeshInstance3D and n.mesh!=null:
  mesh_count+=1
  for i in range(n.mesh.get_surface_count()):
   var mat=n.get_active_material(i)
   if not mat is StandardMaterial3D:continue
   for slot in ["albedo_texture","normal_texture","roughness_texture","metallic_texture","ao_texture","emission_texture"]:
    var tx=mat.get(slot) as Texture2D
    if tx==null:continue
    var path=tx.resource_path
    var key=path if not path.is_empty() else str(tx.get_instance_id())
    if not model_textures.has(source):model_textures[source]=[]
    if not key in model_textures[source]:model_textures[source].append(key)
    if not textures.has(key):
     textures[key]={"w":tx.get_width(),"h":tx.get_height(),"class":tx.get_class()}
     if tx.get_width()<1 or tx.get_height()<1:errors+=1;print("FAIL_TEXTURE ",source," ",slot)
    if key in aliases:
     print("ALIAS_ACTUAL ",source," ",slot," ",key)
 for child in n.get_children():mesh_count+=walk(child,source)
 return mesh_count
func run()->void:
 var manifest=JSON.parse_string(FileAccess.get_file_as_string("res://qa/p06/shared-image-manifest.json"))
 for row in manifest:
  for item in row.image_aliases:aliases["res://"+item.canonical]=true
 for folder in ["res://assets/models","res://assets/models/frontiers"]:
  for name in DirAccess.get_files_at(folder):
   if name.ends_with(".glb"):check_model(folder+"/"+name)
 print("ASSET_GATE models=",checked," distinct_texture_refs=",textures.size()," errors=",errors)
 print("TEXTURE_REFERENCES ",JSON.stringify(textures))
 print("MODEL_TEXTURE_DEPENDENCIES ",JSON.stringify(model_textures))
 quit(1 if errors else 0)
