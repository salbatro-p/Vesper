extends Node3D
## The Rift Incursion is a distinct optional encounter; it never mutates Chapter I saves.
const Actor=preload("res://scripts/rift_actor.gd")
signal changed
signal finished(success:bool)
var world:Node3D
var player:CharacterBody3D
var actors:Array[CharacterBody3D]=[]
var active:=false
var wave:=0
var total_waves:=3
var hp:=120.0
var max_hp:=120.0
var score:=0
var kills:=0
var reward:=0
var wave_wait:=0.0
var hit_cooldown:=0.0
var recovery:=0.0
var spawn_point:=Vector3(0,1,128)
var stage_pos:=Vector3(0,0,156)
var portal:Node3D
var portal_phase:=0.0
var last_message:="BREACH DETECTED"
var hero_target:CharacterBody3D
var ally_hits:=0
var player_hits:=0
var hostile_hits:=0
var civilian_saved:=0
var boss_hp:=0.0
var boss_max:=1.0
var boss_name:=""
var boss_guard:=0.0
var boss_guard_max:=1.0
var ally_status:Array=[]
func _ready()->void:
    world=get_parent()
    _build()
    world._batch_decor()
    _realm_lighting()
func _build()->void:
    var basalt=world._mat(Color(.15,.18,.25),.72,.17)
    if ResourceLoader.exists("res://assets/textures/quay_Diffuse.jpg"):
        basalt.albedo_texture=load("res://assets/textures/quay_Diffuse.jpg");basalt.normal_enabled=true;basalt.normal_texture=load("res://assets/textures/quay_nor_gl.jpg")
        basalt.uv1_triplanar=true;basalt.uv1_scale=Vector3(.45,.45,.45)
    var steel=world._mat(Color(.19,.25,.32),.40,.58)
    var runic=world._mat(Color(.40,.14,.73),.38,.12,1.35)
    var gold=world._mat(Color(.90,.57,.22),.40,.15,1.2)
    var slate:=ShaderMaterial.new();slate.shader=load("res://assets/shaders/rift_floor.gdshader")
    preload("res://scripts/surface_identity.gd").configure_rift(slate)
    world.solid_box(Vector3(0,-.7,156),Vector3(69,1.4,80),slate,"RiftCauseway")
    var lane=slate.duplicate() as ShaderMaterial;lane.set_shader_parameter("slate",Color(.19,.22,.26));lane.set_shader_parameter("tile_size",2.0)
    world.decor_box(Vector3(0,.035,156),Vector3(7.2,.02,74),lane)
    for side in [-1,1]:
        world.decor_box(Vector3(side*3.72,.045,156),Vector3(.12,.02,74),gold)
        world.decor_box(Vector3(side*4.04,.043,156),Vector3(.22,.018,74),steel)
    for i in range(13):
        world.decor_box(Vector3(0,.07,122+i*5.3),Vector3(.18,.02,1.7),runic)
    for x in [-34,34]:
        world.solid_box(Vector3(x,.75,156),Vector3(.45,1.5,79),steel,"RiftBoundary")
    for z in [116.2,195.6]:world.solid_box(Vector3(0,.75,z),Vector3(68,.1+1.4,.45),steel,"RiftBoundary")
    # Asymmetric fortified ruins and a traversable central arena. Physical collision on all obstacles.
    for p in [Vector3(-15,0,142),Vector3(16,0,149),Vector3(-18,0,173),Vector3(17,0,181)]:
        world.solid_box(p+Vector3(0,1.5,0),Vector3(5.0,3.0,4.5),basalt,"RiftCover")
        world.decor_box(p+Vector3(0,3.06,0),Vector3(4.5,.10,4),steel)
        # Existing colliders are retained. Added cladding is only on exposed faces.
        for side in [-1,1]:
            world.decor_box(p+Vector3(0,.30,side*2.255),Vector3(4.72,.46,.045),steel)
            world.decor_box(p+Vector3(0,2.68,side*2.255),Vector3(4.72,.25,.045),steel)
            for j in range(3):
                world.decor_box(p+Vector3(-1.55+j*1.55,1.5,side*2.258),Vector3(.18,2.2,.055),steel)
            world.decor_box(p+Vector3(0,1.97,side*2.29),Vector3(1.1,.038,.02),gold)
    for x in [-13.0,13.0]:
        world.solid_box(Vector3(x,4.6,185),Vector3(3.2,9.2,3.8),basalt,"BreachPillar")
        for j in range(5):
            world.decor_box(Vector3(x,1.4+j*1.5,183.05),Vector3(1.65,.10,.035),runic)
    world.solid_box(Vector3(0,9.05,185),Vector3(28.8,1.5,3.8),steel,"BreachLintel")
    world._label_3d(Vector3(0,8.7,182.95),"T H E   O T H E R   S I D E",world.GOLD,.014,180)
    # A native luminous dimensional gate; no imported protected imagery.
    portal=Node3D.new();portal.position=Vector3(0,4.8,184.0);add_child(portal)
    var core:=MeshInstance3D.new();var mesh:=SphereMesh.new();mesh.radius=2.8;mesh.height=5.6;mesh.radial_segments=32;mesh.rings=18
    var dark=world._mat(Color(.02,.012,.06),.25,0,.6);core.mesh=mesh;core.scale=Vector3(1,1.4,.14);core.material_override=dark;portal.add_child(core)
    for i in range(4):
        var torus:=TorusMesh.new();torus.inner_radius=3.0+i*.23;torus.outer_radius=3.13+i*.23;torus.rings=48;torus.ring_segments=8
        var r:=MeshInstance3D.new();r.mesh=torus;r.material_override=runic;r.rotation=Vector3(PI*.5,.25+i*.18,i*.47);portal.add_child(r)
    for p in [Vector3(-11,3,145),Vector3(11,3,145),Vector3(-10,3,177),Vector3(10,3,177)]:world._light(p,Color(.45,.23,1),2.5,14)
    world._light(Vector3(0,7,182),Color(.66,.26,1),5,19)
    # Refugee camp and technology relics, all existing licensed art.
    world.solid_model("sci-fi-computer-terminal",Vector3(8,0,127),Vector3(.95,1.9,.75))
    world.solid_model("sci-fi-power-generator",Vector3(12,0,128),Vector3(2.2,2.2,2.2))
    world._label_3d(Vector3(-8,3.2,130),"REFUGE  /  KEEP THE ALLIANCE ALIVE",Color(.45,.95,.85),.009,180)
    for i in range(6):
        world.rigid_model("wooden-crate","Rift salvage",Vector3(-9+i%3*3.0,0,152+i/3*15),Vector3(1.2,1.2,1.2),25)
    # Ancient masonry on one bank and an alien machine ring on the other. All accessible assets have colliders.
    world.precise_static_model("castle-ruins",Vector3(-27,0,169),Vector3(12.5,10.0,14.0),18)
    world.precise_static_model("ancient-ruins",Vector3(27,0,160),Vector3(12,8.5,15),-32)
    world.precise_static_model("stone-archway",Vector3(-23,0,136),Vector3(7.0,8.0,3.4),90)
    world.precise_static_model("sci-fi-portal-gate",Vector3(0,0,190.2),Vector3(13.0,11.3,3.7),180)
    for x in [-26,26]:
        world.solid_model("ancient-egyptian-obelisk",Vector3(x,0,183),Vector3(2.6,11.0,2.6))
        for z in [143,177]:
            world.solid_model("quartz-crystal-cluster",Vector3(x,0,z),Vector3(3.4,3.0,3.2),22 if x<0 else -26)
            world._light(Vector3(x,2.5,z),Color(.36,.74,1),2.2,9)
    # Floor runes are decorative flush geometry, never hidden gameplay collision.
    for rad in [8.0,15.5,23.0]:
        var t:=TorusMesh.new();t.inner_radius=rad-.045;t.outer_radius=rad;t.rings=64;t.ring_segments=6
        var ring:=MeshInstance3D.new();ring.mesh=t;ring.material_override=runic;ring.position=Vector3(0,.035,158);ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(ring)
    for i in range(12):
        var angle=i*TAU/12.0;var p=Vector3(cos(angle)*22.4,.065,158+sin(angle)*22.4)
        var line=world.decor_box(p,Vector3(1.25,.025,.14),gold);line.rotation.y=-angle
    # Layered scenic buttresses and tech towers beyond existing physically blocked boundary.
    # These are unreachable scenery, not claimed collision geometry.
    for side in [-1,1]:
        for i in range(3):
            var x=side*(38.5+i*1.8);var z=135.0+i*23.0
            world.solid_model("ancient-ruins",Vector3(x,-1.4,z),Vector3(10.0,9.5+i*2.2,11.0),side*22,false)
            world.solid_model("ancient-egyptian-obelisk",Vector3(side*(45.0+i*3.0),-1.5,z+6.5),Vector3(3.4,15.0+i*3.0,3.4),side*15,false)
    # Architectural side pilasters are on the existing outer rail, not central combat.
    for side in [-1,1]:
        for j in range(6):
            var z=122.0+j*12.0
            var x=side*34.3
            world.decor_box(Vector3(x,2.7,z),Vector3(.8,5.4,.85),basalt)
            world.decor_box(Vector3(x,5.5,z),Vector3(1.2,.24,1.2),steel)
            world.decor_box(Vector3(x-side*.42,3.8,z),Vector3(.045,1.1,.13),gold)
    # Gate mechanical framing and light strip lend a visible purpose to the monolith.
    for side in [-1,1]:
        for j in range(3):
            world.decor_box(Vector3(side*(10.3+j*.63),4.5,183.0),Vector3(.18,7.9,.20),steel)
        world.decor_box(Vector3(side*8.9,4.2,182.95),Vector3(.05,3.8,.08),runic)
    world.decor_box(Vector3(0,8.14,182.94),Vector3(17.4,.035,.10),gold)
    world.field_art.rift(world)

func _realm_lighting()->void:
    var env:Environment=world.world_environment.environment
    var sky:=Sky.new();var mat:=ShaderMaterial.new();mat.shader=load("res://assets/shaders/rift_sky.gdshader")
    sky.sky_material=mat;sky.process_mode=Sky.PROCESS_MODE_QUALITY;sky.radiance_size=Sky.RADIANCE_SIZE_64
    env.sky=sky;env.ambient_light_color=Color(.60,.63,.88);env.ambient_light_energy=.62
    env.fog_light_color=Color(.17,.09,.24);env.fog_density=.0045
    world.sun.rotation_degrees=Vector3(-27,-36,0);world.sun.light_color=Color(1,.67,.50);world.sun.light_energy=.90

func start(p:CharacterBody3D)->void:
    player=p;active=true;wave=0;max_hp=150.0 if p.upgrades.get("reserve",false) else 120.0;hp=max_hp;score=0;kills=0;reward=0;wave_wait=1.4
    _actor("civilian","civilian","rift-detail-factory-worker-character","IDRIS / QUAY SURVIVOR",Vector3(-8,0,130),1.75,1.0,60,3.8,1.0,0,.6)
    _actor("ally","elf","rift-detail-female-elf-warrior","LYRA / ELF WARDEN",Vector3(-5,0,134),1.95,.96,105,4.6,4.8,16,.65)
    _actor("ally","dwarf","rift-detail-fantasy-dwarf-king","BRANN / DWARF GUARD",Vector3(5,0,134),1.35,1.10,145,3.3,2.3,22,.64)
    last_message="THE ALLIANCE IS HOLDING THE BREACH"
    changed.emit()

func _actor(faction:String,role:String,slug:String,display_name:String,pos:Vector3,height:float,width:float,health:float,speed:float,reach:float,damage:float,windup:float)->CharacterBody3D:
    var a=Actor.new();a.arena=self;a.faction=faction;a.role=role;a.slug=slug;a.display_name=display_name;a.position=pos
    a.stature=height;a.width=width;a.max_hp=health*(1.35 if faction=="ally" and player.upgrades.get("guardian",false) else 1.0);a.speed=speed;a.reach=reach;a.attack_damage=damage;a.windup_duration=windup
    if role=="sentinel" or role=="elf" or role=="mage":a.attack_clip="1H_Ranged_Shoot"
    elif role=="giant":a.attack_clip="2H_Melee_Attack_Chop"
    add_child(a);actors.append(a)
    a.defeated.connect(_defeated)
    return a

func _spawn_wave()->void:
    wave+=1
    if wave==1:
        _actor("hostile","raider","rift-Skeleton_Rogue","SHADE STALKER",Vector3(-6,0,148),1.82,1.02,78,4.2,1.8,9,.50)
        _actor("hostile","sentinel","rift-detail-black-humanoid-robot","NULL SENTINEL",Vector3(6,0,152),2.14,1.2,115,3.0,10.2,15,.85)
    elif wave==2:
        _actor("hostile","beast","rift-detail-minotaur-creature","ASH MINOTAUR",Vector3(-8,0,165),2.55,1.65,145,4.3,2.8,18,.65)
        _actor("hostile","mage","rift-Skeleton_Mage","BONE ORACLE",Vector3(5,0,166),1.95,1.15,125,2.8,10.3,17,.9)
        _actor("hostile","sentinel","rift-detail-black-humanoid-robot","NULL SENTINEL II",Vector3(0,0,170),2.15,1.25,138,2.8,10.2,15,.85)
    elif wave==3:
        var boss=_actor("hostile","giant","rift-detail-fantasy-giant-with-club","KAR'VEL / RIFT TITAN",Vector3(0,0,181),4.25,2.25,360,2.1,5.2,28,1.25)
        boss_name=boss.display_name;boss_max=boss.max_hp;boss_hp=boss.hp;boss_guard=boss.guard;boss_guard_max=maxf(1,boss.guard_max)
        _actor("hostile","raider","rift-Skeleton_Rogue","TITAN'S SHADE",Vector3(-6,0,176),1.82,1.02,80,4.2,1.8,10,.5)
    last_message=["","WAVE 1 / NULL PATROL","WAVE 2 / THE ORACLE","WAVE 3 / THE RIFT TITAN"][wave]
    changed.emit()

func nearest_hostile(from:Vector3)->CharacterBody3D:
    var result:CharacterBody3D;var dist=INF
    for a in actors:
        if is_instance_valid(a) and a.faction=="hostile" and not a.dead:
            var d=a.global_position.distance_to(from)
            if d<dist:result=a;dist=d
    return result
func target_for(a:CharacterBody3D)->Node3D:
    if a.faction=="ally":return nearest_hostile(a.global_position)
    if a.faction=="hostile":
        var best:Node3D=player
        var d=a.global_position.distance_to(player.global_position)
        for ally in actors:
            if is_instance_valid(ally) and ally.faction=="ally" and not ally.dead:
                var dd=a.global_position.distance_to(ally.global_position)
                if dd<d*.78:best=ally;d=dd
        return best
    return null

func perform_attack(a:CharacterBody3D,target:Node3D)->void:
    if not active:return
    var direction=(target.global_position-a.global_position).normalized()
    if a.faction=="hostile":
        var c=Color(.82,.30,1) if a.role in ["sentinel","mage"] else Color(1,.35,.19)
        if a.role in ["sentinel","mage"]:
            player.power_fx.beam(a.global_position+Vector3.UP*a.stature*.70,target.global_position+Vector3.UP*.9,c,.06)
        else:player.power_fx.burst(a.global_position+Vector3.UP*.3,c,2.4 if a.role!="giant" else 6.7,12 if a.role!="giant" else 28)
        if target==player:
            if hit_cooldown<=0:
                hp=maxf(0.0,hp-a.attack_damage*(.80 if player.upgrades.get("aegis",false) else 1.0));hit_cooldown=.30;recovery=2.0 if player.upgrades.get("medic",false) else 3.0;hostile_hits+=1
                player.velocity+=direction*(1.35 if player.upgrades.get("anchorplate",false) else 3.0);last_message=a.display_name+"  /  IMPACT"
                changed.emit()
        elif is_instance_valid(target):target.receive_hit(a.attack_damage,direction*3,false)
    elif a.faction=="ally":
        if a.role=="elf":player.power_fx.beam(a.global_position+Vector3.UP*a.stature*.70,target.global_position+Vector3.UP*.8,Color(.35,.95,.80),.05)
        else:player.power_fx.burst(target.global_position+Vector3.UP*.7,Color(1,.73,.24),1.5,8)
        if target.receive_hit(a.attack_damage,direction*3,false):ally_hits+=1

func player_damage(actor:Node,amount:float,force:Vector3)->bool:
    if not active or not is_instance_valid(actor) or actor.faction!="hostile":return false
    var scaled=amount*34.0
    if actor.receive_hit(scaled,force,true):
        player_hits+=1;last_message="HIT  /  "+actor.display_name;changed.emit();return true
    return false

func wave_damage(center:Vector3,radius:float,amount:float)->int:
    var c=0
    for a in actors.duplicate():
        if not is_instance_valid(a) or a.dead or a.faction!="hostile":continue
        var off=a.global_position+Vector3.UP*a.stature*.45-center
        if off.length()<radius:
            if player_damage(a,amount*(1.0-off.length()/radius*.50),off.normalized()*9.0+Vector3.UP*2.0):c+=1
    return c
func vortex_pull(center:Vector3,radius:float,dt:float)->void:
    for a in actors:
        if not is_instance_valid(a) or a.dead or a.faction!="hostile" or a.grabbed:continue
        var off=center-a.global_position
        if off.length()<radius and off.length()>.4:
            a.knock+=(off.normalized()*25.0+Vector3.UP.cross(off.normalized())*6.0)*dt*(.4 if a.role=="giant" else 1.0)
            a.knock=a.knock.limit_length(12)

func _defeated(a:CharacterBody3D)->void:
    if a.faction=="hostile":
        kills+=1;score+=900 if a.role=="giant" else 160
        last_message=a.display_name+"  /  DISPERSED"
    changed.emit()
func remaining()->int:
    var n=0
    for a in actors:
        if is_instance_valid(a) and a.faction=="hostile" and not a.dead:n+=1
    return n
func _physics_process(dt:float)->void:
    if not active:return
    portal_phase+=dt
    var i=0
    for c in portal.get_children():
        if c is MeshInstance3D and i>0:c.rotate_y(dt*(.12+i*.08))
        i+=1
    hit_cooldown=maxf(0,hit_cooldown-dt);recovery=maxf(0,recovery-dt)
    if recovery<=0:hp=minf(max_hp,hp+dt*(7.0 if player.upgrades.get("medic",false) else 4.0))
    boss_hp=0
    ally_status.clear()
    for a in actors:
        if is_instance_valid(a) and a.role=="giant" and not a.dead:boss_hp=a.hp;boss_guard=a.guard
        if is_instance_valid(a) and a.faction!="hostile":ally_status.append({"name":a.display_name,"hp":a.hp,"max":a.max_hp,"role":a.role})
    if hp<=0:
        active=false;finished.emit(false);return
    if remaining()==0:
        wave_wait-=dt
        if wave_wait<=0:
            if wave>=total_waves:
                reward=mini(60,12+int(score/130));active=false;finished.emit(true);return
            _spawn_wave();wave_wait=2.3
    changed.emit()

func forecast()->String:
    if not is_instance_valid(player):return ""
    if remaining()>0:return "INCOMING: "+["NULL PATROL","THE ORACLE","RIFT TITAN","BREACH SEALED"][mini(wave,3)]
    if wave>=total_waves:return "SEALING BREACH  •  %ds"%ceili(wave_wait)
    var names=["NULL PATROL","THE ORACLE","RIFT TITAN"]
    var detail=["SHADE + SENTINEL","MINOTAUR + ORACLE + SENTINEL","TITAN + SHADE"]
    return ("NEXT: "+detail[wave] if player.upgrades.get("chronicle",false) else "NEXT: "+names[wave])+"  •  %ds"%ceili(wave_wait)
