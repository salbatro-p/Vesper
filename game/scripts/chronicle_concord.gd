extends Node3D
## Main story ending. Every earned truth unlocks a
## deliberate ethical alignment; one active covenant, switching only here.
const Map=preload("res://scripts/frontier_map.gd")
const X:=318.0
const Z:=287.0
const CHOICES=[
 {"id":"shelter","label":"SHELTER THE ECHOES","title":"THE KEEPER'S OATH","effect":"10% less expedition harm","line":"Keep the echoes separate. Nobody should be dragged across time again without choosing it.","color":Color(.34,.87,1)},
 {"id":"reunite","label":"REUNITE THE ERA","title":"THE WEAVER'S OATH","effect":"+10 expedition vitality","line":"Reconnect just the voices; let the divided cultures share what they learned without erasing their histories.","color":Color(.52,.95,.63)},
 {"id":"free","label":"BREAK THE LOCK","title":"THE WANDERER'S OATH","effect":"+10% expedition power damage","line":"No one owns the seams. Leave them open for those who voluntarily cross, and let the next era decide.","color":Color(1,.57,.32)}
]
var frontier:Node
var world:Node3D
var player:CharacterBody3D
var root:Node3D
var nodes:Array=[]
var label:Label3D
var choice:=-1
var pending:=-1
var time_left:=0.0
var last_choice:=""
signal information(message:String)
signal transmission(title:String,line:String)
func setup(f:Node)->void:frontier=f;world=f.world;player=f.player
static func at()->Vector3:return Map.world_point(X,Z)
static func valid_id(id:String)->bool:
 for d in CHOICES:
  if d.id==id:return true
 return false
func _build()->void:
 root=Node3D.new();root.name="Concord";root.position=at();add_child(root)
 label=Label3D.new();label.position.y=4.0;label.font_size=36;label.pixel_size=.012;label.outline_size=8;label.billboard=BaseMaterial3D.BILLBOARD_ENABLED;label.modulate=Color(.91,.83,.57);root.add_child(label)
 for i in range(3):
  var d=CHOICES[i]
  var pos=Vector3((i-1)*4.6,0,0);pos.y=Map.height(X+pos.x,Z)-root.position.y
  var b=StaticBody3D.new();b.position=pos+Vector3.UP*.6;root.add_child(b)
  var cylinder=CylinderMesh.new();cylinder.top_radius=.5;cylinder.bottom_radius=.8;cylinder.height=1.2;cylinder.radial_segments=6
  var n=MeshInstance3D.new();n.mesh=cylinder;n.material_override=world._mat(Color(.24,.24,.20),.66,.45);b.add_child(n)
  var shape=CylinderShape3D.new();shape.radius=.65;shape.height=1.2;var cs=CollisionShape3D.new();cs.shape=shape;b.add_child(cs)
  var gem=MeshInstance3D.new();var prism=PrismMesh.new();prism.size=Vector3(.87,1.35,.68);gem.mesh=prism;gem.position=pos+Vector3.UP*1.95;gem.material_override=world._mat(d.color,.27,.25,1.45);root.add_child(gem)
  var text=Label3D.new();text.position=pos+Vector3.UP*2.95;text.text=d.label+"\n"+d.effect;text.modulate=d.color;text.outline_size=8;text.pixel_size=.009;text.font_size=26;text.billboard=BaseMaterial3D.BILLBOARD_ENABLED;text.visibility_range_end=24;root.add_child(text)
  nodes.append({"body":b,"point":pos+Vector3.UP*1.9,"gem":gem,"label":text})
func _physics_process(dt:float)->void:
 time_left=maxf(0,time_left-dt)
 if time_left<=0:pending=-1
 if not frontier.active or frontier.realms.active:return
 var dist=Vector2(player.position.x-X,player.position.z-Z).length()
 if not is_instance_valid(root) and dist<37 and frontier.chunk_roots.has(Map.tile_at(at())):_build()
 if not is_instance_valid(root):return
 if dist>48:
  root.queue_free();root=null;nodes.clear();pending=-1;return
 label.text="THE UNWRITTEN CONCORD\n"+("CHOOSE A COVENANT" if frontier.profile.all_realm_truths() else "RECOVER EVERY WORLD TRUTH")
 for i in range(nodes.size()):
  nodes[i].gem.rotation.y+=dt*.45
  nodes[i].label.text=CHOICES[i].label+"\n"+("ACTIVE COVENANT" if frontier.profile.concord==CHOICES[i].id else CHOICES[i].effect)
func interaction()->String:
 choice=-1
 if not is_instance_valid(root) or frontier.realms.active or not frontier.active:return ""
 var best=-INF
 for i in range(nodes.size()):
  var point:Vector3=root.position+nodes[i].point
  var off=point-player.camera.global_position
  if off.length()>4.1 or off.length()<.01:continue
  var dot=(-player.camera.global_basis.z).dot(off.normalized())
  if dot<.6:continue
  var ray=PhysicsRayQueryParameters3D.create(player.camera.global_position,point,1,[player.get_rid(),nodes[i].body.get_rid()])
  if not world.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():continue
  var score=dot-off.length()*.03
  if score>best:best=score;choice=i
 if choice<0:return ""
 if not frontier.profile.all_realm_truths():return "READ THE CONCORD"
 if pending==choice:return "CONFIRM "+CHOICES[choice].label
 return "CONSIDER "+CHOICES[choice].label
func interact()->bool:
 if interaction().is_empty():return false
 var d=CHOICES[choice]
 if not frontier.profile.all_realm_truths():
  transmission.emit("THE UNWRITTEN CONCORD","Every realm holds an irreplaceable truth about the catastrophe. Restore every world before you choose what their futures mean.");return true
 if pending!=choice:
  pending=choice;time_left=18.0
  transmission.emit(d.title,d.line+"\n"+d.effect+". Confirm at this stone, or walk to another. You can reconsider here later.");return true
 if frontier.profile.select_concord(d.id,frontier.persistent):
  last_choice=d.id;information.emit("VESPER / CHRONOLOGY COMPLETE • "+d.effect)
  transmission.emit(d.title,"Every recovered world is part of the truth. You have chosen how the seam will serve them, not who deserves to survive. Your worlds remain open for exploration.")
  player.power_fx.burst(root.position+nodes[choice].point,d.color,3.4,22)
 else:information.emit("COVENANT NOT SAVED")
 pending=-1;return true
