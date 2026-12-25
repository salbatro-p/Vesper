extends SceneTree
var game:Node
var p:Node
var w:Node
var n:=0
var pass_count:=0
func _initialize()->void:call_deferred("run")
func ck(s:String,ok:bool)->void:
    n+=1
    if ok:pass_count+=1
    print(("PASS " if ok else "FAIL ")+s)
func ticks(k:int)->void:
    for i in range(k):await physics_frame
func aim(at:Vector3)->void:
    var d=(at-p.camera.global_position).normalized()
    p.turn(Vector2(-wrapf(atan2(-d.x,-d.z)-p.look_yaw,-PI,PI)/p.sensitivity,-(asin(d.y)-p.look_pitch)/p.sensitivity))
func fixture(pos:Vector3,look:Vector3)->void:
    p.release(false);p.grapple_on=false;p.position=pos;p.velocity=Vector3.ZERO
    await ticks(5);aim(look);await ticks(2)
func touch(pos:Vector2)->void:
    var a:=InputEventScreenTouch.new();a.index=2;a.position=pos;a.pressed=true;game.hud._input(a)
    a=InputEventScreenTouch.new();a.index=2;a.position=pos;a.pressed=false;game.hud._input(a)
func find_prop(label:String)->RigidBody3D:
    for b in w.props:
        if is_instance_valid(b) and b.get_meta("label","")==label:return b
    return null
func run()->void:
    game=load("res://scenes/Main.tscn").instantiate();root.add_child(game);await process_frame
    var rush:Button
    for b in game.hud.menu_buttons:
        if b.text.begins_with("SURGE"):rush=b
    ck("Surge is a real separate menu entry",is_instance_valid(rush))
    if not is_instance_valid(rush):quit(1);return
    rush.pressed.emit();await ticks(45);p=game.player;w=game.world
    ck("normal Surge spawn inside expanded Breakwater",game.rush_mode and p.position.z>42 and w.district.structures.size()==4)
    ck("six touch-selectable power modes",p.ability_names.size()==6)
    ck("90s clock awaits first offensive cast",not game.rush_started and game.rush_left==90)
    var van=find_prop("Breakwater van")
    aim(van.global_position);await ticks(2);p.tether()
    await ticks(35)
    ck("heavy vehicle captured by true ray and force",p.held==van and van.position.y>1.2 and p.power_fx.hold_field.visible)
    game.pause_game();ck("pause preserves held vehicle",p.held==van);game.resume_game()
    ck("resume retains the native held body",p.held==van)
    p.release(false)
    var crate=find_prop("Breakwater cargo")
    var initial:Vector3=crate.global_position
    await fixture(Vector3(-4,0,49),crate.global_position)
    touch(game.hud._chip_center(3));touch(game.hud._primary_center())
    ck("Vortex is activated through the actual touch bar",p.vortex_time>0 and is_instance_valid(p.power_fx.vortex_node))
    await ticks(100)
    ck("Vortex applies physical pull to real cargo",crate.global_position.distance_to(initial)>.45)
    ck("first offensive cast starts native Rush timer",game.rush_started and game.rush_left<90)
    p.vortex_time=.02;await ticks(4)
    var glass:StaticBody3D
    for b in w.district.pieces:
        if is_instance_valid(b) and b.get_meta("kind")=="GLASS" and absf(b.global_position.z-54)<.05:glass=b;break
    var at:Vector3=glass.global_position
    await fixture(Vector3(at.x,0,at.z-4.2),at)
    var hit=p._ray(52)
    ck("actual ray targets breakable office glass",not hit.is_empty() and hit.collider==glass)
    p.power_cooldown=0;touch(game.hud._chip_center(4));touch(game.hud._primary_center());await ticks(12)
    ck("Shear breaks physical glass and awards rush score",not is_instance_valid(glass) and w.district.glass_count>0 and game.rush_score>0)
    # Actual modular supports via Nova from a close fixture; obstructions use native geometry.
    var supports=w.district.structures[0].supports
    var roof=w.district.structures[0].roof
    var roof_start:Vector3=roof.global_position
    await fixture(Vector3(-19,0,54.2),Vector3(-19,1.5,59))
    p.begin_pulse();await ticks(90)
    ck("charged Nova has two hands and a visible energy sphere",p.charge>.9 and p.left_hand.visible and p.power_fx.charge_parent.visible)
    p.end_pulse();await ticks(140)
    var dynamic_roof:RigidBody3D
    for b in w.district.get_children():
        if b is RigidBody3D and b.name.begins_with("Detached_ROOF"):dynamic_roof=b;break
    ck("Nova can detach supported modular roof",w.district.collapse_count>0 and not is_instance_valid(roof) and is_instance_valid(dynamic_roof))
    if is_instance_valid(dynamic_roof):ck("roof moves under physics after detachment",dynamic_roof.global_position.distance_to(roof_start)>.35 and dynamic_roof.global_position.distance_to(roof_start)<58.0 and dynamic_roof.linear_velocity.length()<35.0)
    var car=find_prop("Breakwater truck")
    await fixture(car.global_position+Vector3(0,-car.global_position.y,-7.0),car.global_position)
    p.power_cooldown=0;var old:Vector3=car.global_position
    touch(game.hud._chip_center(5));touch(game.hud._primary_center());await ticks(48)
    ck("Arc discharge pushes actual heavy rigid body",car.global_position.distance_to(old)>.4)
    await fixture(Vector3(21,0,77),Vector3(31,9,80));var y=p.position.y;p.anchor();await ticks(45)
    ck("Hook traversal applies native acceleration",p.position.y>y+.3 or p.grapple_on)
    ck("rush combo increases from multiple actual breaks",game.rush_score>1000)
    game.pause_game();var before=game.rush_left;await process_frame;await process_frame
    ck("pause freezes challenge time",game.rush_left==before);game.resume_game()
    game._rush_tick(game.rush_left+1.0)
    ck("clock expiry transitions to result screen",game.state=="rush_end" and game.rush_best==game.rush_score)
    print("SURGE_GATE ",pass_count,"/",n," score=",game.rush_score," glass=",w.district.glass_count," collapse=",w.district.collapse_count)
    game.queue_free();await process_frame;await process_frame;quit(n-pass_count)
