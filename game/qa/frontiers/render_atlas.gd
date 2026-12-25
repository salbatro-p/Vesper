extends SceneTree
## Native deterministic cartography: height, slope relief, trail and contours from
## the same Map functions the terrain mesh samples. Not a fabricated map image.
const M=preload("res://scripts/frontier_map.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
 var width=961;var height=int(M.DEPTH*2)+1
 var image=Image.create_empty(width,height,false,Image.FORMAT_RGB8)
 var min_h=INF;var max_h=-INF
 for j in range(height):
  for i in range(width):
   var x=M.START_X+float(i)*.5;var z=float(j)*.5
   var h=M.height(x,z);min_h=minf(h,min_h);max_h=maxf(h,max_h)
   var dx=M.height(x+.65,z)-M.height(x-.65,z)
   var dz=M.height(x,z+.65)-M.height(x,z-.65)
   var normal=Vector3(-dx,1.3,-dz).normalized()
   var shade=clampf(normal.dot(Vector3(-.55,.85,-.4).normalized())*.6+.5,.32,1.18)
   var idx=M.region_index(x)
   var lows=[Color(.16,.24,.30),Color(.095,.24,.18),Color(.30,.18,.13)]
   var highs=[Color(.52,.62,.62),Color(.53,.66,.36),Color(.76,.49,.30)]
   var col=lows[idx].lerp(highs[idx],clampf((h+3.0)/19.0,0.0,1.0))*shade
   var contour=minf(fposmod(h,2.0),2.0-fposmod(h,2.0))
   if contour<.12:col=col.lerp(Color(.055,.075,.09),.34)
   var dist=M.route_distance(x,z)
   if dist<3.2:col=col.lerp(Color(.70,.72,.62),.44*(1.0-dist/3.8))
   if minf(z,M.DEPTH-z)<1.0 or x<76.5 or x>555.5:col=Color(.54,.68,.72)
   image.set_pixel(i,j,col)
 print("ATLAS_HEIGHT_FIELD ",width,"x",height," min=",min_h," max=",max_h," result=",image.save_png("res://assets/textures/frontier_atlas.png"))
 quit()
