extends SceneTree
var game:Node
var outn:=0
func _initialize():call_deferred("run")
func ticks(n:int):for i in range(n):await physics_frame
func flat(a:Vector3,b:Vector3)->float:return Vector2(a.x-b.x,a.z-b.z).length()
func sanitize_copy(node:Node)->void:
 for child in node.get_children().duplicate():
  if child is CollisionShape3D or child is Label3D or child is AudioStreamPlayer3D or child is GPUParticles3D or child is CPUParticles3D:
   child.free();continue
  if child is MeshInstance3D:
   if child.visibility_range_begin>.01 or "LOD1" in String(child.name) or "LOD2" in String(child.name):
    child.free();continue
   if child.material_override is ShaderMaterial:
    var m=StandardMaterial3D.new()
    m.albedo_texture=load("res://assets/textures/quay_Diffuse.jpg");m.normal_enabled=true;m.normal_texture=load("res://assets/textures/quay_nor_gl.jpg");m.albedo_color=Color(.58,.64,.67);m.roughness=.8
    child.material_override=m
  elif child is MultiMeshInstance3D:
   # Dummy renderer readback cannot be trusted; skip nodes without recorded transforms.
   if child.has_meta("authored_transforms"):
    for xf in child.get_meta("authored_transforms"):
     var m=MeshInstance3D.new();m.mesh=child.multimesh.mesh;m.material_override=child.material_override;m.transform=child.transform*xf;node.add_child(m)
   child.free();continue
  sanitize_copy(child)
func put(n:Node3D,copy:Node3D,center:Vector3)->void:
 var q=n.duplicate(0) as Node3D
 q.transform=Transform3D(n.global_basis,n.global_position-center);copy.add_child(q)
func export_city(name:String,center:Vector3,floor_name:String)->bool:
 var w=game.world;var copy=Node3D.new();copy.name="Native_"+name
 for node in w.get_children():
  if not node is Node3D:continue
  var tag=String(node.name)
  if node is MultiMeshInstance3D:
   if node.has_meta("authored_transforms"):
    for xf in node.get_meta("authored_transforms"):
     var tr:Transform3D=node.global_transform*xf
     if flat(tr.origin,center)>24.:continue
     var m=MeshInstance3D.new();m.mesh=node.multimesh.mesh;m.material_override=node.material_override;m.transform=Transform3D(tr.basis,tr.origin-center);copy.add_child(m)
   continue
  if tag in ["QuayLivingStations","BreakwaterServiceCorners","RiftRefugeStation","RiftIncursion"]:
   for ch in node.get_children():
    if ch is Node3D and (flat(ch.global_position,center)<24. or String(ch.name)=="DispatchCircuit"):put(ch,copy,center)
   continue
  if node is WorldEnvironment or node is DirectionalLight3D or node is Camera3D or node is Label3D or node is AudioStreamPlayer3D or node.get_script() and tag in ["Breakwater","Frontiers","SouthernExpeditions"]:continue
  if (node is MeshInstance3D or node is CollisionObject3D or node is OmniLight3D) and (flat(node.global_position,center)<25. or tag==floor_name):
   put(node,copy,center)
 sanitize_copy(copy)
 var doc=GLTFDocument.new();var state=GLTFState.new()
 var e=doc.append_from_scene(copy,state)
 if e==OK:e=doc.write_to_filesystem(state,"res://qa/p12b2/layout-final/"+name+".glb")
 copy.free();print("P12B2_CITY_EXPORT ",name," ",e);return e==OK
func run():
 game=load("res://scenes/Main.tscn").instantiate();root.add_child(game);await process_frame;await ticks(6)
 var ok=export_city("quay",Vector3(-3,0,28),"HarbourPier")
 ok=export_city("surge",Vector3(-25,0,58),"BreakwaterDeck") and ok
 game.start_rift();await ticks(5)
 ok=export_city("rift",Vector3(-9,0,125),"RiftCauseway") and ok
 game.queue_free();await process_frame;quit(0 if ok else 1)
