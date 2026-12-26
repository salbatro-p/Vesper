extends CharacterBody3D
## Native animated faction member. Damage is imaginary gameplay only.
signal defeated(actor:Node)
signal attacked(actor:Node)
var arena:Node
var faction:="hostile"
var role:="raider"
var display_name:="RIFT RAIDER"
var slug:="rift-Skeleton_Warrior"
var rendered_slug:=""
const UPGRADED_RIGS={
    "rift-detail-black-humanoid-robot":"frontier-detail-black-humanoid-robot",
    "rift-detail-minotaur-creature":"frontier-detail-minotaur-creature",
    "rift-detail-fantasy-giant-with-club":"frontier-detail-fantasy-giant-with-club"
}
var stature:=1.85
var width:=1.10
var max_hp:=100.0
var hp:=100.0
var guard:=0.0
var guard_max:=0.0
var speed:=3.8
var reach:=2.1
var attack_damage:=12.0
var windup_duration:=.68
var state:="idle"
var timer:=0.0
var attack_target:Node3D
var art:Node3D
var animation:AnimationPlayer
var current_clip:=""
var walk_clip:="Running_A"
var attack_clip:="1H_Melee_Attack_Chop"
var death_clip:="Death_A"
var hit_clip:="Hit_A"
var health_label:Label3D
var telegraph:MeshInstance3D
var telegraph_mat:StandardMaterial3D
var telegraph_beam:MeshInstance3D
var telegraph_beam_mat:StandardMaterial3D
var knock:=Vector3.ZERO
var grabbed:=false
var grab_point:=Vector3.ZERO
var dead:=false
var last_hit_velocity:=0.0
var attack_count:=0
var home:Vector3
var patrol_phase:=0.0
var blocked_time:=0.0
var avoidance_sign:=1.0
var hit_flash:=0.0
var charge_direction:=Vector3.ZERO
var charge_events:=0
var beast_cooldown:=0.0
# Frontier-only options; original Rift state machine uses defaults.
var expedition:=false
var patrol_radius:=0.0
var expedition_id:=""
var patrol_center:=Vector3.ZERO
var patrol_speed:=1.45
var return_radius:=24.0
var last_patrol_distance:=0.0
# Combat state is observable by the native QA harness. All attacks retain the
# encounter's authored damage, health and reach; tactics make them distinct.
var attack_attempts:=0
var attack_misses:=0
var interrupted_attacks:=0
var attack_aim:=Vector3.ZERO
var attack_direction:=Vector3.FORWARD
var charge_remaining:=0.0
var stagger_cooldown:=0.0
var retreat_cooldown:=0.0
var retreat_left:=0.0
var flank_sign:=1.0
var steering_time:=0.0
var steering_direction:=Vector3.ZERO
var steering_input:=Vector3.ZERO
var patrol_goal:=Vector3.ZERO
var patrol_refresh:=0.0
var patrol_wait:=0.0
var locomotion_rate:=1.0
var moving_speed:=0.0
var tactic:="WATCH"
var attack_phase:=0.0
var windup_total:=1.0
var damage_mark:=.52
var attack_extent:=0.0
var suppression:=false
var suppress_cooldown:=0.0
var suppression_shots:=0

func _ready()->void:
    home=position
    if expedition:patrol_center=position;set_meta("frontier_actor",true)
    hp=max_hp
    avoidance_sign=1.0 if abs(display_name.hash())%2==0 else -1.0
    flank_sign=avoidance_sign
    patrol_goal=home
    guard_max=65.0 if role=="sentinel" else 95.0 if role=="giant" else 0.0
    guard=guard_max
    collision_layer=1
    collision_mask=3
    floor_snap_length=.32
    floor_stop_on_slope=true
    floor_constant_speed=true
    set_meta("rift_actor",true)
    set_meta("label",display_name)
    set_meta("extent",Vector3(width*.52,stature*.5,width*.42))
    var col:=CollisionShape3D.new()
    var capsule:=CapsuleShape3D.new()
    capsule.height=stature
    capsule.radius=minf(stature*.43,width*.36)
    col.shape=capsule
    col.position.y=stature*.5
    add_child(col)
    # Normalize only at spawn using imported rest dimensions. Skeleton and clips remain original.
    # Existing higher-quality native rigs already contain distinct brace,
    # walk, ranged recoil and giant slam clips; reuse them in early Rift too.
    # Preserve the logical encounter slug/rewards. Never replace source art.
    rendered_slug=UPGRADED_RIGS.get(slug,slug)
    var packed:PackedScene=load("res://assets/models/"+rendered_slug+".glb")
    art=packed.instantiate()
    var bounds: AABB=arena.world._bounds(art,art.transform)
    var scale_factor:float=stature/maxf(bounds.size.y,.01)
    var pivot:=Node3D.new()
    pivot.scale=Vector3(scale_factor,scale_factor,scale_factor)
    if role=="dwarf":pivot.scale.x*=1.18
    pivot.position=Vector3(-bounds.get_center().x*pivot.scale.x,-bounds.position.y*scale_factor,-bounds.get_center().z*scale_factor)
    add_child(pivot);pivot.add_child(art)
    animation=_find_anim(art)
    if animation:
        for name in animation.get_animation_list():
            if "Idle" in name or "Running" in name or "Walking" in name:
                animation.get_animation(name).loop_mode=Animation.LOOP_LINEAR
        _anim("Idle")
    else:push_error("No AnimationPlayer for "+slug)
    if role=="sentinel":_tint_art(art,Color(.78,.86,1.0))
    if expedition and faction=="ally" and role=="beast":_tint_art(art,Color(.65,1.0,.82))
    health_label=Label3D.new();health_label.position.y=stature+.32;health_label.font_size=27;health_label.pixel_size=.006
    health_label.billboard=BaseMaterial3D.BILLBOARD_ENABLED;health_label.outline_size=5
    health_label.modulate=Color(.96,.45,.35) if faction=="hostile" else Color(.44,.92,.82)
    health_label.visibility_range_end=18.0;add_child(health_label);_label()
    telegraph=MeshInstance3D.new()
    telegraph.mesh=_sector_mesh()
    telegraph_mat=StandardMaterial3D.new()
    telegraph_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    telegraph_mat.albedo_color=Color(1,.33,.10,.65)
    telegraph_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    telegraph_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
    telegraph.material_override=telegraph_mat;telegraph.position.y=.065;telegraph.visible=false
    telegraph.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(telegraph)
    # One pool per actor, not transient allocations per physics tick.
    telegraph_beam=MeshInstance3D.new()
    var warning_mesh=CylinderMesh.new();warning_mesh.top_radius=.044;warning_mesh.bottom_radius=.044
    warning_mesh.height=1.0;warning_mesh.radial_segments=8
    telegraph_beam.mesh=warning_mesh;telegraph_beam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    telegraph_beam_mat=StandardMaterial3D.new();telegraph_beam_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    telegraph_beam_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    telegraph_beam_mat.albedo_color=Color(1,.48,.12,.65)
    telegraph_beam.material_override=telegraph_beam_mat;telegraph_beam.visible=false;add_child(telegraph_beam)

func _is_ranged()->bool:return role in ["sentinel","mage","elf"]

func _attack_half_angle()->float:
    if role=="giant":return deg_to_rad(65.0)
    if role=="beast":return deg_to_rad(42.0)
    if role=="dwarf":return deg_to_rad(55.0)
    return deg_to_rad(48.0)

func _sector_mesh()->ArrayMesh:
    # Narrow perimeter plus both radial edges; a clear silhouette rather than a
    # screen-sized solid ring. Geometry is in actor-forward +Z.
    var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var angle:=_attack_half_angle()
    var outer:=reach+.45
    var inner:=maxf(.1,outer-.16)
    for i in range(24):
        var a:float=lerpf(-angle,angle,float(i)/24.0)
        var b:float=lerpf(-angle,angle,float(i+1)/24.0)
        var u:=Vector3(sin(a),0,cos(a));var v:=Vector3(sin(b),0,cos(b))
        for pt in [u*inner,u*outer,v*outer,u*inner,v*outer,v*inner]:st.add_vertex(pt)
    for side in [-1.0,1.0]:
        var a:=angle*float(side)
        var v:=Vector3(sin(a),0,cos(a));var w:=Vector3(v.z,0,-v.x)*.055
        for pt in [-w,v*outer-w,v*outer+w,-w,v*outer+w,w]:st.add_vertex(pt)
    return st.commit()

func _role_tint()->Color:
    if faction=="ally":return Color(.32,.88,.73)
    match role:
        "sentinel":return Color(.25,.82,1)
        "mage":return Color(.84,.49,1)
        "beast":return Color(1,.67,.23)
        "giant":return Color(1,.31,.13)
        _:return Color(1,.48,.26)

func _find_anim(node:Node)->AnimationPlayer:
    if node is AnimationPlayer:return node
    for c in node.get_children():
        var found=_find_anim(c)
        if found:return found
    return null

func _tint_art(node:Node,tint:Color)->void:
    if node is MeshInstance3D and node.mesh:
        for i in range(node.mesh.get_surface_count()):
            var original=node.get_active_material(i)
            if original is StandardMaterial3D:
                var m=original.duplicate() as StandardMaterial3D
                m.albedo_color=m.albedo_color*tint
                m.roughness=.46
                if role=="sentinel":m.metallic=.55
                node.set_surface_override_material(i,m)
    for c in node.get_children():_tint_art(c,tint)

func _anim(clip:String)->void:
    if not is_instance_valid(animation):return
    if not animation.has_animation(clip):clip="Idle"
    if animation.has_animation(clip) and current_clip!=clip:
        animation.speed_scale=1.0
        animation.play(clip,.14)
        current_clip=clip

func _label()->void:
    if dead:health_label.text="";return
    if get_meta("pacified",false):health_label.text=display_name.split(" / ")[0]+"  /  RESTORED";return
    health_label.text=str(display_name).split(" / ")[0]+("  /  SPEAK" if expedition and faction=="civilian" else "  "+("SHIELD %d%%"%roundi(guard/maxf(guard_max,1)*100.0) if expedition and guard>0 else "◆" if guard>0 else "%d%%"%int(clampf(hp/max_hp,0,1)*100.0)))

func _flat_dir(d:Vector3)->Vector3:
    return Vector3(d.x,0,d.z).normalized()

func _face(where:Vector3,dt:float)->void:
    var d=where-global_position
    if Vector2(d.x,d.z).length()>.05:
        # Different weights have different angular acceleration. Rotate toward
        # locomotion first, then toward the committed aim when attacking.
        var turn_rate:=3.3 if role=="giant" else 7.8 if role=="raider" else 5.8
        var wanted:=atan2(d.x,d.z)
        rotation.y+=clampf(wrapf(wanted-rotation.y,-PI,PI),-turn_rate*dt,turn_rate*dt)

func _facing(dir:Vector3)->bool:
    return Vector3(sin(rotation.y),0,cos(rotation.y)).dot(dir)>.80

func _can_step(dir:Vector3,lookahead:float,target:Node3D)->bool:
    # Query both shoulders rather than just the centerline. At ground slopes,
    # a separate foot ray rejects a vertical lip or absent floor before stepping.
    var origin:=global_position+Vector3.UP*minf(.84,stature*.39)
    var side:=Vector3.UP.cross(dir)*minf(.68,width*.29)
    var space:=get_world_3d().direct_space_state
    for off in [Vector3.ZERO,side,-side]:
        var h:=space.intersect_ray(PhysicsRayQueryParameters3D.create(origin+off,origin+off+dir*lookahead,3,[get_rid()]))
        if not h.is_empty() and h.collider!=target:return false
    if is_on_floor():
        var foot:=global_position+dir*lookahead
        var h:=space.intersect_ray(PhysicsRayQueryParameters3D.create(foot+Vector3.UP*.82,foot-Vector3.UP*1.18,1,[get_rid()]))
        if h.is_empty() or h.normal.y<.62:return false
        if h.position.y>global_position.y+.70 or h.position.y<global_position.y-1.10:return false
    return true

func _steer(wish:Vector3,dt:float,target:Node3D=null)->Vector3:
    var desired:=_flat_dir(wish)
    if desired.length_squared()<.01:
        steering_time=0.;return Vector3.ZERO
    steering_time-=dt
    if steering_time<=0.0 or desired.dot(steering_input)<.62:
        steering_time=.13
        steering_input=desired
        var check_length:=clampf(wish.length()*.23+width*.50,1.0,2.0)
        if _can_step(desired,check_length,target):
            steering_direction=desired;blocked_time=maxf(0.,blocked_time-.26)
        else:
            blocked_time+=.13
            var best_score:float=-INF
            var best:=Vector3.ZERO
            for angle in [42.0,-42.0,78.0,-78.0,116.0,-116.0]:
                var side:float=float(angle)*avoidance_sign
                var cand:=desired.rotated(Vector3.UP,deg_to_rad(side))
                if not _can_step(cand,check_length,target):continue
                var score:=cand.dot(desired)*.72+cand.dot(steering_direction)*.24 + (.14 if side*avoidance_sign>0.0 else 0.0)
                if score>best_score:
                    best_score=score;best=cand
            steering_direction=best
            if blocked_time>1.3:
                avoidance_sign=-avoidance_sign;blocked_time=0.
    return steering_direction*wish.length()

func _recover_duration()->float:
    if role=="giant":return 1.35
    if role=="mage":return .93
    if role=="sentinel":return .67
    if role=="beast":return .94
    return .56

func _begin_windup(target:Node3D,long_range:bool=false)->void:
    attack_target=target
    damage_mark=.72 if role=="giant" and rendered_slug.begins_with("frontier-detail-") else .64 if _is_ranged() and rendered_slug.begins_with("frontier-detail-") else .52
    attack_aim=target.global_position
    attack_direction=_flat_dir(attack_aim-global_position)
    if attack_direction.length_squared()<.1:attack_direction=Vector3(sin(rotation.y),0,cos(rotation.y))
    suppression=long_range
    attack_extent=minf(17.0,reach*1.62) if long_range else reach
    state="windup";windup_total=maxf(.24,windup_duration+(.38 if long_range else 0.));timer=windup_total
    if long_range:suppress_cooldown=3.2
    attack_phase=0.;tactic="LONG AIM" if long_range else "AIM" if _is_ranged() else "WINDUP"
    # The native clip's midpoint corresponds to the authored striking pose.
    # Restart for every attack; previously the same animation had already ended
    # when the actual damage timer elapsed.
    var clip:=attack_clip
    if animation and role=="raider" and animation.has_animation("1H_Melee_Attack_Stab") and attack_attempts%2==1:
        clip="1H_Melee_Attack_Stab"
    if animation and animation.has_animation(clip):
        current_clip=clip
        animation.speed_scale=1.0
        animation.play(clip,.10,animation.get_animation(clip).length*damage_mark/windup_total)
    else:
        _anim(clip)
    telegraph.visible=true

func _committed_hit(target:Node3D)->bool:
    if not is_instance_valid(target) or target.get("dead")==true:return false
    # Retain established companion support targeting; the requested committed
    # dodge windows apply to hostile attacks, not a companion nerf.
    if faction=="ally":return target.global_position.distance_to(global_position)<=reach+.65 and _clear_line(target)
    var d:=target.global_position-global_position
    if absf(d.y)>(2.25 if role=="giant" else 1.75):return false
    var planar:=Vector3(d.x,0,d.z);var length:=planar.length()
    if length>attack_extent+.45:return false
    if _is_ranged():
        # The player can actually sidestep the telegraphed line. No tracking
        # through a dodge and no attack through a cover collider.
        var ahead:=planar.dot(attack_direction)
        var miss:float=(planar-attack_direction*ahead).length()
        var beam_radius:=1.0 if role=="mage" else .82
        if ahead<=0.0 or miss>beam_radius:return false
        if absf(target.global_position.y-attack_aim.y)>1.15:return false
    elif length>.15 and planar.normalized().dot(attack_direction)<cos(_attack_half_angle()):return false
    return _clear_line(target)

func _miss_fx()->void:
    if not is_instance_valid(arena.player) or not is_instance_valid(arena.player.get("power_fx")):return
    var fx:Node=arena.player.power_fx
    var tint:=_role_tint()
    if _is_ranged():
        var at:=global_position+Vector3.UP*stature*.65
        var goal:=attack_aim+Vector3.UP*.88
        if at.distance_to(goal)>attack_extent+.45:goal=at+(goal-at).normalized()*(attack_extent+.45)
        var h:=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at,goal,1,[get_rid()]))
        if not h.is_empty():goal=h.position
        fx.beam(at,goal,tint,.065)
    else:
        fx.burst(global_position+attack_direction*minf(2.0,reach*.48)+Vector3.UP*.32,tint,1.7 if role!="giant" else 3.1,8)

func _finish_attack()->void:
    attack_attempts+=1
    if suppression:suppression_shots+=1
    if _committed_hit(attack_target):
        arena.perform_attack(self,attack_target);attack_count+=1;attacked.emit(self)
    else:
        attack_misses+=1
        if faction=="hostile":_miss_fx()
    state="recover";timer=_recover_duration()+(.35 if suppression else 0.)
    tactic="RECOVER";telegraph.visible=false
    if animation and animation.has_animation(current_clip):
        var clip_length:float=animation.get_animation(current_clip).length
        # Continue through the strike's follow-through, not restart from frame 0.
        var start_scale:=maxf(.01,clip_length*damage_mark/windup_total)
        animation.speed_scale=clampf((clip_length*(1.0-damage_mark)/maxf(.12,timer))/start_scale,.20,3.0)

func _combat_wish(target:Node3D,dt:float)->Vector3:
    var delta:=target.global_position-global_position
    var distance:=Vector2(delta.x,delta.z).length()
    var dir:=_flat_dir(delta)
    var line:=_clear_line(target)
    var side:=Vector3.UP.cross(dir)*flank_sign
    if faction=="hostile" and role=="mage" and line and distance<reach*.43 and retreat_cooldown<=0:
        retreat_left=.63;retreat_cooldown=2.8
    if retreat_left>0:
        retreat_left=maxf(0.,retreat_left-dt)
        state="chase";tactic="REPOSITION"
        var evade:=_steer((-dir*.84+side*.54).normalized()*speed,dt,target)
        if evade.length_squared()<.05:retreat_left=0.
        else:return evade
    if role=="beast" and beast_cooldown<=0 and distance>4.0 and distance<10.0 and line:
        _face(target.global_position,dt)
        if _facing(dir) and is_on_floor():
            state="charge_prepare";timer=.59;attack_target=target;charge_direction=dir
            attack_direction=dir;attack_aim=target.global_position
            charge_remaining=minf(distance+.4,5.8)
            telegraph.visible=true;tactic="BRACE"
            _anim("Charge_Prepare" if animation and animation.has_animation("Charge_Prepare") else "Idle")
            if animation and current_clip=="Charge_Prepare":
                animation.speed_scale=animation.get_animation(current_clip).length/.59
            return Vector3.ZERO
        state="chase";tactic="TURN TO CHARGE"
        return Vector3.ZERO
    # Tactical ranged suppression closes the original long-range immunity
    # gap without inflating ordinary damage, HP or permanent reach. Slower,
    # rare committed shots are clearly readable and still dodgeable.
    if faction=="hostile" and _is_ranged() and line and suppress_cooldown<=0. and distance>reach+.3 and distance<=minf(17.0,reach*1.62):
        state="chase";tactic="ACQUIRE LONG LINE";_face(target.global_position,dt)
        if _facing(dir):_begin_windup(target,true)
        return Vector3.ZERO
    if distance<=reach and line:
        _face(target.global_position,dt)
        state="chase";tactic="FACE"
        if _facing(dir):_begin_windup(target)
        return Vector3.ZERO
    state="chase"
    var wish:=dir*speed
    if faction=="hostile":
        match role:
            "raider":
                # Converging curved approach, never an endless circle.
                var blend:=smoothstep(reach+0.8,reach+4.4,distance)*.58
                wish=(dir+side*blend).normalized()*speed
                tactic="FLANK"
            "mage":
                wish=(dir+side*.34).normalized()*speed if not line else dir*speed
                tactic="SEEK CASTING LINE"
            "sentinel":tactic="ACQUIRE"
            "beast":tactic="STALK"
            "giant":tactic="ADVANCE"
            _:tactic="PURSUE"
    else:tactic="SUPPORT"
    # Slow into contact and face actual motion to reduce skating.
    if distance<reach+1.3:wish*=clampf((distance-reach+.5)/1.8,.35,1.0)
    return _steer(wish,dt,target)

func _clear_line(target:Node3D)->bool:
    if not is_instance_valid(target):return false
    var a=global_position+Vector3.UP*stature*.63
    var b=target.global_position+Vector3.UP*(.9 if target==arena.player else float(target.get("stature"))*.58)
    var exclude:Array[RID]=[get_rid()]
    if target is CollisionObject3D:exclude.append(target.get_rid())
    var ray:=PhysicsRayQueryParameters3D.create(a,b,1,exclude)
    return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func receive_hit(amount:float,force:Vector3,from_player:bool=true)->bool:
    if dead or faction=="civilian" or (from_player and faction!="hostile"):return false
    if get_meta("realm_precinct",false) and arena.has_method("adjust_actor_hit"):amount=arena.adjust_actor_hit(self,amount)
    var guard_before:=guard
    var absorbed=minf(guard,amount)
    guard-=absorbed
    hp=maxf(0,hp-(amount-absorbed))
    knock=(knock+force.limit_length(13.0)*(0.40 if role=="giant" else 1.0)).limit_length(16.0)
    # Take EVERY valid damage event, but do not reset a stagger indefinitely.
    # Guard break and suspended release are meaningful interrupt windows.
    var break_guard:=guard_before>0.0 and guard<=0.0
    if stagger_cooldown<=0 or break_guard or state=="suspended":
        if state in ["windup","charge_prepare","charge_dash"]:interrupted_attacks+=1
        state="stagger";timer=.25 if role!="giant" else .16
        stagger_cooldown=.72 if role!="giant" else 1.15
        telegraph.visible=false;telegraph_beam.visible=false;_anim(hit_clip)
    hit_flash=.3;_label()
    if role=="giant" and hp<max_hp*.45:speed=2.75;windup_duration=.95
    if hp<=0:
        dead=true;grabbed=false;state="defeated";telegraph.visible=false;health_label.visible=false
        collision_layer=0;collision_mask=1
        _anim(death_clip);defeated.emit(self)
        var t=get_tree().create_timer(3.8,false)
        t.timeout.connect(queue_free)
    return true

func hold_at(p:Vector3)->void:
    if faction!="hostile" or dead:return
    if expedition and role=="giant":return
    grabbed=true;grab_point=p;state="suspended";telegraph.visible=false;telegraph_beam.visible=false
    _anim("Hit_A")

func toss(force:Vector3)->void:
    if not grabbed:return
    grabbed=false
    receive_hit(34*(1.1 if expedition and arena.frontier.profile.owned("crown_oracle") else 1.0),force,true)
    knock+=force.limit_length(23.0)*.60

func _warning_visual()->void:
    if not is_instance_valid(telegraph_beam):return
    var ranged:=_is_ranged()
    var charging:=state=="charge_prepare"
    var warning:bool=not dead and not grabbed and (state=="windup" or charging) and is_instance_valid(attack_target)
    telegraph_beam.visible=warning and (charging or ranged)
    telegraph.visible=warning and not telegraph_beam.visible
    var tint:=_role_tint()
    if has_meta("realm_tone"):tint=tint.lerp(get_meta("realm_tone"),.24)
    var phase:=clampf(1.0-timer/(.59 if charging else windup_total),0.0,1.0)
    # No rapid flashing; steady growth in contrast through the telegraph.
    telegraph_mat.albedo_color=Color(tint.r,tint.g,tint.b,.48+.37*phase)
    if telegraph.visible:
        telegraph.global_transform=Transform3D(Basis(Vector3.UP,atan2(attack_direction.x,attack_direction.z)),global_position+Vector3.UP*.075)
    if not telegraph_beam.visible:return
    var a:=global_position+Vector3.UP*(stature*.65 if ranged and not charging else .13)
    var b:=attack_aim+Vector3.UP*.90
    if charging:b=a+charge_direction*(charge_remaining+reach)
    var delta:=b-a
    if delta.length()<.02:telegraph_beam.visible=false;return
    var axis:=delta.normalized()
    var tangent:=axis.cross(Vector3.UP if absf(axis.y)<.95 else Vector3.RIGHT).normalized()
    var scale0:=1.0+phase*.65
    telegraph_beam.global_transform=Transform3D(Basis(tangent*scale0,axis*delta.length(),tangent.cross(axis).normalized()*scale0),(a+b)*.5)
    telegraph_beam_mat.albedo_color=Color(tint.r,tint.g,tint.b,.48+.37*phase)

func _locomotion(wish:Vector3,dt:float)->void:
    var speed0:=Vector2(wish.x,wish.z).length()
    if speed0<.12 and moving_speed<.18:
        _anim("Idle");return
    if wish.length_squared()>.05:_face(global_position+wish,dt)
    var walk:=speed0<2.1 and animation and animation.has_animation("Walking_A")
    _anim("Walking_A" if walk else walk_clip)
    if animation:
        # Match animation cadence to actual grounded velocity, not desired speed.
        # Asset strides are approximate; this is not authored root-motion/IK.
        var reference:=stature*(.88 if walk else 1.75)
        var rate:=clampf(moving_speed/maxf(.6,reference),.22,1.75)
        locomotion_rate=lerpf(locomotion_rate,rate,minf(1.0,dt*9.0))
        animation.speed_scale=locomotion_rate

func _patrol_wish(dt:float)->Vector3:
    if not expedition:return Vector3.ZERO
    if faction=="ally":
        var offset:Vector3=arena.patrol_target(self)-global_position;offset.y=0
        if offset.length()>.55:return _steer(offset.normalized()*(speed if offset.length()>4 else patrol_speed),dt)
        return Vector3.ZERO
    if patrol_radius<=0.0:return Vector3.ZERO
    if _flat_dir(patrol_center-global_position)!=Vector3.ZERO and Vector2(global_position.x-patrol_center.x,global_position.z-patrol_center.z).length()>return_radius:
        state="patrol";tactic="RETURN"
        return _steer(_flat_dir(patrol_center-global_position)*minf(speed,patrol_speed*1.45),dt)
    patrol_refresh-=dt
    var off:=patrol_goal-global_position;off.y=0
    if patrol_wait>0:
        patrol_wait-=dt
        tactic="WATCH";return Vector3.ZERO
    if patrol_refresh<=0.0 or off.length()<.55:
        patrol_goal=arena.patrol_target(self)
        patrol_refresh=1.25
        off=patrol_goal-global_position;off.y=0
        if off.length()<.7:
            patrol_wait=.75 if role=="sentinel" else .42
            return Vector3.ZERO
    if off.length()>.15:
        state="patrol";tactic="PATROL"
        return _steer(off.normalized()*minf(patrol_speed,maxf(.3,off.length()*1.7)),dt)
    return Vector3.ZERO

func _physics_process(dt:float)->void:
    if not is_instance_valid(arena) or not arena.active:return
    if dead:
        _warning_visual()
        velocity.y-=9.8*dt;velocity.x=move_toward(velocity.x,0,dt*9);velocity.z=move_toward(velocity.z,0,dt*9);move_and_slide();return
    if grabbed:
        _warning_visual()
        velocity=(grab_point-global_position).limit_length(12.0)*4.0-velocity*.45
        velocity=velocity.limit_length(19.0);move_and_slide();return
    patrol_phase+=dt
    beast_cooldown=maxf(0.0,beast_cooldown-dt)
    stagger_cooldown=maxf(0.0,stagger_cooldown-dt)
    retreat_cooldown=maxf(0.0,retreat_cooldown-dt)
    suppress_cooldown=maxf(0.0,suppress_cooldown-dt)
    var wish:=Vector3.ZERO
    if faction=="civilian":
        var threat=arena.nearest_hostile(global_position)
        if get_meta("market_resident",false) and arena.has_method("market_wish"):
            wish=_steer(arena.market_wish(self,dt),dt)
        elif get_meta("realm_resident",false):wish=Vector3.ZERO
        elif is_instance_valid(threat) and global_position.distance_to(threat.global_position)<8:
            wish=_steer(_flat_dir(global_position-threat.global_position)*speed,dt,threat)
        else:
            var dest=home+Vector3(sin(patrol_phase*.3)*1.3,0,cos(patrol_phase*.32)*1.2)
            wish=_steer(Vector3(dest.x-global_position.x,0,dest.z-global_position.z).limit_length(1.2),dt)
        _locomotion(wish,dt)
    else:
        var target:Node3D=arena.target_for(self)
        if state=="stagger":
            timer-=dt;tactic="STAGGER"
            if timer<=0:state="idle"
        elif state=="charge_prepare":
            timer-=dt
            _face(global_position+charge_direction,dt)
            if timer<=0:
                state="charge_dash";timer=.72;charge_events+=1;telegraph.visible=false
                tactic="CHARGE";_anim(walk_clip)
        elif state=="charge_dash":
            timer-=dt;tactic="CHARGE"
            var dash_speed:=8.6
            wish=charge_direction*dash_speed
            charge_remaining=maxf(0.,charge_remaining-dash_speed*dt)
            var contact:=false
            if is_instance_valid(attack_target):
                var d:=attack_target.global_position-global_position
                var horiz:=Vector3(d.x,0,d.z)
                var ahead:=horiz.dot(charge_direction)
                var miss:float=(horiz-charge_direction*ahead).length()
                contact=absf(d.y)<1.45 and ahead>=-.1 and ahead<reach and miss<maxf(1.05,width*.7) and _clear_line(attack_target)
            if contact:
                attack_attempts+=1
                arena.perform_attack(self,attack_target);attack_count+=1;attacked.emit(self)
                timer=0.
            else:
                # Do not sidestep around walls during a committed charge or
                # continue into an absent floor. A blocked lunge is a miss.
                if not _can_step(charge_direction,maxf(.7,dash_speed*dt+width*.42),attack_target) or charge_remaining<=0.:
                    timer=0.
            if timer<=0:
                if not contact:attack_attempts+=1;attack_misses+=1
                state="recover";timer=_recover_duration();beast_cooldown=2.0;wish=Vector3.ZERO
                tactic="RECOVER";_anim(attack_clip)
        elif state=="windup":
            timer-=dt
            if faction=="ally" and is_instance_valid(attack_target):
                attack_aim=attack_target.global_position;attack_direction=_flat_dir(attack_aim-global_position)
            _face(global_position+attack_direction,dt)
            attack_phase=clampf(1.0-timer/windup_total,0.,1.)
            if timer<=0:_finish_attack()
        elif state=="recover":
            timer-=dt
            if timer<=0:state="idle"
        elif is_instance_valid(target):
            wish=_combat_wish(target,dt)
            if state=="chase":
                if wish.length_squared()>.01:_locomotion(wish,dt)
                elif tactic not in ["FACE","TURN TO CHARGE"]:_anim("Idle")
                elif moving_speed<.3:_anim("Idle")
        else:
            state="idle";tactic="WATCH"
            wish=_patrol_wish(dt)
            _locomotion(wish,dt)
    if faction!="civilian" and state=="idle":_anim("Idle")
    knock=knock.move_toward(Vector3.ZERO,dt*7.0)
    if get_meta("realm_precinct",false) and arena.has_method("constrain_actor_wish"):wish=arena.constrain_actor_wish(self,wish,dt)
    var accel:=11.0 if role=="giant" else 18.0 if role=="raider" else 14.5
    if state in ["windup","charge_prepare","recover","stagger"]:accel=32.0
    if state=="charge_dash":accel=36.0
    # Horizontal acceleration applies to a vector, not independently to axes.
    var planar:=Vector3(velocity.x,0,velocity.z)
    planar=planar.move_toward(Vector3(wish.x+knock.x,0,wish.z+knock.z),dt*accel)
    velocity.x=planar.x;velocity.z=planar.z
    if not is_on_floor():velocity.y-=9.8*dt
    else:velocity.y=maxf(0,knock.y)
    move_and_slide()
    var measured:=get_real_velocity()
    moving_speed=Vector2(measured.x,measured.z).length()
    if state=="charge_dash" and animation:
        animation.speed_scale=clampf(moving_speed/maxf(1.0,stature*1.72),.45,2.25)
    _warning_visual()
    if global_position.y<(-4.0 if not expedition else arena.fall_height(self)):
        if expedition:arena.actor_fell(self);return
        if faction=="hostile":receive_hit(max_hp,Vector3.ZERO,true)
        else:position=home;velocity=Vector3.ZERO
