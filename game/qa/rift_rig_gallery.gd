extends SceneTree
var stage:Node3D
var cam:Camera3D
var models:Array[Node3D]=[]
var anims:Array[AnimationPlayer]=[]
var out="res://qa/rig-gallery/"
func _initialize()->void:call_deferred("run")
func bounds(n:Node3D,xf:Transform3D)->AABB:
    var a:=AABB();var found=false
    if n is MeshInstance3D and n.mesh!=null:a=xf*n.get_aabb();found=true
    for c in n.get_children():
        if c is Node3D:
            var b=bounds(c,xf*c.transform)
            if b.size.length_squared()>.00001:
                if found:a=a.merge(b)
                else:a=b;found=true
    return a
func animation(n:Node)->AnimationPlayer:
    if n is AnimationPlayer:return n
    for c in n.get_children():
        var a=animation(c)
        if a:return a
    return null
func wait_frames(n:int)->void:
    for i in range(n):await process_frame
func snap(file:String)->void:
    await RenderingServer.frame_post_draw
    var im=root.get_texture().get_image()
    print("RIG_CAPTURE ",file," n=",im.get_size()," err=",im.save_png(out+file+".png"))
func setup(names:Array)->void:
    for m in models:m.queue_free()
    models.clear();anims.clear()
    await process_frame
    for j in range(names.size()):
        var name=names[j]
        var packed:PackedScene=load("res://assets/models/rift-detail-"+name+".glb");var m=packed.instantiate() as Node3D
        var holder:=Node3D.new();holder.position=Vector3((j-(names.size()-1)*.5)*2.8,0,0);stage.add_child(holder);holder.add_child(m)
        var b=bounds(m,m.transform);var s=2.15/maxf(b.size.y,.001)
        m.scale*=s;m.position=Vector3(-b.get_center().x*s,-b.position.y*s,-b.get_center().z*s)
        var l:=Label3D.new();l.text=str(name);l.font_size=30;l.pixel_size=.008;l.position.y=2.42;l.billboard=BaseMaterial3D.BILLBOARD_ENABLED;l.outline_size=5;holder.add_child(l)
        models.append(holder);anims.append(animation(m))
        print("RIG_NATIVE ",name," animation_count=",anims[-1].get_animation_list().size() if anims[-1] else 0)
func pose(clip:String,time:float)->void:
    for a in anims:
        if a and a.has_animation(clip):a.play(clip);a.seek(time,true);a.pause()
func run()->void:
    stage=Node3D.new();root.add_child(stage)
    var env:=WorldEnvironment.new();var e:=Environment.new();e.background_mode=Environment.BG_COLOR;e.background_color=Color(.045,.075,.12);e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color(.70,.75,.83);e.ambient_light_energy=.72;env.environment=e;stage.add_child(env)
    var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-40,-32,0);sun.light_energy=1.3;stage.add_child(sun)
    var fill:=DirectionalLight3D.new();fill.rotation_degrees=Vector3(-25,130,0);fill.light_color=Color(.68,.81,1);fill.light_energy=.45;stage.add_child(fill)
    cam=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=7.8;cam.position=Vector3(0,1.25,10);stage.add_child(cam);cam.look_at(Vector3(0,1.2,0));cam.current=true
    await setup(["black-humanoid-robot","factory-worker-character","female-elf-warrior","fantasy-dwarf-king"])
    pose("Idle",.65);await wait_frames(3);await snap("01-people-rest")
    pose("Running_A",.32);await wait_frames(3);await snap("02-people-run")
    pose("1H_Melee_Attack_Chop",.63);await wait_frames(3);await snap("03-people-attack")
    cam.position=Vector3(1.3,1.4,10);cam.look_at(Vector3(0,1.1,0));await wait_frames(3);await snap("04-people-angle")
    await setup(["minotaur-creature","fantasy-giant-with-club"])
    cam.position=Vector3(0,1.25,10);cam.look_at(Vector3(0,1.2,0));cam.size=6.2
    pose("Idle",.65);await wait_frames(3);await snap("05-beasts-rest")
    pose("Running_A",.32);await wait_frames(3);await snap("06-beasts-run")
    pose("2H_Melee_Attack_Chop",.65);await wait_frames(3);await snap("07-beasts-attack")
    print("RIG_GALLERY_COMPLETE actual imported skeleton animation pose fixtures")
    stage.queue_free();await process_frame;quit()
