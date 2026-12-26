extends SceneTree
## P24 successor for P18 after the real fortress relocation and staged build.
## Original P18 test remains unchanged. Explicit comparative fixtures.
const Data=preload("res://scripts/chronology_data.gd")
const Enc=preload("res://scripts/frontier_encounters.gd")
var g:Node
var p:Node
var f:Node
var n:=0
var passed:=0
func _initialize():call_deferred("run")
func ck(s:String,v:bool):
 n+=1
 if v:passed+=1
 print(("PASS " if v else "FAIL ")+s)
func ticks(k:int):
 for i in range(k):await physics_frame
func aim(at:Vector3):
 var v=(at-p.camera.global_position).normalized()
 p.turn(Vector2(-wrapf(atan2(-v.x,-v.z)-p.look_yaw,-PI,PI)/p.sensitivity,-(asin(v.y)-p.look_pitch)/p.sensitivity))
func run():
 g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame;g.start_game(false);await ticks(30);p=g.player;f=g.world.frontiers
 p.position=Vector3(66,1,80);await ticks(180)
 # Explicit isolated fixtures for measurement, not earned playthrough.
 p.upgrades={"archive_lantern":true};g._sync_frontiers()
 ck("actual record instrument has bearing and distance",g.hud.expedition_instrument.begins_with("RECORD / ") and g.hud.expedition_instrument.ends_with("m"))
 for d in Data.REALMS:
  for req in d.req:f.profile.complete_anomaly(req,false)
  f.profile.complete_realm(d.id,false)
 f.profile.select_concord("free",false)
 for d in preload("res://scripts/frontier_map.gd").SOUTHLINE_POIS:f.profile.complete_southline(d.id,false)
 p.upgrades={"seam_compass":true};g._sync_frontiers()
 ck("seam instrument locates available unsolved realm",g.hud.expedition_instrument.begins_with("FORTRESS / ") and g.hud.expedition_instrument.ends_with("m"))
 var d=Enc.get_def("null_scout")
 p.upgrades={};var a=f.combat._spawn(d,p.position+Vector3(10,0,0),"ally");var norm:float=a.attack_damage;a.queue_free();await process_frame
 p.upgrades={"warden_crest":true};a=f.combat._spawn(d,p.position+Vector3(3,0,2),"ally");ck("actual spawned bonded ally +15% damage",absf(a.attack_damage/norm-1.15)<.001)
 f.profile.scout_active=true;f.combat.scout=a;await ticks(12)
 ck("active scout retains +15% after normal director ticks",is_instance_valid(f.combat.scout) and absf(f.combat.scout.attack_damage/norm-1.15)<.001)
 p.upgrades={};await ticks(8)
 ck("active scout responds to crest removal without respawn",is_instance_valid(f.combat.scout) and absf(f.combat.scout.attack_damage-norm)<.001)
 f.profile.scout_active=false;await ticks(8)
 var wd=Enc.get_def("veil_hunter");var w=f.combat._spawn(wd,p.position+Vector3(3,0,2),"ally")
 f.profile.warden_active=true;f.combat.warden=w;await ticks(8)
 ck("active warden baseline retained",is_instance_valid(f.combat.warden) and absf(w.attack_damage-31.)<.001)
 p.upgrades={"warden_crest":true};await ticks(8)
 ck("active warden crest updates already spawned actor",is_instance_valid(f.combat.warden) and absf(w.attack_damage-35.65)<.001)
 f.profile.warden_active=false;await ticks(8)
 # Native motor: same position/initial velocity, one physics tick of normal input.
 var start:Vector3=p.position
 p.upgrades={};p.velocity=Vector3.ZERO;p.move_touch=Vector2(0,1);p._physics_process(.01);var normal=Vector2(p.velocity.x,p.velocity.z).length()
 p.position=start;p.velocity=Vector3.ZERO;p.upgrades={"anchor_sole":true};p._physics_process(.01);var fast=Vector2(p.velocity.x,p.velocity.z).length()
 ck("native ground acceleration increases 23->29 (%.3f/%.3f)"%[normal,fast],normal>0 and absf(fast/normal-29./23.)<.02)
 p.move_touch=Vector2.ZERO
 # In clear air, identical actual hook-state fixture and motor updates.
 var sky=Vector3(66,12,80)
 p.position=sky;p.velocity=Vector3.ZERO;p.upgrades={};p.grapple_point=sky+Vector3(20,0,0);p.hook_length=10.;p.grapple_on=true;p._physics_process(.01);var pull=p.velocity.x
 p.position=sky;p.velocity=Vector3.ZERO;p.upgrades={"hook_governor":true};p.grapple_point=sky+Vector3(20,0,0);p.hook_length=10.;p.grapple_on=true;p._physics_process(.01);var strong=p.velocity.x
 ck("native rope acceleration increased (%.3f/%.3f)"%[pull,strong],pull>0 and absf(strong/pull-1.15)<.02)
 p.grapple_on=false;p.position=start;p.velocity=Vector3.ZERO
 # The actual player's _physics_process consumes realm_flow; freeze the source
 # fixture so the two independent motor updates have identical inputs.
 p.upgrades={};p.realm_flow=Vector2(3,0);p._physics_process(.1);p.realm_flow=Vector2(3,0);p._physics_process(.1);var drift=p.velocity.x
 p.position=start;p.velocity=Vector3.ZERO;p.upgrades={"storm_boots":true};p.realm_flow=Vector2(3,0);p._physics_process(.1);p.realm_flow=Vector2(3,0);p._physics_process(.1);var reduced=p.velocity.x
 ck("native motor flow reduces 35%% (%.3f/%.3f)"%[drift,reduced],absf(reduced/drift-.65)<.05)
 p.realm_flow=Vector2.ZERO
 # Explicit isolated rigid-body target, registered with the native ray.
 p.position=sky;p.velocity=Vector3.ZERO;aim(sky+Vector3(0,1,-20));await ticks(2)
 var cargo=RigidBody3D.new();cargo.freeze=true;cargo.add_to_group("manipulable")
 var col=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3.ONE;col.shape=box;cargo.add_child(col)
 root.add_child(cargo);cargo.global_position=p.camera.global_position-p.camera.global_basis.z*15.
 cargo.set_meta("extent",Vector3.ONE*.5);await ticks(2);aim(cargo.global_position)
 p.upgrades={};p.tether();var hold0:float=p.hold_distance;var real0=p.held==cargo;p.release(false)
 p.upgrades={"cargo_harness":true};p.tether();var hold1:float=p.hold_distance;var real1=p.held==cargo;p.release(false)
 ck("native ray acquisition cargo clearance 9.5 to 11.5 (%.3f/%.3f)"%[hold0,hold1],real0 and real1 and absf(hold0-9.5)<.001 and absf(hold1-11.5)<.001)
 cargo.queue_free();await process_frame
 # Native realm fixture at the actual generator, with live ray and interact.
 var site=Data.SECOND_REALMS[0]
 var gate=Data.gate_pos(site)
 p.position=gate+Vector3(0,.15,-3.8);p.velocity=Vector3.ZERO;await ticks(50)
 await f.realms._enter(site)
 ck("actual staged fortress realm fully built at canonical gate",f.realms.active and not f.realms.building_realm and f.realms.ORIGIN==gate)
 if not f.realms.active or f.realms.second_act.nodes.is_empty():quit(2);return
 var act=f.realms.second_act;var pt:Vector3=act.nodes[0].point
 p.position=Vector3(pt.x,pt.y-1.0,pt.z-2.4);p.velocity=Vector3.ZERO;aim(pt);await ticks(4)
 p.upgrades={};var baseline_prompt=f.realms.interaction()
 g._listen_witness();await ticks(1)
 ck("actual baseline generator action 55 seconds: "+baseline_prompt,baseline_prompt=="CHARGE GENERATOR" and act.done.has(0) and act.charge>54. and act.charge<=55.)
 # Explicit QA reset of this generator only, to compare identical live input.
 act.done.clear();act.charge=0.
 p.upgrades={"live_carrier":true};var prompt=f.realms.interaction()
 g._listen_witness();await ticks(1)
 ck("actual upgraded generator action 75 seconds: "+prompt,prompt=="CHARGE GENERATOR" and act.done.has(0) and act.charge>74. and act.charge<=75.)
 # Visible empty-space target exactly 4.7m forward (actual collision ray).
 var point=p.camera.global_position-p.camera.global_basis.z*4.7
 p.upgrades={};var before=f.realms._visible(point)
 p.upgrades={"rite_link":true};var after=f.realms._visible(point)
 ck("native 4.7m line-of-sight extension",not before and after)
 print("P24_TOOL_EFFECTS ",passed,"/",n)
 g.queue_free();await process_frame;await process_frame;quit(n-passed)
