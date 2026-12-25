extends RefCounted
## CC0 modular set dressing from verified human-authored source models.
## Shared native mesh/material resources; bottom-centered placement and
## matched physical geometry for walkable furniture. No quest-state mutation.
const ROOT="res://assets/models/p12b2/"
const HISTORIC_STATIONS={"signal_vault":Vector2(-12,-9),"echo_silo":Vector2(-14,12),"glass_grove":Vector2(-16,-12),"moon_archive":Vector2(-8,-6),"ash_observatory":Vector2(-16,12),"hollow_cairn":Vector2(-8,12)}
const ASSETS=["industrial_storage_cart","barrel_03","book_encyclopedia_set_01","brass_diya_lantern","chinese_console_table","vintage_radio_transceiver","industrial_wall_sconce"]
var kits:Dictionary={}
var placement_count:=0
var load_us:Dictionary={}
var support_cache:Dictionary={}
func _collect(n:Node,xf:Transform3D,out:Dictionary)->void:
 if n is Node3D:xf=xf*n.transform
 if n is MeshInstance3D and n.mesh:
  var name=String(n.name)
  var idx=name.rfind("_LOD")
  if idx>=0:out[int(name.substr(idx+4))]={"mesh":n.mesh,"xf":xf}
 for c in n.get_children():_collect(c,xf,out)
func ensure(slug:String)->bool:
 if kits.has(slug):return true
 if slug not in ASSETS:return false
 var start=Time.get_ticks_usec()
 var path=ROOT+slug+"-kit.glb"
 if not ResourceLoader.exists(path):push_error("Missing P12B2 source "+slug);return false
 var packed=load(path) as PackedScene
 if not packed:return false
 var node=packed.instantiate()
 var d:Dictionary={}
 _collect(node,Transform3D.IDENTITY,d);node.free()
 if d.size()!=3 or not d.has(0) or not d.has(1) or not d.has(2):push_error("Incomplete P12B2 LOD "+slug);return false
 var bounds:AABB=d[0].xf*d[0].mesh.get_aabb()
 if bounds.size.y<.01:push_error("Invalid P12B2 bounds "+slug);return false
 kits[slug]={"variants":d,"bounds":bounds};load_us[slug]=Time.get_ticks_usec()-start
 return true
func size(slug:String,height:float)->Vector3:
 if not ensure(slug):return Vector3.ZERO
 var bounds:AABB=kits[slug].bounds
 return bounds.size*(height/bounds.size.y)
func place(parent:Node3D,slug:String,at:Vector3,height:float,yaw:float=0.,solid:bool=false)->Node3D:
 if not ensure(slug):return null
 var d:Dictionary=kits[slug];var a:AABB=d.bounds
 var factor=height/a.size.y
 var body:Node3D=StaticBody3D.new() if solid else Node3D.new()
 body.name="FieldArt_"+slug
 body.position=at;body.rotation.y=yaw;parent.add_child(body)
 # Normalize the actual output AABB rather than silently assuming all pivots.
 var xf=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*factor),-Vector3(a.get_center().x,a.position.y,a.get_center().z)*factor)
 for i in range(3):
  var m=MeshInstance3D.new();m.name="Visual_LOD"+str(i);m.mesh=d.variants[i].mesh;m.transform=xf*d.variants[i].xf
  var near0=13.0 if height<.5 else 18.0
  var mid0=28.0 if height<.5 else 37.0
  m.visibility_range_begin=[0.0,near0,mid0][i];m.visibility_range_end=[near0,mid0,55.0 if height<.5 else 80.0][i]
  m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if i==0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  body.add_child(m)
 if solid:
  var c=CollisionShape3D.new();c.name="MatchedCollision"
  # Complex furniture retains its source openings; collision uses the mid LOD.
  var shape=d.variants[1].mesh.create_trimesh_shape()
  shape.backface_collision=true;c.shape=shape;c.transform=xf*d.variants[1].xf;body.add_child(c)
 body.set_meta("field_art",slug);body.set_meta("field_art_bounds_mm",a.size*factor*1000.);body.set_meta("field_art_solid",solid)
 placement_count+=1
 return body
func group(parent:Node3D,title:String)->Node3D:
 var n=Node3D.new();n.name=title;parent.add_child(n);return n
func lamp(parent:Node3D,at:Vector3,color:Color,energy:float,reach:float)->OmniLight3D:
 var n=OmniLight3D.new();n.position=at;n.light_color=color;n.light_energy=energy;n.omni_range=reach;n.omni_attenuation=1.3;n.shadow_enabled=false
 n.distance_fade_enabled=true;n.distance_fade_begin=24;n.distance_fade_length=12;parent.add_child(n);return n
func support_at(body:Node3D,offset:Vector3)->float:
 var slug=String(body.get_meta("field_art",""))
 var mesh_node=body.get_node("Visual_LOD0") as MeshInstance3D
 var key="%s/%.4f/%.4f/%.4f"%[slug,mesh_node.scale.x,offset.x,offset.z]
 if support_cache.has(key):return support_cache[key]
 var xf=mesh_node.transform
 var best=-INF
 var from=Vector3(offset.x,10.,offset.z)
 for surface in range(mesh_node.mesh.get_surface_count()):
  var ar=mesh_node.mesh.surface_get_arrays(surface)
  var vs:PackedVector3Array=ar[Mesh.ARRAY_VERTEX]
  var ids=ar[Mesh.ARRAY_INDEX]
  var n:int=ids.size() if ids!=null and not ids.is_empty() else vs.size()
  for k in range(0,n,3):
   var a:Vector3=xf*vs[ids[k] if ids!=null and not ids.is_empty() else k]
   var b:Vector3=xf*vs[ids[k+1] if ids!=null and not ids.is_empty() else k+1]
   var c:Vector3=xf*vs[ids[k+2] if ids!=null and not ids.is_empty() else k+2]
   if offset.x<minf(a.x,minf(b.x,c.x)) or offset.x>maxf(a.x,maxf(b.x,c.x)) or offset.z<minf(a.z,minf(b.z,c.z)) or offset.z>maxf(a.z,maxf(b.z,c.z)):continue
   var hit=Geometry3D.ray_intersects_triangle(from,Vector3.DOWN,a,b,c)
   if hit is Vector3:best=maxf(best,hit.y)
 support_cache[key]=best
 return best
func atop(parent:Node3D,body:Node3D,slug:String,offset:Vector3,h:float,yaw:float)->Node3D:
 var support=support_at(body,offset)
 if not is_finite(support):
  push_error("No mesh support for "+slug+" on "+body.name);return null
 var p=body.transform*Vector3(offset.x,support+.008,offset.z)
 var item=place(parent,slug,p,h,yaw,false)
 if item:
  item.set_meta("supported_by",body.get_path());item.set_meta("support_y",support)
 return item
func desk(parent:Node3D,at:Vector3,theme:String,yaw:float=0.)->void:
 # Measured table top; both objects sit on actual native support.
 var h=.82
 var board=place(parent,"chinese_console_table",at,h,yaw,true)
 if not board:return
 var item="book_encyclopedia_set_01" if theme=="archive" else "vintage_radio_transceiver"
 atop(parent,board,item,Vector3(-.42,0,0),.29 if theme=="archive" else .34,yaw)
 var lantern=atop(parent,board,"brass_diya_lantern",Vector3(.58,0,0),.35,yaw)
 if lantern:lamp(parent,lantern.position+Vector3.UP*.31,Color(1,.71,.34),.85,4.1)
func workbench(parent:Node3D,at:Vector3,yaw:float=0.)->void:
 var h=1.03
 var cart=place(parent,"industrial_storage_cart",at,h,yaw,true)
 if not cart:return
 atop(parent,cart,"vintage_radio_transceiver",Vector3(-.18,0,0),.30,yaw)
func surface(slug:String,tint:Color,metal:float=0.,rough:float=.82)->StandardMaterial3D:
 var m=StandardMaterial3D.new();m.albedo_color=tint;m.metallic=metal;m.roughness=rough
 var prefix="res://assets/textures/p12b/"+slug+"/"
 m.albedo_texture=load(prefix+"Diffuse.jpg");m.normal_enabled=true;m.normal_texture=load(prefix+"nor_gl.jpg");m.roughness_texture=load(prefix+"Rough.jpg");m.uv1_triplanar=true;m.uv1_scale=Vector3(.42,.42,.42)
 return m
func structural_box(parent:Node3D,name0:String,at:Vector3,dimensions:Vector3,m:Material,solid:bool,rot:=Vector3.ZERO)->Node3D:
 var body:Node3D=StaticBody3D.new() if solid else Node3D.new()
 body.name=name0;body.position=at;body.rotation=rot;parent.add_child(body)
 var mesh=BoxMesh.new();mesh.size=dimensions
 var vis=MeshInstance3D.new();vis.mesh=mesh;vis.material_override=m;body.add_child(vis)
 if solid:
  var shape=BoxShape3D.new();shape.size=dimensions
  var c=CollisionShape3D.new();c.shape=shape;body.add_child(c)
 return body
func sign_label(parent:Node3D,at:Vector3,text0:String,color:Color,yaw:float=0.)->void:
 var l=Label3D.new();l.position=at;l.text=text0;l.font_size=36;l.pixel_size=.009;l.modulate=color;l.outline_size=4;l.rotation.y=yaw;l.visibility_range_end=24.;parent.add_child(l)
func refuge_shelter(parent:Node3D,at:Vector3,industrial:bool)->void:
 var g=group(parent,"ServiceShelter" if industrial else "RefugeShelter")
 g.position=at
 var base=surface("cobblestone_floor_04" if industrial else "red_sandstone_pavement",Color(.80,.85,.86) if industrial else Color(.85,.75,.69),0.)
 var frame=surface("seaworn_sandstone_brick" if industrial else "large_sandstone_blocks",Color(.70,.77,.80) if industrial else Color(.75,.63,.49),.1)
 var roof=surface("weathered_planks",Color(.54,.66,.72) if industrial else Color(.55,.45,.29),.08,.68)
 var cap=StandardMaterial3D.new();cap.albedo_color=Color(.20,.31,.36) if industrial else Color(.48,.29,.12);cap.metallic=.46;cap.roughness=.55
 # Thin visible foundation aligns the real cart/table feet and keeps all
 # shelter walls out of the original movement lane.
 structural_box(g,"GroundedServicePad",Vector3(0,.055,0),Vector3(4.35,.11,3.7),base,true)
 for x in [-1.92,1.92]:
  for z in [-1.53,1.53]:
   structural_box(g,"LoadBearingPier",Vector3(x,1.52,z),Vector3(.27,2.82,.27),frame,true)
   structural_box(g,"PierFoot",Vector3(x,.20,z),Vector3(.5,.18,.5),cap,true)
   structural_box(g,"PierCap",Vector3(x,2.83,z),Vector3(.49,.16,.49),cap,true)
 # Back screen low and genuine, with open front and both side exits.
 structural_box(g,"SupportedRearScreen",Vector3(0,.81,1.56),Vector3(3.6,1.40,.22),frame,true)
 structural_box(g,"RearRail",Vector3(0,1.58,1.56),Vector3(3.85,.14,.32),cap,true)
 structural_box(g,"RoofBeamA",Vector3(0,2.96,-1.53),Vector3(4.12,.20,.26),cap,true)
 structural_box(g,"RoofBeamB",Vector3(0,2.96,1.53),Vector3(4.12,.20,.26),cap,true)
 # Two connected slightly pitched roofs, not a floating upper deck.
 for side in [-1,1]:
  structural_box(g,"PitchedRoof",Vector3(side*1.04,3.19,0),Vector3(2.12,.14,3.80),roof,true,Vector3(0,0,side*-.13))
  for z in [-1.53,0.,1.53]:
   structural_box(g,"Rafter",Vector3(side*1.03,3.04,z),Vector3(2.18,.12,.12),cap,false,Vector3(0,0,side*-.13))
 structural_box(g,"CentralRoofCap",Vector3(0,3.35,0),Vector3(.15,.12,3.82),cap,false)
 for side in [-1,1]:
  if industrial:
   place(g,"industrial_wall_sconce",Vector3(side*1.92,2.23,-1.78),.35,PI,false)
  else:
   structural_box(g,"LanternBracket",Vector3(side*1.75,2.30,-1.47),Vector3(.48,.09,.30),cap,false)
   place(g,"brass_diya_lantern",Vector3(side*1.59,2.345,-1.47),.35,0,false)
 lamp(g,Vector3(0,2.55,-.45),Color(1,.74,.43),1.25,4.9)
 sign_label(g,Vector3(0,2.94,-1.71),"MAINTENANCE BAY" if industrial else "ALLIANCE / REFUGE",Color(.75,1.,.92),PI)
func quay(parent:Node3D)->void:
 var g=group(parent,"QuayLivingStations")
 # Starting station's existing back wall and solid roof create a readable
 # working room. Furniture entirely behind the original exit/terminal.
 desk(g,Vector3(-2.3,0,30.1),"survey")
 var frame=surface("seaworn_sandstone_brick",Color(.60,.72,.75),.21)
 var panel=StandardMaterial3D.new();panel.albedo_color=Color(.075,.135,.16);panel.roughness=.50;panel.metallic=.45
 var trim=StandardMaterial3D.new();trim.albedo_color=Color(.54,.34,.13);trim.metallic=.50;trim.roughness=.55
 structural_box(g,"DispatchBulkhead",Vector3(-2.8,2.0,31.19),Vector3(5.8,1.80,.13),frame,false)
 structural_box(g,"DispatchPlate",Vector3(-2.8,2.0,31.10),Vector3(5.40,1.58,.07),panel,false)
 for x in [-5.47,-.13]:structural_box(g,"BulkheadRib",Vector3(x,2.,31.03),Vector3(.14,1.7,.12),trim,false)
 sign_label(g,Vector3(-2.8,2.66,31.04),"VESPER • QUAY DISPATCH",Color(.60,1,.95),PI)
 var circuits=group(g,"DispatchCircuit")
 for i in range(3):
  var px=-4.6+i*1.8
  structural_box(circuits,"CircuitPanel",Vector3(px,1.88,31.02),Vector3(1.58,.80,.065),frame,false)
  var m=StandardMaterial3D.new();m.albedo_color=Color(.86,.28,.13);m.emission_enabled=true;m.emission=m.albedo_color;m.emission_energy_multiplier=.4
  var status=structural_box(circuits,"RelayStatus_"+str(i),Vector3(px,2.17,30.96),Vector3(1.36,.085,.055),m,false)
  status.set_meta("relay_status",i)
  sign_label(circuits,Vector3(px,1.93,30.97),["PIER","CRANE","ARRAY"][i],Color(.86,.94,.96),PI)
 lamp(g,Vector3(-2.8,2.8,29.9),Color(.75,.92,1.),1.9,5.0)
 var a=place(g,"industrial_wall_sconce",Vector3(-5.9,1.92,31.15),.34,PI,false)
 lamp(g,Vector3(-5.86,2.35,30.65),Color(1,.74,.45),1.25,4.0)
 workbench(g,Vector3(-12.4,0,23.4),0.2)
 place(g,"barrel_03",Vector3(-13.9,0,24.0),.94,.35,true)
 place(g,"barrel_03",Vector3(11.0,0,24.7),.93,-.1,true)
 # Dock-edge cargo area deliberately away from docking and witness paths.
 for p in [Vector3(-50,0,19.5),Vector3(-50,0,21.0),Vector3(50,0,-19.0),Vector3(50,0,-20.5)]:
  place(g,"barrel_03",p,.88,.3*p.z,true)
func surge(parent:Node3D)->void:
 var g=group(parent,"BreakwaterServiceCorners")
 # Move the central-right station clear of the existing lookout tower.
 for p in [Vector3(-27.5,0,59),Vector3(31.0,0,94),Vector3(-27.5,0,109)]:
  refuge_shelter(g,p,true)
  workbench(g,p+Vector3(0,.11,0),PI*.5 if p.x<0 else -PI*.5)
  place(g,"barrel_03",p+Vector3(signf(p.x)*1.42,.11,.73),.94,.1,true)
func rift(parent:Node3D)->void:
 var g=group(parent,"RiftRefugeStation")
 # Refuge behind the central start and civilian, not the battle lanes.
 refuge_shelter(g,Vector3(-11.7,0,124.0),false)
 desk(g,Vector3(-11.7,.11,124.0),"survey",PI)
 place(g,"barrel_03",Vector3(-13.0,.11,124.8),.75,.2,true)
 place(g,"barrel_03",Vector3(-13.2,.11,123.8),.75,.4,true)
 refuge_shelter(g,Vector3(11.7,0,122.3),false)
 desk(g,Vector3(11.7,.11,122.3),"archive",PI)
 # Ritual light source on outer wall top: real existing support.
 for z in [128.,154.,185.]:
  for side in [-1,1]:
   place(g,"brass_diya_lantern",Vector3(side*33.98,1.52,z),.58,0,false)
func realm_gallery(parent:Node3D,id:String,center:Vector2,y:float)->void:
 var g=group(parent,"GalleryLiving_"+id);g.set_meta("gallery_living",true)
 # One furnished end; open aisle remains at least 3m wide.
 var p=Vector3(center.x,y,center.y+2.65 if id=="tide" else center.y-2.65)
 if id=="tide":
  workbench(g,p,PI)
  place(g,"barrel_03",p+Vector3(-1.65,0,.16),.79,0,true)
  lamp(g,p+Vector3(0,2.4,0),Color(1,.73,.38),1.15,5.)
 elif id=="mirage":
  desk(g,p,"archive",PI)
  place(g,"brass_diya_lantern",Vector3(center.x,y,center.y+2.0),.55,0,true)
 else:
  desk(g,p,"survey",PI)
  # Native multi-sample evidence found east/wind-break collision at
  # the first positive-x observatory shelter. Move only its furnishing.
  var offset=-1.65 if center==Vector2(22,38) else 1.65
  place(g,"barrel_03",p+Vector3(offset,0,.2),.82,.2,true)
func council_bench(parent:Node3D,id:String,base:Vector3)->void:
 var g=group(parent,"CouncilBenchObjects_"+id)
 # Existing stone bench top is base.y+.35. Keep the center glyph clear.
 var item="book_encyclopedia_set_01" if id=="mirage" else "vintage_radio_transceiver"
 place(g,item,base+Vector3(-.80,.35,0),.22,0,false)
 place(g,"brass_diya_lantern",base+Vector3(.85,.35,0),.25,0,false)
 lamp(g,base+Vector3(.85,.65,0),Color(1,.69,.32),.55,3.0)
