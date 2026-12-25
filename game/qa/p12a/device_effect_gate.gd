extends SceneTree
const Map=preload("res://scripts/frontier_map.gd")
const Vault=preload("res://scripts/vault.gd")
var game:Node
var p:Node
var n:=0
var good:=0
func _initialize()->void:call_deferred("run")
func ck(s:String,v:bool)->void:
 n+=1
 if v:good+=1
 print(("PASS " if v else "FAIL ")+s)
func ticks(k:int)->void:
 for i in range(k):await physics_frame
func spin(body:RigidBody3D,upgrade:bool)->float:
 p.upgrades={"mass_coil":upgrade}
 var at=p.camera.global_position-p.camera.global_basis.z*4.2
 body.position=at;body.rotation=Vector3.ZERO;body.linear_velocity=Vector3.ZERO;body.angular_velocity=Vector3(0,3.,0)
 p.held=body;p.hold_distance=4.2;body.set_meta("held",true)
 await ticks(4)
 var speed=absf(body.angular_velocity.y)
 p.release(false);return speed
func run()->void:
 game=load("res://scenes/Main.tscn").instantiate();root.add_child(game);await process_frame
 game.start_game(false);await ticks(35);p=game.player
 # Explicit installed-effect fixtures, separately from actual purchase test.
 p.upgrades={};p.power_cooldown=1.0;await ticks(12)
 var standard=p.power_cooldown
 p.upgrades={"phase_battery":true};p.power_cooldown=1.0;await ticks(12)
 var upgraded=p.power_cooldown
 print("COOLDOWN ",standard," -> ",upgraded)
 ck("Phase Battery accelerates native cooldown by 20 percent",absf((1.-upgraded)/(1.-standard)-1.2)<.04)
 p.upgrades={};p.shear_heat=.8;await ticks(12)
 var heat0=p.shear_heat
 p.upgrades={"heat_sink":true};p.shear_heat=.8;await ticks(12)
 print("HEAT ",heat0," -> ",p.shear_heat)
 ck("Glass Radiator cools actual shear heat 35 percent faster",absf((.8-p.shear_heat)/(.8-heat0)-1.35)<.05)
 # Controlled fall uses native CharacterBody3D velocity, not superior jumps
 # or a teleported endpoint; compare same at-height fixture in Quay.
 p.position=Vector3(0,20,40);p.velocity=Vector3(0,-12,0);p.upgrades={};await ticks(3)
 var fast=p.velocity.y
 p.position=Vector3(0,20,40);p.velocity=Vector3(0,-12,0);p.upgrades={"airbrake":true};await ticks(3)
 ck("Skybrake caps actual downward movement speed",fast< -10.0 and absf(p.velocity.y+5.0)<.04)
 print("DESCENT ",fast," -> ",p.velocity.y)
 # Isolated solid RigidBody3D with the real hold loop. No changing mass or shape.
 p.position=Vector3(0,20,40);p.velocity=Vector3.ZERO;await ticks(2)
 var b=RigidBody3D.new();b.gravity_scale=0.;b.mass=5.;b.angular_damp_mode=RigidBody3D.DAMP_MODE_REPLACE;b.angular_damp=0.;b.linear_damp=0.
 b.collision_layer=0;b.collision_mask=0;b.add_to_group("manipulable");b.set_meta("extent",Vector3(.5,.5,.5))
 var col=CollisionShape3D.new();var shape=BoxShape3D.new();shape.size=Vector3(1.4,1.4,1.4);col.shape=shape;b.add_child(col);game.world.add_child(b);await ticks(2)
 var spin0=await spin(b,false);var spin1=await spin(b,true)
 print("CARGO SPIN ",spin0," -> ",spin1)
 ck("Mass Damper measurably reduces actual held-body spin",spin1<spin0-.03 and b.mass==5.)
 b.queue_free();await ticks(2)
 p.upgrades={};p.position=Vector3(66,1,80);p.velocity=Vector3.ZERO;await ticks(150)
 var f=game.world.frontiers
 ck("actual Frontier mode",f.active)
 var hp=f.hp
 f.take_damage(20,"ION SURGE");var base_loss=hp-f.hp
 f.hp=hp;p.upgrades={"weather_mesh":true};f.take_damage(20,"ION SURGE");var new_loss=hp-f.hp
 ck("Weather Mesh actual environmental damage is 75 percent",absf(new_loss/base_loss-.75)<.02)
 f.hp=hp;f.take_damage(20,"ENEMY HIT")
 ck("Weather Mesh does not reduce opponent damage",absf(hp-f.hp-20.)<.02)
 var q={}
 for d in Map.POIS:
  if not f.discovered.has(d.id):q=d;break
 if q.is_empty():quit(1);return
 var x=float(q.x)+12.2;var z=float(q.z)
 # Native condition reads actual profile, not fabricated signal or method return.
 p.position=Map.world_point(x,z,.1);p.velocity=Vector3.ZERO;p.upgrades={};await ticks(16)
 ck("ordinary discovery radius does not record 12m landmark",not f.discovered.has(q.id))
 p.upgrades={"survey_scope":true};await ticks(35)
 ck("Survey Scope records actual landmark from extended 15m radius",f.discovered.has(q.id) and f.profile.discovered.has(q.id))
 print("P12A_DEVICE_EFFECT_GATE ",good,"/",n)
 game.queue_free();await process_frame;await process_frame;quit(n-good)
