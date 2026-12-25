extends Node3D
## Free-roam encounter and rewards director; no wave progression or spawn farming.
const Arch=preload("res://scripts/frontier_architecture.gd")
const Map=preload("res://scripts/frontier_map.gd")
const Enc=preload("res://scripts/frontier_encounters.gd")
const RelicArt=preload("res://scripts/frontier_relic_art.gd")
const Actor=preload("res://scripts/rift_actor.gd")
var frontier:Node
var world:Node3D
var player:CharacterBody3D
var actors:Dictionary={}
var snapshots:Dictionary={}
var pickups:Dictionary={}
var witnesses:Dictionary={}
var active:=false
var scout:CharacterBody3D
var scout_hp:=105.0
var warden:CharacterBody3D
var warden_hp:=205.0
var warden_hits:=0
var notice:=""
var interact_id:=""
var interact_kind:=""
var warm:Dictionary={}
var resources:Dictionary={}
var started:=false
var load_plan:Dictionary={}
var load_failures:Dictionary={}
var max_warm_us:=0
var cache_last_near:Dictionary={}
var peak_resident_models:=0
var evicted_models:=0
var clock:=0.0
var player_hits:=0
var hostile_hits:=0
var ally_hits:=0
var kills:=0
var spawn_count:=0
var unload_count:=0
var max_actors:=0
var hit_cooldown:=0.0
var retry:Dictionary={}
signal information(text:String)
func setup(f:Node)->void:
 frontier=f;world=f.world;player=f.player
func _process(_dt:float)->void:
 if not started and player.position.x>10:
  started=true
  # Prioritize early-zone witnesses and guardians. Avoid flooding the import
  # worker pool with every rig before the player reaches the gate.
  for d in Enc.WITNESSES+Enc.DEFS:
   var slug=String(d.slug)
   if not load_plan.has(slug):load_plan[slug]=int(d.region)
   else:load_plan[slug]=mini(load_plan[slug],int(d.region))
 if not started:return
 var begin=Time.get_ticks_usec()
 for slug in warm.keys():
  var path="res://assets/models/"+slug+".glb"
  var state=ResourceLoader.load_threaded_get_status(path)
  if state==ResourceLoader.THREAD_LOAD_LOADED:
   resources[slug]=ResourceLoader.load_threaded_get(path);warm.erase(slug);break
  elif state==ResourceLoader.THREAD_LOAD_FAILED or state==ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
   load_failures[slug]=true;warm.erase(slug);push_error("Frontier actor asset unavailable: "+slug);break
 # Prefetch actual neighboring encounters, not every rig across 480 m.
 # Cross-zone companions are always retained. Hysteresis avoids boundary thrash.
 var wanted:Dictionary={}
 var pp=player.position
 for d in Enc.WITNESSES+Enc.DEFS:
  var dist=_flat(pp,Map.world_point(d.x,d.z))
  if dist<115.0:
   var slug=String(d.slug);wanted[slug]=minf(float(wanted.get(slug,INF)),dist)
  if dist<152.0:cache_last_near[String(d.slug)]=clock
 if frontier.profile.scout_active:wanted["frontier-detail-black-humanoid-robot"]=0.0
 if frontier.profile.warden_active:wanted["frontier-detail-minotaur-creature"]=0.0
 for slug in wanted:cache_last_near[slug]=clock
 for slug in resources.keys():
  if not wanted.has(slug) and clock-float(cache_last_near.get(slug,-1000.0))>8.0:
   resources.erase(slug);evicted_models+=1
 if warm.size()<2:
  var best=""
  var best_dist=INF
  for slug in wanted:
   if resources.has(slug) or warm.has(slug) or load_failures.has(slug):continue
   if float(wanted[slug])<best_dist:best=slug;best_dist=float(wanted[slug])
  if not best.is_empty():
   var path="res://assets/models/"+best+".glb"
   if ResourceLoader.load_threaded_request(path,"PackedScene",false)==OK:warm[best]=true
   else:load_failures[best]=true;push_error("Frontier actor preload request failed: "+best)
 peak_resident_models=maxi(peak_resident_models,resources.size())
 max_warm_us=maxi(max_warm_us,Time.get_ticks_usec()-begin)
func _exit_tree()->void:
 # Finish outstanding native ResourceLoader requests before releasing the director.
 # Short QA sessions can end while remote-region models are still importing.
 for slug in warm.keys():
  var path="res://assets/models/"+slug+".glb"
  if ResourceLoader.load_threaded_get_status(path) in [ResourceLoader.THREAD_LOAD_IN_PROGRESS,ResourceLoader.THREAD_LOAD_LOADED]:
   ResourceLoader.load_threaded_get(path)
 warm.clear()
 resources.clear()
func _flat(a:Vector3,b:Vector3)->float:return Vector2(a.x-b.x,a.z-b.z).length()
func _physics_process(dt:float)->void:
 active=frontier.active and not frontier.realms.active
 clock+=dt;hit_cooldown=maxf(0,hit_cooldown-dt)
 var pp=player.global_position
 for id in actors.keys():
  var a=actors[id]
  if not is_instance_valid(a):actors.erase(id);continue
  if a.dead:continue
  if not active or _flat(pp,a.global_position)>52 or not frontier.chunk_roots.has(Map.tile_at(a.global_position)):
   _retire(id,a)
 for id in pickups.keys():
  var p=pickups[id]
  if not is_instance_valid(p):pickups.erase(id);continue
  if not active or _flat(pp,p.position)>55 or frontier.profile.status(id)!="pending":
   p.queue_free();pickups.erase(id)
 for id in witnesses.keys():
  var witness=witnesses[id]
  if not is_instance_valid(witness):witnesses.erase(id);continue
  if not active or _flat(pp,witness.position)>48 or not frontier.chunk_roots.has(Map.tile_at(witness.position)):
   witness.queue_free();witnesses.erase(id)
 if not active:
  _dismiss_scout();_dismiss_warden();return
 for d in Enc.WITNESSES:
  if witnesses.has(d.id) or not resources.has(d.slug):continue
  var home=Map.world_point(d.x,d.z)
  if _flat(pp,home)>26 or _flat(pp,home)<4:continue
  var pos=_spawn_point(home,d)
  if pos.is_finite():
   witnesses[d.id]=_spawn(d,pos,"civilian");break
 for d in Enc.DEFS:
  var id=String(d.id);var home=Map.world_point(d.x,d.z)
  if frontier.profile.status(id)=="pending":
   var point:Vector3=frontier.profile.encounters[id].point
   if not pickups.has(id) and _flat(pp,point)<45 and frontier.chunk_roots.has(Map.tile_at(point)):_pickup(d,point)
  elif frontier.profile.status(id).is_empty() and not actors.has(id) and _flat(pp,home)<36 and _flat(pp,home)>7 and clock>=float(retry.get(id,0.0)):
   if resources.has(d.slug):
    var pos=_spawn_point(home,d)
    if pos.is_finite():
     _spawn(d,pos,"hostile");break
    retry[id]=clock+1.0
 max_actors=maxi(max_actors,actors.size())
 if frontier.profile.scout_active and not is_instance_valid(scout) and resources.has("frontier-detail-black-humanoid-robot"):
  var at=_spawn_point(pp+Vector3(3,0,2),Enc.DEFS[0])
  if at.is_finite():
   scout=_spawn(Enc.DEFS[0],at,"ally");scout.hp=maxf(1,scout_hp);scout._label()
 elif not frontier.profile.scout_active:_dismiss_scout()
 if is_instance_valid(scout):scout.attack_damage=(24.0 if frontier.profile.owned("root_oracle") else 16.0)*(1.15 if player.upgrades.get("warden_crest",false) else 1.0)
 if is_instance_valid(scout) and (_flat(pp,scout.position)>48 or not frontier.chunk_roots.has(Map.tile_at(scout.position))):_dismiss_scout()
 if frontier.profile.warden_active and not is_instance_valid(warden) and resources.has("frontier-detail-minotaur-creature"):
  var def=Enc.get_def("veil_hunter")
  var at=_spawn_point(pp+Vector3(3.8,0,2.8),def)
  if at.is_finite():
   warden=_spawn(def,at,"ally");warden.hp=maxf(1.0,warden_hp);warden._label()
 elif not frontier.profile.warden_active:_dismiss_warden()
 if is_instance_valid(warden):warden.attack_damage=31.0*(1.15 if player.upgrades.get("warden_crest",false) else 1.0)
 if is_instance_valid(warden) and (_flat(pp,warden.position)>48 or not frontier.chunk_roots.has(Map.tile_at(warden.position))):_dismiss_warden()
func _spawn_point(home:Vector3,d:Dictionary)->Vector3:
 for off in [Vector2.ZERO,Vector2(2,0),Vector2(-2,0),Vector2(0,2),Vector2(0,-2),Vector2(4,3),Vector2(-4,-3)]:
  var pos=Map.world_point(home.x+off.x,home.z+off.y,.12)
  if not Map.contains(pos.x,pos.z) or not frontier.chunk_roots.has(Map.tile_at(pos)):continue
  var chunk=frontier.chunk_roots[Map.tile_at(pos)]
  # After random prop collision is published, open authored encounter
  # clearings need not wait for unrelated ornamental props or distant texture
  # loading. Near any actual landmark/structure retain the stricter full gate.
  if not chunk.complete:
   if chunk.stage<3 or Arch.reserve(pos.x,pos.z):continue
   var near_structure=false
   for poi in Map.POIS:
    if Vector2(pos.x-float(poi.x),pos.z-float(poi.z)).length()<12.0:near_structure=true;break
   if near_structure:continue
  var state=get_world_3d().direct_space_state
  var ray=PhysicsRayQueryParameters3D.create(pos+Vector3.UP*3,pos-Vector3.UP*3,1,[player.get_rid()])
  var hit=state.intersect_ray(ray)
  if hit.is_empty() or absf(hit.position.y-pos.y)>.45:continue
  var q=PhysicsShapeQueryParameters3D.new();var shape=CapsuleShape3D.new();shape.height=d.height;shape.radius=minf(d.width*.36,d.height*.43);q.shape=shape
  q.transform=Transform3D(Basis.IDENTITY,hit.position+Vector3.UP*(d.height*.5+.25));q.collision_mask=3
  if state.intersect_shape(q,1).is_empty():return hit.position+Vector3.UP*.12
 return Vector3.INF
func _spawn(d:Dictionary,pos:Vector3,side:String)->CharacterBody3D:
 var a=Actor.new();a.arena=self;a.expedition=true;a.expedition_id=d.id;a.faction=side;a.role=d.role;a.slug=d.slug
 a.display_name=d.name if side!="ally" else "VEIL WARDEN" if d.id=="veil_hunter" else "BONDED NULL SCOUT"
 a.position=pos;a.stature=d.height;a.width=d.width;a.max_hp=d.hp;a.speed=d.speed;a.reach=d.reach;a.attack_damage=d.damage;a.windup_duration=d.windup;a.patrol_radius=d.radius
 if a.role in ["sentinel","mage"]:a.attack_clip="1H_Ranged_Shoot"
 if a.role=="giant":a.attack_clip="2H_Melee_Attack_Chop"
 if side=="ally":
  if d.id=="veil_hunter":a.max_hp=205.0;a.speed=7.4;a.attack_damage=31.0;a.stature=2.6
  else:a.speed=8.5;a.attack_damage=24.0 if frontier.profile.owned("root_oracle") else 16.0
  if player.upgrades.get("warden_crest",false):a.attack_damage*=1.15
 add_child(a)
 a.defeated.connect(_defeated)
 if side=="hostile":
  actors[d.id]=a;spawn_count+=1
  if snapshots.has(d.id):
   a.hp=snapshots[d.id].hp;a.guard=snapshots[d.id].guard;a._label()
 return a
func _retire(id:String,a:CharacterBody3D)->void:
 if player.held_actor==a:player.release(false)
 snapshots[id]={"hp":a.hp,"guard":a.guard};a.queue_free();actors.erase(id);unload_count+=1
func _dismiss_scout()->void:
 if is_instance_valid(scout):scout_hp=scout.hp;scout.queue_free();scout=null
func _dismiss_warden()->void:
 if is_instance_valid(warden):warden_hp=warden.hp;warden.queue_free();warden=null
func active_companion()->CharacterBody3D:
 return warden if is_instance_valid(warden) else scout
func fall_height(a:CharacterBody3D)->float:
 return Map.height(a.position.x,a.position.z)-6 if Map.contains(a.position.x,a.position.z) else -4.0
func actor_fell(a:CharacterBody3D)->void:
 if a.faction=="ally":
  if a==warden:_dismiss_warden()
  else:_dismiss_scout()
 elif a.faction=="civilian":witnesses.erase(a.expedition_id);a.queue_free()
 else:
  retry[a.expedition_id]=clock+4;_retire(a.expedition_id,a)
func patrol_target(a:CharacterBody3D)->Vector3:
 if a.faction=="ally":
  return player.global_position+player.global_basis.x*(2.35 if a.role=="beast" else 1.9)+player.global_basis.z*2.6
 if _flat(a.position,a.patrol_center)>a.return_radius:return a.patrol_center
 # Discrete watch posts, with role-specific pacing and deterministic heading.
 # A patrol need not constantly circle. This also gives the player time to
 # read its silhouette and choose an approach.
 var interval:=5.0 if a.role=="sentinel" else 6.7 if a.role=="giant" else 3.8
 var step:=floori(a.patrol_phase/interval)%4
 var d=Enc.get_def(a.expedition_id)
 var heading:=float(d.get("x",0.0))*.08+float(step)*PI*.5
 var radius:float=a.patrol_radius*(.72 if a.role=="sentinel" else .9)
 return a.patrol_center+Vector3(cos(heading)*radius,0,sin(heading)*radius)
func nearest_hostile(from:Vector3)->CharacterBody3D:
 var best:CharacterBody3D;var dist=INF
 for a in actors.values():
  if not is_instance_valid(a) or a.dead:continue
  var dd=_flat(a.position,from)
  if dd<dist:best=a;dist=dd
 return best
func target_for(a:CharacterBody3D)->Node3D:
 if not active:return null
 if a.faction=="ally":
  if _flat(a.position,player.position)>(17 if a.role=="beast" else 12):return null
  var foe=nearest_hostile(a.position)
  return foe if is_instance_valid(foe) and _flat(a.position,foe.position)<(19 if a.role=="beast" else 13) else null
 if _flat(a.position,a.patrol_center)>a.return_radius:return null
 var range0=17.0 if a.role=="giant" else 13.0 if a.role=="beast" else 15.0
 if a.state in ["chase","windup","charge_prepare","charge_dash","recover","stagger"]:range0+=5
 var companion=active_companion()
 if is_instance_valid(companion) and _flat(a.position,companion.position)<range0 and _flat(a.position,companion.position)<_flat(a.position,player.position)*.8 and a._clear_line(companion):return companion
 if _flat(a.position,player.position)<range0 and (a._clear_line(player) or a.state=="chase"):return player
 return null
func perform_attack(a:CharacterBody3D,target:Node3D)->void:
 if not active or not is_instance_valid(target):return
 var direction=(target.position-a.position).normalized()
 var color=Color(.2,.76,1) if a.role=="sentinel" else Color(.76,.38,1) if a.role=="mage" else Color(1,.46,.17)
 if a.role in ["sentinel","mage"]:player.power_fx.beam(a.position+Vector3.UP*a.stature*.7,target.position+Vector3.UP*.9,color,.08)
 else:player.power_fx.burst(a.position+Vector3.UP*.5,color,6.0 if a.role=="giant" else 2.5,25 if a.role=="giant" else 14)
 if target==player and hit_cooldown<=0:
  hit_cooldown=.35;hostile_hits+=1
  frontier.take_damage(a.attack_damage*(.90 if frontier.profile.owned("crown_shade") else 1.0),a.display_name)
  player.velocity+=direction*2.2
 elif target!=player and target.receive_hit(a.attack_damage,direction*3,false):
  if a.faction=="ally":
   ally_hits+=1
   if a==warden:warden_hits+=1
func player_damage(a:Node,amount:float,force:Vector3)->bool:
 if not active or not is_instance_valid(a) or a.arena!=self or a.faction!="hostile" or a.dead:return false
 if a.receive_hit(amount*34*(1.1 if frontier.profile.owned("crown_oracle") else 1.0)*(1.08 if frontier.profile.anomalies.has("echo_silo") else 1.0)*(1.15 if frontier.profile.realm_rewards.has("clockwork") else 1.0)*(1.10 if frontier.profile.concord=="free" else 1.0)*(1.10 if frontier.profile.realm_rewards.has("embervault") else 1.0),force,true):player_hits+=1;return true
 return false
func _visible(from:Vector3,to:Vector3,exclude:Array[RID])->bool:
 return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from,to,1,exclude)).is_empty()
func wave_damage(center:Vector3,radius:float,amount:float)->int:
 if not active:return 0
 var count=0
 for a in actors.values():
  if not is_instance_valid(a) or a.dead:continue
  var dest=a.position+Vector3.UP*a.stature*.5
  var off=dest-center
  if off.length()<radius and _visible(center,dest,[player.get_rid(),a.get_rid()]):
   if player_damage(a,amount*(1.0-off.length()/radius*.45),off.normalized()*9+Vector3.UP*2):count+=1
 return count
func vortex_pull(center:Vector3,radius:float,dt:float)->void:
 if not active:return
 for a in actors.values():
  if not is_instance_valid(a) or a.dead or a.grabbed:continue
  var off=center-a.position
  if off.length()<radius and off.length()>.4:
   a.knock=(a.knock+off.normalized()*20*dt*(.35 if a.role=="giant" else 1.0)).limit_length(10)
func _defeated(a:CharacterBody3D)->void:
 if a.faction=="ally":
  if a==warden:
   warden=null;warden_hp=205.0;frontier.profile.warden_active=false
   information.emit("WARDEN WITHDREW / RETURN TO SHRINE")
  else:
   scout=null;scout_hp=105.0;frontier.profile.scout_active=false
   information.emit("SCOUT DISABLED / RECOVER AT SWITCHYARD")
  if frontier.persistent:frontier.profile.persist()
  return
 var id=a.expedition_id
 if frontier.hp<=0:
  actors.erase(id);snapshots.erase(id);retry[id]=clock+8;return
 var pos=a.position
 if not Map.contains(pos.x,pos.z):pos=a.patrol_center
 pos=_loot_point(pos,a.patrol_center)
 if frontier.profile.defeat(id,pos,frontier.persistent):
  kills+=1;information.emit("RELIC REVEALED  /  "+str(Enc.get_def(id).loot))
 else:
  retry[id]=clock+8;information.emit("RELIC SAVE FAILED / ENCOUNTER CAN BE RETRIED")
 actors.erase(id);snapshots.erase(id)
func _loot_point(at:Vector3,home:Vector3)->Vector3:
 for center in [at,home]:
  for off in [Vector2.ZERO,Vector2(1.2,0),Vector2(-1.2,0),Vector2(0,1.2),Vector2(0,-1.2),Vector2(2.5,1.5),Vector2(-2.5,-1.5)]:
   var p=Map.world_point(center.x+off.x,center.z+off.y,.6)
   if not Map.contains(p.x,p.z) or not frontier.chunk_roots.has(Map.tile_at(p)):continue
   var q=PhysicsShapeQueryParameters3D.new();var sh=SphereShape3D.new();sh.radius=.48;q.shape=sh;q.transform=Transform3D(Basis.IDENTITY,p);q.collision_mask=1;q.exclude=[player.get_rid()]
   if get_world_3d().direct_space_state.intersect_shape(q,1).is_empty():return p
 return Map.world_point(home.x,home.z,.6)
func _pickup(d:Dictionary,pos:Vector3)->void:
 var node=Node3D.new();node.name="Relic_"+str(d.id);node.position=pos;add_child(node)
 var idx=Enc.DEFS.find(d)
 var m=RelicArt.create(idx);node.add_child(m)
 var mat=world._mat(RelicArt.PALETTES[idx],.24,.58,1.5)
 var base=MeshInstance3D.new();var ring=TorusMesh.new();ring.inner_radius=.55;ring.outer_radius=.72;ring.rings=24;ring.ring_segments=6;base.mesh=ring;base.material_override=mat;base.position.y=-.46;node.add_child(base)
 var label=Label3D.new();label.text=str(d.loot)+"\n"+str(d.effect);label.font_size=24;label.pixel_size=.008;label.outline_size=7;label.billboard=BaseMaterial3D.BILLBOARD_ENABLED;label.position.y=1.05;label.modulate=Map.REGIONS[d.region].color;label.visibility_range_end=16;node.add_child(label)
 var t=node.create_tween().set_loops();t.tween_property(m,"rotation:y",TAU,3.0).from(0.0)
 pickups[d.id]=node
func interaction()->String:
 interact_id="";interact_kind=""
 if not active:return ""
 var cam=player.camera
 var best=4.2
 for id in pickups:
  var p=pickups[id]
  if not is_instance_valid(p):continue
  var point=p.position+Vector3.UP*.2
  var d=cam.global_position.distance_to(point)
  if d<best and (-cam.global_basis.z).dot((point-cam.global_position).normalized())>.48 and _visible(cam.global_position,point,[player.get_rid()]):
   best=d;interact_id=id;interact_kind="claim"
 if not interact_id.is_empty():return "CLAIM RELIC"
 for id in witnesses:
  var witness=witnesses[id]
  if not is_instance_valid(witness):continue
  var pos=witness.position+Vector3.UP*witness.stature*.6
  var dist=cam.global_position.distance_to(pos)
  if dist<best and (-cam.global_basis.z).dot((pos-cam.global_position).normalized())>.45 and _visible(cam.global_position,pos,[player.get_rid(),witness.get_rid()]):
   best=dist;interact_id=id;interact_kind="witness"
 if interact_kind=="witness":return "SPEAK"
 var concord_action=frontier.concord.interaction()
 if not concord_action.is_empty():interact_kind="concord";return concord_action
 var gate_action=frontier.realms.interaction()
 if not gate_action.is_empty():interact_kind="chronology";return gate_action
 var anomaly_action=frontier.anomalies.interaction()
 if not anomaly_action.is_empty():interact_kind="anomaly";return anomaly_action
 var southline_action=frontier.southline.interaction()
 if not southline_action.is_empty():interact_kind="southline";return southline_action
 var mission_action=frontier.mission.interaction()
 if not mission_action.is_empty():interact_kind="mission";return mission_action
 var station=Map.world_point(108,80,1.0)
 var shrine=Map.world_point(334.0,43.0,1.0)
 if _flat(player.position,shrine)<4.0:
  if frontier.profile.status("veil_hunter")=="claimed" and frontier.profile.owned("root_oracle"):interact_kind="bond_warden";return "BOND WARDEN"
  if frontier.profile.status("veil_hunter")=="bonded":interact_kind="toggle_warden";return "RECALL WARDEN" if frontier.profile.warden_active else "CALL WARDEN"
  if frontier.profile.status("veil_hunter")=="claimed":interact_kind="warden_hint";return "BOND REQUIREMENTS"
 if _flat(player.position,station)<4.0:
  if frontier.profile.status("null_scout")=="claimed" and frontier.profile.owned("arc_keeper"):interact_kind="bond";return "BOND SCOUT"
  if frontier.profile.status("null_scout")=="bonded":interact_kind="toggle";return "RECALL SCOUT" if frontier.profile.scout_active else "CALL SCOUT"
  if frontier.profile.status("null_scout")=="claimed":interact_kind="hint";return "BOND REQUIREMENTS"
 return ""
func interact()->bool:
 if interaction().is_empty():return false
 match interact_kind:
  "concord":return frontier.concord.interact()
  "chronology":return frontier.realms.interact()
  "anomaly":return frontier.anomalies.interact()
  "mission":return frontier.mission.interact()
  "southline":return frontier.southline.interact()
  "claim":
   var d=Enc.get_def(interact_id)
   if frontier.profile.claim(interact_id,frontier.persistent):information.emit("ACQUIRED  /  "+str(d.loot)+" • "+str(d.effect))
   else:information.emit("RELIC NOT SAVED")
  "bond":
   if frontier.profile.bond(frontier.persistent):information.emit("SCOUT BONDED / FOLLOW & ASSIST")
  "toggle":
   if frontier.profile.toggle_scout(frontier.persistent):information.emit("SCOUT CALLED" if frontier.profile.scout_active else "SCOUT RECALLED")
  "bond_warden":
   if frontier.profile.bond_warden(frontier.persistent):information.emit("VEIL WARDEN BONDED / MELEE GUARDIAN")
  "toggle_warden":
   if frontier.profile.toggle_warden(frontier.persistent):information.emit("WARDEN CALLED" if frontier.profile.warden_active else "WARDEN RECALLED")
  "warden_hint":information.emit("WARDEN BOND REQUIRES LIVING RUNE FROM ROOT ORACLE")
  "hint":information.emit("BOND REQUIRES ARC INSULATOR FROM ARC KEEPER")
  "witness":
   for d in Enc.WITNESSES:
    if d.id==interact_id:frontier.witness_spoke.emit(d.name,d.dialogue);break
 return true
