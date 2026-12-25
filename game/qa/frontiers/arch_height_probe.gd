extends SceneTree
const A=preload("res://scripts/frontier_architecture.gd")
const M=preload("res://scripts/frontier_map.gd")
func _initialize()->void:
 for d in A.SITES:print(d.id," center=",M.height(d.x,d.z)," approach=",M.height(d.x,d.z+d.half_z+6)," floor=",A.top(d))
 quit()
