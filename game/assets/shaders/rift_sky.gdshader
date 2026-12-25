shader_type sky;
float h2(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){float a=.5,s=0.;for(int i=0;i<5;i++){s+=a*n2(p);p=mat2(vec2(.8,.6),vec2(-.6,.8))*p*2.03;a*=.5;}return s;}
void sky(){
 vec3 d=normalize(EYEDIR);float h=max(d.y,0.);
 vec2 u=d.xz/(h+.17);float field=fbm(u*1.3);
 vec3 base=mix(vec3(.21,.10,.20),vec3(.020,.035,.095),pow(h,.65));
 float corona=pow(max(dot(d,normalize(vec3(-.22,.23,.95))),0.),14.);
 base+=vec3(.47,.12,.31)*corona;
 float arc=pow(max(0.,sin(u.x*1.8+field*7.6+u.y*.6)),9.)*smoothstep(.08,.32,h);
 base+=vec3(.15,.055,.36)*arc*(.4+.6*field);
 float aurora=pow(max(0.,sin(u.x*2.6-field*6.5+u.y)),14.)*smoothstep(.12,.38,h);
 base+=vec3(.025,.25,.26)*aurora*.55;
 float clouds=smoothstep(.43,.72,field)*smoothstep(.02,.18,h);
 base=mix(base,vec3(.085,.05,.15)+vec3(.19,.08,.20)*corona,clouds*.58);
 COLOR=mix(vec3(.035,.05,.08),base,smoothstep(-.06,.025,d.y));
}
