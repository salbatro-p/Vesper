extends RefCounted
## Shared semantic art contract. Every marked place has its own material
## mixture + ornament language, geographically baked into the terrain vertices.
const Map=preload("res://scripts/frontier_map.gd")
const ARCH="res://assets/textures/frontier_architecture/"
const F="res://assets/textures/frontiers/"
const SITE_SURFACES=[
 [ARCH+"metal_plate",ARCH+"rusty_metal_sheet"],
 [ARCH+"mossy_stone_wall",F+"forest_leaves_02"],
 ["res://assets/textures/p10/volcanic_herringbone_01/",ARCH+"rock_wall_08"],
 ["res://assets/textures/p12b/seaworn_sandstone_brick/","res://assets/textures/p12b/weathered_planks/"],
 ["res://assets/textures/p12b/cobblestone_floor_04/","res://assets/textures/p12b/marble_cliff_01/"],
 ["res://assets/textures/p12b/red_sandstone_pavement/","res://assets/textures/p12b/large_sandstone_blocks/"]
]
const NAMES={
 "ion_gate":"Riveted rail deck","storm_heart":"Oxidised surge grating","sundered_lab":"Segmented research paving","ion_relay":"Spoked switching court","signal_vault":"Stamped archive steel","echo_silo":"Broken brass tessellation",
 "grove_mouth":"Moss threshold stones","whisper_pool":"Root and wet moss beds","root_shrine":"Ancient interlocking stone","grove_relay":"Living ring pavement","glass_grove":"Leaf mosaic clearing","moon_archive":"Moon inscribed flagstones",
 "salt_exchange":"Salt worn bricks","iron_cistern":"Industrial tidal stone","iris_court":"Marble garden blocks","rain_archive":"Moss rain tiles","glass_furnace":"Red volcanic brick","sun_vault":"Dark oath paving",
 "ash_pass":"Basalt threshold blocks","cinder_fissure":"Fractured mineral strata","giant_court":"Colossal cobblestone court","cinder_relay":"Radial blackstone seal","ash_observatory":"Astral herringbone pavement","hollow_cairn":"Weathered cairn tablets"
}
const RECIPE={
 "ion_gate":Vector3(.95,.05,1),"storm_heart":Vector3(.22,.78,2),"sundered_lab":Vector3(.62,.38,3),"ion_relay":Vector3(.85,.15,4),"signal_vault":Vector3(.45,.55,5),"echo_silo":Vector3(.08,.92,6),
 "grove_mouth":Vector3(.94,.06,1),"whisper_pool":Vector3(.13,.87,2),"root_shrine":Vector3(.79,.21,3),"grove_relay":Vector3(.5,.5,4),"glass_grove":Vector3(.23,.77,5),"moon_archive":Vector3(.98,.02,6),
 "salt_exchange":Vector3(.31,.69,1),"iron_cistern":Vector3(.68,.32,2),"iris_court":Vector3(.16,.84,3),"rain_archive":Vector3(.72,.28,4),"glass_furnace":Vector3(.28,.72,5),"sun_vault":Vector3(.83,.17,6),
 "ash_pass":Vector3(.94,.06,1),"cinder_fissure":Vector3(.19,.81,2),"giant_court":Vector3(.40,.60,3),"cinder_relay":Vector3(.8,.2,4),"ash_observatory":Vector3(.58,.42,5),"hollow_cairn":Vector3(.05,.95,6)
}
static func source_path(region:int,slot:int,channel:String)->String:
 var stem=SITE_SURFACES[region][slot]
 return stem+channel+".jpg" if stem.ends_with("/") else stem+"_"+channel+".jpg"
static func weights(x:float,z:float)->Vector3:
 var p=Vector2(x,z);var ri=Map.region_index(x);var strongest=0.0;var choice=Vector3.ZERO
 for d in Map.POIS:
  if d.region!=ri or absf(x-d.x)>18 or absf(z-d.z)>18:continue
  var w=1.0-smoothstep(6.5,16.5,p.distance_to(Vector2(d.x,d.z)))
  if w>strongest:strongest=w;choice=RECIPE[d.id]
 var gx=156.0+ri*160.0;var gz=Map.south_route_z(gx)+8.0
 var gate=1.0-smoothstep(6.0,12.5,p.distance_to(Vector2(gx,gz)))
 if gate>strongest:strongest=gate;choice=Vector3(.66,.34,7)
 if ri==1:
  var concord=1.0-smoothstep(5.5,12.0,p.distance_to(Vector2(318,287)))
  if concord>strongest:strongest=concord;choice=Vector3(.35,.65,8)
 return Vector3(choice.x*strongest,choice.y*strongest,choice.z*strongest/8.0)
static func make_quay()->ShaderMaterial:
 var m=ShaderMaterial.new();m.shader=load("res://assets/shaders/quay_district_ground.gdshader")
 for pair in [["concrete","res://assets/textures/quay"],["metal",ARCH+"metal_plate"],["rust",ARCH+"rusty_metal_sheet"],["stone","res://assets/textures/p10/volcanic_herringbone_01/"]]:
  var prefix:String=pair[1]
  for chan in [["albedo","Diffuse"],["normal","nor_gl"]]:
   m.set_shader_parameter(pair[0]+"_"+chan[0],load(prefix+chan[1]+".jpg" if prefix.ends_with("/") else prefix+"_"+chan[1]+".jpg"))
 return m
static func configure_rift(m:ShaderMaterial)->void:
 m.set_shader_parameter("stone_albedo",load("res://assets/textures/p10/volcanic_herringbone_01/Diffuse.jpg"))
 m.set_shader_parameter("stone_normal",load("res://assets/textures/p10/volcanic_herringbone_01/nor_gl.jpg"))
 m.set_shader_parameter("masonry_albedo",load(ARCH+"rock_wall_08_Diffuse.jpg"))
 m.set_shader_parameter("masonry_normal",load(ARCH+"rock_wall_08_nor_gl.jpg"))
 m.set_shader_parameter("metal_albedo",load(ARCH+"metal_plate_Diffuse.jpg"))
 m.set_shader_parameter("metal_normal",load(ARCH+"metal_plate_nor_gl.jpg"))
