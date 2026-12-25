extends Node3D
const Arch=preload("res://scripts/frontier_architecture.gd")
const Chronology=preload("res://scripts/chronology_data.gd")
const SurfaceIdentity=preload("res://scripts/surface_identity.gd")
const Enc=preload("res://scripts/frontier_encounters.gd")
const Map=preload("res://scripts/frontier_map.gd")
var director:Node
var tile:=Vector2i.ZERO
var coord:=Vector2.ZERO
var terrain:MeshInstance3D
var collider:StaticBody3D
var prop_count:=0
var tree_count:=0
var lod_batches:=0
var landmark_count:=0
var stable_props:Array=[]
var hazard_nodes:Array=[]
var prop_plan:Array=[]
var prop_cursor:=0
var prop_batches:Dictionary={}
var collision_batches:Dictionary={}
var batch_keys:Array=[]
var landmark_plan:Array=[]
var architecture_plan:Array=[]
# Authored distant-but-reachable hero silhouettes using already licensed
# detailed CC0 geometry, not procedural box substitutes.
const BACKDROPS=[
    {"kind":"hero_backdrop","id":"foundry_works","x":192.0,"z":17.5,"slug":"industrial-factory-building","sz":Vector3(24,12,12),"yaw":0.0,"tint":Color(.57,.64,.68)},
    {"kind":"hero_backdrop","id":"veil_ruin","x":334.0,"z":16.0,"slug":"jungle-temple-ruins","sz":Vector3(16,12,13),"yaw":0.0,"tint":Color(.80,.91,.74)},
    {"kind":"hero_backdrop","id":"crown_ruin","x":503.0,"z":17.0,"slug":"castle-ruins","sz":Vector3(23,15,14),"yaw":0.0,"tint":Color(.56,.48,.43)}
]
var backdrop_count:=0
var architecture_parts:=0
var architecture_shapes:=0
var architecture_surfaces:=0
var architecture_triangles:=0
var understory_count:=0
var stage:=0
var complete:=false

func configure(owner:Node,t:Vector2i)->void:
    director=owner;tile=t;coord=Map.origin(tile);position=Vector3(coord.x,0,coord.y)
    name="Sector_%02d_%02d"%[t.x,t.y]
func _ready()->void:
    var ri=Map.region_index(coord.x+16)
    terrain=MeshInstance3D.new();terrain.name="Terrain";terrain.mesh=make_mesh(tile,16);terrain.material_override=director.terrain_materials[director.terrain_index(tile)];add_child(terrain)
    collider=StaticBody3D.new();collider.name="TerrainCollision";collider.collision_layer=1;collider.collision_mask=1;add_child(collider)
    var col=CollisionShape3D.new();col.shape=terrain.mesh.create_trimesh_shape()
    if col.shape is ConcavePolygonShape3D:col.shape.backface_collision=true
    collider.add_child(col)
    # Terrain + collision are published immediately. All authored scenery/physics
    # props are queued in small chunks over subsequent frames.
    for poi in Map.POIS:
        if float(poi.x)>=coord.x and float(poi.x)<coord.x+32 and float(poi.z)>=coord.y and float(poi.z)<coord.y+32:landmark_plan.append(poi)
    for d in BACKDROPS:
        if d.x>=coord.x and d.x<coord.x+32 and d.z>=coord.y and d.z<coord.y+32:landmark_plan.append(d)
    for d in Arch.SITES:
        if d.x>=coord.x and d.x<coord.x+32 and d.z>=coord.y and d.z<coord.y+32:
            for phase in range(d.phases):architecture_plan.append({"site":d,"phase":phase})
    # Authored silhouette and density: service yards flank the industrial road.
    if ri==0 and tile.y in [1,3] and tile.x%2==int(tile.y/2)%2:
        var px=coord.x+16;var pz=coord.y+16
        if _clear(px,pz,10):landmark_plan.append({"kind":"industrial_site","region":0,"x":px,"z":pz,"variant":tile.x+tile.y,"name":"SERVICE YARD"})
    if ri==2 and tile.y in [1,3] and tile.x%2==0:
        var px=coord.x+16;var pz=coord.y+15
        if _clear(px,pz,11):landmark_plan.append({"kind":"crown_site","region":2,"x":px,"z":pz,"variant":tile.x+tile.y,"name":"ASH MONOLITH"})


static func make_mesh(t:Vector2i,divisions:int)->ArrayMesh:
    var o=Map.origin(t);var step=Map.CHUNK/divisions;var stride=divisions+1
    var verts=PackedVector3Array();var normals=PackedVector3Array();var tangents=PackedFloat32Array();var colors=PackedColorArray();var uv=PackedVector2Array();var inds=PackedInt32Array()
    # One height evaluation per vertex plus one sample border for seam-consistent normals.
    var border=divisions+3
    var height_samples=PackedFloat32Array();height_samples.resize(border*border)
    for iz in range(border):
        for ix in range(border):
            height_samples[iz*border+ix]=Map.height(o.x+(ix-1)*step,o.y+(iz-1)*step)
    for iz in range(stride):
        for ix in range(stride):
            var x=o.x+ix*step;var z=o.y+iz*step;var k=(iz+1)*border+ix+1
            var y=height_samples[k]
            verts.append(Vector3(ix*step,y,iz*step))
            var hx=(height_samples[k+1]-height_samples[k-1])/(2.0*step)
            var hz=(height_samples[k+border]-height_samples[k-border])/(2.0*step)
            normals.append(Vector3(-hx,1,-hz).normalized())
            var tangent=Vector3(1,hx,0).normalized();tangents.append_array(PackedFloat32Array([tangent.x,tangent.y,tangent.z,1.0]))
            var w=SurfaceIdentity.weights(x,z)
            colors.append(Color(1.0-smoothstep(2.6,5.5,Map.visual_route_distance(x,z)),w.x,w.y,w.z))
            uv.append(Vector2(x,z)*.44)
    for iz in range(divisions):
        for ix in range(divisions):
            var a=iz*stride+ix;var b=a+1;var c=a+stride;var d=c+1
            inds.append_array(PackedInt32Array([a,b,c,b,d,c]))
    var arrays=[];arrays.resize(Mesh.ARRAY_MAX);arrays[Mesh.ARRAY_VERTEX]=verts;arrays[Mesh.ARRAY_NORMAL]=normals;arrays[Mesh.ARRAY_TANGENT]=tangents;arrays[Mesh.ARRAY_COLOR]=colors;arrays[Mesh.ARRAY_TEX_UV]=uv;arrays[Mesh.ARRAY_INDEX]=inds
    var mesh=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);return mesh
func _loc(x:float,z:float)->Vector3:return Vector3(x-coord.x,Map.height(x,z),z-coord.y)
func _offset_ground(loc:Vector3,dx:float,dz:float)->Vector3:
    return _loc(coord.x+loc.x+dx,coord.y+loc.z+dz)

func _clear(x:float,z:float,clearance:float)->bool:
    if Map.visual_route_distance(x,z)<clearance or Arch.reserve(x,z):return false
    if absf(x-318.0)<11.0 and absf(z-287.0)<7.0:return false
    for d in Chronology.ALL_REALMS:
        if absf(x-float(d.x))<9.0 and absf(z-Data_gate_z(d))<11.0:return false
    for d in BACKDROPS:
        if absf(x-d.x)<d.sz.x*.56+1.0 and absf(z-d.z)<d.sz.z*.56+1.0:return false
    for p in Map.POIS:
        if Vector2(x-float(p.x),z-float(p.z)).length()<9.5:return false
        if p.kind=="southline" and absf(x-p.x)<12.0 and absf(z-p.z-2.0)<9.0:return false
        if p.kind=="southline" and Vector2(x-p.x-24.0,z-p.z-5.0).length()<maxf(p.size.x,p.size.z)*.7+3.0:return false
        if p.kind=="anomaly":
            if Vector2(x-float(p.x)-11.0,z-float(p.z)+10.0).length()<7.5:return false
            var station:Vector2=preload("res://scripts/field_art.gd").HISTORIC_STATIONS[p.id]
            if Vector2(x-float(p.x)-station.x,z-float(p.z)-station.y).length()<4.6:return false
    # Authored encounter clearings, not runtime collision removal. Old profiles
    # contain no procedural prop transforms; deterministic homes remain stable.
    for d in Enc.DEFS+Enc.WITNESSES:
        var radius=9.0 if d.role=="giant" else 4.0
        if Vector2(x-float(d.x),z-float(d.z)).length()<radius:return false
    return true
func Data_gate_z(d:Dictionary)->float:return float(d.get("gate_z",Map.south_route_z(d.x)+8.0))
func _ground_prop(body:StaticBody3D,shape:Shape3D,pos:Vector3)->void:
    body.position=pos;body.collision_layer=1;body.collision_mask=1;add_child(body)
    var col=CollisionShape3D.new();col.shape=shape;body.add_child(col)
func _tree_collision(local:Vector3,height:float)->void:
    var body=StaticBody3D.new();body.name="Trunk"
    var shape=CylinderShape3D.new();shape.radius=clampf(height*.040,.22,.65);shape.height=height*.68
    _ground_prop(body,shape,local+Vector3.UP*(shape.height*.5))
func _rock_collision(local:Vector3,height:float)->void:
    var body=StaticBody3D.new();body.name="Boulder"
    var shape=SphereShape3D.new();shape.radius=height*.46
    _ground_prop(body,shape,local+Vector3.UP*(height*.42))
func _plan_props(ri:int)->void:
    var rng=RandomNumberGenerator.new();rng.seed=5603+tile.x*8191+tile.y*3211
    var picks=([["poly-moss-rock-01",1.4],["poly-moss-rock-04",1.5]] if ri==0 else [["poly-real-tree",9.5],["poly-real-tree",8.2],["green-fern-frond",1.0],["poly-moss-rock-04",2.5]]) if ri<2 else [["poly-ash-tree",7.0],["poly-crown-rock",4.0],["poly-crown-rock",2.3]]
    var desired=([7,30,16] if tile.y<5 else [10,23,20] if tile.y<10 else [12,16,13])[ri]
    var accepted:Array[Vector2]=[]
    for j in range(desired*4):
        if prop_plan.size()>=desired:break
        var x=coord.x+rng.randf_range(2.25,29.75);var z=coord.y+rng.randf_range(2.25,29.75)
        if not _clear(x,z,4.6 if ri==1 else 5.2):continue
        var p=Vector2(x,z)
        var spacing:=2.7 if ri==1 else 3.4
        var near=false
        for old in accepted:
            if p.distance_to(old)<spacing:near=true;break
        if near:continue
        var pick=picks[(j+tile.x+tile.y)%picks.size()]
        var slug:String=pick[0]
        var height:float=float(pick[1])*rng.randf_range(.72,1.26)
        if ri==1 and j%5==0:slug="poly-real-tree";height=rng.randf_range(8.5,12.5)
        var local=_loc(x,z)
        if "rock" in slug or slug=="mossy-boulder":local.y-=height*.16
        var hero=ri==1 and (slug=="fantasy-magic-tree" and prop_plan.size()%4==0 or slug=="poly-real-tree" and prop_plan.size()%3==0)
        prop_plan.append({"slug":slug,"local":local,"height":height,"yaw":rng.randf_range(0,TAU),"hero":hero})
        accepted.append(p)

func advance_build()->bool:
    if complete:return false
    var ri=Map.region_index(coord.x+16)
    if stage==0:
        _plan_props(ri);stage=1;return true
    if stage==1:
        if prop_cursor>=prop_plan.size():
            batch_keys=prop_batches.keys();stage=2;return true
        # one small group of colliders; resource extraction is staged by director.
        for j in range(3):
            if prop_cursor>=prop_plan.size():break
            var spec=prop_plan[prop_cursor]
            if not director.assets.ready(spec.slug):return false
            var key=spec.slug+("|hero" if spec.hero else "|scatter")
            if not prop_batches.has(key):prop_batches[key]=[]
            prop_batches[key].append(director.assets.transform_for(spec.slug,spec.local,spec.height,spec.yaw))
            if not collision_batches.has(key):collision_batches[key]=[]
            collision_batches[key].append(spec)
            prop_cursor+=1
        return true
    if stage==2:
        if batch_keys.is_empty():stage=3;return true
        var key=batch_keys.pop_front();var parts=str(key).split("|")
        var transforms:Array[Transform3D]=[]
        for t in prop_batches[key]:transforms.append(t)
        # Visual batch and physical bodies appear in the same slice.
        lod_batches+=director.assets.add_batch(self,parts[0],transforms,parts[1]=="hero")
        for spec in collision_batches[key]:
            if "tree" in spec.slug:_tree_collision(spec.local,spec.height);tree_count+=1
            elif "rock" in spec.slug or spec.slug=="mossy-boulder":_rock_collision(spec.local,spec.height)
            prop_count+=1
        return true
    if stage==3:
        if landmark_plan.is_empty():stage=4;return true
        var poi=landmark_plan[0]
        if not director.landmark_assets_ready(poi):return false
        landmark_plan.pop_front();_place_landmark(ri,poi);return true
    if stage==4:
        if architecture_plan.is_empty():stage=5;return true
        var job=architecture_plan[0]
        if not director.architecture_ready(job.site,job.phase):return false
        architecture_plan.pop_front()
        var stats=Arch.new().build(self,job.site,job.phase,director.architecture_materials)
        architecture_parts+=stats.parts;architecture_shapes+=stats.shapes;architecture_surfaces+=stats.surfaces;architecture_triangles+=stats.triangles
        return true
    if stage==5:
        if ri==1:
            if not director.assets.ready("green-fern-frond"):return false
            var rng=RandomNumberGenerator.new();rng.seed=9982+tile.x*1721+tile.y*9823
            var transforms:Array[Transform3D]=[]
            for i in range(32):
                if transforms.size()>=14:break
                var x=coord.x+rng.randf_range(1.8,30.2);var z=coord.y+rng.randf_range(1.8,30.2)
                if not _clear(x,z,3.25):continue
                transforms.append(director.assets.transform_for("green-fern-frond",_loc(x,z),rng.randf_range(.45,.95),rng.randf_range(0,TAU)))
            understory_count=director.assets.low_cover(self,"green-fern-frond",transforms)
        complete=true;return true
    return false

func _place_landmark(ri:int,poi:Dictionary)->void:
    var x=float(poi.x);var z=float(poi.z)
    var loc=_loc(x,z);landmark_count+=1
    var color:Color=Map.REGIONS[ri].color
    if poi.kind=="anomaly":return # interactive shrine belongs to anomaly director
    if poi.kind=="southline":
        # Actual authored structure with solid collision sits behind the interaction court.
        _old_model(poi.slug,_offset_ground(loc,24.0,5.0),poi.size,0.0,true)
        _marker(_offset_ground(loc,-5.5,-2.0),poi.name,poi.color)
        return
    if poi.kind=="hero_backdrop":
        _hero_backdrop(poi,loc);return
    if poi.kind=="industrial_site":
        var v=int(poi.variant)%3
        var slug=["abandoned-warehouse-building","modern-factory-building","port-container-crane"][v]
        var sz=[Vector3(13,8,13),Vector3(15,8,12),Vector3(10,17,10)][v]
        _old_model(slug,loc,sz,PI*.5,true)
        for k in range(2):
            _old_model("40-foot-shipping-container",_offset_ground(loc,(k-.5)*4.0,8.2),Vector3(2.5,2.6,6.2),PI*.5,true)
        return
    elif poi.kind=="crown_site":
        _old_model("ancient-egyptian-obelisk",loc,Vector3(2.5,13,2.5),.6,true)
        _old_model("ancient-ruins",_offset_ground(loc,5,4),Vector3(9,5,9),-.7,true)
        return
    elif poi.kind=="machine":
        # Substation fenced pad; its actual LOD1 mesh collision, not an oversized box.
        director.assets.hero_model(self,"electrical-substation",_offset_ground(loc,0,5.5),8.6,PI*.25,true)
        _marker(loc+Vector3(0,.15,-4.2),poi.name,color)
    elif poi.kind=="ruin":
        # Detailed native architecture now published by the phased site builder.
        # Keep the original authored POI marker with the exact same coordinates.
        _marker(_offset_ground(loc,5.5,5.0),poi.name,color)
    elif poi.kind=="wild":
        # Landmark staging: unique terrain silhouette; actual hazard in director.
        if ri==1:director.assets.hero_model(self,"poly-real-tree",_offset_ground(loc,6,0),13.5,.4,true)
        else:director.assets.hero_model(self,"poly-ash-tree",_offset_ground(loc,6,0),9.5,-.3,true)
        _marker(loc+Vector3(0,.1,-5),poi.name,color)
    elif poi.kind=="checkpoint":
        _old_model("sci-fi-power-generator",_offset_ground(loc,0,4.0),Vector3(2.2,2.8,2.2),PI*.25,true)
        _marker(loc+Vector3.ZERO,poi.name,color)
    else:
        _old_model("stone-archway" if ri>0 else "sci-fi-portal-gate",_offset_ground(loc,0,5.0),Vector3(5.7,5.7,2.6),PI*.5,false)
        _marker(loc,poi.name,color)
func _old_model(slug:String,at:Vector3,sz:Vector3,yaw:float,solid:bool)->void:
    var root=director.world.visual(slug,sz)
    if root==null:return
    if solid:
        var b=StaticBody3D.new();b.name=slug.replace("-","_");b.position=at+Vector3.UP*sz.y*.5;b.rotation.y=yaw;add_child(b);b.add_child(root)
        var shape=BoxShape3D.new();shape.size=sz
        var cs=CollisionShape3D.new();cs.shape=shape;b.add_child(cs)
    else:
        root.position=at+Vector3.UP*sz.y*.5;root.rotation.y=yaw;add_child(root)
func _marker(at:Vector3,title:String,c:Color)->void:
    # Distinct in-world beacon: small physical plinth plus light, sign unobstructed.
    var node=Node3D.new();node.position=at;add_child(node)
    var mesh=MeshInstance3D.new();var cylinder=CylinderMesh.new();cylinder.top_radius=.37;cylinder.bottom_radius=.48;cylinder.height=.45;mesh.mesh=cylinder;mesh.position.y=.225;mesh.material_override=director.marker_metal;node.add_child(mesh)
    var crystal=MeshInstance3D.new();var gem=PrismMesh.new();gem.size=Vector3(.43,1.3,.43);crystal.mesh=gem;crystal.position.y=1.08;crystal.material_override=director.marker_mats[Map.region_index(coord.x+16)];node.add_child(crystal)
    var label=Label3D.new();label.position.y=2.3;label.text=title;label.font_size=36;label.pixel_size=.008;label.billboard=BaseMaterial3D.BILLBOARD_ENABLED;label.modulate=c;label.outline_size=8;label.visibility_range_begin=3.5;label.visibility_range_end=35;node.add_child(label)


func _tint_hero(node:Node,tint:Color)->void:
    if node is MeshInstance3D and node.mesh:
        for i in range(node.mesh.get_surface_count()):
            var source=node.get_active_material(i)
            if source is StandardMaterial3D:
                var material=source.duplicate() as StandardMaterial3D
                material.albedo_color*=tint
                material.roughness=maxf(.65,material.roughness)
                node.set_surface_override_material(i,material)
    for child in node.get_children():_tint_hero(child,tint)
func _backdrop_faces(node:Node3D,xf:Transform3D,out:PackedVector3Array)->void:
    var t=xf*node.transform
    if node is MeshInstance3D and node.mesh!=null:
        out.append_array(t*node.mesh.get_faces())
    for child in node.get_children():
        if child is Node3D:_backdrop_faces(child,t,out)
func _hero_backdrop(d:Dictionary,loc:Vector3)->void:
    if d.slug=="jungle-temple-ruins":
        var holder=director.assets.hero_model(self,d.slug,loc-Vector3.UP*.35,d.sz.y,d.yaw,true)
        if is_instance_valid(holder):
            holder.name="Hero_"+d.id;holder.set_meta("hero_backdrop",d.id);backdrop_count+=1
            _tint_hero(holder,d.tint)
        return
    var body=StaticBody3D.new();body.name="Hero_"+d.id
    body.position=loc+Vector3.UP*(d.sz.y*.5-.4);body.rotation.y=d.yaw;body.collision_layer=1;body.collision_mask=1
    var art=director.world.visual(d.slug,d.sz);body.add_child(art)
    _tint_hero(art,d.tint)
    var faces=PackedVector3Array()
    _backdrop_faces(art,Transform3D.IDENTITY,faces)
    if faces.is_empty():body.free();push_error("Hero backdrop mesh has no faces "+String(d.id));return
    var collision=CollisionShape3D.new();var shape=ConcavePolygonShape3D.new();shape.set_faces(faces);shape.backface_collision=true;collision.shape=shape;body.add_child(collision)
    body.set_meta("hero_backdrop",d.id);body.set_meta("collision_triangles",faces.size()/3);add_child(body);backdrop_count+=1
