extends CharacterBody3D
## First-person controller built around native CharacterBody and RigidBody forces.
signal target_changed(label: String)
signal ability_used(ability: String)
signal fell
signal pulse_fired(count: int)
const PowerFx=preload("res://scripts/power_fx.gd")
const ArcBolt=preload("res://scripts/arc_bolt.gd")
const Knife=preload("res://scripts/echo_knife.gd")
var knife_view:Node3D
var knife_in_flight:=false
var sprint_touch:=false
var sprint_active:=false
var crouch_requested:=false
var crouched:=false
var sprint_exhausted:=false
var body_shape:CollisionShape3D
var standing_shape:CapsuleShape3D
var power_fx:Node3D
var left_hand:Node3D
var left_sleeve:Node3D
var right_sleeve:Node3D
var left_base:=Vector3(-.32,-.34,-.71)
var vortex_center:=Vector3.ZERO
var vortex_time:=0.0
var vortex_tick:=0.0
var hook_length:=0.0
var hook_reel:=true
var power_cooldown:=0.0
var realm_flow:=Vector2.ZERO
var upgrades:Dictionary={}
var shearing:=false
var shear_heat:=0.0
var shear_overheated:=false
var shear_tick:=0.0
var shear_hits:=0
var shear_end:=Vector3.ZERO
var low_flash:=false
var shear_hold_age:=0.0
var shear_contact_time:=0.0
var shear_hit_confirm:=0.0
var shear_contact_damage:=false


var camera: Camera3D
var head: Node3D
var hand: Node3D
var hand_base:=Vector3(.32,-.33,-.68)
var world:Node3D
var target:RigidBody3D
var held:RigidBody3D
var held_actor:CharacterBody3D
var actor_target:CharacterBody3D
var move_touch:=Vector2.ZERO
var look_yaw:float=0
var look_pitch:float=0
var input_enabled:=false
var pitch_offset:=0.0
var charge:=0.0
var mode:int=0
var ability_names:Array[String]=["TETHER","NOVA","KNIFE","VORTEX","SHEAR","ARC"]
var charging:=false
var grapple_on:=false
var grapple_point:=Vector3.ZERO
var aim_label:String=""
var bob_phase:float=0.0
var stamina:float=1.0
var sensitivity:float=.0032
var score:int=0
var fx:Node3D
var grab_line:MeshInstance3D
var fx_material:StandardMaterial3D
var hold_distance:=4.7
var hand_tween:Tween
var grapple_ready:=false
var jump_requested:=false

func _ready()->void:
    collision_layer=2
    collision_mask=1
    var col:=CollisionShape3D.new()
    var cap:=CapsuleShape3D.new()
    cap.radius=.37
    cap.height=1.75
    col.shape=cap
    body_shape=col
    standing_shape=cap.duplicate()
    col.position.y=.875
    add_child(col)
    floor_snap_length=.35
    floor_max_angle=deg_to_rad(48)
    head=Node3D.new()
    head.position.y=1.60
    add_child(head)
    camera=Camera3D.new()
    camera.fov=78
    camera.near=.07
    camera.far=260
    head.add_child(camera)
    camera.current=true
    hand=world.visual("armored-gauntlet",Vector3(.29,.40,.26))
    hand.position=hand_base
    hand.scale=Vector3.ONE*.90
    hand.rotation_degrees=Vector3(-68,-12,-16)
    camera.add_child(hand)
    knife_view=Knife.make_visual()
    knife_view.name="EchoKnifeView"
    camera.add_child(knife_view)
    knife_view.position=Vector3(.43,-.34,-.72)
    knife_view.rotation_degrees=Vector3(-9,9,-23)
    knife_view.scale=Vector3.ONE*1.30
    knife_view.visible=false
    left_hand=world.visual("armored-gauntlet",Vector3(.29,.40,.26));left_hand.position=left_base;left_hand.scale=Vector3(-.90,.90,.90);left_hand.rotation_degrees=Vector3(-68,12,16);camera.add_child(left_hand);left_hand.visible=false
    right_sleeve=_make_sleeve(1.0);left_sleeve=_make_sleeve(-1.0)
    left_sleeve.visible=false
    power_fx=PowerFx.new();add_child(power_fx);power_fx.setup_charge(camera)
    var energy:=OmniLight3D.new()
    energy.light_color=Color(.18,1,.85)
    energy.light_energy=.42
    energy.omni_range=2.2
    energy.position=Vector3(.31,-.15,-.48)
    camera.add_child(energy)
    fx_material=StandardMaterial3D.new()
    fx_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    fx_material.albedo_color=Color(.18,.92,.85,.82)
    fx_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    fx_material.emission_enabled=true
    fx_material.emission=Color(.18,.92,.85)
    fx_material.emission_energy_multiplier=2.0
    grab_line=MeshInstance3D.new()
    grab_line.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var cyl:=CylinderMesh.new()
    cyl.top_radius=.014
    cyl.bottom_radius=.014
    cyl.height=1
    grab_line.mesh=cyl
    grab_line.material_override=fx_material
    grab_line.visible=false
    add_child(grab_line)
    fx=Node3D.new()
    add_child(fx)

func set_active(enabled:bool,preserve_hold:bool=false)->void:
    input_enabled=enabled
    if not enabled:
        move_touch=Vector2.ZERO
        sprint_touch=false
        sprint_active=false
        crouch_requested=false
        charging=false
        charge=0
        end_shear()
        if is_instance_valid(power_fx):power_fx.hide_shear()
        if not preserve_hold:
            grapple_on=false
            release(false)
    camera.current=enabled

func turn(delta:Vector2)->void:
    if not input_enabled:return
    look_yaw-=delta.x*sensitivity
    look_pitch=clampf(look_pitch-delta.y*sensitivity,-1.42,1.42)
    rotation.y=look_yaw
    head.rotation.x=look_pitch

func _input(event:InputEvent)->void:
    if not input_enabled:return
    if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
        turn(event.relative)
    elif event.is_action_pressed("tether"):
        tether()
    elif event.is_action_pressed("pulse"):
        begin_pulse()
    elif event.is_action_released("pulse"):
        end_pulse()
    elif event.is_action_pressed("anchor"):
        anchor()
    elif event.is_action_pressed("crouch"):
        crouch_requested=not crouch_requested
    elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode>=KEY_1 and event.physical_keycode<=KEY_6:
        select_mode(int(event.physical_keycode-KEY_1))
    elif event is InputEventJoypadButton and event.pressed:
        if event.button_index==JOY_BUTTON_RIGHT_SHOULDER:select_mode((mode+1)%ability_names.size())

func cancel_primary()->void:
    charging=false;charge=0.
    end_shear()

func select_mode(value:int)->void:
    if value<0 or value>=ability_names.size() or value==mode:return
    cancel_primary()
    mode=value

func _ray(length:float=21.0)->Dictionary:
    var start=camera.global_position
    var end=start-camera.global_basis.z*length
    var query:=PhysicsRayQueryParameters3D.create(start,end,1,[get_rid()])
    query.collide_with_areas=false
    return get_world_3d().direct_space_state.intersect_ray(query)

func _update_target()->void:
    var hit=_ray(52.0 if upgrades.get("reach",false) else 38.0)
    target=null
    actor_target=null
    grapple_ready=false
    if not hit.is_empty():
        var c=hit.collider
        if c is RigidBody3D and c.is_in_group("manipulable") and c!=held:
            target=c
        elif c is CharacterBody3D and c.has_meta("rift_actor") and c.faction=="hostile" and not c.dead:
            actor_target=c
        elif c is StaticBody3D:
            grapple_ready=true
    var label=""
    if is_instance_valid(held_actor):label="CONTAINED  /  "+str(held_actor.get_meta("label","ENTITY"))
    elif is_instance_valid(actor_target):label=str(actor_target.get_meta("label","HOSTILE"))+"  /  TARGET"
    elif is_instance_valid(held):label="HOLDING  /  "+str(held.get_meta("label","OBJECT"))
    elif is_instance_valid(target):label=str(target.get_meta("label","OBJECT"))+"  ·  "+("TETHER" if mode==0 else "TARGET")
    elif grapple_ready and grapple_on:label="HOOK AVAILABLE"
    elif not hit.is_empty() and hit.collider.has_meta("district_piece"):label="BREAKABLE  /  "+str(hit.collider.get_meta("kind"))
    if upgrades.get("lens",false) and not hit.is_empty():
        if not label.is_empty():label+="  •  %dm"%roundi(camera.global_position.distance_to(hit.position))
        if is_instance_valid(actor_target):label+="  •  %d%%"%roundi(actor_target.hp/maxf(1,actor_target.max_hp)*100)
    if label!=aim_label:
        aim_label=label
        target_changed.emit(label)

func tether()->void:
    if not input_enabled:return
    select_mode(0)
    if is_instance_valid(held_actor):
        release(true);return
    if is_instance_valid(held):
        if world.can_dock(held):
            var item=held
            held=null
            grab_line.visible=false
            world.dock(item)
            ability_used.emit("DOCK")
            _hand_react(.06)
        elif world.dock_state(held)=="blocked":
            ability_used.emit("DOCK_BLOCKED")
        else:release(true)
        return
    # Read the current ray at the instant of the action, rather than stale reticle state.
    _update_target()
    if is_instance_valid(actor_target):
        if actor_target.has_meta("frontier_actor") and actor_target.role=="giant":
            world.damage_at(actor_target,.65,-camera.global_basis.z*3.0);ability_used.emit("TETHER_RESISTED");return
        held_actor=actor_target
        hold_distance=clampf(camera.global_position.distance_to(held_actor.global_position),3.3,10.0 if upgrades.get("reach",false) else 7.5)
        held_actor.hold_at(camera.global_position-camera.global_basis.z*hold_distance)
        ability_used.emit("TETHER");_hand_react(-.16);return
    if not is_instance_valid(target):return
    held=target
    held.set_meta("held",true)
    held.sleeping=false
    hold_distance=clampf(camera.global_position.distance_to(held.global_position),2.7,(12.5 if upgrades.get("reach",false) else 9.5)+(2.0 if upgrades.get("cargo_harness",false) else 0.0))
    var ext:Vector3=held.get_meta("extent",Vector3.ONE*.5)
    hold_distance=maxf(hold_distance,ext.length()+1.25)
    ability_used.emit("TETHER")
    _hand_react(-.16)

func release(throw_it:bool)->void:
    if is_instance_valid(held_actor):
        if throw_it:
            held_actor.toss(-camera.global_basis.z*22.0+Vector3.UP*2.5)
            power_fx.burst(held_actor.global_position+Vector3.UP,PowerFx.TEAL,2.4,18)
            ability_used.emit("THROW");_hand_react(.18)
        else:held_actor.grabbed=false;held_actor.state="idle"
        held_actor=null;grab_line.visible=false
    if not is_instance_valid(held):
        held=null
        return
    held.set_meta("held",false)
    if throw_it:
        var direction=-camera.global_basis.z
        held.apply_central_impulse((direction*(24.0 if not held.has_meta("cell_index") else 15.5)+Vector3.UP*2.0)*held.mass)
        power_fx.burst(held.global_position,PowerFx.TEAL,2.5,16)
        held.apply_torque_impulse(Vector3(.2,.7,-.25)*held.mass)
        ability_used.emit("THROW")
        _hand_react(.18)
    held=null
    grab_line.visible=false

func begin_pulse()->void:
    if not input_enabled:return
    select_mode(1)
    if charging:return
    charging=true
    charge=0.0
    left_hand.visible=true

func end_pulse()->void:
    if not charging:return
    charging=false
    if charge<.12:
        charge=0
        return
    var s=charge
    charge=0
    var count=0
    for b in world.props:
        if not is_instance_valid(b) or b.freeze:continue
        var off:Vector3=b.global_position-global_position
        var dist=off.length()
        if dist<6.0+10.0*s and dist>.3:
            var q:=PhysicsRayQueryParameters3D.create(camera.global_position,b.global_position,1,[get_rid(),b.get_rid()])
            var blocked=get_world_3d().direct_space_state.intersect_ray(q)
            if not blocked.is_empty():continue
            b.apply_central_impulse((off.normalized()*15.0+Vector3.UP*3.0)*b.mass*(1.0-dist/(17.0))*s)
            count+=1
    power_fx.nova_wave(global_position+Vector3.UP*1.1,s)
    var prism=bool(upgrades.get("prism",false))
    count+=world.damage_wave(global_position+Vector3.UP*1.1,8.0+(19.5 if prism else 16.0)*s,1.0+(3.2 if prism else 2.6)*s)
    ability_used.emit("PULSE")
    pulse_fired.emit(count)
    _hand_react(.25)

func anchor(swing:bool=false)->void:
    if not input_enabled:return
    # Traversal does not replace the selected weapon.
    if grapple_on:
        grapple_on=false
        return
    var hit=_ray(70.0 if upgrades.get("coil",false) else 55.0)
    if hit.is_empty() or not hit.collider is StaticBody3D:return
    if (hit.position-camera.global_position).length()<3:return
    grapple_point=hit.position
    grapple_on=true
    hook_reel=not swing
    hook_length=maxf(2.0,global_position.distance_to(grapple_point)*(1.0 if swing else .64))
    ability_used.emit("ANCHOR")
    power_fx.beam(camera.global_position-camera.global_basis.z*.4,grapple_point,PowerFx.TEAL,.055)
    _hand_react(-.2)

func _hand_react(v:float)->void:
    if hand_tween and hand_tween.is_running():hand_tween.kill()
    hand_tween=create_tween()
    hand_tween.tween_property(hand,"position:z",hand_base.z+v,.105).set_trans(Tween.TRANS_CUBIC)
    hand_tween.tween_property(hand,"position:z",hand_base.z,.30).set_trans(Tween.TRANS_SINE)

func _pulse_visual(strength:float)->void:
    var ring:=MeshInstance3D.new()
    var torus:=TorusMesh.new()
    torus.inner_radius=.88
    torus.outer_radius=.94
    torus.rings=64
    torus.ring_segments=9
    ring.mesh=torus
    var m:=fx_material.duplicate() as StandardMaterial3D
    m.albedo_color=Color(1,.70,.24,.79)
    m.emission=Color(1,.58,.15)
    ring.material_override=m
    fx.add_child(ring)
    ring.global_position=global_position+Vector3(0,.7,0)
    var t=create_tween()
    t.set_parallel(true)
    t.tween_property(ring,"scale",Vector3(17,2,17)*strength,.65)
    t.tween_property(m,"albedo_color:a",0.0,.65)
    t.chain().tween_callback(ring.queue_free)

func _draw_tether_line(end:Vector3)->void:
    var start=camera.global_position+camera.global_basis*Vector3(.32,-.20,-.48)
    var d=end-start
    if d.length()<.01:
        grab_line.visible=false
        return
    grab_line.visible=true
    fx_material.albedo_color=Color(.40,.75,1,.9) if grapple_on and not is_instance_valid(held) and not is_instance_valid(held_actor) else Color(.18,.92,.85,.82)
    fx_material.emission=fx_material.albedo_color
    var y_axis=d.normalized()
    var x_axis=y_axis.cross(Vector3.FORWARD if absf(y_axis.dot(Vector3.FORWARD))<.97 else Vector3.RIGHT).normalized()
    var z_axis=x_axis.cross(y_axis).normalized()
    grab_line.global_transform=Transform3D(Basis(x_axis,y_axis*d.length(),z_axis),(start+end)*.5)

func _chronology_heat_factor()->float:
    return .8 if is_instance_valid(world.frontiers) and world.frontiers.active and world.frontiers.profile.realm_rewards.has("mirage") else 1.0

func _physics_process(delta:float)->void:
    if not input_enabled:return
    power_cooldown=maxf(0.0,power_cooldown-delta*(1.15 if is_instance_valid(world.frontiers) and world.frontiers.active and world.frontiers.profile.realm_rewards.has("cairn") else 1.0)*(1.20 if upgrades.get("phase_battery",false) else 1.0))
    power_fx.low_flash=low_flash
    shear_contact_time=maxf(0.0,shear_contact_time-delta);shear_hit_confirm=maxf(0.0,shear_hit_confirm-delta)
    if shearing and mode!=4:end_shear()
    if mode!=4 and is_instance_valid(power_fx.shear_root) and power_fx.shear_root.visible:power_fx.hide_shear()
    if shearing:
        shear_hold_age+=delta
        shear_heat=minf(1.0,shear_heat+delta*(.36 if upgrades.get("ember",false) else .50)*_chronology_heat_factor())
        shear_tick-=delta
        var damage_tick=shear_tick<=0
        if damage_tick:shear_tick=.14
        _shear_ray(damage_tick,false)
        if shear_heat>=1.0:
            shear_overheated=true;end_shear();ability_used.emit("SHEAR_OVERHEAT")
    else:
        shear_heat=maxf(0,shear_heat-delta*(.54 if upgrades.get("heat_sink",false) else .40))
        if shear_heat<=.25:shear_overheated=false
    if vortex_time>0:
        vortex_time-=delta;vortex_tick-=delta
        if is_instance_valid(world.rift):world.rift.vortex_pull(vortex_center,21.0 if upgrades.get("lattice",false) else 17.0,delta)
        if is_instance_valid(world.frontiers):
            if world.frontiers.realms.active:world.frontiers.realms.vortex_pull(vortex_center,21.0 if upgrades.get("lattice",false) else 17.0,delta)
            else:world.frontiers.combat.vortex_pull(vortex_center,21.0 if upgrades.get("lattice",false) else 17.0,delta)
        for b in world.props:
            if not is_instance_valid(b) or b.freeze or b==held:continue
            var off:Vector3=vortex_center-b.global_position;var dist=off.length()
            if dist<(21.0 if upgrades.get("lattice",false) else 17.0) and dist>.3:
                var tangent=Vector3.UP.cross(off.normalized())
                b.apply_central_force((off.normalized()*minf(72.0,dist*9.0)+tangent*19.0+Vector3.UP*2.0-b.linear_velocity*2.0)*b.mass)
        if vortex_tick<=0:
            vortex_tick=.65;world.damage_wave(vortex_center,8.5,1.05)
        if vortex_time<=0:
            power_fx.burst(vortex_center,PowerFx.PURPLE,5.0,26);power_fx.end_vortex()
    var axis:=Input.get_vector("left","right","back","forward")+move_touch
    axis=axis.limit_length()
    var direction=(transform.basis*Vector3(axis.x,0,-axis.y)).normalized()
    # Preserve analog magnitude, smooth acceleration, no unnecessary forced mission route.
    _update_crouch()
    var wants_sprint=(sprint_touch or Input.is_action_pressed("sprint")) and not crouched and axis.length()>.1
    if stamina<=.001:sprint_exhausted=true
    if stamina>=.20:sprint_exhausted=false
    var sprinting=wants_sprint and not sprint_exhausted
    sprint_active=sprinting
    stamina=clampf(stamina+delta*(-.14 if sprinting else .22),0.,1.)
    var speed=(2.8 if crouched else 8.1 if sprinting else 5.4)*(1.16 if upgrades.get("stride",false) else 1.0)
    var accel=3.8 if grapple_on else 29.0 if upgrades.get("anchor_sole",false) else 23.0
    var environmental_flow=realm_flow*(.65 if upgrades.get("storm_boots",false) else 1.0)
    velocity.x=move_toward(velocity.x,direction.x*axis.length()*speed+environmental_flow.x,delta*accel)
    velocity.z=move_toward(velocity.z,direction.z*axis.length()*speed+environmental_flow.y,delta*accel)
    if not is_on_floor():
        velocity.y-=9.8*delta
        if upgrades.get("airbrake",false) and not grapple_on:velocity.y=maxf(velocity.y,-5.0)
    elif not crouched and (Input.is_action_just_pressed("jump") or jump_requested):velocity.y=6.885 if upgrades.get("spring",false) else 5.1
    jump_requested=false
    if grapple_on:
        var d=grapple_point-global_position
        if d.length()<2.2:grapple_on=false
        else:
            var tension=maxf(0.0,d.length()-hook_length)
            velocity+=d.normalized()*delta*((26.0 if hook_reel else 0.0)+minf(52.0,tension*15.0))*(1.15 if upgrades.get("hook_governor",false) else 1.0)
            var radial=velocity.dot(d.normalized())
            if radial<0 and tension>1.0:velocity-=d.normalized()*radial*.65
            velocity=velocity.limit_length(29.0 if upgrades.get("coil",false) else 24.0)
    move_and_slide()
    var fall_limit=-3.5
    if is_instance_valid(world.frontiers) and world.frontiers.active:fall_limit=-1000.0 if world.frontiers.realms.active else world.frontiers.combat.fall_height(self)
    if global_position.y<fall_limit:
        release(false)
        if is_instance_valid(world.frontiers) and world.frontiers.active:
            global_position=world.frontiers.recovery_point()
        else:global_position=world.rift.spawn_point if is_instance_valid(world.rift) and world.rift.active else world.spawn
        if is_instance_valid(world.rift) and world.rift.active:world.rift.hp=maxf(0,world.rift.hp-18)
        velocity=Vector3.ZERO
        fell.emit()
    if is_on_floor() and axis.length()>.1:
        bob_phase+=delta*(10.0 if speed>6 else 7.0)
    head.position.y=lerpf(head.position.y,(1.02 if crouched else 1.60)+(sin(bob_phase)*.035*axis.length() if is_on_floor() else 0),delta*10)
    camera.fov=lerpf(camera.fov,85.0 if grapple_on else 75.0 if charging else 78.0,delta*5)
    if charging:charge=minf(1.0,charge+delta*.85)
    var blade_visible=(mode==2 or (mode==0 and not is_instance_valid(held) and not is_instance_valid(held_actor))) and not grapple_on and not knife_in_flight
    knife_view.visible=blade_visible
    # Width/placement of neutral blades is driven by the owner reference.
    # Power gestures still use their original sockets for existing FX.
    var neutral_blade=blade_visible or (mode==2 and not grapple_on)
    var right_xy=Vector2(.49,-.37) if neutral_blade else Vector2(hand_base.x,hand_base.y)
    var left_xy=Vector2(-.54,-.38) if neutral_blade else Vector2(left_base.x,left_base.y)
    hand.position.x=lerpf(hand.position.x,right_xy.x,minf(1.,delta*14.))
    hand.position.y=lerpf(hand.position.y,right_xy.y,minf(1.,delta*14.))
    left_hand.position.x=lerpf(left_hand.position.x,left_xy.x,minf(1.,delta*14.))
    left_hand.position.y=lerpf(left_hand.position.y,left_xy.y,minf(1.,delta*14.))
    knife_view.position=hand.position+Vector3(.11,-.01,-.04)
    power_fx.set_mode_visual(2 if grapple_on else -1 if blade_visible or mode==2 else mode)
    left_hand.visible=blade_visible or charging or grapple_on or shearing or (mode==2 and knife_in_flight)
    # Distinct brace/aim pose with less screen coverage than the charge orb.
    var right_pose=Vector3(-68,-12,-16)
    var left_pose=Vector3(-68,12,16)
    match mode:
        0:right_pose=Vector3(-58,-17,-25)
        1:right_pose=Vector3(-83,-5,-9);left_pose=Vector3(-83,5,9)
        2:right_pose=Vector3(-54,-20,-22)
        3:right_pose=Vector3(-49,-32,-40)
        4:right_pose=Vector3(-88,-7,-7);left_pose=Vector3(-97,36,22)
        5:right_pose=Vector3(-71,-19,-11)
    if grapple_on:right_pose=Vector3(-95,-5,-4)
    hand.rotation_degrees=hand.rotation_degrees.lerp(right_pose,minf(1,delta*10))
    left_hand.rotation_degrees=left_hand.rotation_degrees.lerp(left_pose,minf(1,delta*10))
    if is_instance_valid(right_sleeve):_align_sleeve(right_sleeve,hand,1.0)
    if is_instance_valid(left_sleeve):
        left_sleeve.visible=left_hand.visible
        _align_sleeve(left_sleeve,left_hand,-1.0)
    power_fx.update_charge(charging,charge)
    if is_instance_valid(held):
        if held.freeze or not held.is_in_group("manipulable"):
            held=null
        else:
            var desired=camera.global_position-camera.global_basis.z*hold_distance
            var ext:Vector3=held.get_meta("extent",Vector3.ONE)
            if held.mass>=250 and not held.has_meta("cell_index"):
                desired.y=maxf(desired.y,global_position.y+ext.y+.80)
            var q:=PhysicsRayQueryParameters3D.create(camera.global_position,desired,1,[get_rid(),held.get_rid()])
            var hit=get_world_3d().direct_space_state.intersect_ray(q)
            if not hit.is_empty():
                desired=hit.position+hit.normal*minf(ext.length(),1.4)
            var spring=(desired-held.global_position)*20.0-held.linear_velocity*8.0
            held.apply_central_force(spring.limit_length(90)*held.mass)
            held.apply_torque((-held.angular_velocity*(3.52 if upgrades.get("mass_coil",false) else 2.2)).limit_length(25)*held.mass)
            if held.global_position.distance_to(global_position)>((35 if upgrades.get("reach",false) else 25)+(5 if upgrades.get("cargo_harness",false) else 0)):release(false)
            else:_draw_tether_line(held.global_position)
    elif is_instance_valid(held_actor):
        if held_actor.dead:held_actor=null
        else:
            var spot=camera.global_position-camera.global_basis.z*hold_distance
            spot.y=maxf(spot.y,global_position.y+.75)
            held_actor.hold_at(spot);_draw_tether_line(held_actor.global_position+Vector3.UP*held_actor.stature*.5)
    elif grapple_on:_draw_tether_line(grapple_point)
    else:grab_line.visible=false
    power_fx.update_hold(held_actor if is_instance_valid(held_actor) else held)
    _update_target()

func _update_crouch()->void:
    if crouch_requested==crouched:return
    if not crouch_requested:
        var q:=PhysicsShapeQueryParameters3D.new()
        q.shape=standing_shape
        q.transform=Transform3D(Basis.IDENTITY,global_position+Vector3.UP*.89)
        q.collision_mask=collision_mask
        q.exclude=[get_rid()]
        q.margin=.002
        if not get_world_3d().direct_space_state.intersect_shape(q,1).is_empty():return
    crouched=crouch_requested
    var cap=body_shape.shape as CapsuleShape3D
    cap.height=1.12 if crouched else 1.75
    body_shape.position.y=cap.height*.5

func cast_knife()->void:
    if not input_enabled or power_cooldown>0 or knife_in_flight:return
    if mode!=2:return
    power_cooldown=.55
    knife_in_flight=true
    var knife=Knife.new()
    knife.world=world
    knife.owner_player=self
    knife.direction=-camera.global_basis.z
    world.add_child(knife)
    # Launch from the camera ray so a nearby wall cannot be skipped.
    knife.global_position=camera.global_position
    ability_used.emit("KNIFE")
    _hand_react(.24)

func hook_release(held_time:float)->void:
    if not grapple_on:return
    if held_time>.23:
        grapple_on=false
    else:
        hook_reel=true;hook_length=maxf(2.0,global_position.distance_to(grapple_point)*.64)

func cast_vortex()->void:
    if not input_enabled or power_cooldown>0:return
    select_mode(3);power_cooldown=.45
    var hit=_ray(50.0)
    vortex_center=hit.position+Vector3.UP*.70 if not hit.is_empty() else camera.global_position-camera.global_basis.z*18.0
    vortex_time=6.0 if upgrades.get("lattice",false) else 4.5;vortex_tick=0
    power_fx.start_vortex(vortex_center)
    ability_used.emit("VORTEX");_hand_react(-.18)

func cast_shear()->void:
    # Backwards-compatible quick cast and initial tick of held beam.
    if not input_enabled or power_cooldown>0 or shear_overheated:return
    select_mode(4);power_cooldown=.32;shear_heat=minf(1.0,shear_heat+.12*_chronology_heat_factor())
    _shear_ray(true,true)
    ability_used.emit("SHEAR");_hand_react(.08)
    if shear_heat>=1.0:shear_overheated=true;ability_used.emit("SHEAR_OVERHEAT")

func begin_shear()->void:
    if not input_enabled or power_cooldown>0 or shear_overheated:return
    cast_shear()
    if shear_overheated:return
    shearing=true;shear_tick=.14;shear_hold_age=0.0

func end_shear()->void:
    if not shearing:return
    shearing=false
    if is_instance_valid(power_fx):power_fx.hide_shear()
    power_cooldown=maxf(power_cooldown,.20)

func _shear_range()->float:
    return 60.0 if is_instance_valid(world.frontiers) and world.frontiers.active and world.frontiers.profile.has_realm_tool("beam_collimator") else 52.0
func _shear_ray(deal_damage:bool,initial:bool)->void:
    var hit=_ray(_shear_range())
    var damage_confirmed=false
    shear_end=camera.global_position-camera.global_basis.z*_shear_range()
    if not hit.is_empty():
        shear_end=hit.position;shear_contact_time=.20
        if deal_damage:
            # First contact cuts brittle structural seams; subsequent ticks trace the swept ray.
            if world.damage_at(hit.collider,2.6 if initial else .72,-camera.global_basis.z*(14.0 if initial else 4.5)):
                shear_hits+=1;damage_confirmed=true;shear_hit_confirm=.23
            shear_contact_damage=damage_confirmed
    else:shear_contact_damage=false
    power_fx.update_shear(camera.global_position+camera.global_basis*Vector3(.33,-.20,-.96),shear_end,not hit.is_empty(),hit.normal if not hit.is_empty() else Vector3.ZERO,shear_heat,damage_confirmed)


func cast_arc()->void:
    if not input_enabled or power_cooldown>0:return
    select_mode(5);power_cooldown=.46
    var arc=ArcBolt.new()
    arc.world=world;arc.effects=power_fx;arc.direction=-camera.global_basis.z;arc.exclude_rid=get_rid();arc.upgraded=bool(upgrades.get("arc",false))
    world.add_child(arc);arc.global_position=camera.global_position+camera.global_basis*Vector3(.16,-.1,-.55)
    ability_used.emit("ARC");_hand_react(.22)

func _make_sleeve(side:float)->Node3D:
    var holder:=Node3D.new();holder.name="LinkedArmourSleeve";camera.add_child(holder)
    var m:=StandardMaterial3D.new();m.albedo_color=Color(.075,.12,.15);m.metallic=.16;m.roughness=.85
    var metal:=StandardMaterial3D.new();metal.albedo_color=Color(.11,.19,.23);metal.metallic=.6;metal.roughness=.47
    var accent:=StandardMaterial3D.new();accent.albedo_color=Color(.065,.24,.25);accent.metallic=.64;accent.roughness=.58
    # Local +Y terminates at the imported gauntlet cuff. The arm extends
    # continuously behind the near camera plane instead of a separate tube.
    var shell:=MeshInstance3D.new();var taper:=CylinderMesh.new();taper.top_radius=.106;taper.bottom_radius=.142;taper.height=1.;taper.radial_segments=24;shell.mesh=taper;shell.material_override=m;holder.add_child(shell)
    for j in range(4):
        var band:=MeshInstance3D.new();var mesh:=CylinderMesh.new();mesh.top_radius=.117+(.04-float(j)*.012);mesh.bottom_radius=mesh.top_radius+.007;mesh.height=.056 if j<3 else .095;mesh.radial_segments=24
        band.mesh=mesh;band.position.y=-.35+j*.265;band.material_override=metal if j%2==0 else accent;holder.add_child(band)
    for j in range(3):
        var plate:=MeshInstance3D.new();var shape:=BoxMesh.new();shape.size=Vector3(.132,.19,.045);plate.mesh=shape;plate.position=Vector3(side*.035,-.25+j*.22,.125-j*.01);plate.rotation.x=-.05;plate.material_override=metal;holder.add_child(plate)
    return holder

func _align_sleeve(sleeve:Node3D,gauntlet:Node3D,side:float)->void:
    # Gauntlet imported bounds normalized by world.visual: wrist is local -Y.
    # Pose-dependent socket follows every tween/rotation; the continuous
    # tapered mesh overlaps the wrist a little to avoid an exposed end cap.
    var wrist:Vector3=gauntlet.transform*Vector3(0,-.158,0)
    var elbow=Vector3(side*.43,-.88,.12)
    var direction=wrist-elbow
    if direction.length()<.001:return
    sleeve.position=(wrist+elbow)*.5
    sleeve.basis=Basis(Quaternion(Vector3.UP,direction.normalized())).scaled_local(Vector3(1,direction.length(),1))
