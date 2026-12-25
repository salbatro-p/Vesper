extends SceneTree
## Native game screenshots. Catalog credits and camera placement are isolated visual fixtures,
## not claims of organic progression; actual gameplay gates and earned route are independent.
var g:Node
var p:Node
var out="res://qa/visual-0.5/"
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
func fixture(pos:Vector3,look:Vector3)->void:
    p.end_shear();p.release(false);p.grapple_on=false;p.position=pos;p.velocity=Vector3.ZERO
    await frames(2);aim(look);await frames(2)
func run()->void:
    g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await frames(8)
    # Snapshot balance and locks, all previews generated from live 3D geometry.
    g.vault.credits=85;g.vault.runs=1;g.vault.owned={"coil":true};g.open_vault()
    for cat in range(6):
        g.hud.menu_buttons[3+cat].pressed.emit()
        await frames(5);await snap("vault-%02d"%cat)
    g.close_vault()
    g.start_rush();await frames(6);p=g.player
    var van:RigidBody3D
    for b in g.world.props:
        if is_instance_valid(b) and b.get_meta("label","")=="Breakwater van":van=b;break
    aim(van.global_position);p.tether();await frames(14);await snap("power-01-tether");p.release(false)
    await fixture(Vector3(-8,0,49),Vector3(-19,3,58))
    p.begin_pulse();await frames(38);await snap("power-02-nova-charge");p.end_pulse();await frames(3);await snap("power-03-nova-wave")
    await fixture(Vector3(0,0,75),Vector3(-28,10,81));p.anchor(true);await frames(7);await snap("power-04-hook");p.grapple_on=false
    await frames(60)
    await fixture(Vector3(-1,0,63),Vector3(3,1.2,72));p.power_cooldown=0;p.cast_vortex();await frames(20);await snap("power-05-vortex")
    p.vortex_time=0;p.power_fx.end_vortex()
    # Direct view of a real support seam, native ray and beam pool, sustained contact.
    var target=g.world.district.structures[3].supports[0]
    await fixture(Vector3(target.position.x+1.8,0,target.position.z-7.0),target.position)
    p.power_cooldown=0;p.begin_shear();await frames(9);await snap("power-06-shear-cut")
    aim(Vector3(0,14,106));await frames(4);await snap("power-07-shear-sweep");p.end_shear()
    await fixture(Vector3(-4,0,57),Vector3(3,1.2,72));p.power_cooldown=0;p.cast_arc();await frames(2);await snap("power-08-arc")
    g.return_menu();await frames(5);g.start_rift();await frames(15);p=g.player
    await snap("rift-01-entry")
    g.world.rift.wave_wait=.01;await frames(9)
    var sentinel:Node
    for a in g.world.rift.actors:
        if a.role=="sentinel":sentinel=a
    if is_instance_valid(sentinel):
        await fixture(sentinel.position+Vector3(0,0,-6),sentinel.position+Vector3.UP*1.05)
        p.begin_shear();await frames(6);await snap("rift-02-shear");p.end_shear()
    print("ECHO_FORGE_VISUAL_COMPLETE actual native renders, isolated positioning/shop fixtures")
    g.queue_free();await process_frame;quit()
