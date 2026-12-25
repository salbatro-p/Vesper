extends RefCounted
## Shared authored gate grammar: measured stonework, actual double doors, and
## nine different cultural silhouettes. All dimensions are metres from the
## entrance threshold; +Z leads INTO the court. Art does not decide eligibility.
const WIDTH:=6.4
const HALF:=WIDTH*.5
const STYLES={
 "clockwork":{"skin":"cobblestone_floor_04","trim_skin":"gunmetal","door_skin":"gunmetal","stone":Color(.40,.46,.48),"trim":Color(.65,.45,.25),"door":Color(.35,.42,.46),"roof":Color(.21,.27,.30),"accent":Color(.22,.85,1),"spring":4.0,"rise":3.0,"tower":14.4,"kind":0,"guard":"frontier-detail-black-humanoid-robot","guard_height":2.15},
 "verdant":{"skin":"seaworn_sandstone_brick","trim_skin":"weathered_planks","door_skin":"weathered_planks","stone":Color(.49,.57,.40),"trim":Color(.42,.34,.18),"door":Color(.40,.42,.23),"roof":Color(.21,.35,.17),"accent":Color(.55,1,.64),"spring":3.8,"rise":3.7,"tower":15.8,"kind":1,"guard":"rift-detail-female-elf-warrior","guard_height":1.92},
 "cairn":{"skin":"red_sandstone_pavement","trim_skin":"bronze","door_skin":"weathered_planks","stone":Color(.73,.50,.32),"trim":Color(.82,.61,.33),"door":Color(.38,.24,.14),"roof":Color(.43,.28,.18),"accent":Color(1,.55,.22),"spring":4.1,"rise":2.4,"tower":15.2,"kind":2,"guard":"frontier-detail-fantasy-giant-with-club","guard_height":2.68},
 "tide":{"skin":"seaworn_sandstone_brick","trim_skin":"bronze","door_skin":"weathered_planks","stone":Color(.48,.57,.52),"trim":Color(.28,.47,.42),"door":Color(.24,.37,.39),"roof":Color(.16,.30,.34),"accent":Color(.24,.94,.86),"spring":3.7,"rise":3.1,"tower":13.4,"kind":3,"guard":"rift-detail-factory-worker-character","guard_height":1.92},
 "mirage":{"skin":"large_sandstone_blocks","trim_skin":"large_sandstone_blocks","door_skin":"weathered_planks","stone":Color(.97,.80,.57),"trim":Color(.87,.67,.40),"door":Color(.43,.28,.14),"roof":Color(.71,.48,.27),"accent":Color(1,.78,.37),"spring":4.15,"rise":3.6,"tower":16.0,"kind":4,"guard":"rift-detail-fantasy-dwarf-king","guard_height":2.05},
 "astral":{"skin":"marble_cliff_01","trim_skin":"silver","door_skin":"silver","stone":Color(.39,.49,.60),"trim":Color(.40,.52,.66),"door":Color(.31,.39,.54),"roof":Color(.18,.31,.47),"accent":Color(.69,.80,1),"spring":4.5,"rise":3.9,"tower":19.0,"kind":5,"guard":"rift-detail-fantasy-dwarf-king","guard_height":1.78},
 "stormworks":{"skin":"gunmetal","trim_skin":"silver","door_skin":"gunmetal","stone":Color(.31,.40,.47),"trim":Color(.37,.47,.55),"door":Color(.23,.34,.43),"roof":Color(.18,.26,.32),"accent":Color(.27,.87,1),"spring":4.1,"rise":3.1,"tower":19.7,"kind":6,"guard":"frontier-detail-black-humanoid-robot","guard_height":2.30},
 "silva":{"skin":"weathered_planks","trim_skin":"seaworn_sandstone_brick","door_skin":"weathered_planks","stone":Color(.48,.40,.26),"trim":Color(.52,.64,.40),"door":Color(.42,.33,.18),"roof":Color(.28,.44,.22),"accent":Color(.53,1,.68),"spring":4.0,"rise":4.2,"tower":18.4,"kind":7,"guard":"rift-detail-female-elf-warrior","guard_height":1.92},
 "embervault":{"skin":"large_sandstone_blocks","trim_skin":"bronze","door_skin":"bronze","stone":Color(.69,.37,.25),"trim":Color(.91,.63,.29),"door":Color(.36,.19,.13),"roof":Color(.43,.23,.14),"accent":Color(1,.50,.20),"spring":4.35,"rise":2.65,"tower":19.5,"kind":8,"guard":"rift-detail-fantasy-dwarf-king","guard_height":1.83}
}
var material_cache:Dictionary={}
var detail_batches:Dictionary={}
var unit_meshes:Dictionary={}
var _guard_assets:Dictionary={}

func _material(name:String,skin:String,tint:Color,metal:float=.0,emit:float=.0)->StandardMaterial3D:
 var key="%s/%s/%s/%.2f/%.2f"%[name,skin,tint,metal,emit]
 if material_cache.has(key):return material_cache[key]
 var mat:=StandardMaterial3D.new()
 mat.resource_name=name;mat.albedo_color=tint.lightened(.16) if skin!="" else tint;mat.roughness=.83 if metal<.3 else .52;mat.metallic=metal
 if name.begins_with("astral") or name.begins_with("stormworks"):
  mat.albedo_color=tint;mat.roughness=.92;mat.metallic=minf(metal,.23);mat.metallic_specular=.23
 if skin!="":
  var prefix="res://assets/textures/p12b/"+skin+"/"
  var albedo=prefix+"Diffuse.jpg";var normal=prefix+"nor_gl.jpg";var rough=prefix+"Rough.jpg"
  if skin in ["gunmetal","bronze","silver"]:
   prefix="res://assets/textures/forge/"+skin+"_";albedo=prefix+"albedo.png";normal=prefix+"normal.png";rough=prefix+"roughness.png"
  if ResourceLoader.exists(albedo):mat.albedo_texture=load(albedo)
  if ResourceLoader.exists(normal):mat.normal_enabled=true;mat.normal_texture=load(normal);mat.normal_scale=.72
  if ResourceLoader.exists(rough) and not name.begins_with("astral") and not name.begins_with("stormworks"):mat.roughness_texture=load(rough)
  mat.uv1_triplanar=true;mat.uv1_world_triplanar=true;mat.uv1_scale=Vector3.ONE*(.31 if metal<.3 else .56);mat.uv1_triplanar_sharpness=4.0
 if emit>0:mat.emission_enabled=true;mat.emission=tint;mat.emission_energy_multiplier=emit
 material_cache[key]=mat
 return mat

func _mesh_kind(kind:String)->Mesh:
 if unit_meshes.has(kind):return unit_meshes[kind]
 var m:Mesh
 if kind=="box":m=BoxMesh.new()
 elif kind=="sphere":
  var s:=SphereMesh.new();s.radius=.5;s.height=1;s.radial_segments=10;s.rings=5;m=s
 elif kind=="cone":
  var c:=CylinderMesh.new();c.top_radius=0.0;c.bottom_radius=.5;c.height=1.0;c.radial_segments=10;m=c
 elif kind=="oct":
  var c:=CylinderMesh.new();c.top_radius=.5;c.bottom_radius=.5;c.height=1.0;c.radial_segments=8;m=c
 else:
  var c:=CylinderMesh.new();c.top_radius=.5;c.bottom_radius=.5;c.height=1.0;c.radial_segments=12;m=c
 unit_meshes[kind]=m
 return m

func _detail(parent:Node3D,p:Vector3,size:Vector3,mat:Material,rot:Vector3=Vector3.ZERO,kind:String="box",dist:float=64.0)->void:
 var key="%s/%s/%s/%d"%[parent.get_instance_id(),mat.get_instance_id(),kind,int(dist)]
 if not detail_batches.has(key):detail_batches[key]={"parent":parent,"mat":mat,"mesh":_mesh_kind(kind),"transforms":[],"dist":dist}
 var batch:Dictionary=detail_batches[key]
 batch.transforms.append(Transform3D(Basis.from_euler(rot).scaled_local(size),p))

func _flush()->int:
 var count:=0
 for key in detail_batches:
  var b:Dictionary=detail_batches[key]
  if not is_instance_valid(b.parent) or b.transforms.is_empty():continue
  var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=b.mesh;mm.instance_count=b.transforms.size()
  for i in range(mm.instance_count):mm.set_instance_transform(i,b.transforms[i])
  var node:=MultiMeshInstance3D.new();node.name="FacadeDetail_"+str(count);node.multimesh=mm;node.material_override=b.mat;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  node.visibility_range_end=b.dist;node.visibility_range_end_margin=3.0
  b.parent.add_child(node);count+=mm.instance_count
 detail_batches.clear()
 return count

func _solid(parent:Node3D,p:Vector3,size:Vector3,mat:Material,label:String="Masonry",rot:Vector3=Vector3.ZERO)->StaticBody3D:
 var body:=StaticBody3D.new();body.name=label;body.collision_layer=1;body.collision_mask=0;parent.add_child(body);body.position=p;body.rotation=rot
 var b:=BoxMesh.new();b.size=size
 var visual:=MeshInstance3D.new();visual.mesh=b;visual.material_override=mat;body.add_child(visual)
 var shape:=BoxShape3D.new();shape.size=size
 var col:=CollisionShape3D.new();col.shape=shape;body.add_child(col)
 body.set_meta("fortress_solid",true)
 return body

func _segment(parent:Node3D,a:Vector3,b:Vector3,radius:float,mat:Material,kind:String="round",distance:float=72.0)->void:
 var delta=b-a
 if delta.length()<.001:return
 var direction=delta.normalized();var right=direction.cross(Vector3.UP if absf(direction.y)<.98 else Vector3.RIGHT).normalized();var back=right.cross(direction).normalized()
 var basis:=Basis(right,direction,back)
 var key="%s/%s/%s/%d"%[parent.get_instance_id(),mat.get_instance_id(),kind,int(distance)]
 if not detail_batches.has(key):detail_batches[key]={"parent":parent,"mat":mat,"mesh":_mesh_kind(kind),"transforms":[],"dist":distance}
 var batch:Dictionary=detail_batches[key]
 batch.transforms.append(Transform3D(basis.scaled_local(Vector3(radius*2,delta.length(),radius*2)),(a+b)*.5))

func _ring(parent:Node3D,p:Vector3,radius:float,thickness:float,mat:Material,vertical:bool=true,dist:float=85.0)->MeshInstance3D:
 var t:=TorusMesh.new();t.inner_radius=radius-thickness*.5;t.outer_radius=radius+thickness*.5;t.rings=32;t.ring_segments=6
 var mi:=MeshInstance3D.new();mi.mesh=t;mi.material_override=mat;mi.position=p
 if vertical:mi.rotation.x=PI*.5
 mi.visibility_range_end=dist;mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;parent.add_child(mi)
 return mi

func _top(st:Dictionary,x:float,rad:float=HALF)->float:
 var q=clampf(absf(x)/rad,0,1)
 if int(st.kind) in [2,8]:return float(st.spring)+float(st.rise)*(1.-q*q)
 if int(st.kind) in [5,7]:return float(st.spring)+float(st.rise)*pow(1.-q,.55)
 return float(st.spring)+float(st.rise)*sqrt(maxf(0.,1.-q*q))

func _point(st:Dictionary,t:float,r:float,extra:float)->Vector2:
 var x=cos(t)*r
 var y=_top(st,x,r)+extra*sin(t)
 return Vector2(x,y)

func _quad(stool:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3)->void:
 # SurfaceTool generates flat outer normals. Two triangles per quad.
 for v in [a,b,c,a,c,d]:
  stool.set_uv(Vector2(v.x*.22,v.y*.22));stool.add_vertex(v)

func _face(stool:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,normal:Vector3)->void:
 # Godot's front faces are clockwise. Force every extruded polygon face
 # to have the authored outward direction, including the mirrored door.
 if (b-a).cross(c-a).dot(normal)>0.0:_quad(stool,a,d,c,b)
 else:_quad(stool,a,b,c,d)

func _arch(parent:Node3D,st:Dictionary,inner:float,outer:float,depth:float,offset_z:float,mat:Material,pieces:int=22)->void:
 var mesh:=SurfaceTool.new();mesh.begin(Mesh.PRIMITIVE_TRIANGLES);mesh.set_smooth_group(-1)
 var f=offset_z-depth*.5;var b=offset_z+depth*.5
 for i in range(pieces):
  var t0=PI*float(i)/float(pieces)+.007;var t1=PI*float(i+1)/float(pieces)-.007
  var a=_point(st,t0,inner,0.);var q=_point(st,t1,inner,0.);var c=_point(st,t1,outer,outer-inner);var d=_point(st,t0,outer,outer-inner)
  var af=Vector3(a.x,a.y,f);var qf=Vector3(q.x,q.y,f);var cf=Vector3(c.x,c.y,f);var df=Vector3(d.x,d.y,f)
  var ab=Vector3(a.x,a.y,b);var qb=Vector3(q.x,q.y,b);var cb=Vector3(c.x,c.y,b);var db=Vector3(d.x,d.y,b)
  var t=(t0+t1)*.5;var radial=Vector3(cos(t),sin(t),0);var tangent=Vector3(-sin(t),cos(t),0)
  _face(mesh,af,qf,cf,df,Vector3.FORWARD);_face(mesh,ab,db,cb,qb,Vector3.BACK);_face(mesh,af,ab,qb,qf,-radial);_face(mesh,df,cf,cb,db,radial);_face(mesh,af,df,db,ab,-tangent);_face(mesh,qf,qb,cb,cf,tangent)
 mesh.generate_normals()
 var mi:=MeshInstance3D.new();mi.mesh=mesh.commit();mi.material_override=mat;mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON;parent.add_child(mi)

func _spandrel(parent:Node3D,st:Dictionary,mat:Material)->void:
 # Masonry is continuous from the arch profiles into the lintel. This
 # infill fixes the sky slivers at the shoulders of the first visual pass.
 var m:=SurfaceTool.new();m.begin(Mesh.PRIMITIVE_TRIANGLES);m.set_smooth_group(-1)
 var roof_y=float(st.spring)+float(st.rise)+.14
 var n:=40
 for i in range(n):
  var x0=-HALF+2.*HALF*float(i)/n;var x1=-HALF+2.*HALF*float(i+1)/n
  var y0=_top(st,x0);var y1=_top(st,x1)
  var a=Vector3(x0,y0,-1.53);var b=Vector3(x1,y1,-1.53);var c=Vector3(x1,roof_y,-1.53);var d=Vector3(x0,roof_y,-1.53)
  var ab=a+Vector3(0,0,3.06);var bb=b+Vector3(0,0,3.06);var cb=c+Vector3(0,0,3.06);var db=d+Vector3(0,0,3.06)
  _face(m,a,b,c,d,Vector3.FORWARD);_face(m,ab,bb,cb,db,Vector3.BACK)
  _face(m,a,ab,bb,b,Vector3.DOWN);_face(m,d,c,cb,db,Vector3.UP)
 m.generate_normals()
 var body:=StaticBody3D.new();body.name="SolidArchSpandrel";body.collision_layer=1;body.collision_mask=0;body.set_meta("fortress_solid",true);parent.add_child(body)
 var mi:=MeshInstance3D.new();mi.mesh=m.commit();mi.material_override=mat;body.add_child(mi)
 var col:=CollisionShape3D.new();var shape=mi.mesh.create_trimesh_shape()
 if shape is ConcavePolygonShape3D:shape.backface_collision=true
 col.shape=shape;body.add_child(col)

func _door_panel(parent:Node3D,st:Dictionary,x0_in:float,x1_in:float,mat:Material)->void:
 var x0=minf(x0_in,x1_in);var x1=maxf(x0_in,x1_in)
 var m:=SurfaceTool.new();m.begin(Mesh.PRIMITIVE_TRIANGLES);m.set_smooth_group(-1)
 # Polygon extruded; plank heights follow the actual aperture profile.
 var y0=_top(st,signf(x0)*(HALF-absf(x0)))-.12
 var y1=_top(st,signf(x1)*(HALF-absf(x1)))-.12
 if absf(x0)<.00001:y0=float(st.spring)-.12
 if absf(x1)<.00001:y1=float(st.spring)-.12
 var a=Vector3(x0,.10,-.19);var b=Vector3(x1,.10,-.19);var c=Vector3(x1,y1,-.19);var d=Vector3(x0,y0,-.19)
 var a2=a+Vector3(0,0,.38);var b2=b+Vector3(0,0,.38);var c2=c+Vector3(0,0,.38);var d2=d+Vector3(0,0,.38)
 _face(m,a,d,c,b,Vector3.FORWARD);_face(m,a2,b2,c2,d2,Vector3.BACK);_face(m,a,b,b2,a2,Vector3.DOWN);_face(m,d,d2,c2,c,Vector3.UP);_face(m,a,a2,d2,d,Vector3.LEFT);_face(m,b,c,c2,b2,Vector3.RIGHT)
 m.generate_normals()
 var mi:=MeshInstance3D.new();mi.mesh=m.commit();mi.material_override=mat;parent.add_child(mi)

func _doors(root:Node3D,st:Dictionary,door:Material,trim:Material,shadow:Material,glow:Material)->Array:
 var leaves:Array=[]
 for side in [-1,1]:
  var leaf:=StaticBody3D.new();leaf.name="DoorLeft" if side<0 else "DoorRight";leaf.collision_layer=1;leaf.collision_mask=0;root.add_child(leaf);leaf.position=Vector3(float(side)*HALF,0,0);leaf.set_meta("fortress_door",true)
  var s=-float(side);var n:=8
  for j in range(n):
   var a=s*float(j)*HALF/n;var b=s*float(j+1)*HALF/n
   _door_panel(leaf,st,a,b,door)
   # Painted seam grooves, not open-air gaps: planks remain closed.
   if j>0:
    var hgroove=_top(st,s*(HALF-absf(a)))-.48
    _detail(leaf,Vector3(a,hgroove*.5+.18,-.196),Vector3(.035,hgroove,.015),shadow,Vector3.ZERO,"box",55)
   _detail(leaf,Vector3((a+b)*.5,.32,-.235),Vector3(absf(b-a),.37,.15),trim,Vector3.ZERO,"box",40)
  # Rigid colliders match the lower walkable aperture, and overlap slightly at centre.
  var shape:=BoxShape3D.new();shape.size=Vector3(HALF+.05,float(st.spring)+.30,.42)
  var col:=CollisionShape3D.new();col.name="DoorBlocker";col.shape=shape;col.position=Vector3(s*HALF*.5,(float(st.spring)+.3)*.5,0);leaf.add_child(col)
  # A second collider closes the upper central half of the arched leaf.
  var upper:=BoxShape3D.new();upper.size=Vector3(HALF*.50,float(st.rise)*.74,.42)
  var topcol:=CollisionShape3D.new();topcol.name="DoorArchBlocker";topcol.shape=upper;topcol.position=Vector3(s*HALF*.75,float(st.spring)+float(st.rise)*.35,0);leaf.add_child(topcol)
  for h in [1.16,2.95,float(st.spring)-.31]:
   _detail(leaf,Vector3(s*HALF*.5,h,-.25),Vector3(HALF-.04,.19,.17),trim,Vector3.ZERO,"box",70)
   _detail(leaf,Vector3(s*HALF*.5,h,.25),Vector3(HALF-.04,.17,.13),trim,Vector3.ZERO,"box",55)
   for j in range(7):
    _detail(leaf,Vector3(s*(.20+j*.46),h,-.365),Vector3.ONE*.145,shadow,Vector3.ZERO,"sphere",42)
  _detail(leaf,Vector3(s*(HALF-.12),float(st.spring)*.54,-.24),Vector3(.17,float(st.spring)*.99,.13),trim,Vector3.ZERO,"box",70)
  _detail(leaf,Vector3(s*.2,1.9,-.29),Vector3(.36,2.9,.16),trim,Vector3.ZERO,"box",60)
  var handle_at=Vector3(s*(HALF-.72),1.96,-.41)
  _detail(leaf,handle_at+Vector3(0,0,.085),Vector3(.46,.54,.13),shadow,Vector3.ZERO,"box",40)
  _ring(leaf,handle_at,.18,.055,trim,true,38)
  if int(st.kind) in [0,5,6,8]:_detail(leaf,Vector3(s*1.5,float(st.spring)+.5,-.26),Vector3(.12,.86,.08),glow,Vector3(0,0,-s*PI*.25),"box",55)
  leaves.append(leaf)
 return leaves

func _column(root:Node3D,x:float,z:float,h:float,r:float,mat:Material,trim:Material,kind:String="oct")->void:
 _detail(root,Vector3(x,h*.5,z),Vector3(r*2,h,r*2),mat,Vector3.ZERO,kind,160)
 _detail(root,Vector3(x,.24,z),Vector3(r*2.55,.48,r*2.55),trim,Vector3.ZERO,"oct",130)
 for yy in [h*.23,h*.66,h-.19]:
  _detail(root,Vector3(x,yy,z),Vector3(r*2.22,.23,r*2.22),trim,Vector3.ZERO,"oct",130)

func _banner(root:Node3D,x:float,y:float,mat:Material,trim:Material,glow:Material,wide:float=1.55)->void:
 # Subtle folded cloth silhouette rather than flat billboards. Four facets share a material.
 _detail(root,Vector3(x,y+1.63,-2.78),Vector3(wide+.30,.12,.13),trim,Vector3.ZERO,"round",75)
 for i in range(5):
  var dx=(i-2)*wide/5.
  _detail(root,Vector3(x+dx,y-.08*(i%2),-2.84-.06*sin(float(i)*1.3)),Vector3(wide/5.+.015,3.03-.13*absf(i-2),.045),mat,Vector3(0,.055*(i-2),0),"box",90)
 _ring(root,Vector3(x,y+.27,-2.94),wide*.22,.045,glow,true,63)
 _detail(root,Vector3(x,y+.27,-2.96),Vector3(.08,wide*.33,.055),glow,Vector3(0,0,PI*.25),"box",60)
 _detail(root,Vector3(x,y+.27,-2.96),Vector3(.08,wide*.33,.055),glow,Vector3(0,0,-PI*.25),"box",60)

func _lantern(root:Node3D,x:float,y:float,metal:Material,glow:Material)->void:
 _segment(root,Vector3(x,y+.51,-2.05),Vector3(x,y+.51,-2.95),.07,metal)
 _segment(root,Vector3(x,y+.51,-2.95),Vector3(x,y+.10,-2.95),.045,metal)
 _detail(root,Vector3(x,y-.18,-2.95),Vector3(.32,.59,.32),glow,Vector3.ZERO,"oct",55)
 for dx in [-.19,.19]:
  for dz in [-.19,.19]:
   _detail(root,Vector3(x+dx,y-.17,-2.95+dz),Vector3(.055,.64,.055),metal,Vector3.ZERO,"box",48)
 _detail(root,Vector3(x,y+.20,-2.95),Vector3(.48,.26,.48),metal,Vector3.ZERO,"cone",60)
 _detail(root,Vector3(x,y-.51,-2.95),Vector3(.45,.11,.45),metal,Vector3.ZERO,"oct",60)

func _cylinder_solid(parent:Node3D,p:Vector3,r:float,h:float,mat:Material,label:String="RoundMasonry",sides:int=16)->StaticBody3D:
 var body:=StaticBody3D.new();body.name=label;body.collision_layer=1;body.collision_mask=0;parent.add_child(body);body.position=p
 var mesh:=CylinderMesh.new();mesh.top_radius=r;mesh.bottom_radius=r;mesh.height=h;mesh.radial_segments=sides
 var visual:=MeshInstance3D.new();visual.mesh=mesh;visual.material_override=mat;body.add_child(visual)
 var shape:=CylinderShape3D.new();shape.radius=r;shape.height=h
 var col:=CollisionShape3D.new();col.shape=shape;body.add_child(col);body.set_meta("fortress_solid",true)
 return body

func _masonry_band(root:Node3D,x:float,y:float,w:float,d:float,trim:Material)->void:
 _detail(root,Vector3(x,y,.10),Vector3(w+.25,.33,d+.28),trim,Vector3.ZERO,"box",240)

func _round_band(root:Node3D,x:float,y:float,r:float,trim:Material)->void:
 _detail(root,Vector3(x,y,.1),Vector3(r*2.17,.33,r*2.17),trim,Vector3.ZERO,"round",235)

func _tower_windows(root:Node3D,x:float,h:float,z:float,trim:Material,shadow:Material,glow:Material=null)->void:
 for yy in [h*.32,h*.58]:
  _detail(root,Vector3(x,yy,z),Vector3(.68,1.48,.06),shadow,Vector3.ZERO,"box",102)
  _detail(root,Vector3(x,yy-.83,z-.05),Vector3(.94,.17,.25),trim,Vector3.ZERO,"box",85)
  _detail(root,Vector3(x,yy+.82,z-.05),Vector3(.91,.18,.18),trim,Vector3.ZERO,"box",95)
  if glow!=null:_detail(root,Vector3(x,yy,z-.05),Vector3(.24,1.11,.045),glow,Vector3.ZERO,"box",70)

func _pipe_run(root:Node3D,a:Vector3,b:Vector3,r:float,mat:Material,flange:Material)->void:
 _segment(root,a,b,r,mat,"round",195)
 var d=b-a;var n=maxi(1,roundi(d.length()/3.0));var direction=d.normalized()
 for j in range(n+1):
  var p=a+d*float(j)/n
  _segment(root,p-direction*.10,p+direction*.10,r*1.32,flange,"oct",158)

func _batten_gallery(root:Node3D,x:float,w:float,y:float,z:float,wood:Material,metal:Material)->void:
 _detail(root,Vector3(x,y,z),Vector3(w,.30,1.44),wood,Vector3.ZERO,"box",170)
 var n=maxi(3,ceili(w/1.75))
 for j in range(n+1):
  var xx=x-w*.5+j*w/n
  _detail(root,Vector3(xx,y+.64,z-.63),Vector3(.12,1.12,.12),metal,Vector3.ZERO,"box",125)
  _segment(root,Vector3(xx,y-1.2,z+.61),Vector3(xx,y-.17,z-.63),.09,wood,"box",120)
  if j<n:
   _segment(root,Vector3(xx,y+.28,z-.63),Vector3(xx+w/n,y+1.06,z-.63),.065,wood,"box",120)
   _segment(root,Vector3(xx+w/n,y+.28,z-.63),Vector3(xx,y+1.06,z-.63),.065,wood,"box",120)
 _detail(root,Vector3(x,y+1.18,z-.63),Vector3(w,.12,.15),wood,Vector3.ZERO,"box",145)

func _wing(root:Node3D,st:Dictionary,wide:float,stone:Material,trim:Material,shadow:Material,glow:Material)->void:
 var k=int(st.kind)
 # Unique rampart rhythms. Height varies by cultural architecture, not a
 # texture swap: terraced bastion, canal rotunda, timber palisade, factory slab.
 var heights=[[8.2,9.5,7.8],[8.4,8.0,9.1],[9.9,8.9,7.9],[8.7,8.0,8.2],[9.1,8.4,9.1],[8.0,8.8,9.7],[10.6,8.8,9.3],[8.1,8.2,8.9],[10.8,9.4,8.7]][k]
 for side in [-1,1]:
  var span=maxf(0.,wide-10.5)
  if span<=.05:continue
  var nseg=3
  for q in range(nseg):
   var a=10.5+span*float(q)/nseg;var b=10.5+span*float(q+1)/nseg
   var x=float(side)*(a+b)*.5
   var height=float(heights[q if side<0 else nseg-1-q])
   if k in [0,3,5,6]:height+=.65 if side<0 and q==0 else 0.
   var depth=4.1 if k in [2,6,8] else 3.45 if k in [0,3,4,5] else 3.1
   var front=.10-depth*.5
   _solid(root,Vector3(x,height*.5,.1),Vector3((b-a)+.06,height,depth),stone,"EnclosureWing")
   _detail(root,Vector3(x,height-.22,.08),Vector3(b-a+.13,.45,depth+.39),trim,Vector3.ZERO,"box",240)
   _detail(root,Vector3(x,.31,.08),Vector3(b-a+.10,.61,depth+.29),trim,Vector3.ZERO,"box",180)
   var panels=maxi(1,ceili((b-a)/4.7));var cell=(b-a)/panels
   for j in range(panels):
    var xx=float(side)*(a+(j+.5)*cell)
    if k==0:
     _detail(root,Vector3(xx,height*.43,front-.10),Vector3(.44,height*.80,.34),trim,Vector3.ZERO,"box",150)
     var hy=height*.61
     _detail(root,Vector3(xx,hy,front-.29),Vector3(1.77,1.45,.12),shadow,Vector3.ZERO,"box",115)
     for f in range(4):_detail(root,Vector3(xx,hy-.50+f*.31,front-.40),Vector3(1.70,.07,.10),trim,Vector3.ZERO,"box",90)
     _pipe_run(root,Vector3(xx-cell*.47,height*.30,front-.42),Vector3(xx+cell*.47,height*.30,front-.42),.13,trim,shadow)
     if j%2==0:_detail(root,Vector3(xx,height+.51,.06),Vector3(.75,1.02,.75),shadow,Vector3.ZERO,"oct",185)
    elif k==1:
     # Irregular climbing roots over a masonry wall, soft foliage on crown.
     var slope_x=xx+float(side)*(.7*sin(x+j))
     _segment(root,Vector3(xx,.30,front-.38),Vector3(slope_x,height*.76,front-.32),.25,trim,"oct",140)
     _segment(root,Vector3(slope_x,height*.76,front-.32),Vector3(xx+float(side)*.85,height+.28,front-.15),.16,trim,"oct",140)
     for f in range(3):_detail(root,Vector3(xx+(f-1)*.48,height+.26+.20*sin(f),.02),Vector3(.90,.8+.17*f,1.00),trim,Vector3.ZERO,"sphere",150)
    elif k in [2,8]:
     # Broad stepped stone apron and narrow slit, with deliberate slope.
     var lean=-float(side)*.035
     _detail(root,Vector3(xx,height*.34,front-.39),Vector3(1.15,height*.67,.87),trim,Vector3(0,0,lean),"box",185)
     _detail(root,Vector3(xx,height*.73,front-.10),Vector3(.19,1.30,.07),shadow,Vector3.ZERO,"box",76)
     _detail(root,Vector3(xx,height+.40,.10),Vector3(1.32,.80,1.65),stone,Vector3.ZERO,"box",190)
     if k==8:_detail(root,Vector3(xx,height+.91,.10),Vector3(1.03,.25,1.27),trim,Vector3.ZERO,"box",190)
    elif k==3:
     # Canals had rounded seawalls, arched buttresses and signal bollards.
     _detail(root,Vector3(xx,height*.45,front-.23),Vector3(1.18,height*.85,1.02),trim,Vector3.ZERO,"round",165)
     _detail(root,Vector3(xx,height*.69,front-.76),Vector3(.17,1.14,.08),shadow,Vector3.ZERO,"box",85)
     _detail(root,Vector3(xx,height+.55,front+.11),Vector3(.49,1.12,.49),trim,Vector3.ZERO,"round",180)
     for s0 in [-1.,1.]:
      var delta=s0*cell*.27
      _detail(root,Vector3(xx+delta,height+.16,.55),Vector3(cell*.32,.35,1.25),stone,Vector3.ZERO,"box",190)
    elif k==4:
     # Alternating Merlon silhouette, carved sandstone recessed pilasters.
     _detail(root,Vector3(xx,height*.50,front-.16),Vector3(.65,height*.94,.44),trim,Vector3.ZERO,"box",145)
     _detail(root,Vector3(xx,height*.67,front-.42),Vector3(.19,1.30,.08),shadow,Vector3.ZERO,"box",85)
     for s0 in [-1.,1.]:_detail(root,Vector3(xx+s0*cell*.27,height+.45,-.05),Vector3(.82,.90,1.15),stone,Vector3.ZERO,"box",170)
    elif k==5:
     # Quiet observatory wing: dark crystalline plinths, thin metallic stars.
     _detail(root,Vector3(xx,height*.45,front-.20),Vector3(.48,height*.84,.45),trim,Vector3.ZERO,"box",155)
     _detail(root,Vector3(xx,height*.74,front-.50),Vector3(.26,1.40,.14),shadow,Vector3.ZERO,"box",75)
     _detail(root,Vector3(xx,height+.66,.06),Vector3(.65,1.32,.65),trim,Vector3.ZERO,"cone",165)
    elif k==6:
     # Heavy engineering slabs with ventilation registers.
     _detail(root,Vector3(xx,height*.50,front-.34),Vector3(.79,height*.97,.78),trim,Vector3.ZERO,"box",155)
     var yy=height*.59
     _detail(root,Vector3(xx,yy,front-.81),Vector3(1.70,1.89,.10),shadow,Vector3.ZERO,"box",112)
     for i in range(6):_detail(root,Vector3(xx,yy-.75+i*.30,front-.89),Vector3(1.62,.12,.13),trim,Vector3.ZERO,"box",93)
     _pipe_run(root,Vector3(xx-cell*.47,height*.27,front-.72),Vector3(xx+cell*.47,height*.27,front-.72),.19,trim,shadow)
     _detail(root,Vector3(xx,height+.58,.06),Vector3(.83,1.16,.83),shadow,Vector3.ZERO,"oct",215)
     if j%2==0:_detail(root,Vector3(xx,height+.62,.55),Vector3(.07,.83,.07),glow,Vector3.ZERO,"box",120)
    else:
     # Silva was timber: close log palisades and diagonal bracing.
     _detail(root,Vector3(xx,height*.49,front-.20),Vector3(.79,height*.95,.79),trim,Vector3.ZERO,"oct",161)
     for s0 in [-1.,1.]:
      _segment(root,Vector3(xx+s0*cell*.36,.35,front-.21),Vector3(xx,height*.56,front-.28),.12,trim,"oct",112)
      _detail(root,Vector3(xx+s0*cell*.26,height+.67,0),Vector3(.76,1.34,.76),trim,Vector3.ZERO,"cone",185)
   if k in [0,3,6,7] and q==0:
    _batten_gallery(root,x,b-a-.22,height-1.38,front-.40,trim,shadow)

func _tower(root:Node3D,st:Dictionary,side:int,stone:Material,trim:Material,roof:Material,shadow:Material,glow:Material)->void:
 var k=int(st.kind);var s=float(side);var x=s*8.1
 var heights=[[17.1,10.4],[10.2,8.7],[12.9,9.95],[18.4,10.4],[18.0,13.2],[19.1,11.0],[19.7,10.9],[14.1,10.6],[17.8,11.7]][k]
 var h=float(heights[0 if side<0 else 1])
 # Shared aperture, not shared upper silhouette. Each side joins the
 # Jamb and Wing physically, so heights may vary without collision holes.
 if k==0:
  if side<0:
   _solid(root,Vector3(x,h*.44,0.1),Vector3(5.55,h*.88,5.25),stone,"ClockRegulatorTower")
   for yy in [1.1,5.7,10.8,h*.875]:_masonry_band(root,x,yy,5.55,5.25,trim)
   for dx in [-1.73,1.73]:_pipe_run(root,Vector3(x+dx,.5,-2.83),Vector3(x+dx,h*.59,-2.83),.21,trim,shadow)
   _ring(root,Vector3(x,h*.72,-2.63),1.80,.22,trim,true,190);_ring(root,Vector3(x,h*.72,-2.71),1.52,.055,glow,true,150)
   for j in range(12):
    var a=j*TAU/12.
    _detail(root,Vector3(x+sin(a)*1.33,h*.72+cos(a)*1.33,-2.76),Vector3(.10,.29,.11),glow,Vector3(0,0,-a),"box",125)
   _segment(root,Vector3(x,h*.72,-2.86),Vector3(x+.50,h*.72+.71,-2.86),.055,glow,"box",120)
   _detail(root,Vector3(x,h*.94,.10),Vector3(4.35,2.05,4.35),roof,Vector3.ZERO,"oct",245)
   _detail(root,Vector3(x,h*1.08,.10),Vector3(2.80,2.55,2.80),trim,Vector3.ZERO,"cone",235)
  else:
   _solid(root,Vector3(x,h*.46,.10),Vector3(5.80,h*.92,5.7),stone,"BoilerBastion")
   for yy in [.8,4.1,8.6]:_masonry_band(root,x,yy,5.8,5.7,trim)
   for dx in [-1.75,1.35]:
    _pipe_run(root,Vector3(x+dx,.40,-2.86),Vector3(x+dx,h-.55,-2.86),.28,trim,shadow)
   for j in range(3):
    var xx=x+(j-1)*1.25;var hh=3.4+j*.86
    _cylinder_solid(root,Vector3(xx,h*.92+hh*.5,.30),.50,hh,roof,"ExhaustStack",12)
    _detail(root,Vector3(xx,h*.92+hh,.30),Vector3(1.25,.19,1.25),trim,Vector3.ZERO,"round",210)
   _batten_gallery(root,x+1.6,5.5,h*.91,-2.48,trim,shadow)
 elif k==1:
  _cylinder_solid(root,Vector3(x,h*.5,.1),3.03,h,stone,"LivingRoundBastion",14)
  for yy in [.55,h*.43,h-.2]:_round_band(root,x,yy,3.03,trim)
  for j in range(5):
   var xx=x+(j-2)*.99
   var a=Vector3(xx,.05,-2.57-.12*cos(float(j)))
   var b=Vector3(xx+(j-2)*.21,h*.52,-2.82)
   var c=Vector3(xx+(j-2)*.72,h*1.02+.3*sin(j),-1.07)
   _segment(root,a,b,.34+.03*float(j%2),trim,"oct",165);_segment(root,b,c,.24,trim,"oct",165)
   _segment(root,b,Vector3(xx+(j-2)*.62,h*.70,-3.18),.13,trim,"oct",130)
  _detail(root,Vector3(x,h+.42,.1),Vector3(6.75,.85,6.40),roof,Vector3.ZERO,"oct",220)
  _detail(root,Vector3(x,h+1.37,.1),Vector3(5.86,1.85,5.75),roof,Vector3.ZERO,"sphere",190)
 elif k==2:
  # Cyclopean battered pylons: low broad base, narrowing tiers above.
  _solid(root,Vector3(x,4.0,.1),Vector3(5.80,8.0,5.7),stone,"MegalithBase")
  for yy in [.52,3.1,5.5,7.87]:_masonry_band(root,x,yy,5.8,5.7,trim)
  for j in range(3):
   var w=5.7-float(j)*1.12;var t=maxf(.65,(h-8.)/3.)
   _solid(root,Vector3(x,8.0+t*(j+.5),.10),Vector3(w,t,w-.10),stone,"BatteredPylonTier")
   _masonry_band(root,x,8.0+t*(j+1),w,w-.1,trim)
  if side<0:
   var base=h+1.0
   _solid(root,Vector3(x,base+2.5,.1),Vector3(1.95,5.0,1.95),trim,"OathObelisk")
   _detail(root,Vector3(x,base+5.67,.1),Vector3(2.01,1.40,2.01),trim,Vector3.ZERO,"cone",235)
  else:_detail(root,Vector3(x,h+.8,.1),Vector3(2.05,1.55,2.05),stone,Vector3.ZERO,"oct",210)
  _detail(root,Vector3(x,h*.35,-2.87),Vector3(.30,1.83,.09),shadow,Vector3.ZERO,"box",90)
 elif k==3:
  # Left lighthouse rotunda, right low cistern dome: canal guardians.
  _cylinder_solid(root,Vector3(x,h*.44,.1),3.10,h*.88,stone,"CanalRotunda",20)
  for yy in [.58,4.6,h*.63,h*.865]:_round_band(root,x,yy,3.10,trim)
  if side<0:
   _detail(root,Vector3(x,h*.93,.1),Vector3(6.85,.72,6.85),trim,Vector3.ZERO,"round",250)
   _cylinder_solid(root,Vector3(x,h+.37,.1),1.54,2.16,glow,"LanternCore",12)
   for j in range(8):
    var a=j*TAU/8.;_detail(root,Vector3(x+cos(a)*1.78,h+.38,.1+sin(a)*1.78),Vector3(.22,2.28,.22),trim,Vector3.ZERO,"oct",220)
   _detail(root,Vector3(x,h+2.12,.1),Vector3(4.50,1.96,4.50),roof,Vector3.ZERO,"cone",235)
   _detail(root,Vector3(x,h+3.26,.1),Vector3(.34,.68,.34),trim,Vector3.ZERO,"oct",180)
  else:
   _detail(root,Vector3(x,h*.95,.1),Vector3(6.0,2.72,6.0),roof,Vector3.ZERO,"sphere",220)
   _detail(root,Vector3(x,h+1.27,.1),Vector3(.34,1.13,.34),trim,Vector3.ZERO,"cone",190)
  for j in range(2):
   var yy=4.6+j*1.68
   _ring(root,Vector3(x,yy,-2.94),.75+.12*j,.105,trim,true,125)
 elif k==4:
  # Human-scale fortified sandstone: tall watchtower + lower market gate.
  var width=5.7 if side<0 else 5.9
  _solid(root,Vector3(x,h*.45,.10),Vector3(width,h*.90,5.6),stone,"SandstoneWatchtower")
  for yy in [.52,4.1,8.1,h*.88]:_masonry_band(root,x,yy,width,5.6,trim)
  for dx in [-1.96,1.96]:
   _detail(root,Vector3(x+dx,h*.43,-2.68),Vector3(.48,h*.82,.39),trim,Vector3.ZERO,"box",145)
  _tower_windows(root,x,h,-2.72,trim,shadow)
  var merlon_y=h*.90+.71
  for dz in [-2.44,2.44]:
   for dx in [-2.25,-.75,.75,2.25]:
    _detail(root,Vector3(x+dx,merlon_y,dz),Vector3(.85,1.39,.92),stone,Vector3.ZERO,"box",230)
    _detail(root,Vector3(x+dx,merlon_y+.76,dz),Vector3(.95,.14,1.01),trim,Vector3.ZERO,"box",230)
  for dz in [-.67,.78]:
   for dx in [-2.44,2.44]:_detail(root,Vector3(x+dx,merlon_y,dz),Vector3(.88,1.39,.92),stone,Vector3.ZERO,"box",220)
  if side<0:
   _detail(root,Vector3(x,h+.48,.10),Vector3(2.81,.88,2.81),stone,Vector3.ZERO,"oct",220)
   _detail(root,Vector3(x,h+1.59,.10),Vector3(2.30,1.87,2.3),roof,Vector3.ZERO,"cone",220)
  else:_batten_gallery(root,x,5.3,h*.57,-2.96,roof,trim)
 elif k==5:
  # Dark stellar observatory. Slender telescope spire versus broad dome.
  _solid(root,Vector3(x,3.96,.1),Vector3(5.75,7.92,5.5),stone,"ObservatoryFoundation")
  for yy in [.50,4.8,7.75]:_masonry_band(root,x,yy,5.75,5.5,trim)
  var r=1.85 if side<0 else 3.02;var shaft=h-7.92
  _cylinder_solid(root,Vector3(x,7.92+shaft*.5,.1),r,shaft,stone,"ObservatoryShaft",16)
  _round_band(root,x,h-.18,r,trim)
  if side<0:
   for j in range(4):
    var a=j*TAU/4.
    _detail(root,Vector3(x+cos(a)*r,8.0+shaft*.5,.1+sin(a)*r),Vector3(.23,shaft,.23),trim,Vector3.ZERO,"oct",220)
   _detail(root,Vector3(x,h+.88,.1),Vector3(3.5,1.76,3.5),roof,Vector3.ZERO,"oct",230)
   _detail(root,Vector3(x,h+2.5,.1),Vector3(2.65,3.40,2.65),trim,Vector3.ZERO,"cone",240)
   _ring(root,Vector3(x,h+1.51,.1),2.05,.10,glow,false,205)
  else:
   _detail(root,Vector3(x,h+.80,.1),Vector3(6.22,3.05,6.22),roof,Vector3.ZERO,"sphere",245)
   _ring(root,Vector3(x,h+1.04,-.03),3.12,.12,trim,false,250)
   _ring(root,Vector3(x,h+2.43,.1),1.47,.09,glow,true,145)
  _tower_windows(root,x,7.5,-2.72,trim,shadow,glow)
 elif k==6:
  # An engineering fortress with heavy reinforced steel processing structures.
  _solid(root,Vector3(x,4.95,.1),Vector3(5.86,9.90,5.6),stone,"ReinforcedEngineeringBase")
  for yy in [.47,3.3,6.6,9.78]:_masonry_band(root,x,yy,5.86,5.6,trim)
  for dx in [-1.94,1.94]:
   _solid(root,Vector3(x+dx,5.0,-2.88),Vector3(.73,9.62,.67),trim,"SteelButtress")
   _pipe_run(root,Vector3(x+dx,.55,-3.29),Vector3(x+dx,8.86,-3.29),.19,shadow,trim)
  _detail(root,Vector3(x,5.64,-2.81),Vector3(2.55,3.31,.12),shadow,Vector3.ZERO,"box",120)
  for j in range(8):_detail(root,Vector3(x,4.25+j*.40,-2.92),Vector3(2.45,.15,.13),trim,Vector3.ZERO,"box",89)
  if side<0:
   var hh=h-9.9
   _solid(root,Vector3(x,9.9+hh*.5,.1),Vector3(4.35,hh,4.65),roof,"ConverterTower")
   for j in range(5):
    var yy=10.4+float(j)*hh/5.
    _detail(root,Vector3(x,yy,-2.39),Vector3(4.68,.27,.32),trim,Vector3.ZERO,"box",235)
   for dx in [-1.35,1.35]:
    _detail(root,Vector3(x+dx,h+.42,.1),Vector3(.38,4.0,.38),trim,Vector3.ZERO,"round",255)
    for j in range(4):_ring(root,Vector3(x+dx,h-.72+float(j)*.78,.1),.63,.15,trim,false,235)
    _detail(root,Vector3(x+dx,h+2.47,.1),Vector3(.62,.63,.62),glow,Vector3.ZERO,"sphere",190)
  else:
   for dx in [-1.72,0.,1.72]:
    _cylinder_solid(root,Vector3(x+dx,11.51,.1),.59,3.25,trim,"Capacitor")
    for j in range(4):_ring(root,Vector3(x+dx,10.21+j*.75,.1),.72,.13,shadow,false,190)
    _detail(root,Vector3(x+dx,13.38,.1),Vector3(.32,.55,.32),glow,Vector3.ZERO,"oct",180)
   _batten_gallery(root,x,5.8,9.55,-2.62,trim,shadow)
 elif k==7:
  # Silva timber lodge: tall A-frame watchhall and broad low guardhouse.
  _solid(root,Vector3(x,4.18,.10),Vector3(5.7,8.36,5.7),stone,"TimberLodgeBase")
  for yy in [.58,3.8,8.15]:_masonry_band(root,x,yy,5.7,5.7,trim)
  var hh=h-8.36
  _solid(root,Vector3(x,8.36+hh*.5,.1),Vector3(4.88,hh,5.0),roof,"TimberWatchHall")
  for dx in [-2.13,2.13]:
   _detail(root,Vector3(x+dx,h*.51,-2.78),Vector3(.48,h*.97,.48),trim,Vector3.ZERO,"oct",183)
   _segment(root,Vector3(x+dx,3.98,-2.95),Vector3(x-dx,7.9,-2.95),.13,trim,"oct",120)
  _batten_gallery(root,x,5.55,8.0,-2.81,trim,shadow)
  var rrise=4.2 if side<0 else 2.75
  for q in [-1.,1.]:
   var a=Vector3(x+q*3.35,h-.06,-.02);var b=Vector3(x,h+rrise,-.02);var v=b-a
   _detail(root,(a+b)*.5,Vector3(v.length(),.42,6.65),roof,Vector3(0,0,atan2(v.y,v.x)),"box",240)
   _segment(root,a,b,.30,trim,"oct",230);_segment(root,a+Vector3(0,0,-3.07),b+Vector3(0,0,-3.07),.21,trim,"oct",200)
  _segment(root,Vector3(x,h+rrise,.0),Vector3(x,h+rrise,2.89),.20,trim,"oct",210)
  _detail(root,Vector3(x,h+rrise+.88,.1),Vector3(.55,1.72,.55),trim,Vector3.ZERO,"cone",200)
 else:
  # Bronze Titans: an immense tapered keep and stepped ziggurat bastion.
  _solid(root,Vector3(x,4.72,.1),Vector3(5.95,9.44,5.95),stone,"TitanStoneFoundation")
  for yy in [.50,4.6,9.28]:_masonry_band(root,x,yy,5.95,5.95,trim)
  var hh=h-9.44
  if side<0:
   _solid(root,Vector3(x,9.44+hh*.5,.1),Vector3(4.54,hh,4.60),stone,"BronzeOathKeep")
   for dx in [-1.61,1.61]:_detail(root,Vector3(x+dx,9.5+hh*.5,-2.28),Vector3(.45,hh,.40),trim,Vector3.ZERO,"box",210)
   _detail(root,Vector3(x,h+.26,.10),Vector3(5.18,.51,5.18),trim,Vector3.ZERO,"box",240)
   _detail(root,Vector3(x,h+1.45,.10),Vector3(3.50,1.87,3.55),trim,Vector3.ZERO,"cone",245)
  else:
   for j in range(5):
    var w=5.9-j*.83;var yy=9.44+j*.56
    _solid(root,Vector3(x,yy+.28,.1),Vector3(w,.56,w),stone,"TitanZigguratTier")
    _masonry_band(root,x,yy+.53,w,w,trim)
   _detail(root,Vector3(x,12.47,.1),Vector3(2.35,.72,2.35),glow,Vector3.ZERO,"oct",200)
  _tower_windows(root,x,8.5,-2.99,trim,shadow)
 if k not in [0,6] and (k!=3 or side>0):
  var cloth=_material(str(st.kind)+" heraldic cloth","",st.roof.darkened(.05))
  # Rounded towers have a protruding wall front. Banner itself remains
  # decoration; the underlying tower collision is not moved.
  _banner(root,x,minf(h*.60,8.60),cloth,trim,glow,1.55)
 _lantern(root,x+(1.60 if side<0 else -1.60),3.3,trim,glow)

func _centre(root:Node3D,st:Dictionary,stone:Material,trim:Material,roof:Material,shadow:Material,glow:Material)->void:
 var kind=int(st.kind);var top=float(st.spring)+float(st.rise)
 for side in [-1,1]:
  var x=float(side)*4.64
  _solid(root,Vector3(x,top*.50,0),Vector3(2.88,top,3.15),stone,"EntranceJamb")
  _detail(root,Vector3(float(side)*(HALF+.37),float(st.spring)*.50,-1.76),Vector3(.62,float(st.spring),.62),trim,Vector3.ZERO,"box",180)
  _detail(root,Vector3(float(side)*4.93,float(st.spring)*.49,-1.73),Vector3(.26,float(st.spring)*.91,.39),trim,Vector3.ZERO,"box",125)
  _detail(root,Vector3(float(side)*4.34,.47,-1.7),Vector3(2.0,.88,.75),trim,Vector3.ZERO,"box",90)
  for j in range(5):
   _detail(root,Vector3(float(side)*4.69,1.38+float(j)*1.01,-1.61),Vector3(2.43,.08,.09),shadow,Vector3.ZERO,"box",75)
 _solid(root,Vector3(0,top+1.43,.0),Vector3(11.7,2.89,3.25),stone,"LintelAbovePassage")
 _spandrel(root,st,stone)
 _arch(root,st,HALF,HALF+.70,.86,-1.62,trim,24)
 _arch(root,st,HALF+.74,HALF+1.08,.45,-1.89,stone,24)
 if kind in [1,4,5,7]:
  _arch(root,st,HALF+1.10,HALF+1.36,.17,-2.10,trim,30)
  for side in [-1,1]:
   for j in range(6):
    var xx=float(side)*(4.63+float(j%2)*.45)
    var yy=1.31+float(j)*.61
    _detail(root,Vector3(xx,yy,-1.97),Vector3(.37,.37,.09),trim,Vector3(0,0,PI*.25),"box",70)
    _detail(root,Vector3(xx,yy,-2.04),Vector3(.20,.20,.08),shadow,Vector3(0,0,PI*.25),"box",70)
 _detail(root,Vector3(0,top+2.72,-.07),Vector3(12.2,.55,3.70),trim,Vector3.ZERO,"box",210)
 _detail(root,Vector3(0,top+3.05,-.07),Vector3(12.45,.19,3.92),roof,Vector3.ZERO,"box",210)
 if kind==0:
  _ring(root,Vector3(0,top+1.47,-2.02),.98,.19,trim,true,135)
  for j in range(12):
   var a=j*TAU/12.
   _detail(root,Vector3(cos(a)*.99,top+1.47+sin(a)*.99,-2.06),Vector3(.32,.19,.16),trim,Vector3(0,0,a),"box",100)
  _detail(root,Vector3(0,top+1.44,-2.21),Vector3(.08,.94,.15),glow,Vector3(0,0,.62),"box",130)
 elif kind in [1,7]:
  for side in [-1,1]:
   _segment(root,Vector3(side*5.8,.1,-2.23),Vector3(side*4.9,top*.55,-2.45),.25,trim,"oct",120)
   _segment(root,Vector3(side*4.9,top*.55,-2.45),Vector3(side*3.1,top+1.69,-2.23),.19,trim,"oct",120)
   for j in range(5):
    _detail(root,Vector3(side*(3.8+.32*j),top+1.5+sin(j)*.28,-2.24),Vector3(.49,.94,.21),roof,Vector3(0,0,side*(.6+.15*j)),"sphere",95)
  _ring(root,Vector3(0,top+1.46,-2),.78,.12,glow,true,120)
 elif kind in [2,8]:
  for j in range(3):
   _detail(root,Vector3(0,top+3.2+j*.4,0),Vector3(10.7-j*2.6,.37,3.0-j*.45),trim,Vector3.ZERO,"box",170)
  _detail(root,Vector3(0,top+1.42,-2.0),Vector3(1.5,1.5,.22),trim,Vector3(0,0,PI*.25),"box",120)
  _ring(root,Vector3(0,top+1.42,-2.20),.69,.12,glow,true,110)
 elif kind==3:
  for j in range(3):
   for x in range(-4,5):
    _detail(root,Vector3(float(x)*1.05,top+.72+j*.55+.12*cos(x*1.22+j),-1.9),Vector3(.64,.15,.23),trim,Vector3(0,0,.12*sin(x+j)),"box",120)
  _ring(root,Vector3(0,top+1.45,-2.15),.9,.14,glow,true,120)
 elif kind==4:
  # Cut diamond frieze and carved sandstone rhythm around the arch.
  for iy in range(3):
   for ix in range(-6,7):
    var x=float(ix)*.80+float(iy%2)*.36
    _detail(root,Vector3(x,top+.51+iy*.70,-1.85),Vector3(.46,.46,.14),trim,Vector3(0,0,PI*.25),"box",110)
    _detail(root,Vector3(x,top+.51+iy*.70,-1.94),Vector3(.21,.21,.11),shadow,Vector3(0,0,PI*.25),"box",95)
  for j in range(11):
   var x=float(j-5)*1.07
   _detail(root,Vector3(x,top+3.57,-1.39),Vector3(.62,.93,.96),stone,Vector3.ZERO,"box",160)
 elif kind==5:
  _ring(root,Vector3(0,top+1.5,-1.92),1.02,.12,trim,true,135)
  _ring(root,Vector3(0,top+1.5,-2.04),.72,.09,glow,true,120)
  for j in range(8):
   var a=j*TAU/8.
   _detail(root,Vector3(cos(a)*.88,top+1.5+sin(a)*.88,-2.15),Vector3(.16,.45,.12),glow,Vector3(0,0,a-PI*.5),"box",120)
  _detail(root,Vector3(0,top+3.89,.0),Vector3(1.5,2.60,1.5),roof,Vector3.ZERO,"cone",175)
 elif kind==6:
  for side in [-1,1]:
   for j in range(4):
    _detail(root,Vector3(side*(1.2+j*.71),top+1.15+j*.17,-2.0),Vector3(.19,.91,.12),trim,Vector3(0,0,side*.42),"box",130)
  _detail(root,Vector3(.08,top+1.83,-2.19),Vector3(.16,1.28,.16),glow,Vector3(0,0,-.36),"box",120)
  _detail(root,Vector3(-.11,top+.94,-2.19),Vector3(.16,1.23,.16),glow,Vector3(0,0,.36),"box",120)

func _tree_variant(node:Node)->Dictionary:
 if node is MeshInstance3D and node.mesh!=null and String(node.name).begins_with("LOD1"):return {"mesh":node.mesh,"transform":node.transform}
 for child in node.get_children():
  var v=_tree_variant(child)
  if not v.is_empty():return v
 return {}

func _canopy(root:Node3D,st:Dictionary)->void:
 # Existing licensed, decimated Poly Haven donor. Use the same shared
 # material/mesh resource as the frontier rather than new high-poly skin.
 var slug="poly-real-tree" if int(st.kind)==1 else "poly-ash-tree"
 var path="res://assets/models/frontiers/"+slug+"-frontier.glb"
 var k="tree_"+slug;var variant:Dictionary={}
 if unit_meshes.has(k):variant=unit_meshes[k]
 elif ResourceLoader.exists(path):
  var packed=load(path) as PackedScene
  var holder=packed.instantiate();variant=_tree_variant(holder);holder.free()
  if not variant.is_empty():unit_meshes[k]=variant
 if variant.is_empty():return
 var b:AABB=variant.mesh.get_aabb()
 var mult:=MultiMesh.new();mult.transform_format=MultiMesh.TRANSFORM_3D;mult.mesh=variant.mesh;mult.instance_count=2
 for i in range(2):
  var size=([24.0,18.0] if int(st.kind)==1 else [21.0,16.0])[i]
  var fac=size/maxf(b.size.y,.01);var basis=Basis(Vector3.UP,-.8+i*1.6).scaled_local(Vector3.ONE*fac)
  var p=Vector3((-1. if i==0 else 1.)*12.8,-.3,3.3)
  mult.set_instance_transform(i,Transform3D(basis,p-basis*Vector3(b.get_center().x,b.position.y,b.get_center().z))*variant.transform)
 var gallery:=MultiMeshInstance3D.new();gallery.name="LicensedCanopySilhouette";gallery.multimesh=mult;gallery.visibility_range_end=190.;root.add_child(gallery)

func _culture_silhouette(root:Node3D,st:Dictionary,stone:Material,trim:Material,roof:Material,shadow:Material,glow:Material)->void:
 var k=int(st.kind)
 var top=float(st.spring)+float(st.rise)
 var crest=top+3.15
 if k==0:
  # Elevated industrial bridge and exposed brass regulator.
  _detail(root,Vector3(0,crest+.79,1.14),Vector3(11.7,1.0,2.42),roof,Vector3.ZERO,"box",235)
  _ring(root,Vector3(0,crest+2.22,-.41),1.92,.24,trim,true,180)
  _ring(root,Vector3(0,crest+2.22,-.52),1.48,.10,glow,true,160)
  for j in range(12):
   var a=j*TAU/12.
   _detail(root,Vector3(sin(a)*1.91,crest+2.22+cos(a)*1.91,-.46),Vector3(.26,.38,.38),trim,Vector3(0,0,-a),"box",150)
  for side in [-1,1]:
   _segment(root,Vector3(side*4.5,crest+.2,-1.14),Vector3(side*1.36,crest+2.0,-.33),.20,trim,"round",180)
   _detail(root,Vector3(side*3.85,crest+1.05,.0),Vector3(.68,2.1,.68),roof,Vector3.ZERO,"round",160)
 elif k==1:
  _canopy(root,st)
  # Cultured orchard boughs embrace the central stone arch.
  for side in [-1,1]:
   _segment(root,Vector3(side*6.8,crest-.8,-.5),Vector3(side*4.,crest+2.5,-.36),.34,trim,"oct",180)
   _segment(root,Vector3(side*4.,crest+2.5,-.36),Vector3(0,crest+3.5,-.22),.24,trim,"oct",160)
   for j in range(4):
    _detail(root,Vector3(side*(3.4+.5*j),crest+2.2+.38*sin(j),-.38),Vector3(1.40,1.58,.74),roof,Vector3(0,0,side*.48),"sphere",160)
  _detail(root,Vector3(0,crest+3.2,-.41),Vector3(.49,1.75,.42),glow,Vector3.ZERO,"oct",150)
 elif k==2:
  # Monumental tapering pylons and megalith masonry caps.
  for side in [-1,1]:
   _detail(root,Vector3(side*11.5,5.3,-.55),Vector3(3.7,10.7,3.1),stone,Vector3(0,0,side*.10),"box",220)
   _detail(root,Vector3(side*11.7,11.0,-.55),Vector3(2.3,1.7,2.3),trim,Vector3.ZERO,"cone",220)
   _detail(root,Vector3(side*4.2,crest+1.6,-.3),Vector3(1.6,3.3,1.68),stone,Vector3(0,0,side*.08),"box",230)
  _detail(root,Vector3(0,crest+1.4,-.12),Vector3(6.6,1.55,3.25),roof,Vector3.ZERO,"box",210)
  _detail(root,Vector3(0,crest+2.86,-.12),Vector3(3.4,1.5,2.76),trim,Vector3.ZERO,"oct",210)
 elif k==3:
  # Seafarers' open signal mast and twin hydraulic wheel silhouettes.
  for side in [-1,1]:
   var x=side*4.5
   _ring(root,Vector3(x,crest+.79,-1.18),1.38,.23,trim,true,170)
   for j in range(6):
    var a=j*TAU/6.;_segment(root,Vector3(x,crest+.79,-1.18),Vector3(x+cos(a)*1.26,crest+.79+sin(a)*1.26,-1.18),.065,trim,"round",125)
  _detail(root,Vector3(0,crest+2.0,.1),Vector3(.38,4.0,.38),trim,Vector3.ZERO,"round",220)
  _detail(root,Vector3(0,crest+3.75,.1),Vector3(.89,.86,.89),glow,Vector3.ZERO,"sphere",185)
  _segment(root,Vector3(-2.2,crest+2.48,.1),Vector3(2.2,crest+2.48,.1),.11,trim,"round",180)
 elif k==4:
  # Sandstone carved spandrel: nested diamonds and an eight-point star,
  # with timber gallery ledges beside the heavily buttressed gate.
  var cedar=_material("Mirage gallery cedar","weathered_planks",Color(.53,.31,.16))
  for side in [-1,1]:
   var x=side*13.4
   _detail(root,Vector3(x,6.25,-1.98),Vector3(5.2,.31,1.72),cedar,Vector3.ZERO,"box",145)
   for j in range(5):
    var xx=x+(j-2)*1.06
    _segment(root,Vector3(xx,5.0,-1.62),Vector3(xx,6.17,-2.80),.095,cedar,"box",95)
    _detail(root,Vector3(xx,6.84,-2.78),Vector3(.12,1.02,.15),cedar,Vector3.ZERO,"box",95)
    if j<4:
     _segment(root,Vector3(xx,6.51,-2.78),Vector3(xx+1.06,7.18,-2.78),.048,cedar,"box",95)
     _segment(root,Vector3(xx+1.06,6.51,-2.78),Vector3(xx,7.18,-2.78),.048,cedar,"box",95)
   _detail(root,Vector3(x,7.29,-2.78),Vector3(5.2,.15,.18),cedar,Vector3.ZERO,"box",120)
  for side in [-1,1]:
   var xx=side*5.27
   for i in range(8):
    var y=top*.42+.44*i
    for sign0 in [-1,1]:
     _detail(root,Vector3(xx+sign0*.36,y,-1.74),Vector3(.12,.60,.16),trim,Vector3(0,0,sign0*PI*.25),"box",90)
  for j in range(8):
   var a=j*TAU/8.
   _segment(root,Vector3(0,top+1.44,-2.19),Vector3(cos(a)*.83,top+1.44+sin(a)*.83,-2.19),.055,trim,"box",90)
 elif k==5:
  # Astral observatory: an astrolabe with perpendicular rings and star finial.
  _ring(root,Vector3(0,crest+2.4,.0),2.08,.14,trim,true,230)
  var hoop=_ring(root,Vector3(0,crest+2.4,.0),1.88,.10,glow,true,200);hoop.rotation.y=PI*.43
  _ring(root,Vector3(0,crest+2.4,.0),1.82,.11,trim,false,200)
  _detail(root,Vector3(0,crest+2.4,0),Vector3(.77,1.4,.77),glow,Vector3.ZERO,"oct",200)
  for side in [-1,1]:
   _detail(root,Vector3(side*4.25,crest+1.21,.12),Vector3(.75,2.45,.75),trim,Vector3.ZERO,"cone",205)
 elif k==6:
  # Stepped art-deco transformer skyline with three conductor spires.
  for j in range(4):
   var w=9.2-j*1.85
   _detail(root,Vector3(0,crest+j*.57,.2),Vector3(w,.57,2.8-j*.36),roof,Vector3.ZERO,"box",230)
  for side in [-1,1]:
   _segment(root,Vector3(side*4.1,crest+.1,-.45),Vector3(side*1.8,crest+2.0,-.45),.10,glow,"oct",200)
   _detail(root,Vector3(side*1.86,crest+2.8,.1),Vector3(.47,2.9,.47),trim,Vector3.ZERO,"cone",230)
  _detail(root,Vector3(0,crest+4.0,.1),Vector3(.65,5.1,.65),trim,Vector3.ZERO,"oct",250)
  for y in [crest+2.3,crest+3.35,crest+4.36]:_ring(root,Vector3(0,y,.1),.75,.16,trim,false,200)
  _detail(root,Vector3(0,crest+6.38,.1),Vector3(.45,.63,.45),glow,Vector3.ZERO,"sphere",200)
 elif k==7:
  _canopy(root,st)
  # Timber hall high A-frame, sweeping exposed trusses, layered shingle line.
  for side in [-1,1]:
   _segment(root,Vector3(side*6.0,crest-.15,-1.1),Vector3(0,crest+5.5,-.70),.38,trim,"oct",240)
   _segment(root,Vector3(side*5.1,crest+.42,1.2),Vector3(0,crest+5.1,1.2),.29,trim,"oct",230)
   _segment(root,Vector3(side*4.1,crest+.1,-1.12),Vector3(side*1.7,crest+3.65,-.91),.14,trim,"oct",150)
   for j in range(5):
    var t=(j+.4)/5.
    var p=Vector3(side*(6.0*(1.-t)),crest+5.5*t,-.7)
    _detail(root,p+Vector3(0,.25,.9),Vector3(1.53,.36,3.0),roof,Vector3(0,0,side*.63),"box",225)
  _detail(root,Vector3(0,crest+5.74,-.7),Vector3(.7,1.16,.7),glow,Vector3.ZERO,"cone",180)
 elif k==8:
  # Titanic bronze ziggurat crown with wide sun disk.
  for j in range(5):
   var w=11.7-float(j)*1.62
   _detail(root,Vector3(0,crest+j*.55,.1),Vector3(w,.51,3.4-j*.40),trim if j%2==0 else stone,Vector3.ZERO,"box",250)
  _ring(root,Vector3(0,crest+4.0,-.35),1.45,.29,trim,true,220)
  _detail(root,Vector3(0,crest+4.0,-.35),Vector3(1.95,1.95,.25),roof,Vector3.ZERO,"sphere",220)
  for j in range(9):
   var a=j*TAU/9.
   _detail(root,Vector3(cos(a)*1.68,crest+4.0+sin(a)*1.68,-.35),Vector3(.63,.29,.35),trim,Vector3(0,0,a),"box",220)

func _find_prop_lod(node:Node,xf:Transform3D=Transform3D.IDENTITY)->Dictionary:
 var local=xf
 if node is Node3D:local=xf*node.transform
 if node is MeshInstance3D and node.mesh!=null and (String(node.name).ends_with("_LOD1") or String(node.name).begins_with("LOD1")):return {"mesh":node.mesh,"transform":local}
 for child in node.get_children():
  var result=_find_prop_lod(child,local)
  if not result.is_empty():return result
 return {}

func _prop(root:Node3D,kitname:String,p:Vector3,h:float,yaw:float,collision:bool=true)->bool:
 # Reuse licensed, decimated donor assets; no additional downloaded bytes
 # and no new high-poly meshes at 9 simultaneous destinations.
 var key="foreground_"+kitname;var v:Dictionary={}
 if unit_meshes.has(key):v=unit_meshes[key]
 else:
  var path="res://assets/models/p12b2/"+kitname+"-kit.glb"
  if not ResourceLoader.exists(path):return false
  var packed=load(path) as PackedScene;var n=packed.instantiate()
  v=_find_prop_lod(n);n.free()
  if v.is_empty():return false
  unit_meshes[key]=v
 var a:AABB=v.transform*v.mesh.get_aabb()
 var sc=h/maxf(.01,a.size.y)
 var holder:Node3D=StaticBody3D.new() if collision else Node3D.new()
 holder.name="Court_"+kitname;root.add_child(holder);holder.position=p;holder.rotation.y=yaw
 var tr=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*sc),Vector3(-a.get_center().x*sc,-a.position.y*sc,-a.get_center().z*sc))*v.transform
 var mi:=MeshInstance3D.new();mi.mesh=v.mesh;mi.transform=tr;mi.visibility_range_end=65.;holder.add_child(mi)
 if collision:
  var c:=CollisionShape3D.new()
  var b:=BoxShape3D.new();b.size=a.size*sc;c.shape=b;c.position.y=b.size.y*.5
  holder.add_child(c);holder.set_meta("fortress_solid",true)
 return true

func _ceramic_vessel(root:Node3D,p:Vector3,height:float,mat:Material,lip:Material)->void:
 var r=height*.38
 # Clay amphora silhouette; small collider is the visible widest radius.
 _cylinder_solid(root,p+Vector3.UP*height*.28,r,height*.56,mat,"VesselFoot",12)
 _detail(root,p+Vector3.UP*height*.53,Vector3(r*2.06,height*.67,r*2.06),mat,Vector3.ZERO,"sphere",65)
 _detail(root,p+Vector3.UP*height*.85,Vector3(r*1.03,height*.27,r*1.03),mat,Vector3.ZERO,"round",60)
 _ring(root,p+Vector3.UP*height*.99,r*.60,r*.13,lip,false,58)
 for s in [-1.,1.]:
  var handle=_ring(root,p+Vector3(s*r*.92,height*.71,.0),r*.41,r*.12,lip,true,52)
  handle.rotation.y=PI*.5

func _wood_cask(root:Node3D,p:Vector3,h:float,wood:Material,iron:Material)->void:
 # Historic sites use coopered wood, not the licensed blue steel drum.
 var r=h*.36
 _cylinder_solid(root,p+Vector3.UP*h*.50,r,h,wood,"WoodCask",14)
 for y in [.15,.46,.85]:
  _ring(root,p+Vector3.UP*h*y,r,.07,iron,false,64)
 for j in range(9):
  var a=j*TAU/9.
  _detail(root,p+Vector3(cos(a)*r,h*.50,sin(a)*r),Vector3(.025,h*.91,.025),iron,Vector3.ZERO,"box",48)
 _detail(root,p+Vector3.UP*(h+.012),Vector3(r*1.82,.035,r*1.82),wood,Vector3.ZERO,"round",65)

func _foreground(root:Node3D,st:Dictionary,stone:Material,trim:Material,roof:Material,shadow:Material,glow:Material)->void:
 var k=int(st.kind)
 if k in [0,6]:
  # Tool cart and working storage beneath electrical/steam service galleries.
  _prop(root,"industrial_storage_cart",Vector3(-12.6,0,-4.09),1.05,.30)
  for j in range(2):_prop(root,"barrel_03",Vector3(12.3+j*.94,0,-4.15),.83+j*.09,.3*j)
  if k==6:
   _solid(root,Vector3(-14.0,.57,-3.92),Vector3(.75,1.14,.72),trim,"UtilityIsolator")
   _detail(root,Vector3(-14.0,1.2,-3.92),Vector3(.32,.29,.32),glow,Vector3.ZERO,"oct",66)
 elif k==3:
  # Canal freight landing: paired mooring bollards and a rope, well outside the lane.
  for side in [-1.,1.]:
   for j in range(2):
    var x=side*(12.2+j*1.55)
    _cylinder_solid(root,Vector3(x,.50,-4.12),.24,1.0,trim,"CanalMooringPost",12)
    _detail(root,Vector3(x,1.02,-4.12),Vector3(.78,.24,.63),trim,Vector3.ZERO,"oct",65)
   _segment(root,Vector3(side*12.2,.84,-4.12),Vector3(side*12.9,.62,-4.12),.052,roof,"round",55)
   _segment(root,Vector3(side*12.9,.62,-4.12),Vector3(side*13.75,.84,-4.12),.052,roof,"round",55)
  var wood=_material("Tide coopered oak","weathered_planks",Color(.42,.35,.22))
  _wood_cask(root,Vector3(15.2,0,-4.14),.89,wood,trim)
 elif k==4:
  # Sandstone market arcades: shade cloth, merchant table, amphorae and barrels.
  var cloth=_material("Mirage market linen","",Color(.69,.47,.25))
  var cedar=_material("Mirage market cedar","weathered_planks",Color(.46,.29,.15))
  var terracotta=_material("Mirage pottery","red_sandstone_pavement",Color(.72,.37,.20))
  for side in [-1.,1.]:
   var x=side*14.1
   for dx in [-1.65,1.65]:
    _solid(root,Vector3(x+dx,1.31,-4.58),Vector3(.12,2.62,.12),cedar,"StallPole")
    _detail(root,Vector3(x+dx,2.62,-4.58),Vector3(.22,.22,.22),cedar,Vector3.ZERO,"sphere",45)
    _segment(root,Vector3(x+dx,2.68,-4.58),Vector3(x+dx,3.20,-1.95),.057,cedar,"round",73)
   # Eight contiguous sloping fabric facets cast an authored, subtle shade line.
   for j in range(8):
    var xx=x+(j-3.5)*.432
    _detail(root,Vector3(xx,2.96+.06*sin(j*1.4),-3.27),Vector3(.445,.044,2.75),cloth,Vector3(.195,0,0),"box",72)
    _detail(root,Vector3(xx,2.56+.035*sin(j),-4.55),Vector3(.415,.25-.025*(j%2),.046),cloth,Vector3.ZERO,"box",58)
   _solid(root,Vector3(x,.57,-3.94),Vector3(2.7,1.13,.64),cedar,"MarketCounter")
   _detail(root,Vector3(x,1.21,-3.94),Vector3(2.9,.16,.83),cedar,Vector3.ZERO,"box",65)
  _ceramic_vessel(root,Vector3(-12.03,0,-4.11),.73,terracotta,cedar)
  _ceramic_vessel(root,Vector3(-11.20,0,-4.19),.52,terracotta,cedar)
  _ceramic_vessel(root,Vector3(12.08,0,-4.17),.64,terracotta,cedar)
  _ceramic_vessel(root,Vector3(16.35,0,-4.1),.84,terracotta,cedar)
  _prop(root,"brass_diya_lantern",Vector3(14.1,1.30,-4.01),.34,.4,false)
 elif k in [1,7]:
  # Small seed / forestry storage stations, rustic cut logs and kettle.
  for side in [-1.,1.]:
   var x=side*12.25
   var wood=_material("Forest coopered oak","weathered_planks",Color(.46,.36,.21))
   _wood_cask(root,Vector3(x,0,-4.10),.82,wood,shadow)
   for j in range(3):
    _detail(root,Vector3(x+side*(.78+.26*j),.14,-4.16+.08*j),Vector3(.32,.32,.92),trim,Vector3(PI*.5,0,.12*j),"round",55)
   _segment(root,Vector3(x+side*.83,.02,-4.13),Vector3(x+side*.83,1.31,-4.13),.09,trim,"oct",61)
   _detail(root,Vector3(x+side*.83,1.36,-4.13),Vector3(.24,.20,.24),glow,Vector3.ZERO,"sphere",52)
 elif k==5:
  # A reading station beneath the quiet observatory.
  _solid(root,Vector3(-12.35,.49,-4.09),Vector3(1.30,.98,.73),stone,"StarLedgerPedestal")
  _detail(root,Vector3(-12.35,1.03,-4.09),Vector3(1.54,.15,.81),trim,Vector3.ZERO,"box",60)
  _prop(root,"book_encyclopedia_set_01",Vector3(-12.35,1.12,-4.09),.22,.1,false)
  _solid(root,Vector3(12.35,.85,-4.09),Vector3(.38,1.70,.38),stone,"TransitInstrument")
  _ring(root,Vector3(12.35,1.79,-4.09),.48,.06,trim,true,65)
  var ar=_ring(root,Vector3(12.35,1.79,-4.09),.36,.045,glow,true,63);ar.rotation.y=PI*.35
 else:
  # Monumental cultures leave votive braziers in recesses, not in the access lane.
  for side in [-1.,1.]:
   var x=side*12.35
   _solid(root,Vector3(x,.42,-4.18),Vector3(.95,.84,.85),stone,"VotivePedestal")
   _detail(root,Vector3(x,1.0,-4.18),Vector3(.92,.28,.92),trim,Vector3.ZERO,"oct",70)
   _ring(root,Vector3(x,1.18,-4.18),.38,.07,trim,false,60)
   _detail(root,Vector3(x,1.16,-4.18),Vector3(.46,.15,.46),glow,Vector3.ZERO,"round",48)
  var clay=_material("Old red clay","red_sandstone_pavement",Color(.53,.26,.16))
  _ceramic_vessel(root,Vector3(13.65,0,-4.13),.91,clay,trim)


func _bounds(node:Node3D,xf:Transform3D=Transform3D.IDENTITY)->AABB:
 var box:=AABB();var found:=false
 if node is MeshInstance3D and node.mesh!=null:box=xf*node.get_aabb();found=true
 for child in node.get_children():
  if child is Node3D:
   var a=_bounds(child,xf*child.transform)
   if a.size.length_squared()>.000001:
    box=box.merge(a) if found else a;found=true
 return box

func _anim(node:Node)->AnimationPlayer:
 if node is AnimationPlayer:return node
 for c in node.get_children():
  var found:=_anim(c)
  if found!=null:return found
 return null

func _guard(root:Node3D,st:Dictionary,p:Vector3)->Dictionary:
 var guard:=StaticBody3D.new();guard.name="GateGuard";guard.collision_layer=1;guard.collision_mask=0;guard.position=p;guard.rotation.y=PI;guard.set_meta("fortress_guard",true);root.add_child(guard)
 var h=float(st.guard_height);var cap:=CapsuleShape3D.new();cap.radius=.30;cap.height=h
 var collider:=CollisionShape3D.new();collider.shape=cap;collider.position.y=h*.5;guard.add_child(collider)
 var slug=String(st.guard);var pack:PackedScene
 if _guard_assets.has(slug):pack=_guard_assets[slug]
 else:
  var path="res://assets/models/"+slug+".glb"
  if ResourceLoader.exists(path):pack=load(path);_guard_assets[slug]=pack
 var animator:AnimationPlayer
 if pack!=null:
  var art=pack.instantiate() as Node3D
  var bounds=_bounds(art,art.transform);var s=h/maxf(bounds.size.y,.02)
  var pivot:=Node3D.new();pivot.scale=Vector3.ONE*s;pivot.position=Vector3(-bounds.get_center().x*s,-bounds.position.y*s,-bounds.get_center().z*s)
  guard.add_child(pivot);pivot.add_child(art);animator=_anim(art)
  if animator!=null:
   var idle:=""
   for clip in animator.get_animation_list():
    if String(clip).to_lower().contains("idle"):
     idle=clip;break
   if idle!="":
    animator.get_animation(idle).loop_mode=Animation.LOOP_LINEAR;animator.play(idle);animator.advance(0.0)
 else:
  # Fallback only for missing assets, visibly stone rather than claiming an actor.
  var stone=_material("Guard effigy","large_sandstone_blocks",Color(.61,.56,.48))
  _detail(guard,Vector3(0,h*.53,0),Vector3(.52,h*.70,.39),stone,Vector3.ZERO,"oct",70)
  _detail(guard,Vector3(0,h*.91,0),Vector3(.39,.45,.39),stone,Vector3.ZERO,"sphere",70)
 return {"node":guard,"animation":animator,"asset_loaded":pack!=null}

func _ensure_guards(g:Dictionary)->void:
 if bool(g.get("guards_created",false)):return
 var facade:Node3D=g.root;var st:Dictionary=STYLES[g.culture]
 for side in [-1,1]:
  var point=Vector3(float(side)*4.9,0,-3.4);var role=_guard(facade,st,point)
  g.guards.append(role.node)
  role.node.set_meta("guard_animation",role.animation);role.node.set_meta("licensed_model",role.asset_loaded)
 g.guards_created=true
 g.detail_instances=int(g.get("detail_instances",0))+_flush()

func build(root:Node3D,d:Dictionary,_frontier:Node=null,enable_guards:bool=true)->Dictionary:
 var id=String(d.id);var st:Dictionary=STYLES.get(id,STYLES.mirage)
 var facade:=Node3D.new();facade.name="Fortress_"+id;root.add_child(facade);facade.set_meta("culture",id)
 var stone=_material(id+" masonry",st.skin,st.stone)
 var metallic=.52 if st.trim_skin in ["bronze","gunmetal","silver"] else .0
 var trim=_material(id+" mouldings",st.trim_skin,st.trim,metallic)
 var door=_material(id+" doors",st.door_skin,st.door,.55 if st.door_skin!="weathered_planks" else .0)
 var roof=_material(id+" roof",st.skin,st.roof,.15 if int(st.kind) in [0,6] else .0)
 var shadow=_material(id+" dark iron","gunmetal",Color(.23,.22,.21),.55)
 var glow=_material(id+" insignia","",st.accent,.16,.72)
 var extent:Vector2=d.get("extent",Vector2(29,59));var half_width=maxf(18.0,extent.x-.30)
 _centre(facade,st,stone,trim,roof,shadow,glow)
 _culture_silhouette(facade,st,stone,trim,roof,shadow,glow)
 for side in [-1,1]:_tower(facade,st,side,stone,trim,roof,shadow,glow)
 _wing(facade,st,half_width,stone,trim,shadow,glow)
 _foreground(facade,st,stone,trim,roof,shadow,glow)
 var leaves=_doors(facade,st,door,trim,shadow,glow)
 var guard_points:Array[Vector3]=[]
 for side in [-1,1]:guard_points.append(Vector3(float(side)*4.9,float(st.guard_height)*.78,-3.4))
 var result={"root":facade,"leaves":leaves,"door_bodies":leaves,"guard_points":guard_points,"guards":[],"guards_created":false,"gate_point":Vector3(0,1.7,-.25),"open_fraction":0.0,"culture":id,"passage_width":WIDTH,"half_width":half_width,"detail_instances":_flush(),"wall_material":stone,"stone_material":stone}
 if enable_guards:_ensure_guards(result)
 else:result.near=false
 return result

func set_open_fraction(g:Dictionary,fraction:float)->void:
 if g.is_empty():return
 var f=clampf(fraction,0,1)
 if is_equal_approx(float(g.get("open_fraction",-1.0)),f):return
 # The collider moves with each leaf; it is never erased to fake passage.
 for i in range(g.leaves.size()):
  var leaf:StaticBody3D=g.leaves[i]
  if is_instance_valid(leaf):leaf.rotation.y=(-1.0 if i==0 else 1.0)*PI*.51*f
 g.open_fraction=f

func set_near(g:Dictionary,near:bool)->void:
 if g.get("near",null)==near:return
 if near:_ensure_guards(g)
 g.near=near
 for guard in g.get("guards",[]):
  if not is_instance_valid(guard):continue
  guard.visible=near
  var a:AnimationPlayer=guard.get_meta("guard_animation",null)
  if is_instance_valid(a):a.active=near
