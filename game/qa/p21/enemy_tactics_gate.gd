extends SceneTree
## Deterministic fixture with actual imported actors, physics bodies, floor,
## native motors/attack loops and collider-based cover. Not a campaign run.
const Actor=preload("res://scripts/rift_actor.gd")
var checks:=0
var passed:=0
class PlayerBody extends CharacterBody3D:
 var hp:=1000.0
 var dead:=false
 var desire:=Vector3.ZERO
 var power_fx:Node
 func _ready()->void:
  collision_layer=2;collision_mask=1
  floor_snap_length=.3
  var c:=CollisionShape3D.new();var shape:=CapsuleShape3D.new()
  shape.height=1.8;shape.radius=.36;c.shape=shape;c.position.y=.9
  add_child(c)
 func _physics_process(dt:float)->void:
  velocity.x=desire.x;velocity.z=desire.z
  if not is_on_floor():velocity.y-=9.8*dt
  else:velocity.y=0.
  move_and_slide()
class Arena extends Node3D:
 var active:=true
 var world:Node3D
 var player:PlayerBody
 var hits:=0
 var falls:=0
 func _ready()->void:world=self
 func _bounds(node:Node3D,xf:Transform3D=Transform3D.IDENTITY)->AABB:
  var a:=AABB();var found:=false
  if node is MeshInstance3D and node.mesh:
   a=xf*node.get_aabb();found=true
  for child in node.get_children():
   if child is Node3D:
    var sub:=_bounds(child,xf*child.transform)
    if sub.size.length_squared()>.000001:
     if found:a=a.merge(sub)
     else:a=sub;found=true
  return a
 func target_for(_a:Node3D)->Node3D:return player
 func nearest_hostile(_a:Vector3)->Node3D:return null
 func patrol_target(a:Node3D)->Vector3:return a.home
 func fall_height(_a:Node3D)->float:return -8.0
 func actor_fell(_a:Node3D)->void:falls+=1
 func perform_attack(a:Node3D,target:Node3D)->void:
  if target==player:
   player.hp-=a.attack_damage;hits+=1

var a:CharacterBody3D
var f:Arena
var p:PlayerBody
func _initialize()->void:call_deferred("run")
func ck(name:String,ok:bool)->void:
 checks+=1
 if ok:passed+=1
 print(("PASS " if ok else "FAIL ")+name)
func ticks(n:int)->void:
 for _i in range(n):await physics_frame
func solid(at:Vector3,size:Vector3)->StaticBody3D:
 var o:=StaticBody3D.new();o.position=at;o.collision_layer=1
 var c:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=size;c.shape=sh
 o.add_child(c);f.add_child(o);return o
func setup(role:String,slug:String,distance:float,speed:float,reach:float,windup:float,damage:float)->void:
 if is_instance_valid(f):f.queue_free();await process_frame;await physics_frame
 f=Arena.new();root.add_child(f);solid(Vector3(0,-.25,0),Vector3(70,.5,70))
 p=PlayerBody.new();p.position=Vector3(0,.08,distance);f.add_child(p);f.player=p
 a=Actor.new();a.arena=f;a.faction="hostile";a.role=role;a.slug=slug;a.display_name=role+" fixture"
 a.position=Vector3(0,.08,0);a.stature=5.0 if role=="giant" else 2.6 if role=="beast" else 1.9
 a.width=2.55 if role=="giant" else 1.7 if role=="beast" else 1.05
 a.max_hp=400.0;a.speed=speed;a.reach=reach;a.windup_duration=windup;a.attack_damage=damage
 a.expedition=true;a.patrol_radius=0.0
 if role in ["sentinel","mage"]:a.attack_clip="1H_Ranged_Shoot"
 elif role=="giant":a.attack_clip="2H_Melee_Attack_Chop"
 f.add_child(a);await ticks(6)
func wait_state(wanted:String,limit:int)->bool:
 for _i in range(limit):
  if a.state==wanted:return true
  await physics_frame
 return false
func wait_attempt(n:int,limit:int)->bool:
 for _i in range(limit):
  if a.attack_attempts>=n:return true
  await physics_frame
 return false

func run()->void:
 # Sentinel commits a visible beam that no longer homes after the warning.
 await setup("sentinel","frontier-detail-black-humanoid-robot",7.0,3.5,9.,1.0,13.)
 ck("sentinel begins genuine windup",await wait_state("windup",70))
 var locked:Vector3=a.attack_direction
 var point:Vector3=a.attack_aim
 await ticks(12)
 ck("windup has visible warning and zero premature hit",a.telegraph_beam.visible and f.hits==0 and a.animation.is_playing())
 p.desire=Vector3(5.3,0,0);await ticks(30);p.desire=Vector3.ZERO
 ck("physical sidestep moves >=2m",p.position.x>2.0)
 ck("warning never homes toward sidestepping target",a.attack_direction.distance_to(locked)<.001 and a.attack_aim.distance_to(point)<.001)
 ck("committed beam misses the dodge",await wait_attempt(1,80) and f.hits==0 and a.attack_misses==1)
 ck("sentinel exposes recovery",a.state=="recover" and not a.telegraph_beam.visible)
 ck("stationary player is hit for authored value on next attack",await wait_attempt(2,155) and f.hits==1 and is_equal_approx(p.hp,987.0))
 print("SENTINEL ",a.attack_attempts," attempts, ",a.attack_misses," misses, damage ",1000.0-p.hp)
 # The rare deliberate suppression shot is a new ability, not a permanent
 # damage/HP/range stat boost. It attacks a stationary ranged player.
 await setup("sentinel","frontier-detail-black-humanoid-robot",14.,3.5,9.,1.,13.)
 ck("long-range pressure uses a separately telegraphed ability",await wait_state("windup",80) and a.suppression and a.attack_extent>=14.0 and a.reach==9.)
 await ticks(58)
 ck("suppression gives extra readable reaction time",a.state=="windup" and f.hits==0 and a.telegraph_beam.visible)
 ck("stationary player at 14m takes authored damage, not immunity",await wait_attempt(1,105) and f.hits==1 and is_equal_approx(p.hp,987.0) and a.suppression_shots==1)
 # A new real collider occludes the committed beam after its warning.
 await setup("sentinel","frontier-detail-black-humanoid-robot",7.,3.5,9.,1.,13.)
 ck("cover case enters windup",await wait_state("windup",70))
 solid(Vector3(0,1.5,3.5),Vector3(3,3,.6));await ticks(8)
 ck("line of sight actually blocked",not a._clear_line(p))
 ck("cover cancels real damage",await wait_attempt(1,100) and f.hits==0 and a.attack_misses==1)
 # Raider has lateral converging flank motion rather than identical straight chase.
 await setup("raider","rift-Skeleton_Rogue",8.,4.4,2.,.55,16.)
 var start:Vector3=a.position
 await ticks(50)
 ck("raider approaches using converging flank",a.tactic=="FLANK" and absf(a.position.x-start.x)>.20 and a.position.z-start.z>1.4)
 ck("grounded actual locomotion, matching cadence finite",a.is_on_floor() and is_finite(a.animation.speed_scale) and a.moving_speed>.6)
 print("RAIDER movement ",a.position-start," speed ",a.moving_speed)
 # A real wall forces a different local path; sample actual capsule travel.
 await setup("raider","rift-Skeleton_Rogue",8.,4.4,2.,.55,16.)
 solid(Vector3(0,1.0,2.8),Vector3(2.2,2.0,.8))
 var farthest_z:=0.0
 var largest_x:=0.0
 var crossed_solid:=false
 for _i in range(160):
  await physics_frame
  farthest_z=maxf(farthest_z,a.position.z);largest_x=maxf(largest_x,absf(a.position.x))
  if absf(a.position.x)<1.05 and absf(a.position.z-2.8)<.36:crossed_solid=true
 print("RAIDER cover bypass x ",largest_x," z ",farthest_z," contact-invalid ",crossed_solid)
 ck("obstacle path goes around physical wall without center penetration",largest_x>1.4 and farthest_z>4.0 and not crossed_solid)
 # Mage gives ground once, then actually casts; no infinite retreat.
 await setup("mage","rift-Skeleton_Mage",3.,2.5,9.5,1.14,18.)
 await ticks(20)
 print("MAGE stand-off ",p.position.distance_to(a.position)," tactic ",a.tactic)
 ck("mage creates measurable stand-off",a.tactic=="REPOSITION" and p.position.distance_to(a.position)>3.35)
 ck("mage still commits real attack",await wait_attempt(1,150) and f.hits==1 and is_equal_approx(p.hp,982.0))
 # Heavy titan windup sector and recovery; shield break stays a distinct state.
 await setup("giant","frontier-detail-fantasy-giant-with-club",4.,2.25,5.3,1.45,34.)
 ck("giant uses front sector attack instead of ranged beam",await wait_state("windup",80) and a.telegraph.visible and not a.telegraph_beam.visible)
 p.desire=Vector3(5.5,0,0);await ticks(75);p.desire=Vector3.ZERO
 ck("giant misses player outside committed sector/range",await wait_attempt(1,105) and f.hits==0 and a.attack_misses==1)
 ck("giant has longer punish window",a.state=="recover" and a.timer>.9)
 var hp0:float=a.hp;var gd0:float=a.guard
 a.receive_hit(20.,Vector3.ZERO,true)
 ck("giant guard reduces before health",a.guard<gd0 and a.hp==hp0)
 # Beast actual physical lunge, no turn toward a dodging target after commitment.
 await setup("beast","rift-detail-minotaur-creature",7.5,4.15,2.8,.72,22.)
 ck("old encounter uses existing dedicated walk & brace rig",a.slug=="rift-detail-minotaur-creature" and a.rendered_slug=="frontier-detail-minotaur-creature" and a.animation.has_animation("Charge_Prepare") and a.animation.has_animation("Walking_A"))
 ck("beast brace is visible with its actual crouch clip",await wait_state("charge_prepare",70) and a.telegraph_beam.visible and a.current_clip=="Charge_Prepare")
 var charge_axis:Vector3=a.charge_direction;start=a.position
 p.desire=Vector3(5.4,0,0);await ticks(55);p.desire=Vector3.ZERO
 ck("beast commits physical lunge",a.charge_events>=1 and a.position.z-start.z>1.0)
 ck("beast charge doesn't home",a.charge_direction.distance_to(charge_axis)<.001 and absf(a.position.x-start.x)<.6)
 ck("sidestep avoids beast contact",await wait_attempt(1,100) and f.hits==0 and a.attack_misses==1)
 print("BEAST movement ",a.position-start," charge events ",a.charge_events)
 # Repeated tiny damage remains real but cannot indefinitely reset stagger.
 await setup("sentinel","frontier-detail-black-humanoid-robot",7.,3.5,9.,1.,13.)
 var initial:float=a.guard+a.hp
 var attack_kept:=false
 for _i in range(24):
  a.receive_hit(1.0,Vector3.ZERO,true);await ticks(4)
  if a.state=="windup":attack_kept=true
 ck("all repeated damage is applied",is_equal_approx(a.guard+a.hp,initial-24.0))
 ck("stagger cooldown permits active counter windup",attack_kept)
 print("P21_ENEMY_TACTICS ",passed,"/",checks," fixture; native actor motor and collider checks")
 if is_instance_valid(f):f.queue_free();await process_frame;await process_frame
 quit(checks-passed)
