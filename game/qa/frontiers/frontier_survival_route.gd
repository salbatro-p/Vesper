extends SceneTree
## Natural input route across 480m of contiguous frontier, no player transform writes.
## Separate tactical route under frontier combat; original P01 terrain route preserved unchanged.
const Map=preload("res://scripts/frontier_map.gd")
var g:Node
var p:Node
var f:Node
var n:=0
var passed:=0
var moved:=0.0
func _initialize()->void:call_deferred("run")
func ck(s:String,v:bool)->void:
    n+=1
    if v:passed+=1
    print(("PASS " if v else "FAIL ")+s)
func ticks(k:int)->void:
    for i in range(k):await physics_frame
func gaze(x:float,z:float)->void:
    var d=Vector3(x-p.position.x,0,z-p.position.z).normalized()
    p.turn(Vector2(-wrapf(atan2(-d.x,-d.z)-p.look_yaw,-PI,PI)/p.sensitivity,p.look_pitch/p.sensitivity))
func aim(at:Vector3)->void:
    var d=(at-p.camera.global_position).normalized()
    p.turn(Vector2(-wrapf(atan2(-d.x,-d.z)-p.look_yaw,-PI,PI)/p.sensitivity,-(asin(d.y)-p.look_pitch)/p.sensitivity))
func fight_near()->void:
    var c=f.combat
    var a=c.nearest_hostile(p.position)
    if not is_instance_valid(a) or p.position.distance_to(a.position)>20:return
    p.move_touch=Vector2.ZERO
    for k in range(12):
        if not is_instance_valid(a) or a.dead or a.position.distance_to(p.position)>28:break
        aim(a.position+Vector3.UP*a.stature*.6);await ticks(4)
        var hit=p._ray(45)
        if not hit.is_empty() and hit.collider==a and p.power_cooldown<=0:
            if k%2==0:p.cast_shear()
            else:p.cast_arc()
        await ticks(14)
func walk(x:float,z:float,tol:float=1.0)->bool:
    for i in range(230):
        var d=Vector2(x-p.position.x,z-p.position.z)
        if d.length()<tol:
            p.move_touch=Vector2.ZERO;await ticks(4);print("WALK REACHED ",Vector2(x,z)," actual=",p.position);return true
        var before:Vector3=p.position
        if i%8==0 and f.active:await fight_near()
        gaze(x,z);p.move_touch=Vector2(0,.96);await ticks(8)
        moved+=p.position.distance_to(before)
    p.move_touch=Vector2.ZERO;print("WALK BLOCKED ",Vector2(x,z)," actual=",p.position);return false
func walk_route(from_x:float,to_x:float)->bool:
    var x=from_x
    while x<to_x:
        x=minf(x+12.0,to_x)
        if not await walk(x,Map.route_z(x),1.15):return false
    return true
func hazard_at(x:float,z:float,name0:String)->bool:
    if not await walk(x-12,Map.route_z(x-12),1.2):return false
    if not await walk(x-8,z-4,1.2):return false
    if not await walk(x,z,1.5):return false
    var before=f.hazard_hits
    for j in range(5):
        await fight_near();await ticks(68)
        if f.hazard_hits>before:break
    print("HAZARD ",name0," hits=",f.hazard_hits-before," hp=",f.hp," region=",f.current_region)
    var ok=f.hazard_hits>before
    if not await walk(x-8,z-4,1.2):return false
    if not await walk(x,Map.route_z(x),1.3):return false
    return ok
func run()->void:
    g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame
    g.start_game(false);await ticks(30);p=g.player;f=g.world.frontiers
    ck("frontier gate activated only in old free roam",is_instance_valid(f) and f.gate_ready and not g.rush_mode and not g.rift_mode)
    if not is_instance_valid(f):quit(1);return
    var route_ok=true
    for q in [Vector2(3,35),Vector2(3,43),Vector2(11,43),Vector2(11,65),Vector2(33,65),Vector2(48,65),Vector2(50,80),Vector2(65,80),Vector2(87,Map.route_z(87))]:
        if not await walk(q.x,q.y,1.3):route_ok=false;break
    ck("continuous native path from Quay spawn over real bridge",route_ok and p.position.x>85 and f.active and f.current_region==0)
    if not route_ok:quit(1);return
    ck("Expanded-map horizon proxies, bounded loaded colliders",f.proxies.size()==Map.COLS*Map.ROWS and f.chunk_roots.size()>0 and f.chunk_roots.size()<=25)
    var a=await walk_route(87,129)
    ck("Ion traversal first route",a)
    if not a:quit(1);return
    ck("native Ion hazard damages player",await hazard_at(141,106,"ION"))
    a=await walk_route(141,255)
    ck("cross Ion-to-Veil seam without teleport",a and f.current_region==1)
    if not a:quit(1);return
    await ticks(15)
    var t=Map.tile_at(p.position)
    var ray=PhysicsRayQueryParameters3D.create(p.position+Vector3.UP*5,p.position-Vector3.UP*7,1,[p.get_rid()])
    var hit=p.get_world_3d().direct_space_state.intersect_ray(ray)
    ck("native terrain collider supports actual player",not hit.is_empty() and absf(hit.position.y-Map.height(p.position.x,p.position.z))<.25 and p.is_on_floor())
    ck("Veil hazard damages player",await hazard_at(285,111,"VEIL"))
    a=await walk_route(285,415)
    ck("cross Veil-to-Crown seam without teleport",a and f.current_region==2)
    if not a:quit(1);return
    ck("Cinder hazard damages player",await hazard_at(449,110,"CINDER"))
    a=await walk_route(449,537)
    ck("natural expedition reaches Crown relay",a and p.position.x>535 and f.visits.size()==3 and f.discovered.has("cinder_relay"))
    ck("streaming actually unloads sectors and remains bounded",f.stream_unloads>0 and f.peak_active<=25 and f.stream_total_builds>25)
    ck("all three regions discoverable plus ≥6 distinct POIs",f.visits.size()==3 and f.discovered.size()>=6)
    g.open_journal();ck("Atlas opened via existing journal action",g.state=="frontier_map" and paused)
    g.hud.menu_buttons[-1].pressed.emit();ck("Atlas returns to uninterrupted exploration",g.state=="play" and not paused)
    print("FRONTIER_SURVIVAL_ROUTE ",passed,"/",n," distance_m=",moved," discovered=",f.discovered.size()," builds=",f.stream_total_builds," unloads=",f.stream_unloads," peak=",f.peak_active," max_build_us=",f.stream_max_us," max_prop_us=",f.max_prop_us," max_proxy_us=",f.max_proxy_us," max_warm_us=",f.max_warm_us," max_frame_work_us=",f.max_frame_work_us," pending_props=",f.pending_prop_count," hazards=",f.hazard_hits)
    g.queue_free();await process_frame;await process_frame;quit(n-passed)
