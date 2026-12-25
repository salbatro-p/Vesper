extends RefCounted
## Real sculpted realm landscape rather than a flat box. The analytic profile
## establishes intentional movement corridors; a single sampled mesh supplies
## both render triangles and collision triangles at 1m resolution.
const Data=preload("res://scripts/chronology_data.gd")
const SURFACE=preload("res://assets/shaders/chronology_terrain.gdshader")
const W:=59
const D:=63
static func _segment(p:Vector2,a:Vector2,b:Vector2)->float:
 var ab=b-a
 return p.distance_to(a+ab*clampf((p-a).dot(ab)/maxf(.001,ab.length_squared()),0.,1.))
static func corridor(id:String,x:float,z:float)->float:
 var p=Vector2(x,z);var d=Data.get_realm(id)
 var distance=_segment(p,Vector2(0,-3),Data.terminal(id) if Data.extended(id) else Vector2(0,53))
 var path:Array[Vector2]=[Vector2(0,21)]
 for q in d.sites:path.append(Vector2(q.x,q.y-2.4))
 path.append(Data.terminal(id)-Vector2(0,2.5))
 for j in range(path.size()-1):distance=minf(distance,_segment(p,path[j],path[j+1]))
 for q in d.sites:distance=minf(distance,p.distance_to(q)-2.0)
 distance=minf(distance,p.distance_to(Vector2(-5,8))-2.0)
 return maxf(0,distance)
static func height(id:String,x:float,z:float)->float:
 var d=corridor(id,x,z)
 if Data.second(id):
  var district=Data.get_realm(id);var shoulder=INF
  for q in district.sites:
   for side in [-1,1]:
    var center=Vector2(side*(absf(q.x)+13.0),q.y)
    shoulder=minf(shoulder,Vector2(x,z).distance_to(center))
  d=minf(d,shoulder)
 if id=="stormworks":
  # Metal valley with hills and spaced power basins, graded central path.
  return (2.9*sin(x*.12+z*.07)+3.0*pow(absf(cos(z*.064-x*.07)),2.1))*smoothstep(4.0,16.0,d)
 if id=="silva":
  return (clampf(z,0.,162.)*.035+3.5*sin(x*.13-z*.052)*smoothstep(3.5,13.0,d))*smoothstep(-3.0,6.0,z)
 if id=="embervault":
  return (clampf(z,0.,175.)*.043+4.7*pow(absf(sin(x*.12+z*.055)),1.9)*smoothstep(4.0,17.0,d))*smoothstep(-3.0,7.0,z)
 if id=="tide":
  var bank=minf(absf(z-31.0),absf(z-60.0))
  var ramp=smoothstep(28.,35.,x)
  var depth=lerpf(3.3,.85,ramp)
  return -depth*(1.0-smoothstep(4.0,7.0,bank))+.36*sin(x*.2)*smoothstep(3.0,12.0,d)*smoothstep(6.,9.,bank)
 if id=="mirage":
  return (3.8*pow(absf(sin(x*.13+z*.044)),1.5)+2.1*sin(z*.085-x*.11)-.55)*smoothstep(3.0,13.0,d)
 if id=="astral":
  return clampf(z,0.,114.)*.105+3.0*pow(absf(sin(x*.14+z*.067)),1.4)*smoothstep(3.2,14.0,d)
 # keep entry, objective approach, shelter and exit clear, no invisible ramps
 var fade=smoothstep(2.8,10.5,d)
 var edges=smoothstep(0.0,3.5,minf(29.0-absf(x),minf(z+3.0,59.0-z)))
 var form:=0.0
 match id:
  "clockwork":
   form=2.4*sin(x*.17+.5)*sin(z*.16)+2.6*exp(-pow((absf(x)-22.0)/7.0,2.0))-1.25*exp(-pow((absf(x)-13.0)/4.0,2.0))
   var lane=minf(absf(z-13.0),minf(absf(z-28.0),absf(z-43.0)))
   fade*=smoothstep(1.4,4.2,lane)
  "verdant":
   form=2.3*sin(x*.15+z*.067)+2.0*cos(z*.19-x*.08)+1.7*exp(-pow((absf(x)-20.)/6.,2.))
  _:
   form=3.3*pow(absf(sin(x*.18+z*.075)),1.8)+1.6*cos(z*.16+x*.085)-1.1
   var fissure=minf(absf(x+6.0),absf(x-6.0))
   fade*=smoothstep(1.9,4.5,fissure)
 return clampf(form,-2.25,4.6)*fade*edges
## Exact interpolation of the 1 m native terrain triangles used by arrays().
## Use this for footings, instead of an analytic center height.
static func mesh_height(id:String,x:float,z:float)->float:
 var ix=floorf(x);var iz=floorf(z)
 var u=x-ix;var v=z-iz
 var a=height(id,ix,iz);var b=height(id,ix+1.,iz);var c=height(id,ix,iz+1.);var d=height(id,ix+1.,iz+1.)
 if u+v<=1.:return a*(1.-u-v)+b*u+c*v
 return d*(u+v-1.)+b*(1.-v)+c*(1.-u)
static func gallery_profile(id:String,center:Vector2,width:float,length0:float)->Dictionary:
 # Integer vertices of every triangle that can intersect the rectangle
 # conservatively bound the actual piecewise planar terrain.
 var low=INF;var high=-INF
 for x in range(floori(center.x-width*.5),ceili(center.x+width*.5)+1):
  for z in range(floori(center.y-length0*.5),ceili(center.y+length0*.5)+1):
   var h=height(id,x,z);low=minf(low,h);high=maxf(high,h)
 var top=high+.085
 var best={}
 var best_cost=INF
 for direction in [Vector2(0,1),Vector2(0,-1),Vector2(1,0),Vector2(-1,0)]:
  # Native ray evidence: existing terrain art/colonnade intersected these
  # two approaches. Select another surveyed side; never delete blockers.
  if id=="mirage" and center==Vector2(33,59) and direction==Vector2(0,1):continue
  if id=="astral" and center==Vector2(-22,38) and direction==Vector2(0,-1):continue
  var edge=center+direction*(width*.5 if absf(direction.x)>.5 else length0*.5)
  var tangent=Vector2(-direction.y,direction.x)
  # Candidate ramp extends into adjacent existing terrain but not into
  # another gallery's foundation. Native terrain slope is sampled on
  # three lateral lanes; the ramp is a real solid plane above them.
  for reach in [2.4,3.2,4.0]:
   var far=edge+direction*reach
   var ext=Data.extent(id)
   if absf(far.x)>ext.x-1.2 or far.y>ext.y-1.2 or far.y<-.8:continue
   if id=="mirage" and absf(far.x)>40.75:continue
   var end=top-3.
   var ground_end=-INF
   for i in range(1,17):
    var t=float(i)/16.
    for across in [-.74,0.,.74]:
     var p=edge+direction*reach*t+tangent*across
     var ground=mesh_height(id,p.x,p.y)
     end=maxf(end,(ground+.035-top*(1.-t))/t)
     if i==16:ground_end=maxf(ground_end,ground)
   var grade=absf(end-top)/reach
   var lip=end-ground_end
   var cost=grade*2.+lip*3.+reach*.025
   # Choose only accessible slopes/terminal lip when available. Prefer
   # an interior-side route when the grades are nearly identical.
   if grade>.54 or lip>.22:cost+=4.
   if direction.x*center.x>0.:cost+=.12
   if cost<best_cost:
    best_cost=cost;best={"edge":edge,"direction":direction,"reach":reach,"end":end,"grade":grade,"lip":lip}
 return {"floor":top,"low":low,"entry":best}
static func point(id:String,p:Vector3)->Vector3:return Vector3(p.x,p.y+height(id,p.x,p.z),p.z)
static func floor_zone(id:String,x:float,z:float)->Vector2:
 var d=Data.get_realm(id);var p=Vector2(x,z)
 var strongest=0.0;var motif=0.0
 var areas:Array[Vector2]=[Vector2(0,4)]
 for q in d.sites:areas.append(q)
 areas.append(Data.terminal(id))
 for i in range(areas.size()):
  var w=1.0-smoothstep(2.7,6.8,p.distance_to(areas[i]))
  if w>strongest:strongest=w;motif=float(i+1)/6.0
 return Vector2(strongest,motif*strongest)
static func arrays(id:String)->Array:
 var pts=PackedVector3Array();var normals=PackedVector3Array();var uv=PackedVector2Array();var colors=PackedColorArray();var ids=PackedInt32Array();var tangents=PackedFloat32Array()
 var ext=Data.extent(id);var width=int(ext.x)*2+1;var depth=int(ext.y)+4
 for j in range(depth):
  for i in range(width):
   var x=float(i)-ext.x;var z=float(j)-3.0
   var y=height(id,x,z)
   var dx=(height(id,x+.25,z)-height(id,x-.25,z))/.5
   var dz=(height(id,x,z+.25)-height(id,x,z-.25))/.5
   var normal=Vector3(-dx,1,-dz).normalized()
   var tangent=Vector3(1,dx,0).normalized()
   pts.append(Vector3(x,y,z));normals.append(normal);uv.append(Vector2(x,z)*.28);tangents.append_array([tangent.x,tangent.y,tangent.z,1.0])
   var path_weight=1.0-smoothstep(1.9,5.2,corridor(id,x,z))
   var stone=smoothstep(.15,.65,1.0-normal.y)
   var zone=floor_zone(id,x,z)
   colors.append(Color(path_weight,stone,zone.x,zone.y))
 for j in range(depth-1):
  for i in range(width-1):
   var a=j*width+i;var b=a+1;var c=a+width;var d=c+1
   ids.append_array([a,b,c,b,d,c])
 var result=[];result.resize(Mesh.ARRAY_MAX)
 result[Mesh.ARRAY_VERTEX]=pts;result[Mesh.ARRAY_NORMAL]=normals;result[Mesh.ARRAY_TANGENT]=tangents;result[Mesh.ARRAY_TEX_UV]=uv;result[Mesh.ARRAY_COLOR]=colors;result[Mesh.ARRAY_INDEX]=ids
 return result
static func _texture(name0:String,suffix:String)->Texture2D:
 return load("res://assets/textures/frontiers/"+name0+"_"+suffix+".jpg")
static func material(id:String)->ShaderMaterial:
 var m=ShaderMaterial.new();m.shader=SURFACE
 var tex="gravel_ground_01" if id in ["clockwork","astral"] else "forest_leaves_02" if id=="verdant" else "rock_ground_02" if id=="tide" else "cracked_red_ground"
 m.set_shader_parameter("ground_albedo",_texture(tex,"Diffuse"))
 m.set_shader_parameter("ground_normal",_texture(tex,"nor_gl"))
 m.set_shader_parameter("ground_rough",_texture(tex,"Rough"))
 if id in ["cairn","mirage"]:
  m.set_shader_parameter("path_albedo",load("res://assets/textures/p10/volcanic_herringbone_01/Diffuse.jpg"))
  m.set_shader_parameter("path_normal",load("res://assets/textures/p10/volcanic_herringbone_01/nor_gl.jpg"))
  m.set_shader_parameter("path_rough",load("res://assets/textures/p10/volcanic_herringbone_01/Rough.jpg"))
 else:
  var trail="metal_plate" if id=="clockwork" else "rock_ground_02"
  # existing native textures remain in the previous project; exact case checked by gate.
  if id in ["clockwork","tide","astral"]:
   var plate="rusty_metal_sheet" if id=="tide" else "metal_plate"
   m.set_shader_parameter("path_albedo",load("res://assets/textures/frontier_architecture/"+plate+"_Diffuse.jpg"))
   m.set_shader_parameter("path_normal",load("res://assets/textures/frontier_architecture/"+plate+"_nor_gl.jpg"))
   m.set_shader_parameter("path_rough",load("res://assets/textures/frontier_architecture/"+plate+"_Rough.jpg"))
  else:
   m.set_shader_parameter("path_albedo",_texture(trail,"Diffuse"));m.set_shader_parameter("path_normal",_texture(trail,"nor_gl"));m.set_shader_parameter("path_rough",_texture(trail,"Rough"))
 m.set_shader_parameter("rock_albedo",_texture("rock_ground_02","Diffuse"));m.set_shader_parameter("rock_normal",_texture("rock_ground_02","nor_gl"))
 m.set_shader_parameter("path_metal",.52 if id=="clockwork" else 0.)
 m.set_shader_parameter("ground_tint",Color(.67,.80,.89) if id=="clockwork" else Color(.72,.89,.68) if id=="verdant" else Color(.95,.74,.55))
 m.set_shader_parameter("path_tint",Color(.54,.73,.82) if id=="clockwork" else Color(.78,.88,.72) if id=="verdant" else Color(.80,.66,.56))
 if Data.extended(id):
  var recipes={
   "tide":["damp_beach_sand","cobblestone_floor_04","seaworn_sandstone_brick","weathered_planks"],
   "mirage":["sand_01","red_sandstone_pavement","large_sandstone_blocks","red_sandstone_pavement"],
   "astral":["snow_01","snow_03","marble_cliff_01","snow_03"],
   "stormworks":["weathered_planks","cobblestone_floor_04","seaworn_sandstone_brick","weathered_planks"],
   "silva":["cobblestone_floor_04","red_sandstone_pavement","marble_cliff_01","cobblestone_floor_04"],
   "embervault":["red_sandstone_pavement","large_sandstone_blocks","large_sandstone_blocks","red_sandstone_pavement"]
  }
  var recipe:Array=recipes[id]
  for j in range(3):
   var prefix:String=["ground","path","rock"][j]
   var path:String="res://assets/textures/p12b/"+recipe[j]+"/"
   m.set_shader_parameter(prefix+"_albedo",load(path+"Diffuse.jpg"))
   m.set_shader_parameter(prefix+"_normal",load(path+"nor_gl.jpg"))
   if j<2:m.set_shader_parameter(prefix+"_rough",load(path+"Rough.jpg"))
  m.set_shader_parameter("plaza_albedo",load("res://assets/textures/p12b/"+recipe[3]+"/Diffuse.jpg"))
  m.set_shader_parameter("plaza_normal",load("res://assets/textures/p12b/"+recipe[3]+"/nor_gl.jpg"))
  m.set_shader_parameter("culture",["tide","mirage","astral","stormworks","silva","embervault"].find(id)%3+1)
  var local_ground:Color={"tide":Color(.76,.81,.76),"mirage":Color(.61,.53,.43),"astral":Color(.64,.71,.81)}.get(id,Color.WHITE)
  var local_path:Color={"tide":Color(.72,.76,.72),"mirage":Color(.67,.58,.47),"astral":Color(.67,.74,.82)}.get(id,Color.WHITE)
  m.set_shader_parameter("ground_tint",local_ground)
  m.set_shader_parameter("path_tint",local_path)
  m.set_shader_parameter("plaza_tint",local_path)
  m.set_shader_parameter("ground_scale",1.35 if id=="tide" else 1.7 if id=="mirage" else 1.1)
  if Data.second(id):
   # The native raster review exposed inappropriate pale cobbles in the
   # industrial world and identical hard paving throughout the living woods.
   # Keep baked geometry untouched; use realm-specific real PBR surface sets.
   var style={
    "stormworks":["frontiers/gravel_ground_01","frontier_architecture/metal_plate","frontiers/rock_ground_02","frontier_architecture/rusty_metal_sheet"],
    "silva":["frontiers/forest_leaves_02","frontiers/rock_ground_02","frontier_architecture/mossy_stone_wall","frontiers/forest_leaves_02"],
    "embervault":["frontiers/cracked_red_ground","p12b/red_sandstone_pavement/","frontiers/rock_ground_02","p12b/red_sandstone_pavement/"]
   }[id]
   for j in range(4):
    var prefix:String=["ground","path","rock","plaza"][j]
    var path:String="res://assets/textures/"+style[j]
    if not path.ends_with("/"):path+="_"
    m.set_shader_parameter(prefix+"_albedo",load(path+"Diffuse.jpg"))
    m.set_shader_parameter(prefix+"_normal",load(path+"nor_gl.jpg"))
    if j<2:m.set_shader_parameter(prefix+"_rough",load(path+"Rough.jpg"))
   var tint:Color={"stormworks":Color(.48,.62,.70),"silva":Color(.55,.68,.40),"embervault":Color(.69,.38,.23)}[id]
   var path_color:Color={"stormworks":Color(.64,.72,.77),"silva":Color(.62,.67,.40),"embervault":Color(.75,.48,.34)}[id]
   m.set_shader_parameter("ground_tint",tint);m.set_shader_parameter("path_tint",path_color)
   m.set_shader_parameter("plaza_tint",path_color)
   m.set_shader_parameter("ground_scale",1.65 if id=="silva" else 1.48 if id=="stormworks" else 1.35)
   m.set_shader_parameter("path_metal",.34 if id=="stormworks" else 0.)
   m.set_shader_parameter("normal_depth",.60)

 return m
static func terrain_path(id:String,collision:bool=false)->String:
 return ("res://assets/models/p17/" if Data.second(id) else "res://assets/models/p10/")+"terrain_"+id+("_collision.res" if collision else ".res")
static func build(id:String,parent:Node3D,preloaded:Dictionary={})->Dictionary:
 var begin=Time.get_ticks_usec()
 var surface_path=terrain_path(id)
 var surface=preloaded.get("mesh") as ArrayMesh
 if not surface and ResourceLoader.exists(surface_path):surface=load(surface_path) as ArrayMesh
 var baked=is_instance_valid(surface)
 if not surface:surface=ArrayMesh.new();surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays(id))
 var root=StaticBody3D.new();root.name="SculptedTerrain";parent.add_child(root)
 var visual=MeshInstance3D.new();visual.name="TerrainRender";visual.mesh=surface;visual.material_override=material(id);root.add_child(visual)
 var shape_path=terrain_path(id,true)
 var shape=preloaded.get("collision") as ConcavePolygonShape3D
 if not shape and ResourceLoader.exists(shape_path):shape=load(shape_path) as ConcavePolygonShape3D
 if not shape:shape=surface.create_trimesh_shape();shape.backface_collision=true
 var collision=CollisionShape3D.new();collision.name="TerrainMatch";collision.shape=shape;root.add_child(collision)
 var ext=Data.extent(id);var width=int(ext.x)*2+1;var depth=int(ext.y)+4
 return {"root":root,"visual":visual,"collision":collision,"vertices":width*depth,"triangles":(width-1)*(depth-1)*2,"baked":baked,"build_us":Time.get_ticks_usec()-begin}
static func hazard_ring(id:String,c:Vector2,r0:float,r1:float)->ArrayMesh:
 var verts=PackedVector3Array();var ids=PackedInt32Array()
 for i in range(49):
  var a=float(i)*TAU/48.0;var v=Vector2(cos(a),sin(a))
  for r in [r0,r1]:
   var p=c+v*r;verts.append(Vector3(p.x,height(id,p.x,p.y)+.065,p.y))
 for i in range(48):
  var a=i*2;ids.append_array([a,a+1,a+2,a+1,a+3,a+2])
 var arr=[];arr.resize(Mesh.ARRAY_MAX);arr[Mesh.ARRAY_VERTEX]=verts;arr[Mesh.ARRAY_INDEX]=ids
 var m=ArrayMesh.new();m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr);return m
