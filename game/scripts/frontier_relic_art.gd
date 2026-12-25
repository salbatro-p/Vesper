extends RefCounted
## Shared distinct geometry silhouettes for expedition relics. No pre-rendered fiction.
const PALETTES=[Color(.3,.82,1),Color(.9,.72,.26),Color(.18,.92,.8),Color(.42,.94,.33),Color(.77,.45,1),Color(.78,.95,.62),Color(.83,.42,.18),Color(1,.27,.15),Color(.98,.81,.43)]
static func part(root:Node3D,mesh:Mesh,mat:Material,pos:Vector3=Vector3.ZERO,rot:Vector3=Vector3.ZERO)->MeshInstance3D:
 var n=MeshInstance3D.new();n.mesh=mesh;n.material_override=mat;n.position=pos;n.rotation_degrees=rot;root.add_child(n);return n
static func sphere(x:float)->SphereMesh:
 var s=SphereMesh.new();s.radius=x;s.height=x*2;s.radial_segments=20;s.rings=12;return s
static func ring(r:float,thick:float)->TorusMesh:
 var t=TorusMesh.new();t.inner_radius=r-thick;t.outer_radius=r;t.rings=28;t.ring_segments=8;return t
static func box(size0:Vector3)->BoxMesh:
 var b=BoxMesh.new();b.size=size0;return b
static func crystal(size0:Vector3)->PrismMesh:
 var p=PrismMesh.new();p.size=size0;return p
static func create(id:int)->Node3D:
 var root=Node3D.new()
 var metal=StandardMaterial3D.new();metal.albedo_color=Color(.12,.16,.19);metal.roughness=.32;metal.metallic=.72
 var glow=StandardMaterial3D.new();glow.albedo_color=PALETTES[id];glow.emission_enabled=true;glow.emission=PALETTES[id];glow.emission_energy_multiplier=1.6;glow.metallic=.32;glow.roughness=.27
 match id:
  0: # core with three-axis containment
   part(root,sphere(.20),glow)
   for rot in [Vector3(90,0,0),Vector3(0,0,90),Vector3(0,0,0)]:part(root,ring(.36,.065),metal,Vector3.ZERO,rot)
  1: # insulated coil with gold winding
   var cy=CylinderMesh.new();cy.top_radius=.20;cy.bottom_radius=.20;cy.height=.60;cy.radial_segments=16
   part(root,cy,metal)
   for j in range(5):part(root,ring(.30,.075),glow,Vector3(0,-.24+j*.12,0))
  2: # relay cell
   part(root,box(Vector3(.36,.65,.27)),metal)
   for side in [-1,1]:
    part(root,box(Vector3(.24,.49,.03)),glow,Vector3(0,0,side*.15))
    part(root,box(Vector3(.48,.10,.32)),metal,Vector3(0,side*.30,0))
  3: # living heart
   for j in range(5):
    var ang=j*TAU/5;part(root,crystal(Vector3(.2,.53,.19)),glow,Vector3(cos(ang)*.14,-.06,sin(ang)*.14),Vector3(0,rad_to_deg(ang),19))
   part(root,sphere(.20),metal,Vector3(0,-.19,0))
  4: # inscribed rune plate
   part(root,box(Vector3(.49,.48,.105)),metal,Vector3.ZERO,Vector3(0,0,45))
   for i in range(3):part(root,box(Vector3(.31,.035,.026)),glow,Vector3(0,-.13+i*.13,.068),Vector3(0,0,35 if i!=1 else -35))
  5: # spore lens
   part(root,ring(.36,.1),metal,Vector3.ZERO,Vector3(90,0,0))
   var s=sphere(.25);var p=part(root,s,glow);p.scale.z=.25
   part(root,box(Vector3(.1,.31,.12)),metal,Vector3(0,-.39,0))
  6: # angular ash plate
   part(root,crystal(Vector3(.65,.58,.13)),metal,Vector3.ZERO,Vector3(0,0,180))
   part(root,crystal(Vector3(.43,.40,.08)),glow,Vector3(0,.02,.08),Vector3(0,0,180))
  7: # ember shard
   for i in range(3):part(root,crystal(Vector3(.24,.65-i*.11,.21)),glow,Vector3((i-1)*.16,i*.04,0),Vector3(0,i*47,(i-1)*18))
  8: # crown sigil
   part(root,ring(.4,.08),metal)
   for i in range(6):
    var a=i*TAU/6;part(root,crystal(Vector3(.16,.40,.15)),glow,Vector3(cos(a)*.29,.18,sin(a)*.29),Vector3(0,rad_to_deg(-a),0))
   part(root,sphere(.19),glow,Vector3(0,.06,0))
 return root
