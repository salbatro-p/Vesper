extends RefCounted
## Deterministic immutable geographic coordinates for terrain, map, streaming and encounters.
## One Godot world: metre units, +X outward from Breakwater's east gate.
const START_X:=76.0
const WIDTH:=480.0
const DEPTH:=320.0
const CHUNK:=32.0
const COLS:=15
const ROWS:=10
const GATE:=Vector3(54.8,0,80)
const REGIONS=[
    {"id":"ion","name":"ION FOUNDRY","subtitle":"THE SILENT MACHINES","color":Color(.25,.70,1),"danger":"ARC SURGES • NULL PATROLS","x0":76.0,"x1":236.0},
    {"id":"verdant","name":"VERDANT VEIL","subtitle":"THE FOREST THAT LISTENS","color":Color(.35,.92,.60),"danger":"SPORE POCKETS • BEASTS","x0":236.0,"x1":396.0},
    {"id":"cinder","name":"CINDER CROWN","subtitle":"THE LAST TITAN'S LAND","color":Color(1,.52,.25),"danger":"FISSURES • TITAN RUINS","x0":396.0,"x1":556.0}
]
## Authored points of interest; deterministic sector membership & map pins.
const POIS=[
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
    for poi in POIS:
        if poi.kind=="anomaly" and absf(x-float(poi.x))<d+15:
            d=minf(d,_segment_dist(Vector2(x,z),Vector2(poi.x,south_route_z(poi.x)),Vector2(poi.x,poi.z)))
            if poi.trial=="pulse":
                var pass_x=float(SOUTH_PASSES[int(poi.region)])
                d=minf(d,_segment_dist(Vector2(x,z),Vector2(pass_x,poi.z-9.0),Vector2(poi.x,poi.z-9.0)))
                d=minf(d,_segment_dist(Vector2(x,z),Vector2(poi.x,poi.z-9.0),Vector2(poi.x,poi.z)))
    return d
static func route_distance(x:float,z:float)->float:
    if z>148.0:return south_distance(x,z)
    var d=absf(z-route_z(x))
    # The three southern passes must connect to the original road.
    for px in SOUTH_PASSES:
        if z>=route_z(px) and z<=148.0:d=minf(d,absf(x-px))
    if d<2.6:return d # both path mask and coverage are already saturated
    # Terrain-authored spurs gently lead from main path toward each hand-placed POI.
    for poi in POIS:
        if poi.kind in ["entry","checkpoint","anomaly"] or absf(x-float(poi.x))>d+12.0:continue
        var a=Vector2(float(poi.x)-12.0,route_z(float(poi.x)-12.0));var b=Vector2(float(poi.x),float(poi.z))
        var v=b-a;var f=clampf((Vector2(x,z)-a).dot(v)/v.length_squared(),0,1)
        d=minf(d,Vector2(x,z).distance_to(a+v*f))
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
    return base
static func natural_height(x:float,z:float)->float:
    var local=maxf(0,x-START_X)
    var path=route_distance(x,z)
    var path_mask=smoothstep(3.0,19.0,path)
    var r=clampf((x-236.0)/160.0,0,1)
    var terrain_amp=lerpf(2.5,8.0,r)
    var hills=terrain_amp*(.50*sin(x*.036+z*.043)+.32*cos(z*.077-x*.025)+.15*sin(x*.103+z*.11))
    var elevation=3.2*smoothstep(225.0,310.0,x)+4.8*smoothstep(385.0,470.0,x)
    var edge=15.0*(1.0-smoothstep(0.0,14.0,minf(z,DEPTH-z)))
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
