shader_type spatial;
render_mode unshaded,cull_disabled;
uniform vec4 tint : source_color = vec4(.25,.8,1.,1.);
uniform float opening : hint_range(0.,1.) = 0.;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
void fragment(){
 vec2 p=UV-.5;
 float edge=abs(p.x)+abs(p.y)*.22+0.025*sin(p.y*45.+TIME*.6); if(edge>.49) discard; float taper=1.-smoothstep(.16,.5,edge);
 float wave=sin(38.*p.x+17.*p.y+TIME*2.2+sin(p.y*14.-TIME*1.7)*2.9);
 float lattice=pow(abs(wave),12.);
 float cut=sin(p.y*24.+TIME*.7+p.x*7.);
 float shard=step(.4,hash(floor(vec2(p.x*18.+cut,p.y*25.))));
 float seam=pow(max(0.,1.-abs(p.x+sin(p.y*15.+TIME)*.035)*9.),4.);
 vec3 abyss=vec3(.008,.013,.028);
 vec3 col=mix(abyss,tint.rgb*.34,taper*opening);
 col+=tint.rgb*(lattice*.14+shard*.08+seam*.68)*opening;
 col+=vec3(.85,.95,1.)*seam*seam*.24;
 ALBEDO=col;EMISSION=col*.6;
}
