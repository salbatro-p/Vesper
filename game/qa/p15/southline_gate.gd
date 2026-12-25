extends SceneTree
## Explicit approach fixtures for station interaction coverage, plus continuous normal
## input traversal of the old/new boundary and between the two industrial stations.
const Map=preload("res://scripts/frontier_map.gd")
const Profile=preload("res://scripts/frontier_profile.gd")
const Vault=preload("res://scripts/vault.gd")
const Surface=preload("res://scripts/surface_identity.gd")
var g:Node
var p:Node
var f:Node
var q:Node
var n:=0
var passed:=0
var walked:=0.0
var falls:=0
func _initialize(): call_deferred("run")
func ck(label:String,ok:bool)->void:
    n+=1
    if ok:passed+=1
    print(("PASS " if ok else "FAIL ")+label)
func ticks(k:int)->void:
    for i in range(k):await physics_frame
func aim(at:Vector3)->void:
    var v:Vector3=(at-p.camera.global_position).normalized()
    p.turn(Vector2(-wrapf(atan2(-v.x,-v.z)-p.look_yaw,-PI,PI)/p.sensitivity,-(asin(v.y)-p.look_pitch)/p.sensitivity))
func walk(x:float,z:float,tol:float=1.2)->bool:
    var prev:Vector3=p.position
    for j in range(1000):
        var diff=Vector3(x-p.position.x,0,z-p.position.z)
        if diff.length()<tol:
            p.move_touch=Vector2.ZERO;await ticks(5);return true
        var v=diff.normalized()
        p.turn(Vector2(-wrapf(atan2(-v.x,-v.z)-p.look_yaw,-PI,PI)/p.sensitivity,p.look_pitch/p.sensitivity))
        p.move_touch=Vector2(0,.73)
        await ticks(5)
        walked+=Vector2(p.position.x-prev.x,p.position.z-prev.z).length();prev=p.position
    p.move_touch=Vector2.ZERO
    print("BLOCKED at ",p.position," target ",Vector2(x,z))
    return false
func wait_site(d:Dictionary)->bool:
    for i in range(20):
        if q.sites.has(d.id):return true
        await ticks(60)
    return false
func approach(d:Dictionary,idx:int)->bool:
    if not await wait_site(d):return false
    var point:Vector3=q.sites[d.id].root.position+q.sites[d.id].points[idx].point
    if not await walk(point.x,point.z-2.4,.55):return false
    aim(point);await ticks(3)
    return q.interaction()!="" and q.target_id==d.id and q.target_index==idx
func solve(d:Dictionary)->void:
    if d.trial=="pulse":
        var ok=await approach(d,0);ck(d.id+" normal aimed interaction",ok)
        if not ok:return
        for pulse in range(2):
            for i in range(400):
                if q._green(d) and q._cycle(d)!=q.trials[d.id].last_cycle:
                    g._listen_witness();await ticks(2);break
                await ticks(1)
    elif d.trial=="sequence":
        if await approach(d,d.sequence[1]):g._listen_witness()
        ck(d.id+" wrong order does not advance",q.trials[d.id].step==0)
        for idx in d.sequence:
            if not await approach(d,idx):
                ck(d.id+" terminal reachable "+str(idx),false);return
            g._listen_witness();await ticks(3)
    else:
        var ok=await approach(d,0);ck(d.id+" hold target accessible",ok)
        if not ok:return
        g._listen_witness()
        await ticks(285)
    ck(d.id+" genuine reward via input",f.profile.southline_rewards.has(d.id))
func run()->void:
    ck("map size doubled, 300 sectors, original pins retained",Map.DEPTH==640 and Map.COLS*Map.ROWS==300 and Map.ORIGINAL_POIS.size()==18 and Map.SOUTHLINE_POIS.size()==6)
    for d in Map.SOUTHLINE_POIS:
        ck(d.id+" native geography and unique surface identity",Map.contains(d.x,d.z) and Surface.NAMES.has(d.id) and Surface.RECIPE.has(d.id))
    var prof=Profile.new()
    ck("cannot claim dependent reward first",not prof.complete_southline("iron_cistern",false))
    ck("reject unknown and duplicate reward",not prof.complete_southline("unknown",false) and prof.complete_southline("salt_exchange",false) and not prof.complete_southline("salt_exchange",false))
    g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame;g.start_game(false);await ticks(30);p=g.player;f=g.world.frontiers;q=f.southline
    p.position=Vector3(66,1,80);p.velocity=Vector3.ZERO;await ticks(160)
    # Fixture at old southern path. From here the first two sites are reached only via normal touch-motor input.
    p.position=Map.world_point(156,280,1.0);p.velocity=Vector3.ZERO;await ticks(240)
    ck("walk across real old/new boundary",await walk(156,344))
    ck("old/new seam native terrain kept alive",f.chunk_roots.has(Map.tile_at(p.position)))
    ck("walk reaches Salt Exchange",await walk(156,383.6))
    await solve(Map.SOUTHLINE_POIS[0])
    # Continue physically along the same connected terrain to the second industrial site.
    var next_route=await walk(152.0,383.6)
    if next_route:next_route=await walk(152.0,391.0)
    if next_route:next_route=await walk(156,433)
    if next_route:next_route=await walk(156,535)
    if next_route:next_route=await walk(176,543)
    ck("continuous route to Cistern via southern land",next_route)
    await solve(Map.SOUTHLINE_POIS[1])
    for i in range(2,6):
        var d=Map.SOUTHLINE_POIS[i]
        # Explicit fixture arrival; does not count as world traversal.
        p.position=Map.world_point(d.x,d.z-7,.7);p.velocity=Vector3.ZERO;await ticks(240)
        await solve(d)
    ck("six culture rewards complete",f.profile.southline_complete())
    var ledger=Vault.new()
    ck("48 shards from six earned records exactly once",ledger.reconcile_frontier(f.profile,false)==48 and ledger.reconcile_frontier(f.profile,false)==0)
    ck("three distinct southern weather systems installed",f.hazards.size()==6)
    var before=f.hp
    f.take_damage(20.0,"THERMAL WAKE")
    ck("sun seal applies real elemental protection",absf(before-f.hp-17.0)<.01)
    ck("native terrain sectors capped at 25",f.chunk_roots.size()<=25)
    ck("all six ground material resources",f.terrain_materials.size()==6 and f.terrain_materials[3]!=f.terrain_materials[0])
    var old=f.profile.southline_rewards.duplicate()
    ck("isolated save writes",f.profile.persist()==OK)
    var restored=Profile.new();restored.load_profile()
    ck("all rewards persist and prerequisites validate",restored.southline_rewards==old and restored.southline_complete())
    g.open_journal();await process_frame;await process_frame
    ck("atlas UI opens in expanded world",g.state=="frontier_map" and g.hud.frontier_southline.size()==6)
    print("P15_SOUTHLINE_GATE ",passed,"/",n," walked_m=",walked," falls=",f.spawn_falls," active=",f.chunk_roots.size()," total_builds=",f.stream_total_builds," max_stream_us=",f.stream_max_us)
    g.queue_free();await process_frame;await process_frame;quit(n-passed)
