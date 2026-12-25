extends Node3D
## Original industrial harbour. Physics bodies and visual models share measured geometry.
signal relay_connected(index: int)
signal glass_broken
signal dropped_into_sea
signal destruction_event(kind:String,points:int)

const CargoBody=preload("res://scripts/cargo_body.gd")
const FragmentBody=preload("res://scripts/fragment.gd")
const Witness=preload("res://scripts/witness.gd")
const SurfaceIdentity=preload("res://scripts/surface_identity.gd")
var quay_surface:ShaderMaterial
const Breakwater=preload("res://scripts/breakwater.gd")
const ASSETS = "res://assets/models/"
const CYAN = Color(0.18, 0.92, 0.84)
const GOLD = Color(1.0, 0.66, 0.23)
var cache: Dictionary = {}
var field_art=preload("res://scripts/field_art.gd").new()
var cells: Array[RigidBody3D] = []
var receivers: Array[Area3D] = []
var connected: Array[bool] = [false,false,false]
var props: Array[RigidBody3D] = []
var glass_cells: Array[StaticBody3D] = []
var glow_material: StandardMaterial3D
var style_mat: StandardMaterial3D
var wood_color: Color = Color(0.40,0.28,0.16)
var world_environment: WorldEnvironment
var sun: DirectionalLight3D
var cinematic := true
var spawn := Vector3(0,1,22)
var relay_pos: Array[Vector3] = [Vector3(-9,0,-7),Vector3(21,0,-26),Vector3(-27,0,-42)]
var relay_labels: Array[String] = ["01 / PIER SWITCH","02 / CRANE CONTROL","03 / BEACON UPLINK"]
var gate: StaticBody3D
var score: int = 0
var docking:Dictionary={}
var witnesses:Array[CharacterBody3D]=[]
var relay_lamps:Array[OmniLight3D]=[]
var relay_rings:Array[MeshInstance3D]=[]
var street_lights:Array[OmniLight3D]=[]
var cranes:Array[StaticBody3D]=[]
var district:Node3D
var rift:Node3D
var frontiers:Node3D

func _ready() -> void:
    build()

func _mat(c: Color, rough: float = 0.75, metal: float = 0.0, emission: float = 0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = c
    m.roughness = rough
    m.metallic = metal
    if emission > 0:
        m.emission_enabled = true
        m.emission = c
        m.emission_energy_multiplier = emission
    return m

func _bounds(node: Node3D, xf: Transform3D = Transform3D.IDENTITY) -> AABB:
    var a := AABB()
    var found := false
    if node is MeshInstance3D and node.mesh != null:
        a = xf * node.get_aabb()
        found = true
    for child in node.get_children():
        if child is Node3D:
            var sub := _bounds(child, xf * child.transform)
            if sub.size.length_squared() > 0.000001:
                if found:
                    a = a.merge(sub)
                else:
                    a = sub
                    found = true
    return a

func visual(slug: String, dimensions: Vector3) -> Node3D:
    var holder := Node3D.new()
    var path := ASSETS+slug+".glb"
    if not cache.has(slug):
        cache[slug] = load(path)
    var packed: PackedScene = cache[slug]
    if packed == null:
        push_error("Missing external model "+slug)
        return holder
    var imported := packed.instantiate() as Node3D
    var bounds := _bounds(imported, imported.transform)
    if bounds.size.x <= 0.0001 or bounds.size.y <= 0.0001 or bounds.size.z <= 0.0001:
        push_error("Invalid mesh bounds "+slug)
        imported.queue_free()
        return holder
    var scale_factor := dimensions / bounds.size
    var pivot := Node3D.new()
    pivot.scale = scale_factor
    pivot.position = -bounds.get_center()*scale_factor
    holder.add_child(pivot)
    pivot.add_child(imported)
    _apply_lod(imported)
    return holder

func _apply_lod(n:Node)->void:
    if n is MeshInstance3D:
        n.lod_bias=.65
    for child in n.get_children():_apply_lod(child)

func _collider(body: CollisionObject3D, size: Vector3, offset: Vector3 = Vector3.ZERO) -> void:
    var col := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    col.shape = shape
    col.position = offset
    body.add_child(col)

func solid_model(slug: String, p: Vector3, size: Vector3, yaw: float = 0.0, collidable: bool = true) -> Node3D:
    var obj: Node3D
    if collidable:
        var b := StaticBody3D.new()
        _collider(b,size)
        obj = b
    else:
        obj = Node3D.new()
    obj.name = slug
    obj.position = p+Vector3(0,size.y*0.5,0)
    obj.rotation.y = deg_to_rad(yaw)
    obj.add_child(visual(slug,size))
    add_child(obj)
    return obj

func _box_visual(size: Vector3, material: Material) -> MeshInstance3D:
    var m := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    m.mesh = mesh
    m.material_override = material
    return m

func solid_box(p: Vector3, size: Vector3, mat: Material, label: String = "structure") -> StaticBody3D:
    var b := StaticBody3D.new()
    b.name = label
    b.set_meta("solid_label",label)
    b.position = p
    b.add_child(_box_visual(size,mat))
    _collider(b,size)
    add_child(b)
    return b

func decor_box(p: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
    var m := _box_visual(size,mat)
    m.position = p
    m.set_meta("batch_decor",true)
    add_child(m)
    return m

func rigid_model(slug: String, label: String, p: Vector3, size: Vector3, mass_kg: float, yaw: float = 0.0) -> RigidBody3D:
    var b = CargoBody.new()
    b.name = label.replace(" ","_")
    b.position = p+Vector3(0,size.y/2.0,0)
    b.rotation.y=deg_to_rad(yaw)
    b.mass = mass_kg
    b.linear_damp = 0.12
    b.angular_damp = 0.4
    b.continuous_cd = true
    b.contact_monitor = true
    b.max_contacts_reported=6
    var physics := PhysicsMaterial.new()
    physics.friction=0.70
    physics.bounce=0.17
    b.physics_material_override=physics
    b.add_to_group("manipulable")
    b.set_meta("label",label)
    b.set_meta("extent",size*0.5)
    b.add_child(visual(slug,size))
    _collider(b,size)
    add_child(b)
    props.append(b)
    b.body_entered.connect(_prop_contact.bind(b))
    b.hard_contact.connect(_hard_glass_contact)
    return b

func _hard_glass_contact(other:Node,impact:Vector3)->void:
    if is_instance_valid(other) and other.has_meta("district_piece") and is_instance_valid(district):
        district.hit(other,minf(4.0,impact.length()/6.5),impact*.8)
        return
    if is_instance_valid(other) and other.has_meta("breakable") and not other.get_meta("broken",false):
        other.set_meta("broken",true)
        call_deferred("_shatter",other,impact)
    
func _prop_contact(other: Node, b: RigidBody3D) -> void:
    if is_instance_valid(other) and other.has_meta("breakable") and not other.get_meta("broken",false):
        if maxf(b.linear_velocity.length(),float(b.get_meta("impact_speed",0.0))) > 4.8:
            other.set_meta("broken",true)
            call_deferred("_shatter",other,b.linear_velocity)

func _glass(p: Vector3, size: Vector3) -> void:
    var g := StaticBody3D.new()
    g.position=p
    g.name="Reinforced_Glass"
    g.set_meta("breakable",true)
    g.set_meta("broken",false)
    g.set_meta("extent",size*.5)
    _collider(g,size)
    var m:=_mat(Color(.30,.75,.82,.27),.15,.2)
    m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    g.add_child(_box_visual(size,m))
    add_child(g)
    glass_cells.append(g)

func _shatter(g: Node3D, velocity: Vector3) -> void:
    if not is_instance_valid(g):
        return
    var p:=g.global_position
    var e:Vector3=g.get_meta("extent")
    g.queue_free()
    var mat:=_mat(Color(.38,.76,.81),.19,.3)
    for i in range(18):
        var b=FragmentBody.new()
        var size:=Vector3(e.x/3.2,e.y/3.2,.045)
        b.mass=.25
        b.position=p+Vector3(randf_range(-e.x,e.x),randf_range(-e.y,e.y),0)
        b.rotation=Vector3(randf(),randf(),randf())
        b.add_child(_box_visual(size,mat))
        _collider(b,size)
        b.continuous_cd=true
        add_child(b)
        b.apply_central_impulse(velocity.normalized()*randf_range(1.0,3.0)+Vector3(randf_range(-1,1),randf_range(.2,2),randf_range(-1,1)))
    score+=150
    destruction_event.emit("GLASS",150)
    glass_broken.emit()

func _label_3d(p:Vector3, text:String, color:Color=CYAN, pixels:float=.009, yaw:float=0) -> Label3D:
    var l:=Label3D.new()
    l.text=text
    l.position=p
    l.rotation.y=deg_to_rad(yaw)
    l.font=load("res://assets/fonts/BarlowCondensed.ttf")
    l.font_size=62
    l.pixel_size=pixels
    l.modulate=color
    l.outline_modulate=Color(.02,.05,.08,0.92)
    l.outline_size=8
    add_child(l)
    return l

func _light(p:Vector3,c:Color,energy:float,reach:float) -> OmniLight3D:
    var l:=OmniLight3D.new()
    l.position=p
    l.light_color=c
    l.light_energy=energy
    l.omni_range=reach
    l.shadow_enabled=false
    add_child(l)
    return l

func _make_cell(index:int,p:Vector3) -> void:
    var b:=RigidBody3D.new()
    b.name="EchoCell_%s"%index
    b.position=p+Vector3(0,.56,0)
    b.mass=4.2
    b.continuous_cd=true
    b.linear_damp=.23
    b.angular_damp=.5
    b.add_to_group("manipulable")
    b.set_meta("label","ECHO CELL %02d"%(index+1))
    b.set_meta("cell_index",index)
    b.set_meta("extent",Vector3(.54,.54,.54))
    var shell := visual("sci-fi-power-generator",Vector3(1.08,1.08,1.08))
    b.add_child(shell)
    var ring:=MeshInstance3D.new()
    var torus:=TorusMesh.new()
    torus.inner_radius=.63
    torus.outer_radius=.67
    torus.rings=32
    torus.ring_segments=10
    ring.mesh=torus
    ring.material_override=glow_material
    b.add_child(ring)
    _collider(b,Vector3(1.08,1.08,1.08))
    add_child(b)
    props.append(b)
    cells.append(b)
    b.set_meta("home",b.position)

func _receiver(i:int,p:Vector3) -> void:
    solid_model("sci-fi-computer-terminal",p+Vector3(1.6,0,0),Vector3(1.1,2.2,.85),0)
    var base:=solid_box(p+Vector3(0,.16,0),Vector3(2.1,.32,2.1),style_mat,"Receiver")
    var ring:=MeshInstance3D.new()
    var t:=TorusMesh.new()
    t.inner_radius=.80
    t.outer_radius=.90
    t.rings=48
    t.ring_segments=8
    ring.mesh=t
    ring.position=p+Vector3(0,.39,0)
    ring.material_override=glow_material
    add_child(ring)
    var area:=Area3D.new()
    area.position=p+Vector3(0,1.2,0)
    area.collision_layer=0
    area.collision_mask=1
    var shape:=SphereShape3D.new()
    shape.radius=1.55
    var collision:=CollisionShape3D.new()
    collision.shape=shape
    area.add_child(collision)
    add_child(area)
    area.set_meta("index",i)
    receivers.append(area)
    var title:=_label_3d(p+Vector3(0,3.3,0),relay_labels[i],GOLD,.007)
    title.billboard=BaseMaterial3D.BILLBOARD_ENABLED
    relay_rings.append(ring)
    var lamp:=OmniLight3D.new()
    lamp.position=p+Vector3(0,2.4,0);lamp.light_color=GOLD;lamp.light_energy=.65;lamp.omni_range=7.5;lamp.shadow_enabled=false;add_child(lamp);relay_lamps.append(lamp)
    base.set_meta("receiver",i)

func _physics_process(_delta:float) -> void:
    for b in docking.keys():
        if not is_instance_valid(b) or b.freeze:
            docking.erase(b)
            continue
        var i=int(b.get_meta("cell_index"))
        var target=relay_pos[i]+Vector3(0,.95,0)
        var remaining:float=float(docking[b])-_delta
        if remaining<=0:
            docking.erase(b)
            continue
        docking[b]=remaining
        var spring=(target-b.global_position)*18.0-b.linear_velocity*9.0
        b.apply_central_force(spring.limit_length(70)*b.mass)
    for body in props:
        if is_instance_valid(body):body.set_meta("impact_speed",body.linear_velocity.length())
    for i in range(receivers.size()):
        if connected[i]:
            continue
        for b in receivers[i].get_overlapping_bodies():
            if b is RigidBody3D and b.has_meta("cell_index") and int(b.get_meta("cell_index"))==i and not b.get_meta("held",false) and b.linear_velocity.length()<2.8:
                _activate(i,b)
                break
    for cell in cells:
        if is_instance_valid(cell) and cell.position.y < -5 and not cell.freeze:
            cell.linear_velocity=Vector3.ZERO
            cell.angular_velocity=Vector3.ZERO
            cell.position=cell.get_meta("home")
    for p in props:
        if is_instance_valid(p) and not p.has_meta("cell_index") and p.position.y < -20:
            p.queue_free()

func dock_state(body:RigidBody3D)->String:
    if not is_instance_valid(body) or not body.has_meta("cell_index"):return "none"
    var i=int(body.get_meta("cell_index"))
    if connected[i]:return "none"
    var target=relay_pos[i]+Vector3(0,.95,0)
    if body.global_position.distance_to(target)>3.25:return "none"
    var query=PhysicsRayQueryParameters3D.create(body.global_position,target,1,[body.get_rid()])
    var hit=get_world_3d().direct_space_state.intersect_ray(query)
    return "ready" if hit.is_empty() else "blocked"

func can_dock(body:RigidBody3D)->bool:
    return dock_state(body)=="ready"

func dock(body:RigidBody3D)->void:
    if can_dock(body):
        body.set_meta("held",false)
        docking[body]=3.0
    
func restore_relays(values:Array)->void:
    for i in range(mini(values.size(),cells.size())):
        if bool(values[i]):
            connected[i]=true
            _relay_visual(i)
            var b=cells[i]
            b.freeze=true
            b.collision_layer=0;b.collision_mask=0
            b.remove_from_group("manipulable")
            b.position=relay_pos[i]+Vector3(0,.95,0)
    if connected.count(true)==3 and is_instance_valid(gate):gate.position.y=8.0

func _activate(i:int,b:RigidBody3D) -> void:
    if connected[i]:
        return
    connected[i]=true
    _relay_visual(i)
    docking.erase(b)
    b.set_meta("held",false)
    b.remove_from_group("manipulable")
    b.set_deferred("freeze",true)
    b.set_deferred("collision_layer",0)
    b.set_deferred("collision_mask",0)
    create_tween().tween_property(b,"position",relay_pos[i]+Vector3(0,.95,0),.45).set_trans(Tween.TRANS_CUBIC)
    score+=750
    relay_connected.emit(i)
    if connected.all(func(v:bool):return v) and is_instance_valid(gate):
        create_tween().tween_property(gate,"position:y",8.0,2.0).set_trans(Tween.TRANS_CUBIC)

func set_quality(high:bool) -> void:
    cinematic=high
    if sun != null:
        sun.shadow_enabled=high
    if world_environment != null:
        # Avoid fog shader variant compilation when crossing a region. Quality
        # controls density, not fog existence; region or Rift owns its density.
        world_environment.environment.fog_enabled=true
        if not (is_instance_valid(frontiers) and frontiers.active) and not is_instance_valid(rift):
            world_environment.environment.fog_density=.0030 if high else .0012
    for i in range(street_lights.size()):
        street_lights[i].visible=high or i%4<2

func build() -> void:
    glow_material=_mat(CYAN,.27,.35,2.6)
    style_mat=_mat(Color(.055,.11,.13),.48,.55)
    var concrete:=_mat(Color(.71,.78,.78),.85,.0)
    var albedo_path="res://assets/textures/quay_Diffuse.jpg"
    if ResourceLoader.exists(albedo_path):
        concrete.albedo_texture=load(albedo_path)
        concrete.normal_enabled=true
        concrete.normal_texture=load("res://assets/textures/quay_nor_gl.jpg")
        concrete.roughness_texture=load("res://assets/textures/quay_Rough.jpg")
        concrete.uv1_triplanar=true
        concrete.uv1_scale=Vector3(.31,.31,.31)
    var asphalt:=_mat(Color(.28,.34,.40),.48,.09)
    if concrete.albedo_texture!=null:
        asphalt.albedo_texture=load("res://assets/textures/frontiers/gravel_ground_01_Diffuse.jpg");asphalt.normal_enabled=true;asphalt.normal_texture=load("res://assets/textures/frontiers/gravel_ground_01_nor_gl.jpg")
        asphalt.uv1_triplanar=true;asphalt.uv1_scale=Vector3(.42,.42,.42)
    var marking:=_mat(Color(.75,.44,.13),.75)
    var white:=_mat(Color(.65,.70,.72),.80)
    var iron:=_mat(Color(.13,.26,.30),.51,.55)
    var amber:=_mat(GOLD,.26,.22,2.4)
    # Distinct harbour sunrise; layered horizon, actual sunlight/shadows.
    world_environment=WorldEnvironment.new()
    var env:=Environment.new()
    env.background_mode=Environment.BG_SKY
    var sky:=Sky.new()
    var sky_mat:=ShaderMaterial.new()
    sky_mat.shader=load("res://assets/shaders/harbour_sky.gdshader")
    sky.sky_material=sky_mat
    sky.process_mode=Sky.PROCESS_MODE_INCREMENTAL
    sky.radiance_size=Sky.RADIANCE_SIZE_64
    env.sky=sky
    env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color=Color(.50,.64,.83)
    env.ambient_light_energy=.54
    env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
    env.fog_enabled=true
    env.fog_light_color=Color(.15,.22,.31)
    env.fog_density=.0030
    env.fog_sun_scatter=.03
    env.fog_sky_affect=.12
    world_environment.environment=env
    add_child(world_environment)
    sun=DirectionalLight3D.new()
    sun.rotation_degrees=Vector3(-14,127,0)
    sun.light_color=Color(1,.72,.44)
    sun.light_energy=.96
    sun.shadow_enabled=true
    sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
    sun.directional_shadow_max_distance=58
    add_child(sun)
    quay_surface=SurfaceIdentity.make_quay()
    solid_box(Vector3(0,-.7,-16),Vector3(112,1.4,108),quay_surface,"HarbourPier")
    decor_box(Vector3(0,.018,-16),Vector3(11,.035,98),asphalt)
    for j in range(16):
        decor_box(Vector3(0,.045,31-j*6.4),Vector3(.18,.025,3.4),marking)
    for x in [-5.6,5.6]:
        decor_box(Vector3(x,.05,-16),Vector3(.16,.025,96),white)
    # Coast, water and landmark ship beyond the working quay.
    var water:=MeshInstance3D.new()
    var plane:=PlaneMesh.new()
    plane.size=Vector2(600,600)
    water.mesh=plane
    water.position=Vector3(0,-1.25,-14)
    var shader:=Shader.new()
    shader.code="""shader_type spatial;
    render_mode cull_disabled;
    varying vec3 world;
    void vertex(){VERTEX.y+=sin(VERTEX.x*.14+TIME*.45)*.11+cos(VERTEX.z*.22+TIME*.56)*.09;world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
    void fragment(){float w=sin(world.x*.58+world.z*.21+TIME*.72)*cos(world.z*.42-TIME*.49);float f=pow(1.-max(dot(normalize(NORMAL),normalize(VIEW)),0.),4.);ALBEDO=mix(vec3(.025,.16,.21),vec3(.39,.63,.68),f*.72)+w*.025;ROUGHNESS=.31;METALLIC=.30;}
    """
    var water_mat:=ShaderMaterial.new()
    water_mat.shader=shader
    water.material_override=water_mat
    add_child(water)
    solid_model("cargo-container-ship",Vector3(77,-1,-45),Vector3(15,15,66),0,false)
    solid_model("floating-crane-barge",Vector3(-78,-1,-24),Vector3(21,22,19),-20,false)
    for v in [Vector3(-42,0,-47),Vector3(45,0,-37)]:
        cranes.append(precise_static_model("port-container-crane",v,Vector3(18,33,25),20 if v.x<0 else -90))
    # Actual modular containers: varied colors and arrangements via source variants.
    for i in range(6):
        var z:float=18.0-i*11.0
        solid_model("40-foot-shipping-container",Vector3(-39,0,z),Vector3(2.55,2.65,11.9),0)
        if i%2==0:
            solid_model("40-foot-shipping-container",Vector3(-39,2.65,z),Vector3(2.55,2.65,11.9),0)
        if i<4:
            solid_model("40-foot-shipping-container",Vector3(38,0,z),Vector3(2.55,2.65,11.9),0)
    solid_model("industrial-factory-building",Vector3(-22,0,14),Vector3(24,9.7,15),90)
    solid_model("modern-factory-building",Vector3(23,0,-5),Vector3(23,8.1,18),-90)
    solid_model("abandoned-factory-building",Vector3(35,0,-48),Vector3(23,12.0,16),-90)
    solid_model("open-shipping-container",Vector3(-23,0,-18),Vector3(2.65,2.75,6.5),90)
    # Navigation landmark anchors and barriers, distinct rather than uniform city blocks.
    for i in range(8):
        var z=28.0-i*12
        for x in [-7.5,7.5]:
            solid_model("modern-led-street-light",Vector3(x,0,z),Vector3(.94,6.1,.82),180 if x<0 else 0)
            street_lights.append(_light(Vector3(x,5.8,z),Color(.93,.59,.26) if i%2==0 else Color(.36,.70,1),1.9,11.5))
    for i in range(7):
        for x in [-53.5,53.5]:
            solid_model("harbor-mooring-bollard",Vector3(x,0,28-i*15),Vector3(.8,.8,.8))
    # Physical crates and vehicles. No scripted mesh-only pickups.
    rigid_model("electric-delivery-van","Delivery van",Vector3(4,0,12),Vector3(2,2.3,4.8),1400,-14)
    rigid_model("forklift","Dock forklift",Vector3(-14,0,1),Vector3(1.7,2.55,3.5),1850,0)
    rigid_model("red-cargo-truck","Cargo truck",Vector3(13,0,-36),Vector3(2.65,3.5,8.4),2500,0)
    for i in range(9):
        rigid_model("wooden-crate","Cargo crate",Vector3(-18+i%3*2.5,0,-9-i/3*3),Vector3(1.3,1.3,1.3),24,i*11)
    for i in range(5):
        rigid_model("wooden-crate","Supply crate",Vector3(13+i*2,0,-20),Vector3(.92,.92,.92),15,i*19)
    # Real breakable window frame on a short service booth.
    var side=Vector3(-11.5,1.6,-21.5)
    solid_box(side+Vector3(-2,0,0),Vector3(.35,3.2,.36),iron,"Frame")
    solid_box(side+Vector3(2,0,0),Vector3(.35,3.2,.36),iron,"Frame")
    solid_box(side+Vector3(0,1.65,0),Vector3(4.35,.35,.40),iron,"Frame")
    _glass(side,Vector3(3.64,2.95,.10))
    # Office at starting point: cinematic transmission station and recovered suit.
    var room_skin:=_mat(Color(.64,.77,.79),.72,.28)
    room_skin.albedo_texture=load("res://assets/textures/frontier_architecture/rusty_metal_sheet_Diffuse.jpg");room_skin.normal_enabled=true;room_skin.normal_texture=load("res://assets/textures/frontier_architecture/rusty_metal_sheet_nor_gl.jpg");room_skin.roughness_texture=load("res://assets/textures/frontier_architecture/rusty_metal_sheet_Rough.jpg");room_skin.uv1_triplanar=true;room_skin.uv1_scale=Vector3(.50,.50,.50)
    solid_box(Vector3(-3,3.1,29),Vector3(7,.25,5),room_skin,"ControlRoomRoof")
    solid_box(Vector3(-6.4,1.55,29),Vector3(.26,3.1,5),room_skin,"RoomWall")
    solid_box(Vector3(-3,1.55,31.4),Vector3(7,3.1,.25),room_skin,"RoomWall")
    solid_model("sci-fi-computer-terminal",Vector3(-3.2,0,27),Vector3(1.05,1.8,.75),0)
    solid_model("astronaut-space-suit",Vector3(-5.2,0,30),Vector3(.67,1.76,.52),15,false)
    _label_3d(Vector3(-3,2.3,27),"ECHO SYSTEMS",GOLD,.010)
    _light(Vector3(-3,2.6,28),CYAN,2.0,10)
    # Recover cells 1→3 in any order. User can wander and play freely.
    _make_cell(0,Vector3(-6,0,6))
    _make_cell(1,Vector3(12,0,-16))
    _make_cell(2,Vector3(-17,0,-30))
    for i in range(3):
        _receiver(i,relay_pos[i])
    # Beacon terrace, visible from most of the map. Unlocking is narrative reward, not loading a new world.
    var beacon_paving=_mat(Color(.71,.67,.57),.82,.08)
    beacon_paving.albedo_texture=load("res://assets/textures/p10/volcanic_herringbone_01/Diffuse.jpg")
    beacon_paving.normal_enabled=true;beacon_paving.normal_texture=load("res://assets/textures/p10/volcanic_herringbone_01/nor_gl.jpg")
    beacon_paving.uv1_triplanar=true;beacon_paving.uv1_scale=Vector3(.32,.32,.32)
    solid_box(Vector3(0,.52,-56),Vector3(17,1.04,13),beacon_paving,"BeaconTerrace")
    var ramp=solid_box(Vector3(0,.43,-48.05),Vector3(6.5,.18,3.25),iron,"BeaconRamp")
    ramp.rotation.x=deg_to_rad(19.0)
    solid_model("satellite-dish-antenna",Vector3(0,1.04,-56),Vector3(14,16,10),-12,false)
    solid_box(Vector3(0,2.2,-56),Vector3(3.2,2.32,3.2),iron,"ArrayAnchor")
    solid_model("sci-fi-power-generator",Vector3(5,1.04,-53),Vector3(2.2,2.8,2.2),15)
    gate=solid_box(Vector3(0,1.7,-49),Vector3(9,3.4,.4),iron,"SignalGate")
    _label_3d(Vector3(0,4.4,-49),"VESPER ARRAY",GOLD,.012)
    solid_box(Vector3(0,5.7,12),Vector3(10.8,.9,.40),iron,"QuayGantry")
    for x in [-5.7,5.7]:solid_box(Vector3(x,2.72,12),Vector3(.32,5.44,.32),iron,"GantryColumn")
    _label_3d(Vector3(0,5.7,12.23),"QUAY  07  /  DEPARTURES",CYAN,.014)
    _light(Vector3(0,7,-54),GOLD,2.4,18)
    solid_model("red-lighthouse",Vector3(64,-1.0,-63),Vector3(8,31,8),0,false)
    solid_model("metal-water-tower",Vector3(-47,0,-45),Vector3(8,17,8),0,false)
    # Two working districts have distinct ramps and silhouettes.
    solid_model("modern-factory-building",Vector3(-43,0,-58),Vector3(22,8,13),0)
    for x in [-7.2,7.2]:
        decor_box(Vector3(x,.07,-47),Vector3(.38,.08,7),marking)
    # Perimeter rails are honest physical boundaries at the dock edge.
    for x in [-55.3,55.3]:
        for z in range(-65,37,6):
            solid_box(Vector3(x,.72,z),Vector3(.24,1.44,5.8),iron,"DockRail")
    _detail_quay(iron,marking,white,concrete)
    field_art.quay(self)
    _create_witnesses()
    # Backdrop buildings: authored industrial harbour silhouette, outside gameplay.
    for i in range(5):
        solid_model("abandoned-warehouse-building",Vector3(-63+i*30,-.4,-78),Vector3(22,13+i%2*4,18),0,false)
    district=Breakwater.new();district.name="Breakwater";add_child(district)
    district.destroyed.connect(_district_destroyed)
    _batch_decor()

func set_surge_floor(on:bool)->void:
    if is_instance_valid(quay_surface):quay_surface.set_shader_parameter("surge_stage",on)

func _relay_visual(i:int)->void:
    if i>=relay_lamps.size():return
    relay_lamps[i].light_color=CYAN
    relay_lamps[i].light_energy=2.6
    relay_rings[i].material_override=glow_material

    var board=get_node_or_null("QuayLivingStations/DispatchCircuit/RelayStatus_"+str(i))
    if is_instance_valid(board):
        var mat=board.get_child(0).material_override as StandardMaterial3D
        mat.albedo_color=CYAN if connected[i] else Color(.86,.28,.13);mat.emission=mat.albedo_color;mat.emission_energy_multiplier=.65 if connected[i] else .4

func _create_witnesses()->void:
    var names=["W-01 / FOREMAN","W-02 / TIDE WATCH","W-03 / NIGHT SHIFT"]
    for i in range(3):
        var w=Witness.new()
        w.name="Witness_%02d"%(i+1);w.witness_id=i;w.title=names[i]
        w.position=[Vector3(-11,0,17),Vector3(10,0,0),Vector3(-9,0,-37)][i]
        add_child(w);witnesses.append(w)

func _detail_quay(iron:Material,marking:Material,white:Material,concrete:Material)->void:
    # Decoration deliberately does not create surprise collision obstacles in established routes.
    var dark:=_mat(Color(.08,.13,.17),.73,.25)
    var hazard:=_mat(Color(.68,.27,.075),.58,.15)
    var lightmat:=_mat(Color(.96,.57,.22),.28,.2,1.8)
    var blue_light:=_mat(Color(.22,.78,.84),.30,.28,1.3)
    var wet:=_mat(Color(.19,.29,.36),.13,.32)
    for x in [-6.6,6.6]:
        decor_box(Vector3(x,.017,-16),Vector3(.65,.035,96),dark)
        for z in [-3.5,-24.5,-45.0,23.0]:
            decor_box(Vector3(x,.046,z),Vector3(.43,.025,3.0),marking)
        # Wet reflective strips, no separate collision volumes.
        for z in [-36.0,-16.8,3.2,17.0]:
            var p:=decor_box(Vector3(x*.66,.046,z),Vector3(1.38,.012,2.6),wet)
            p.rotation.y=deg_to_rad(11.0 if x<0 else -14.0)
    for z in [18.5,-11.0,-44.0]:
        for j in range(8):
            decor_box(Vector3(-4.8+j*1.36,.052,z),Vector3(.72,.014,2.0),white)
    # Quay navigation, in-world painted location labels and relay approach strips.
    for i in range(relay_pos.size()):
        var p:=relay_pos[i]
        for side in [-1,1]:
            decor_box(p+Vector3(side*1.30,.025,0),Vector3(.13,.02,3.6),marking)
            decor_box(p+Vector3(side*1.30,.035,1.75),Vector3(.5,.027,.16),lightmat)
        for k in range(4):
            var bar:=decor_box(p+Vector3(-1.4+k*.92,.035,2.15),Vector3(.38,.014,.55),hazard)
            bar.rotation.y=PI*.25
    # Layered details on gantry and beacon: recessed beams and illuminated control strips.
    for x in [-4.8,4.8]:
        decor_box(Vector3(x,5.19,12.0),Vector3(1.1,.14,.58),hazard)
        decor_box(Vector3(x,5.72,12.25),Vector3(.16,.56,.025),lightmat)
    for x in [-3.1,3.1]:
        decor_box(Vector3(x,1.11,-51.1),Vector3(.10,.035,4.0),blue_light)
    for j in range(9):
        decor_box(Vector3(-7.4+j*1.85,1.07,-61.4),Vector3(1.15,.03,.20),marking)
    # Steel perimeter infrastructure as visible bands; avoids added colliders.
    for side in [-1,1]:
        var x=side*55.2
        decor_box(Vector3(x,1.45,-16),Vector3(.10,.10,102),hazard)
    # Power station facade.
    decor_box(Vector3(-3,2.94,26.47),Vector3(6.35,.07,.08),blue_light)
    for i in range(4):
        decor_box(Vector3(-6.24,1.1+i*.42,28.6),Vector3(.06,.13,2.4),hazard)
    # Low-profile electrical bollards along the dedicated witness zones.
    for p in [Vector3(-11,0,17),Vector3(10,0,0),Vector3(-9,0,-37)]:
        decor_box(p+Vector3(0,.018,0),Vector3(2.8,.023,2.8),dark)
        for dx in [-1.3,1.3]:
            decor_box(p+Vector3(dx,.035,0),Vector3(.13,.025,2.8),marking)
        for dz in [-1.3,1.3]:
            decor_box(p+Vector3(0,.037,dz),Vector3(2.8,.026,.12),marking)

func _batch_decor()->void:
    var groups:Dictionary={}
    for n in get_children():
        if not n is MeshInstance3D or not n.has_meta("batch_decor") or not n.mesh is BoxMesh:continue
        var key="%s:%s"%[n.mesh.size,n.material_override.get_instance_id()]
        if not groups.has(key):groups[key]=[]
        groups[key].append(n)
    var original:=0;var batched:=0
    for key in groups:
        var items:Array=groups[key]
        if items.size()<4:continue
        var multi:=MultiMesh.new();multi.transform_format=MultiMesh.TRANSFORM_3D;multi.mesh=items[0].mesh;multi.instance_count=items.size()
        var batch:=MultiMeshInstance3D.new();batch.multimesh=multi;batch.material_override=items[0].material_override
        var authored:Array[Transform3D]=[]
        for i in range(items.size()):
            authored.append(items[i].transform)
            multi.set_instance_transform(i,items[i].transform)
            items[i].queue_free()
        batch.set_meta("authored_transforms",authored)
        add_child(batch)
        original+=items.size();batched+=1
    print("QUAY_DECOR_BATCH instances=",original," multimesh_groups=",batched)

func _mesh_faces(node:Node3D,xf:Transform3D,out:PackedVector3Array)->void:
    var t=xf*node.transform
    if node is MeshInstance3D and node.mesh!=null:
        var faces:PackedVector3Array=node.mesh.get_faces()
        for v in faces:out.append(t*v)
    for child in node.get_children():
        if child is Node3D:_mesh_faces(child,t,out)

func precise_static_model(slug:String,p:Vector3,size:Vector3,yaw:float)->StaticBody3D:
    var body:=StaticBody3D.new();body.name=slug+"_Solid"
    body.position=p+Vector3(0,size.y*.5,0);body.rotation.y=deg_to_rad(yaw)
    var art:=visual(slug,size);body.add_child(art)
    var faces:=PackedVector3Array()
    _mesh_faces(art,Transform3D.IDENTITY,faces)
    var shape:=ConcavePolygonShape3D.new()
    shape.set_faces(faces)
    shape.backface_collision=true
    var collider:=CollisionShape3D.new();collider.shape=shape;body.add_child(collider)
    add_child(body)
    print("PRECISE_STATIC ",slug," triangles=",faces.size()/3)
    return body

func _district_destroyed(kind:String,points:int)->void:
    score+=points
    destruction_event.emit(kind,points)

func damage_at(body:Node,amount:float,force:Vector3)->bool:
    if not is_instance_valid(body):return false
    if body.has_meta("realm_actor"):
        return frontiers.realms.player_damage(body,amount,force) if is_instance_valid(frontiers) else false
    if body.has_meta("frontier_actor"):
        return frontiers.combat.player_damage(body,amount,force) if is_instance_valid(frontiers) else false
    if body.has_meta("rift_actor"):
        return rift.player_damage(body,amount,force) if is_instance_valid(rift) else false
    if body.has_meta("district_piece") and is_instance_valid(district):
        return district.hit(body,amount,force)
    if body.has_meta("breakable") and not body.get_meta("broken",false) and amount>=1.0:
        body.set_meta("broken",true);call_deferred("_shatter",body,force);return true
    if body is RigidBody3D and not body.freeze:
        body.apply_central_impulse(force.limit_length(36)*body.mass);return true
    return false

func damage_wave(center:Vector3,radius:float,power:float)->int:
    var count=0
    if is_instance_valid(rift):count+=rift.wave_damage(center,radius,power)
    if is_instance_valid(frontiers):
        if frontiers.realms.active:count+=frontiers.realms.wave_damage(center,radius,power)
        else:count+=frontiers.combat.wave_damage(center,radius,power)
    if is_instance_valid(district):
        for part in district.pieces.duplicate():
            if not is_instance_valid(part):continue
            var off:Vector3=part.global_position-center;var d=off.length()
            if d<radius:
                if district.hit(part,power*(1.0-d/radius*.45),off.normalized()*14.0+Vector3.UP*2.0):count+=1
    for pane in glass_cells:
        if is_instance_valid(pane) and pane.global_position.distance_to(center)<radius and power>=1.1:
            if damage_at(pane,power,(pane.global_position-center).normalized()*18):count+=1
    return count
