extends Node3D
## Streaming director for actual contiguous map extension. No terrain teleport,
## no parallel game mode. Low-res visual horizon proxies never provide collision.
const Horizon=preload("res://scripts/frontier_horizon.gd")
const Arch=preload("res://scripts/frontier_architecture.gd")
const Map=preload("res://scripts/frontier_map.gd")
const Chunk=preload("res://scripts/frontier_chunk.gd")
const Assets=preload("res://scripts/frontier_assets.gd")
const Profile=preload("res://scripts/frontier_profile.gd")
var profile=Profile.new()
const Mission=preload("res://scripts/frontier_mission.gd")
var mission=Mission.new()
const Anomaly=preload("res://scripts/frontier_anomaly.gd")
var anomalies=Anomaly.new()
const Chronology=preload("res://scripts/chronology_realms.gd")
var realms=Chronology.new()
const Concord=preload("res://scripts/chronicle_concord.gd")
var concord=Concord.new()
const Southline=preload("res://scripts/southline.gd")
var southline=Southline.new()
const SurfaceIdentity=preload("res://scripts/surface_identity.gd")
const Combat=preload("res://scripts/frontier_combat.gd")
var combat=Combat.new()
var persistent:=false
signal region_entered(index:int)
signal discovered_place(id:String,label:String)
signal damaged(amount:float,kind:String)
signal witness_spoke(name0:String,line:String)
var world:Node3D
var player:CharacterBody3D
var assets=Assets.new()
var chunk_roots:Dictionary={}
var proxies:Dictionary={}
var queue:Array[Vector2i]=[]
var terrain_materials:Array[ShaderMaterial]=[]
var architecture_materials:Dictionary={}
var architecture_paths:Array[String]=[]
var texture_load_queue:Array[String]=[]
var fallback_color:Texture2D
var fallback_normal:Texture2D
var fallback_rough:Texture2D
var marker_metal:StandardMaterial3D
var marker_mats:Array[StandardMaterial3D]=[]
var gate_ready:=false
var warm_started:=false
var prepared:=false
var proxy_queue:Array[Vector2i]=[]
var prop_queue:Array[Vector2i]=[]
var warm_old:Dictionary={}
var old_load_queue:Array[String]=[]
var warm_textures:Dictionary={}
var textures:Dictionary={}
var max_prop_us:=0
var max_proxy_us:=0
var max_warm_us:=0
var max_frame_work_us:=0
var pending_prop_count:=0
const TARGET_STEP_US:=3400
const OLD_SLUGS=["industrial-factory-building","castle-ruins","sci-fi-power-generator","stone-archway","sci-fi-portal-gate","abandoned-warehouse-building","modern-factory-building","port-container-crane","40-foot-shipping-container","ancient-ruins","ancient-egyptian-obelisk","desktop-computer-monitor","wooden-crate","sci-fi-computer-terminal","quartz-crystal-cluster"]

var current_tile=Vector2i(-99,-99)
var current_region:=-1
var southern_zone:=false
var discovered:Dictionary={}
var visits:Dictionary={}
var hp:=120.0
var max_hp:=120.0
var recovery:=0.0
var hazard_time:=0.0
var danger_label:=""
var hazards:Array=[]
var last_safe:=Vector3(65,1.0,80)
var safe_timer:=0.0
var stream_max_us:=0
var stream_last_us:=0
var stream_total_builds:=0
var stream_unloads:=0
var peak_active:=0
var active:=false
var sky_material:ShaderMaterial
var old_sky:Sky
var old_sun_rotation:Vector3
var old_sun_color:Color
var old_sun_energy:float
var old_ambient:Color
var old_ambient_energy:float
var old_fog:Color
var old_density:float
var old_fog_enabled:bool
var horizon_queue:Array[Vector2i]=[]
var horizon_root:Node3D
var region_look:=0.0
var danger_count:=0
var hazard_hits:=0
var spawn_falls:=0
func setup(w:Node3D,p:CharacterBody3D,persist_state:bool=false)->void:
    world=w;player=p;persistent=persist_state
    if persistent:profile.load_profile()
    discovered=profile.discovered.duplicate();visits=profile.visits.duplicate()
    max_hp=150.0 if player.upgrades.get("reserve",false) else 120.0;hp=max_hp
func _ready()->void:
    marker_metal=world._mat(Color(.10,.17,.22),.38,.54)
    for ri in range(3):
        marker_mats.append(world._mat(Map.REGIONS[ri].color,.25,.20,2.0))
    _build_gate()
    combat.name="FrontierCombat";combat.setup(self);add_child(combat)
    mission.name="ExpeditionMission";mission.setup(self);add_child(mission)
    anomalies.name="SouthernExpeditions";anomalies.setup(self);add_child(anomalies)
    realms.name="ChronologyRealms";realms.setup(self);add_child(realms)
    concord.name="ChronicleConcord";concord.setup(self);add_child(concord)
    southline.name="Southline";southline.setup(self);add_child(southline)

func _build_gate()->void:
    # The old rail remains unchanged in story, Surge and Rift. Only free-roam
    # creates this director, replacing the exact east rail span with a visible gate gap.
    var rail:StaticBody3D
    for n in world.get_children():
        if n is StaticBody3D and n.get_meta("solid_label","")=="BreakwaterRail" and n.position.x>54.5:rail=n;break
    if not is_instance_valid(rail):
        push_error("Frontier entrance could not resolve east rail");return
    rail.set_deferred("collision_layer",0);rail.queue_free()
    _box(Vector3(54.8,.65,55.5),Vector3(.24,1.3,33),marker_metal,true,"EastRailSouth")
    _box(Vector3(54.8,.65,101.5),Vector3(.24,1.3,27),marker_metal,true,"EastRailNorth")
    var mat=world._mat(Color(.32,.39,.44),.45,.42)
    _box(Vector3(66,-.65,80),Vector3(20.4,1.3,16),mat,true,"FrontierBridge")
    for z in [72.05,87.95]:
        _box(Vector3(66,.70,z),Vector3(20.4,1.4,.18),marker_metal,true,"BridgeRailing")
        for j in range(5):
            _box(Vector3(57+j*4.5,1.0,z),Vector3(.20,2.0,.28),marker_metal,true,"BridgePost")
    for z in [73.5,86.5]:
        _box(Vector3(55,2.5,z),Vector3(.7,5.0,.8),marker_metal,true,"GatePillar")
        _box(Vector3(54.6,2.5,z),Vector3(.08,3.6,.17),marker_mats[0],false,"GateGlow")
    _box(Vector3(55,4.95,80),Vector3(.65,.4,14),marker_metal,true,"GateLintel")
    var label=Label3D.new();label.text="F R O N T I E R S  /  E A S T  G A T E";label.position=Vector3(54.5,5.28,80)
    label.rotation.y=-PI*.5;label.pixel_size=.015;label.font_size=32;label.outline_size=8;label.modulate=Color(.32,.86,1);add_child(label)
    # Floor strips visually connect to terrain.
    for z in [76.8,83.2]:_box(Vector3(66,.018,z),Vector3(20.3,.025,.095),marker_mats[0],false,"BridgeRunway")
    gate_ready=true

func _box(p:Vector3,s:Vector3,m:Material,solid:bool,label:String)->Node3D:
    var root=StaticBody3D.new() if solid else Node3D.new()
    root.name=label;root.position=p;add_child(root)
    var mesh=MeshInstance3D.new();var b=BoxMesh.new();b.size=s;mesh.mesh=b;mesh.material_override=m;root.add_child(mesh)
    if solid:
        var sh=BoxShape3D.new();sh.size=s;var cs=CollisionShape3D.new();cs.shape=sh;root.add_child(cs)
    return root

func _warm_all()->void:
    warm_started=true
    # Prioritize the terrain textures before any nonessential model warm requests.
    assets.warm_request()
    for id0 in ["gravel_ground_01","forest_leaves_02","cracked_red_ground","rock_ground_02"]:
        for suffix in ["Diffuse","nor_gl","Rough"]:
            var path="res://assets/textures/frontiers/"+id0+"_"+suffix+".jpg"
            texture_load_queue.append(path)
    for slug in ["rusty_metal_sheet","metal_plate","mossy_stone_wall","rock_wall_08"]:
        for suffix in ["Diffuse","nor_gl","Rough"]:
            var path=Arch.TEX+slug+"_"+suffix+".jpg"
            architecture_paths.append(path)
            texture_load_queue.append(path)
    for ri in range(6):
        for slot in range(2):
            for channel in ["Diffuse","nor_gl"]:
                var path=SurfaceIdentity.source_path(ri,slot,channel)
                if path not in architecture_paths and path not in texture_load_queue:texture_load_queue.append(path)
    for ri in range(3,6):
        for channel in ["Diffuse","nor_gl","Rough"]:texture_load_queue.append(_ground_path(ri,channel))
    architecture_paths.append("res://assets/textures/quay_Diffuse.jpg")
    texture_load_queue.append("res://assets/textures/quay_Diffuse.jpg")
    for slug in OLD_SLUGS:
        if world.cache.has(slug):continue
        old_load_queue.append(slug)
func architecture_ready(site:Dictionary,phase:int)->bool:
    if architecture_materials.is_empty():architecture_materials=Arch.material_set(self)
    # Structural collision and the matching visible shell are never delayed by
    # unrelated remote region textures. Wait only for actual detailed props used
    # in that phase; texture materials are hot-updated as native loads complete.
    var required=[]
    if site.kind=="yard" and phase==2:required=["wooden-crate"]
    elif site.kind=="lab" and phase==2:required=["desktop-computer-monitor","wooden-crate","sci-fi-computer-terminal"]
    elif site.kind=="shrine" and phase==2:required=["quartz-crystal-cluster"]
    elif site.kind=="court" and phase==2:required=["ancient-egyptian-obelisk"]
    for slug in required:
        if not world.cache.has(slug):return false
    return true
func _refresh_architecture_map(path:String)->void:
    if architecture_materials.is_empty():return
    if path.ends_with("quay_Diffuse.jpg"):architecture_materials.concrete.albedo_texture=textures[path];return
    for pair in [["rust","rusty_metal_sheet"],["plate","metal_plate"],["moss","mossy_stone_wall"],["ash","rock_wall_08"]]:
        var m=architecture_materials[pair[0]]
        if path.ends_with(pair[1]+"_Diffuse.jpg"):m.albedo_texture=textures[path]
        elif path.ends_with(pair[1]+"_nor_gl.jpg"):m.normal_texture=textures[path]
        elif path.ends_with(pair[1]+"_Rough.jpg"):m.roughness_texture=textures[path]
func _poll_warm()->void:
    var start=Time.get_ticks_usec()
    assets.warm_poll()
    for slug in warm_old.keys():
        var path:String=warm_old[slug]
        if ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_LOADED:
            world.cache[slug]=ResourceLoader.load_threaded_get(path);warm_old.erase(slug);break
    if warm_old.size()<2 and not old_load_queue.is_empty():
        var slug=old_load_queue.pop_front()
        var path="res://assets/models/"+slug+".glb"
        if world.cache.has(slug):pass
        elif ResourceLoader.load_threaded_request(path,"PackedScene",false)==OK:warm_old[slug]=path
        else:push_error("Failed old model prewarm: "+slug)
    for path in warm_textures.keys():
        var load_state=ResourceLoader.load_threaded_get_status(path)
        if load_state==ResourceLoader.THREAD_LOAD_LOADED:
            textures[path]=ResourceLoader.load_threaded_get(path);warm_textures.erase(path)
            if prepared:_refresh_terrain_map(path)
            _refresh_architecture_map(path)
            break
        elif load_state==ResourceLoader.THREAD_LOAD_FAILED:
            warm_textures.erase(path);push_error("Texture prewarm failed: "+path);break
    if warm_textures.size()<3 and not texture_load_queue.is_empty():
        var path=texture_load_queue.pop_front()
        if ResourceLoader.load_threaded_request(path,"Texture2D",false)==OK:warm_textures[path]=path
        else:push_warning("Texture request could not start: "+path)
    max_warm_us=maxi(max_warm_us,Time.get_ticks_usec()-start)
func _exit_tree()->void:
    # Prevent orphaned threaded native resource requests on quickly returning to menu.
    assets.drain()
    for path in warm_textures.keys():
        if ResourceLoader.load_threaded_get_status(path) in [ResourceLoader.THREAD_LOAD_IN_PROGRESS,ResourceLoader.THREAD_LOAD_LOADED]:ResourceLoader.load_threaded_get(path)
    for slug in warm_old.keys():
        var path:String=warm_old[slug]
        if ResourceLoader.load_threaded_get_status(path) in [ResourceLoader.THREAD_LOAD_IN_PROGRESS,ResourceLoader.THREAD_LOAD_LOADED]:ResourceLoader.load_threaded_get(path)
    warm_textures.clear();warm_old.clear();texture_load_queue.clear();old_load_queue.clear()
func _tex(path:String)->Texture2D:
    if not textures.has(path):
        if warm_textures.has(path):textures[path]=ResourceLoader.load_threaded_get(path);warm_textures.erase(path)
        else:textures[path]=load(path)
    return textures[path]
func landmark_assets_ready(poi:Dictionary)->bool:
    match str(poi.kind):
        "hero_backdrop":return assets.ready(poi.slug) if poi.slug=="jungle-temple-ruins" else world.cache.has(poi.slug)
        "industrial_site":return world.cache.has(["abandoned-warehouse-building","modern-factory-building","port-container-crane"][int(poi.variant)%3]) and world.cache.has("40-foot-shipping-container")
        "crown_site":return world.cache.has("ancient-egyptian-obelisk") and world.cache.has("ancient-ruins")
        "machine":return assets.ready("electrical-substation")
        "wild":return assets.ready("poly-real-tree") if int(poi.region)==1 else assets.ready("poly-ash-tree")
        "ruin","anomaly":return true
        "southline":return world.cache.has(poi.slug)
        "checkpoint":return world.cache.has("sci-fi-power-generator")
        _:return world.cache.has("stone-archway" if int(poi.region)>0 else "sci-fi-portal-gate")
func _flat_tex(color:Color)->Texture2D:
    var im=Image.create_empty(4,4,false,Image.FORMAT_RGB8);im.fill(color)
    return ImageTexture.create_from_image(im)
func _terrain_tex(path:String,default0:Texture2D)->Texture2D:
    return textures.get(path,default0)
func _ground_path(ri:int,channel:String)->String:
    if ri<3:return "res://assets/textures/frontiers/"+["gravel_ground_01","forest_leaves_02","cracked_red_ground"][ri]+"_"+channel+".jpg"
    return "res://assets/textures/p12b/"+["damp_beach_sand","cobblestone_floor_04","sand_01"][ri-3]+"/"+channel+".jpg"
func terrain_index(t:Vector2i)->int:return Map.region_index(Map.origin(t).x+16)+(3 if t.y>=10 else 0)
func _refresh_terrain_map(path:String)->void:
    for ri in range(terrain_materials.size()):
        for slot in range(2):
            var prefix="site_a" if slot==0 else "site_b"
            if path==SurfaceIdentity.source_path(ri,slot,"Diffuse"):terrain_materials[ri].set_shader_parameter(prefix+"_albedo",textures[path])
            if path==SurfaceIdentity.source_path(ri,slot,"nor_gl"):terrain_materials[ri].set_shader_parameter(prefix+"_normal",textures[path])
        for pair in [["ground_albedo","Diffuse"],["ground_normal","nor_gl"],["ground_rough","Rough"]]:
            if path==_ground_path(ri,pair[1]):terrain_materials[ri].set_shader_parameter(pair[0],textures[path])
        if path.ends_with("rock_ground_02_Diffuse.jpg"):terrain_materials[ri].set_shader_parameter("path_albedo",textures[path])
        if path.ends_with("rock_ground_02_nor_gl.jpg"):terrain_materials[ri].set_shader_parameter("path_normal",textures[path])
func _init_terrain()->void:
    if prepared:return
    fallback_color=_flat_tex(Color(.44,.43,.39));fallback_normal=_flat_tex(Color(.5,.5,1));fallback_rough=_flat_tex(Color(.9,.9,.9))
    for ri in range(6):
        var mat=ShaderMaterial.new();mat.shader=load("res://assets/shaders/frontier_terrain.gdshader")
        for pair in [["ground_albedo","Diffuse"],["ground_normal","nor_gl"],["ground_rough","Rough"]]:
            mat.set_shader_parameter(pair[0],_terrain_tex(_ground_path(ri,pair[1]),fallback_color if pair[1]=="Diffuse" else fallback_normal if pair[1]=="nor_gl" else fallback_rough))
        mat.set_shader_parameter("path_albedo",_terrain_tex("res://assets/textures/frontiers/rock_ground_02_Diffuse.jpg",fallback_color))
        mat.set_shader_parameter("path_normal",_terrain_tex("res://assets/textures/frontiers/rock_ground_02_nor_gl.jpg",fallback_normal))
        mat.set_shader_parameter("ground_tint",[Color(.74,.78,.80),Color(.73,.80,.67),Color(.95,.80,.70),Color(.68,.84,.88),Color(.74,.91,.86),Color(.94,.60,.39)][ri])
        mat.set_shader_parameter("path_tint",[Color(.63,.66,.69),Color(1.06,.82,.58),Color(.62,.49,.41),Color(.68,.77,.79),Color(.68,.76,.57),Color(.53,.34,.24)][ri])
        for slot in range(2):
            var prefix="site_a" if slot==0 else "site_b"
            mat.set_shader_parameter(prefix+"_albedo",_terrain_tex(SurfaceIdentity.source_path(ri,slot,"Diffuse"),fallback_color))
            mat.set_shader_parameter(prefix+"_normal",_terrain_tex(SurfaceIdentity.source_path(ri,slot,"nor_gl"),fallback_normal))
        mat.set_shader_parameter("terrain_variation",load("res://assets/textures/frontiers/terrain_variation.png"))
        mat.set_shader_parameter("rock_tint",[Color(.57,.61,.65),Color(.56,.62,.49),Color(.64,.46,.34),Color(.55,.68,.70),Color(.56,.73,.58),Color(.72,.43,.27)][ri])
        terrain_materials.append(mat)
    # Permanent low-detail proxies establish large-scale silhouette. Exact high-resolution
    # geometry/collision is built only around the player with priority and hysteresis.
    for x in range(Map.COLS):
        for z in range(Map.ROWS):proxy_queue.append(Vector2i(x,z))
    proxy_queue.sort_custom(func(a:Vector2i,b:Vector2i):return a.distance_squared_to(Vector2i(0,2))<b.distance_squared_to(Vector2i(0,2)))
    _create_hazards()
    horizon_root=Node3D.new();horizon_root.name="VisualGeologicSkyline";add_child(horizon_root)
    for ri in range(3):
        for side in [-1]:horizon_queue.append(Vector2i(ri,side))
    prepared=true
func _add_proxy(t:Vector2i)->void:
    var start_us=Time.get_ticks_usec();var start=Map.origin(t)
    var m=MeshInstance3D.new();m.name="Proxy_%02d_%02d"%[t.x,t.y];m.mesh=Chunk.make_mesh(t,4);m.material_override=terrain_materials[terrain_index(t)]
    m.position=Vector3(start.x,-.10,start.y);m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(m);proxies[t]=m
    m.visible=not chunk_roots.has(t)
    max_proxy_us=maxi(max_proxy_us,Time.get_ticks_usec()-start_us)

func _create_hazards()->void:
    for info in [
        {"id":"storm_heart","kind":"ION SURGE","x":141.0,"z":106.0,"r":6.0,"period":5.4,"on":1.8,"damage":12.0,"color":Color(.3,.74,1)},
        {"id":"whisper_pool","kind":"TOXIC SPORES","x":285.0,"z":111.0,"r":6.5,"period":6.0,"on":2.8,"damage":8.0,"color":Color(.58,.95,.42)},
        {"id":"cinder_fissure","kind":"CINDER FISSURE","x":449.0,"z":110.0,"r":5.6,"period":4.4,"on":1.8,"damage":16.0,"color":Color(1,.40,.17)},
        {"id":"salt_flash","kind":"SALT FLASH","x":185.0,"z":427.0,"r":5.5,"period":6.0,"on":1.35,"damage":13.0,"color":Color(.35,.85,1)},
        {"id":"rain_surge","kind":"RAIN SURGE","x":340.0,"z":427.0,"r":6.8,"period":7.2,"on":2.6,"damage":9.0,"color":Color(.28,1,.68)},
        {"id":"thermal_wake","kind":"THERMAL WAKE","x":490.0,"z":427.0,"r":7.0,"period":5.2,"on":2.0,"damage":17.0,"color":Color(1,.45,.21)}]:
        var node=Node3D.new();node.name=info.id;node.position=Map.world_point(info.x,info.z,.10);add_child(node)
        var mesh=MeshInstance3D.new();var ring=TorusMesh.new();ring.inner_radius=float(info.r)-.20;ring.outer_radius=float(info.r);ring.rings=48;ring.ring_segments=7;mesh.mesh=ring
        var mat=StandardMaterial3D.new();mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;mat.albedo_color=Color(info.color.r,info.color.g,info.color.b,.55);mesh.material_override=mat;mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;node.add_child(mesh)
        # At terrain slope the projected ring is visual warning, actual damage uses radius & ground-level check.
        var marker=MeshInstance3D.new();var prism=PrismMesh.new();prism.size=Vector3(.32,2.3,.32);marker.mesh=prism;marker.position.y=1.6;marker.material_override=marker_mats[Map.region_index(info.x)];node.add_child(marker)
        var label=Label3D.new();label.position.y=3.2;label.font_size=32;label.pixel_size=.011;label.outline_size=6;label.billboard=BaseMaterial3D.BILLBOARD_ENABLED;label.modulate=info.color;label.visibility_range_end=28;node.add_child(label)
        var record=info.duplicate();record.node=node;record.material=mat;record.label=label;record.hit_cd=0.0;hazards.append(record)

func _process(_dt:float)->void:
    if not is_instance_valid(player) or not gate_ready or realms.active:return
    var start=Time.get_ticks_usec()
    var p=player.global_position
    if not warm_started and p.x>10.0 and p.z>35.0:_warm_all()
    if warm_started:_poll_warm()
    if not prepared and p.x>28.0 and p.z>48.0 and p.z<115.0:_init_terrain()
    if not prepared:return
    if p.x<30.0:
        if not active:_unload_all()
        return
    if p.z>Map.DEPTH+50.0:return # prewarm the old terrain before a physical return crossing
    var t=Map.tile_at(p)
    if t!=current_tile:
        _update_queue(t)
        current_tile=t
    if not horizon_queue.is_empty() and Time.get_ticks_usec()-start<TARGET_STEP_US:
        var band=horizon_queue.pop_front();Horizon.build_strip(horizon_root,band.x,band.y)
    # First let terrain collision appear around player; scenery sliced separately.
    if not queue.is_empty():
        var next=queue.pop_front()
        if not chunk_roots.has(next):_load_chunk(next)
    # Budget is an aim, not hard real-time guarantee; record each overrunning step.
    var max_steps=5
    while not proxy_queue.is_empty() and Time.get_ticks_usec()-start<TARGET_STEP_US and max_steps>0:
        _add_proxy(proxy_queue.pop_front());max_steps-=1
    var jobs=0
    while not prop_queue.is_empty() and Time.get_ticks_usec()-start<TARGET_STEP_US and jobs<4:
        var next=prop_queue.pop_front()
        if not chunk_roots.has(next):continue
        var chunk=chunk_roots[next];var a=Time.get_ticks_usec();var did=chunk.advance_build()
        max_prop_us=maxi(max_prop_us,Time.get_ticks_usec()-a)
        if not chunk.complete:
            if did:prop_queue.push_front(next)
            else:prop_queue.append(next)
        jobs+=1
    pending_prop_count=prop_queue.size()
    max_frame_work_us=maxi(max_frame_work_us,Time.get_ticks_usec()-start)

func _update_queue(t:Vector2i)->void:
    queue.clear()
    var needed:Array[Vector2i]=[]
    for x in range(t.x-2,t.x+3):
        for z in range(t.y-2,t.y+3):
            var v=Vector2i(x,z)
            if Map.valid_tile(v) and not chunk_roots.has(v):needed.append(v)
    needed.sort_custom(func(a:Vector2i,b:Vector2i):return a.distance_squared_to(t)<b.distance_squared_to(t))
    queue=needed
    prop_queue.sort_custom(func(a:Vector2i,b:Vector2i):return a.distance_squared_to(t)<b.distance_squared_to(t))
    for old in chunk_roots.keys():
        if absi(old.x-t.x)>2 or absi(old.y-t.y)>2:_unload_chunk(old)
func _load_chunk(t:Vector2i)->void:
    var begin=Time.get_ticks_usec()
    var chunk=Chunk.new();chunk.configure(self,t);add_child(chunk);chunk_roots[t]=chunk
    if proxies.has(t):proxies[t].visible=false
    prop_queue.append(t)
    stream_last_us=Time.get_ticks_usec()-begin;stream_max_us=maxi(stream_max_us,stream_last_us);stream_total_builds+=1;peak_active=maxi(peak_active,chunk_roots.size())
func _unload_chunk(t:Vector2i)->void:
    if chunk_roots.has(t):
        chunk_roots[t].queue_free();chunk_roots.erase(t);prop_queue.erase(t);stream_unloads+=1
        if proxies.has(t):proxies[t].visible=true
func _unload_all()->void:
    for t in chunk_roots.keys():_unload_chunk(t)
    queue.clear();prop_queue.clear();current_tile=Vector2i(-99,-99)
func _physics_process(dt:float)->void:
    if not is_instance_valid(player) or realms.active:return
    var p=player.global_position
    if realms.reach.contains(p):
        if not active:_enter()
        if player.is_on_floor():last_safe=p+Vector3.UP*.5
        current_region=Map.region_index(p.x);southern_zone=true
        recovery=maxf(0,recovery-dt)
        if recovery<=0:hp=minf(max_hp,hp+dt*4.0)
        if hp<=0:_respawn()
        return
    if p.x>=56.0 and p.z>=0 and p.z<=Map.DEPTH:
        if not active:_enter()
        if p.x>=Map.START_X:
            var ri=Map.region_index(p.x)
            var new_south=p.z>=320.0
            if ri!=current_region or new_south!=southern_zone:
                current_region=ri;southern_zone=new_south;visits[ri]=true;region_entered.emit(ri);_update_lighting(ri)
            for poi in Map.POIS:
                if Vector2(p.x-float(poi.x),p.z-float(poi.z)).length()<(15.0 if player.upgrades.get("survey_scope",false) else 9.0) and not discovered.has(poi.id):
                    if profile.discover(poi.id,int(poi.region)):
                        discovered[poi.id]=true;discovered_place.emit(poi.id,poi.name)
                        if persistent and profile.persist()!=OK:push_warning("Frontier discovery could not be saved")
        safe_timer+=dt
        if safe_timer>.6:
            safe_timer=0.0
            if player.is_on_floor() and p.z>10 and p.z<Map.DEPTH-10.0 and p.x<544 and danger_label.is_empty():last_safe=p+Vector3.UP*.7
        hazard_time+=dt;_update_hazards(dt)
        max_hp=(150.0 if player.upgrades.get("reserve",false) else 120.0)+(20.0 if profile.owned("veil_hunter") else 0.0)+(35.0 if profile.owned("crown_titan") else 0.0)+(25.0 if profile.expedition_complete else 0.0)+(15.0 if profile.anomalies.has("hollow_cairn") else 0.0)+(20.0 if profile.realm_rewards.has("verdant") else 0.0)+(10.0 if profile.concord=="reunite" else 0.0)+(15.0 if profile.southline_rewards.has("rain_archive") else 0.0)+(15.0 if profile.realm_rewards.has("silva") else 0.0)
        recovery=maxf(0,recovery-dt)
        if recovery<=0:hp=minf(max_hp,hp+dt*(7.0 if player.upgrades.get("medic",false) else 4.0)*(1.35 if profile.owned("veil_watcher") else 1.0)*(1.25 if profile.anomalies.has("moon_archive") else 1.0)*(1.25 if profile.realm_rewards.has("tide") else 1.0)*(1.15 if profile.southline_rewards.has("iron_cistern") else 1.0)*(1.15 if profile.realm_rewards.has("stormworks") else 1.0)*(1.20 if player.upgrades.get("field_balm",false) else 1.0))
        if hp<=0:
            _respawn()
    elif active and p.x<56:
        active=false;current_region=-1;danger_label="";_restore_lighting()
func _update_hazards(dt:float)->void:
    danger_label=""
    danger_count=0
    for h in hazards:
        var p=player.global_position;var d=Vector2(p.x-float(h.x),p.z-float(h.z)).length()
        var phase=fposmod(hazard_time+float(h.x)*.017,float(h.period))
        var on=phase<float(h.on)
        h.node.visible=d<108.0
        if not h.node.visible:continue
        h.material.albedo_color=Color(h.color.r,h.color.g,h.color.b,.88 if on else .30)
        h.label.text=h.kind+("  /  ACTIVE" if on else "  /  %.1fs"%(h.period-phase))
        h.hit_cd=maxf(0.0,float(h.hit_cd)-dt)
        if d<float(h.r)+3:
            danger_count+=1
            danger_label=h.kind+(" ACTIVE" if on else " IN %.1fs"%(h.period-phase))
        if on and d<float(h.r) and p.y<Map.height(p.x,p.z)+2.8 and h.hit_cd<=0:
            h.hit_cd=.85;hazard_hits+=1;take_damage(float(h.damage),str(h.kind))
func take_damage(amount:float,kind:String)->void:
    var dealt=amount*(.8 if player.upgrades.get("aegis",false) else 1.0)*(.9 if profile.concord=="shelter" else 1.0)
    if profile.owned("arc_keeper") and kind in ["ION SURGE","TOXIC SPORES","CINDER FISSURE"]:dealt*=.75
    if kind=="ION SURGE" and profile.anomalies.has("signal_vault"):dealt*=.8
    if kind=="TOXIC SPORES" and profile.anomalies.has("glass_grove"):dealt*=.8
    if kind=="CINDER FISSURE" and profile.anomalies.has("ash_observatory"):dealt*=.8
    if profile.realm_rewards.has("astral") and kind in ["ION SURGE","TOXIC SPORES","CINDER FISSURE","CHRONOLOGY HAZARD","TIDE CURRENT","SUN MIRAGE","ASTRAL WIND"]:dealt*=.85
    if player.upgrades.get("weather_mesh",false) and kind in ["ION SURGE","TOXIC SPORES","CINDER FISSURE","CHRONOLOGY HAZARD","TIDE CURRENT","SUN MIRAGE","ASTRAL WIND"]:dealt*=.75
    if profile.southline_rewards.has("sun_vault") and kind in ["ION SURGE","TOXIC SPORES","CINDER FISSURE","SALT FLASH","RAIN SURGE","THERMAL WAKE"]:dealt*=.85
    if player.upgrades.get("oath_aegis",false) and kind in ["SALT FLASH","RAIN SURGE","THERMAL WAKE","SECOND ACT WEATHER"]:dealt*=.88
    hp=maxf(0,hp-dealt);recovery=(2.0 if player.upgrades.get("medic",false) else 3.0)*(.65 if profile.owned("lab_remnant") else 1.0)
    damaged.emit(dealt,kind)
func _respawn()->void:
    # Actual defeat checkpoint, not a traversal shortcut. No loot payout on defeat.
    player.release(false);player.grapple_on=false;player.position=Vector3(66,1.5,80);player.velocity=Vector3.ZERO
    hp=max_hp;recovery=0;spawn_falls+=1;damaged.emit(0,"RETURNED TO EAST GATE")
func recovery_point()->Vector3:
    spawn_falls+=1;take_damage(9 if player.upgrades.get("lifeline_spool",false) else 18,"FALL");return last_safe
func _enter()->void:
    active=true
    var env=world.world_environment.environment
    old_sky=env.sky;old_sun_rotation=world.sun.rotation_degrees;old_sun_color=world.sun.light_color;old_sun_energy=world.sun.light_energy
    old_ambient=env.ambient_light_color;old_ambient_energy=env.ambient_light_energy;old_fog=env.fog_light_color;old_density=env.fog_density;old_fog_enabled=env.fog_enabled
    # Keep the existing sky and fog material family warm from Quay.
    sky_material=env.sky.sky_material as ShaderMaterial
    if not is_instance_valid(sky_material):
        push_error("Frontier sky material missing")
        return
    sky_material.set_shader_parameter("frontier_active",true)
    _update_lighting(0)
func _update_lighting(ri:int)->void:
    if not is_instance_valid(sky_material):return
    var scheme=[
        [Color(.055,.13,.23),Color(.48,.57,.64),Color(1,.89,.72),Color(.48,.59,.68),Color(.30,.40,.49),.0028],
        [Color(.028,.12,.14),Color(.39,.55,.50),Color(.97,.93,.73),Color(.49,.64,.55),Color(.25,.37,.30),.0042],
        [Color(.19,.074,.095),Color(.63,.40,.28),Color(1,.74,.46),Color(.59,.41,.36),Color(.45,.28,.20),.0034]
    ][ri]
    if southern_zone:
        scheme[0]=[Color(.12,.22,.30),Color(.11,.24,.27),Color(.22,.09,.11)][ri];scheme[1]=[Color(.61,.71,.77),Color(.43,.62,.59),Color(.70,.43,.28)][ri]
    sky_material.set_shader_parameter("zenith",scheme[0]);sky_material.set_shader_parameter("horizon",scheme[1]);sky_material.set_shader_parameter("sun_color",scheme[2]);sky_material.set_shader_parameter("sun_dir",[Vector3(-.5,.35,.7),Vector3(.4,.46,.7),Vector3(.62,.29,-.55)][ri])
    world.sun.light_color=scheme[2];world.sun.rotation_degrees=Vector3(-27,125 if ri==0 else 65 if ri==1 else -50,0);world.sun.light_energy=.91 if ri==1 else 1.02
    var env=world.world_environment.environment;env.ambient_light_color=scheme[3];env.ambient_light_energy=.42;env.fog_light_color=scheme[4];env.fog_density=scheme[5];env.fog_enabled=true
func _restore_lighting()->void:
    if old_sky==null:return
    var env=world.world_environment.environment
    env.sky=old_sky
    if is_instance_valid(sky_material):sky_material.set_shader_parameter("frontier_active",false)
    env.ambient_light_color=old_ambient;env.ambient_light_energy=old_ambient_energy;env.fog_light_color=old_fog;env.fog_density=old_density;env.fog_enabled=old_fog_enabled
    world.sun.rotation_degrees=old_sun_rotation;world.sun.light_color=old_sun_color;world.sun.light_energy=old_sun_energy
