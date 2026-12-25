extends SceneTree
const Map=preload("res://scripts/frontier_map.gd")
const Surface=preload("res://scripts/surface_identity.gd")
const Chunk=preload("res://scripts/frontier_chunk.gd")
var n:=0
var passed:=0
func _initialize()->void:call_deferred("run")
func ck(s:String,v:bool)->void:
    n+=1
    if v:passed+=1
    print(("PASS " if v else "FAIL ")+s)
func run()->void:
    var source=JSON.parse_string(FileAccess.get_file_as_string("res://qa/p15/old-heights.json"))
    var max_delta=0.0
    for a in source:max_delta=maxf(max_delta,absf(Map.height(a[0],a[1])-a[2]))
    ck("preserved original pre-seam terrain %d samples max delta %.8f"%[source.size(),max_delta],max_delta<.00001)
    var sigs={}
    for d in Map.POIS:
        var recipe=Surface.weights(d.x,d.z)
        var signature="%d/%d/%.3f/%.3f/%.3f"%[d.region,1 if d.z>=320.0 else 0,recipe.x,recipe.y,recipe.z]
        if Surface.NAMES.has(d.id) and absf(recipe.x+recipe.y-1.0)<.01:sigs[signature]=true
    ck("24 distinct authored surface recipes across 6 district families",sigs.size()==24)
    var seam_error=0.0;var seam_count=0;var meshes={}
    for x in range(Map.COLS):
        for z in range(Map.ROWS):
            var tile=Vector2i(x,z)
            meshes[tile]=Chunk.make_mesh(tile,16).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
    for t in meshes:
        for off in [Vector2i.RIGHT,Vector2i.DOWN]:
            if not meshes.has(t+off):continue
            var a:PackedVector3Array=meshes[t];var b:PackedVector3Array=meshes[t+off]
            for j in range(17):
                var ya=a[j*17+16].y if off.x==1 else a[16*17+j].y
                var yb=b[j*17].y if off.x==1 else b[j].y
                seam_error=maxf(seam_error,absf(ya-yb));seam_count+=1
    ck("all 300 native terrain meshes join across %d border vertices"%seam_count,seam_error<.00001)
    var body_count=0
    for px in Map.SOUTHLINE_PASSES:
        for z in range(9,12):
            var t=Map.tile_at(Vector3(px,0,z*32+16))
            var body=StaticBody3D.new();var o=Map.origin(t);body.position=Vector3(o.x,0,o.y);root.add_child(body)
            var cs=CollisionShape3D.new();cs.shape=Chunk.make_mesh(t,16).create_trimesh_shape();body.add_child(cs);body_count+=1
    for i in range(4):await physics_frame
    var worst=0.0;var missing=0;var count=0
    for px in Map.SOUTHLINE_PASSES:
        var grade=0.0
        for z in range(300,353,2):
            var from=Vector3(px,Map.height(px,z)+10,z);var hit=root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from,from-Vector3.UP*20,1))
            if hit.is_empty():missing+=1
            else:worst=maxf(worst,absf(hit.position.y-Map.height(px,z)))
            grade=maxf(grade,absf(Map.height(px,z+2)-Map.height(px,z))/2.0)
            count+=1
        ck("pass "+str(px)+" maximum grade < 35%: "+str(grade),grade<.35)
    ck("native collision ray agreement across all three passes: %d rays"%count,missing==0 and worst<.05)
    # Godot native data-derived cartographic review, NOT gameplay raster.
    var im=Image.create_empty(480,640,false,Image.FORMAT_RGB8)
    for py in range(640):
        for px in range(480):
            var x=Map.START_X+px;var z=float(py);var h=Map.height(x,z);var ri=Map.region_index(x)
            var col=[Color(.29,.42,.50),Color(.28,.43,.32),Color(.52,.31,.23)][ri]
            if z>=320:col=[Color(.40,.57,.63),Color(.28,.51,.45),Color(.65,.39,.27)][ri]
            var f=clampf(h*.022,-.15,.40)
            col=col.lightened(f) if f>=0 else col.darkened(-f)
            if Map.visual_route_distance(x,z)<2.4:col=col.lerp(Color(.89,.81,.62),.8)
            im.set_pixel(px,py,col)
    for d in Map.POIS:
        for y in range(-3,4):
            for x in range(-3,4):
                if x*x+y*y<=9:im.set_pixel(clampi(int(d.x-Map.START_X)+x,0,479),clampi(int(d.z)+y,0,639),Color(1,.90,.45) if d.kind=="southline" else Color(.52,.95,1))
    var path=OS.get_environment("VESPER_SURVEY_OUT")
    if not path.is_empty():im.save_png(path)
    print("P15_TERRAIN_SURVEY ",passed,"/",n," max_y_delta=",max_delta," seam_error=",seam_error," collision_error=",worst," missing=",missing," meshes=",meshes.size()," native_bodies=",body_count)
    quit(n-passed)
