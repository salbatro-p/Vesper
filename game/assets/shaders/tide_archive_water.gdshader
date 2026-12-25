shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec2 realm_origin=vec2(2000.,0.);
uniform vec4 deep_color : source_color=vec4(.023,.14,.17,1.);
uniform vec4 shallows_color : source_color=vec4(.09,.37,.37,1.);
uniform vec4 foam_color : source_color=vec4(.65,.87,.83,1.);
varying vec3 world_p;
void vertex(){world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 q=world_p.xz-realm_origin;
 float t=TIME;
 float a=dot(q,vec2(.66,.31))+t*.8;
 float b=dot(q,vec2(-.26,1.15))-t*1.07;
 float c=dot(q,vec2(2.6,1.2))+t*1.67;
 float sw=.54*sin(a)+.30*sin(b)+.16*sin(c);
 vec2 grad=.54*cos(a)*vec2(.66,.31)+.30*cos(b)*vec2(-.26,1.15)+.16*cos(c)*vec2(2.6,1.2);
 float crest=smoothstep(.77,.96,sw)*.56;
 float bank=1.-smoothstep(.1,1.3,min(abs(abs(q.x)-40.),min(abs(abs(q.y-31.)-6.),abs(abs(q.y-60.)-6.))));
 float lace=bank*smoothstep(.15,.72,sw)*.55;
 float foam=max(crest,lace);
 ALBEDO=mix(mix(deep_color.rgb,shallows_color.rgb,.5+.5*sw),foam_color.rgb,foam);
 NORMAL_MAP=vec3(.5-grad.x*.16,.5-grad.y*.16,1.);
 NORMAL_MAP_DEPTH=.85;
 ROUGHNESS=mix(.17,.53,foam);METALLIC=.04;
 SPECULAR=.64;
}
