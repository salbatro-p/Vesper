extends SceneTree
const Data=preload("res://scripts/chronology_data.gd")
const Land=preload("res://scripts/chronology_landscape.gd")
func _initialize()->void:
 for d in Data.EXTENDED_REALMS:
  var arr=Land.arrays(d.id)
  var m=ArrayMesh.new();m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
  var sh=m.create_trimesh_shape();sh.backface_collision=true
  var a=ResourceSaver.save(m,"res://assets/models/p10/terrain_"+d.id+".res",ResourceSaver.FLAG_COMPRESS)
  var b=ResourceSaver.save(sh,"res://assets/models/p10/terrain_"+d.id+"_collision.res",ResourceSaver.FLAG_COMPRESS)
  print(d.id," vertices=",arr[Mesh.ARRAY_VERTEX].size()," triangles=",arr[Mesh.ARRAY_INDEX].size()/3," errors=",a,"/",b)
  if a!=OK or b!=OK:quit(1);return
 quit()
