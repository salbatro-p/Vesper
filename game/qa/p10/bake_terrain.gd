extends SceneTree
const Land=preload("res://scripts/chronology_landscape.gd")
func _initialize()->void:
 for id in ["clockwork","verdant","cairn"]:
  var mesh=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,Land.arrays(id))
  var shape=mesh.create_trimesh_shape();shape.backface_collision=true
  var e1=ResourceSaver.save(mesh,"res://assets/models/p10/terrain_"+id+".res")
  var e2=ResourceSaver.save(shape,"res://assets/models/p10/terrain_"+id+"_collision.res")
  print("BAKE ",id," ",mesh.get_aabb()," triangles=",shape.get_faces().size()/3," result=",e1,",",e2)
  if e1!=OK or e2!=OK:quit(1);return
 quit()
