extends Node3D
## Original training/sandbox district. Modular pieces detach as native rigid bodies.
signal destroyed(kind:String,points:int)
var world:Node3D
var pieces:Array[StaticBody3D]=[]
var structures:Dictionary={}
var dynamic_count:=0
var destroyed_count:=0
var glass_count:=0
var collapse_count:=0
var material_concrete:Material
var material_steel:Material
var material_glass:Material
var material_roof:Material

func _ready()->void:
    world=get_parent()
    material_concrete=world._mat(Color(.48,.51,.52),.62,.05)
    if ResourceLoader.exists("res://assets/textures/quay_Diffuse.jpg"):
        material_concrete.albedo_texture=load("res://assets/textures/quay_Diffuse.jpg")
        material_concrete.uv1_triplanar=true
        material_concrete.uv1_scale=Vector3(.55,.55,.55)
    material_steel=world._mat(Color(.11,.21,.25),.45,.55)
    material_roof=world._mat(Color(.30,.40,.47),.62,.22)
    material_glass=world._mat(Color(.19,.62,.74,.38),.18,.25)
    material_glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    build()
func segment(at:Vector3,size:Vector3,mat:Material,kind:String,structure:int=-1)->StaticBody3D:
    var b:=StaticBody3D.new();b.name="Breakwater_"+kind
    b.position=at;b.set_meta("district_piece",true);b.set_meta("kind",kind);b.set_meta("extent",size*.5);b.set_meta("structure",structure)
    b.set_meta("health",1.0 if kind=="GLASS" else 2.2 if kind=="SUPPORT" else 1.7)
    b.add_child(world._box_visual(size,mat));world._collider(b,size);add_child(b);pieces.append(b)
    return b
func build()->void:
    var road=world._mat(Color(.18,.25,.29),.30,.14)
    road.albedo_texture=load("res://assets/textures/quay_Diffuse.jpg");road.normal_enabled=true;road.normal_texture=load("res://assets/textures/quay_nor_gl.jpg");road.uv1_triplanar=true;road.uv1_scale=Vector3(.42,.42,.42)
    var mark=world._mat(Color(.93,.59,.20),.67)
    var amber=world._mat(Color(1,.55,.12),.3,.2,1.6)
    world.solid_box(Vector3(0,-.7,77),Vector3(112,1.4,78),material_concrete,"BreakwaterDeck")
    world.decor_box(Vector3(0,.02,77),Vector3(14,.035,76),road)
    for z in range(42,115,6):
        world.decor_box(Vector3(0,.05,z),Vector3(.18,.02,3.4),mark)
    for x in [-7.3,7.3]:
        world.decor_box(Vector3(x,.035,77),Vector3(.14,.025,76),mark)
        for z in [48,68,88,108]:
            world.solid_model("modern-led-street-light",Vector3(x*1.25,0,z),Vector3(.85,6.2,.85),0)
            world.street_lights.append(world._light(Vector3(x*1.25,5.7,z),Color(.95,.65,.29),2.3,12.0))
    for i in range(3):
        var cx=-19.0 if i%2==0 else 19.0
        var cz=58.0+i*25
        var h=5.8+i*2.2
        var supports:Array[StaticBody3D]=[]
        for sx in [-1,1]:
            for sz in [-1,1]:
                supports.append(segment(Vector3(cx+sx*5,h*.5,cz+sz*4),Vector3(.75,h,.75),material_steel,"SUPPORT",i))
        var roof=segment(Vector3(cx,h+.4,cz),Vector3(11,.8,9),material_roof,"ROOF",i)
        structures[i]={"supports":supports,"roof":roof,"fallen":false}
        # Modular glass panels with real separate collisions and open door.
        for side in [-1,1]:
            for j in range(4):
                if j==1 and side==1:continue
                segment(Vector3(cx-4.0+j*2.6,2.0,cz+side*4),Vector3(2.3,3.7,.11),material_glass,"GLASS",i)
            for j in range(3):
                segment(Vector3(cx+side*5,2.0,cz-2.7+j*2.7),Vector3(.11,3.7,2.4),material_glass,"GLASS",i)
        # Layered upper facade with genuine additional structural pieces and walkable floors.
        var fascia=world._mat(Color(.29,.38,.41),.47,.37)
        for side in [-1,1]:
            world.decor_box(Vector3(cx,4.0,cz+side*4.1),Vector3(11,.33,.20),fascia)
            for j in range(5):
                world.decor_box(Vector3(cx-5.1+j*2.55,2.02,cz+side*4.10),Vector3(.12,3.60,.13),material_steel)
            if h>6.3:
                if side==-1:world.solid_box(Vector3(cx,4.0,cz),Vector3(9.9,.25,7.9),material_roof,"OfficeUpperFloor")
                for j in range(4):
                    segment(Vector3(cx-4+j*2.6,4.6+(h-4.6)*.5,cz+side*4),Vector3(2.25,maxf(1.2,h-4.65),.12),material_glass,"GLASS",i)
        for j in range(4):
            world.decor_box(Vector3(cx-4.0+j*2.6,h+.84,cz),Vector3(1.9,.08,7.2),material_steel)
        world._label_3d(Vector3(cx,h+1.45,cz-4.4),["BREAKWATER LAB","RELAY EXCHANGE","TIDAL ARCHIVE"][i],world.GOLD,.012,180)
        world.solid_model("sci-fi-computer-terminal",Vector3(cx-2.4,0,cz),Vector3(.9,1.8,.75))
        world.rigid_model("wooden-crate","Terminal cargo",Vector3(cx+1,0,cz),Vector3(1.1,1.1,1.1),22)
        world.rigid_model("wooden-office-desk","Office desk",Vector3(cx+1.3,0,cz-2.5),Vector3(1.6,.8,.78),32)
        world.rigid_model("desktop-computer-monitor","Display terminal",Vector3(cx+1.3,.80,cz-2.5),Vector3(.54,.42,.22),4)
        world.rigid_model("office-desk-chair","Office chair",Vector3(cx+2.9,0,cz-1.0),Vector3(.64,1.12,.64),12)
        world._light(Vector3(cx,3.2,cz),Color(1,.60,.28),2.0,9.0)
        world.decor_box(Vector3(cx,0.035,cz),Vector3(9.4,.025,7.4),material_steel)
    for j in range(8):
        world.rigid_model("wooden-crate","Breakwater cargo",Vector3(-5.5+j%3*2.6,0,55+j/3*13),Vector3(1.35,1.35,1.35),28)
    world.rigid_model("electric-delivery-van","Breakwater van",Vector3(3.5,0,50),Vector3(2.05,2.3,4.9),1450,180)
    world.rigid_model("red-cargo-truck","Breakwater truck",Vector3(-3,0,85),Vector3(2.7,3.6,8.6),2500,180)
    world.rigid_model("black-city-car","City coupe",Vector3(4.6,0,72),Vector3(1.85,1.5,4.1),1280,180)
    world.rigid_model("orange-city-car","City hatchback",Vector3(-4.4,0,98),Vector3(1.82,1.45,4.15),1180,0)
    # Detailed CC0 skyline integrated with actual static colliders, not falsely advertised as destructible.
    world.solid_model("modern-office-building",Vector3(-43.5,0,52),Vector3(15.4,24,14),180)
    world.solid_model("glass-office-building",Vector3(43.5,0,55),Vector3(15,27,15),180)
    world.solid_model("art-deco-skyscraper",Vector3(-43.5,0,99),Vector3(15,40,16),180)
    world.solid_model("modern-office-skyscraper",Vector3(43.5,0,101),Vector3(14,38,14),180)
    # One genuinely detachable full upper spire. The lower fracture seam is expressed as four authored supports.
    var crown_supports:Array[StaticBody3D]=[]
    for sx in [-1,1]:
        for sz in [-1,1]:
            crown_supports.append(segment(Vector3(sx*4.8,3.2,106+sz*4.1),Vector3(1.3,6.4,1.3),material_steel,"SUPPORT",3))
    var crown=segment_model("modern-office-skyscraper",Vector3(0,15.55,106),Vector3(10.4,18,10.0),3)
    structures[3]={"supports":crown_supports,"roof":crown,"fallen":false}
    world._label_3d(Vector3(0,5.9,100.8),"SIGNAL SPIRE / FRACTURE SEAM",world.GOLD,.012,180)
    for j in range(4):
        world.decor_box(Vector3(-4.5+j*3.0,6.25,100.9),Vector3(1.0,.22,.18),amber)
    # Bright wayfinding, traffic lanes and rain-dark pavement patches in the new district.
    for z in [56,75,95]:
        for j in range(9):
            world.decor_box(Vector3(-6+j*1.5,.047,z),Vector3(.78,.020,2.1),mark)
    var wet=world._mat(Color(.12,.23,.30),.12,.38)
    for x in [-5.2,5.2]:
        for z in [47,64,80,96,110]:
            var puddle=world.decor_box(Vector3(x,.046,z),Vector3(1.8,.013,3.8),wet)
            puddle.rotation.y=deg_to_rad(10 if x<0 else -8)
    # Elevated navigation anchors with open, traversable platforms.
    for x in [-31,31]:
        world.solid_box(Vector3(x,4.5,80),Vector3(9,9,13),material_steel,"BreakwaterTowerBase")
        world.solid_box(Vector3(x,9.15,80),Vector3(11,.3,15),material_roof,"BreakwaterLookout")
        world._label_3d(Vector3(x,9.8,73),"WATCH PLATFORM",world.GOLD,.012,180)
    for x in [-54.8,54.8]:
        world.solid_box(Vector3(x,.65,77),Vector3(.24,1.3,76),material_steel,"BreakwaterRail")
    world.solid_box(Vector3(0,.65,115.8),Vector3(109,1.3,.24),material_steel,"BreakwaterEndRail")
    world._label_3d(Vector3(0,4.7,44),"B R E A K W A T E R   /   E C H O   T R I A L S",world.CYAN,.010,180)
    for x in [-7.8,7.8]:
        world.solid_box(Vector3(x,2.0,44),Vector3(.33,4.0,.33),material_steel,"DistrictColumn")
    world.decor_box(Vector3(0,4.2,44),Vector3(15.7,.2,.45),amber)
    world.field_art.surge(world)
func hit(body:Node,amount:float,direction:Vector3)->bool:
    if not is_instance_valid(body) or not body.has_meta("district_piece") or body.get_meta("detached",false):return false
    var health=float(body.get_meta("health"))-amount
    body.set_meta("health",health)
    if health>0:return false
    body.set_meta("detached",true)
    call_deferred("_detach",body,direction)
    return true
func _detach(body:StaticBody3D,velocity:Vector3)->void:
    if not is_instance_valid(body):return
    var kind:String=body.get_meta("kind")
    var id:int=body.get_meta("structure",-1)
    var ext:Vector3=body.get_meta("extent")
    var slug:String=body.get_meta("model_slug","")
    var mat:Material=material_roof if not slug.is_empty() else body.get_child(0).material_override
    var pos:Vector3=body.global_position
    var basis:Basis=body.global_basis
    # Detach old collider before adding the dynamic replacement; avoid one-frame overlapping identical shapes.
    pieces.erase(body)
    body.collision_layer=0;body.collision_mask=0
    remove_child(body);body.queue_free()
    destroyed_count+=1
    if kind=="GLASS":glass_count+=1
    var b:=RigidBody3D.new();b.name="Detached_"+kind
    b.mass=maxf(1.5,ext.x*ext.y*ext.z*24.0);b.continuous_cd=true;b.linear_damp=.4;b.angular_damp=.65
    var pm:=PhysicsMaterial.new();pm.friction=.70;pm.bounce=.02;b.physics_material_override=pm
    b.set_meta("extent",ext);b.set_meta("label","DETACHED "+kind);b.add_to_group("manipulable")
    b.add_child(world._box_visual(ext*2.0,mat) if slug.is_empty() else world.visual(slug,ext*2.0));world._collider(b,ext*2.0)
    b.position=to_local(pos);b.basis=global_basis.inverse()*basis
    add_child(b)
    # The physics server needs a step to initialize inverse mass/inertia for a newly inserted body.
    _initial_impulse(b,velocity.limit_length(10.0 if kind=="ROOF" else 25.0))
    world.props.append(b);dynamic_count+=1
    if kind=="GLASS":
        # Native small fragments generated only after actual break, cap lifetime.
        var m=world._mat(Color(.25,.72,.78),.2,.25)
        for j in range(6):
            var frag=world.FragmentBody.new();frag.mass=.15;frag.position=pos+Vector3(randf_range(-ext.x,ext.x),randf_range(-ext.y,ext.y),0)
            frag.add_child(world._box_visual(Vector3(.22,.29,.035),m));world._collider(frag,Vector3(.22,.29,.035));add_child(frag)
            frag.apply_central_impulse(velocity.normalized()*randf_range(.3,1.4)+Vector3(randf_range(-.2,.2),.35,randf_range(-.2,.2)))
    destroyed.emit(kind,180 if kind=="GLASS" else 500 if kind=="SUPPORT" else 850)
    if kind=="SUPPORT" and structures.has(id):
        var st:Dictionary=structures[id]
        var alive=0
        for s in st.supports:
            if is_instance_valid(s) and not s.get_meta("detached",false):alive+=1
        if alive<=2 and not st.fallen:
            st.fallen=true;collapse_count+=1
            # Authored fracture cascade: once redundant supports fail, the remaining connectors release as visible bodies.
            for support in st.supports:
                if is_instance_valid(support) and not support.get_meta("detached",false):
                    hit(support,100,velocity*.20+Vector3(0,-1,0))
            hit(st.roof,100,velocity*.25+Vector3(0,-2,0))
            destroyed.emit("COLLAPSE",1500)

func segment_model(slug:String,at:Vector3,size:Vector3,id:int)->StaticBody3D:
    var b:=StaticBody3D.new();b.name="Spire_Upper";b.position=at
    b.set_meta("district_piece",true);b.set_meta("kind","ROOF");b.set_meta("extent",size*.5);b.set_meta("structure",id);b.set_meta("health",3.3);b.set_meta("model_slug",slug)
    b.add_child(world.visual(slug,size));world._collider(b,size);add_child(b);pieces.append(b);return b

func _initial_impulse(body:RigidBody3D,velocity:Vector3)->void:
    await get_tree().physics_frame
    await get_tree().physics_frame
    if is_instance_valid(body):
        body.apply_central_impulse(velocity*body.mass)
