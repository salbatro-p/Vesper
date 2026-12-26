extends SceneTree
## P24 successor of preserved legacy menu contract. Real 90-second challenge through ordinary locomotion and power inputs. No player/cargo transform writes.
var game:Node
var p:Node
var w:Node
var n:=0
var passed:=0
func _initialize()->void:call_deferred("run")
func ck(label:String,ok:bool)->void:
    n+=1
    if ok:passed+=1
    print(("PASS " if ok else "FAIL ")+label)
func ticks(k:int)->void:
    for i in range(k):await physics_frame
func gaze(at:Vector3)->void:
    var d=(at-p.camera.global_position).normalized()
    p.turn(Vector2(-wrapf(atan2(-d.x,-d.z)-p.look_yaw,-PI,PI)/p.sensitivity,-(asin(d.y)-p.look_pitch)/p.sensitivity))
func walk(at:Vector3,tol:float=1.1)->bool:
    for i in range(150):
        if game.state!="play":break
        var off=Vector3(at.x-p.position.x,0,at.z-p.position.z)
        if off.length()<tol:
            p.move_touch=Vector2.ZERO;await ticks(5);return true
        gaze(Vector3(at.x,p.camera.global_position.y,at.z));p.move_touch=Vector2(0,.88);await ticks(8)
    p.move_touch=Vector2.ZERO;return false
func tap(pos:Vector2)->void:
    var e:=InputEventScreenTouch.new();e.index=7;e.position=pos;e.pressed=true;game.hud._input(e)
    e=InputEventScreenTouch.new();e.index=7;e.position=pos;e.pressed=false;game.hud._input(e)
func choose_native(label:String)->bool:
    for b in game.hud.menu_buttons:
        if b.text.begins_with(label) and not b.disabled:
            var pt=b.get_global_rect().get_center()
            for down in [true,false]:
                var e=InputEventScreenTouch.new();e.index=0;e.position=pt;e.pressed=down
                root.push_input(e,true);await process_frame;await process_frame
            return true
    return false
func find_body(label:String)->RigidBody3D:
    for b in w.props:
        if is_instance_valid(b) and b.get_meta("label","")==label:return b
    return null
func glass_front()->StaticBody3D:
    for b in w.district.pieces:
        if is_instance_valid(b) and b.get_meta("kind")=="GLASS" and absf(b.global_position.z-54)<.1:return b
    return null
func run()->void:
    game=load("res://scenes/Main.tscn").instantiate();root.add_child(game);await process_frame
    if not await choose_native("PLAY") or not await choose_native("SURGE"):
        print("FAIL native title to Surge menu");quit(2);return
    await ticks(45);p=game.player;w=game.world
    ck("real Surge entry at authored spawn",game.rush_mode and p.position.z>42)
    var van=find_body("Breakwater van")
    gaze(van.global_position);await ticks(2);tap(game.hud._chip_center(0));tap(game.hud._primary_center());await ticks(35)
    ck("heavy cargo picked up from real spawn",p.held==van and game.rush_marks[0])
    if p.held==van:
        var glass=glass_front()
        if is_instance_valid(glass):gaze(glass.global_position)
        tap(game.hud._primary_center());await ticks(30)
    ck("timer starts on actual cast",game.rush_started and game.rush_left<90)
    var good=await walk(Vector3(-5,0,47))
    good=good and await walk(Vector3(-12,0,49))
    ck("player approaches the first office using normal movement",good)
    var target=glass_front()
    if is_instance_valid(target):
        gaze(target.global_position);await ticks(2);tap(game.hud._chip_center(4));tap(game.hud._primary_center());await ticks(22)
    tap(game.hud._chip_center(1))
    var press:=InputEventScreenTouch.new();press.index=8;press.position=game.hud._primary_center();press.pressed=true;game.hud._input(press)
    await ticks(90)
    press=InputEventScreenTouch.new();press.index=8;press.position=game.hud._primary_center();press.pressed=false;game.hud._input(press)
    await ticks(110)
    ck("actual powers destroy glass and modular structures",w.district.destroyed_count>=3 and w.district.collapse_count>0)
    if game.state=="play":
        await walk(Vector3(-4,0,49));gaze(Vector3(3,1.5,65));tap(game.hud._chip_center(3));tap(game.hud._primary_center());await ticks(140)
        var prior:int=p.mode
        gaze(Vector3(31,9,80));tap(game.hud._hook_center());await ticks(50);tap(game.hud._hook_center())
        ck("independent Hook never changes current weapon slot",p.mode==prior)
        gaze(Vector3(4.6,1,72));tap(game.hud._chip_center(5));tap(game.hud._primary_center());await ticks(80)
    ck("Rush accumulated physical destruction score",game.rush_score>=2000)
    p.move_touch=Vector2.ZERO
    # Let the real clock expire at normal simulation rate; no direct timer assignments.
    for j in range(630):
        if game.state=="rush_end":break
        await ticks(10)
    ck("actual 90-second simulation expires into results",game.state=="rush_end" and game.rush_left==0)
    ck("earned currency produced by real completed trial",game.vault.credits>=10 and game.vault.runs==1)
    var result=game.rush_score
    if game.state=="rush_end":
        var before=game.vault.credits
        await choose_native("ECHO VAULT")
        ck("results Vault button opens real store",game.state=="vault")
        ck("first upgrade is affordable and actionable",not game.hud.menu_buttons[0].disabled)
        await choose_native("INSTALL")
        ck("purchase uses only earned shards and upgrades actual player",game.vault.credits==before-10 and game.vault.owned.get("lattice",false) and p.upgrades.get("lattice",false))
        var remaining=game.vault.credits
        game.purchase_vault("lattice")
        ck("already-owned artifact cannot charge twice",game.vault.credits==remaining)
        game.purchase_vault("cipher")
        ck("sealed artifact cannot bypass trial requirement",not game.vault.owned.get("cipher",false) and game.vault.credits==remaining)
        ck("owned purchase button disabled",game.hud.menu_buttons[0].disabled)
        await choose_native("BACK TO SIGNAL")
        ck("Back returns to actual run results",game.state=="rush_end")
        game.queue_free();await process_frame;await process_frame
        game=load("res://scenes/Main.tscn").instantiate();root.add_child(game);await process_frame
        ck("fresh session reloads earned Vault state",game.vault.owned.get("lattice",false) and game.vault.credits==remaining and game.vault.runs==1)
        game.start_rush();await ticks(35);p=game.player
        gaze(Vector3(0,1.0,55));p.cast_vortex()
        ck("purchased artifact changes actual Vortex duration",p.vortex_time>5.9)
    print("P24_SURGE_INPUT_ROUTE ",passed,"/",n," score=",result," no player/cargo transforms or clock skip")
    game.queue_free();await process_frame;await process_frame;quit(n-passed)
