extends RefCounted
## Deterministic immutable geographic coordinates for terrain, map, streaming and encounters.
## One Godot world: metre units, +X outward from Breakwater's east gate.
const START_X:=76.0
const WIDTH:=480.0
const DEPTH:=640.0
const LEGACY_DEPTH:=320.0
const CHUNK:=32.0
const COLS:=15
const ROWS:=20
const GATE:=Vector3(54.8,0,80)
const REGIONS=[
    {"id":"ion","name":"ION FOUNDRY","subtitle":"THE SILENT MACHINES","color":Color(.25,.70,1),"danger":"ARC SURGES • NULL PATROLS","x0":76.0,"x1":236.0},
    {"id":"verdant","name":"VERDANT VEIL","subtitle":"THE FOREST THAT LISTENS","color":Color(.35,.92,.60),"danger":"SPORE POCKETS • BEASTS","x0":236.0,"x1":396.0},
    {"id":"cinder","name":"CINDER CROWN","subtitle":"THE LAST TITAN'S LAND","color":Color(1,.52,.25),"danger":"FISSURES • TITAN RUINS","x0":396.0,"x1":556.0}
]
## Three culturally distinct southern districts, two meaningful field stations each.
const SOUTHLINE_PASSES=[156.0,316.0,476.0]
const SECOND_GATE_Z:=596.0
const SOUTHLINE_POIS=[
    {"id":"salt_exchange","region":0,"name":"SALT EXCHANGE","x":156.0,"z":386.0,"kind":"southline","trial":"pulse","sequence":[],"requires":"","color":Color(.27,.86,1),"slug":"abandoned-warehouse-building","size":Vector3(12,8,10),"lore":"The exchange kept coastal caravans alive by recording the tide in brass. Stabilize two clear beats to recover their warning.","reward":"TIDE SIGNAL"},
    {"id":"iron_cistern","region":0,"name":"IRON CISTERN","x":183.0,"z":548.0,"kind":"southline","trial":"pulse","sequence":[],"requires":"salt_exchange","color":Color(.33,.78,.93),"slug":"industrial-factory-building","size":Vector3(16,11,12),"lore":"Under the refinery lies the first shelter built for refugees. Its pumps respond only to the signal recovered at the Exchange.","reward":"FLOOD SEAL"},
    {"id":"iris_court","region":1,"name":"IRIS COURT","x":316.0,"z":400.0,"kind":"southline","trial":"sequence","sequence":[1,0,2],"requires":"","color":Color(.42,1,.67),"slug":"stone-archway","size":Vector3(8,8,5),"lore":"The Iris healers stored the route to their gardens in an order: root, rain, sun. Follow their signs to inherit the route.","reward":"GARDEN SCRIPT"},
    {"id":"rain_archive","region":1,"name":"RAIN ARCHIVE","x":346.0,"z":557.0,"kind":"southline","trial":"sequence","sequence":[2,1,0],"requires":"iris_court","color":Color(.62,.98,.45),"slug":"ancient-ruins","size":Vector3(14,8,11),"lore":"The guardians rewrote the sky's memory as sun, root, rain. Decode it to unite the two botanical records.","reward":"LIVING SEAL"},
    {"id":"glass_furnace","region":2,"name":"GLASS FURNACE","x":476.0,"z":389.0,"kind":"southline","trial":"hold","sequence":[],"requires":"","color":Color(1,.56,.25),"slug":"ancient-egyptian-obelisk","size":Vector3(3,14,3),"lore":"An early forge held the Titans' glass records at a steady heat. Remain at the stabilizer until the inscription cools.","reward":"GLASS RECORD"},
    {"id":"sun_vault","region":2,"name":"SUN VAULT","x":505.0,"z":550.0,"kind":"southline","trial":"hold","sequence":[],"requires":"glass_furnace","color":Color(1,.75,.29),"slug":"castle-ruins","size":Vector3(17,13,12),"lore":"The Sun Vault preserves the oath of the architects who first separated the worlds. Hold the glass calibration through its final reading.","reward":"SUN SEAL"}
]
## Authored points of interest; deterministic sector membership & map pins.
const ORIGINAL_POIS=[
    {"id":"ion_gate","region":0,"name":"EASTERN SWITCHYARD","x":108.0,"z":80.0,"kind":"entry"},
    {"id":"storm_heart","region":0,"name":"STORM HEART","x":145.0,"z":112.0,"kind":"machine"},
    {"id":"sundered_lab","region":0,"name":"SUNDERED LAB","x":192.0,"z":43.0,"kind":"ruin"},
    {"id":"ion_relay","region":0,"name":"NULL RELAY","x":217.0,"z":83.0,"kind":"checkpoint"},
    {"id":"grove_mouth","region":1,"name":"THE VEIL GATE","x":250.0,"z":80.0,"kind":"entry"},
    {"id":"whisper_pool","region":1,"name":"WHISPER POOL","x":285.0,"z":117.0,"kind":"wild"},
    {"id":"root_shrine","region":1,"name":"ROOT SHRINE","x":334.0,"z":43.0,"kind":"ruin"},
    {"id":"grove_relay","region":1,"name":"VEIL RELAY","x":376.0,"z":82.0,"kind":"checkpoint"},
    {"id":"ash_pass","region":2,"name":"ASH PASS","x":416.0,"z":80.0,"kind":"entry"},
    {"id":"cinder_fissure","region":2,"name":"CINDER FISSURE","x":449.0,"z":114.0,"kind":"wild"},
    {"id":"giant_court","region":2,"name":"GIANT'S COURT","x":503.0,"z":50.0,"kind":"ruin"},
    {"id":"cinder_relay","region":2,"name":"CROWN RELAY","x":537.0,"z":81.0,"kind":"checkpoint"},
    {"id":"signal_vault","region":0,"name":"SIGNAL VAULT","x":133.0,"z":210.0,"kind":"anomaly","trial":"pulse","reward":"Surge Baffle"},
    {"id":"echo_silo","region":0,"name":"ECHO SILO","x":189.0,"z":271.0,"kind":"anomaly","trial":"sequence","reward":"Echo Lens"},
    {"id":"glass_grove","region":1,"name":"GLASS GROVE","x":290.0,"z":210.0,"kind":"anomaly","trial":"hold","reward":"Verdant Mantle"},
    {"id":"moon_archive","region":1,"name":"MOON ARCHIVE","x":348.0,"z":271.0,"kind":"anomaly","trial":"sequence","reward":"Moon Cipher"},
    {"id":"ash_observatory","region":2,"name":"ASH OBSERVATORY","x":455.0,"z":210.0,"kind":"anomaly","trial":"pulse","reward":"Thermal Seal"},
    {"id":"hollow_cairn","region":2,"name":"HOLLOW CAIRN","x":510.0,"z":271.0,"kind":"anomaly","trial":"hold","reward":"Cairn Heart"}
]
const POIS=ORIGINAL_POIS+SOUTHLINE_POIS
static func region_index(x:float)->int:return clampi(floori((x-START_X)/160.0),0,2)
static func contains(x:float,z:float)->bool:return x>=START_X and x<=START_X+WIDTH and z>=0 and z<=DEPTH
static func tile_at(p:Vector3)->Vector2i:return Vector2i(clampi(floori((p.x-START_X)/CHUNK),0,COLS-1),clampi(floori(p.z/CHUNK),0,ROWS-1))
static func valid_tile(t:Vector2i)->bool:return t.x>=0 and t.x<COLS and t.y>=0 and t.y<ROWS
static func origin(t:Vector2i)->Vector2:return Vector2(START_X+t.x*CHUNK,t.y*CHUNK)
static func route_z(x:float)->float:
    # Broad gently turning path; zero at both bridge lip and region boundaries.
    var local=(x-START_X)
    return 80.0+6.0*sin(local*TAU/160.0)+2.3*sin(local*TAU/80.0)
const SOUTH_PASSES=[123.0,290.0,455.0]
static func south_route_z(x:float)->float:return 248.0+9.0*sin((x-START_X)*TAU/160.0)
static func _segment_dist(p:Vector2,a:Vector2,b:Vector2)->float:
    var d=b-a;return p.distance_to(a+d*clampf((p-a).dot(d)/d.length_squared(),0,1))
static func south_distance(x:float,z:float)->float:
    var d=absf(z-south_route_z(x))
    for pass_x in SOUTH_PASSES:
        if z<248.0:d=minf(d,absf(x-pass_x))
    for poi in ORIGINAL_POIS:
        if poi.kind=="anomaly" and absf(x-float(poi.x))<d+15:
            d=minf(d,_segment_dist(Vector2(x,z),Vector2(poi.x,south_route_z(poi.x)),Vector2(poi.x,poi.z)))
            if poi.trial=="pulse":
                var pass_x=float(SOUTH_PASSES[int(poi.region)])
                d=minf(d,_segment_dist(Vector2(x,z),Vector2(pass_x,poi.z-9.0),Vector2(poi.x,poi.z-9.0)))
                d=minf(d,_segment_dist(Vector2(x,z),Vector2(poi.x,poi.z-9.0),Vector2(poi.x,poi.z)))
    return d
static func southline_route_z(x:float,branch:int=0)->float:
    return (427.0 if branch==0 else 568.0)+8.0*sin((x-START_X)*TAU/160.0)
static func southline_distance(x:float,z:float)->float:
    var p=Vector2(x,z)
    var d=minf(absf(z-southline_route_z(x,0)),absf(z-southline_route_z(x,1)))
    for px in SOUTHLINE_PASSES:
        d=minf(d,_segment_dist(p,Vector2(px,south_route_z(px)),Vector2(px,DEPTH)))
    for poi in SOUTHLINE_POIS:
        var branch=0 if poi.z<480.0 else 1
        d=minf(d,_segment_dist(p,Vector2(poi.x,southline_route_z(poi.x,branch)),Vector2(poi.x,poi.z)))
        if absf(poi.x-x)<18:d=minf(d,p.distance_to(Vector2(poi.x,poi.z)))
    return d
static func route_distance(x:float,z:float)->float:
    if z>=350.0:return southline_distance(x,z)
    if z>=300.0:return minf(south_distance(x,z),southline_distance(x,z))
    if z>148.0:return south_distance(x,z)
    var d=absf(z-route_z(x))
    # The three southern passes must connect to the original road.
    for px in SOUTH_PASSES:
        if z>=route_z(px) and z<=148.0:d=minf(d,absf(x-px))
    if d<2.6:return d # both path mask and coverage are already saturated
    # Terrain-authored spurs gently lead from main path toward each hand-placed POI.
    for poi in ORIGINAL_POIS:
        if poi.kind in ["entry","checkpoint","anomaly"] or absf(x-float(poi.x))>d+12.0:continue
        var a=Vector2(float(poi.x)-12.0,route_z(float(poi.x)-12.0));var b=Vector2(float(poi.x),float(poi.z))
        var v=b-a;var f=clampf((Vector2(x,z)-a).dot(v)/v.length_squared(),0,1)
        d=minf(d,Vector2(x,z).distance_to(a+v*f))
    return d
# Visual path continuity from old historic route to the newly graded passages.
# Do not change historical collision heights just to paint a route.
static func visual_route_distance(x:float,z:float)->float:
    var d=route_distance(x,z)
    if z>=225.0 and z<300.0:
        var p=Vector2(x,z)
        for px in SOUTHLINE_PASSES:d=minf(d,_segment_dist(p,Vector2(px,south_route_z(px)),Vector2(px,300.0)))
    return d
# Hand-authored realistic grade beneath the five new structural sites.
# Same surface is used by render, physics and atlas. Not a hidden collision plane.
const ARCH_PADS=[Vector3(104,103,1.45),Vector3(132,126,.22),Vector3(192,35,.06),Vector3(334,35,4.22),Vector3(503,40,8.15)]
const PAD_EXTENTS=[Vector2(6,7),Vector2(6,7),Vector2(8,8),Vector2(8,8),Vector2(10,8)]
static func height(x:float,z:float)->float:
    var base=natural_height(x,z)
    if z>=180.0:
        for poi in POIS:
            if poi.kind!="anomaly":continue
            var d=Vector2(x-poi.x,z-poi.z).length()
            if d<12.0:base=lerpf(natural_height(poi.x,poi.z),base,smoothstep(5.0,12.0,d))
    for i in range(ARCH_PADS.size()):
        var pad=ARCH_PADS[i];var ext=PAD_EXTENTS[i]
        if absf(x-pad.x)>ext.x+6 or absf(z-pad.y)>ext.y+6:continue
        var excess=maxf(maxf(absf(x-pad.x)-ext.x,absf(z-pad.y)-ext.y),0)
        base=lerpf(pad.z,base,smoothstep(0.0,6.0,excess))
    if z>340.0:
        for poi in SOUTHLINE_POIS:
            if absf(x-poi.x)>42 or absf(z-poi.z)>26:continue
            # Surveyed court pad includes both side galleries and ramp entries,
            # so the Iris terraces do not become inaccessible elevated plinths.
            var excess_court=maxf(maxf(absf(x-poi.x)-10.5,absf(z-poi.z-2.0)-7.5),0.0)
            if excess_court<6.0:base=lerpf(natural_height(poi.x,poi.z),base,smoothstep(0.0,6.0,excess_court))
            var sx=poi.x+24.0;var sz=poi.z+5.0
            var excess=maxf(maxf(absf(x-sx)-poi.size.x*.5-1.0,absf(z-sz)-poi.size.z*.5-1.0),0.0)
            if excess<5.0:base=lerpf(natural_height(sx,sz),base,smoothstep(0.0,5.0,excess))
    if z>580.0:
        for px in SOUTHLINE_PASSES:
            var dist=Vector2(x-px,z-SECOND_GATE_Z).length()
            if dist<14.0:base=lerpf(natural_height(px,SECOND_GATE_Z),base,smoothstep(8.0,14.0,dist))
    return base
static func natural_height(x:float,z:float)->float:
    var raw=_natural_ungraded(x,z)
    # Author a broad traversable grade through the former border rather than
    # altering capsule/physics. Old terrain through z=296 remains byte-equivalent.
    if z<=296.0 or z>=360.0:return raw
    var distance=INF
    for px in SOUTHLINE_PASSES:distance=minf(distance,absf(x-px))
    var blend=1.0-smoothstep(5.0,20.0,distance)
    if blend<=0.0:return raw
    var a=_natural_ungraded(x,296.0);var b=_natural_ungraded(x,360.0)
    var graded=lerpf(a,b,smoothstep(296.0,360.0,z))
    return lerpf(raw,graded,blend)
static func _natural_ungraded(x:float,z:float)->float:
    var local=maxf(0,x-START_X)
    var path=route_distance(x,z)
    var path_mask=smoothstep(3.0,19.0,path)
    var r=clampf((x-236.0)/160.0,0,1)
    var terrain_amp=lerpf(2.5,8.0,r)
    var hills=terrain_amp*(.50*sin(x*.036+z*.043)+.32*cos(z*.077-x*.025)+.15*sin(x*.103+z*.11))
    var elevation=3.2*smoothstep(225.0,310.0,x)+4.8*smoothstep(385.0,470.0,x)
    var edge=15.0*(1.0-smoothstep(0.0,14.0,minf(z,LEGACY_DEPTH-z)))
    # The seam is modified only beyond z=300; original travel and POI surfaces stay intact.
    if z>=300.0:
        var pass_dist=INF
        for px in SOUTHLINE_PASSES:pass_dist=minf(pass_dist,absf(x-px))
        edge*=lerpf(1.0,smoothstep(5.0,17.0,pass_dist),smoothstep(300.0,313.0,z))
        edge*=1.0-smoothstep(321.0,346.0,z)
        edge+=15.0*smoothstep(624.0,640.0,z)*smoothstep(5.0,19.0,pass_dist)
    # Preserve existing landform until the former southern edge, then open
    # three walkable passes in the escarpment. Real collision uses this height.
    if z>146.0:
        var ridge=1.0-smoothstep(0.0,14.0,absf(z-160.0))
        var pass_distance=INF
        for px in SOUTH_PASSES:pass_distance=minf(pass_distance,absf(x-px))
        edge+=15.0*ridge*smoothstep(5.0,20.0,pass_distance)
        var south=smoothstep(165.0,195.0,z)
        hills=lerpf(hills,hills*.5+5.5*sin(x*.025-z*.055)+2.2*cos(x*.097+z*.073),south)
        path_mask=lerpf(path_mask,smoothstep(3.2,17.0,south_distance(x,z)),south)
        elevation+=south*(2.0+3.0*sin(x*.015))
    # Distinct southern landforms: tidal salt plains, humid terraces, stepped volcanic ridges.
    if z>320.0:
        var mix0=smoothstep(320.0,360.0,z)
        var ri=region_index(x)
        var terrace=[1.4*sin(x*.071+z*.05)+.8*cos(z*.09),3.2*sin(x*.047-z*.052)+2.5*sin(z*.079),5.0*sin(z*.053)+4.0*cos(x*.063-z*.038)][ri]
        hills=lerpf(hills,terrace,mix0)
        elevation=lerpf(elevation,[1.5,5.2,10.0][ri]+1.4*cos(z*.025),mix0)
        path_mask=lerpf(path_mask,smoothstep(4.0,18.0,southline_distance(x,z)),mix0)
    # A far-end ridge terminates in an actual visible slope, not a hidden invisible wall.
    edge+=10.0*smoothstep(545.0,556.0,x)
    var h=elevation+hills*path_mask+edge
    return h*smoothstep(START_X,START_X+17.0,x)
static func world_point(x:float,z:float,offset:float=0)->Vector3:return Vector3(x,height(x,z)+offset,z)
static func nearest_poi(pos:Vector3)->Dictionary:
    var found:Dictionary={};var distance=INF
    for item in POIS:
        var d=Vector2(pos.x-float(item.x),pos.z-float(item.z)).length()
        if d<distance:distance=d;found=item
    return found
static func poi_position(poi:Dictionary)->Vector3:return world_point(float(poi.x),float(poi.z))
static func sector_label(p:Vector3)->String:return str(REGIONS[region_index(p.x)].name)
