extends SceneTree
## Deterministic native caches for the procedural P17 terrain; no new external assets.
const Data=preload("res://scripts/chronology_data.gd")
const Land=preload("res://scripts/chronology_landscape.gd")
func _initialize()->void:
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/models/p17"))
 var n=0
 for d in Data.SECOND_REALMS:
  var start=Time.get_ticks_usec();var mesh=ArrayMesh.new()
  var arrays=Land.arrays(d.id);mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
  var body=mesh.create_trimesh_shape();body.backface_collision=true
  var path="res://assets/models/p17/terrain_"+d.id
  var a=ResourceSaver.save(mesh,path+".res",ResourceSaver.FLAG_COMPRESS)
  var b=ResourceSaver.save(body,path+"_collision.res",ResourceSaver.FLAG_COMPRESS)
  print("P17_BAKED ",d.id," vertices=",arrays[Mesh.ARRAY_VERTEX].size()," triangles=",arrays[Mesh.ARRAY_INDEX].size()/3," collision_faces=",body.get_faces().size()," generation_us=",Time.get_ticks_usec()-start," save=",a,"/",b)
  if a==OK and b==OK:n+=1
 quit(Data.SECOND_REALMS.size()-n)
