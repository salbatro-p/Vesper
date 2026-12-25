extends RefCounted
## Shared-resource LOD library. Each vendor model was decimated offline into three
## mesh nodes in one GLB, sharing its material/texture resources.
const DIR="res://assets/models/frontiers/"
const NAMES=["poly-moss-rock-01","poly-moss-rock-04","electrical-substation","poly-real-tree","green-fern-frond","poly-ash-tree","jungle-temple-ruins"]
var cache:Dictionary={}
var pending:Dictionary={}
var request_queue:Array=[]
func warm_request()->void:
    request_queue=NAMES.duplicate()
func warm_poll()->void:
    for slug in pending.keys():
        if ResourceLoader.load_threaded_get_status(pending[slug])==ResourceLoader.THREAD_LOAD_LOADED:
            _read(slug,ResourceLoader.load_threaded_get(pending[slug]))
            pending.erase(slug)
            break # only one native resource extraction per frame
    if pending.size()<2 and not request_queue.is_empty():
        var slug=request_queue.pop_front();var path=DIR+slug+"-frontier.glb"
        if ResourceLoader.load_threaded_request(path,"PackedScene",false)==OK:pending[slug]=path
        else:push_error("Failed LOD request "+slug)
func ready(slug:String)->bool:return cache.has(slug)
func _collect(n:Node,variants:Array)->void:
    if n is MeshInstance3D and n.mesh!=null:
        var name0=str(n.name)
        for i in range(3):
            if name0.begins_with("LOD"+str(i)):variants[i]={"mesh":n.mesh,"transform":n.transform}
    for c in n.get_children():_collect(c,variants)
func _read(slug:String,packed:PackedScene)->void:
    if cache.has(slug) or packed==null:return
    var root=packed.instantiate()
    var variants:Array=[null,null,null]
    _collect(root,variants)
    if variants[0]==null or variants[1]==null or variants[2]==null:
        push_error("Missing authored LOD node: "+slug)
        root.free();return
    # MultiMesh foliage must use alpha scissor, avoiding huge sorted blended leaves.
    for lod in variants:
        for i in range(lod.mesh.get_surface_count()):
            var m=lod.mesh.surface_get_material(i)
            if slug=="poly-ash-tree" and m is StandardMaterial3D:
                m.albedo_color=Color(.44,.36,.30);m.roughness=.89
            if m is StandardMaterial3D and "Canopy Cards" in m.resource_name:
                m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
                m.alpha_scissor_threshold=.43;m.cull_mode=BaseMaterial3D.CULL_DISABLED
                m.roughness=.85
    # Every authored export has one mesh instance per LOD.
    var b:AABB=variants[0].mesh.get_aabb()
    cache[slug]={"lods":variants,"bounds":b}
    # Native shared source geometry with independent ash-scorched PBR materials.
    if slug=="poly-moss-rock-01":
        var ash_variants=[]
        for entry in variants:
            var copied:Mesh=entry.mesh.duplicate()
            for i in range(copied.get_surface_count()):
                var original=copied.surface_get_material(i)
                if original is StandardMaterial3D:
                    var dark=original.duplicate() as StandardMaterial3D;dark.albedo_color=Color(.49,.45,.41);dark.roughness=.92
                    copied.surface_set_material(i,dark)
            ash_variants.append({"mesh":copied,"transform":entry.transform})
        cache["poly-crown-rock"]={"lods":ash_variants,"bounds":b}
    root.free()
func get_asset(slug:String)->Dictionary:
    if not cache.has(slug):
        if pending.has(slug):
            var path:String=pending[slug]
            _read(slug,ResourceLoader.load_threaded_get(path));pending.erase(slug)
        else:_read(slug,load(DIR+slug+"-frontier.glb") as PackedScene)
    return cache.get(slug,{})
func transform_for(slug:String,at:Vector3,height:float,yaw:float)->Transform3D:
    var a=get_asset(slug)
    if a.is_empty():return Transform3D.IDENTITY
    var bounds:AABB=a.bounds
    # Uniform scale preserves morphology. Bottom centre meets terrain.
    var scale=height/maxf(bounds.size.y,.001)
    var basis=Basis(Vector3.UP,yaw).scaled(Vector3.ONE*scale)
    var bottom=Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)
    return Transform3D(basis,at-basis*bottom)
func add_batch(root:Node3D,slug:String,transforms:Array[Transform3D],hero:bool=false)->int:
    var a=get_asset(slug)
    if a.is_empty() or transforms.is_empty():return 0
    var lods:Array=a.lods
    var ranges=[Vector2(0,18),Vector2(18,43),Vector2(43,112)] if hero else [Vector2(0,0),Vector2(0,34),Vector2(34,112)]
    var added=0
    for i in range(3):
        if ranges[i].y<=0:continue
        var multi=MultiMesh.new();multi.transform_format=MultiMesh.TRANSFORM_3D;multi.mesh=lods[i].mesh;multi.instance_count=transforms.size()
        for j in range(transforms.size()):
            multi.set_instance_transform(j,transforms[j]*lods[i].transform)
        var n=MultiMeshInstance3D.new();n.name=slug.replace("-","_")+"_LOD"+str(i);n.multimesh=multi
        n.visibility_range_begin=ranges[i].x;n.visibility_range_end=ranges[i].y;n.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
        n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if i==0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        root.add_child(n);added+=1
    return added
func low_cover(parent:Node3D,slug:String,transforms:Array[Transform3D])->int:
    if not cache.has(slug) or transforms.is_empty():return 0
    var a=cache[slug];var lod=a.lods[2]
    var mm=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=lod.mesh;mm.instance_count=transforms.size()
    for i in range(transforms.size()):mm.set_instance_transform(i,transforms[i]*lod.transform)
    var node=MultiMeshInstance3D.new();node.name="Understory_LOD2";node.multimesh=mm;node.visibility_range_end=37;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;parent.add_child(node)
    return transforms.size()
func drain()->void:
    for slug in pending.keys():
        var path:String=pending[slug]
        if ResourceLoader.load_threaded_get_status(path) in [ResourceLoader.THREAD_LOAD_IN_PROGRESS,ResourceLoader.THREAD_LOAD_LOADED]:ResourceLoader.load_threaded_get(path)
    pending.clear();request_queue.clear()
func hero_model(parent:Node3D,slug:String,at:Vector3,height:float,yaw:float,collision:bool)->Node3D:
    var a=get_asset(slug)
    if a.is_empty():return null
    var t=transform_for(slug,at,height,yaw)
    var holder=StaticBody3D.new() if collision else Node3D.new()
    holder.name=slug.replace("-","_")+"_landmark";parent.add_child(holder)
    holder.transform=t
    for i in range(3):
        var mi=MeshInstance3D.new();mi.mesh=a.lods[i].mesh;mi.transform=a.lods[i].transform
        mi.visibility_range_begin=[0,34,75][i];mi.visibility_range_end=[34,75,180][i]
        mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if i<2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        holder.add_child(mi)
    if collision:
        # Collision from actual geometry, retained while visual LOD changes.
        var col=CollisionShape3D.new();col.shape=a.lods[1].mesh.create_trimesh_shape();col.transform=a.lods[1].transform
        if col.shape is ConcavePolygonShape3D:col.shape.backface_collision=true
        holder.add_child(col)
    return holder
