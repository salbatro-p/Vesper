shader_type sky;
uniform vec3 zenith : source_color=vec3(.045,.10,.18);
uniform vec3 horizon : source_color=vec3(.36,.47,.48);
uniform vec3 sun_color : source_color=vec3(1.,.74,.50);
uniform vec3 sun_dir=vec3(-.48,.35,.55);
float hash(vec2 p){return fract(sin(dot(p,vec2(123.3,321.6)))*43758.5453);}
float noise2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){float a=.55;float v=0.;for(int i=0;i<4;i++){v+=a*noise2(p);p=mat2(vec2(.8,.6),vec2(-.6,.8))*p*2.05;a*=.5;}return v;}
void sky(){
 vec3 d=normalize(EYEDIR);
 float h=max(d.y,0.0);
 vec3 base=mix(horizon,zenith,pow(h,.56));
 vec2 uv=d.xz/(h+.20);
 float layers=fbm(uv*1.3);
 float cloud=smoothstep(.43,.77,layers)*smoothstep(.02,.25,h);
 float light=pow(max(dot(d,normalize(sun_dir)),0.),20.);
 base=mix(base,base*.65+sun_color*.30,cloud*.7);
 base+=sun_color*light*.38;
 COLOR=mix(horizon*.35,base,smoothstep(-.05,.04,d.y));
}
