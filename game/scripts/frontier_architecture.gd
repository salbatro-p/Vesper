extends RefCounted
## Authored modular architecture, collision, and surface batches. Every phase publishes
## its real visual geometry and corresponding solid shapes together. No inaccessible
## façade substituted for walkable interior.
const Map=preload("res://scripts/frontier_map.gd")
const TEX="res://assets/textures/frontier_architecture/"
const SITES=[
 {"id":"switchyard_works","kind":"yard","x":104.0,"z":103.0,"half_x":6.0,"half_z":7.0,"region":0,"phases":3},
 {"id":"storm_industry","kind":"yard","x":132.0,"z":126.0,"half_x":6.0,"half_z":7.0,"region":0,"phases":3},
 {"id":"sundered_lab","kind":"lab","x":192.0,"z":35.0,"half_x":8.0,"half_z":8.0,"region":0,"phases":4},
 {"id":"root_shrine","kind":"shrine","x":334.0,"z":35.0,"half_x":8.0,"half_z":8.0,"region":1,"phases":3},
 {"id":"giant_court","kind":"court","x":503.0,"z":40.0,"half_x":10.0,"half_z":8.0,"region":2,"phases":3}
]
var group:Node3D
var body:StaticBody3D
var tools:Dictionary={}
var mats:Dictionary
var unit_box:=BoxMesh.new()
var cylinder:=CylinderMesh.new()
var foundation_height:=0.0
var world:Node
var center:=Vector2.ZERO
var shape_count:=0
var part_count:=0
var triangle_count:=0
func _init()->void:
 unit_box.size=Vector3.ONE
 cylinder.top_radius=.5;cylinder.bottom_radius=.5;cylinder.height=1.0;cylinder.radial_segments=16;cylinder.rings=1
static func reserve(x:float,z:float)->bool:
 for d in SITES:
  if absf(x-d.x)<d.half_x+2.2 and z>d.z-d.half_z-2 and z<d.z+d.half_z+7:return true
 return false
static func site_for(id:String)->Dictionary:
 for d in SITES:
  if d.id==id:return d
 return {}
static func top(d:Dictionary)->float:
 var high=-INF
 for x in [-1.0,0.0,1.0]:
  for z in [-1.0,0.0,1.0]:
   high=maxf(high,Map.height(d.x+x*d.half_x,d.z+z*d.half_z))
 return high+.22
static func material_set(director:Node)->Dictionary:
 var out={}
 for spec in [
  ["rust","rusty_metal_sheet",Color(.83,.87,.88),.38,.34],
  ["plate","metal_plate",Color(.88,.91,.92),.36,.50],
  ["moss","mossy_stone_wall",Color(.73,.91,.74),.44,0.0],
  ["ash","rock_wall_08",Color(.55,.51,.46),.49,0.0]]:
  var mat=StandardMaterial3D.new();mat.albedo_color=spec[2];mat.albedo_texture=director._terrain_tex(TEX+spec[1]+"_Diffuse.jpg",director.fallback_color)
  mat.normal_enabled=true;mat.normal_texture=director._terrain_tex(TEX+spec[1]+"_nor_gl.jpg",director.fallback_normal);mat.normal_scale=.56
  mat.roughness_texture=director._terrain_tex(TEX+spec[1]+"_Rough.jpg",director.fallback_rough);mat.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
  mat.metallic=spec[4];mat.uv1_triplanar=true;mat.uv1_scale=Vector3.ONE*spec[3]
  out[spec[0]]=mat
 var stone=StandardMaterial3D.new();stone.albedo_texture=director._terrain_tex("res://assets/textures/quay_Diffuse.jpg",director.fallback_color);stone.albedo_color=Color(.62,.66,.67);stone.roughness=.88;stone.uv1_triplanar=true;stone.uv1_scale=Vector3.ONE*.36
 out["concrete"]=stone
 for spec in [["steel",Color(.105,.155,.18),.40,.60,0.0],["brass",Color(.48,.24,.095),.55,.47,0.0],["warning",Color(.89,.51,.10),.61,.13,0.0],["cyan",Color(.18,.76,1),.34,.22,1.2],["green",Color(.31,.98,.64),.42,.10,.85],["ember",Color(1,.40,.12),.47,.15,.9],["black",Color(.065,.077,.083),.75,.15,0.0],["sand",Color(.43,.35,.25),.78,0.0,0.0]]:
  var m=StandardMaterial3D.new();m.albedo_color=spec[1];m.roughness=spec[2];m.metallic=spec[3]
  if float(spec[4])>0:m.emission_enabled=true;m.emission=spec[1];m.emission_energy_multiplier=spec[4]
  out[spec[0]]=m
 return out
func _mesh(key:String,primitive:Mesh,pos:Vector3,size:Vector3,rotation:Basis=Basis.IDENTITY)->void:
 if not tools.has(key):
  var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_material(mats[key]);tools[key]=st
 tools[key].append_from(primitive,0,Transform3D(rotation.scaled_local(size),pos))
 part_count+=1
func box(pos:Vector3,size:Vector3,key:String,solid:bool=false,rot:Basis=Basis.IDENTITY)->void:
 _mesh(key,unit_box,pos,size,rot)
 if solid:
  var c=CollisionShape3D.new();var sh=BoxShape3D.new();sh.size=size;c.shape=sh;c.transform=Transform3D(rot,pos);body.add_child(c);shape_count+=1
func pipe(a:Vector3,b:Vector3,r:float,key:String,solid:bool=false)->void:
 var delta=b-a;var length=delta.length()
 if length<.015:return
 var up=delta/length
 var side=up.cross(Vector3.RIGHT if absf(up.x)<.9 else Vector3.FORWARD).normalized()
 var rot=Basis(side,up,side.cross(up).normalized())
 _mesh(key,cylinder,(a+b)*.5,Vector3(r*2,length,r*2),rot)
 if solid:
  var c=CollisionShape3D.new();var sh=CylinderShape3D.new();sh.radius=r;sh.height=length;c.shape=sh;c.transform=Transform3D(rot,(a+b)*.5);body.add_child(c);shape_count+=1
func girder(a:Vector3,b:Vector3,w:float,key:String,solid:bool=false)->void:
 var d=b-a
 var y=d.normalized();var x=y.cross(Vector3.FORWARD if absf(y.z)<.9 else Vector3.RIGHT).normalized()
 box((a+b)*.5,Vector3(w,d.length(),w),key,solid,Basis(x,y,x.cross(y).normalized()))
func prop(slug:String,pos:Vector3,size:Vector3,yaw:float=0.0,solid:bool=false)->void:
 var model=world.visual(slug,size)
 model.position=pos+Vector3.UP*size.y*.5;model.rotation.y=yaw;group.add_child(model)
 if solid:
  var sh=BoxShape3D.new();sh.size=size
  var c=CollisionShape3D.new();c.shape=sh;c.transform=Transform3D(Basis(Vector3.UP,yaw),model.position);body.add_child(c);shape_count+=1
 part_count+=1
func lamp(pos:Vector3,color:Color,energy:float=1.25,reach:float=6.5)->void:
 var light=OmniLight3D.new();light.position=pos;light.light_color=color;light.light_energy=energy;light.omni_range=reach;light.omni_attenuation=1.45;light.shadow_enabled=false
 light.distance_fade_enabled=true;light.distance_fade_begin=23;light.distance_fade_length=11;group.add_child(light)
func label(text0:String,pos:Vector3,col:Color,scale0:float=.012)->void:
 var l=Label3D.new();l.text=text0;l.position=pos;l.font_size=48;l.pixel_size=scale0;l.modulate=col;l.outline_size=6;l.visibility_range_end=58;group.add_child(l)
func floor_at(px:float,pz:float)->float:return Map.height(center.x+px,center.y+pz)-foundation_height
func ramp(x:float,z1:float,z2:float,y1:float,y2:float,width:float,key:String)->void:
 var diff=y2-y1;var dz=z2-z1
 var len=Vector2(dz,diff).length()
 var angle=atan2(-diff,dz)
 box(Vector3(x,(y1+y2)*.5-.14,(z1+z2)*.5),Vector3(width,.28,len),key,true,Basis(Vector3.RIGHT,angle))
func foundation(d:Dictionary,key:String)->void:
 var hx=float(d.half_x);var hz=float(d.half_z)
 var low=INF
 for x in [-hx,hx]:
  for z in [-hz,hz]:low=minf(low,floor_at(x,z))
 var depth=maxf(.32,-low+.1)
 box(Vector3(0,-depth*.5,0),Vector3(hx*2,depth,hz*2),key,true)
 box(Vector3(0,-.025,0),Vector3(hx*2-.1,.05,hz*2-.1),"plate" if d.kind=="lab" or d.kind=="yard" else key,false)
 var end_y=floor_at(0,hz+6.0)+.04
 ramp(0,hz-.05,hz+6.0,0.01,end_y,4.6,key)
 # Raised landing edges visibly warn of changes in elevation.
 for s in [-1,1]:
  box(Vector3(s*(hx-.28),.12,0),Vector3(.21,.24,hz*2-.5),key,true)
func rail(a:Vector3,b:Vector3,key:String="steel")->void:
 var d=b-a;var count=maxi(1,ceili(d.length()/2.2))
 for i in range(count+1):
  var q=a+d*float(i)/count
  box(q+Vector3.UP*.49,Vector3(.10,.98,.10),key,true)
 girder(a+Vector3.UP*.94,b+Vector3.UP*.94,.12,key,true)
 girder(a+Vector3.UP*.45,b+Vector3.UP*.45,.09,key,false)
func lab(d:Dictionary,phase:int)->void:
 if phase==0:
  foundation(d,"concrete")
  # Open three-aisle interior and legible front opening. Structural walls are
  # actual segments, with window and doorway spaces rather than filled box collision.
  for x in [-8.0,8.0]:
   for z in [-6.7,-2.1,2.1,6.7]:box(Vector3(x,2.8,z),Vector3(.44,5.6,.42),"steel",true)
   for z in [-6.1,-2.1,2.1,6.1]:
    box(Vector3(x,1.05,z),Vector3(.24,2.10,3.8),"rust",true)
    box(Vector3(x,4.75,z),Vector3(.24,1.4,3.8),"rust",true)
   box(Vector3(x,3.1,0),Vector3(.28,.16,15.5),"steel",true)
  for x in [-6.0,-2.0,2.0,6.0]:
   box(Vector3(x,2.6,-7.8),Vector3(3.8,5.2,.30),"rust",true)
  for x in [-4.0,0.0,4.0]:box(Vector3(x,2.60,-7.8),Vector3(.26,5.2,.33),"steel",true)
  for x in [-5.7,5.7]:
   box(Vector3(x,2.65,7.8),Vector3(3.9,5.30,.30),"rust",true)
  box(Vector3(0,5.04,7.8),Vector3(7.4,.72,.44),"steel",true)
  for x in [-3.75,3.75]:box(Vector3(x,2.6,7.8),Vector3(.46,5.2,.46),"steel",true)
 if phase==1:
  # Steel trusses and selective intact roof sheets (open storm-damaged bay).
  for z in [-7.5,-3.6,0.4,4.4,7.7]:
   girder(Vector3(-8,5.4,z),Vector3(0,7.2,z),.25,"steel",true)
   girder(Vector3(0,7.2,z),Vector3(8,5.4,z),.25,"steel",true)
   girder(Vector3(-8,5.4,z),Vector3(8,5.4,z),.24,"steel",true)
   for i in range(-3,4):
    var x=float(i)*2.0
    girder(Vector3(x,5.4,z),Vector3(x+1.0,7.2-absf(x+1)*.225,z),.105,"steel")
  for sign0 in [-1,1]:
   for z in [-5.5,-1.6,6.0]:
    box(Vector3(sign0*4.0,6.40,z),Vector3(8.1,.17,3.7),"rust",true,Basis(Vector3.FORWARD,-sign0*.22))
  for x in [-7.0,7.0]:
   box(Vector3(x,5.38,0),Vector3(.42,.38,15.8),"steel",true)
  label("SUNDERED LAB   /   02",Vector3(0,5.04,8.04),Color(.45,.85,1),.011)
  for x in [-3.9,3.9]:box(Vector3(x,4.12,8.07),Vector3(.11,.97,.09),"cyan")
 if phase==2:
  # Genuine accessible mezzanine, a continuous ramp with rails, supported deck.
  box(Vector3(5.4,2.38,-3.2),Vector3(4.5,.32,7.5),"plate",true)
  for z in [-6.6,-.1]:
   box(Vector3(3.2,1.16,z),Vector3(.25,2.32,.25),"steel",true)
   box(Vector3(7.4,1.16,z),Vector3(.25,2.32,.25),"steel",true)
  ramp(5.4,.55,6.0,2.54,.02,3.1,"plate")
  rail(Vector3(3.18,2.55,-6.75),Vector3(3.18,2.55,.48))
  rail(Vector3(7.55,2.55,-6.75),Vector3(7.55,2.55,.48))
  rail(Vector3(3.18,2.55,-6.75),Vector3(7.55,2.55,-6.75))
  rail(Vector3(3.83,2.55,.55),Vector3(3.83,.02,6.0))
  rail(Vector3(6.97,2.55,.55),Vector3(6.97,.02,6.0))
  # Machinery: low cover and genuine solid cabinets on opposing wall.
  for z in [-5.4,-2.6,.3]:
   box(Vector3(-6.3,.83,z),Vector3(2.05,1.66,1.35),"rust",true)
   box(Vector3(-6.3,.85,z+.70),Vector3(1.8,1.35,.09),"black")
   for i in range(4):box(Vector3(-6.95+i*.42,.78,z+.76),Vector3(.10,.29,.055),"cyan" if i==2 else "steel")
  box(Vector3(-5.2,.83,4.7),Vector3(3.0,.20,1.65),"plate",true)
  for x in [-6.5,-3.9]:
   box(Vector3(x,.42,4.7),Vector3(.16,.84,1.5),"steel",true)
  prop("desktop-computer-monitor",Vector3(-5.7,.94,4.7),Vector3(.64,.52,.22),PI)
  world.field_art.place(group,"vintage_radio_transceiver",Vector3(-4.5,.93,4.7),.32,PI,false)
  world.field_art.place(group,"industrial_wall_sconce",Vector3(-7.75,2.8,4.7),.35,PI*.5,false)
  prop("wooden-crate",Vector3(-5.8,0,2.3),Vector3(.84,.75,.83),.12,true)
  prop("wooden-crate",Vector3(-6.8,0,2.25),Vector3(.72,.66,.68),-.10,true)
  prop("sci-fi-computer-terminal",Vector3(-3.8,0,-5.6),Vector3(.83,1.5,.72),0,true)
 if phase==3:
  # Pipe work, flanges, angled conduits and insulated manifolds; decoration is
  # separate from large walk-critical collision. Pipes overhead remain clear.
  for z in [-4.8,-.1,4.3]:
   pipe(Vector3(-7.0,2.2,z),Vector3(-7.0,4.2,z),.13,"brass",true)
   pipe(Vector3(-7.0,4.2,z),Vector3(-4.7,4.2,z),.13,"brass")
   pipe(Vector3(-4.7,4.2,z),Vector3(-4.7,4.2,z+.18),.20,"steel")
  for x in [-6.8,-5.9,-5.0]:
   pipe(Vector3(x,4.24,-6.7),Vector3(x,4.24,6.4),.112,"brass")
   for z in [-5.6,-2.8,0.0,2.8,5.6]:pipe(Vector3(x,4.24,z-.09),Vector3(x,4.24,z+.09),.18,"steel")
  for z in [-6.3,-2.3,1.7,5.7]:
   box(Vector3(0,5.20,z),Vector3(2.5,.11,.17),"cyan")
   for s in [-1,1]:box(Vector3(s*2.45,.027,z),Vector3(.07,.012,2.9),"warning")
  lamp(Vector3(0,4.8,-3),Color(.49,.80,1),1.25,8.3)
  lamp(Vector3(0,4.9,4),Color(.74,.89,1),.9,7.8)
  for x in [-3,-2,-1,0,1,2,3]:box(Vector3(x,.043,7.05),Vector3(.55,.012,.16),"warning",false,Basis(Vector3.UP,.35))
func yard(d:Dictionary,phase:int)->void:
 if phase==0:
  foundation(d,"concrete")
  # Silo yard and maintenance gantry, with open walk-through center.
  for x in [-4.35,4.35]:
   pipe(Vector3(x,.2,-3.7),Vector3(x,7.9,-3.7),1.65,"rust",true)
   pipe(Vector3(x,7.9,-3.7),Vector3(x,8.12,-3.7),1.79,"steel")
   for y in [.3,2.25,4.5,6.75,7.8]:pipe(Vector3(x,y-.095,-3.7),Vector3(x,y+.095,-3.7),1.73,"steel")
  for x in [-4.0,0.0,4.0]:box(Vector3(x,2.60,-7.8),Vector3(.26,5.2,.33),"steel",true)
  for x in [-5.7,5.7]:
   for z in [1.0,5.4]:
    box(Vector3(x,2.9,z),Vector3(.32,5.8,.44),"steel",true)
    box(Vector3(x,.17,z),Vector3(.85,.34,.85),"concrete",true)
  for z in [1.0,5.4]:
   girder(Vector3(-5.7,5.8,z),Vector3(5.7,5.8,z),.30,"steel",true)
   for x in range(-5,6,2):
    girder(Vector3(x,5.8,z),Vector3(x+1,6.65,z),.11,"steel")
  box(Vector3(0,6.65,3.2),Vector3(11.8,.12,.26),"steel")
 if phase==1:
  for sign0 in [-1,1]:
   var x=sign0*4.35
   pipe(Vector3(x,8.1,-3.7),Vector3(x,9.9,-3.7),.58,"rust",true)
   pipe(Vector3(x,9.9,-3.7),Vector3(x,10.04,-3.7),.74,"steel")
   pipe(Vector3(x,1.0,-1.9),Vector3(x,3.5,-1.9),.26,"brass",true)
   pipe(Vector3(x,3.5,-1.9),Vector3(x,3.5,1.1),.26,"brass")
   for i in range(4):
    var z=-1.9+i
    pipe(Vector3(x,3.5,z-.08),Vector3(x,3.5,z+.08),.34,"steel")
   for z in [2.0,4.5]:
    box(Vector3(sign0*4.43,.7,z),Vector3(1.62,1.4,1.5),"rust",true)
    box(Vector3(sign0*4.43,1.05,z+.78),Vector3(1.1,.25,.055),"black")
   for j in range(1,11):girder(Vector3(x-1.62,j*.52,-2.1),Vector3(x-1.16,j*.52,-2.1),.075,"steel")
  pipe(Vector3(-4.35,4.1,-1.9),Vector3(4.35,4.1,-1.9),.24,"brass")
  for x in [-3.5,-1.2,1.2,3.5]:pipe(Vector3(x-.09,4.1,-1.9),Vector3(x+.09,4.1,-1.9),.35,"steel")
 if phase==2:
  for x in [-5.65,5.65]:
   for z in [1,5.4]:
    box(Vector3(x,5.47,z+.23),Vector3(.20,.85,.10),"warning")
    box(Vector3(x,5.18,z+.30),Vector3(.18,.16,.1),"cyan")
  for x in [-1.8,1.8]:
   box(Vector3(x,.035,3.1),Vector3(.09,.02,6.5),"warning")
  prop("wooden-crate",Vector3(-3.3,0,5.6),Vector3(.68,.67,.65),.20,true)
  world.field_art.place(group,"barrel_03",Vector3(5.02,0,-.15),.92,0,true)
  world.field_art.place(group,"vintage_radio_transceiver",Vector3(4.43,1.4,2.0),.28,0,false)
  label("ION / MAINTENANCE",Vector3(0,5.8,5.55),Color(.38,.82,1),.010)
func arch(x:float,z:float,y:float,r:float,key:String,width:float)->void:
 # Actual wedge-shaped stone voussoirs; continuous compression arch silhouette,
 # small mortar seams, true convex collider for each wedge.
 for i in range(13):
  var a=float(i)*PI/13+.004
  var b=float(i+1)*PI/13-.004
  var corners=PackedVector3Array()
  for zz in [-.66,.66]:
   for ang in [a,b]:
    for rad in [r-width*.5,r+width*.5]:
     corners.append(Vector3(x+cos(ang)*rad,y+sin(ang)*rad,z+zz))
  var mean=Vector3.ZERO
  for v in corners:mean+=v
  mean/=8.0
  var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
  for face in [[0,1,3,2],[4,6,7,5],[0,4,5,1],[2,3,7,6],[0,2,6,4],[1,5,7,3]]:
   var p0:Vector3=corners[face[0]];var p1:Vector3=corners[face[1]];var p2:Vector3=corners[face[2]]
   var normal=(p1-p0).cross(p2-p0).normalized()
   var outward=(p0+p1+p2+corners[face[3]])*.25-mean
   if normal.dot(outward)<0:normal=-normal
   var order=[0,1,2,0,2,3]
   if (p1-p0).cross(p2-p0).dot(normal)>0:order=[0,2,1,0,3,2]
   for j in order:
    st.set_normal(normal);st.set_uv([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN][j]);st.add_vertex(corners[face[j]])
  st.generate_tangents();st.index()
  var wedge=st.commit()
  # Isolate this authored indexed surface from primitive batches. Mixing indexed
  # and unindexed SurfaceTool geometry rendered only the legacy primitive indices.
  var wedge_key=key+"_arch";mats[wedge_key]=mats[key];_mesh(wedge_key,wedge,Vector3.ZERO,Vector3.ONE)
  var collision=CollisionShape3D.new();var shape=ConvexPolygonShape3D.new();shape.points=corners;collision.shape=shape;body.add_child(collision);shape_count+=1
func pillar(x:float,z:float,h:float,key:String,wide:float=1.3)->void:
 box(Vector3(x,.22,z),Vector3(wide*1.36,.44,wide*1.36),key,true)
 box(Vector3(x,.52,z),Vector3(wide*1.05,.20,wide*1.05),key,true)
 var shaft=maxf(.4,h-1.12)
 pipe(Vector3(x,.62,z),Vector3(x,.62+shaft,z),wide*.41,key,true)
 for y in [.65,h-.50]:pipe(Vector3(x,y-.10,z),Vector3(x,y+.10,z),wide*.49,key)
 box(Vector3(x,h-.25,z),Vector3(wide*1.20,.46,wide*1.20),key,true)
func shrine(d:Dictionary,phase:int)->void:
 if phase==0:
  foundation(d,"moss")
  # Open front, shrine floor / aisle accessible in normal movement.
  for x in [-6.2,6.2]:
   for z in [-6,0,6]:pillar(x,z,4.6,"moss",1.35)
   box(Vector3(x,4.5,0),Vector3(1.45,.58,13.0),"moss",true)
  for z in [-6.1,6.1]:
   for x in [-3.1,3.1]:pillar(x,z,3.65,"moss",1.02)
   arch(0,z,3.1,3.10,"moss",.84)
  # Side parapets and rear aperture allow natural exits.
  for x in [-7.55,7.55]:
   for z in [-4.2,4.2]:box(Vector3(x,.62,z),Vector3(.85,1.24,4.2),"moss",true)
 if phase==1:
  # Elevated altar with actual clear approach; stones shaped in a deliberate motif.
  box(Vector3(0,.35,-4.8),Vector3(7.2,.70,4.4),"moss",true)
  ramp(0,-2.62,.0,.71,.0,3.0,"moss")
  box(Vector3(0,1.15,-5.1),Vector3(2.4,.90,1.9),"ash",true)
  box(Vector3(0,1.67,-5.1),Vector3(2.75,.18,2.24),"moss",true)
  pipe(Vector3(0,1.78,-5.1),Vector3(0,2.55,-5.1),.24,"green")
  for x in [-2.45,2.45]:
   box(Vector3(x,.93,-6.1),Vector3(.65,1.86,.65),"moss",true)
   box(Vector3(x,1.79,-5.74),Vector3(.24,.35,.065),"green")
  for side in [-1,1]:
   for i in range(6):
    box(Vector3(side*5.85,2.4+i*.27,6.75),Vector3(.08,.15,.07),"green")
    box(Vector3(side*5.85,2.47+i*.27,6.76),Vector3(.27,.08,.065),"green")
 if phase==2:
  # Broken roof stonework, capstones and green insets. No canopy over whole temple.
  for side in [-1,1]:
   for i in range(4):
    var z=-6.0+i*3.8
    box(Vector3(side*5.0,4.90,z),Vector3(3.0,.38,2.8),"moss",true,Basis(Vector3.FORWARD,side*.12))
  for z in [-6.1,6.1]:
   box(Vector3(0,6.4,z),Vector3(1.3,.70,1.8),"ash",true)
  prop("quartz-crystal-cluster",Vector3(-4.65,0,-4.0),Vector3(1.4,1.25,1.1),.4,true)
  prop("quartz-crystal-cluster",Vector3(4.65,0,-4.0),Vector3(1.24,1.05,1.16),-.7,true)
  for x in [-1.8,1.8]:world.field_art.place(group,"brass_diya_lantern",Vector3(x,.7,-5.0),.58,0,false)
  lamp(Vector3(0,2.30,-5.0),Color(.32,1,.50),1.3,5.3)
  label("ROOT SHRINE",Vector3(0,3.30,6.94),Color(.52,1,.68),.012)
func court(d:Dictionary,phase:int)->void:
 if phase==0:
  foundation(d,"ash")
  # Monumental, broken but structurally coherent colonnade framing the Titan approach.
  for x in [-8.4,8.4]:
   for z in [-6.2,1.0,6.5]:
    var h=7.6 if z!=1.0 else 5.1
    pillar(x,z,h,"ash",2.0)
  for x in [-5.6,5.6]:pillar(x,-6.4,8.5,"ash",2.1)
  arch(0,-6.4,5.5,5.6,"ash",1.40)
  for x in [-8.4,8.4]:
   box(Vector3(x,.68,0),Vector3(1.10,1.36,9.5),"ash",true)
 if phase==1:
  # The gate is OPEN; massive central opening and connected approach ramp.
  for s in [-1,1]:
   var x=8.4*s;box(Vector3(x,7.68,-3),Vector3(2.4,.72,6.9),"ash",true)
   box(Vector3(x,5.25,3.4),Vector3(2.18,.60,5.8),"ash",true,Basis(Vector3.FORWARD,s*.10))
   var obl=x*.65
   box(Vector3(obl,.45,3.5),Vector3(2.0,.9,2.0),"ash",true)
   box(Vector3(obl,2.0,3.5),Vector3(.95,2.5,.95),"ash",true,Basis(Vector3.UP,.12*s))
   var rot=Basis(Vector3.FORWARD,s*.20)
   box(Vector3(obl,3.47,3.5),Vector3(.83,.73,.83),"ash",true,rot)
   # Broken relief signal lines inset along the plinth.
   box(Vector3(obl,.65,4.52),Vector3(1.4,.12,.035),"ember")
   for i in range(6):
    box(Vector3(obl-.52+i*.21,1.56+(i%2)*.2,4.02),Vector3(.085,.26,.035),"brass")
 if phase==2:
  box(Vector3(0,10.96,-6.4),Vector3(2.0,.92,1.85),"ash",true)
  box(Vector3(0,10.96,-5.40),Vector3(.64,.53,.06),"ember",false,Basis(Vector3.BACK,PI/4))
  for side in [-1,1]:
   for i in range(3):
    box(Vector3(side*(6.45+i*.78),.04,7.15),Vector3(.23,.025,1.1),"brass")
  prop("ancient-egyptian-obelisk",Vector3(-6.4,0,-1),Vector3(1.24,5.5,1.24),.32,true)
  prop("ancient-egyptian-obelisk",Vector3(6.4,0,-1),Vector3(1.24,5.5,1.24),-.22,true)
  for side in [-1,1]:world.field_art.place(group,"brass_diya_lantern",Vector3(side*8.4,1.36,3.8),.60,0,false)
  label("GIANT'S COURT",Vector3(0,5.50,-5.55),Color(1,.60,.28),.016)
func build(parent:Node3D,d:Dictionary,phase:int,materials:Dictionary)->Dictionary:
 mats=materials;world=parent.director.world;center=Vector2(d.x,d.z);foundation_height=top(d)
 group=Node3D.new();group.name="Arch_%s_%02d"%[d.id,phase]
 group.position=Vector3(center.x-parent.position.x,foundation_height,center.y-parent.position.z);parent.add_child(group)
 group.set_meta("site_id",d.id);group.set_meta("phase",phase);group.set_meta("floor_y",foundation_height)
 body=StaticBody3D.new();body.name="PhysicalStructure";body.collision_layer=1;body.collision_mask=1;group.add_child(body)
 match String(d.kind):
  "lab":lab(d,phase)
  "yard":yard(d,phase)
  "shrine":shrine(d,phase)
  "court":court(d,phase)
 for key in tools:
  var mesh: ArrayMesh=tools[key].commit()
  if mesh==null:continue
  var n=MeshInstance3D.new();n.name="Surface_"+key;n.mesh=mesh;n.material_override=materials[key];group.add_child(n)
  n.visibility_range_end=180
  if key in ["cyan","green","ember"]:n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  var ni=mesh.surface_get_array_index_len(0)
  triangle_count+=int((ni if ni>0 else mesh.surface_get_array_len(0))/3)
 group.set_meta("parts",part_count);group.set_meta("shapes",shape_count)
 return {"parts":part_count,"shapes":shape_count,"surfaces":tools.size(),"triangles":triangle_count}
