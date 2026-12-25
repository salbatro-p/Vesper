extends RefCounted
## Authored visual-only geologic skyline outside the traversable 480x160m terrain.
## It uses no physics, no hidden terrain boundaries, and does not count as playable area.
const Map=preload("res://scripts/frontier_map.gd")
static func form(x:float,band:float,side:float)->float:
 var local=x-76.0
 var veil=smoothstep(137.0,190.0,local)*(1.0-smoothstep(310.0,360.0,local))
 var crown=smoothstep(295.0,355.0,local)
 var ion=1.0-maxf(veil,crown)
 var ridge=5.5*sin(x*.053+side*1.1+band*.63)+4.0*cos(x*.091+side*.8-band*.44)
 var strata=absf(sin(x*.117+side*1.7))*6.5+pow(absf(cos(x*.073+band*.6)),5.0)*13.0
 var profile=ion*(20.0+ridge*.65)+veil*(27.0+ridge*1.16)+crown*(25.0+strata+ridge*.45)
 return profile*(.55+.34*band)+band*3.5
static func color_at(x:float,y:float,band:int)->Color:
 var ri=Map.region_index(x)
 var base=[Color(.19,.24,.27),Color(.15,.26,.23),Color(.33,.20,.15)][ri]
 var high=[Color(.39,.42,.40),Color(.34,.39,.29),Color(.54,.35,.24)][ri]
 return base.lerp(high,smoothstep(8.0,55.0,y)).lightened(.035*band)
static func build_strip(owner:Node3D,ri:int,side:int)->void:
 var root=MeshInstance3D.new();root.name="Skyline_%d_%d"%[ri,side]
 var vs=PackedVector3Array();var cs=PackedColorArray();var ids=PackedInt32Array()
 var nx=21;var rows=6
 for j in range(rows):
  for k in range(nx):
   var x=76.0+ri*160.0+float(k)*8.0
   var d=[7.0,25.0,49.0,77.0,112.0,154.0][j]
   var z=-d if side<0 else Map.DEPTH+d
   var y=13.5 if j==0 else form(x,float(j),float(side))
   if j==5:y-=9.0
   vs.append(Vector3(x,y,z))
   cs.append(color_at(x,y,j))
 for j in range(rows-1):
  for k in range(nx-1):
   var a=j*nx+k;var b=a+1;var c=a+nx;var d=c+1
   if side>0:ids.append_array(PackedInt32Array([a,b,c,b,d,c]))
   else:ids.append_array(PackedInt32Array([a,c,b,b,c,d]))
 var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in range(vs.size()):st.set_color(cs[i]);st.add_vertex(vs[i])
 for i in ids:st.add_index(i)
 st.generate_normals()
 root.mesh=st.commit()
 var mat=StandardMaterial3D.new();mat.vertex_color_use_as_albedo=true;mat.roughness=1.0;mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 root.material_override=mat;root.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;owner.add_child(root)
