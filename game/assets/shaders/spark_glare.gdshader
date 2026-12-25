shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color=vec4(1.,.39,.075,1.);
uniform float strength=.65;
void fragment(){
 vec2 q=(UV-.5)*2.;float r=length(q);
 float center=exp(-r*r*22.);
 float halo=exp(-r*r*5.);
 float cross=(exp(-abs(q.x)*23.)+exp(-abs(q.y)*26.))*exp(-r*3.6)*.26;
 ALBEDO=mix(tint.rgb,vec3(1.,.96,.80),center);
 ALPHA=clamp((center*.9+halo*.28+cross)*strength,0.,.88)*(1.-smoothstep(.7,1.,r));
}
