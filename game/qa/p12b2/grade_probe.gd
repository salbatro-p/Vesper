extends SceneTree
const Map=preload("res://scripts/frontier_map.gd")
func _initialize():
 for d in Map.POIS:
  if d.kind!="anomaly":continue
  var best=INF;var pbest=Vector2.ZERO
  for x in [-8.,-10.,-12.]:
   for z in [-9.,-6.,-3.,0.,3.,6.,9.]:
    if Vector2(x,z).length()<10.0:continue
    var low=INF;var high=-INF
    for dx in [-1.55,0.,1.55]:
     for dz in [-.88,0.,.88]:
      var y=Map.height(d.x+x+dx,d.z+z+dz);low=minf(low,y);high=maxf(high,y)
    var grade=high-low
    if grade<best:best=grade;pbest=Vector2(x,z)
  print(d.id," best=",best," point=",pbest)
 quit()
