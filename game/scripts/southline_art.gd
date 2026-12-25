extends RefCounted
## Authored architecture by district, using shared licensed surface maps and geometry.
## Keep the actual interaction console approach clear. Art is deliberately separate
## from reward logic and cannot change the player, collision layers, or game saves.
const Map=preload("res://scripts/frontier_map.gd")
var f:Node
var art:RefCounted
func setup(frontier:Node)->void:f=frontier;art=f.world.field_art
func local(d:Dictionary,x:float,z:float)->Vector3:
    return Vector3(x,Map.height(d.x+x,d.z+z)-Map.height(d.x,d.z),z)
func box(parent:Node3D,name0:String,pos:Vector3,size0:Vector3,mat:Material,solid:bool=true,rot:=Vector3.ZERO)->Node3D:
    return art.structural_box(parent,name0,pos,size0,mat,solid,rot)
func pillar(parent:Node3D,pos:Vector3,rad:float,height:float,mat:Material,trim:Material)->void:
    var b=StaticBody3D.new();b.name="CulturePillar";b.position=pos+Vector3.UP*height*.5;parent.add_child(b)
    var mesh=MeshInstance3D.new();var c=CylinderMesh.new();c.top_radius=rad*.86;c.bottom_radius=rad;c.height=height;c.radial_segments=12;mesh.mesh=c;mesh.material_override=mat;b.add_child(mesh)
    var shape=CylinderShape3D.new();shape.radius=rad;shape.height=height;var col=CollisionShape3D.new();col.shape=shape;b.add_child(col)
    for dy in [-height*.5+.12,height*.5-.12]:
        var ring=MeshInstance3D.new();var cap=CylinderMesh.new();cap.top_radius=rad*1.27;cap.bottom_radius=rad*1.27;cap.height=.24;cap.radial_segments=12;ring.mesh=cap;ring.material_override=trim;ring.position.y=dy;b.add_child(ring)
func deck(parent:Node3D,d:Dictionary,center:Vector2,w:float,l:float,mat:Material)->float:
    # Sample the actual native-height grid plus conservative .12 margin; decks
    # are low raised structures outside primary lane, not hidden floors.
    var high=-INF;var low=INF
    for iz in range(-3,4):
        for ix in range(-3,4):
            var q=local(d,center.x+ix*w/6.0,center.y+iz*l/6.0)
            high=maxf(high,q.y);low=minf(low,q.y)
    var top=high+.16;var bottom=low-.12
    var floor_body=box(parent,"SurveyedCultureFoundation",Vector3(center.x,(top+bottom)*.5,center.y),Vector3(w,top-bottom,l),mat,true)
    floor_body.set_meta("culture_floor",{"center":center,"top":top,"width":w,"length":l})
    var edge=Vector3(center.x,top,center.y-l*.5)
    var entry=local(d,center.x,edge.z-1.8)
    var vz=(entry-edge).normalized();var vx=Vector3.UP.cross(vz).normalized();var vy=vz.cross(vx).normalized()
    var ramp=box(parent,"CultureAccessRamp",(edge+entry)*.5-vy*.08,Vector3(1.8,.16,edge.distance_to(entry)),mat,true)
    ramp.basis=Basis(vx,vy,vz);ramp.set_meta("culture_ramp",{"from":edge,"to":entry,"grade":absf(edge.y-entry.y)/1.8})
    return top
func detail(parent:Node3D,d:Dictionary)->void:
    var root=Node3D.new();root.name="CultureArt";parent.add_child(root)
    var ri=int(d.region);var second=d.requires!=""
    var floor0=art.surface(["seaworn_sandstone_brick","cobblestone_floor_04","red_sandstone_pavement"][ri],Color.WHITE)
    var wall=art.surface(["weathered_planks","marble_cliff_01","large_sandstone_blocks"][ri],[Color(.58,.70,.74),Color(.82,.87,.71),Color(.81,.65,.43)][ri])
    var trim=f.world._mat([Color(.18,.32,.40),Color(.28,.41,.28),Color(.39,.19,.10)][ri],.44,.38)
    var glow=f.world._mat(d.color,.25,.35,.75)
    # Each location has a distinct use and silhouette. The court center is
    # open; two inhabited side galleries avoid the console and route lane.
    for side in [-1,1]:
        var center=Vector2(side*7.0,3.6)
        var y=deck(root,d,center,4.8,6.4,floor0)
        if ri==0:
            for x in [-1.9,1.9]:
                for z in [-2.65,2.65]:pillar(root,Vector3(center.x+x,y,center.y+z),.24,3.7,trim,glow)
            box(root,"SteelCanopy",Vector3(center.x,y+3.83,center.y),Vector3(5.25,.26,6.8),wall,true)
            if second:
                # Cistern pairs a tank cradle with exposed support frame.
                box(root,"CisternHeader",Vector3(center.x,y+4.26,center.y),Vector3(3.6,.72,3.8),trim,true)
                for z in [-1.3,1.3]:box(root,"PressureBand",Vector3(center.x,y+4.64,center.y+z),Vector3(3.85,.14,.21),glow,true)
            for j in range(3):box(root,"RoofRib",Vector3(center.x,y+4.04,center.y-2.45+j*2.45),Vector3(5.6,.20,.25),trim,true)
            art.workbench(root,Vector3(center.x,y,center.y+1.55),PI)
            art.place(root,"barrel_03",Vector3(center.x-side*1.45,y,center.y+2.1),.83,.4,true)
            art.place(root,"industrial_wall_sconce",Vector3(center.x+side*1.35,y+2.4,center.y+2.6),.62,0,false)
            art.lamp(root,Vector3(center.x,y+2.95,center.y+.8),Color(.35,.83,1),1.6,6)
        elif ri==1:
            for x in [-1.85,1.85]:
                for z in [-2.7,2.7]:pillar(root,Vector3(center.x+x,y,center.y+z),.38,3.95,wall,trim)
            # Open arbor roof: cross-braces and living masonry, not a closed box.
            for z in [-2.7,-.9,.9,2.7]:box(root,"GardenLintel",Vector3(center.x,y+4.02,center.y+z),Vector3(4.9,.34,.40),wall,true)
            for x in [-1.85,1.85]:box(root,"VineRail",Vector3(center.x+x,y+4.2,center.y),Vector3(.28,.30,6.4),trim,true)
            if second:
                box(root,"ArchiveScreen",Vector3(center.x,y+2.0,center.y+2.96),Vector3(3.6,3.3,.24),wall,true)
                for j in range(3):box(root,"ArchiveBand",Vector3(center.x,y+1.05+j*.9,center.y+2.79),Vector3(3.8,.13,.16),trim,false)
            art.desk(root,Vector3(center.x,y,center.y+1.45),"archive",PI)
            art.place(root,"brass_diya_lantern",Vector3(center.x+side*1.4,y,center.y-2.05),.65,.1,true)
            # Native motor found the front full-width planter physically
            # blocking the accessible ramp. Two side beds preserve plants
            # and collision while leaving a two-metre central aisle.
            for x in [-1.35,1.35]:
                box(root,"MossPlanter",Vector3(center.x+x,y+.22,center.y-.55),Vector3(.62,.44,2.1),trim,true)
        else:
            for z in [-2.6,2.6]:
                pillar(root,Vector3(center.x-1.6,y,center.y+z),.46,4.8,wall,trim);pillar(root,Vector3(center.x+1.6,y,center.y+z),.46,4.8,wall,trim)
            box(root,"TitanLintel",Vector3(center.x,y+4.85,center.y),Vector3(4.6,.72,6.4),wall,true)
            box(root,"BronzeCrown",Vector3(center.x,y+5.35,center.y),Vector3(3.6,.32,5.9),trim,true)
            if second:
                box(root,"SunVaultOathSeal",Vector3(center.x,y+5.8,center.y),Vector3(2.4,.56,3.1),glow,true)
                for z in [-2.7,2.7]:box(root,"VaultFrieze",Vector3(center.x,y+4.78,center.y+z),Vector3(4.8,.42,.21),trim,false)
            art.desk(root,Vector3(center.x,y,center.y+1.6),"survey",PI)
            art.place(root,"brass_diya_lantern",Vector3(center.x-side*1.3,y,center.y-2.1),.85,0,true)
            art.lamp(root,Vector3(center.x,y+2.3,center.y+1),Color(1,.44,.13),1.9,7)
    # Low trim along the rear court. No collision inside the approach lane.
    for side in [-1,1]:
        var point=local(d,side*4.5,6.3)
        pillar(root,point,.42,2.6,wall,trim)
        art.place(root,"brass_diya_lantern",point+Vector3.UP*2.6,.47,0,false)

    # Site-specific landscape framing using licensed, already-warmed meshes and
    # their real LOD/collision. No tree or boulder in the movement corridor.
    for side in [-1,1]:
        var slug=["poly-moss-rock-04","poly-real-tree","poly-crown-rock"][ri]
        if f.assets.ready(slug):
            f.assets.hero_model(root,slug,local(d,side*10.0,9.5),[2.8,8.4,4.5][ri],side*.5,true)
        if ri==1 and f.assets.ready("green-fern-frond"):
            for j in range(3):f.assets.hero_model(root,"green-fern-frond",local(d,side*(9.7+j*.4),7.5+j*.65),.85+j*.15,j*.37,false)
