extends Node3D
## The southern cultures are persistent interactive locations, not decorative map pins.
## Three mechanisms deliberately have different player actions: timing, sequencing,
## and continuous stabilization. Rewards are only granted by successful interactions.
const Map=preload("res://scripts/frontier_map.gd")
const CultureArt=preload("res://scripts/southline_art.gd")
var culture_art=CultureArt.new()
const SYMBOLS=["RAIN","ROOT","SUN"]
var frontier:Node
var p:CharacterBody3D
var sites:Dictionary={}
var trials:Dictionary={}
var time:=0.0
var target_id:=""
var target_index:=-1
signal information(message:String)
signal transmission(title:String,line:String)
func setup(f:Node)->void:
    frontier=f;p=f.player;culture_art.setup(f)
func definition(id:String)->Dictionary:
    for d in Map.SOUTHLINE_POIS:
        if d.id==id:return d
    return {}
func _ready()->void:
    for d in Map.SOUTHLINE_POIS:trials[d.id]={"step":0,"last_cycle":-1,"hold":0.0,"started":false}
func _box(parent:Node3D,pos:Vector3,size0:Vector3,mat:Material,solid:bool=false)->Node3D:
    var n=StaticBody3D.new() if solid else Node3D.new()
    n.position=pos;parent.add_child(n)
    var mi=MeshInstance3D.new();var m=BoxMesh.new();m.size=size0;mi.mesh=m;mi.material_override=mat;n.add_child(mi)
    if solid:
        var shape=BoxShape3D.new();shape.size=size0;var cs=CollisionShape3D.new();cs.shape=shape;n.add_child(cs)
    return n
func _build(d:Dictionary)->void:
    var root=Node3D.new();root.name=d.id;root.position=Map.world_point(d.x,d.z);add_child(root)
    var metal=frontier.world._mat(Color(.21,.26,.28),.63,.52)
    var stone=frontier.world._mat(d.color.darkened(.68),.80,.08)
    var glow=frontier.world._mat(d.color,.22,.20,1.3)
    var green=frontier.world._mat(Color(.40,1,.64),.23,.25,1.45)
    var points=[]
    var count=3 if d.trial=="sequence" else 1
    # small physical pedestals aligned to the native surveyed terrain; no hidden collider or teleport.
    for i in range(count):
        var dx=(i-1)*3.4 if count==3 else 0.0
        var ground=Map.height(d.x+dx,d.z)-root.position.y
        var local=Vector3(dx,ground,0)
        var base=_box(root,local+Vector3.UP*.48,Vector3(.95,.96,.95),stone,true)
        var cap=_box(root,local+Vector3.UP*1.03,Vector3(1.04,.14,1.04),metal,false)
        var gem=MeshInstance3D.new()
        if d.trial=="sequence":
            var prism=PrismMesh.new();prism.size=Vector3(.38,.7,.38);gem.mesh=prism
        elif d.trial=="pulse":
            var ring=TorusMesh.new();ring.inner_radius=.36;ring.outer_radius=.52;ring.rings=24;ring.ring_segments=8;gem.mesh=ring;gem.rotation.x=PI*.5
        else:
            var cylinder=CylinderMesh.new();cylinder.top_radius=.22;cylinder.bottom_radius=.4;cylinder.height=.70;cylinder.radial_segments=8;gem.mesh=cylinder
        gem.position=local+Vector3.UP*1.52;gem.material_override=glow;root.add_child(gem)
        var label=Label3D.new();label.font_size=34;label.pixel_size=.009;label.outline_size=8;label.position=local+Vector3.UP*2.22;label.billboard=BaseMaterial3D.BILLBOARD_ENABLED;label.modulate=d.color;label.visibility_range_end=26;root.add_child(label)
        points.append({"base":base,"gem":gem,"point":local+Vector3.UP*1.53,"label":label})
    var title=Label3D.new();title.text=d.name+"\n"+d.reward;title.pixel_size=.013;title.font_size=36;title.outline_size=8;title.position=Vector3(0,3.7,0);title.billboard=BaseMaterial3D.BILLBOARD_ENABLED;title.modulate=d.color;title.visibility_range_end=36;root.add_child(title)
    culture_art.detail(root,d)
    sites[d.id]={"root":root,"points":points,"glow":glow,"green":green,"title":title}
func _ready_for(d:Dictionary)->bool:
    return d.requires=="" or frontier.profile.southline_rewards.has(d.requires)
func _green(d:Dictionary)->bool:return fposmod(time+float(d.region)*.3,3.8)<1.25
func _cycle(d:Dictionary)->int:return floori((time+float(d.region)*.3)/3.8)
func _physics_process(dt:float)->void:
    if not frontier.active or frontier.realms.active:return
    time+=dt
    for d in Map.SOUTHLINE_POIS:
        var dist=Vector2(p.position.x-d.x,p.position.z-d.z).length()
        if dist<38.0 and not sites.has(d.id) and frontier.chunk_roots.has(Map.tile_at(Map.world_point(d.x,d.z))):_build(d)
        if not sites.has(d.id):continue
        var site=sites[d.id];var trial=trials[d.id]
        if dist>48.0:
            site.root.queue_free();sites.erase(d.id);trial.started=false;trial.hold=0.0
            continue
        var done=frontier.profile.southline_rewards.has(d.id)
        if trial.started and not done:
            if dist>2.9:
                trial.started=false;trial.hold=0.0;information.emit("STABILIZATION LOST • RETURN TO THE CONSOLE")
            else:
                trial.hold+=dt
                if trial.hold>=(3.2 if d.requires=="" else 4.5):_complete(d)
        for i in range(site.points.size()):
            var n=site.points[i];n.gem.rotation.y+=dt*.55
            if done:n.label.text="RECOVERED";n.gem.material_override=site.green
            elif not _ready_for(d):n.label.text="NEEDS "+definition(d.requires).name;n.gem.material_override=site.glow
            elif d.trial=="sequence":n.label.text=SYMBOLS[i]+" / %d OF 3"%trial.step;n.gem.material_override=site.green if i in d.sequence.slice(0,trial.step) else site.glow
            elif d.trial=="pulse":n.label.text=("SYNC NOW" if _green(d) else "WAIT FOR CLEAR BEAT")+" / %d OF 2"%trial.step;n.gem.material_override=site.green if _green(d) else site.glow
            else:n.label.text="STABILIZING %.1fs"%trial.hold if trial.started else "HOLD POSITION";n.gem.material_override=site.green if trial.started else site.glow
func interaction()->String:
    target_id="";target_index=-1
    if not frontier.active or frontier.realms.active:return ""
    var cam=p.camera;var best=5.25 if p.upgrades.get("rite_link",false) else 4.2
    for id in sites:
        var s=sites[id]
        for i in range(s.points.size()):
            var n=s.points[i];var at=s.root.position+n.point
            var v=at-cam.global_position
            if v.length()>=best or v.length()<.01 or (-cam.global_basis.z).dot(v.normalized())<.55:continue
            var q=PhysicsRayQueryParameters3D.create(cam.global_position,at,1,[p.get_rid(),n.base.get_rid()])
            if not p.get_world_3d().direct_space_state.intersect_ray(q).is_empty():continue
            best=v.length();target_id=id;target_index=i
    if target_index<0:return ""
    var d=definition(target_id)
    if frontier.profile.southline_rewards.has(target_id):return "READ "+d.reward
    if not _ready_for(d):return "READ REQUIREMENT"
    if d.trial=="sequence":return "ALIGN "+SYMBOLS[target_index]
    if d.trial=="pulse":return "SYNC BEAT" if _green(d) else "READ TIMING"
    return "STABILIZE"
func interact()->bool:
    if interaction().is_empty():return false
    var d=definition(target_id);var t=trials[target_id]
    if frontier.profile.southline_rewards.has(d.id):
        transmission.emit(d.name,d.lore+"\nRecovered: "+d.reward);return true
    if not _ready_for(d):
        transmission.emit(d.name,"Recover "+definition(d.requires).name+" first. "+d.lore);return true
    if t.step==0 and not t.started:transmission.emit(d.name,d.lore)
    match d.trial:
        "sequence":
            if d.sequence[t.step]!=target_index:
                t.step=0;information.emit("SYMBOL ORDER RESET");return true
            t.step+=1
            if t.step>=3:_complete(d)
        "pulse":
            if not _green(d) or _cycle(d)==t.last_cycle:return true
            t.last_cycle=_cycle(d);t.step+=1
            if t.step>=2:_complete(d)
        "hold":
            if not t.started:t.started=true;t.hold=0.0
    return true
func _complete(d:Dictionary)->void:
    if not frontier.profile.complete_southline(d.id,frontier.persistent):
        var trial=trials[d.id];trial.step=0;trial.started=false;trial.hold=0.0
        information.emit("RECORD NOT SAVED");return
    trials[d.id].started=false
    var reward_count=frontier.profile.southline_rewards.size()
    information.emit("RECOVERED / "+d.reward+" • %d / 6"%reward_count)
    var extra="\nThe Southline Covenant is restored; every cultural record is present." if reward_count==6 else ""
    var effect={"salt_exchange":"Unlocks the Iron Cistern + 6 shards","iron_cistern":"+15% natural frontier recovery + 10 shards","iris_court":"Unlocks Rain Archive + 6 shards","rain_archive":"+15 frontier vitality + 10 shards","glass_furnace":"Unlocks Sun Vault + 6 shards","sun_vault":"15% elemental hazard protection + 10 shards"}
    transmission.emit(d.name,d.lore+"\n"+d.reward+" / "+effect[d.id]+extra)
    p.power_fx.burst(Map.world_point(d.x,d.z,1.75),d.color,2.8,18)
