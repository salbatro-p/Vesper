extends RefCounted
## Three indispensable Chapter II echoes. Shared seam/physics, distinct player
## mechanics: carry a timed electrical relay, physically cross living arches,
## and defeat independent oath keepers before reclaiming their seals.
const Data=preload("res://scripts/chronology_data.gd")
const Land=preload("res://scripts/chronology_landscape.gd")
var r:Node3D
var nodes:Array[Dictionary]=[]
var done:Dictionary={}
var guards:Dictionary={}
var defeated:Dictionary={}
var selected:=-1
var receiver:Node3D
var receiver_point:=Vector3.ZERO
var receiver_label:Label3D
var charge:=0.0
var crossing_previous:=Vector3.ZERO
var initial_tick:=true
var reset_count:=0
var hazard_cd:=0.0
var glow:Material
var dark:Material
var success:Material
var warning_nodes:Array=[]
var monument_records:Array[Dictionary]=[]
const Monuments=preload("res://scripts/chronology_monuments.gd")
const SITE_STORY={
 "stormworks":["Nerev's first array lit homes without a central king. The charge was public property.","The second bridge linked two nations separated by a perpetual storm. They chose mutual dependence.","The thunder engine was designed to power evacuation, not war. Take its core back to the living world."],
 "silva":["The seed arch preserves a route rather than a map. The nomads never owned the forest they traveled.","The rain choir carved no names in stone: a living chorus carried their stories across centuries.","The canopy archive reveals that the rifts preserved civilizations rather than destroying them."],
 "embervault":["The bronze keeper was forged as a shield for refugees; centuries of isolation made it forget its oath.","The prophet carried the second oath: no ruler could own the passage between worlds.","The dawn seal was hidden from the titans themselves. Its final oath belongs to the traveler who releases the worlds."]
}
func setup(owner0:Node3D)->void:r=owner0
func reset()->void:
 nodes.clear();done.clear();guards.clear();defeated.clear();selected=-1;receiver=null;receiver_label=null;charge=0.;initial_tick=true;reset_count=0;hazard_cd=0.;warning_nodes.clear();monument_records.clear()
func at(q:Vector2,up:float=0.)->Vector3:return Land.point(r.realm.id,Vector3(q.x,up,q.y))
func ring(parent:Node3D,pos:Vector3,rad:float,material:Material,vertical:bool=false)->MeshInstance3D:
 var m=TorusMesh.new();m.inner_radius=rad*.89;m.outer_radius=rad;m.rings=32;m.ring_segments=8
 var e=r._mesh(parent,m,pos,material)
 if vertical:e.rotation.x=PI*.5
 return e
func marker(q:Vector2,idx:int)->Dictionary:
 var pos=at(q)
 var body=r._column(r.realm_root,pos,.60,1.30,dark,10)
 var m=PrismMesh.new();m.size=Vector3(.62,1.16,.62)
 var art=r._mesh(r.realm_root,m,pos+Vector3.UP*1.83,glow)
 var title=r._label(r.realm_root,pos+Vector3.UP*3.,r.realm.symbols[idx],r.realm.color,32)
 return {"body":body,"art":art,"label":title,"point":r.ORIGIN+pos+Vector3.UP*1.8}
func build(incremental:bool=false)->void:
 reset()
 var c:Color=r.realm.color
 dark=r._mat(c.darkened(.65),.6,.42);glow=r._mat(c,.24,.28,1.6);success=r._mat(Color(.35,1,.68),.23,.24,1.5)
 var root=r.realm_root
 # Every realm has two layers of authored silhouette with a clear, physical
 # route. Use previously verified licensed asset kits, native LOD/collision.
 var faction=r.realm.mechanic
 var art=r.world.field_art
 var floor_skin=art.surface("seaworn_sandstone_brick" if faction=="relay" else "cobblestone_floor_04" if faction=="cross" else "red_sandstone_pavement",Color.WHITE)
 for i in range(r.realm.sites.size()):
  var q:Vector2=r.realm.sites[i]
  if faction=="cross":
   # The two pillars and high lintel are actual colliders; the opening is
   # four metres wide, and the signed crossing plane is not a teleporter.
   for side in [-1,1]:
    var pillar=at(q+Vector2(side*3.15,0))
    r._column(root,pillar,.65,5.5,dark,12)
    var rx=q.x+side*7.5
    if absf(rx)<5.0:rx=side*5.5
    r.dressing.place(root,r.realm.id,"ancient_roots",Vector3(rx,0,q.y+2.2),3.4,side*.8,true)
   var center=at(q)
   r._box(root,center+Vector3.UP*5.55,Vector3(7.7,.7,.75),dark,true)
   var mark=ring(root,center+Vector3.UP*3.1,2.45,glow,true)
   var title=r._label(root,center+Vector3.UP*6.35,r.realm.symbols[i]+" / WALK THROUGH",r.realm.color,32)
   nodes.append({"body":null,"art":mark,"label":title,"point":r.ORIGIN+center+Vector3.UP*1.5})
  else:
   nodes.append(marker(q,i))
  # Secondary silhouette, structural galleries and cultural furnishings.
  for side in [-1,1]:
   # Native return-ray probe identified a gallery footing directly across
   # x=0 at z=25.65. Put all cultural gallery structures on the outer
   # flanks, leaving both the central return route and station lanes open.
   var px=side*(absf(q.x)+16.0);var pz=q.y+5.0
   var local=at(Vector2(px,pz))
   if faction=="relay":
    r.dressing.pipe_riser(root,r.realm.id,Vector3(px,0,pz),side*.4)
    r.dressing.place(root,r.realm.id,"factory_window",Vector3(px+side*4.,0,pz+3.),6.3,side*PI*.5,true)
    r.dressing.place(root,r.realm.id,"power_console",Vector3(px,0,pz-3.),1.15,PI,true)
   elif faction=="cross":
    r.dressing.place(root,r.realm.id,"ancient_roots",Vector3(px,0,pz+2.5),6.5,side*.6,true)
    r.dressing.place(root,r.realm.id,"weathered_boulder",Vector3(px+side*3.,0,pz),3.2,side*.5,true)
    for j in range(3):
     r.dressing.place(root,r.realm.id,"fern_"+str(j),Vector3(px+side*(j*.8),0,pz-2.0+j),.7+j*.1,j*.45,false)
   else:
    r.dressing.place(root,r.realm.id,"fort_tower",Vector3(px+side*5.0,0,pz+2.0),8.8,side*.5,true)
    r.dressing.place(root,r.realm.id,"rock_face_01",Vector3(px,0,pz+3.),5.0,side*.9,true)
   # Precise support platform outside the interaction lane, actual textured mesh.
   var deck_center=Vector2(px-side*3.,pz-5.)
   var prof=Land.gallery_profile(r.realm.id,deck_center,3.7,3.3)
   var top:float=prof.floor;var bottom:float=prof.low-.08
   var deck=r._box(root,Vector3(deck_center.x,(top+bottom)*.5,deck_center.y),Vector3(3.7,top-bottom,3.3),floor_skin,true)
   deck.name="SecondActSurveyedDeck";deck.set_meta("second_art_floor",true)
   if not prof.entry.is_empty():
    var e=prof.entry
    var start=Vector3(e.edge.x,top,e.edge.y)
    var finish=Vector3(e.edge.x+e.direction.x*e.reach,e.end,e.edge.y+e.direction.y*e.reach)
    var dz=(finish-start).normalized();var dx=Vector3.UP.cross(dz).normalized();var dy=dz.cross(dx).normalized()
    var ramp=r._box(root,(start+finish)*.5-dy*.09,Vector3(1.5,.18,start.distance_to(finish)),floor_skin,true);ramp.basis=Basis(dx,dy,dz);ramp.name="SecondActSurveyedRamp"
    ramp.set_meta("second_art_ramp",{"grade":e.grade,"lip":e.lip})
   var support=Vector3(deck_center.x,top+.005,deck_center.y)
   if faction=="relay":art.workbench(root,support,PI)
   else:art.desk(root,support,"archive" if faction=="cross" else "survey",PI)
   art.lamp(root,support+Vector3.UP*1.9,c,.75,4.2)
   if incremental and (not is_instance_valid(r) or not await r._yield_build()):return
  # Environmental hazards use the same actual ground height and visibly pulse.
  var hazard_pos=Vector2(q.x+(6.0 if i%2==0 else -6.0),q.y+11.)
  if hazard_pos.y<Data.terminal(r.realm.id).y-7.0:
   var h=r._mesh(root,Land.hazard_ring(r.realm.id,hazard_pos,2.3,2.8),Vector3.ZERO,glow)
   warning_nodes.append({"node":h,"pos":hazard_pos,"delay":i*1.30})
  if faction=="guard" and not r.claimed:
   var spawn=q+Vector2(5.5 if i%2==0 else -5.5,4.)
   var role=["raider","mage","giant"][i]
   var slug=["rift-Skeleton_Warrior","rift-Skeleton_Mage","frontier-detail-fantasy-giant-with-club"][i]
   var a=r._spawn("hostile",role,slug,["BRONZE WARDEN","EMBER PROPHET","DAWN SENTINEL"][i],Vector3(spawn.x,0,spawn.y),[2.25,2.55,4.0][i],[145.,185.,260.][i],[3.8,2.8,2.5][i],[3.0,9.0,5.0][i],[16.,17.,21.][i],[.85,1.2,1.5][i])
   a.set_meta("second_guard",i);guards[i]=a
  if incremental and (not is_instance_valid(r) or not await r._yield_build()):return
 monument_records=await Monuments.new().build(r,incremental)
 if incremental and (not is_instance_valid(r) or r.build_cancelled()):return
 if incremental and (not is_instance_valid(r) or not await r._yield_build()):return
 var terminal=Data.terminal(r.realm.id)
 var t=at(terminal)
 r._box(root,t+Vector3.UP*.25,Vector3(7.,.50,5.6),floor_skin,true)
 receiver=r._column(root,t+Vector3.UP*.50,.72,1.5,dark,12)
 receiver_point=r.ORIGIN+t+Vector3.UP*2.2
 ring(root,t+Vector3.UP*2.43,1.35,glow,true)
 ring(root,t+Vector3.UP*2.43,1.75,dark,true)
 receiver_label=r._label(root,t+Vector3.UP*4.5,"ARCHIVE / SEALED",c,32)
 # Living inhabitants: separate speaking witness and keeper(s), genuine
 # imported skeleton/animations. A distinct enemy guards the first two finales.
 if incremental and (not is_instance_valid(r) or not await r._yield_build()):return
 r.witness=r._spawn("civilian","civilian",r.realm.witness,r.realm.witness_name,Vector3(-5,0,8),1.76,75.,2.,1.,0.,.8)
 if incremental and (not is_instance_valid(r) or not await r._yield_build()):return
 if faction!="guard" and not r.claimed:
  var a=r._spawn("hostile","sentinel" if faction=="relay" else "beast","rift-detail-black-humanoid-robot" if faction=="relay" else "frontier-detail-minotaur-creature","THE GRID AUDITOR" if faction=="relay" else "THE CANOPY WARDEN",Vector3(5.5,0,terminal.y-13.),2.75 if faction=="relay" else 3.2,185. if faction=="relay" else 225.,2.8 if faction=="relay" else 4.1,10.0 if faction=="relay" else 3.5,19.0,1.25)
  r.guardian=a;guards[0]=a
 if r.claimed:
  for i in range(nodes.size()):done[i]=true
  if faction=="guard":
   for i in range(nodes.size()):defeated[i]=true
  else:defeated[0]=true
  receiver_label.text="TRUTH RESTORED"
func on_defeat(a:CharacterBody3D)->void:
 if a.has_meta("second_guard"):
  defeated[int(a.get_meta("second_guard"))]=true
  r.information.emit("KEEPER DEFEATED / CLAIM THE LOCAL SEAL")
 elif a==r.guardian:
  defeated[0]=true;r.information.emit("FINAL GUARDIAN DEFEATED")
func all_ready()->bool:return not r.realm.is_empty() and done.size()==nodes.size() and defeated.size()==(nodes.size() if r.realm.mechanic=="guard" else 1)
func interaction()->String:
 selected=-1
 if not r.claimed and r.realm.mechanic!="cross":
  for i in range(nodes.size()):
   if done.has(i):continue
   var n=nodes[i]
   if r._visible(n.point,n.body):
    selected=i
    if r.realm.mechanic=="relay":return "CHARGE GENERATOR" if i==0 else "TRANSFER LIVE CHARGE"
    return "CLAIM KEEPER SEAL" if defeated.has(i) else "WARDEN STILL ACTIVE"
 if r._visible(receiver_point,receiver):
  selected=nodes.size()
  return "READ RESTORED TRUTH" if r.claimed else "RECLAIM "+r.realm.reward.split(" / ")[0] if all_ready() else "READ SEALED ARCHIVE"
 return ""
func interact()->bool:
 if interaction().is_empty():return false
 if selected==nodes.size():
  if r.claimed:r.transmission.emit(r.realm.witness_name,r.TESTIMONIES[r.realm.id]);return true
  if not all_ready():r.information.emit("ALL MECHANISMS AND GUARDIANS REQUIRED");return true
  if not r.frontier.profile.complete_realm(r.realm.id,r.frontier.persistent):r.information.emit("TRUTH NOT SAVED");return true
  r.claimed=true;receiver_label.text="TRUTH RESTORED"
  r.information.emit("RECLAIMED / "+r.realm.reward)
  r.transmission.emit(r.realm.witness_name,r.TESTIMONIES[r.realm.id])
  r.player.power_fx.burst(receiver_point,r.realm.color,3.6,30)
  if r.frontier.profile.chapter_two_complete():
   r.transmission.emit("VESPER / THE LIVING ACCORD","Nine worlds, six cultural records and your original Concord now share a single future. No people were erased to obtain it. The fracture has become a passage between civilizations.")
  return true
 var i=selected
 if r.realm.mechanic=="guard":
  if not defeated.has(i):r.information.emit("DEFEAT THIS KEEPER FIRST");return true
 elif r.realm.mechanic=="relay":
  if i!=done.size() or (i>0 and charge<=0.):r.information.emit("START AT THE GENERATOR / FOLLOW THE LIVE CIRCUIT");return true
  charge=75.0 if r.player.upgrades.get("live_carrier",false) else 55.0
 done[i]=true;r.information.emit("MECHANISM RESTORED  %d / %d"%[done.size(),nodes.size()])
 r.transmission.emit(r.realm.symbols[i]+" / REMEMBERED",SITE_STORY[r.realm.id][i])
 return true
func tick(dt:float,pos:Vector3)->void:
 r.player.realm_flow=Vector2.ZERO
 hazard_cd=maxf(0.,hazard_cd-dt)
 if r.realm.mechanic=="relay" and not r.claimed and done.size()>0 and done.size()<nodes.size():
  charge=maxf(0.,charge-dt)
  if charge<=0.:done.clear();reset_count+=1;r.information.emit("CHARGE EXPIRED / RETURN TO GENERATOR")
 if r.realm.mechanic=="cross" and not r.claimed and not initial_tick:
  var i=done.size()
  if i<nodes.size():
   var q:Vector2=r.realm.sites[i]
   if crossing_previous.z<q.y and pos.z>=q.y and absf(pos.x-q.x)<2.4 and absf(pos.y-Land.height(r.realm.id,pos.x,pos.z))<2.0:
    done[i]=true;r.information.emit("LIVING ARCH CROSSED  %d / %d"%[done.size(),nodes.size()]);r.transmission.emit(r.realm.symbols[i]+" / REMEMBERED",SITE_STORY[r.realm.id][i])
 crossing_previous=pos;initial_tick=false
 var danger=false
 for n in warning_nodes:
  var live=fposmod(r.clock+n.delay,7.2)>4.8
  n.node.material_override=glow if live else dark
  if live and Vector2(pos.x,pos.z).distance_to(n.pos)<2.8 and pos.y<Land.height(r.realm.id,pos.x,pos.z)+2.0:danger=true
 if danger and hazard_cd<=0.:
  hazard_cd=1.0;r.hazard_hits+=1;r.frontier.take_damage(11.0,"SECOND ACT WEATHER")
 for i in range(nodes.size()):
  var n=nodes[i]
  n.art.material_override=success if done.has(i) else glow
  n.art.rotate_y(dt*.22)
  n.label.text=r.realm.symbols[i]+(" / RESTORED" if done.has(i) else " / CROSS" if r.realm.mechanic=="cross" else " / KEEPER ACTIVE" if r.realm.mechanic=="guard" and not defeated.has(i) else " / READY")
 if not r.claimed:receiver_label.text="ARCHIVE / READY" if all_ready() else "ARCHIVE / SEALED"
 r.frontier.danger_label="HAZARD / MOVE TO CLEAR GROUND" if danger else ""
 var extra=" • CHARGE %ds"%ceili(charge) if r.realm.mechanic=="relay" and done.size()>0 and done.size()<nodes.size() else ""
 r.status_text="%s  •  %d/%d MECHANISMS  •  %d/%d GUARDS%s"%[r.realm.name,done.size(),nodes.size(),defeated.size(),nodes.size() if r.realm.mechanic=="guard" else 1,extra]
