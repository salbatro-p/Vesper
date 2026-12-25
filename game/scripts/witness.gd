extends CharacterBody3D
## A civilian harbour-maintenance witness automaton. No attack behavior.
var witness_id:int=0
var title:String=""
var recorded:bool=false
var home:Vector3
var frame:Node3D
var optic:Node3D
var rotor_l:Node3D
var rotor_r:Node3D
var beacon:MeshInstance3D
var label:Label3D
var light:OmniLight3D
var phase:float=0.0
var attention:Vector3
var attention_time:float=0.0
var shell:StandardMaterial3D
var accent:StandardMaterial3D
var lens:StandardMaterial3D
var dark:StandardMaterial3D
var operating:=false

func mat(c:Color,metal:float=.45,emission:float=0.0)->StandardMaterial3D:
    var m:=StandardMaterial3D.new();m.albedo_color=c;m.metallic=metal;m.roughness=.44
    if emission>0:m.emission_enabled=true;m.emission=c;m.emission_energy_multiplier=emission
    return m
func box(node:Node3D,pos:Vector3,size:Vector3,m:Material)->MeshInstance3D:
    var i:=MeshInstance3D.new();var mesh:=BoxMesh.new();mesh.size=size;i.mesh=mesh;i.material_override=m;i.position=pos;node.add_child(i);return i
func cyl(node:Node3D,pos:Vector3,r:float,h:float,m:Material)->MeshInstance3D:
    var i:=MeshInstance3D.new();var mesh:=CylinderMesh.new();mesh.top_radius=r;mesh.bottom_radius=r;mesh.height=h;mesh.radial_segments=20;i.mesh=mesh;i.material_override=m;i.position=pos;node.add_child(i);return i
func sphere(node:Node3D,pos:Vector3,r:float,m:Material)->MeshInstance3D:
    var i:=MeshInstance3D.new();var mesh:=SphereMesh.new();mesh.radius=r;mesh.height=r*2;mesh.radial_segments=20;mesh.rings=10;i.mesh=mesh;i.material_override=m;i.position=pos;node.add_child(i);return i

func _ready()->void:
    home=position
    collision_layer=1;collision_mask=3
    motion_mode=CharacterBody3D.MOTION_MODE_FLOATING
    var shape:=CollisionShape3D.new();var body:=CapsuleShape3D.new();body.radius=.34;body.height=1.16;shape.shape=body;shape.position.y=1.16;add_child(shape)
    shell=mat(Color(.58,.62,.60),.38)
    accent=mat(Color(.83,.38,.105),.43)
    dark=mat(Color(.045,.075,.09),.50)
    lens=mat(Color(.21,.95,.81),.24,2.3)
    frame=Node3D.new();frame.position.y=1.2;add_child(frame)
    # Articulated industrial inspection unit, separate moving gimbal and stabilizers.
    var body_mesh:=sphere(frame,Vector3.ZERO,.45,shell);body_mesh.scale=Vector3(1,.8,1.12)
    box(frame,Vector3(0,-.20,0),Vector3(.54,.23,.66),dark)
    box(frame,Vector3(0,.23,.07),Vector3(.43,.115,.55),accent)
    # Narrow structural band, inset vents and guide lights break up the spherical silhouette.
    var rim:=MeshInstance3D.new();var torus:=TorusMesh.new();torus.inner_radius=.386;torus.outer_radius=.431;torus.rings=32;torus.ring_segments=8;rim.mesh=torus;rim.material_override=dark;rim.position.y=-.13;frame.add_child(rim)
    for j in range(5):
        box(frame,Vector3(-.16+j*.08,-.15,.415),Vector3(.031,.12,.035),dark)
    for sign_x in [-1,1]:
        box(frame,Vector3(sign_x*.255,.115,-.32),Vector3(.08,.13,.08),accent)
        box(frame,Vector3(sign_x*.19,-.23,-.29),Vector3(.085,.035,.075),lens)
    optic=Node3D.new();optic.position=Vector3(0,.06,-.34);frame.add_child(optic)
    var housing:=cyl(optic,Vector3.ZERO,.23,.20,dark);housing.rotation.x=PI*.5
    var bezel:=cyl(optic,Vector3(0,0,-.115),.18,.055,accent);bezel.rotation.x=PI*.5
    var eye:=sphere(optic,Vector3(0,0,-.16),.135,lens);eye.scale.z=.46
    for x in [-.18,.18]:
        box(optic,Vector3(x,-.09,-.10),Vector3(.045,.045,.05),accent)
    for s in [-1,1]:
        var arm:=Node3D.new();arm.position=Vector3(s*.34,-.06,0);frame.add_child(arm)
        box(arm,Vector3(s*.14,0,0),Vector3(.32,.12,.22),dark)
        cyl(arm,Vector3(s*.30,0,0),.19,.22,accent)
        cyl(arm,Vector3(s*.30,.07,0),.194,.043,dark)
        cyl(arm,Vector3(s*.30,-.14,0),.13,.08,dark)
        cyl(arm,Vector3(s*.30,-.21,0),.085,.025,lens)
        var rotor:=Node3D.new();rotor.position=Vector3(s*.30,.13,0);arm.add_child(rotor)
        box(rotor,Vector3.ZERO,Vector3(.28,.023,.043),dark)
        box(rotor,Vector3.ZERO,Vector3(.043,.023,.28),dark)
        if s<0:rotor_l=rotor
        else:rotor_r=rotor
    beacon=sphere(frame,Vector3(0,.35,.15),.065,lens)
    label=Label3D.new();label.text=title;label.font=load("res://assets/fonts/BarlowCondensed.ttf");label.font_size=36;label.pixel_size=.004;label.outline_size=3;label.position.y=1.94;label.visibility_range_end=14.0;label.billboard=BaseMaterial3D.BILLBOARD_ENABLED;label.modulate=Color(.98,.76,.37);add_child(label)
    light=OmniLight3D.new();light.position=Vector3(0,1.1,-.4);light.light_color=Color(.15,.95,.78);light.light_energy=.6;light.omni_range=2.8;light.shadow_enabled=false;add_child(light)
    phase=float(witness_id)*2.0

func notice(from:Vector3)->void:
    attention=from;attention_time=maxf(attention_time,.35)

func listen(from:Vector3)->void:
    attention=from;attention_time=5.0
    recorded=true
    label.text=title+"  /  ARCHIVED"
    label.modulate=Color(.43,.88,.77)
    operating=true

func _physics_process(dt:float)->void:
    phase+=dt
    var target:=home+Vector3(sin(phase*.33)*.75,0,cos(phase*.29)*.55)
    if attention_time>0:
        attention_time-=dt;target=position
    var off:=target-position
    velocity=Vector3(off.x,0,off.z).limit_length(.65)
    move_and_slide()
    var look:=attention-position if attention_time>0 else velocity
    if Vector2(look.x,look.z).length()>.05:
        rotation.y=lerp_angle(rotation.y,atan2(-look.x,-look.z),dt*4.5)
    frame.position.y=1.17+sin(phase*2.0)*.075
    frame.rotation.z=sin(phase*1.35)*.055
    optic.rotation.x=sin(phase*.95)*.10
    rotor_l.rotate_y(dt*13.0);rotor_r.rotate_y(-dt*13.0)
    light.light_energy=(.65 if recorded else .42)+sin(phase*3.0)*.15
