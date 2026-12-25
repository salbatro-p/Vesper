extends SceneTree
const Land=preload("res://scripts/chronology_landscape.gd")
func _initialize():
 for id in ["tide","mirage","astral"]:
  var centers=[]
  for side in [-1,1]:
   if id=="tide":centers.append([Vector2(side*29,43),9.,11.])
   elif id=="mirage":
    for z in [13.,35.,59.,78.]:centers.append([Vector2(side*33,z),9.,10.8])
   else:
    for z in [38.,89.]:centers.append([Vector2(side*22,z),8.,10.5 if z==38. else 11.5])
  for row in centers:
   var p=Land.gallery_profile(id,row[0],row[1],row[2])
   print(id," ",row[0]," floor=",p.floor," entry=",p.entry)
 quit()
