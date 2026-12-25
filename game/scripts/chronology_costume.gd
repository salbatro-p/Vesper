extends RefCounted
## Culture-specific equipment on the native skeleton. Gear uses actor-normalized
## rest-space geometry and follows animated chest bone, not top-level props.
static func skeleton(n:Node)->Skeleton3D:
 if n is Skeleton3D:return n
 for ch in n.get_children():
  var s=skeleton(ch)
  if s:return s
 return null
static func material(color:Color,m:float,rough:float,glow:float=0.)->StandardMaterial3D:
 var mat=StandardMaterial3D.new();mat.albedo_color=color;mat.metallic=m;mat.roughness=rough
 if glow>0.:mat.emission_enabled=true;mat.emission=color;mat.emission_energy_multiplier=glow
 return mat
static func part(parent:Node3D,mesh:Mesh,offset:Vector3,rotation0:Vector3,m:Material)->MeshInstance3D:
 var n=MeshInstance3D.new();n.mesh=mesh;n.material_override=m;n.position=offset;n.rotation=rotation0;parent.add_child(n);return n
static func casing(parent:Node3D,offset:Vector3,size:Vector3,m:Material)->void:
 var b=BoxMesh.new();b.size=size;part(parent,b,offset,Vector3.ZERO,m)
static func cylinder(parent:Node3D,offset:Vector3,r:float,h:float,m:Material,rotation0:=Vector3.ZERO)->void:
 var c=CylinderMesh.new();c.top_radius=r*.90;c.bottom_radius=r;c.height=h;c.radial_segments=18;part(parent,c,offset,rotation0,m)
static func ring(parent:Node3D,offset:Vector3,rad:float,m:Material,rotation0:=Vector3.ZERO)->void:
 var t=TorusMesh.new();t.inner_radius=rad*.79;t.outer_radius=rad;t.rings=20;t.ring_segments=8;part(parent,t,offset,rotation0,m)
static func apply(actor:Node3D,id:String)->bool:
 var sk=skeleton(actor.art)
 if not sk:return false
 var idx=sk.find_bone("Chest")
 if idx<0:return false
 var rest=sk.global_transform*sk.get_bone_global_rest(idx)
 var pos=actor.to_local(rest.origin)
 var anchor=BoneAttachment3D.new();anchor.name="CulturalChestEquipment";anchor.bone_name="Chest";sk.add_child(anchor)
 var holder=Node3D.new();holder.name="NormalizedGear";anchor.add_child(holder)
 # Cancel the imported scalar and preserve actor-oriented shape at rest.
 holder.transform=rest.affine_inverse()*actor.global_transform*Transform3D(Basis.IDENTITY,pos)
 var h:float=actor.stature
 var scale0=h/1.85
 var shape_root=Node3D.new();shape_root.scale=Vector3.ONE*scale0;holder.add_child(shape_root)
 var metal=material(Color(.27,.34,.36),.66,.48)
 var gold=material(Color(.65,.40,.16),.64,.39)
 var blue=material(Color(.22,.79,.91),.28,.28,.8)
 var orange=material(Color(1.,.66,.21),.32,.31,.65)
 var cloth=material(Color(.12,.19,.22),.06,.90)
 var front=.24
 var back=-.27
 # Role-specific silhouettes: paired diver cylinders, lens-disc harness, or
 # compact insulated pack and tether reel. No changes to shape or AI.
 if id=="stormworks":
  casing(shape_root,Vector3(0,.0,back),Vector3(.44,.55,.22),metal)
  for side in [-1,1]:
   cylinder(shape_root,Vector3(side*.18,.06,back-.14),.085,.56,metal)
   for j in range(3):ring(shape_root,Vector3(side*.18,-.13+j*.15,back-.14),.10,blue)
  ring(shape_root,Vector3(0,0,front),.14,blue,Vector3(PI*.5,0,0))
 elif id=="silva":
  var leaf=material(Color(.31,.59,.35),.18,.68,.16)
  casing(shape_root,Vector3(0,.03,back),Vector3(.24,.46,.17),cloth)
  for side in [-1,1]:
   var prism=PrismMesh.new();prism.size=Vector3(.18,.38,.09)
   part(shape_root,prism,Vector3(side*.20,.06,front),Vector3(0,0,-side*.38),leaf)
   ring(shape_root,Vector3(side*.18,-.12,back),.10,gold)
 elif id=="embervault":
  var bronze=material(Color(.59,.28,.12),.67,.44)
  casing(shape_root,Vector3(0,0,front),Vector3(.42,.41,.14),bronze)
  ring(shape_root,Vector3(0,.02,front+.085),.13,orange,Vector3(PI*.5,0,0))
  for side in [-1,1]:casing(shape_root,Vector3(side*.31,.13,0),Vector3(.17,.23,.33),gold)
 elif id=="tide":
  if actor.role=="sentinel":
   for side in [-1,1]:
    cylinder(shape_root,Vector3(side*.27,.04,back),.095,.55,metal)
    ring(shape_root,Vector3(side*.27,.17,back),.108,blue)
   casing(shape_root,Vector3(0,-.09,back),Vector3(.42,.25,.16),gold)
  elif actor.role=="raider":
   cylinder(shape_root,Vector3(.29,-.04,back),.15,.56,metal)
   casing(shape_root,Vector3(-.19,.04,back),Vector3(.24,.28,.19),gold)
   ring(shape_root,Vector3(.29,.18,back),.16,orange)
  else:
   for side in [-1,1]:
    cylinder(shape_root,Vector3(side*.14,-.07,back),.083,.47,gold)
    ring(shape_root,Vector3(side*.14,-.20,back),.093,metal)
   casing(shape_root,Vector3(0,.13,back),Vector3(.40,.13,.19),cloth)
   ring(shape_root,Vector3(0,-.13,front),.08,blue,Vector3(PI*.5,0,0))
 elif id=="mirage":
  var rad=.21 if actor.role=="sentinel" else .12
  cylinder(shape_root,Vector3(0,.01,back),rad,.085,gold,Vector3(PI*.5,0,0))
  ring(shape_root,Vector3(0,.01,back-.052),rad*.9,orange,Vector3(PI*.5,0,0))
  casing(shape_root,Vector3(-.18,-.09,back),Vector3(.08,.33,.09),metal)
  ring(shape_root,Vector3(0,-.08,front),rad*.62,gold,Vector3(PI*.5,0,0))
  ring(shape_root,Vector3(0,-.08,front+.019),rad*.42,orange,Vector3(PI*.5,0,0))
 else:
  if actor.role=="beast":
   # Natural frozen mineral growths, not identical glowing robot hardware.
   # The larger White Horn has a pale dorsal crest; the Prowler has two
   # darker asymmetric scapular ridges. Both follow the actual chest pose.
   var white:bool=String(actor.slug).begins_with("frontier-detail")
   var ice=material(Color(.70,.86,.94) if white else Color(.21,.38,.48),.12,.63)
   var rim=material(Color(.36,.56,.68) if white else Color(.13,.25,.29),.10,.75)
   if white:
    for j in range(3):
     var spike=PrismMesh.new();spike.size=Vector3(.22-j*.035,.28+j*.065,.16)
     part(shape_root,spike,Vector3(0,-.15+j*.16,back-.06),Vector3(.75,PI,0),ice)
    for side in [-1,1]:
     var p=PrismMesh.new();p.size=Vector3(.22,.30,.16)
     part(shape_root,p,Vector3(side*.22,.12,back),Vector3(.5,PI,side*.3),rim)
   else:
    for side in [-1,1]:
     var p=PrismMesh.new();p.size=Vector3(.24,.34 if side>0 else .24,.19)
     part(shape_root,p,Vector3(side*.23,.08,back),Vector3(.48,PI,side*.25),ice)
     var small=PrismMesh.new();small.size=Vector3(.12,.16,.11)
     part(shape_root,small,Vector3(side*.16,-.14,back-.03),Vector3(.4,PI,side*.22),rim)
  else:
   casing(shape_root,Vector3(0,-.05,back),Vector3(.38,.42,.18),cloth)
   casing(shape_root,Vector3(0,.15,back),Vector3(.40,.08,.22),metal)
   for side in [-1,1]:
    casing(shape_root,Vector3(side*.13,-.06,front),Vector3(.06,.35,.05),cloth)
   cylinder(shape_root,Vector3(.21,-.16,back),.10,.12,gold,Vector3(0,0,PI*.5))
   ring(shape_root,Vector3(.29,-.16,back),.11,blue,Vector3(0,0,PI*.5))
 actor.set_meta("culture_gear",id+"_"+str(actor.role));actor.set_meta("culture_gear_anchor",anchor)
 return true
