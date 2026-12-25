extends SceneTree
const Data=preload("res://scripts/chronology_data.gd")
const Land=preload("res://scripts/chronology_landscape.gd")
var g:Node
var p:Node
var f:Node
var r:Node
var count:=0
var pass_count:=0
func _initialize()->void:call_deferred("run")
func ck(s:String,v:bool)->void:
 count+=1
 if v:pass_count+=1
 print(("PASS " if v else "FAIL ")+s)
func ticks(k:int)->void:
 for i in range(k):await physics_frame
func put(a:Node,x:float,z:float)->void:
 a.position=Vector3(2000+x,Land.height("tide",x,z)+.07,z)
 a.velocity=Vector3.ZERO
func run()->void:
 g=load("res://scenes/Main.tscn").instantiate();root.add_child(g);await process_frame;g.start_game(false);await ticks(30);p=g.player;f=g.world.frontiers;r=f.realms
 p.position=Vector3(66,1,80);await ticks(170)
 for d in Data.LEGACY_REALMS:
  for id in d.req:f.profile.complete_anomaly(id,false)
  f.profile.complete_realm(d.id,false)
 r.dressing.request("tide")
 for i in range(500):
  r.dressing.poll()
  if r.dressing.ready("tide"):break
  await process_frame
 r._enter(Data.get_realm("tide"));await ticks(20)
 var a=r.population.members.sentry
 var b=r.population.members.scrapper
 var cv=r.population.court_cover
 ck("real site cover has collision mesh",cv is StaticBody3D and cv.get_child_count()>=2)
 # Explicit geometry fixtures; freeze actor movement temporarily to isolate
 # actual physics ray intersection, not fake the hit test.
 a.set_physics_process(false);b.set_physics_process(false)
 put(a,-27.6,16.4);put(p,-32.1,16.4);await ticks(5)
 var hp=f.hp
 var q=PhysicsRayQueryParameters3D.create(a.position+Vector3.UP*a.stature*.63,p.position+Vector3.UP*.9,1,[p.get_rid(),a.get_rid()])
 var hit=g.world.get_world_3d().direct_space_state.intersect_ray(q)
 print("COVER_RAY ",hit.get("collider")," a=",a.position," p=",p.position)
 ck("real collider blocks direct ray from sentry",not hit.is_empty() and hit.collider==cv and not a._clear_line(p))
 r.perform_attack(a,p)
 ck("attack method does not bypass occlusion",absf(f.hp-hp)<.001)
 var hp0=a.hp+a.guard
 var n=g.world.damage_wave(p.position+Vector3.UP*.9,8.,1.0)
 ck("native area wave does not hit across physical cover",a.hp+a.guard==hp0)
 var knock=a.knock;r.vortex_pull(p.position+Vector3.UP*.9,8.,.5)
 ck("vortex does not pull through local cover",a.knock==knock)
 # Move fixture within open side of native court. No shared global
 # cooldown: one foe's valid attack cannot suppress another's.
 put(p,-23.,15.0);put(a,-26.,15.);put(b,-23.,17.1);await ticks(6)
 hp=f.hp
 var hits=r.local_attacks
 ck("two attackers have distinct valid LOS",a._clear_line(p) and b._clear_line(p))
 r.perform_attack(a,p);r.perform_attack(b,p)
 ck("both distinct actors deal damage in same frame",r.local_attacks==hits+2 and absf(hp-f.hp-a.attack_damage-b.attack_damage)<.02)
 hp=f.hp;r.perform_attack(a,p)
 ck("same attacker cooldown rejects immediate repeated hit",f.hp==hp)
 put(p,0.,4.);await ticks(4)
 ck("local patrol cannot target unconnected main route",r.target_for(a)==null and r.target_for(b)==null)
 # Tide station alternative cannot activate while locks are closed. After
 # both fixture mechanisms restored, actual aiming/activation pacifies.
 r.population.station_selected=true;r.population.interact()
 ck("hydraulic contract rejects override before mechanism ready",not r.population.resolved())
 r.extension.complete(0);r.extension.complete(1);await ticks(4)
 r.population.station_selected=true;r.population.interact()
 ck("restore both physical locks then override pacifies local automata",r.population.pacified and a.faction=="civilian" and b.faction=="civilian")
 # Test tool effects through actual current and wind physics (separate
 # from earned-route contract test). Existing save guards tested there.
 f.profile.grant_realm_tool("sounding_coil",false)
 put(p,0.,31.);await ticks(5)
 ck("coil reduces actual current impulse to 35 percent",absf(p.realm_flow.x-.8575)<.02)
 r._leave(true);await ticks(5)
 ck("return resets physically modeled environmental drift",p.realm_flow==Vector2.ZERO)
 print("P11B_COVER_GATE ",pass_count,"/",count," wave_count=",n)
 g.queue_free();await process_frame;await process_frame;quit(count-pass_count)
