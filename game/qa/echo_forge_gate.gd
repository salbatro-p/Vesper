extends SceneTree
## All profile I/O uses this run's isolated XDG profile. Shop test credits are explicit fixtures;
## full earned-currency Surge route and Rift victory/loss are separate regression tests.
var g:Node
var p:Node
var n:=0
var passed:=0
func _initialize()->void:call_deferred("run")
func ck(s:String,v:bool)->void:
    n+=1
    if v:passed+=1
    print(("PASS " if v else "FAIL ")+s)
func ticks(k:int)->void:
    for i in range(k):await physics_frame
func touch(i:int,pos:Vector2,pressed:bool)->void:
    var e:=InputEventScreenTouch.new();e.index=i;e.position=pos;e.pressed=pressed;g.hud._input(e)
func aim(pt:Vector3)->void:
    var d=(pt-p.camera.global_position).normalized()
    p.turn(Vector2(-wrapf(atan2(-d.x,-d.z)-p.look_yaw,-PI,PI)/p.sensitivity,-(asin(d.y)-p.look_pitch)/p.sensitivity))
func run()->void:
    # Exact old schema (no alteration of actual owner data).
    var cfg:=ConfigFile.new();cfg.set_value("vault","credits",1000);cfg.set_value("vault","runs",0)
    cfg.set_value("vault","owned",{"lattice":true,"coil":true});cfg.save("user://vesper_vault.cfg")
    g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame
    g.vault.load_profile();g.open_vault()
    ck("legacy currency + two installed IDs preserved",g.vault.credits==1000 and g.vault.owned.size()==2 and g.vault.owned.get("lattice",false) and g.vault.owned.get("coil",false))
    ck("original 18 distinct IDs retained across original six categories",g.vault.ITEMS.filter(func(i):return i.category<6).size()==18 and g.vault.ITEMS.size()==24 and g.vault.CATEGORIES.size()==8)
    ck("locked Arc cannot be acquired at zero runs",g.hud.menu_buttons[2].disabled and not g.vault.purchase("arc") and g.vault.credits==1000)
    ck("legacy installed upgrade is disabled",g.hud.menu_buttons[0].disabled)
    # Earned-only gate, explicit fixture for late completion count.
    g.vault.runs=3;g._sync_vault();g.hud.show_state("vault")
    var bought:=0
    for cat in range(6):
        # actual tab button, not direct category assignment.
        g.hud.menu_buttons[3+cat].pressed.emit()
        ck("category %d shows precisely 3 actionable cards"%cat,g.hud.vault_page==cat and g.hud.vault_visible().size()==3)
        for i in range(3):
            var item=g.hud.vault_visible()[i];var before=g.vault.credits
            if g.vault.owned.get(item.id,false):continue
            ck("purchase button reachable: "+str(item.id),not g.hud.menu_buttons[i].disabled)
            g.hud.menu_buttons[i].pressed.emit()
            ck("purchase transaction and actual player upgrade: "+str(item.id),g.vault.credits==before-int(item.cost) and g.player.upgrades.get(item.id,false))
            bought+=1
    ck("all 18 installed from visible buttons including 2 migrated",g.vault.owned.size()==18 and bought==16)
    var debt=g.vault.credits
    g.purchase_vault("ember")
    ck("duplicate purchase cannot consume shards",g.vault.credits==debt)
    g.hud.menu_buttons[-2].pressed.emit()
    ck("FX button switches actual game setting",g.low_flash and g.player.low_flash)
    g.vault.persist()
    var v=load("res://scripts/vault.gd").new();v.load_profile()
    ck("independent reload retains all 18 upgrades and currency",v.owned.size()==18 and v.credits==debt and v.runs==3)
    g.hud.menu_buttons[-1].pressed.emit()
    g.start_rift();await ticks(95);p=g.player;var r=g.world.rift
    ck("reservoir equips 150 max HP in Rift",r.max_hp==150 and r.hp==150)
    var lyra:Node
    var enemy:Node
    for a in r.actors:
        if a.role=="elf":lyra=a
        if a.role=="sentinel":enemy=a
    ck("beacon grants actual ally HP",is_instance_valid(lyra) and is_equal_approx(lyra.max_hp,105*1.35))
    ck("oracle compass generates live direction and range",not g.hud.compass_line.is_empty() and g.hud.compass_line.contains("m"))
    ck("chronicle accuracy: next-wave panel available",not r.forecast().is_empty())
    # Ground locomotion and jump with upgraded devices (native movement).
    p.move_touch=Vector2(0,.5);await ticks(30)
    ck("stride really raises walk velocity",Vector2(p.velocity.x,p.velocity.z).length()>2.85)
    p.move_touch=Vector2.ZERO;await ticks(5);p.jump_requested=true;await ticks(2)
    ck("gravity spurs alter jump velocity",p.velocity.y>5.8)
    await ticks(72)
    # Native target scan on a known close-up collision fixture; no actor pose or HP write.
    p.position=enemy.position+Vector3(0,0,-5);p.velocity=Vector3.ZERO;await ticks(3)
    aim(enemy.position+Vector3.UP*1.1);await ticks(2)
    ck("lens adds target range and actual hostile health",p.aim_label.contains("m") and p.aim_label.contains("%"))
    # Actual incoming attack and recovery; native entity's attack event, not arbitrary HP write.
    var h0=r.hp;r.hit_cooldown=0;r.perform_attack(enemy,p)
    ck("Aegis reduces actual Sentinel attack",is_equal_approx(h0-r.hp,enemy.attack_damage*.8))
    ck("medic uses two-second recovery",r.recovery<=2.0 and r.recovery>1.8)
    var v0=p.velocity.length()
    ck("hush plating bounds attack shove",v0<2.0)
    await ticks(4)
    p.power_cooldown=0;p.mode=4
    var before_heat=p.shear_heat
    touch(7,g.hud._primary_center(),true);await ticks(28)
    ck("hold input maintains continuous native Shear",p.shearing and p.shear_heat>before_heat+.18 and p.power_fx.shear_root.visible)
    var end0=p.shear_end
    var drag:=InputEventScreenDrag.new();drag.index=7;drag.position=g.hud._primary_center()+Vector2(90,0);drag.relative=Vector2(90,0);g.hud._input(drag);await ticks(6)
    ck("drag during held power sweeps real ray endpoints",p.shear_end.distance_to(end0)>1.0)
    ck("low flash suppresses halo & contact sparks",not p.power_fx.shear_halo.visible and not p.power_fx.shear_sparks.emitting)
    touch(7,g.hud._primary_center(),false);await ticks(16)
    ck("release terminates damage and beam display",not p.shearing and not p.power_fx.shear_root.visible)
    p.power_cooldown=0;p.shear_heat=0;p.mode=4
    touch(8,g.hud._primary_center(),true);await ticks(170)
    ck("finite thermal limit stops beam",p.shear_overheated and not p.shearing)
    touch(8,g.hud._primary_center(),false);await ticks(135)
    ck("thermal recovery unlocks next cast",not p.shear_overheated and p.shear_heat<.3)
    # Ensure victory bonus uses only completed reward path; fixture API only.
    var old_shards=v.credits;var old_runs=v.runs;var bonus=v.earn_rift(26)
    ck("reclaimer yields +5 and exact run progression",bonus==31 and v.credits==old_shards+31 and v.runs==old_runs+1)
    print("ECHO_FORGE_GATE ",passed,"/",n," purchases=",bought," native scene and explicit shop fixture")
    g.queue_free();await process_frame;await process_frame;quit(n-passed)
