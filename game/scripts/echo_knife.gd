extends Node3D
## Original fictional Echo Knife: a bounded game projectile, not a real-world design.
var world:Node3D
var owner_player:CharacterBody3D
var direction:=Vector3.FORWARD
var age:=0.0
var finished:=false
var model:Node3D

static func _material(c:Color,metal:float,rough:float)->StandardMaterial3D:
    var m:=StandardMaterial3D.new()
    m.albedo_color=c;m.metallic=metal;m.roughness=rough
    return m

static func _forge_material(c:Color,slug:String,rough:float)->StandardMaterial3D:
    var m=_material(c,.82,rough)
    var prefix="res://assets/textures/forge/"+slug+"_"
    m.albedo_texture=load(prefix+"albedo.png")
    m.normal_enabled=true;m.normal_texture=load(prefix+"normal.png");m.normal_scale=.30
    m.roughness_texture=load(prefix+"roughness.png")
    return m

static func _part(parent:Node3D,mesh:Mesh,p:Vector3,m:Material)->MeshInstance3D:
    var n:=MeshInstance3D.new()
    n.mesh=mesh;n.position=p;n.material_override=m
    parent.add_child(n)
    return n

static func make_visual()->Node3D:
    var n:=Node3D.new()
    var metal=_forge_material(Color(.82,.85,.88),"silver",.29)
    var bevel=_material(Color(.82,.87,.89),.90,.18)
    var bronze=_forge_material(Color(.70,.53,.32),"bronze",.38)
    var leather=_material(Color(.14,.075,.044),.05,.86)
    var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
    # Faceted fantasy blade silhouette, with a bright edge and darker center.
    var verts=[Vector3(-.06,.12,0),Vector3(.06,.12,0),Vector3(-.044,.53,0),Vector3(.035,.56,0),Vector3(.0,.63,0),Vector3(0,.12,.023),Vector3(0,.50,.017),Vector3(0,.12,-.023),Vector3(0,.50,-.017)]
    var triangles=[[0,5,6],[0,6,2],[5,1,3],[5,3,6],[2,6,4],[6,3,4],[0,2,8],[0,8,7],[7,8,3],[7,3,1],[2,4,8],[8,4,3],[0,7,5],[1,5,7]]
    for tri in triangles:
        for i in tri:
            var v:Vector3=verts[i]
            st.set_uv(Vector2(v.x*8+.5,v.y*1.5))
            st.add_vertex(v)
    st.generate_normals();st.generate_tangents()
    metal.cull_mode=BaseMaterial3D.CULL_DISABLED
    _part(n,st.commit(),Vector3.ZERO,metal)
    for side in [-1.,1.]:
        var inset:=BoxMesh.new();inset.size=Vector3(.013,.35,.009)
        _part(n,inset,Vector3(0,.32,side*.019),bevel)
    var guard:=BoxMesh.new();guard.size=Vector3(.20,.035,.055)
    _part(n,guard,Vector3(0,.10,0),bronze)
    # Triple-layer original crest and curved end motifs give the hilt a
    # recognizable Vesper silhouette rather than an unadorned crossbar.
    for side in [-1.,1.]:
        var end:=SphereMesh.new();end.radius=.029;end.height=.041;end.radial_segments=16;end.rings=8
        _part(n,end,Vector3(side*.105,.104,0),bronze)
        var crest:=BoxMesh.new();crest.size=Vector3(.055,.055,.065)
        var crest_node=_part(n,crest,Vector3(side*.052,.104,0),bevel)
        crest_node.rotation.z=side*PI*.25
    for side in [-1.,1.]:
        for i in range(5):
            var line:=BoxMesh.new();line.size=Vector3(.022,.009,.006)
            var mark=_part(n,line,Vector3(0,.17+i*.058,side*.025),bronze)
            mark.rotation.z=PI*.25 if i%2==0 else -PI*.25
    var grip:=CylinderMesh.new();grip.top_radius=.038;grip.bottom_radius=.037;grip.height=.19;grip.radial_segments=16
    _part(n,grip,Vector3(0,-.012,0),leather)
    for i in range(5):
        var band:=TorusMesh.new();band.inner_radius=.037;band.outer_radius=.043;band.rings=16;band.ring_segments=8
        _part(n,band,Vector3(0,-.090+i*.038,0),bronze)
    var pommel:=SphereMesh.new();pommel.radius=.046;pommel.height=.065
    _part(n,pommel,Vector3(0,-.127,0),bronze)
    return n

func _ready()->void:
    model=make_visual();add_child(model)
    model.basis=Basis(Quaternion(Vector3.UP,direction.normalized()))
func _exit_tree()->void:
    if is_instance_valid(owner_player):owner_player.knife_in_flight=false
func _physics_process(dt:float)->void:
    if finished:return
    if not is_instance_valid(owner_player) or not is_instance_valid(world):
        queue_free();return
    if not owner_player.input_enabled:return
    age+=dt
    if age>1.1:
        queue_free();return
    var end=global_position+direction*36.0*dt
    var q=PhysicsRayQueryParameters3D.create(global_position,end,1,[owner_player.get_rid()])
    var hit=get_world_3d().direct_space_state.intersect_ray(q)
    if not hit.is_empty():
        finished=true
        # Knife is single-target: it cannot activate debris blasts or harm
        # neutral residents. Solid geometry blocks the game projectile.
        var b:Node=hit.collider
        if b is CharacterBody3D and b.has_meta("rift_actor") and b.faction=="hostile" and not b.dead:
            if world.damage_at(b,1.9,direction*3.0):owner_player.ability_used.emit("KNIFE_HIT")
        if is_instance_valid(owner_player.power_fx):
            owner_player.power_fx.burst(hit.position,Color(.77,.81,.83),.44,7)
        queue_free();return
    global_position=end
