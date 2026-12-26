extends RefCounted
## Authored Chapter II horizon architecture. Large solids occupy surveyed
## outer pads; smaller ribs/tessellation share spatial MultiMesh batches.
## Main route, terminal, charge pads, gate and collision constraints unchanged.
const Data=preload("res://scripts/chronology_data.gd")
const Land=preload("res://scripts/chronology_landscape.gd")
var r:Node3D
var metal:Material
var masonry:Material
var trim:Material
var glow:Material
var root:Node3D
var records:Array[Dictionary]=[]
func coordinate(q:Vector2)->Vector3:return Vector3(q.x,Land.mesh_height(r.realm.id,q.x,q.y),q.y)
func box(at:Vector3,size:Vector3,m:Material,solid:bool=true,yaw:=0.0)->Node3D:
 var b=r._box(root,at,size,m,solid,yaw)
 b.name="MonumentSolid" if solid else "MonumentCladding"
 if solid:
  b.set_meta("p19_solid",true)
  records.append({"node":b,"size":size,"at":at})
 return b
func column(at:Vector3,radius:float,h:float,m:Material)->Node3D:
 var body=r._column(root,at,radius,h,m,12);body.name="MonumentPier";body.set_meta("p19_solid",true)
 records.append({"node":body,"size":Vector3(radius*2,h,radius*2),"at":at+Vector3.UP*h*.5})
 return body
func batches(name0:String,transforms:Array,material0:Material)->void:
 if transforms.is_empty():return
 var mesh=BoxMesh.new();mesh.size=Vector3.ONE
 var mm=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=transforms.size()
 for i in range(transforms.size()):mm.set_instance_transform(i,transforms[i])
 var m=MultiMeshInstance3D.new();m.name=name0;m.multimesh=mm;m.material_override=material0;m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 m.visibility_range_end=90.;root.add_child(m)
func t(at:Vector3,size:Vector3,yaw:=0.0)->Transform3D:
 return Transform3D(Basis(Vector3.UP,yaw).scaled(size),at)
func ring(at:Vector3,radius:float,width:float,m:Material,vertical:=false)->void:
 var geom=TorusMesh.new();geom.inner_radius=radius-width;geom.outer_radius=radius;geom.rings=36;geom.ring_segments=8
 var a=r._mesh(root,geom,at,m);a.name="MonumentHalo";a.rotation.x=PI*.5 if vertical else 0.
func footing(q:Vector2,w:float,l:float)->Vector3:
 var roof=Land.gallery_profile(r.realm.id,q,w,l)
 var top:float=roof.floor;var bottom:float=roof.low-.15
 var b=box(Vector3(q.x,(top+bottom)*.5,q.y),Vector3(w,top-bottom,l),masonry,true)
 b.name="MonumentSurveyedFooting";b.set_meta("p19_ground",{"high":top-.085,"low":bottom+.15,"top":top,"bottom":bottom,"width":w,"length":l})
 return Vector3(q.x,top,q.y)
func storm(q:Vector2,index:int,side:int)->void:
 # Repeater assembly: tiered central magnetic column, suspended gantry,
 # massive structural bracing and shared ceramic insulator rings.
 var b=footing(q,9.2,8.4);var height0=8.2+index*1.55
 column(b,1.02,height0,metal)
 for y in [1.2,3.1,5.0,height0-.6]:
  ring(b+Vector3.UP*y,1.5,.21,trim)
  ring(b+Vector3.UP*(y+.14),1.36,.09,glow)
 var supports=[]
 for x in [-3.4,3.4]:
  box(b+Vector3(x,3.2,0),Vector3(.48,6.4,.66),metal)
  box(b+Vector3(x,.23,0),Vector3(1.1,.46,1.2),masonry)
  for j in range(7):supports.append(t(b+Vector3(x,.6+j*.78,-.4),Vector3(.70,.08,.20)))
  for z in [-2.8,2.8]:
   var arm=box(b+Vector3(x,3.7,z*.5),Vector3(.23,6.9,.26),trim)
   arm.rotation.x=atan2(z,6.9)
 box(b+Vector3(0,6.6,0),Vector3(7.9,.49,.87),metal)
 box(b+Vector3(0,6.32,0),Vector3(7.65,.14,.36),glow,false)
 # Visible chimney and circuit cabinet; exact existing licensed facade on rear.
 r.dressing.place(root,r.realm.id,"factory_window",b+Vector3(0,0,3.45),5.0,0.,true,false)
 for j in range(5):supports.append(t(b+Vector3(-2.7+j*1.35,.09,-3.65),Vector3(.95,.07,.19)))
 batches("StormCeramicRibs",supports,trim)
 r._label(root,b+Vector3(0,7.55,0),["THE FIELD ARRAY","THE CURRENT BRIDGE","THE THUNDER ENGINE"][index],r.realm.color,29)
func silva(q:Vector2,index:int,side:int)->void:
 # Living amphitheatre: root sculpture, real trunk silhouettes and stone
 # footing are distinct from the steel repeaters.
 var b=footing(q,10.0,8.6)
 for x in [-3.6,3.6]:
  var at=b+Vector3(x,0,1.1)
  r.dressing.place(root,r.realm.id,"ancient_roots",at,7.0+index*.8,side*.6+x*.11,true,false)
  column(b+Vector3(x,0,-2.9),.67,5.4,metal)
  ring(b+Vector3(x,4.73,-2.9),.96,.13,trim)
 # Stone henge in a half circle. Every vertical support is a real collider.
 var paving=[]
 for k in range(5):
  var a=(float(k)/4.)*PI
  var at=b+Vector3(cos(a)*3.0,0,sin(a)*2.65)
  column(at,.38,2.8+sin(a)*2.5,masonry)
  ring(at+Vector3.UP*(2.65+sin(a)*2.5),.57,.10,glow)
 for k in range(11):
  var a=k*TAU/11.
  paving.append(t(b+Vector3(cos(a)*2.35,.065,sin(a)*2.35),Vector3(.72,.08,.25),-a))
 batches("NomadStoneInlay",paving,trim)
 for x in [-4.0,4.0]:
  r.dressing.place(root,r.realm.id,"weathered_boulder",b+Vector3(x,0,2.6),1.85,side*.7,true,false)
  for j in range(3):r.dressing.place(root,r.realm.id,"fern_"+str(j),b+Vector3(x*.65+j*.15,0,-1.2+j*.6),.65+j*.12,.6*j,false,false)
 ring(b+Vector3(0,4.8,-.1),2.2,.18,trim,true)
 ring(b+Vector3(0,4.8,-.08),1.36,.055,glow,true)
 r._label(root,b+Vector3(0,7.2,0),["THE SEED COURT","THE RAIN CHOIR","THE ROOT SANCTUM"][index],r.realm.color,29)
func ember(q:Vector2,index:int,side:int)->void:
 # Titan bastion: staggered textured masonry courses, actual fortress
 # towers, buttresses and a bronze circular herald over a fortified court.
 var b=footing(q,10.5,9.0)
 for x in [-3.55,3.55]:
  r.dressing.place(root,r.realm.id,"fort_tower",b+Vector3(x,0,2.0),8.4+index*.95,side*.16,true,false)
  box(b+Vector3(x*.89,1.9,-2.6),Vector3(.88,3.8,1.25),masonry,true)
  box(b+Vector3(x*.89,4.02,-2.6),Vector3(1.51,.48,1.81),trim)
 # A real central brick partition on back of the court, not the original route.
 box(b+Vector3(0,2.8,3.2),Vector3(5.8,5.6,1.1),masonry,true)
 box(b+Vector3(0,5.65,3.2),Vector3(6.4,.48,1.4),trim)
 var battlements=[]
 for j in range(7):battlements.append(t(b+Vector3(-2.8+j*.93,6.17,3.2),Vector3(.48,.66,1.17)))
 for j in range(10):
  var a=j*TAU/10
  battlements.append(t(b+Vector3(cos(a)*1.98,4.1+sin(a)*1.98,2.58),Vector3(.23,.37,.17)))
 batches("TitanBronzeCrenellation",battlements,trim)
 ring(b+Vector3(0,4.1,2.49),2.02,.23,trim,true)
 ring(b+Vector3(0,4.1,2.36),1.15,.095,glow,true)
 var core=PrismMesh.new();core.size=Vector3(.68,1.44,.26);r._mesh(root,core,b+Vector3(0,4.1,2.27),glow)
 for x in [-2.6,2.6]:
  var altar=b+Vector3(x,0,-3.1);column(altar,.50,1.3,metal)
  ring(altar+Vector3.UP*1.4,.72,.10,glow)
 r._label(root,b+Vector3(0,7.05,2.2),["THE BRONZE VIGIL","THE OATH WALL","THE DAWN BASTION"][index],r.realm.color,29)
func skyline(id:String,ext:Vector2)->void:
 # Wide layered ridges beyond actual physical bounds, not fictitious playable
 # areas. Low-poly continuous silhouettes occlude the bright retaining wall
 # horizon while the native walls/collision remain unchanged.
 var vista=r._mat(Color(.13,.22,.29) if id=="stormworks" else Color(.11,.25,.15) if id=="silva" else Color(.34,.13,.095),.86,.04)
 for side in [-1,1]:
  for row in range(2):
   var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
   for j in range(20):
    var z0=-12.+j*(ext.y+38.)/20.;var z1=-12.+(j+1)*(ext.y+38.)/20.
    var base=side*(ext.x+4.+row*13.)
    var crest=side*(ext.x+13.+row*24.)
    var height0=7.+row*5.+4.*absf(sin(j*.79+row))
    var height1=7.+row*5.+4.*absf(sin((j+1)*.79+row))
    if id=="silva":height0+=8.*absf(sin(j*.43));height1+=8.*absf(sin((j+1)*.43))
    var a=Vector3(base,-1,z0);var b=Vector3(base,-1,z1);var c=Vector3(crest,height1,z1);var d=Vector3(crest,height0,z0)
    var e=Vector3(crest+side*16.,-1,z0);var f=Vector3(crest+side*16.,-1,z1)
    for v in ([a,b,c,a,c,d,d,c,f,d,f,e] if side>0 else [a,c,b,a,d,c,d,f,c,d,e,f]):st.add_vertex(v)
   st.generate_normals();var silhouette=r._mesh(root,st.commit(),Vector3.ZERO,vista);silhouette.name="DistantCulturalRidge"
 # A narrow end-landscape beyond the playable final wall.
 var bg=r._mat(Color(.15,.25,.31) if id=="stormworks" else Color(.14,.29,.17) if id=="silva" else Color(.32,.15,.10),.9,.02)
 for i in range(7):
  var at=Vector3(-ext.x+7.+i*(ext.x*2.-14.)/6.,-1.,ext.y+9.+i%2*6.)
  var height0=10.+4.*absf(sin(i*1.9))
  var shape=PrismMesh.new();shape.size=Vector3(19.,height0,22.);r._mesh(root,shape,at+Vector3.UP*height0*.5,bg).rotation.y=i*.43
func roadside(id:String)->void:
 # Add interstitial silhouettes between the mandatory stations, never within
 # the authored player corridor. Each tall object uses its actual body.
 var ext=Data.extent(id)
 var decorative=[]
 for k in range(4):
  var z=13.+k*(ext.y-25.)/4.
  for side in [-1,1]:
   var x=side*(18.5+3.0*absf(sin(k*1.7+side)))
   if Land.corridor(id,x,z)<6.5:continue
   var at=coordinate(Vector2(x,z))
   if id=="stormworks":
    # Insulated power mast with lower support and low-glow caps.
    var b=r._column(root,at,.38,6.1+float(k%2),metal,8)
    var cap=at+Vector3.UP*(5.65+float(k%2))
    ring(cap,.65,.10,trim);ring(cap+Vector3.UP*.19,.52,.05,glow)
    r._box(root,at+Vector3.UP*.25,Vector3(1.15,.5,1.15),masonry,true)
    for j in range(4):decorative.append(t(at+Vector3(0,1.0+j*1.0,-.32),Vector3(.34,.09,.11)))
   elif id=="silva":
    var tree=r.frontier.assets.hero_model(root,"poly-real-tree",at,13.2+k*.55,.53*k+side,true)
    # If a known mesh has not warmed, a native scanned root remains a real
    # alternative. No synthetic pretend high-poly model.
    if not tree:r.dressing.place(root,id,"ancient_roots",at,8.3,side*.6,true,false)
    for j in range(3):
     var q=Vector2(x+side*(1.7+j*.8),z+1.4+j*.5)
     r.dressing.place(root,id,"fern_"+str(j),coordinate(q),.72+j*.10,j*.7,false,false)
   else:
    r.dressing.place(root,id,"rock_face_01",at,6.+k*.6,side*.8,true,false)
    var altar=coordinate(Vector2(x-side*2.8,z+1.7))
    if Land.corridor(id,altar.x,altar.z)>5.5:
     r._column(root,altar,.65,2.9,masonry,9);ring(altar+Vector3.UP*2.45,.86,.09,trim)
     ring(altar+Vector3.UP*2.72,.72,.06,glow)
 if id=="stormworks":batches("RoadsideInsulatorDetail",decorative,trim)
func build(owner0:Node3D,incremental:bool=false)->Array[Dictionary]:
 r=owner0;records=[];root=Node3D.new();root.name="P19Monuments";r.realm_root.add_child(root)
 var art=r.world.field_art;var id:String=r.realm.id
 if id=="stormworks":
  metal=art.surface("seaworn_sandstone_brick",Color(.39,.55,.61),.52,.42);masonry=art.surface("seaworn_sandstone_brick",Color(.59,.72,.75),.1);trim=r._mat(Color(.48,.66,.72),.30,.6)
 elif id=="silva":
  metal=art.surface("weathered_planks",Color(.55,.72,.45),.03,.79);masonry=art.surface("cobblestone_floor_04",Color(.63,.76,.53),.03,.88);trim=r._mat(Color(.44,.63,.34),.63,.12)
 else:
  metal=art.surface("large_sandstone_blocks",Color(.75,.47,.31),.10,.70);masonry=art.surface("red_sandstone_pavement",Color(.93,.67,.47),.03,.84);trim=r._mat(Color(.83,.52,.26),.38,.69)
 glow=r._mat(r.realm.color,.28,.3,1.8)
 for i in range(r.realm.sites.size()):
  var q:Vector2=r.realm.sites[i]
  # Outer site pads survey actual mesh corners. Do not place new geometry
  # closer than x=32, or at sacred central arches/guardian combat approaches.
  var side:int=-1 if i%2==0 else 1
  var main=Vector2(side*(37.+i*.9),q.y-9.)
  var other=Vector2(-side*(36.+i*.75),q.y+8.)
  for at in [main,other]:
   if id=="stormworks":storm(at,i,side)
   elif id=="silva":silva(at,i,side)
   else:ember(at,i,side)
   if incremental and (not is_instance_valid(r) or not await r._yield_build()):return []
 var hero_count=root.get_child_count()
 var horizon=Node3D.new();horizon.name="LandscapeVista";root.add_child(horizon);var original=root;root=horizon
 skyline(id,Data.extent(id));roadside(id);root=original
 root.set_meta("hero_objects",hero_count)
 return records
