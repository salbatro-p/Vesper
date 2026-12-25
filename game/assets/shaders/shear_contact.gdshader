shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform float contact_power=0.25;
uniform float reduced=0.0;
void fragment(){
 vec2 q=(UV-.5)*2.;
 float r=length(q);
 float a=atan(q.y,q.x);
 float hot=exp(-r*r*16.);
 float k=sin(a*7.+r*11.)*.07;
 float edge=exp(-pow((r-.36-k)*13.,2.));
 float stress=pow(max(0.,cos(a*9.+sin(a*4.))),12.)*exp(-r*3.2)*smoothstep(.11,.28,r);
 ALBEDO=mix(vec3(1.,.17,.025),vec3(1.,.96,.77),hot);
 ALPHA=(hot*.56+edge*.28+stress*.42)*contact_power*(1.-smoothstep(.75,1.,r))*(1.-reduced*.70);
}
