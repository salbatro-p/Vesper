shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
varying vec3 orb_local;
void vertex(){orb_local=VERTEX;}
float hash(vec3 p){return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453);}
float noise3(vec3 p){vec3 f=fract(p),i=floor(p);f=f*f*(3.-2.*f);return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z);}
void fragment(){
 vec3 q=normalize(orb_local);float t=TIME*1.65;float n=noise3(q*4.+vec3(t*.45,t*.18,-t*.3));
 float veins=pow(.5+.5*sin(15.*q.y+q.x*8.+n*9.+t),13.);
 float curl=pow(.5+.5*sin(12.*q.z-7.*q.x+n*7.-t*1.3),11.);
 float rim=pow(1.-abs(dot(normalize(NORMAL),normalize(VIEW))),2.);
 vec3 col=mix(vec3(.78,.16,.015),vec3(1.,.66,.055),smoothstep(.24,.76,n));
 col=mix(col,vec3(1.,.97,.65),clamp(veins*.92+curl*.56+rim*.52,0.,1.));
 ALBEDO=col;
 EMISSION=col*.42;
}
