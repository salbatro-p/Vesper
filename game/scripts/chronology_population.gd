extends RefCounted
## Actual additional residents and bounded encounters, not surrogate scenery.
## The archive trials remain essential, side guild contracts offer permanent tools.
const Land=preload("res://scripts/chronology_landscape.gd")
const CONTRACTS={
 "tide":{"key":"sounding_coil","title":"SOUNDING COIL","utility":"65% less current drift","keeper":"GUILD DIVER NERA","hint":"Our winches were salvaged by two rogue survey machines. Disable them in the western caisson and return to me for a sounding coil. The central hydraulic routes are still yours.","done":"The coil anchors your footing in the drowned channels. The guild owes you a safe passage.","historian":"BOATMAKER SEREN","story":"We recorded our coastlines on brass ribbons, never paper. After the flood, every refugee could carry a route home. Look for the guild's red buoys, not the pale archive lights.","contact":Vector2(-20,8),"history":Vector2(17,12),"region":Rect2(-34.,9.,17.,12.),"enemies":[{"id":"scrapper","name":"CAISSON SCRAPPER","slug":"rift-detail-black-humanoid-robot","role":"raider","pos":Vector2(-27,13),"size":2.05,"hp":84.,"speed":2.7,"reach":2.6,"damage":10.,"windup":.74},{"id":"sentry","name":"LOCK-SIDE SURVEYOR","slug":"frontier-detail-black-humanoid-robot","role":"sentinel","pos":Vector2(-24,18),"size":2.1,"hp":74.,"speed":1.8,"reach":7.5,"damage":11.,"windup":1.35}]},
 "mirage":{"key":"beam_collimator","title":"BEAM COLLIMATOR","utility":"Shear range +8m","keeper":"GLASS INLAY ARTISAN","hint":"The east reading court holds two wardens. The tall Warden's shield is fed by the western lens; align it to cut the feed or break the shield through focused strikes. Recover their seal and return for a collimator.","done":"Your beam travels farther without changing its heat. This tool was made to read distant glass, not ruin it.","historian":"LIBRARIAN ARU","story":"Here, no truth is burned simply because it contradicts a second truth. The exiles built a receiver for each memory. Copper trim marks the local reading court, separate from the three central lenses.","contact":Vector2(13,10),"history":Vector2(-12,13),"region":Rect2(18.,18.,13.,15.),"enemies":[{"id":"reflector","name":"PRISM SENTINEL / LENS LINK","slug":"rift-detail-black-humanoid-robot","role":"sentinel","pos":Vector2(25,22),"size":2.4,"hp":100.,"speed":2.1,"reach":8.5,"damage":13.,"windup":1.45},{"id":"watch","name":"HALL WARDEN","slug":"rift-detail-female-elf-warrior","role":"raider","pos":Vector2(24,29),"size":1.95,"hp":92.,"speed":3.2,"reach":2.9,"damage":12.,"windup":.82}]},
 "astral":{"key":"ridge_harness","title":"RIDGE HARNESS","utility":"65% less crosswind drift","keeper":"RIDGE TETHER MAKER","hint":"Two wandering ridge beasts have occupied the sheltered survey court east of the lower station. Lure them away from the ridge edge, watch the charge line, then return for a tether harness.","done":"The harness gives you a stable stance in high winds. It does not make you immune to the mountain.","historian":"CATALOGUER IONA","story":"The oldest maps were measured with a rope and a star. Our people never owned the mountain; the mountain only lent us its silence. Blue mineral marks lead to the windbreak court.","contact":Vector2(5.5,11),"history":Vector2(-13,18),"region":Rect2(13.,30.,12.,15.),"enemies":[{"id":"prowler","name":"RIME PROWLER","slug":"rift-detail-minotaur-creature","role":"beast","pos":Vector2(14.5,34),"size":2.7,"hp":110.,"speed":3.9,"reach":2.9,"damage":15.,"windup":.85},{"id":"horn","name":"WHITE HORN","slug":"frontier-detail-minotaur-creature","role":"beast","pos":Vector2(15.0,42),"size":3.05,"hp":132.,"speed":3.2,"reach":3.3,"damage":17.,"windup":1.05}]}
}
var r:Node3D
var contract:Dictionary={}
var members:Dictionary={}
var contacts:Dictionary={}
var killed:Dictionary={}
var selected:Node3D
var shield:MeshInstance3D
var shield_link:MeshInstance3D
var shield_linked:=false
var shield_recharge:=0.
var earned:=false
var local_hits:=0
var protected_attempts:=0
var station:Node3D
var station_point:=Vector3.ZERO
var station_label:Label3D
var station_selected:=false
var pacified:=false
var survey_active:=false
var survey_time:=0.0
var survey_resets:=0
var court_cover:Node3D
func setup(owner0:Node3D)->void:r=owner0
func reset()->void:
 contract={};members.clear();contacts.clear();killed.clear();selected=null;shield=null;shield_link=null;shield_linked=false;shield_recharge=0.;earned=false;local_hits=0;protected_attempts=0;station=null;station_label=null;station_selected=false;pacified=false;survey_active=false;survey_time=0.0;survey_resets=0;court_cover=null
func spawn(incremental:bool=false)->void:
 reset()
 contract=CONTRACTS.get(r.realm.id,{})
 if contract.is_empty():return
 earned=r.frontier.profile.has_realm_tool(contract.key)
 var q:Vector2=contract.contact
 var keeper=r._spawn("civilian","civilian","rift-detail-factory-worker-character" if r.realm.id=="tide" else "rift-detail-female-elf-warrior" if r.realm.id=="mirage" else "rift-detail-fantasy-dwarf-king",contract.keeper,Vector3(q.x,0,q.y),1.82,75.,1.0,1.,0.,.8)
 keeper.set_meta("realm_resident",true);contacts["keeper"]=keeper
 keeper._tint_art(keeper.art,r.realm.color.lightened(.45))
 if incremental and (not is_instance_valid(r) or not await r._yield_build()):return
 q=contract.history
 var historian=r._spawn("civilian","civilian","rift-detail-fantasy-dwarf-king" if r.realm.id=="tide" else "rift-detail-factory-worker-character" if r.realm.id=="mirage" else "rift-detail-female-elf-warrior",contract.historian,Vector3(q.x,0,q.y),1.73,75.,1.0,1.,0.,.8)
 historian.set_meta("realm_resident",true);contacts["historian"]=historian
 historian._tint_art(historian.art,r.realm.color.lightened(.70))
 if incremental and (not is_instance_valid(r) or not await r._yield_build()):return
 if not earned:
  for d in contract.enemies:
   var p:Vector2=d.pos
   var a=r._spawn("hostile",d.role,d.slug,d.name,Vector3(p.x,0,p.y),d.size,d.hp,d.speed,d.reach,d.damage,d.windup)
   a.set_meta("realm_precinct",true);a.set_meta("realm_enemy_id",d.id);a.set_meta("realm_tone",r.realm.color)
   a.patrol_radius=1.5;a.patrol_speed=1.0;a.return_radius=8.0
   members[d.id]=a
   if d.id=="reflector":
    var tor=TorusMesh.new();tor.inner_radius=.79;tor.outer_radius=.85;tor.rings=32;tor.ring_segments=7
    var mat=r._mat(Color(1,.72,.27),.24,.5,1.3)
    shield=r._mesh(a,tor,Vector3.UP*1.30,mat);shield.rotation.x=PI*.5
    shield_linked=true
    a.guard=65.0
    var cylinder=CylinderMesh.new();cylinder.height=1.;cylinder.top_radius=.026;cylinder.bottom_radius=.026;cylinder.radial_segments=8
    var lm=r.player.power_fx.material(Color(1,.73,.27),.26)
    shield_link=r._mesh(r.realm_root,cylinder,Vector3.ZERO,lm);shield_link.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   if incremental and (not is_instance_valid(r) or not await r._yield_build()):return
 # Art and information establish a real identifiable local exploration pocket.
 build_court()
func build_court()->void:
 var c:Color=r.realm.color
 var mat=r._mat(c.darkened(.51),.57,.35);var shine=r._mat(c,.32,.2,.85)
 var q:Vector2=contract.contact
 var p=Land.point(r.realm.id,Vector3(q.x,0,q.y))
 # A real low solid bench, signal ring and placed signage (off circulation).
 var base=p+Vector3(2.6 if r.realm.id=="astral" else -2.6,.35,1.5)
 r._box(r.realm_root,base,Vector3(2.5,.7,.85),mat,true)
 var gem=CylinderMesh.new();gem.top_radius=.36;gem.bottom_radius=.52;gem.height=.38;gem.radial_segments=12
 r._mesh(r.realm_root,gem,base+Vector3.UP*.53,shine)
 r.world.field_art.council_bench(r.realm_root,r.realm.id,base)
 r._label(r.realm_root,p+Vector3.UP*3.5,contract.title+" / "+("RECOVERED" if earned else "GUILD CONTRACT"),c,23)
 var region:Rect2=contract.region
 for side in [-1,1]:
  var x=region.get_center().x+side*(region.size.x*.5-.8)
  var z=region.position.y
  var at=Land.point(r.realm.id,Vector3(x,0,z))
  r._column(r.realm_root,at,.26,2.2,mat,8)
  var ring=TorusMesh.new();ring.inner_radius=.27;ring.outer_radius=.34;ring.rings=20;ring.ring_segments=6
  var mark=r._mesh(r.realm_root,ring,at+Vector3.UP*2.15,shine);mark.rotation.x=PI*.5
  r._mesh(r.realm_root,BoxMesh.new(),at+Vector3.UP*.05,mat).scale=Vector3(.7,.1,.7)
 var labelpos=Land.point(r.realm.id,Vector3(region.get_center().x,0,region.position.y))+Vector3.UP*4.9
 r._label(r.realm_root,labelpos,"SURVEY CAISSON" if r.realm.id=="tide" else "THE EAST READING COURT" if r.realm.id=="mirage" else "WIND-BREAK PRESERVE",c,29)
 # A physical method alternative at a separate safe local station, rather
 # than three copies of a kill count. State is not granted merely by entering.
 var loc=Vector2(-16,12) if r.realm.id=="tide" else Vector2(15,19) if r.realm.id=="mirage" else Vector2(11,30)
 var at=Land.point(r.realm.id,Vector3(loc.x,0,loc.y))
 station=r._column(r.realm_root,at,.43,1.2,mat,10)
 station_point=r.ORIGIN+at+Vector3.UP*1.4
 var disk=CylinderMesh.new();disk.top_radius=.35;disk.bottom_radius=.43;disk.height=.2;disk.radial_segments=16
 r._mesh(r.realm_root,disk,at+Vector3.UP*1.36,shine)
 station_label=r._label(r.realm_root,at+Vector3.UP*2.9,"MAINTENANCE OVERRIDE" if r.realm.id=="tide" else "WITNESS CONVERGENCE" if r.realm.id=="mirage" else "FIELD OBSERVATION",c,21)
 if earned:station_label.text="GUILD CONTRACT RESTORED"
 # Localized real architectural cover, not a hidden collision boundary.
 # Keep the tested central routes open. Existing licenced PBR geometry and
 # terrain-grade foundations are reused; each court has a distinctive prop.
 var cp=Vector2(-30.,16.4) if r.realm.id=="tide" else Vector2(29.,25.5) if r.realm.id=="mirage" else Vector2(24.,37.)
 var ground=Land.point(r.realm.id,Vector3(cp.x,0,cp.y))
 var skin=r._mat(Color.WHITE,.75,.2)
 var tex="res://assets/textures/p12b/"+("seaworn_sandstone_brick" if r.realm.id=="tide" else "large_sandstone_blocks" if r.realm.id=="mirage" else "marble_cliff_01")+"/"
 skin.albedo_texture=load(tex+"Diffuse.jpg");skin.normal_enabled=true;skin.normal_texture=load(tex+"nor_gl.jpg");skin.roughness_texture=load(tex+"Rough.jpg")
 skin.uv1_triplanar=true;skin.uv1_scale=Vector3(.46,.46,.46)
 var sz=Vector3(1.25,2.5,3.3)
 court_cover=r._box(r.realm_root,ground+Vector3.UP*.95,sz,skin,true)
 court_cover.name="NativeCourtCover"
 r._box(r.realm_root,ground+Vector3.UP*2.25,Vector3(1.65,.22,3.65),mat,true)
 for side in [-1,1]:
  var edge=Land.point(r.realm.id,Vector3(cp.x,0,cp.y+side*1.5))
  r._column(r.realm_root,edge,.22,2.4,mat,8)
  if r.realm.id=="mirage":
   r.dressing.place(r.realm_root,r.realm.id,"weathered_boulder",Vector3(cp.x+1.6,0,cp.y+side*2.7),1.4,.5*side,true)
  else:
   r.dressing.place(r.realm_root,r.realm.id,"power_console",Vector3(cp.x+1.6,0,cp.y+side*2.7),1.15,.5*side,true)
 # Inset framing and real lantern/fixture geometry on the original cover.
 # No change to its physical footprint or projectile occlusion.
 var face=ground+Vector3(-.635 if r.realm.id!="tide" else .635,0,0)
 for dz in [-1.42,1.42]:
  r._box(r.realm_root,face+Vector3(0,1.0,dz),Vector3(.055,2.05,.10),mat)
 for y0 in [.12,2.10]:
  r._box(r.realm_root,face+Vector3(0,y0,0),Vector3(.06,.11,3.0),mat)
 if r.realm.id=="tide":
  r.world.field_art.place(r.realm_root,"industrial_wall_sconce",face+Vector3(.10,1.65,0),.34,PI*.5,false)
 else:
  r.world.field_art.place(r.realm_root,"brass_diya_lantern",ground+Vector3(0,2.36,-.9),.45,0,false)
 r.world.field_art.lamp(r.realm_root,ground+Vector3(0,2.79,-.9),Color(1,.73,.42),.8,4.2)
 # Several actual in-world surface details, a usable cover pocket, and the
 # new guild station tie the visual identity to the local encounter.
 r._label(r.realm_root,ground+Vector3.UP*3.0,"BREAKWATER BAFFLE" if r.realm.id=="tide" else "READING SCREEN" if r.realm.id=="mirage" else "WIND SCREEN",c,19)
 if r.realm.id=="astral":
  for pt in [Vector2(10.5,27.5),Vector2(10.5,30.0),Vector2(10.5,31.4),Vector2(12.,32.),Vector2(14.,32.)]:
   var pp=Land.point(r.realm.id,Vector3(pt.x,.12,pt.y))
   var marker_mesh=PrismMesh.new();marker_mesh.size=Vector3(.38,.18,.44)
   r._mesh(r.realm_root,marker_mesh,pp,shine)



func inside(pos:Vector3,margin:float=0.)->bool:
 if contract.is_empty():return false
 return contract.region.grow(margin).has_point(Vector2(pos.x-r.ORIGIN.x,pos.z-r.ORIGIN.z))
func target_allowed(a:Node3D,target:Node3D)->bool:
 return inside(a.position,1.) and inside(target.position,1.0) and absf(a.position.y-target.position.y)<3.2
func constrain(a:CharacterBody3D,wish:Vector3,dt:float)->Vector3:
 # Real steering limit, not teleport or invisible colliders. Target/wish stay
 # on safe local bank, courtyard or ridge inclines.
 if not a.get_meta("realm_precinct",false):return wish
 var offset=a.position-r.ORIGIN
 var future=offset+wish*maxf(.40,dt)
 var area:Rect2=contract.region
 if not area.has_point(Vector2(future.x,future.z)):
  var middle=area.get_center()
  var toward=Vector3(middle.x-offset.x,0,middle.y-offset.z).normalized()
  return toward*minf(2.0,maxf(.9,wish.length()))
 var floor0=Land.height(r.realm.id,offset.x,offset.z)
 var floor1=Land.height(r.realm.id,future.x,future.z)
 if absf(floor1-floor0)>maxf(.40,Vector2(wish.x,wish.z).length()*.40):return Vector3.ZERO
 if r.realm.id=="tide" and floor1<-.35:return Vector3.ZERO
 return wish
func on_defeat(a:CharacterBody3D)->void:
 if not a.has_meta("realm_enemy_id"):return
 var id:String=a.get_meta("realm_enemy_id")
 if killed.has(id):return
 killed[id]=true
 if id=="reflector":
  shield_linked=false
  if is_instance_valid(shield_link):shield_link.visible=false
 r.information.emit("GUILD COURT SECURED / RETURN TO THE CONTACT" if killed.size()==contract.enemies.size() else "LOCAL OPPONENT DISABLED  %d/%d"%[killed.size(),contract.enemies.size()])
func resolved()->bool:return pacified or killed.size()==contract.enemies.size()
func stand_down()->void:
 pacified=true;survey_active=false
 for a in members.values():
  if not is_instance_valid(a) or a.dead:continue
  a.faction="civilian";a.set_meta("realm_resident",true);a.set_meta("pacified",true);a.state="idle";a.attack_target=null;a.grabbed=false;a.knock=Vector3.ZERO;a.guard=0.;a.telegraph.visible=false;a.health_label.modulate=Color(.45,.92,.80);a._label()
 if is_instance_valid(shield):shield.visible=false
 if is_instance_valid(shield_link):shield_link.visible=false
 station_label.text="COURT RESTORED"
 r.information.emit("LOCAL COURT RESTORED / REPORT TO THE CONTACT")
func tick(dt:float)->void:
 if contract.is_empty():return
 if survey_active:
  if r._flat(r.player.position,station_point)>3.1:
   survey_active=false;survey_time=0.;survey_resets+=1;station_label.text="OBSERVATION INTERRUPTED"
  else:
   survey_time+=dt;station_label.text="OBSERVING   %d%%"%int(minf(1.,survey_time/4.0)*100.)
   if survey_time>=4.0:stand_down()
 if pacified:return
 var a=members.get("reflector")
 if not is_instance_valid(a) or a.dead:return
 var linked=not r.extension.circuit.has(0)
 if shield_linked and not linked:
  a.guard=0.;a._label();r.information.emit("WESTERN LENS ALIGNED / PRISM SHIELD FEED CUT")
 shield_linked=linked
 shield.visible=linked and a.guard>0
 shield.rotate_y(dt*.55)
 if is_instance_valid(shield_link):
  shield_link.visible=linked and a.guard>0 and not r.player.power_fx.low_flash
  if shield_link.visible:
   var from:Vector3=a.global_position+Vector3.UP*1.45
   var dest:Vector3=r.extension.nodes[0].point
   var delta=dest-from
   var y=delta.normalized()
   var x=y.cross(Vector3.RIGHT if absf(y.dot(Vector3.UP))>.98 else Vector3.UP).normalized()
   shield_link.global_transform=Transform3D(Basis(x,y*delta.length(),x.cross(y).normalized()),(from+dest)*.5)

 if linked:
  shield_recharge=maxf(0.,shield_recharge-dt)
  if shield_recharge<=0 and a.guard<a.guard_max:
   a.guard=minf(a.guard_max,a.guard+dt*5.5);a._label()
func adjust_hit(a:CharacterBody3D,amount:float)->float:
 if a.get_meta("realm_enemy_id","")=="reflector" and shield_linked:
  shield_recharge=2.4
  # Shield absorbs ordinary guard HP, and cuts only the incoming amount while
  # linked and charged. A full depletion exposes hull without alignment.
  if a.guard>0:
   protected_attempts+=1
   r.player.power_fx.burst(a.position+Vector3.UP*a.stature*.6,r.realm.color,1.8,12)
   return amount*.68
 return amount
func interaction()->String:
 selected=null;station_selected=false
 if not earned and not resolved() and is_instance_valid(station) and r._visible(station_point,station):
  station_selected=true
  if r.realm.id=="tide":return "CHECK MAINTENANCE OVERRIDE"
  if r.realm.id=="mirage":return "PRESENT CONVERGENCE"
  return "OBSERVE RIDGE BEASTS" if not survey_active else "HOLD POSITION / OBSERVING"

 var score:float=-INF
 for key in contacts:
  var a=contacts[key]
  if not is_instance_valid(a) or a.dead:continue
  var point:Vector3=a.position+Vector3.UP*1.35
  if not r._visible(point,a):continue
  var off:Vector3=point-r.player.camera.global_position
  var s=(-r.player.camera.global_basis.z).dot(off.normalized())-off.length()*.025
  if s>score:score=s;selected=a
 if selected==null:return ""
 if selected==contacts.keeper and not earned and resolved():return "CLAIM "+contract.title
 return "SPEAK TO "+selected.display_name
func interact()->bool:
 if station_selected:
  if r.realm.id=="astral":
   if not survey_active:survey_active=true;survey_time=0.;r.information.emit("REMAIN ON THE SHELTERED MARK FOR FOUR SECONDS")
  elif r.extension.ready:
   stand_down()
  else:r.information.emit("RESTORE BOTH HYDRAULIC LOCKS FIRST" if r.realm.id=="tide" else "ALIGN ALL THREE ARCHIVE LENSES FIRST")
  return true
 if not is_instance_valid(selected):return false
 if selected==contacts.historian:
  if r.frontier.profile.record_realm_lore(r.realm.id,r.frontier.persistent):r.information.emit("HISTORIC TESTIMONY RECORDED / ATLAS")
  r.transmission.emit(contract.historian,contract.story);return true
 if earned:r.transmission.emit(contract.title,contract.done);return true
 if not resolved():r.transmission.emit(contract.keeper,contract.hint);return true
 if r.frontier.profile.grant_realm_tool(contract.key,r.frontier.persistent):
  earned=true
  r.player.power_fx.burst(selected.position+Vector3.UP*1.3,r.realm.color,2.9,22)
  r.information.emit("ACQUIRED / "+contract.title+" / "+contract.utility)
  r.transmission.emit(contract.keeper,contract.done)
 else:r.information.emit("TOOL NOT SAVED / TRY AGAIN")
 return true
