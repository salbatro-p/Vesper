extends SceneTree
## Native screenshot fixtures. Full normal-input victory/loss are separate recorded tests.
var g:Node
var p:Node
var r:Node
var out="res://qa/visual-0.4/"
func _initialize()->void:call_deferred("run")
func frames(n:int)->void:
    for i in range(n):await process_frame
func snap(name:String)->void:
    await RenderingServer.frame_post_draw
    var im=root.get_texture().get_image()
    print("CAPTURE ",name," ",im.get_size()," error=",im.save_png(out+name+".png"))
func aim(at:Vector3)->void:
    var d=(at-p.camera.global_position).normalized()
    p.turn(Vector2(-wrapf(atan2(-d.x,-d.z)-p.look_yaw,-PI,PI)/p.sensitivity,-(asin(d.y)-p.look_pitch)/p.sensitivity))
func look_fixture(pos:Vector3,point:Vector3)->void:
    p.release(false);p.grapple_on=false;p.position=pos;p.velocity=Vector3.ZERO
    await frames(2);aim(point);await frames(2)
func find_role(role:String)->CharacterBody3D:
    for a in r.actors:
        if is_instance_valid(a) and not a.dead and a.role==role:return a
    return null
func next_fixture_wave()->void:
    for a in r.actors.duplicate():
        if is_instance_valid(a) and a.faction=="hostile" and not a.dead:a.receive_hit(a.max_hp+a.guard+100,Vector3.ZERO,true)
    await frames(4);r.wave_wait=.02;await frames(12)
func run()->void:
    g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await frames(10)
    await snap("01-title-rift")
    g.start_rift();await frames(14);p=g.player;r=g.world.rift
    await snap("02-breach-entry")
    r.wave_wait=.02;await frames(10)
    var worker=find_role("civilian")
    await look_fixture(worker.global_position+Vector3(2,0,-3.7),worker.global_position+Vector3.UP*.95);await snap("03-human-survivor")
    var ally=find_role("elf")
    if is_instance_valid(ally):
        await look_fixture(ally.global_position+Vector3(1.6,0,-4.5),ally.global_position+Vector3.UP*.95);await snap("04-elf-warden")
    var dwarf=find_role("dwarf")
    if is_instance_valid(dwarf):
        await look_fixture(dwarf.global_position+Vector3(1.4,0,-3.9),dwarf.global_position+Vector3.UP*.7);await snap("05-dwarf-guard")
    var sentinel=find_role("sentinel")
    if is_instance_valid(sentinel):
        await look_fixture(sentinel.global_position+Vector3(0,0,-5.6),sentinel.global_position+Vector3.UP*1.2);await frames(6);await snap("06-null-sentinel")
        aim(sentinel.global_position+Vector3.UP*1.1);p.tether();await frames(9);await snap("07-tether-hostile")
        p.release(false)
    await next_fixture_wave()
    var beast=find_role("beast")
    if is_instance_valid(beast):
        await look_fixture(beast.global_position+Vector3(1.0,0,-6.3),beast.global_position+Vector3.UP*1.4);await frames(5);await snap("08-minotaur")
        p.cast_vortex();await frames(8);await snap("09-vortex-beast")
    await next_fixture_wave()
    var giant=find_role("giant")
    if is_instance_valid(giant):
        await look_fixture(giant.global_position+Vector3(0,0,-11.5),giant.global_position+Vector3.UP*2.3);await frames(5);await snap("10-titan")
        p.begin_pulse();await frames(25);await snap("11-nova-titan")
        p.end_pulse();await frames(4);await snap("12-nova-impact")
    print("RIFT_VISUAL_COMPLETE native renderer; documented fixtures for close-up and wave lineup")
    g.queue_free();await process_frame;quit()
