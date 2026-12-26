extends Node3D
## Fresh game entry point. Dedicated world, player, story and HUD modules.
const WorldScript=preload("res://scripts/world.gd")
const PlayerScript=preload("res://scripts/player.gd")
const StoryScript=preload("res://scripts/story.gd")
const HudScript=preload("res://scripts/hud.gd")
const VaultScript=preload("res://scripts/vault.gd")
const RiftScript=preload("res://scripts/rift.gd")
const FrontierScript=preload("res://scripts/frontiers.gd")
const FrontierMap=preload("res://scripts/frontier_map.gd")
var rift_mode:=false
var rift_reward:=0
var rift_wave_announced:=0
var vault=VaultScript.new()
var vault_previous:="menu"
var reward_poll:=0.0
var rush_reward:=0
var world:Node3D
var player:CharacterBody3D
var story:Node
var hud:Control
var menu_camera:Camera3D
var canvas:CanvasLayer
var state:String="menu"
var cinematic_timer:float=0
var menu_time:float=0
var quality_high:=not OS.has_feature("mobile")
var low_flash:=false
var story_run:=true
var completed:=false
var anomaly_started:=false
var audio:Dictionary={}
var QA:=false
var witness_target:CharacterBody3D
var journal_previous:="play"
var rush_mode:=false
var rush_started:=false
var rush_left:=90.0
var rush_score:=0
var rush_chain:=0
var rush_combo_left:=0.0
var rush_multiplier:=1
var rush_best:=0
var rush_marks:Array[bool]=[false,false,false,false,false]

func _ready()->void:
    process_mode=Node.PROCESS_MODE_ALWAYS
    QA="--qa" in OS.get_cmdline_user_args()
    _install_input_map()
    _load_settings()
    if not QA:
        vault.load_profile()
        var saved_frontier=VaultScript.Profile.new();saved_frontier.load_profile()
        if not saved_frontier.blocked:vault.reconcile_frontier(saved_frontier,true)
    var trial:=ConfigFile.new()
    if trial.load("user://vesper_surge.cfg")==OK:rush_best=int(trial.get_value("trial","best",0))
    story=StoryScript.new()
    add_child(story)
    story.transmission.connect(_transmit)
    story.objective_changed.connect(_objective)
    story.chapter_complete.connect(_chapter_end)
    canvas=CanvasLayer.new()
    add_child(canvas)
    hud=HudScript.new()
    canvas.add_child(hud)
    hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    hud.quality=quality_high
    hud.low_flash=low_flash
    hud.flash_requested.connect(_set_flash)
    hud.start_requested.connect(start_game)
    hud.continue_requested.connect(continue_game)
    hud.can_continue=FileAccess.file_exists("user://vesper_chapter01.cfg") and not QA
    hud.pause_requested.connect(pause_game)
    hud.resume_requested.connect(resume_game)
    hud.menu_requested.connect(return_menu)
    hud.quality_requested.connect(set_quality)
    hud.intro_skip.connect(_finish_intro)
    hud.listen_requested.connect(_listen_witness)
    hud.journal_requested.connect(open_journal)
    hud.journal_close_requested.connect(close_journal)
    hud.rush_requested.connect(start_rush)
    hud.rift_requested.connect(start_rift)
    hud.rift_retry_requested.connect(retry_rift)
    hud.rush_retry_requested.connect(retry_rush)
    hud.vault_requested.connect(open_vault)
    hud.vault_close_requested.connect(close_vault)
    hud.purchase_requested.connect(purchase_vault)
    _sync_vault()
    menu_camera=Camera3D.new()
    menu_camera.fov=66
    menu_camera.position=Vector3(14,13,39)
    add_child(menu_camera)
    for name in ([] if DisplayServer.get_name()=="headless" else ["grab","throw","pulse","glass","anchor"]):
        var f="res://assets/audio/"+name+".ogg"
        if ResourceLoader.exists(f):
            var a=AudioStreamPlayer.new()
            a.stream=load(f)
            a.volume_db=-12
            add_child(a)
            audio[name]=a
    _create_world()
    get_viewport().scaling_3d_scale=1.0 if quality_high else .72
    menu_camera.current=true
    hud.show_state("menu")

func _install_input_map()->void:
    var mapping={"left":KEY_A,"right":KEY_D,"forward":KEY_W,"back":KEY_S,"jump":KEY_SPACE,"sprint":KEY_SHIFT,"crouch":KEY_C,"tether":KEY_E,"pulse":KEY_Q,"anchor":KEY_F,"pause":KEY_ESCAPE,"listen":KEY_R,"journal":KEY_TAB}
    for action in mapping:
        if not InputMap.has_action(action):InputMap.add_action(action)
        var event:=InputEventKey.new()
        event.physical_keycode=mapping[action]
        InputMap.action_add_event(action,event)
    for p in [["left",JOY_AXIS_LEFT_X,-1.0],["right",JOY_AXIS_LEFT_X,1.0],["back",JOY_AXIS_LEFT_Y,1.0],["forward",JOY_AXIS_LEFT_Y,-1.0]]:
        var e:=InputEventJoypadMotion.new()
        e.axis=p[1];e.axis_value=p[2]
        InputMap.action_add_event(p[0],e)
    for p in [["sprint",JOY_BUTTON_LEFT_STICK],["crouch",JOY_BUTTON_RIGHT_STICK],["jump",JOY_BUTTON_A],["tether",JOY_BUTTON_X],["pulse",JOY_BUTTON_Y],["anchor",JOY_BUTTON_B],["pause",JOY_BUTTON_START],["listen",JOY_BUTTON_LEFT_SHOULDER],["journal",JOY_BUTTON_BACK]]:
        var e:=InputEventJoypadButton.new()
        e.button_index=p[1];InputMap.action_add_event(p[0],e)

func _create_world()->void:
    world=WorldScript.new()
    world.name="Quay07"
    world.process_mode=Node.PROCESS_MODE_PAUSABLE
    add_child(world)
    world.relay_connected.connect(_relay_connected)
    world.destruction_event.connect(_destruction_event)
    world.glass_broken.connect(func():_play("glass");hud.inform("GLASS SHATTERED  +150"))
    world.set_quality(quality_high)
    player=PlayerScript.new()
    player.name="Rayan"
    player.process_mode=Node.PROCESS_MODE_PAUSABLE
    player.world=world
    player.upgrades=vault.owned.duplicate()
    player.low_flash=low_flash
    player.position=world.spawn
    add_child(player)
    player.ability_used.connect(_ability)
    player.pulse_fired.connect(func(n:int):hud.inform("PULSE   /   %d OBJECTS"%n))
    player.fell.connect(func():hud.inform("RETURNED TO THE QUAY"))
    hud.player=player
    player.set_active(false)

func _play(k:String)->void:
    if DisplayServer.get_name()=="headless":return
    if audio.has(k):audio[k].play()
func _exit_tree()->void:
    for a in audio.values():
        if is_instance_valid(a):
            a.stop()
            a.stream=null
    audio.clear()

func _ability(a:String)->void:
    if rush_mode and a in ["THROW","PULSE","KNIFE","VORTEX","SHEAR","ARC"]:
        rush_started=true
    if rush_mode:
        if a=="TETHER" and is_instance_valid(player.held) and player.held.mass>1000:rush_marks[0]=true
        if a=="VORTEX":rush_marks[1]=true
        if a=="ANCHOR":rush_marks[4]=true
    match a:
        "THROW":_play("throw");hud.inform("RELEASED")
        "TETHER":_play("grab")
        "DOCK":_play("grab");hud.inform("DOCKING ECHO CELL")
        "DOCK_BLOCKED":hud.inform("MOVE AROUND THE OBSTRUCTION")

        "KNIFE":_play("throw")
        "KNIFE_HIT":hud.inform("KNIFE HIT")
        "ANCHOR":_play("anchor")
        "PULSE":_play("pulse")
        "VORTEX":_play("anchor");hud.inform("VORTEX FIELD ACTIVE")
        "SHEAR":_play("glass");hud.inform("SHEAR  /  HOLD TO CUT")
        "SHEAR_OVERHEAT":hud.inform("SHEAR COOLING  /  RELEASE")
        "ARC":_play("pulse");hud.inform("ARC DISCHARGE")
func _transmit(s:String,t:String)->void:
    hud.transmit(s,t)
func _objective(t:String)->void:
    hud.objective=t
func _relay_connected(i:int)->void:
    hud.relay_count=world.connected.count(true)
    hud.inform("RELAY %02d  ONLINE   +750"%(i+1))
    _play("pulse")
    if story_run:story.cell_connected(i)
    else:hud.objective="Echo relays  %s / 3"%hud.relay_count
    _save_checkpoint()

func start_game(use_story:bool)->void:
    if state!="menu":return
    story_run=use_story
    rush_mode=false;hud.rush_mode=false;rift_mode=false;hud.rift_mode=false;hud.frontier_mode=false
    completed=false
    story.begin()
    story.story_enabled=use_story
    hud.relay_count=0
    _sync_journal()
    hud.objective="Recover Echo Cell 01" if use_story else "Free roam  /  explore Quay 07"
    hud.dialogue=""
    hud.line_time=0
    if use_story:
        state="intro"
        cinematic_timer=0
        anomaly_started=false
        menu_camera.current=true
        hud.show_state("intro")
        story.next_line()
    else:
        _start_play()

func continue_game()->void:
    if state!="menu":return
    var cfg:=ConfigFile.new()
    if cfg.load("user://vesper_chapter01.cfg")!=OK:return
    story_run=true
    rush_mode=false;hud.rush_mode=false;rift_mode=false;hud.rift_mode=false
    story.begin()
    var saved:Array=cfg.get_value("chapter","relays",[false,false,false])
    world.restore_relays(saved)
    story.delivered=world.connected.count(true)
    var old_records:Array=cfg.get_value("chapter","witnesses",[false,false,false])
    for i in range(mini(old_records.size(),3)):
        story.witnesses[i]=bool(old_records[i])
        if story.witnesses[i]:world.witnesses[i].listen(world.witnesses[i].position)
    _sync_journal()
    world.score=int(cfg.get_value("chapter","score",0))
    completed=bool(cfg.get_value("chapter","complete",false))
    hud.relay_count=story.delivered
    hud.objective="Reach the Vesper Array" if story.delivered==3 else "Restore Echo relays  %d / 3"%story.delivered
    _start_play()
    var pos:Vector3=cfg.get_value("chapter","position",world.spawn)
    if pos.y>-2 and absf(pos.x)<54 and pos.z>-68 and pos.z<114:player.position=pos
    hud.inform("CHECKPOINT RESTORED")
    if completed:_start_chronology_arc()
func _finish_intro()->void:
    if state=="intro":_start_play()

func _start_play()->void:
    state="play"
    player.position=world.spawn
    player.look_yaw=0;player.look_pitch=0
    player.rotation=Vector3.ZERO
    player.head.rotation=Vector3.ZERO
    player.set_active(true)
    hud.show_state("play")
    if not OS.has_feature("mobile") and not QA:
        Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    if story_run:hud.transmit("MIRA / RESCUE RELAY","Tether the cell beyond the van and dock it at the cyan ring. Witness units can tell you what happened. Their recordings help reveal the truth.")

func pause_game()->void:
    if state!="play":return
    state="pause"
    player.set_active(false,true)
    player.camera.current=true
    world.set_physics_process(false)
    get_tree().paused=true
    process_mode=Node.PROCESS_MODE_ALWAYS
    hud.process_mode=Node.PROCESS_MODE_ALWAYS
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    hud.show_state("pause")
func _start_chronology_arc()->void:
    story_run=false
    hud.objective="CHAPTER II / Reach the Frontier Gate"
    _enable_frontiers()
    hud.transmit("CHRONOLOGY / NEXT MAIN CHAPTER","The Array opened more than a breach. Every world holds one irreplaceable part of the truth. Cross the Frontiers and restore the worlds; choose your own route.")
func resume_game()->void:
    if state!="pause" and state!="ending":return
    var ending_resume=state=="ending"
    get_tree().paused=false
    world.set_physics_process(true)
    state="play"
    player.set_active(true)
    hud.show_state("play")
    if not OS.has_feature("mobile") and not QA:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    if ending_resume:_start_chronology_arc()
func return_menu()->void:
    if state=="menu":return
    get_tree().paused=false
    state="menu"
    rush_mode=false;hud.rush_mode=false;rift_mode=false;hud.rift_mode=false;hud.frontier_mode=false
    player.set_active(false)
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    # Unwind any staged realm builder before freeing the world it owns.
    # The player is inactive, and the menu input is not exposed until rebuild.
    if is_instance_valid(world.frontiers) and is_instance_valid(world.frontiers.realms):
        await world.frontiers.realms.cancel_build_and_wait()
    # Rebuild fresh copy; checkpoint file survives. No previous project data is touched.
    world.queue_free()
    player.queue_free()
    await get_tree().process_frame
    _create_world()
    menu_camera.current=true
    hud.can_continue=FileAccess.file_exists("user://vesper_chapter01.cfg") and not QA
    hud.show_state("menu")
func _chapter_end()->void:
    completed=true
    state="ending"
    player.set_active(false)
    player.camera.current=true
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    hud.ending_copy=story.ending_text()
    hud.show_state("ending")
    _save_checkpoint()
func set_quality(high:bool)->void:
    quality_high=high
    world.set_quality(high)
    get_viewport().scaling_3d_scale=1.0 if high else .72
    _save_settings()

func _process(delta:float)->void:
    if state=="menu":
        menu_time+=delta
        menu_camera.position=Vector3(8+sin(menu_time*.08)*2.2,7.3+sin(menu_time*.12)*.55,43+cos(menu_time*.09)*1.3)
        menu_camera.look_at(Vector3(1,7,91))
    elif state=="intro":
        cinematic_timer+=delta
        var t=clampf(cinematic_timer/24.0,0,1)
        menu_camera.position=Vector3(18,13,40).lerp(Vector3(-2.5,2.8,24),smoothstep(0,1,t))
        menu_camera.look_at(Vector3(-3,1.8,-15+30*t))
        if cinematic_timer>2.5 and not anomaly_started:
            anomaly_started=true
            for b in world.props:
                if is_instance_valid(b) and not b.has_meta("cell_index") and b.position.z>0 and b.mass<1800:
                    b.apply_central_impulse(Vector3(0,4.1,b.position.x*.013)*b.mass)
            _play("pulse")
        var expected=min(4,int(cinematic_timer/5.8)+1)
        if story.intro_index<expected:story.next_line()
        if cinematic_timer>24.6:_finish_intro()
    elif state=="play":
        if rush_mode:_rush_tick(delta)
        if not story_run and not rush_mode and not rift_mode:
            if not is_instance_valid(world.frontiers):_enable_frontiers()
            _sync_frontiers()
            reward_poll-=delta
            if reward_poll<=0.:
                reward_poll=.75;_collect_frontier_shards()
        hud.score=(world.rift.score if rift_mode and is_instance_valid(world.rift) else rush_score if rush_mode else world.score)
        _update_waypoint()
        _update_witness_target()
        if not player.aim_label.is_empty():hud.aim_status=player.aim_label
        if story_run and world.connected.count(true)==3 and not completed and player.global_position.y>.70 and player.global_position.distance_to(Vector3(0,1.04,-53))<3.4:
            story.finish()
        var look=Vector2(Input.get_joy_axis(0,JOY_AXIS_RIGHT_X),Input.get_joy_axis(0,JOY_AXIS_RIGHT_Y))
        if look.length()>.16:player.turn(look*delta*760)

func _update_waypoint()->void:
    hud.waypoint_visible=false
    if not story_run or completed:
        if not rush_mode and not rift_mode and not story_run and is_instance_valid(world.frontiers) and not world.frontiers.active:
            _set_waypoint(FrontierMap.GATE+Vector3.UP*1.5,"FRONTIER GATE")
        return
    var point:Vector3
    var label:String
    if is_instance_valid(player.held) and player.held.has_meta("cell_index"):
        var i=int(player.held.get_meta("cell_index"));point=world.relay_pos[i]+Vector3(0,2,0)
        label="RELAY %02d"%(i+1);hud.objective="Bring cell to relay %02d"%(i+1)
    else:
        var i=world.connected.find(false)
        if i<0:point=Vector3(0,2.5,-53);label="VESPER ARRAY";hud.objective="Reach the Vesper Array"
        else:
            point=world.cells[i].global_position+Vector3(0,1.1,0);label="ECHO CELL %02d"%(i+1);hud.objective="Restore relay %02d  /  %d of 3"%[i+1,world.connected.count(true)]
    _set_waypoint(point,label)

func _set_waypoint(point:Vector3,label:String)->void:
    var d=player.camera.global_position.distance_to(point)
    if d<1.0:return
    var view=player.camera.unproject_position(point)
    if player.camera.is_position_behind(point):
        var local=player.camera.to_local(point)
        view=Vector2(60 if local.x<0 else hud.size.x-60,hud.size.y*.46)
    view=hud.to_design(view)
    hud.waypoint_point=Vector2(clampf(view.x,58,hud.design_size.x-58),clampf(view.y,122,hud.design_size.y-185))
    hud.waypoint_label=label
    hud.waypoint_distance=d
    hud.waypoint_visible=true

func _load_settings()->void:
    var cfg:=ConfigFile.new()
    if cfg.load("user://vesper_settings.cfg")==OK:
        quality_high=cfg.get_value("visual","cinematic",true)
        low_flash=bool(cfg.get_value("visual","low_flash",false))
func _save_settings()->void:
    if QA:return
    var cfg:=ConfigFile.new()
    cfg.set_value("visual","cinematic",quality_high)
    cfg.set_value("visual","low_flash",low_flash)
    cfg.save("user://vesper_settings.cfg")
func _set_flash(enabled:bool)->void:
    low_flash=enabled
    if is_instance_valid(player):player.low_flash=enabled;player.power_fx.low_flash=enabled
    _save_settings()
func _save_checkpoint()->void:
    if QA or not story_run:return
    var cfg:=ConfigFile.new()
    cfg.set_value("chapter","relays",world.connected)
    cfg.set_value("chapter","complete",completed)
    cfg.set_value("chapter","witnesses",story.witnesses)
    cfg.set_value("chapter","score",world.score)
    cfg.set_value("chapter","position",player.position)
    cfg.save("user://vesper_chapter01.cfg")

func _sync_journal()->void:
    hud.witness_records=story.witnesses.duplicate()
    hud.witness_titles=story.WITNESS_TITLES
    hud.witness_lines=story.WITNESS_LINES
    hud.queue_redraw()

func _update_witness_target()->void:
    witness_target=null
    hud.interaction_available=false
    if state!="play":return
    if is_instance_valid(world.frontiers) and world.frontiers.active:
        var action:String=world.frontiers.realms.interaction() if world.frontiers.realms.active else world.frontiers.combat.interaction()
        if not action.is_empty():hud.interaction_available=true;hud.interaction_label=action;return
    var best:=3.5
    for w in world.witnesses:
        if not is_instance_valid(w):continue
        var target:Vector3=w.global_position+Vector3(0,1.18,0)
        var dist:float=player.camera.global_position.distance_to(target)
        if dist>best:continue
        var direction:Vector3=(target-player.camera.global_position).normalized()
        if (-player.camera.global_basis.z).dot(direction)<.42:continue
        var q:=PhysicsRayQueryParameters3D.create(player.camera.global_position,target,1,[player.get_rid(),w.get_rid()])
        if not player.get_world_3d().direct_space_state.intersect_ray(q).is_empty():continue
        best=dist;witness_target=w
    if is_instance_valid(witness_target):
        witness_target.notice(player.global_position)
        hud.interaction_available=true
        hud.interaction_label="REPLAY" if witness_target.recorded else "LISTEN"

func _listen_witness()->void:
    if state!="play":return
    if is_instance_valid(world.frontiers) and world.frontiers.active:
        if world.frontiers.realms.active:world.frontiers.realms.interact();return
        if world.frontiers.combat.interact():return
    _update_witness_target()
    if not is_instance_valid(witness_target):return
    var i:int=witness_target.witness_id
    witness_target.listen(player.global_position)
    if story.learn_witness(i):
        world.score+=300
        hud.inform("WITNESS RECORD ARCHIVED  +300")
        _sync_journal()
        _save_checkpoint()

func open_journal()->void:
    if state!="play" and state!="pause":return
    journal_previous=state
    if state=="play":pause_game()
    var is_frontier=is_instance_valid(world.frontiers) and world.frontiers.active
    state="frontier_map" if is_frontier else "journal"
    if is_frontier:_sync_frontiers()
    hud.show_state(state)

func close_journal()->void:
    if state not in ["journal","frontier_map"]:return
    state="pause"
    if journal_previous=="play":resume_game()
    else:hud.show_state("pause")

func start_rush()->void:
    if state!="menu":return
    start_game(false)
    rush_mode=true;hud.rush_mode=true;world.set_surge_floor(true)
    rush_started=false;rush_left=90.0;rush_score=0;rush_chain=0;rush_combo_left=0.0;rush_multiplier=1
    rush_marks=[false,false,false,false,false]
    rush_reward=0
    player.position=Vector3(0,1,43)
    player.look_yaw=PI;player.rotation.y=PI
    hud.objective="Breakwater  /  surge trial"
    hud.rush_contract=vault.CONTRACTS[vault.contract_index()]
    hud.transmit("ECHO TRIALS","First destructive cast starts 90 seconds. Chain hits, lift heavy cargo, open glass, collapse a modular roof. Move fast.")
    _sync_rush()
func _destruction_event(kind:String,points:int)->void:
    if not rush_mode:return
    if state!="play":return
    rush_started=true
    rush_chain+=1;rush_combo_left=3.8
    rush_multiplier=mini(5,1+int(rush_chain/3))
    rush_score+=points*rush_multiplier
    if kind=="GLASS":rush_marks[2]=true
    if kind=="COLLAPSE":rush_marks[3]=true
    hud.inform("%s   +%s   ×%s"%[kind,points*rush_multiplier,rush_multiplier])
    _sync_rush()
func _sync_rush()->void:
    hud.rush_time=rush_left;hud.rush_started=rush_started;hud.rush_multiplier=rush_multiplier
    hud.rush_marks=rush_marks.duplicate()
    hud.rush_best=rush_best
    hud.rush_reward=rush_reward
    hud.score=rush_score
func _rush_tick(dt:float)->void:
    if not rush_started:
        _sync_rush();return
    rush_left=maxf(0.0,rush_left-dt)
    rush_combo_left=maxf(0.0,rush_combo_left-dt)
    if rush_combo_left<=0:
        rush_chain=0;rush_multiplier=1
    _sync_rush()
    if rush_left<=0:
        rush_best=maxi(rush_best,rush_score)
        rush_reward=vault.earn(rush_score,rush_marks,not QA)
        _sync_vault()
        if not QA:
            var cfg:=ConfigFile.new();cfg.set_value("trial","best",rush_best);cfg.save("user://vesper_surge.cfg")
        _sync_rush()
        state="rush_end";player.set_active(false);player.camera.current=true
        Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
        hud.show_state("rush_end")
func retry_rush()->void:
    if state!="rush_end":return
    return_menu()
    await get_tree().process_frame
    await get_tree().process_frame
    start_rush()

func _sync_vault()->void:
    hud.vault_items=vault.ITEMS
    hud.vault_credits=vault.credits
    hud.vault_runs=vault.runs
    hud.vault_tier=vault.unlock_level()
    hud.vault_mastery=vault.mastery()
    hud.vault_owned=vault.owned.duplicate()
    hud.vault_rewarded=vault.rewarded.duplicate()

func _collect_frontier_shards()->void:
    if not is_instance_valid(world.frontiers):return
    var gained=vault.reconcile_frontier(world.frontiers.profile,not QA)
    if gained>0:
        _sync_vault()
        hud.inform("EXPEDITION MILESTONE  /  +%d SHARDS"%gained)
func open_vault()->void:
    if state not in ["menu","pause","rush_end","rift_end"]:return
    _collect_frontier_shards()
    vault_previous=state
    state="vault"
    _sync_vault()
    hud.show_state("vault")
func close_vault()->void:
    if state!="vault":return
    state=vault_previous
    hud.show_state(state)
func purchase_vault(id:String)->void:
    if state!="vault":return
    if vault.purchase(id,not QA):
        player.upgrades=vault.owned.duplicate()
        _sync_vault()
        hud.show_state("vault")
        hud.vault_notice="INSTALLED / "+id.replace("_"," ").to_upper()
    else:
        hud.vault_notice="UNAVAILABLE / CHECK SHARDS, MASTERY OR SAVE"

func start_rift()->void:
    if state!="menu":return
    start_game(false)
    rift_mode=true;hud.rift_mode=true;rift_reward=0;rift_wave_announced=0
    var r=RiftScript.new();r.name="RiftIncursion";world.add_child(r);world.rift=r
    player.position=r.spawn_point;player.look_yaw=PI;player.rotation.y=PI
    r.changed.connect(_sync_rift)
    r.finished.connect(_finish_rift)
    r.start(player)
    hud.transmit("MIRA / THE BREACH","The Array opened a second sky. Protect the survivors with Lyra and Brann. The Null patrol is coming. All six powers are at your command.")
    _sync_rift()

func _sync_rift()->void:
    if not is_instance_valid(world.rift):return
    var r=world.rift
    hud.rift_wave=r.wave;hud.rift_max_wave=r.total_waves
    hud.rift_hp=r.hp;hud.rift_max_hp=r.max_hp
    hud.rift_remaining=r.remaining();hud.rift_message=r.last_message
    hud.rift_boss_hp=r.boss_hp;hud.rift_boss_max=r.boss_max;hud.rift_boss_name=r.boss_name;hud.rift_boss_guard=r.boss_guard;hud.rift_boss_guard_max=r.boss_guard_max
    hud.rift_kills=r.kills;hud.score=r.score;hud.rift_allies=r.ally_status.duplicate()
    hud.rift_forecast=r.forecast()
    hud.compass_line=""
    if player.upgrades.get("compass",false):
        var enemy=r.nearest_hostile(player.position)
        if is_instance_valid(enemy):
            var local=player.to_local(enemy.global_position)
            var bearing="AHEAD" if absf(local.x)<absf(local.z)*.55 and local.z<0 else "BEHIND" if absf(local.x)<absf(local.z)*.55 and local.z>0 else "LEFT" if local.x<0 else "RIGHT"
            hud.compass_line="ORACLE  /  "+bearing+"  •  %dm"%roundi(local.length())
    if r.wave>rift_wave_announced:
        rift_wave_announced=r.wave
        if r.wave==1:hud.transmit("LYRA / ELF WARDEN","These machines wear stolen gravity. Break their shields. I will watch your flank.")
        elif r.wave==2:hud.transmit("BRANN / DWARF GUARD","A beast has followed the signal. Watch its charge. The Oracle is behind it.")
        elif r.wave==3:hud.transmit("IDRIS / QUAY SURVIVOR","The titan is emerging. Seal the breach by dispersing it. Don't stand inside the red warning ring.")
func _finish_rift(success:bool)->void:
    if state!="play" or not rift_mode:return
    var r=world.rift
    rift_reward=r.reward if success else 0
    if success:
        rift_reward=vault.earn_rift(rift_reward,not QA)
    _sync_vault();_sync_rift()
    hud.rift_success=success;hud.rift_reward=rift_reward
    state="rift_end";player.set_active(false);player.camera.current=true
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    hud.show_state("rift_end")
func retry_rift()->void:
    if state!="rift_end":return
    return_menu()
    await get_tree().process_frame;await get_tree().process_frame
    start_rift()


func _enable_frontiers()->void:
    if is_instance_valid(world.frontiers):return
    var f=FrontierScript.new();f.name="FrontierDirector";f.setup(world,player,not QA);world.add_child(f);world.frontiers=f
    f.region_entered.connect(_frontier_region)
    f.combat.information.connect(func(message:String):hud.inform(message))
    f.concord.information.connect(func(message:String):hud.inform(message))
    f.concord.transmission.connect(func(title:String,line:String):hud.transmit(title,line))
    f.realms.information.connect(func(message:String):hud.inform(message))
    f.realms.transmission.connect(func(title:String,line:String):hud.transmit(title,line))
    f.southline.information.connect(func(message:String):hud.inform(message))
    f.southline.transmission.connect(func(title:String,line:String):hud.transmit(title,line))
    f.anomalies.information.connect(func(message:String):hud.inform(message))
    f.anomalies.transmission.connect(func(title:String,line:String):hud.transmit(title,line))
    f.mission.information.connect(func(message:String):hud.inform(message))
    f.mission.transmission.connect(func(title:String,line:String):hud.transmit(title,line))
    f.witness_spoke.connect(func(name0:String,line:String):hud.transmit(name0,line))
    f.discovered_place.connect(func(_id:String,label:String):hud.inform("DISCOVERED  /  "+label))
    f.damaged.connect(func(amount:float,kind:String):hud.inform(kind+("  /  -%d HP"%roundi(amount) if amount>0 else "")))
    hud.objective="MAIN CHRONOLOGY  /  Frontier gate east"

func _frontier_region(i:int)->void:
    var lines=["The switchyard is still alive. Watch the charged ground near the Storm Heart.","The canopy hides more than ruins. Read the spore warnings before entering the glades.","The Crown's earth is split. Watch the heat fissures and the heights."]
    hud.transmit("MIRA / "+str(FrontierMap.REGIONS[i].name),lines[i])

func _sync_frontiers()->void:
    if not is_instance_valid(world.frontiers):return
    var f=world.frontiers
    hud.frontier_mode=f.active
    hud.frontier_region=f.current_region
    hud.frontier_southern=f.southern_zone
    hud.frontier_hp=f.hp;hud.frontier_max_hp=f.max_hp
    hud.frontier_danger=f.danger_label;hud.frontier_discovered=f.discovered.duplicate()
    hud.frontier_pos=player.global_position
    hud.reach_objective="";hud.reach_name=""
    if f.realms.active and not f.realms.crossed_threshold:
        hud.reach_objective="PREPARING FORTRESS" if f.realms.building_realm else "ENTER THE FORTRESS";hud.reach_name=f.realms.realm.get("name","")
    elif f.realms.reach.contains(player.position) and not f.realms.active:
        var nearest={};var nearest_dist=35.0
        for gate in preload("res://scripts/chronology_data.gd").ALL_REALMS:
            var distance=Vector2(player.position.x-preload("res://scripts/chronology_data.gd").gate_pos(gate).x,player.position.z-preload("res://scripts/chronology_data.gd").gate_pos(gate).z).length()
            if distance<nearest_dist:nearest=gate;nearest_dist=distance
        if not nearest.is_empty():
            hud.reach_name=nearest.name
            var entry=f.realms.gates.get(nearest.id,{})
            hud.reach_objective="OPEN THE FORTRESS" if entry.get("approved",false) else "SPEAK TO THE GUARDS" if f.realms._available(nearest) else "COMPLETE REQUIRED TASKS"
        else:hud.reach_objective="EXPLORE THE COMMON ROAD"
    hud.frontier_relics=f.profile.encounters.duplicate(true)
    hud.frontier_scout=f.profile.scout_active
    hud.frontier_warden=f.profile.warden_active
    hud.frontier_arrays=f.profile.relays.duplicate()
    hud.frontier_records=f.profile.records.duplicate()
    hud.frontier_anomalies=f.profile.anomalies.duplicate()
    hud.frontier_realms=f.profile.realm_rewards.duplicate()
    hud.frontier_market_lore=f.profile.market_lore.duplicate()
    hud.frontier_market_services=f.profile.market_services.duplicate()
    hud.frontier_tools=f.profile.realm_tools.duplicate()
    hud.frontier_lore=f.profile.realm_lore.duplicate()
    hud.frontier_truth_texts=f.realms.TESTIMONIES
    hud.frontier_concord=f.profile.concord
    hud.frontier_southline=f.profile.southline_rewards.duplicate()
    hud.expedition_instrument=""
    if f.active and not f.realms.active:
        var best=INF;var point=Vector3.ZERO;var title=""
        if player.upgrades.get("archive_lantern",false):
            for d in preload("res://scripts/frontier_map.gd").SOUTHLINE_POIS:
                if f.profile.southline_rewards.has(d.id):continue
                var at=preload("res://scripts/frontier_map.gd").world_point(d.x,d.z);var dist=player.position.distance_to(at)
                if dist<best:best=dist;point=at;title="RECORD / "+d.name
        if player.upgrades.get("seam_compass",false):
            var chronology=preload("res://scripts/chronology_data.gd")
            for d in chronology.ALL_REALMS:
                if f.profile.realm_rewards.has(d.id) or not chronology.eligible(d,f.profile.anomalies,f.profile.realm_rewards,f.profile.southline_rewards,f.profile.concord):continue
                var at=chronology.gate_pos(d);var dist=player.position.distance_to(at)
                if dist<best:best=dist;point=at;title="FORTRESS / "+d.name
        if not title.is_empty():
            var local=player.to_local(point)
            var bearing="AHEAD" if absf(local.x)<absf(local.z)*.55 and local.z<0 else "BEHIND" if absf(local.x)<absf(local.z)*.55 and local.z>0 else "LEFT" if local.x<0 else "RIGHT"
            hud.expedition_instrument=title+" / "+bearing+" • %dm"%roundi(best)
    hud.realm_data=f.realms.realm.duplicate() if f.realms.active else {}
    hud.realm_local=player.position-f.realms.ORIGIN if f.realms.active else Vector3.ZERO
    hud.realm_seals=(f.realms.second_act.done.duplicate() if preload("res://scripts/chronology_data.gd").second(f.realms.realm.id) else f.realms.extension.circuit.duplicate() if f.realms.realm.has("style") else f.realms.seals_found.duplicate()) if f.realms.active else {}
    hud.realm_guardian=(f.realms.guardian.position-f.realms.ORIGIN) if f.realms.active and is_instance_valid(f.realms.guardian) and not f.realms.guardian.dead else Vector3.INF
    hud.realm_contract=f.realms.population.contract.duplicate() if f.realms.active else {}
    hud.realm_testimony=f.realms.population.contract.get("story","") if f.realms.active and f.profile.realm_lore.has(f.realms.realm.id) else ""
    hud.realm_contract_state="RESTORED" if f.realms.active and f.realms.population.earned else "READY TO CLAIM" if f.realms.active and not f.realms.population.contract.is_empty() and f.realms.population.resolved() else "FIELDWORK"
    hud.realm_status=f.realms.status_text if f.realms.active else ""
    hud.realm_name=String(f.realms.realm.get("name","")) if f.realms.active else ""
    hud.realm_color=f.realms.realm.get("color",Color.CYAN) if f.realms.active else Color.CYAN
    hud.frontier_complete=f.profile.expedition_complete
    hud.frontier_boss={}
    var boss=f.realms.guardian if f.realms.active else f.combat.actors.get("crown_titan")
    if is_instance_valid(boss) and not boss.dead and boss.position.distance_to(player.position)<22:
        hud.frontier_boss={"name":boss.display_name,"hp":boss.hp,"max":boss.max_hp,"guard":boss.guard,"guard_max":boss.guard_max}
