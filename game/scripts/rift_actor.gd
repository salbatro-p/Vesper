extends CharacterBody3D
## Native animated faction member. Damage is imaginary gameplay only.
signal defeated(actor:Node)
signal attacked(actor:Node)
var arena:Node
var faction:="hostile"
var role:="raider"
var display_name:="RIFT RAIDER"
var slug:="rift-Skeleton_Warrior"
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

func _ready()->void:
    home=position
    if expedition:patrol_center=position;set_meta("frontier_actor",true)
    hp=max_hp
    guard_max=65.0 if role=="sentinel" else 95.0 if role=="giant" else 0.0
    guard=guard_max
    collision_layer=1
    collision_mask=3
    floor_snap_length=.32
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
    var packed:PackedScene=load("res://assets/models/"+slug+".glb")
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
    telegraph=MeshInstance3D.new();var ring:=TorusMesh.new();ring.inner_radius=reach-maxf(.085,reach*.012) if expedition else reach*.84;ring.outer_radius=reach;ring.rings=40;ring.ring_segments=7;telegraph.mesh=ring
    telegraph_mat=StandardMaterial3D.new();telegraph_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;telegraph_mat.albedo_color=Color(1,.23,.10,.8)
    telegraph_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;telegraph.material_override=telegraph_mat;telegraph.position.y=.065;telegraph.visible=false
    telegraph.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(telegraph)
    if expedition:
        # Ranged and charge warnings communicate a direction instead of making
        # one giant opaque hazard band. The real attack distance is unchanged.
        telegraph_beam=MeshInstance3D.new()
        var warning_mesh=CylinderMesh.new();warning_mesh.top_radius=.028;warning_mesh.bottom_radius=.028;warning_mesh.height=1.0;warning_mesh.radial_segments=8
        telegraph_beam.mesh=warning_mesh;telegraph_beam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        telegraph_beam_mat=StandardMaterial3D.new();telegraph_beam_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;telegraph_beam_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;telegraph_beam_mat.albedo_color=Color(1,.48,.12,.55)
        telegraph_beam.material_override=telegraph_beam_mat;telegraph_beam.visible=false;add_child(telegraph_beam)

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

func _face(where:Vector3,dt:float)->void:
    var d=where-global_position
    if Vector2(d.x,d.z).length()>.05:
        # KayKit neutral model faces +Z (verified in native capture).
        rotation.y=lerp_angle(rotation.y,atan2(d.x,d.z),clampf(dt*8.0,0,1))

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
    var absorbed=minf(guard,amount)
    guard-=absorbed
    hp=maxf(0,hp-(amount-absorbed));knock+=force.limit_length(13.0)*(0.40 if role=="giant" else 1.0)
    state="stagger";timer=.28 if role!="giant" else .16;telegraph.visible=false
    hit_flash=.3;_anim(hit_clip);_label()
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
    grabbed=true;grab_point=p;state="suspended";telegraph.visible=false
    _anim("Hit_A")

func toss(force:Vector3)->void:
    if not grabbed:return
    grabbed=false
    receive_hit(34*(1.1 if expedition and arena.frontier.profile.owned("crown_oracle") else 1.0),force,true)
    knock+=force.limit_length(23.0)*.60

func _warning_visual()->void:
    if not expedition or not is_instance_valid(telegraph_beam):return
    var ranged=role in ["sentinel","mage","elf"]
    var charging=state=="charge_prepare"
    telegraph_beam.visible=not dead and not grabbed and (charging or (ranged and state=="windup")) and is_instance_valid(attack_target)
    if not telegraph_beam.visible:return
    telegraph.visible=false
    var a=global_position+Vector3.UP*(stature*.65 if ranged else .18)
    var b=attack_target.global_position+Vector3.UP*(.8 if ranged else .18)
    if charging:b=a+charge_direction*minf(10.0,a.distance_to(b))
    var delta=b-a
    if delta.length()<.02:telegraph_beam.visible=false;return
    var axis=delta.normalized()
    var tangent=axis.cross(Vector3.UP if absf(axis.y)<.95 else Vector3.RIGHT).normalized()
    telegraph_beam.global_transform=Transform3D(Basis(tangent,axis*delta.length(),tangent.cross(axis).normalized()),(a+b)*.5)
    var tint:Color=get_meta("realm_tone",Color(1,.50,.15))
    telegraph_beam_mat.albedo_color=Color(tint.r,tint.g,tint.b,.35+.32*sin(6*timer))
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
    var wish:=Vector3.ZERO
    if faction=="civilian":
        var threat=arena.nearest_hostile(global_position)
        if get_meta("realm_resident",false):
            wish=Vector3.ZERO
        elif is_instance_valid(threat) and global_position.distance_to(threat.global_position)<10:
            wish=(global_position-threat.global_position);wish.y=0;wish=wish.normalized()*speed
        else:
            var dest=home+Vector3(sin(patrol_phase*.3)*1.3,0,cos(patrol_phase*.32)*1.2)
            wish=(dest-global_position);wish.y=0;wish=wish.limit_length(1.2)
        _face(global_position+wish,dt);_anim(walk_clip if wish.length()>.30 else "Idle")
    else:
        var target:Node3D=arena.target_for(self)
        if state=="stagger":
            timer-=dt
            if timer<=0:state="idle"
        elif state=="charge_prepare":
            timer-=dt
            if is_instance_valid(attack_target):_face(attack_target.global_position,dt)
            if timer<=0:
                state="charge_dash";timer=.52;charge_events+=1;telegraph.visible=false
                _anim(walk_clip)
        elif state=="charge_dash":
            timer-=dt;wish=charge_direction*8.6
            if is_instance_valid(attack_target) and attack_target.global_position.distance_to(global_position)<reach+.35 and _clear_line(attack_target):
                arena.perform_attack(self,attack_target);attack_count+=1;timer=0
            if timer<=0:
                state="recover";timer=.85;beast_cooldown=2.0;_anim(attack_clip)
        elif state=="windup":
            timer-=dt
            if is_instance_valid(attack_target):_face(attack_target.global_position,dt)
            telegraph.visible=true
            var warning:Color=get_meta("realm_tone",Color(1,.23,.10))
            telegraph_mat.albedo_color=Color(warning.r,warning.g,warning.b,.50+.30*sin(timer*9.0))
            if timer<=0:
                telegraph.visible=false;state="recover";timer=1.15 if role=="giant" else .68
                _anim(attack_clip)
                if is_instance_valid(attack_target) and attack_target.global_position.distance_to(global_position)<=reach+.65 and _clear_line(attack_target):
                    arena.perform_attack(self,attack_target)
                    attack_count+=1;attacked.emit(self)
        elif state=="recover":
            timer-=dt
            if timer<=0:state="idle"
        elif is_instance_valid(target):
            var delta=target.global_position-global_position
            var distance=Vector2(delta.x,delta.z).length()
            _face(target.global_position,dt)
            if role=="beast" and beast_cooldown<=0 and distance>4.0 and distance<10.0 and _clear_line(target):
                state="charge_prepare";timer=.59;attack_target=target;charge_direction=Vector3(delta.x,0,delta.z).normalized();telegraph.visible=true;_anim("Charge_Prepare" if expedition else "Idle")
            elif distance<=reach and _clear_line(target):
                state="windup";timer=windup_duration;attack_target=target;telegraph.visible=true;_anim(attack_clip)
            else:
                state="chase"
                wish=Vector3(delta.x,0,delta.z).normalized()*speed
                # Local steering chooses an open side after a genuine collision or blocking ray.
                var q:=PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*.6,global_position+wish.normalized()*1.25+Vector3.UP*.6,1,[get_rid()])
                var hit=get_world_3d().direct_space_state.intersect_ray(q)
                if not hit.is_empty() and hit.collider!=target:
                    blocked_time+=dt
                    if blocked_time>1.0:avoidance_sign=-avoidance_sign;blocked_time=0
                    var side=Vector3.UP.cross(wish.normalized())*avoidance_sign
                    wish=(wish.normalized()*.45+side*.85).normalized()*speed
                else:blocked_time=0.0
                _anim(walk_clip)
        else:
            state="idle";_anim("Idle")
            if expedition:
                var dest=arena.patrol_target(self)
                var offset=dest-global_position;offset.y=0
                if offset.length()>.55:
                    wish=offset.normalized()*(speed if faction=="ally" and offset.length()>4 else patrol_speed)
                    var q:=PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*.55,global_position+wish.normalized()*1.5+Vector3.UP*.55,1,[get_rid()])
                    if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
                        blocked_time+=dt
                        if blocked_time>1.1:avoidance_sign=-avoidance_sign;blocked_time=0
                        wish=(wish.normalized()*.2+Vector3.UP.cross(wish.normalized())*avoidance_sign*.95)*wish.length()
                    else:blocked_time=0
                    _face(global_position+wish,dt);state="patrol";_anim("Walking_A" if animation and animation.has_animation("Walking_A") else walk_clip)
                    if animation:animation.speed_scale=1.0 if current_clip=="Walking_A" or faction=="ally" else .65
    if faction!="civilian" and state=="idle":_anim("Idle")
    knock=knock.move_toward(Vector3.ZERO,dt*7.0)
    if get_meta("realm_precinct",false) and arena.has_method("constrain_actor_wish"):wish=arena.constrain_actor_wish(self,wish,dt)
    velocity.x=move_toward(velocity.x,wish.x+knock.x,dt*18.0)
    velocity.z=move_toward(velocity.z,wish.z+knock.z,dt*18.0)
    if not is_on_floor():velocity.y-=9.8*dt
    else:velocity.y=maxf(0,knock.y)
    move_and_slide()
    _warning_visual()
    if global_position.y<(-4.0 if not expedition else arena.fall_height(self)):
        if expedition:arena.actor_fell(self);return
        if faction=="hostile":receive_hit(max_hp,Vector3.ZERO,true)
        else:position=home;velocity=Vector3.ZERO
