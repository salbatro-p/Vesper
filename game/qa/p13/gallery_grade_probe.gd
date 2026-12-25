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
   var c:Vector2=row[0];var w:float=row[1];var l:float=row[2]
   var high=-INF;var low=INF
   for i in range(19):
    for j in range(23):
     var y=Land.height(id,c.x-w*.5+i*w/18.,c.y-l*.5+j*l/22.)
     high=maxf(high,y);low=minf(low,y)
   var front=Land.height(id,c.x,c.y-l*.5-1.0);var back=Land.height(id,c.x,c.y+l*.5+1.0)
   var left=Land.height(id,c.x-w*.5-1.0,c.y);var right=Land.height(id,c.x+w*.5+1.0,c.y)
   print(id," ",c," old=",Land.height(id,c.x,c.y)," high=",high," low=",low," edge ",[front,back,left,right])
 quit()
