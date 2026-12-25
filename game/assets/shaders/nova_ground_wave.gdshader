shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,shadows_disabled;
uniform float progress : hint_range(0.,1.)=0.;
uniform float power : hint_range(0.,1.)=.7;
uniform float reduced=0.;
void fragment(){
 vec2 q=(UV-.5)*2.;
 float r=length(q);
 float theta=atan(q.y,q.x);
 float front=progress*.93;
 float width=.021+.012*power;
 float stripe=exp(-pow((r-front)/width,2.));
 float outer=exp(-pow((r-front-.038)/(.045+power*.018),2.));
 float inner=exp(-pow((r-front+.080)/.034,2.));
 float radial=pow(max(0.,sin(theta*23.+r*22.)),9.);
 float sparks=radial*exp(-pow((r-front+.035)/.065,2.));
 ALBEDO=mix(vec3(1.,.29,.024),vec3(1.,.93,.54),stripe);
 ALPHA=(stripe*.73+outer*.18+inner*.23+sparks*.17)*(1.-smoothstep(.72,1.,progress))*(1.-reduced*.65)*(1.-smoothstep(.97,1.,r));
}
