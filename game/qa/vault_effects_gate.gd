extends SceneTree
## Explicit reach/energy fixtures in isolated QA world. Tests actual native gameplay systems.
var g:Node
var p:Node
var passed:=0
var n:=0
func _initialize()->void:call_deferred("run")
func ticks(k:int)->void:
    for i in range(k):await physics_frame
func ck(s:String,v:bool)->void:
    n+=1
    if v:passed+=1
    print(("PASS " if v else "FAIL ")+s)
func aim(at:Vector3)->void:
    var d=(at-p.camera.global_position).normalized()
    p.turn(Vector2(-wrapf(atan2(-d.x,-d.z)-p.look_yaw,-PI,PI)/p.sensitivity,-(asin(d.y)-p.look_pitch)/p.sensitivity))
func run()->void:
    g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame;g.start_rush();await ticks(40);p=g.player
    # Empty test lane on the existing deck; make a real static fixture at 60m.
    p.position=Vector3(25.5,0,45);p.velocity=Vector3.ZERO;await ticks(3)
    var w=g.world;var block=w.solid_box(Vector3(25.5,1.6,105),Vector3(.7,2,.7),w._mat(Color(.3,.3,.4)),"QA_LongHook")
    aim(block.position);await ticks(2)
    p.anchor();ck("vanilla Hook cannot latch fixture beyond 55m",not p.grapple_on)
    p.upgrades={"coil":true};p.anchor();ck("coil latches actual static body beyond 55m",p.grapple_on and p.grapple_point.distance_to(p.camera.global_position)>55.0)
    p.grapple_on=false;p.velocity=Vector3.ZERO
    p.position=Vector3(25.5,0,45);await ticks(3)
    block.queue_free();await ticks(3)
    var cargo=w.rigid_model("wooden-crate","QA reach",Vector3(25.5,0,90),Vector3(1.3,1.3,1.3),45)
    await ticks(8);aim(cargo.global_position);await ticks(2)
    p.upgrades={};p._update_target();ck("unupgraded Tether cannot resolve 45m cargo",p.target!=cargo)
    p.upgrades={"reach":true};p._update_target();ck("Longreach resolves actual distant rigid body",p.target==cargo)
    p.tether();ck("Longreach actually acquires cargo",p.held==cargo);p.release(false)
    cargo.queue_free();await ticks(3)
    # Arc projectile flight from an empty lane, compare native travel over 3 ticks.
    p.upgrades={};p.power_cooldown=0;aim(Vector3(25.5,4,95));p.cast_arc()
    var a:Node
    for c in w.get_children():
        if c.get_script()==load("res://scripts/arc_bolt.gd"):a=c
    var start:Vector3=a.global_position;await ticks(4)
    var normal=a.global_position.distance_to(start) if is_instance_valid(a) else 0.0
    if is_instance_valid(a):a.queue_free()
    p.upgrades={"arc":true};p.power_cooldown=0;p.cast_arc()
    var b:Node
    for c in w.get_children():
        if c.get_script()==load("res://scripts/arc_bolt.gd") and not c.is_queued_for_deletion():b=c
    start=b.global_position;await ticks(4)
    var upgraded=b.global_position.distance_to(start) if is_instance_valid(b) else 0.0
    ck("Azure Heart makes real Arc projectile faster",normal>0.1 and upgraded>normal*1.12)
    if is_instance_valid(b):b.queue_free()
    # Solar Prism: a real breakable support lies at 25m horizontal distance, outside normal max pulse.
    p.position=Vector3(25.5,0,48);p.velocity=Vector3.ZERO;await ticks(4)
    var part=w.district.segment(Vector3(25.5,1.1,73.6),Vector3(.5,2,.5),w._mat(Color(.4,.5,.6)),"SUPPORT",-1)
    p.upgrades={};p.begin_pulse();await ticks(75);p.end_pulse();await ticks(10)
    ck("normal full Nova cannot hit 25.6m support",is_instance_valid(part) and is_equal_approx(float(part.get_meta("health")),2.2))
    p.upgrades={"prism":true};p.begin_pulse();await ticks(75);p.end_pulse();await ticks(12)
    ck("Solar Prism reaches and damages actual distant support",not is_instance_valid(part) or float(part.get_meta("health"))<2.2)
    # Heat capacity actual runtime measurement, both use identical click/hold ticks.
    p.power_cooldown=0;p.shear_heat=0;p.shear_overheated=false;p.upgrades={}
    p.begin_shear();await ticks(60);var base_heat=p.shear_heat;p.end_shear()
    p.power_cooldown=0;p.shear_heat=0;p.shear_overheated=false;p.upgrades={"ember":true}
    p.begin_shear();await ticks(60);var improved_heat=p.shear_heat;p.end_shear()
    ck("Ember Key lowers real beam heat over same held interval",base_heat>.5 and improved_heat<base_heat*.86)
    print("VAULT_EFFECTS_GATE ",passed,"/",n," normal_arc_m=",normal," upgraded_arc_m=",upgraded," base_heat=",base_heat," ember_heat=",improved_heat)
    g.queue_free();await process_frame;await process_frame;quit(n-passed)
