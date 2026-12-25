extends RefCounted
## Three reusable live viewports; 36 original functional-item models and authored material families.
static func material(c:Color,glow:float=0.0)->StandardMaterial3D:
    var m:=StandardMaterial3D.new();m.albedo_color=c;m.roughness=.38;m.metallic=.48
    if glow>0:m.emission_enabled=true;m.emission=c;m.emission_energy_multiplier=glow
    if glow<=0:
        var family="gunmetal" if c.r<.2 else "bronze" if c.r>c.b*1.3 else "silver"
        m.albedo_texture=load("res://assets/textures/forge/"+family+"_albedo.png")
        m.normal_enabled=true;m.normal_texture=load("res://assets/textures/forge/"+family+"_normal.png")
        m.normal_scale=.65
        m.roughness_texture=load("res://assets/textures/forge/"+family+"_roughness.png")
    return m
static func put(root:Node3D,mesh:Mesh,mat:Material,pos:Vector3,rot:Vector3=Vector3.ZERO)->MeshInstance3D:
    var i:=MeshInstance3D.new();i.mesh=mesh;i.material_override=mat;i.position=pos;i.rotation=rot;i.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;root.add_child(i);return i
static func torus(root:Node3D,r:float,w:float,m:Material,rot:Vector3=Vector3.ZERO,pos:Vector3=Vector3.ZERO)->void:
    var t:=TorusMesh.new();t.inner_radius=r-w;t.outer_radius=r;t.rings=32;t.ring_segments=8;put(root,t,m,pos,rot)
static func cube(root:Node3D,sz:Vector3,m:Material,pos:Vector3,rot:Vector3=Vector3.ZERO)->void:
    # Smooth normals on actual rounded box geometry, rather than unlit primitive blocks.
    var b:=BoxMesh.new();b.size=sz;b.subdivide_width=5;b.subdivide_height=5;b.subdivide_depth=5
    var arrays=b.surface_get_arrays(0)
    var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
    var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
    var radius=minf(sz.x,minf(sz.y,sz.z))*.22
    var inner=sz*.5-Vector3.ONE*radius
    for k in range(vertices.size()):
        var v=vertices[k]
        var q=Vector3(clampf(v.x,-inner.x,inner.x),clampf(v.y,-inner.y,inner.y),clampf(v.z,-inner.z,inner.z))
        var normal=(v-q).normalized()
        if normal.length()>.01:vertices[k]=q+normal*radius;normals[k]=normal
    arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_NORMAL]=normals
    var rounded:=ArrayMesh.new();rounded.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    put(root,rounded,m,pos,rot)
static func tube(root:Node3D,r1:float,r2:float,h:float,m:Material,pos:Vector3,rot:Vector3=Vector3.ZERO)->void:
    var c:=CylinderMesh.new();c.top_radius=r1;c.bottom_radius=r2;c.height=h;c.radial_segments=20;put(root,c,m,pos,rot)
static func sphere(root:Node3D,r:float,m:Material,pos:Vector3,stretch:Vector3=Vector3.ONE)->void:
    var s:=SphereMesh.new();s.radius=r;s.height=r*2;s.radial_segments=24;s.rings=12
    put(root,s,m,pos).scale=stretch

static func palette(i:int)->Color:
    return [Color(.72,.31,1),Color(1,.68,.20),Color(.24,.83,.79),Color(.24,.58,1),Color(.78,.42,1),Color(.40,.91,.78),Color(.45,.76,1),Color(.29,.85,1),Color(.70,.85,.95),Color(.91,.34,.40),Color(.28,1,.71),Color(.94,.76,.27),Color(.31,.88,.70),Color(.44,1,.40),Color(1,.68,.20),Color(.53,.86,1),Color(.68,.57,1),Color(1,.25,.10),Color(.47,.88,.80),Color(.49,.76,.91),Color(.86,.68,.30),Color(.66,.46,1),Color(.38,.88,.91),Color(.97,.55,.28),Color(.85,.72,.40),Color(.14,.75,.97),Color(.44,1,.52),Color(.32,.83,1),Color(1,.75,.35),Color(.65,.50,1),Color(.86,.69,.29),Color(.36,.88,.76),Color(.9,.75,.53),Color(.54,1,.73),Color(.57,.82,1),Color(1,.48,.21)][i]

static func design(n:Node3D,i:int)->void:
    var c=palette(i);var dark=material(Color(.085,.13,.19));var neon=material(c,.68);var steel=material(Color(.42,.49,.56));var gold=material(Color(.76,.56,.28))
    match i:
        0: # gravitational gyroscope; offset field coils and dark singularity
            var voidmat=material(Color(.018,.012,.040))
            sphere(n,.28,voidmat,Vector3.ZERO,Vector3(1,.90,1))
            torus(n,.38,.037,neon,Vector3(.25,.45,.12))
            torus(n,.52,.073,steel,Vector3(.38,0,.23))
            for j in range(3):
                var a=j*TAU/3.0
                var pos=Vector3(cos(a)*.55,sin(a)*.55,0)
                cube(n,Vector3(.18,.26,.22),dark,pos,Vector3(0,0,a-PI*.5))
                cube(n,Vector3(.065,.16,.23),neon,pos,Vector3(0,0,a-PI*.5))
                sphere(n,.048,gold,pos+Vector3(0,0,.14))
            torus(n,.47,.039,neon,Vector3(1.07,.65,.11))
            torus(n,.61,.025,dark,Vector3(.72,1.2,0))
        1: # elongated faceted solar collector, segmented shell rather than another globe
            var prism:=PrismMesh.new();prism.size=Vector3(.43,.96,.42)
            put(n,prism,neon,Vector3(0,.07,0),Vector3(0,0,.12))
            for side in [-1,1]:
                cube(n,Vector3(.12,.74,.26),gold,Vector3(.29*side,0,0),Vector3(0,0,-side*.19))
                cube(n,Vector3(.07,.53,.075),dark,Vector3(.24*side,-.03,.16),Vector3(0,0,-side*.18))
                for j in range(3):cube(n,Vector3(.065,.031,.13),neon,Vector3(.30*side,-.18+j*.16,.18))
            tube(n,.23,.31,.18,steel,Vector3(0,-.48,0))
            tube(n,.17,.23,.12,gold,Vector3(0,.54,0))
            for j in range(4):
                var angle=j*TAU/4
                cube(n,Vector3(.13,.08,.13),dark,Vector3(cos(angle)*.24,-.48,sin(angle)*.24))
        2: # coiled ascender motor
            tube(n,.18,.18,1.12,dark,Vector3.ZERO)
            for j in range(5):torus(n,.43,.13,neon if j%2==0 else steel,Vector3.ZERO,Vector3(0,-.40+j*.20,0))
            for yy in [-.58,.58]:tube(n,.27,.27,.10,steel,Vector3(0,yy,0))
        3: # angular dual-cell reactor, unlike the ring gyroscope
            cube(n,Vector3(.54,.96,.33),dark,Vector3.ZERO)
            for side in [-1,1]:
                tube(n,.124,.124,.63,neon,Vector3(side*.17,0,.22))
                for h in [-.36,.36]:tube(n,.15,.15,.11,steel,Vector3(side*.17,h,.22))
                cube(n,Vector3(.075,.74,.10),steel,Vector3(side*.31,0,.08),Vector3(0,0,side*.10))
                cube(n,Vector3(.13,.09,.08),gold,Vector3(side*.18,-.47,.10))
            cube(n,Vector3(.62,.12,.42),steel,Vector3(0,-.43,.06))
            cube(n,Vector3(.50,.13,.37),dark,Vector3(0,.43,.06))
            for j in range(5):cube(n,Vector3(.055,.027,.025),neon,Vector3(-.16+j*.08,-.41,.29))
            sphere(n,.083,neon,Vector3(0,.42,.27))
        4: # archive recorder
            cube(n,Vector3(.54,.98,.34),dark,Vector3.ZERO,Vector3(0,.1,.08))
            for j in range(5):cube(n,Vector3(.34,.05,.035),neon,Vector3(0,.35-j*.16,.19))
            torus(n,.69,.03,neon,Vector3(.5,0,.6))
        5: # pair of greaves
            for side in [-1,1]:
                var sx=side*.26
                tube(n,.13,.17,.52,dark,Vector3(sx,.15,-.025),Vector3(0,0,side*.10))
                cube(n,Vector3(.25,.43,.15),steel,Vector3(sx,.14,.13),Vector3(-.07,0,side*.10))
                sphere(n,.18,steel,Vector3(sx,-.10,.17),Vector3(.88,.56,1.28))
                cube(n,Vector3(.33,.12,.58),dark,Vector3(sx,-.24,.11),Vector3(.06,0,0))
                cube(n,Vector3(.28,.055,.48),steel,Vector3(sx,-.19,.12))
                for j in range(3):cube(n,Vector3(.20,.03,.032),neon,Vector3(sx,.23-j*.10,.23))
                for j in range(2):cube(n,Vector3(.053,.04,.15),neon,Vector3(sx+side*.10,-.20,.10+j*.12))
                cube(n,Vector3(.14,.17,.12),steel,Vector3(sx,-.11,-.19))
        6: # spring thrust spurs
            for side in [-1,1]:
                tube(n,.18,.27,.44,dark,Vector3(side*.30,0,0),Vector3(0,0,side*.14))
                for j in range(3):torus(n,.27,.065,neon,Vector3(0,0,side*.14),Vector3(side*.30,-.20+j*.18,0))
                tube(n,.12,.21,.20,steel,Vector3(side*.30,.36,0))
        7: # shield crystalline mantle
            var p:=PrismMesh.new();p.size=Vector3(.96,1.12,.22)
            put(n,p,steel,Vector3.ZERO,Vector3(0,0,PI))
            cube(n,Vector3(.60,.09,.09),neon,Vector3(0,.15,.15))
            sphere(n,.15,neon,Vector3(0,-.10,.20),Vector3(1,1,.45))
            for side in [-1,1]:
                cube(n,Vector3(.075,.83,.14),dark,Vector3(side*.30,.03,.07),Vector3(0,0,-side*.28))
                for j in range(3):sphere(n,.035,gold,Vector3(side*(.28-j*.04),.28-j*.22,.20))
            cube(n,Vector3(.26,.11,.21),dark,Vector3(0,.37,-.15))
        8: # armour plates
            for j in range(4):
                cube(n,Vector3(.79-j*.065,.15,.43),steel if j%2 else dark,Vector3(0,-.35+j*.23,0),Vector3(.20,0,0))
                cube(n,Vector3(.59-j*.05,.035,.025),neon,Vector3(0,-.35+j*.23,.23))
        9: # vitality canister
            tube(n,.27,.27,.92,dark,Vector3.ZERO)
            tube(n,.21,.21,.71,neon,Vector3(0,0,.075))
            for yy in [-.50,.50]:tube(n,.32,.32,.12,steel,Vector3(0,yy,0))
            for j in range(3):
                var a=j*TAU/3;cube(n,Vector3(.073,.91,.073),steel,Vector3(cos(a)*.28,0,sin(a)*.28))
            cube(n,Vector3(.36,.30,.11),dark,Vector3(0,.11,.29))
            for j in range(4):cube(n,Vector3(.055,.15,.025),neon,Vector3(-.12+j*.08,.11,.36))
        10: # telescopic optical scope
            tube(n,.26,.36,.81,dark,Vector3.ZERO,Vector3(PI*.5,0,0))
            tube(n,.32,.32,.07,neon,Vector3(0,0,.43),Vector3(PI*.5,0,0))
            torus(n,.40,.08,steel,Vector3(PI*.5,0,0),Vector3(0,0,.46))
            cube(n,Vector3(.19,.20,.28),dark,Vector3(0,-.34,0))
        11: # compass instrument
            tube(n,.53,.53,.17,steel,Vector3.ZERO,Vector3(PI*.5,0,0))
            torus(n,.50,.05,neon,Vector3(PI*.5,0,0),Vector3(0,0,.10))
            var needle:=PrismMesh.new();needle.size=Vector3(.19,.72,.12);put(n,needle,gold,Vector3(0,0,.15),Vector3(0,0,.48))
            sphere(n,.11,neon,Vector3(0,0,.17))
        12: # three-fingered articulated clamp
            tube(n,.25,.27,.40,dark,Vector3(0,-.35,0))
            for j in range(3):
                var a=j*TAU/3
                var p=Vector3(cos(a)*.33,0,sin(a)*.33)
                cube(n,Vector3(.13,.52,.15),steel,p,Vector3(0,-a,0))
                cube(n,Vector3(.13,.21,.29),neon,p+Vector3(0,.32,0),Vector3(.75,-a,0))
        13: # restorative medical vial
            tube(n,.24,.24,.65,neon,Vector3(0,-.04,0))
            for yy in [-.41,.40]:tube(n,.28,.28,.12,steel,Vector3(0,yy,0))
            for j in range(2):cube(n,Vector3(.08,.65,.07),dark,Vector3(-.22+j*.44,-.04,.12))
            sphere(n,.11,neon,Vector3(0,.48,0))
        14: # deployable beacon tower
            tube(n,.10,.32,.23,dark,Vector3(0,-.44,0))
            tube(n,.10,.10,.75,steel,Vector3(0,-.04,0))
            sphere(n,.23,neon,Vector3(0,.40,0))
            for j in range(3):torus(n,.36+j*.12,.025,neon,Vector3(.1+j*.12,0,j*.4),Vector3(0,.40,0))
        15: # four-rotor reclaim drone
            sphere(n,.26,dark,Vector3.ZERO,Vector3(1,.55,1))
            for j in range(4):
                var a=PI*.25+j*PI*.5;var p=Vector3(cos(a)*.44,0,sin(a)*.44)
                cube(n,Vector3(.12,.075,.45),steel,p*.58,Vector3(0,-a+PI*.5,0))
                torus(n,.21,.055,steel,Vector3.ZERO,p);cube(n,Vector3(.31,.025,.05),neon,p)
            sphere(n,.11,neon,Vector3(0,-.12,.27))
        16: # chronicle folio, two pages
            for side in [-1,1]:
                cube(n,Vector3(.45,.66,.10),dark,Vector3(side*.245,0,0),Vector3(0,side*.22,0))
                for j in range(4):cube(n,Vector3(.27,.021,.018),neon,Vector3(side*.22,.19-j*.13,.09+absf(side*.03)))
            torus(n,.60,.025,neon,Vector3(.7,.4,.8))
        17: # ember blade insert
            var p:=PrismMesh.new();p.size=Vector3(.31,.95,.27);put(n,p,neon,Vector3(0,.14,0))
            cube(n,Vector3(.17,.46,.18),steel,Vector3(0,-.40,0))
            cube(n,Vector3(.58,.09,.15),gold,Vector3(0,-.17,0))
            for side in [-1,1]:cube(n,Vector3(.07,.45,.12),dark,Vector3(side*.20,.12,0),Vector3(0,0,side*.20))

        18: # Survey sextant: angled frame, pivot and instrument lens
            torus(n,.52,.045,steel,Vector3(PI*.5,0,0),Vector3(0,0,-.06))
            cube(n,Vector3(.14,.86,.16),dark,Vector3(-.12,.02,0),Vector3(0,0,-.51))
            tube(n,.18,.18,.42,steel,Vector3(.25,.3,.04),Vector3(PI*.5,0,0))
            tube(n,.14,.14,.05,neon,Vector3(.25,.3,.27),Vector3(PI*.5,0,0))
            cube(n,Vector3(.48,.085,.14),gold,Vector3(.02,-.43,.13))
            for j in range(9):
                var a=j*PI/8
                cube(n,Vector3(.021,.065,.035),neon,Vector3(cos(a)*.48,sin(a)*.48,-.004),Vector3(0,0,a-PI*.5))
            sphere(n,.105,gold,Vector3(-.11,-.04,.16))
        19: # Folded storm ribbon mantle, overlapping scale mesh and buckles
            for j in range(6):
                var y=-.44+j*.165
                for k in range(5):
                    var x=(k-2)*.16;var z=.12-.24*absf(x)
                    cube(n,Vector3(.18,.20,.075),dark if (k+j)%3 else steel,Vector3(x,y,z),Vector3(.07*j,0,.09*x))
                    cube(n,Vector3(.12,.023,.018),neon,Vector3(x,y-.06,z+.044))
            for x in [-.38,.38]:
                cube(n,Vector3(.06,1.02,.13),gold,Vector3(x,0,.05))
                cube(n,Vector3(.12,.18,.17),steel,Vector3(x,.32,.13))
        20: # Folded swept twin sails: hinge and narrowing structural battens
            cube(n,Vector3(.25,.74,.34),dark,Vector3.ZERO)
            cube(n,Vector3(.18,.42,.12),steel,Vector3(0,.08,.21))
            for j in range(3):cube(n,Vector3(.12,.022,.045),neon,Vector3(0,.20-j*.12,.30))
            for side in [-1,1]:
                var pivot=Node3D.new();pivot.position=Vector3(side*.18,-.075,.04);pivot.rotation.y=side*.16; n.add_child(pivot)
                var points=PackedVector3Array([Vector3(0,-.44,0),Vector3(side*.12,.40,0),Vector3(side*.46,.16,-.05),Vector3(side*.55,-.34,-.05)])
                # Closed thin wing panels, visible structural ribs and attached hinge.
                var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
                for pt in points.duplicate():points.append(pt+Vector3(0,0,-.035))
                for ix in [0,1,2,0,2,3,6,5,4,7,6,4,0,4,5,0,5,1,1,5,6,1,6,2,2,6,7,2,7,3,3,7,4,3,4,0]:st.add_vertex(points[ix])
                st.generate_normals();put(pivot,st.commit(),gold,Vector3.ZERO)
                for j in range(4):
                    var y=-.33+j*.17;var span=.43-j*.058
                    cube(pivot,Vector3(span,.035,.065),steel,Vector3(side*span*.5,y,.032),Vector3(0,0,side*.12))
                tube(pivot,.072,.072,.70,steel,Vector3(0,0,.045))
                for j in range(2):torus(pivot,.093,.023,neon,Vector3.ZERO,Vector3(0,-.26+j*.54,.045))
            for side in [-1,1]:
                tube(n,.10,.13,.14,gold,Vector3(side*.105,-.44,0))
                tube(n,.063,.063,.07,neon,Vector3(side*.105,-.53,0))
        21: # Asymmetric clockwork battery: off-axis gauges, insulated bus links
            cube(n,Vector3(.69,.95,.39),dark,Vector3.ZERO,Vector3(0,0,.05))
            for side in [-1,1]:
                cube(n,Vector3(.085,.88,.13),steel,Vector3(side*.33,0,.12))
            tube(n,.28,.28,.17,steel,Vector3(-.10,.20,.22),Vector3(PI*.5,0,0))
            torus(n,.269,.034,neon,Vector3(PI*.5,0,0),Vector3(-.10,.20,.32))
            cube(n,Vector3(.034,.38,.04),gold,Vector3(-.10,.20,.34),Vector3(0,0,-.62))
            sphere(n,.064,steel,Vector3(-.10,.20,.37))
            tube(n,.145,.145,.13,steel,Vector3(.20,-.20,.23),Vector3(PI*.5,0,0))
            torus(n,.138,.020,neon,Vector3(PI*.5,0,0),Vector3(.20,-.20,.31))
            cube(n,Vector3(.028,.19,.035),gold,Vector3(.20,-.20,.33),Vector3(0,0,.8))
            for j in range(4):cube(n,Vector3(.057,.025,.040),neon,Vector3(-.24+j*.085,-.33,.25))
            for side in [-1,1]:
                tube(n,.095,.095,.12,gold,Vector3(side*.21,-.53,0))
                cube(n,Vector3(.17,.08,.18),steel,Vector3(side*.21,.47,0))
        22: # Radiator with twelve actual vanes and transparent-looking blue bars
            cube(n,Vector3(.69,.20,.50),steel,Vector3(0,-.43,0))
            cube(n,Vector3(.66,.15,.50),steel,Vector3(0,.43,0))
            for j in range(9):
                cube(n,Vector3(.045,.80,.44),dark if j%2 else steel,Vector3(-.30+j*.075,0,0))
                cube(n,Vector3(.025,.71,.045),neon,Vector3(-.30+j*.075,0,.23))
            for side in [-1,1]:
                tube(n,.08,.08,.87,gold,Vector3(side*.40,0,.02))
                torus(n,.14,.025,neon,Vector3.ZERO,Vector3(side*.40,.34,.02))
        23: # Weighted cargo shock mount, squared yoke and nested suspension
            for side in [-1,1]:
                cube(n,Vector3(.11,.95,.30),steel,Vector3(side*.39,0,0))
                cube(n,Vector3(.20,.12,.36),gold,Vector3(side*.39,-.50,0))
            cube(n,Vector3(.87,.15,.37),dark,Vector3(0,.49,0))
            tube(n,.18,.18,.80,dark,Vector3.ZERO)
            for j in range(6):torus(n,.30,.047,steel if j%2 else neon,Vector3.ZERO,Vector3(0,-.38+j*.15,0))
            sphere(n,.19,neon,Vector3(0,-.46,0),Vector3(1,.50,1))
            cube(n,Vector3(.84,.10,.30),gold,Vector3(0,-.58,0))
        24: # lifeline reel; twin flanges and visibly coiled rope
            tube(n,.19,.19,.78,dark,Vector3.ZERO,Vector3(0,0,PI*.5))
            for side in [-1,1]:
                tube(n,.46,.46,.10,steel,Vector3(side*.39,0,0),Vector3(0,0,PI*.5))
                torus(n,.40,.045,neon,Vector3(0,0,PI*.5),Vector3(side*.45,0,0))
            for j in range(8):torus(n,.31,.043,gold,Vector3(0,0,PI*.5),Vector3(-.29+j*.081,0,0))
            cube(n,Vector3(.65,.12,.12),dark,Vector3(0,-.47,0))
        25: # paired storm tread boots with wide weighted soles and fin geometry
            for side in [-1,1]:
                cube(n,Vector3(.36,.16,.65),dark,Vector3(side*.28,-.35,.08))
                cube(n,Vector3(.31,.62,.26),steel,Vector3(side*.28,.02,-.09),Vector3(.10,0,side*.06))
                for j in range(4):cube(n,Vector3(.31,.045,.075),neon,Vector3(side*.28,-.23,-.15+j*.15))
                tube(n,.11,.16,.34,gold,Vector3(side*.28,.35,-.11))
        26: # organic balm capsule with branching leaves in the glass chamber
            tube(n,.32,.32,.90,dark,Vector3.ZERO)
            tube(n,.23,.23,.67,neon,Vector3(0,0,.10))
            for y in [-.45,.45]:tube(n,.35,.35,.12,steel,Vector3(0,y,0))
            for j in range(4):
                var leaf=PrismMesh.new();leaf.size=Vector3(.22,.32,.08)
                put(n,leaf,gold,Vector3((-.15 if j%2==0 else .15),-.24+j*.16,.27),Vector3(0,0,.5 if j%2==0 else -.5))
        27: # long rectangular high-voltage carrier; distinct double coil cage
            for side in [-1,1]:
                tube(n,.17,.17,.83,neon,Vector3(side*.22,0,0))
                for j in range(4):torus(n,.20,.032,steel,Vector3.ZERO,Vector3(side*.22,-.3+j*.20,0))
            cube(n,Vector3(.77,.12,.43),dark,Vector3(0,.48,0))
            cube(n,Vector3(.77,.12,.43),dark,Vector3(0,-.48,0))
            cube(n,Vector3(.77,.12,.12),gold,Vector3(0,.59,0))
        28: # six-sided old-world lantern with carved crown
            tube(n,.34,.47,.17,gold,Vector3(0,-.40,0))
            tube(n,.30,.39,.58,neon,Vector3(0,0,0))
            for j in range(6):
                var a=j*TAU/6
                cube(n,Vector3(.069,.63,.069),dark,Vector3(cos(a)*.35,0,sin(a)*.35))
            tube(n,.12,.43,.21,gold,Vector3(0,.40,0))
            torus(n,.21,.035,steel,Vector3(PI*.5,0,0),Vector3(0,.64,0))
        29: # flared acoustic horn on a curved pedestal
            tube(n,.12,.21,.54,steel,Vector3(0,-.25,0),Vector3(0,0,.4))
            torus(n,.49,.06,neon,Vector3(PI*.5,0,0),Vector3(0,.24,.44))
            cube(n,Vector3(.64,.12,.35),dark,Vector3(0,-.51,0))
        30: # governor gear with radial teeth and offset crank
            tube(n,.49,.49,.20,steel,Vector3.ZERO,Vector3(PI*.5,0,0))
            for j in range(12):
                var a=j*TAU/12
                cube(n,Vector3(.12,.15,.24),gold,Vector3(cos(a)*.5,sin(a)*.5,0),Vector3(0,0,a))
            torus(n,.32,.06,neon,Vector3(PI*.5,0,0),Vector3(0,0,.15))
            cube(n,Vector3(.55,.11,.10),dark,Vector3(.20,.20,.25),Vector3(0,0,.43))
        31: # articulated cargo frame with six jaw ends
            cube(n,Vector3(.42,.12,.38),steel,Vector3(0,.45,0))
            for side in [-1,1]:
                cube(n,Vector3(.18,.73,.18),gold,Vector3(side*.50,0,0),Vector3(0,0,side*.32))
                cube(n,Vector3(.32,.13,.25),dark,Vector3(side*.36,-.39,0),Vector3(0,0,-side*.33))
                for j in range(3):cube(n,Vector3(.16,.055,.08),neon,Vector3(side*.38,-.33,-.10+j*.10))
            torus(n,.24,.055,neon,Vector3(PI*.5,0,0),Vector3(0,.39,.11))
        32: # compact elastic sole pads with mineral studs (not boot silhouettes)
            for side in [-1,1]:
                cube(n,Vector3(.39,.22,.77),dark,Vector3(side*.26,0,0),Vector3(0,side*.12,0))
                for j in range(5):
                    sphere(n,.085,neon,Vector3(side*.26,.15,-.31+j*.15),Vector3(1,.52,1))
                    cube(n,Vector3(.31,.06,.08),steel,Vector3(side*.26,-.14,-.29+j*.15))
        33: # double-needle seam compass with asymmetric triangular housing
            var shell=PrismMesh.new();shell.size=Vector3(1.0,.91,.23);put(n,shell,dark,Vector3.ZERO)
            torus(n,.43,.06,gold,Vector3(PI*.5,0,0),Vector3(0,-.03,.18))
            for side in [-1,1]:
                var needle=PrismMesh.new();needle.size=Vector3(.12,.58,.065)
                put(n,needle,neon if side==1 else steel,Vector3(0,0,.23),Vector3(0,0,side*.63))
        34: # shield-shaped companion crest with paired alliance insignia
            var shield=PrismMesh.new();shield.size=Vector3(.94,1.02,.24)
            put(n,shield,steel,Vector3.ZERO,Vector3(0,0,PI))
            for side in [-1,1]:
                torus(n,.24,.047,neon,Vector3(PI*.5,0,0),Vector3(side*.20,.01,.20))
                cube(n,Vector3(.12,.45,.09),gold,Vector3(side*.24,.12,.13),Vector3(0,0,side*.48))
            sphere(n,.10,gold,Vector3(0,-.24,.23))
        35: # nine-segment bronze accord, a crown around a luminous world
            sphere(n,.25,neon,Vector3.ZERO,Vector3(1,.84,1))
            torus(n,.50,.06,gold,Vector3(PI*.5,0,0))
            for j in range(9):
                var a=j*TAU/9
                var rune=PrismMesh.new();rune.size=Vector3(.15,.29,.16)
                put(n,rune,dark if j%2==0 else steel,Vector3(cos(a)*.55,sin(a)*.55,.02),Vector3(0,0,a-PI*.5))
                sphere(n,.051,neon,Vector3(cos(a)*.49,sin(a)*.49,.17))
    if i>=24:authored_details(n,i,dark,steel,gold,neon)
static func detail_line(n:Node3D,a:Vector3,b:Vector3,r:float,m:Material)->void:
    var v=b-a
    if v.length()<.001:return
    var pipe=CylinderMesh.new();pipe.top_radius=r;pipe.bottom_radius=r;pipe.height=v.length();pipe.radial_segments=8
    var part=put(n,pipe,m,(a+b)*.5)
    part.basis=Basis(Quaternion(Vector3.UP,v.normalized()))
static func fastener(n:Node3D,pos:Vector3,r:float,m:Material,slot:Material)->void:
    var hex=CylinderMesh.new();hex.top_radius=r;hex.bottom_radius=r;hex.height=r*.52;hex.radial_segments=6
    put(n,hex,m,pos,Vector3(PI*.5,0,0))
    cube(n,Vector3(r*1.35,r*.18,r*.12),slot,pos+Vector3(0,0,r*.30))
static func collar(n:Node3D,pos:Vector3,r:float,metal:Material,accent:Material)->void:
    torus(n,r,.031,metal,Vector3(PI*.5,0,0),pos)
    for k in range(8):
        var a=k*TAU/8.
        fastener(n,pos+Vector3(cos(a)*r*.96,sin(a)*r*.96,.028),.027,accent,metal)
static func engraving(n:Node3D,center:Vector3,scale0:float,ink:Material,pattern:int)->void:
    # Individually authored geometric runes, incised appearance; no texture labels.
    var paths=[PackedVector2Array([Vector2(-1,-1),Vector2(-1,1),Vector2(1,-1),Vector2(1,1)]),PackedVector2Array([Vector2(-1,1),Vector2(0,-1),Vector2(1,1),Vector2(-1,1)]),PackedVector2Array([Vector2(-1,-1),Vector2(1,-1),Vector2(0,0),Vector2(1,1),Vector2(-1,1)]),PackedVector2Array([Vector2(0,-1),Vector2(-1,0),Vector2(0,1),Vector2(1,0),Vector2(0,-1)])]
    var path=paths[posmod(pattern,paths.size())]
    for j in range(path.size()-1):detail_line(n,center+Vector3(path[j].x,path[j].y,0)*scale0,center+Vector3(path[j+1].x,path[j+1].y,0)*scale0,.008,ink)
static func authored_details(n:Node3D,i:int,dark:Material,steel:Material,gold:Material,neon:Material)->void:
    match i:
        24: # Emergency reel: end-plate apertures, load-bearing yoke, ratchet and cable terminal.
            for side in [-1,1]:
                tube(n,.25,.25,.065,gold,Vector3(side*.46,0,0),Vector3(0,0,PI*.5))
                tube(n,.112,.112,.11,dark,Vector3(side*.51,0,0),Vector3(0,0,PI*.5))
                for j in range(10):
                    var a=j*TAU/10
                    cube(n,Vector3(.05,.095,.084),gold,Vector3(side*.47,cos(a)*.34,sin(a)*.34),Vector3(a,0,0))
                detail_line(n,Vector3(side*.47,-.42,0),Vector3(side*.47,-.12,.36),.055,steel)
            detail_line(n,Vector3(-.34,-.48,.09),Vector3(.34,-.48,.09),.062,gold)
            detail_line(n,Vector3(.21,.16,.30),Vector3(.27,.52,.44),.035,neon)
            torus(n,.115,.033,steel,Vector3(PI*.5,0,.3),Vector3(.27,.54,.45))
        25: # Tread boots: articulated ankle, stacked toe plates, lateral hinges, traction studs.
            for side in [-1,1]:
                var x=side*.28
                sphere(n,.18,dark,Vector3(x,-.17,.16),Vector3(.92,.85,1.58))
                for k in range(3):
                    cube(n,Vector3(.29,.074,.16),steel,Vector3(x,-.19,.13+k*.12),Vector3(-.12*k,0,0))
                for k in range(5):
                    cube(n,Vector3(.36,.071,.085),gold if k%2==0 else dark,Vector3(x,-.44,-.20+k*.13))
                for edge in [-1,1]:
                    tube(n,.108,.108,.055,gold,Vector3(x+edge*.17,-.14,-.04),Vector3(0,0,PI*.5))
                    detail_line(n,Vector3(x+edge*.17,-.22,-.05),Vector3(x+edge*.15,.28,-.13),.034,dark)
                for k in range(3):fastener(n,Vector3(x,.03+k*.13,.067),.035,gold,dark)
        26: # Apothecary vial: visible suspended inner capsule, helical botanical cage, tap.
            var crystal=material(Color(.19,.67,.38),.4)
            sphere(n,.23,crystal,Vector3(0,0,.34),Vector3(.73,1.65,.34))
            for side in [-1,1]:
                for j in range(5):
                    var y=-.32+j*.15
                    var a=Vector3(side*.18,y,.36);var b=Vector3(side*.29,y+.085,.28)
                    detail_line(n,a,b,.023,gold)
                    sphere(n,.045,neon,b,Vector3(1.2,.6,.82))
                detail_line(n,Vector3(side*.25,-.35,.23),Vector3(side*.25,.34,.23),.022,steel)
            tube(n,.14,.17,.14,gold,Vector3(0,.57,0))
            torus(n,.19,.035,neon,Vector3.ZERO,Vector3(0,.54,0))
            tube(n,.085,.11,.095,steel,Vector3(0,.69,0))
            engraving(n,Vector3(0,-.44,.34),.052,dark,1)
        27: # Carrier: conductor bus, ceramic insulator rings, ceramic ribbing, toggle panel.
            for side in [-1,1]:
                var x=side*.22
                for k in range(6):
                    torus(n,.222,.018,gold,Vector3.ZERO,Vector3(x,-.37+k*.145,0))
                detail_line(n,Vector3(x,-.45,.16),Vector3(x,.45,.16),.029,dark)
                for y in [-.48,.48]:
                    fastener(n,Vector3(x,y,.245),.045,gold,dark)
                detail_line(n,Vector3(x,.55,.15),Vector3(side*.40,.57,.26),.035,gold)
            cube(n,Vector3(.59,.24,.073),steel,Vector3(0,0,.23))
            for k in range(5):cube(n,Vector3(.056,.052,.026),neon if k<4 else dark,Vector3(-.18+k*.09,0,.28))
            fastener(n,Vector3(0,.14,.29),.039,gold,dark)
        28: # Lantern: layered crown filigree, glass supports, handle and etched trim.
            for j in range(6):
                var a=j*TAU/6.;var b=a+TAU/6
                var p=Vector3(cos(a)*.37,-.29,sin(a)*.37)
                var q=Vector3(cos(a)*.29,.31,sin(a)*.29)
                detail_line(n,p,q,.025,gold)
                detail_line(n,Vector3(cos(a)*.35,-.23,sin(a)*.35),Vector3(cos(b)*.31,.23,sin(b)*.31),.018,steel)
                sphere(n,.047,steel,Vector3(cos(a)*.38,-.41,sin(a)*.38))
                cube(n,Vector3(.07,.13,.07),dark,Vector3(cos(a)*.31,.47,sin(a)*.31),Vector3(0,-a,0))
            tube(n,.09,.14,.13,dark,Vector3(0,.53,0))
            torus(n,.23,.033,gold,Vector3(PI*.5,0,.2),Vector3(0,.71,0))
            engraving(n,Vector3(0,-.42,.45),.045,dark,3)
        29: # Horn: a genuinely open multi-walled flare and weighted instrument base.
            # Replace the sealed cone with an annular profile, interior scroll and resonator.
            var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
            for k in range(32):
                var a=k*TAU/32;var b=(k+1)*TAU/32
                for j in range(7):
                    var t=float(j)/7.;var u=float(j+1)/7.
                    var r0=.115+.35*t*t;var r1=.115+.35*u*u
                    for wall in [0.,-.037]:
                        var v0=Vector3(cos(a)*(r0+wall),.24+sin(a)*(r0+wall),-.25+t*.72)
                        var v1=Vector3(cos(b)*(r0+wall),.24+sin(b)*(r0+wall),-.25+t*.72)
                        var v2=Vector3(cos(b)*(r1+wall),.24+sin(b)*(r1+wall),-.25+u*.72)
                        var v3=Vector3(cos(a)*(r1+wall),.24+sin(a)*(r1+wall),-.25+u*.72)
                        for v in ([v0,v1,v2,v0,v2,v3] if wall==0. else [v0,v2,v1,v0,v3,v2]):st.add_vertex(v)
            st.generate_normals();put(n,st.commit(),gold,Vector3.ZERO)
            for z in [.11,.29,.42]:
                var radius=.115+.35*pow((z+.25)/.72,2)
                torus(n,radius+.035,.028,dark,Vector3(PI*.5,0,0),Vector3(0,.24,z))
            for side in [-1,1]:fastener(n,Vector3(side*.23,-.49,.19),.040,gold,dark)
        30: # Escapement: keyed hub, pinion, spring bridge and numerical dial marks.
            collar(n,Vector3(0,0,.16),.36,gold,dark)
            tube(n,.13,.13,.15,steel,Vector3(0,0,.22),Vector3(PI*.5,0,0))
            cube(n,Vector3(.13,.075,.05),dark,Vector3(0,0,.31))
            for j in range(12):
                var a=j*TAU/12.
                cube(n,Vector3(.046,.080,.035),dark,Vector3(cos(a)*.43,sin(a)*.43,.135),Vector3(0,0,a-PI*.5))
            detail_line(n,Vector3(0,0,.32),Vector3(.43,.22,.32),.037,gold)
            sphere(n,.075,neon,Vector3(.43,.22,.32),Vector3(1,1,.65))
        31: # Cargo harness: pivot axles, piston shafts, and replaceable rubber jaws.
            for side in [-1,1]:
                var x=side*.50
                tube(n,.12,.12,.13,steel,Vector3(x,.28,.02),Vector3(PI*.5,0,0))
                fastener(n,Vector3(x,.28,.11),.079,gold,dark)
                tube(n,.085,.085,.44,dark,Vector3(x,.02,.16),Vector3(0,0,side*.32))
                detail_line(n,Vector3(x+side*.05,.16,.17),Vector3(x-side*.10,-.31,.17),.039,steel)
                for j in range(4):
                    cube(n,Vector3(.055,.126,.074),dark,Vector3(side*(.22+j*.073),-.45,.13),Vector3(0,0,side*.22))
                fastener(n,Vector3(side*.35,-.32,.19),.055,steel,dark)
            collar(n,Vector3(0,.39,.22),.21,steel,gold)
        32: # Anchor soles: interleaved traction tread, resilient ribs, adjustable plates.
            for side in [-1,1]:
                var x=side*.26
                for y in [-.112,.11]:
                    for j in range(6):
                        cube(n,Vector3(.29,.049,.058),steel,Vector3(x,y,-.31+j*.12))
                for edge in [-1,1]:
                    detail_line(n,Vector3(x+edge*.18,-.08,-.35),Vector3(x+edge*.18,-.08,.35),.028,gold)
                    for j in range(3):sphere(n,.043,dark,Vector3(x+edge*.16,.12,-.26+j*.26))
                cube(n,Vector3(.20,.073,.18),gold,Vector3(x,.13,.40))
        33: # Compass: concentric numbered scale, raised bezel, independent forked needles.
            collar(n,Vector3(0,-.03,.22),.43,steel,gold)
            for j in range(24):
                var a=j*TAU/24.
                cube(n,Vector3(.018,.055 if j%3==0 else .030,.028),neon if j%3==0 else gold,Vector3(cos(a)*.37,-.03+sin(a)*.37,.247),Vector3(0,0,a-PI*.5))
            sphere(n,.07,steel,Vector3(0,-.03,.36),Vector3(1,1,.50))
            for j in range(3):engraving(n,Vector3(-.28+j*.28,-.37,.15),.036,neon,j)
        34: # Warden insignia: heraldic riveted rim and nested insignia with ceremony marks.
            var pts=[Vector3(-.43,.32,.14),Vector3(0,.48,.14),Vector3(.43,.32,.14),Vector3(.32,-.19,.14),Vector3(0,-.49,.14),Vector3(-.32,-.19,.14),Vector3(-.43,.32,.14)]
            for j in range(pts.size()-1):
                detail_line(n,pts[j],pts[j+1],.027,gold);fastener(n,pts[j]+Vector3(0,0,.028),.036,steel,dark)
            for side in [-1,1]:
                engraving(n,Vector3(side*.22,.01,.29),.085,neon,side+1)
                for j in range(3):detail_line(n,Vector3(side*.12,-.21+j*.14,.19),Vector3(side*.39,-.12+j*.14,.19),.016,gold)
        35: # Accord dial: nine inset runes on individual bronze wedges, orbit cage.
            torus(n,.30,.027,steel,Vector3(.6,.4,0))
            torus(n,.66,.025,dark,Vector3(PI*.5,0,0))
            for j in range(9):
                var a=j*TAU/9.
                var p=Vector3(cos(a)*.55,sin(a)*.55,.13)
                cube(n,Vector3(.117,.19,.040),gold,p,Vector3(0,0,a-PI*.5))
                engraving(n,p+Vector3(0,0,.027),.039,dark,j)
                sphere(n,.031,neon,Vector3(cos(a)*.65,sin(a)*.65,.03))
static func create(parent:Node,i:int)->Dictionary:
    var vp:=SubViewport.new();vp.size=Vector2i(320,260);vp.own_world_3d=true;vp.transparent_bg=true;vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
    parent.add_child(vp)
    var scene:=Node3D.new();vp.add_child(scene)
    var artifact:=Node3D.new();scene.add_child(artifact);design(artifact,i)
    var camera:=Camera3D.new();scene.add_child(camera);camera.position=Vector3(1.35,.85,2.75);camera.look_at(Vector3(0,.025,0));camera.fov=30;camera.current=true
    var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-33,-35,0);sun.light_energy=1.9;sun.light_color=Color(.80,.87,1);scene.add_child(sun)
    var fill:=OmniLight3D.new();fill.position=Vector3(-1,1,1);fill.light_color=palette(i);fill.light_energy=1.45;fill.omni_range=4;scene.add_child(fill)
    var rear:=DirectionalLight3D.new();rear.rotation_degrees=Vector3(-15,144,0);rear.light_color=Color(.73,.80,1);rear.light_energy=1.15;scene.add_child(rear)
    return {"viewport":vp,"artifact":artifact,"texture":vp.get_texture(),"light":fill,"design":i}

static func change(preview:Dictionary,i:int)->void:
    if preview.design==i:return
    for c in preview.artifact.get_children():c.free()
    design(preview.artifact,i)
    preview.light.light_color=palette(i)
    preview.design=i
