extends Node3D
## Native scene effects; geometry/shaders, no copied reference art.
const TEAL=Color(.12,.94,.78)
const GOLD=Color(1.0,.71,.18)
const PURPLE=Color(.63,.19,1)
const RED=Color(1,.19,.14)
var hold_field:MeshInstance3D
var hold_rings:Array[MeshInstance3D]=[]
var charge_orb:MeshInstance3D
var charge_parent:Node3D
var charge_rings:Array[MeshInstance3D]=[]
var vortex_node:Node3D
var vortex_rings:Array[MeshInstance3D]=[]
var vortex_core:MeshInstance3D
var vortex_motes:Array[MeshInstance3D]=[]
var phase:=0.0
var shear_root:Node3D
var shear_core:MeshInstance3D
var shear_mid:MeshInstance3D
var shear_halo:MeshInstance3D
var shear_impact:Node3D
var shear_sparks:CPUParticles3D
var shear_light:OmniLight3D
var shear_residue:=0.0
var low_flash:=false
var mode_gadgets:Array[Node3D]=[]
var field_light:OmniLight3D
var vortex_wisps:MeshInstance3D
var shear_glare:MeshInstance3D
var nova_glare:MeshInstance3D
var charge_arcs:Array[MeshInstance3D]=[]
var shear_ribbons:Array[MeshInstance3D]=[]
var shear_filaments:Array[MeshInstance3D]=[]
var shear_filament_mats:Array[ShaderMaterial]=[]
var shear_packets:Array[MeshInstance3D]=[]
var shear_ribbon_mats:Array[ShaderMaterial]=[]
var shear_focus:MeshInstance3D
var shear_contact:MeshInstance3D
var shear_contact_mat:ShaderMaterial
var shear_muzzle:Node3D
var shear_muzzle_glare:MeshInstance3D
var shear_muzzle_rings:Array[MeshInstance3D]=[]
var shear_damage_impulse:=0.0
var shear_live_heat:=0.0
var shear_impact_rings:Array[MeshInstance3D]=[]
var nova_wave_mesh:MeshInstance3D
var last_wave_count:=0
var live_sparks:=0


func material(c:Color,alpha:float=1.0)->StandardMaterial3D:
    var m:=StandardMaterial3D.new()
    m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    m.albedo_color=Color(c.r,c.g,c.b,alpha)
    m.emission_enabled=true;m.emission=c;m.emission_energy_multiplier=2.1
    if alpha<1:m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    return m
func shell(c:Color,intensity:float=1.0)->ShaderMaterial:
    var m:=ShaderMaterial.new();m.shader=load("res://assets/shaders/energy_field.gdshader")
    m.set_shader_parameter("tint",Color(c.r,c.g,c.b,.84));m.set_shader_parameter("intensity",intensity);return m
func ball(parent:Node3D,radius:float,m:Material)->MeshInstance3D:
    var b:=MeshInstance3D.new();var mesh:=SphereMesh.new();mesh.radius=radius;mesh.height=radius*2;mesh.radial_segments=36;mesh.rings=18
    b.mesh=mesh;b.material_override=m;b.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;parent.add_child(b);return b
func ring(parent:Node3D,radius:float,width:float,m:Material)->MeshInstance3D:
    var b:=MeshInstance3D.new();var mesh:=TorusMesh.new();mesh.inner_radius=maxf(.01,radius-width);mesh.outer_radius=radius;mesh.rings=48;mesh.ring_segments=8
    b.mesh=mesh;b.material_override=m;b.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;parent.add_child(b);return b

func _ready()->void:
    hold_field=ball(self,1,shell(TEAL,1.7));hold_field.visible=false
    for i in range(3):
        var r=ring(hold_field,.92+i*.07,.014,material(TEAL,.44-i*.08));hold_rings.append(r)
    _setup_shear()

func setup_charge(camera:Camera3D)->void:
    charge_parent=Node3D.new();charge_parent.position=Vector3(0,-.16,-1.10);camera.add_child(charge_parent)
    var sol:=ShaderMaterial.new();sol.shader=load("res://assets/shaders/nova_core.gdshader")
    charge_orb=ball(charge_parent,.195,sol)
    nova_glare=_glare_quad(charge_parent,.78,Color(1,.56,.045),.65)
    nova_glare.position.z=.015
    for j in range(2):
        for k in range(3):charge_arcs.append(_beam_mesh(charge_parent,.005,material(Color(1,.78,.19),.9)))
    for i in range(3):
        var r=ring(charge_parent,.245,.008,material(GOLD,.64));r.rotation=Vector3(i*.82,i*1.2,0);charge_rings.append(r)
    charge_parent.visible=false
    _setup_gadgets(camera)

func _process(dt:float)->void:
    phase+=dt
    shear_damage_impulse=maxf(0,shear_damage_impulse-dt*3.2)
    if is_instance_valid(shear_root) and shear_root.visible:
        for i in range(shear_muzzle_rings.size()):
            shear_muzzle_rings[i].rotation.y=phase*(1.2+i*.25)
            shear_muzzle_rings[i].scale=Vector3.ONE*(1.0+shear_live_heat*.22)
        for i in range(shear_impact_rings.size()):
            shear_impact_rings[i].scale=Vector3.ONE*(.88+shear_damage_impulse*.35+i*.12)
    if shear_residue>0:
        shear_residue=maxf(0,shear_residue-dt)
        if shear_residue<=0:hide_shear()
    if is_instance_valid(field_light):field_light.light_energy=0.85 if low_flash else 1.6
    if is_instance_valid(hold_field) and hold_field.visible:
        for i in range(hold_rings.size()):hold_rings[i].rotation=Vector3(i*1.0+phase*.5,phase*1.4,i*.65+phase*.4)
    if is_instance_valid(vortex_node):
        for i in range(vortex_rings.size()):
            vortex_rings[i].rotation=Vector3(i*.58+phase*.55,i*.89+phase*1.8,phase*(.38+i*.13))
        vortex_core.scale=Vector3.ONE*(1.0+sin(phase*2.5)*.045)
        var camera=get_viewport().get_camera_3d()
        if is_instance_valid(vortex_wisps) and is_instance_valid(camera) and camera.global_position.distance_to(vortex_wisps.global_position)>.1:
            vortex_wisps.look_at(camera.global_position,Vector3.UP)
        for i in range(vortex_motes.size()):
            var a=phase*(1.6+i*.06)+TAU*i/vortex_motes.size();var r=2.0+i%4*.68
            vortex_motes[i].position=Vector3(cos(a)*r,sin(a*1.4+i)*1.3,sin(a)*r)

func update_hold(b:Node3D)->void:
    hold_field.visible=is_instance_valid(b)
    if not hold_field.visible:return
    hold_field.global_position=b.global_position+Vector3.UP*float(b.get_meta("extent",Vector3.ZERO).y) if b.has_meta("rift_actor") else b.global_position
    var ext:Vector3=b.get_meta("extent",Vector3.ONE*.6)
    hold_field.global_basis=b.global_basis.orthonormalized()
    hold_field.scale=(ext+Vector3.ONE*.25)*1.22

func update_charge(active:bool,value:float)->void:
    if not is_instance_valid(charge_parent):return
    charge_parent.visible=active
    if active:
        charge_parent.scale=Vector3.ONE*lerpf(.28,1.55,value)
        nova_glare.visible=not low_flash
        for side in range(2):
            var start=Vector3((-1.0 if side==0 else 1.0)*.38,-.20,.20)
            var finish=Vector3((-1.0 if side==0 else 1.0)*.14,-.015,.06)
            var at=start
            for j in range(3):
                var next=start.lerp(finish,float(j+1)/3.0)
                if j<2:next+=Vector3(0,sin(phase*13+j*3+side)*.06,cos(phase*9+j*2)*.05)
                _local_segment(charge_arcs[side*3+j],at,next)
                at=next
        for i in range(3):charge_rings[i].rotation=Vector3(i*.9+phase*2.5,i*.8+phase*3.0,phase)

func burst(at:Vector3,c:Color,size:float=5.0,count:int=28)->void:
    var center:=Node3D.new();add_child(center);center.global_position=at
    for i in range(3):
        var r=ring(center,.8,.036,material(c,.78))
        r.rotation=Vector3(0,i*.3,i*.64)
        var t=create_tween()
        t.set_parallel(true);t.tween_property(r,"scale",Vector3.ONE*size*(1.0-i*.13),.55+i*.12)
        t.tween_property(r.material_override,"albedo_color:a",0.0,.55+i*.12)
    var particles:=CPUParticles3D.new();particles.amount=mini(12,count) if low_flash else count;particles.one_shot=true;particles.lifetime=.65;particles.explosiveness=1.0
    particles.direction=Vector3.UP;particles.spread=170;particles.gravity=Vector3(0,-5,0);particles.initial_velocity_min=4;particles.initial_velocity_max=13
    particles.scale_amount_min=.025;particles.scale_amount_max=.075
    var sphere:=SphereMesh.new();sphere.radius=.5;sphere.height=1.0;sphere.radial_segments=8;sphere.rings=4;sphere.material=material(c)
    particles.mesh=sphere;center.add_child(particles);particles.emitting=true
    var cleanup=create_tween();cleanup.tween_interval(1.1);cleanup.tween_callback(center.queue_free)

func beam(from:Vector3,to:Vector3,c:Color,width:float=.085)->void:
    var d=to-from
    if d.length()<.08:return
    var mi:=MeshInstance3D.new();var cyl:=CylinderMesh.new();cyl.height=d.length();cyl.top_radius=width;cyl.bottom_radius=width;cyl.radial_segments=12
    mi.mesh=cyl;mi.material_override=material(c,.88);mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(mi)
    var y_axis=d.normalized()
    var x_axis=y_axis.cross(Vector3.FORWARD if absf(y_axis.dot(Vector3.FORWARD))<.97 else Vector3.RIGHT).normalized()
    var z_axis=x_axis.cross(y_axis).normalized()
    mi.global_transform=Transform3D(Basis(x_axis,y_axis,z_axis),(from+to)*.5)
    var t=create_tween();t.tween_property(mi.material_override,"albedo_color:a",0.0,.24);t.tween_callback(mi.queue_free)

func start_vortex(at:Vector3)->void:
    end_vortex()
    vortex_node=Node3D.new();add_child(vortex_node);vortex_node.global_position=at
    var black:=StandardMaterial3D.new();black.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;black.albedo_color=Color(.004,.002,.015)
    vortex_core=ball(vortex_node,.68,black)
    vortex_core.scale=Vector3(.88,.72,.88)
    var edge=ring(vortex_node,1.04,.05,material(Color(.85,.29,1),.65));edge.rotation=Vector3(.3,.2,.4)
    vortex_wisps=MeshInstance3D.new();var q:=QuadMesh.new();q.size=Vector2(6.0,6.0);vortex_wisps.mesh=q
    var spiral:=ShaderMaterial.new();spiral.shader=load("res://assets/shaders/vortex_wisps.gdshader");spiral.set_shader_parameter("opacity",.35 if low_flash else .78)
    vortex_wisps.material_override=spiral;vortex_wisps.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;vortex_node.add_child(vortex_wisps)
    var light:=OmniLight3D.new();light.light_color=PURPLE;light.light_energy=1.5;light.omni_range=8;light.shadow_enabled=false;vortex_node.add_child(light);field_light=light
    for i in range(12):
        var mote=ball(vortex_node,.045,material(Color(.87,.50,1),.70));mote.scale=Vector3(1,1,3.5);vortex_motes.append(mote)
    for i in range(5):
        var r=ring(vortex_node,1.35+i*.52,.025+i*.001,material(PURPLE,.55-i*.065))
        vortex_rings.append(r)
    burst(at,PURPLE,3.0,12)
func end_vortex()->void:
    if is_instance_valid(vortex_node):vortex_node.queue_free()
    vortex_node=null;field_light=null;vortex_wisps=null;vortex_rings.clear();vortex_motes.clear()


# A single pooled, continuous cinematic beam: white-hot core, orange plasma sheath,
# soft red volumetric falloff, and localized contact sparks. All transforms are updated
# in place instead of spawning a mesh or tween for every ray sample.
func _beam_mesh(parent:Node3D,r:float,mat:Material)->MeshInstance3D:
    var mi:=MeshInstance3D.new();var c:=CylinderMesh.new();c.height=1.0;c.top_radius=r;c.bottom_radius=r;c.radial_segments=12
    mi.mesh=c;mi.material_override=mat;mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(mi);return mi

func _filament_mesh(offset:float)->ArrayMesh:
    # One normalized helix with 64 segments. All vertices are authored once;
    # no mesh allocation or separate damage rays during actual beam sustain.
    var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in range(65):
        var t=float(i)/64.0;var a=t*TAU*4.0+offset
        for side in [-1.0,1.0]:
            var radial=.115+side*.015
            st.set_uv(Vector2((side+1.0)*.5,t))
            st.add_vertex(Vector3(cos(a)*radial,t-.5,sin(a)*radial))
    for i in range(64):
        for idx in [i*2,i*2+1,i*2+2,i*2+1,i*2+3,i*2+2]:st.add_index(idx)
    st.generate_normals();return st.commit()

func _setup_shear()->void:
    shear_root=Node3D.new();shear_root.name="ShearBeamPool";add_child(shear_root)
    shear_core=_beam_mesh(shear_root,.022,material(Color(1,.96,.82)))
    var inner:=ShaderMaterial.new();inner.shader=load("res://assets/shaders/shear_halo.gdshader");inner.set_shader_parameter("tint",Color(1,.40,.065,.50))
    shear_mid=_beam_mesh(shear_root,.048,inner)
    var soft:=ShaderMaterial.new();soft.shader=load("res://assets/shaders/shear_halo.gdshader")
    soft.set_shader_parameter("tint",Color(1,.08,.012,.32))
    shear_halo=_beam_mesh(shear_root,.16,soft)
    # Pooled crossed plasma ribbons give mobile-compatible optical volume.
    # No ray/damage change and no mesh allocation per physics tick.
    for i in range(2):
        var ribbon=MeshInstance3D.new();var q=QuadMesh.new();q.size=Vector2(2.0,1.0);ribbon.mesh=q
        var mat=ShaderMaterial.new();mat.shader=load("res://assets/shaders/shear_ribbon.gdshader")
        ribbon.material_override=mat;ribbon.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        shear_root.add_child(ribbon);shear_ribbons.append(ribbon);shear_ribbon_mats.append(mat)
    for i in range(2):
        var filament=MeshInstance3D.new();filament.name="HelixFilament"+str(i);filament.mesh=_filament_mesh(i*PI);filament.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        var fm=ShaderMaterial.new();fm.shader=preload("res://assets/shaders/shear_filament.gdshader")
        fm.set_shader_parameter("filament_tint",Color(1.,.54,.13,.72) if i==0 else Color(1.,.19,.03,.60))
        filament.material_override=fm;shear_root.add_child(filament);shear_filaments.append(filament);shear_filament_mats.append(fm)
    for i in range(6):
        var packet=ring(shear_root,.092,.012,material(Color(1,.61,.18),.53))
        packet.name="TravelingCharge"+str(i);shear_packets.append(packet)
    shear_muzzle=Node3D.new();shear_root.add_child(shear_muzzle)
    shear_muzzle_glare=_glare_quad(shear_muzzle,.32,Color(1,.29,.055),.66)
    shear_focus=ball(shear_muzzle,.034,material(Color(1,.86,.55)))
    for i in range(3):
        var r=ring(shear_muzzle,.075+i*.035,.009,material(Color(1,.48,.12),.65-i*.12))
        r.rotation.x=PI*.5;r.position.z=-.03-i*.04;shear_muzzle_rings.append(r)
    shear_impact=Node3D.new();shear_root.add_child(shear_impact)
    ball(shear_impact,.068,material(Color(1,.90,.59)))
    shear_contact=MeshInstance3D.new();var contact_quad=QuadMesh.new();contact_quad.size=Vector2(1.00,1.00);shear_contact.mesh=contact_quad
    shear_contact_mat=ShaderMaterial.new();shear_contact_mat.shader=load("res://assets/shaders/shear_contact.gdshader")
    shear_contact.material_override=shear_contact_mat;shear_contact.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;shear_contact.position.z=.014;shear_impact.add_child(shear_contact)
    for i in range(2):
        var rings=ring(shear_impact,.14+i*.10,.014,material(Color(1,.50,.10),.53-i*.14));rings.rotation.x=PI*.5;rings.position.z=.025+i*.01;shear_impact_rings.append(rings)
    shear_glare=_glare_quad(shear_impact,.82,Color(1,.28,.03),.88)
    shear_light=OmniLight3D.new();shear_light.light_color=Color(1,.22,.04);shear_light.light_energy=2.2;shear_light.omni_range=3.8;shear_light.shadow_enabled=false;shear_impact.add_child(shear_light)
    shear_sparks=CPUParticles3D.new();shear_sparks.amount=36;shear_sparks.lifetime=.32;shear_sparks.local_coords=false
    shear_sparks.direction=Vector3(0,0,1);shear_sparks.spread=42;shear_sparks.initial_velocity_min=2.5;shear_sparks.initial_velocity_max=8.0
    shear_sparks.gravity=Vector3(0,-7,0);shear_sparks.scale_amount_min=.35;shear_sparks.scale_amount_max=1.0
    var spark:=BoxMesh.new();spark.size=Vector3(.017,.017,.22);spark.material=material(Color(1,.53,.10));shear_sparks.mesh=spark
    shear_sparks.emitting=false;shear_impact.add_child(shear_sparks)
    hide_shear()

func update_shear(origin:Vector3,finish:Vector3,hit:bool,normal:Vector3,heat:float=0.0,damage_tick:bool=false)->void:
    var d=finish-origin
    if d.length()<.05:return
    shear_root.visible=true;shear_residue=.14;shear_live_heat=clampf(heat,0.0,1.0)
    if damage_tick:shear_damage_impulse=1.0
    var y=d.normalized()
    var x=y.cross(Vector3.UP if absf(y.dot(Vector3.UP))<.96 else Vector3.RIGHT).normalized()
    var z=x.cross(y).normalized()
    var width=lerpf(.86,1.30,shear_live_heat)
    for b in [shear_core,shear_mid,shear_halo]:
        b.global_transform=Transform3D(Basis(x*width,y*d.length(),z*width),(origin+finish)*.5)
    for i in range(shear_ribbons.size()):
        var ribbon=shear_ribbons[i]
        var tangent=x if i==0 else z
        var norm=tangent.cross(y).normalized()
        ribbon.global_transform=Transform3D(Basis(tangent*(.22+heat*.10),y*d.length(),norm),(origin+finish)*.5)
        ribbon.visible=not low_flash
        shear_ribbon_mats[i].set_shader_parameter("heat",shear_live_heat)
        shear_ribbon_mats[i].set_shader_parameter("length_m",d.length())
        shear_ribbon_mats[i].set_shader_parameter("reduced",1.0 if low_flash else 0.0)
    var travel=fmod(phase*.80,1.0)
    for i in range(shear_filaments.size()):
        var filament=shear_filaments[i]
        filament.global_transform=Transform3D(Basis(x*width,y*d.length(),z*width),(origin+finish)*.5)
        filament.visible=not low_flash
        shear_filament_mats[i].set_shader_parameter("heat",shear_live_heat)
        shear_filament_mats[i].set_shader_parameter("travel",phase*1.5+i*.5)
    for i in range(shear_packets.size()):
        var packet=shear_packets[i];var f=fposmod(travel+float(i)/float(shear_packets.size()),1.0)
        var size0=(.72+.48*shear_live_heat)*(0.7+0.3*sin(f*PI))
        packet.global_transform=Transform3D(Basis(x*size0,y,z*size0),origin+d*f)
        packet.visible=not low_flash and d.length()>2.0 and f>.03 and f<.97
    shear_muzzle.global_position=origin
    shear_muzzle.look_at(finish,Vector3.UP if absf(y.dot(Vector3.UP))<.96 else Vector3.RIGHT)
    shear_muzzle_glare.visible=not low_flash
    for r in shear_muzzle_rings:r.visible=not low_flash
    shear_contact.visible=hit and not low_flash
    shear_contact_mat.set_shader_parameter("contact_power",.70+shear_damage_impulse*.30)
    shear_contact_mat.set_shader_parameter("reduced",1.0 if low_flash else 0.0)
    for r in shear_impact_rings:r.visible=hit and not low_flash and shear_damage_impulse>.02
    shear_halo.visible=not low_flash
    shear_impact.visible=hit
    shear_sparks.emitting=hit and not low_flash
    shear_light.light_energy=.45 if low_flash else 1.5+shear_live_heat*.65+shear_damage_impulse*.70
    if hit:
        shear_impact.global_position=finish+normal*.035
        if normal.length()>.5:shear_impact.look_at(shear_impact.global_position-normal,Vector3.UP if absf(normal.dot(Vector3.UP))<.96 else Vector3.RIGHT)
        shear_glare.visible=not low_flash
        if shear_glare.global_position.distance_to(origin)>.1:shear_glare.look_at(origin,Vector3.UP if absf((origin-finish).normalized().dot(Vector3.UP))<.96 else Vector3.RIGHT)

func hide_shear()->void:
    shear_damage_impulse=0.0
    if is_instance_valid(shear_root):shear_root.visible=false
    if is_instance_valid(shear_sparks):shear_sparks.emitting=false

# Original wrist-mounted silhouettes; every mode has a distinct physical device.
func _gadget_box(parent:Node3D,sz:Vector3,pos:Vector3,mat:Material,rot:Vector3=Vector3.ZERO)->void:
    var b:=MeshInstance3D.new();var m:=BoxMesh.new();m.size=sz;b.mesh=m;b.material_override=mat;b.position=pos;b.rotation=rot
    b.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;parent.add_child(b)

func _setup_gadgets(camera:Camera3D)->void:
    var dark:=StandardMaterial3D.new();dark.albedo_color=Color(.09,.13,.18);dark.metallic=.7;dark.roughness=.34
    var hues=[TEAL,GOLD,Color(.35,.78,1),PURPLE,RED,Color(.26,.60,1)]
    for i in range(6):
        var n:=Node3D.new();n.position=Vector3(.33,-.27,-.67);camera.add_child(n);mode_gadgets.append(n)
        var c:Color=hues[i];var glow=material(c)
        match i:
            0:
                for side in [-1,1]:
                    _gadget_box(n,Vector3(.038,.042,.20),Vector3(side*.09,.025,-.07),dark,Vector3(0,side*.30,0))
                    _gadget_box(n,Vector3(.017,.018,.15),Vector3(side*.09,.052,-.085),glow)
            1:
                # two golden ring capacitors framing the hand-held charge
                for j in range(2):
                    var a=ring(n,.075+j*.024,.012,glow);a.rotation.x=PI*.5;a.position.z=-.065
            2:
                for side in [-1,1]:
                    _gadget_box(n,Vector3(.031,.05,.26),Vector3(side*.075,.025,-.12),dark)
                    _gadget_box(n,Vector3(.012,.01,.22),Vector3(side*.075,.057,-.12),glow)
            3:
                var a=ring(n,.11,.024,dark);a.rotation.x=PI*.5;a.position.z=-.07
                for j in range(3):
                    var b=ring(n,.095,.011,glow);b.rotation=Vector3(PI*.5,j*.9,j*2.1);b.position.z=-.07
            4:
                # A blade-like emitter: three separate rails, a glowing slotted nozzle.
                _gadget_box(n,Vector3(.13,.055,.30),Vector3(0,.035,-.10),dark)
                for j in [-1,0,1]:
                    _gadget_box(n,Vector3(.018,.012,.24),Vector3(j*.043,.071,-.12),glow)
                _gadget_box(n,Vector3(.12,.018,.035),Vector3(0,.03,-.265),glow)
            5:
                for j in range(3):
                    var a=ring(n,.055,.013,glow);a.rotation.x=PI*.5;a.position.z=-.02-j*.085
                _gadget_box(n,Vector3(.085,.06,.27),Vector3(0,.015,-.095),dark)
        n.visible=i==0

func set_mode_visual(mode:int)->void:
    for i in range(mode_gadgets.size()):mode_gadgets[i].visible=i==mode


func _glare_quad(parent:Node3D,diameter:float,c:Color,strength:float)->MeshInstance3D:
    var q:=QuadMesh.new();q.size=Vector2(diameter,diameter)
    var m:=ShaderMaterial.new();m.shader=load("res://assets/shaders/spark_glare.gdshader");m.set_shader_parameter("tint",c);m.set_shader_parameter("strength",strength)
    var mi:=MeshInstance3D.new();mi.mesh=q;mi.material_override=m;mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;parent.add_child(mi);return mi

func _local_segment(mesh:MeshInstance3D,origin:Vector3,finish:Vector3)->void:
    var d=finish-origin
    if d.length()<.001:return
    var y=d.normalized()
    var x=y.cross(Vector3.UP if absf(y.dot(Vector3.UP))<.96 else Vector3.RIGHT).normalized()
    var z=x.cross(y).normalized()
    mesh.transform=Transform3D(Basis(x,y*d.length(),z),(origin+finish)*.5)


func nova_wave(at:Vector3,strength:float)->void:
    # One soft radial expanding shock front at the physical blast height, not
    # oversized vertical opaque rings crossing the player's camera.
    var group=Node3D.new();add_child(group);group.global_position=at-Vector3.UP*.95
    var mesh=QuadMesh.new();mesh.size=Vector2.ONE*(18.0+32.0*strength)
    var wave=MeshInstance3D.new();wave.mesh=mesh;wave.rotation.x=-PI*.5;wave.position.y=.08;wave.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var mat=ShaderMaterial.new();mat.shader=load("res://assets/shaders/nova_ground_wave.gdshader");mat.set_shader_parameter("power",strength);mat.set_shader_parameter("reduced",1.0 if low_flash else 0.0)
    wave.material_override=mat;group.add_child(wave)
    var tween=group.create_tween();tween.tween_method(func(v:float):mat.set_shader_parameter("progress",v),0.08,1.0,.72).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    if not low_flash:
        var particles=CPUParticles3D.new();particles.amount=24;particles.one_shot=true;particles.lifetime=.45;particles.explosiveness=1.;particles.direction=Vector3.RIGHT;particles.spread=180;particles.gravity=Vector3(0,-5,0)
        particles.initial_velocity_min=5.0;particles.initial_velocity_max=13.0;particles.scale_amount_min=.25;particles.scale_amount_max=.8
        var chip=BoxMesh.new();chip.size=Vector3(.035,.035,.13);chip.material=material(GOLD,.86);particles.mesh=chip;group.add_child(particles);particles.position.y=.28;particles.emitting=true
        var light=OmniLight3D.new();light.light_color=GOLD;light.light_energy=.6+strength*.55;light.omni_range=4.2;light.shadow_enabled=false;light.position.y=.4;group.add_child(light)
        var fade=group.create_tween();fade.tween_property(light,"light_energy",0.0,.4)
    var cleanup=group.create_tween();cleanup.tween_interval(.92);cleanup.tween_callback(group.queue_free)

func arc_impact(at:Vector3,direction:Vector3)->void:
    # Short, directional electric discharge branches distinct from the solar/nova pulse.
    var origin=at-direction.normalized()*.12
    var rng=RandomNumberGenerator.new();rng.seed=roundi(at.x*911.0+at.y*87.0+at.z*317.0)
    for branch in range(3 if low_flash else 7):
        var dest=origin+Vector3(rng.randf_range(-1,1),rng.randf_range(.1,1.0),rng.randf_range(-1,1)).normalized()*rng.randf_range(1.1,2.7)
        var mid=origin.lerp(dest,.48)+Vector3(rng.randf_range(-.32,.32),rng.randf_range(-.24,.24),rng.randf_range(-.32,.32))
        beam(origin,mid,Color(.45,.81,1),.018)
        beam(mid,dest,Color(.32,.65,1),.013)
