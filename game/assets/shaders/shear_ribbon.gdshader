shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform float heat : hint_range(0.0,1.0)=0.0;
uniform float reduced : hint_range(0.0,1.0)=0.0;
uniform float length_m=5.0;
void fragment(){
 float cross=abs(UV.x*2.-1.);
 float along=UV.y;
 float flow=along*max(length_m,1.)*.75-TIME*6.;
 float wave=.5+.5*sin(flow*6.283);
 float feather=pow(max(0.,1.-cross),3.);
 float plasma=exp(-pow(cross*5.,2.));
 float filaments=pow(.5+.5*sin(flow*12.0+cross*23.),5.)*feather;
 float endfade=smoothstep(0.,.035,along)*(1.-smoothstep(.97,1.,along));
 vec3 edge=mix(vec3(1.,.13,.018),vec3(1.,.38,.045),heat);
 vec3 hot=vec3(1.,.90,.56);
 ALBEDO=mix(edge,hot,clamp(plasma*.65+filaments*.23,0.,1.));
 ALPHA=endfade*(feather*.32+plasma*.42+filaments*.24)*(0.80+wave*.14)*mix(.75,1.,heat)*(1.-reduced*.75);
}
