extends SceneTree
## Known fracture-seam fixture; no target transform writes. Native ray, held-screen drag
## and actual structural detach. Separate from normal-input routes.
var g:Node
var p:Node
var passed:=0
var total:=0
func _initialize()->void:call_deferred("run")
func ticks(k:int)->void:
    for i in range(k):await physics_frame
func ck(s:String,v:bool)->void:
    total+=1
    if v:passed+=1
    print(("PASS " if v else "FAIL ")+s)
func aim_delta(at:Vector3)->Vector2:
    var d=(at-p.camera.global_position).normalized()
    return Vector2(-wrapf(atan2(-d.x,-d.z)-p.look_yaw,-PI,PI)/p.sensitivity,-(asin(d.y)-p.look_pitch)/p.sensitivity)
func run()->void:
    g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame
    g.start_rush();await ticks(35);p=g.player
    var d=g.world.district;var structure=d.structures[3]
    var a=structure.supports[0];var b=structure.supports[2];var roof=structure.roof
    var a_pos=a.position;var b_pos=b.position
    p.position=Vector3(0,0,94);p.velocity=Vector3.ZERO;await ticks(5)
    p.turn(aim_delta(a_pos));await ticks(2)
    var hit=p._ray(52.0)
    ck("first front seam acquired by native ray",not hit.is_empty() and hit.collider==a)
    p.mode=4
    var press:=InputEventScreenTouch.new();press.index=9;press.position=g.hud._primary_center();press.pressed=true;g.hud._input(press)
    await ticks(5)
    ck("first support is genuinely cut via held Shear",not is_instance_valid(a))
    var drag:=InputEventScreenDrag.new();drag.index=9;drag.position=g.hud._primary_center();drag.relative=aim_delta(b_pos);g.hud._input(drag)
    await ticks(2);hit=p._ray(52.0)
    ck("same hold sweeps ray onto second support",p.shearing and not hit.is_empty() and hit.collider==b)
    await ticks(40)
    ck("second support detaches under sustained ray without reclick",not is_instance_valid(b))
    press=InputEventScreenTouch.new();press.index=9;press.position=g.hud._primary_center();press.pressed=false;g.hud._input(press);await ticks(15)
    ck("beam ends on release",not p.shearing and not p.power_fx.shear_root.visible)
    await ticks(165)
    ck("spire upper section released after two seams",not is_instance_valid(roof) and d.collapse_count>0)
    print("SHEAR_SWEEP_GATE ",passed,"/",total," hits=",p.shear_hits," collapse=",d.collapse_count)
    g.queue_free();await process_frame;quit(total-passed)
