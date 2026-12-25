shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform float opacity=.73;
void fragment(){
 vec2 q=(UV-.5)*2.;float r=length(q);float a=atan(q.y,q.x);float t=TIME*.80;
 float bands=pow(.5+.5*sin(5.*a-14.*r-t*3.2+sin(a*4.+t)*.55),17.);
 float filaments=pow(.5+.5*sin(3.*a+23.*r+t*2.1+sin(8.*r)),22.);
 float rim=exp(-pow((r-.29)*13.,2.));float edge=smoothstep(.17,.33,r)*(1.-smoothstep(.68,1.,r));
 ALBEDO=mix(vec3(.25,.03,.82),vec3(.91,.36,1.),clamp(rim+bands*.68,0.,1.));
 ALPHA=(bands*.54+filaments*.36+rim*.47)*edge*opacity;
}
