shader_type spatial;
render_mode unshaded,cull_disabled;
uniform vec4 tone:source_color=vec4(.25,.75,1.,1.);
uniform float arming:hint_range(0.,1.)=0.0;
uniform float live:hint_range(0.,1.)=0.0;
uniform float kind=0.0;
varying vec3 world_p;
void vertex(){world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 p=world_p.xz;
 float lanes=pow(max(0.,sin(p.x*15.+p.y*2.+TIME*4.)),4.);
 float fractured=pow(1.-abs(sin(p.x*8.+sin(p.y*2.3)*2.7+TIME*.8)),7.);
 float pattern=mix(lanes,fractured,step(.5,kind));
 float spine=1.-smoothstep(.06,.26,abs(UV.y-.5));
 vec3 base=tone.rgb*.13;
 vec3 energy=tone.rgb*(.24+.54*live+.18*arming);
 ALBEDO=mix(base,energy,pattern*.75+spine*.25);
 EMISSION=ALBEDO*(.12+live*.48);
}
