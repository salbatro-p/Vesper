extends RefCounted
## Authored architectural layers around the existing tested navigation and court
## geometry. The non-walkable vista starts beyond the physical realm boundary.
const Land=preload("res://scripts/chronology_landscape.gd")
const Data=preload("res://scripts/chronology_data.gd")
var r:Node3D
var root:Node3D
var id:String
var boxes:Dictionary={}
var material_cache:Dictionary={}
var count:=0
func build(owner:Node3D,incremental:bool=false)->void:
 r=owner;id=r.realm.id;root=Node3D.new();root.name="CulturalArchitecture";r.realm_root.add_child(root)
 if not Data.extended(id):
  legacy()
  if incremental and (not is_instance_valid(r) or not await r._yield_build()):return
  flush();root.set_meta("authored_box_instances",count);return
 var stone=material("seaworn_sandstone_brick" if id=="tide" else "large_sandstone_blocks" if id=="mirage" else "marble_cliff_01",Color.WHITE,.82,0.)
 var ground=material("damp_beach_sand" if id=="tide" else "sand_01" if id=="mirage" else "snow_01",Color.WHITE,.89,0.)
 var brass=r._mat(Color(.46,.32,.14),.40,.65)
 var pale=r._mat(Color(.66,.76,.84),.75,.08)
 var dark=r._mat(Color(.085,.15,.18),.39,.62)
 var light=r._mat(r.realm.color.lightened(.14),.3,.35,1.0)
 if id=="tide":
  tide(stone,brass,dark,light)
 elif id=="mirage":
  mirage(stone,brass,dark,light)
 else:
  astral(stone,pale,dark,light)
 if incremental and (not is_instance_valid(r) or not await r._yield_build()):return
 outer_land(ground,stone)
 if incremental and (not is_instance_valid(r) or not await r._yield_build()):return
 flush()
 root.set_meta("authored_box_instances",count)
func material(slug:String,tint:Color,rough:float,metal:float)->StandardMaterial3D:
 if material_cache.has(slug):return material_cache[slug]
 var m=r._mat(tint,rough,metal)
 var prefix="res://assets/textures/p12b/"+slug+"/"
 m.albedo_texture=load(prefix+"Diffuse.jpg");m.normal_enabled=true;m.normal_texture=load(prefix+"nor_gl.jpg");m.roughness_texture=load(prefix+"Rough.jpg")
 m.uv1_triplanar=true;m.uv1_scale=Vector3(.38,.38,.38);material_cache[slug]=m
 return m
func box(p:Vector3,sz:Vector3,m:Material,rot:Vector3=Vector3.ZERO)->void:
 if not boxes.has(m):boxes[m]=[]
 boxes[m].append(Transform3D(Basis.from_euler(rot).scaled_local(sz),p));count+=1
func strip(a:Vector3,b:Vector3,w:float,d:float,m:Material)->void:
 var v=b-a
 if not boxes.has(m):boxes[m]=[]
 var basis=Basis.looking_at(v.normalized(),Vector3.UP if absf(v.normalized().y)<.98 else Vector3.RIGHT).scaled_local(Vector3(w,d,v.length()))
 boxes[m].append(Transform3D(basis,(a+b)*.5));count+=1
func flush()->void:
 for m in boxes:
  var v:Array=boxes[m];var mesh=BoxMesh.new();mesh.size=Vector3.ONE
  var mm=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=v.size()
  for i in range(v.size()):mm.set_instance_transform(i,v[i])
  var n=MultiMeshInstance3D.new();n.name="CulturalTrim";n.multimesh=mm;n.material_override=m;n.set_meta("authored_transforms",v.duplicate());root.add_child(n)
 boxes.clear()
func outer_height(x:float,z:float,edge:float)->float:
 if id=="tide":return -1.45+0.2*sin(z*.08)
 if id=="mirage":return edge+1.0+5.5*pow(absf(sin(x*.085+z*.034)),1.8)+2.5*sin(z*.08+x*.05)
 return edge+8.0+25.0*pow(absf(sin(x*.075+z*.031)),2.5)+11.0*absf(sin(z*.084-x*.03))
func outer_land(ground:Material,stone:Material)->void:
 var ext=Data.extent(id)
 # Continuous surface beyond both side walls and far end, never blocks a collider.
 for side in [-1,1]:
  var s=SurfaceTool.new();s.begin(Mesh.PRIMITIVE_TRIANGLES)
  for j in range(ceili((ext.y+32.)/4.)):
   for k in range(13):
    var z=-16.+j*4.;var x=side*(ext.x+k*4.)
    var pts=[Vector2(x,z),Vector2(x+side*4.,z),Vector2(x,z+4.),Vector2(x+side*4.,z+4.)]
    var order=[0,1,2,1,3,2] if side>0 else [0,2,1,1,2,3]
    for i in order:
     var p:Vector2=pts[i];var edge=Land.height(id,side*ext.x,clampf(p.y,-3.,ext.y))
     var fade=smoothstep(0.,18.,absf(p.x)-ext.x)
     var h=lerpf(edge,outer_height(p.x,p.y,edge),fade)
     s.set_uv(p*.16);s.add_vertex(Vector3(p.x,h,p.y))
  s.generate_normals();r._mesh(root,s.commit(),Vector3.ZERO,ground)
 # Rear landscape beyond physical parapet: horizon closes the previously exposed edge.
 var s=SurfaceTool.new();s.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in range(12):
  for i in range(ceili(ext.x*2/4.)):
   var z=ext.y+j*4.;var x=-ext.x+i*4.
   for p in [Vector2(x,z),Vector2(x+4,z),Vector2(x,z+4),Vector2(x+4,z),Vector2(x+4,z+4),Vector2(x,z+4)]:
    var edge=Land.height(id,clampf(p.x,-ext.x,ext.x),ext.y)
    var h=lerpf(edge,outer_height(p.x,p.y,edge),smoothstep(0.,16.,p.y-ext.y))
    s.set_uv(p*.16);s.add_vertex(Vector3(p.x,h,p.y))
 s.generate_normals();r._mesh(root,s.commit(),Vector3.ZERO,ground)
 # Real perimeter collider stays identical, visible caps articulate the wall.
 for side in [-1,1]:
  for j in range(ceili((ext.y+3.)/5.0)):
   var z=minf(ext.y-2.,-1.+j*5.)
   var y=Land.height(id,side*ext.x,z)
   box(Vector3(side*(ext.x-.3),y+2.62,z),Vector3(.88,.18,5.45),stone)
func tide(stone:Material,brass:Material,dark:Material,light:Material)->void:
 # Actual ocean surrounding the flooded docks. Native animated water shader.
 var water=ShaderMaterial.new();water.shader=preload("res://assets/shaders/tide_archive_water.gdshader")
 for side in [-1,1]:
  var plane=PlaneMesh.new();plane.size=Vector2(55,135)
  r._mesh(root,plane,Vector3(side*67.5,-.65,47),water)
 var rear=PlaneMesh.new();rear.size=Vector2(80,55);r._mesh(root,rear,Vector3(0,-.65,121.5),water)
 # Existing vertical sluice towers now read as a supported gantry with
 # bolted cross members, drive drums, color-coded pipe routes and signal lamps.
 for z in [31.,60.]:
  for side in [-1,1]:
   var a=Vector3(side*17.,4.35,z-7.7);var b=Vector3(side*32.9,4.35,z-7.7)
   strip(a,b,.58,.65,stone);strip(a+Vector3.UP*.78,b+Vector3.UP*.78,.24,.22,brass)
   for j in range(3):
    var x=side*(17.+j*5.3)
    strip(Vector3(x,3.1,z-7.7),Vector3(x+side*5.3,4.9,z-7.7),.19,.24,dark)
    var drum=CylinderMesh.new();drum.top_radius=.63;drum.bottom_radius=.63;drum.height=.95;drum.radial_segments=20
    var n:MeshInstance3D=r._mesh(root,drum,Vector3(x,5.13,z-7.7),brass);n.rotation.z=PI*.5
    box(Vector3(x,6.0,z-7.7),Vector3(.27,.22,.27),light)
  # Inlaid brass channel edges follow bank grade, no collision regressions.
  for k in [-1,1]:
   for j in range(12):
    var x=-34.+j*6.;var p=Land.point(id,Vector3(x,.045,z+k*7.6))
    box(p,Vector3(4.7,.055,.16),brass)
 # Actual historic guild emblem on masonry plinth outside central path.
 var at=Land.point(id,Vector3(30.,0,77.))
 r._box(root,at+Vector3.UP*.48,Vector3(3.8,.96,2.6),stone,true)
 r.dressing.place(root,id,"bronze_whale_statue",at+Vector3.UP*.96,2.3,-PI*.5,true,false)
 # Large monumental guild emblem sits on rear stone dock beyond boundary.
 box(Vector3(0,1.5,98.5),Vector3(14,5.5,9),stone)
 box(Vector3(0,4.45,98.5),Vector3(11,.40,7.2),brass)
 r.dressing.place(root,id,"bronze_whale_statue",Vector3(0,4.65,98.5),9.0,PI*.5,false,false)
 for side in [-1,1]:
  # Masts and tidal marker pillars outside playable wall.
  for z in [12.,47.,78.]:
   var x=side*44.;box(Vector3(x,2.0,z),Vector3(1.2,6.4,1.2),stone)
   box(Vector3(x,5.25,z),Vector3(1.6,.22,1.6),brass);box(Vector3(x,5.65,z),Vector3(.48,.72,.48),light)
func mirage(stone:Material,brass:Material,dark:Material,light:Material)->void:
 # Recessed cultural galleries: sandstone arches built from individual
 # voussoirs and bronze/geometric trim, attached to existing roofs.
 for side in [-1,1]:
  for z in [13.,35.,59.,78.]:
   var x=side*33.;var y:float=Land.gallery_profile(id,Vector2(x,z),9.,10.8).floor
   for end in [-1,1]:
    var zp=z+end*5.1
    for j in range(11):
     var a=float(j)*PI/10.
     var pos=Vector3(x+cos(a)*3.30,y+2.75+sin(a)*1.55,zp)
     box(pos,Vector3(1.0,.43,.42),stone,Vector3(0,0,a-PI*.5))
    for k in [-1,1]:
     box(Vector3(x+k*3.3,y+1.37,zp),Vector3(.44,2.74,.43),stone)
     box(Vector3(x+k*3.3,y+.14,zp),Vector3(.7,.28,.65),brass)
    box(Vector3(x,y+4.55,zp),Vector3(8.5,.16,.45),brass)
   for j in range(7):
    var px=x-3.6+j*1.2
    box(Vector3(px,y+4.91,z),Vector3(.55,.45,1.1),stone)
   # Scanned bookshelf actually occupies one end of the shelter with collision.
   if z in [35.,78.]:
    r.dressing.place(root,id,"wooden_bookshelf_worn",Vector3(x+side*2.6,y,z+2.9),1.8,PI*.5*side,true,false)
 # Main library lintel already has solid collision. Add sculptural layered cornice.
 for side in [-1,1]:
  var x=side*8.2
  for z in [85.33,86.67]:
   for j in range(5):
    var px=x-4.8+j*2.4
    box(Vector3(px,Land.height(id,0,86)+2.8,z),Vector3(.31,5.1,.18),brass)
  for j in range(5):
   box(Vector3(x,Land.height(id,0,86)+5.92+j*.22,86),Vector3(11.-j*.55,.22,2.3-j*.16),stone)
 # Grand archive façade beyond the navigable terminal: carved stone lintel
 # and tall recessed central arch announce its identity from the arrival seam.
 for side in [-1,1]:
  for j in range(3):
   var x=side*(8.+j*5.2)
   box(Vector3(x,6.2,108.),Vector3(4.95,12.4,5.2),stone)
   box(Vector3(x,12.6,107.8),Vector3(5.4,.55,5.7),brass)
   # Load-bearing upper masonry joins the cornice to the solid side piers.
   box(Vector3(x,13.85,108.),Vector3(4.96,2.50,5.3),stone)
   box(Vector3(x,15.07,107.8),Vector3(5.3,.28,5.8),brass)
   box(Vector3(x,6.2,105.3),Vector3(.3,10.7,.2),brass)
 for j in range(17):
  var a=float(j)*PI/16.
  box(Vector3(cos(a)*6.0,8.4+sin(a)*6.0,105.3),Vector3(1.45,.85,.8),stone,Vector3(0,0,a-PI*.5))
 box(Vector3(0,15.4,108.),Vector3(34.,.70,6.4),stone)
 # Huge sandstone silhouette outside the wall, not a blocked route.
 for side in [-1,1]:
  for j in range(3):
   var x=side*(54.+j*10.);var z=18.+j*29.
   var y=outer_height(x,z,0.)
   for k in range(5):
    box(Vector3(x,y+1.55+k*3.1,z),Vector3(12.-k*1.6,3.1,12.-k*1.6),stone)
func astral(stone:Material,pale:Material,dark:Material,light:Material)->void:
 # Observatory instrument dome beyond terminal, faceted rings, foundation,
 # and view slit. Existing walkable star mechanism remains clear.
 var base=Land.point(id,Vector3(0,0,109))
 var center=base+Vector3(0,3.4,9.5)
 var dome=SphereMesh.new();dome.radius=6.7;dome.height=13.4;dome.radial_segments=48;dome.rings=24
 var n:MeshInstance3D=r._mesh(root,dome,center,pale);n.scale.y=.70
 var rim=TorusMesh.new();rim.inner_radius=6.15;rim.outer_radius=6.7;rim.rings=48;rim.ring_segments=8
 r._mesh(root,rim,center,dark)
 var seam_material=dark
 for i in range(16):
  var az=float(i)*TAU/16.
  for j in range(8):
   var a=float(j)*PI/16.;var b=float(j+1)*PI/16.
   var p=center+Vector3(cos(az)*cos(a)*6.77,sin(a)*4.73,sin(az)*cos(a)*6.77)
   var q=center+Vector3(cos(az)*cos(b)*6.77,sin(b)*4.73,sin(az)*cos(b)*6.77)
   strip(p,q,.10,.13,seam_material)
 # Visible protective shelter roof ribs (attached to existing roofs).
 for side in [-1,1]:
  for z in [38.,89.]:
   var x=side*22.;var y:float=Land.gallery_profile(id,Vector2(x,z),8.,10.5 if z==38. else 11.5).floor
   for j in range(7):
    var zp=z-4.5+j*1.5
    strip(Vector3(x-4.,y+4.82,zp),Vector3(x,y+5.75,zp),.22,.2,dark)
    strip(Vector3(x,y+5.75,zp),Vector3(x+4.,y+4.82,zp),.22,.2,dark)
   var roof=material("snow_03",Color.WHITE,.85,0.)
   box(Vector3(x-2,y+5.28,z),Vector3(4.2,.21,10.5),roof,Vector3(0,0,.228))
   box(Vector3(x+2,y+5.28,z),Vector3(4.2,.21,10.5),roof,Vector3(0,0,-.228))
   for j in range(3):box(Vector3(x+side*3.7,y+3.68,z-3+j*3),Vector3(.20,.24,.48),light)
 # Scanned high-relief rock cliff silhouettes outside the physical perimeter.
 for side in [-1,1]:
  for j in range(3):
   var x=side*(42.+j*5.);var z=24.+j*32.
   r.dressing.place(root,id,"rock_face_01",Vector3(x,Land.height(id,side*36,z)-2.,z),14.+j*4.,side*.8,false,false)

func legacy()->void:
 # Authored silhouettes using existing licensed industrial and masonry kits.
 # Keep original seals, guardian positions, hazard lanes and collision intact.
 var brass=r._mat(Color(.38,.29,.13),.43,.64)
 var light=r._mat(r.realm.color,.32,.25,.75)
 var masonry=material("large_sandstone_blocks",Color(.84,.77,.70),.82,.0)
 if id=="clockwork":
  var steel=r._mat(Color(.16,.23,.29),.39,.65)
  for side in [-1,1]:
   for z in [13.,30.,47.]:
    # Overhead service bridges entirely behind the existing perimeter.
    var x=side*40.
    var sy=8.+float(int(z)%4)
    box(Vector3(x,sy,z),Vector3(8.,.65,4.8),steel)
    for k in [-1,1]:
     box(Vector3(x+k*3.6,sy*.5,z),Vector3(.6,sy,.75),steel)
     strip(Vector3(x+k*3.6,sy+2,z-2.1),Vector3(x-k*3.6,sy+.2,z-2.1),.22,.22,brass)
    for j in range(6):
     box(Vector3(x-3.+j*1.2,sy+1.35,z-2.3),Vector3(.09,.9,.14),steel)
    strip(Vector3(x-3.8,sy+1.9,z-2.3),Vector3(x+3.8,sy+1.9,z-2.3),.14,.14,brass)
    box(Vector3(x,sy+2.2,z-2.4),Vector3(1.4,.3,.18),light)
    r.dressing.place(root,id,"factory_tall",Vector3(side*37.,0,z+6.),8.8,PI*.5*side,false,false)
 elif id=="verdant":
  var root_mat=r._mat(Color(.18,.29,.17),.87,0.)
  # Forest beyond the wall provides broad, layered crown silhouette.
  for side in [-1,1]:
   for j in range(5):
    var x=side*(36.+j%2*8.);var z=6.+j*11.
    r.frontier.assets.hero_model(root,"poly-real-tree",Vector3(x,0,z),15.+j%3*4.,j*.68,false)
    r.dressing.place(root,id,"ancient_roots",Vector3(side*31.5,0,z+2.),1.8,j*.9,false,false)
   # A series of grounded seed-shrine bases behind perimeter furniture.
   for j in range(3):
    var x=side*27.9;var z=7.+j*16.;var y=Land.height(id,x,z)
    box(Vector3(x,y+.10,z),Vector3(.50,.20,3.5),root_mat)
    box(Vector3(x,y+.24,z),Vector3(.30,.08,2.5),light)
 else:
  # Cairn's existing fortress receives readable stepped roofline and ruins
  # on the far side of its unchanged collision boundary.
  for side in [-1,1]:
   for j in range(4):
    var x=side*(37.+j%2*8.);var z=7.+j*15.
    var h=6.+j%3*3.
    box(Vector3(x,h*.5,z),Vector3(8.,h,8.),masonry)
    for k in range(3):
     box(Vector3(x,h+.35+k*.65,z),Vector3(8.-k*1.15,.65,8.-k*1.15),masonry)
    for k in [-1,1]:
     box(Vector3(x+k*3.5,h-1.3,z-4.1),Vector3(.38,2.8,.22),brass)
    r.dressing.place(root,id,"fort_tower",Vector3(side*33.,0,z+5.),9.8,side*.38,false,false)
