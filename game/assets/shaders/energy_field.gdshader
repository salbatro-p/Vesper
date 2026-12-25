shader_type spatial;
render_mode blend_add,unshaded,cull_disabled,depth_draw_never;
uniform vec4 tint:source_color=vec4(.08,.85,.74,.6);
uniform float intensity=1.0;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
    float fres=pow(1.0-abs(dot(normalize(NORMAL),normalize(VIEW))),2.6);
    float arc=pow(.5+.5*sin(p.y*19.+sin(p.x*12.+TIME*3.)*3.+TIME*6.),11.);
    float ripple=pow(.5+.5*sin(p.z*16.-TIME*4.+sin(p.y*6.)*5.),16.);
    ALBEDO=tint.rgb*(.65+arc*1.8+ripple*.85)*intensity;
    ALPHA=clamp((.055+fres*.55+arc*.28+ripple*.13)*tint.a,0.,.85);
}
