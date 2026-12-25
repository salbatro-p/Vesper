shader_type sky;
// Unified physical sky variant. Regional transitions only change uniforms,
// avoiding a newly constructed ShaderMaterial/sky shader at the gate.
uniform bool frontier_active=false;
uniform vec3 zenith : source_color=vec3(.045,.10,.18);
uniform vec3 horizon : source_color=vec3(.36,.47,.48);
uniform vec3 sun_color : source_color=vec3(1.,.74,.50);
uniform vec3 sun_dir=vec3(-.48,.35,.55);
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){float f=0.0,a=.5;for(int i=0;i<4;i++){f+=noise2(p)*a;p=mat2(vec2(.8,.6),vec2(-.6,.8))*p*2.1;a*=.5;}return f;}
void sky(){
  vec3 d=normalize(EYEDIR);
  float h=max(d.y,0.0);
  vec2 uv=d.xz/(h+.2);
  float clouds=fbm(uv*1.5+vec2(.20,.17));
  float wisps=smoothstep(.39,.73,clouds)*smoothstep(.015,.19,h);
  if(frontier_active){
    vec3 base=mix(horizon,zenith,pow(h,.56));
    float sun=max(dot(d,normalize(sun_dir)),0.);
    vec3 layer=mix(base*.58+vec3(.08),sun_color*.40+base*.44,pow(sun,5.));
    base=mix(base,layer,wisps*.78);
    base+=sun_color*pow(sun,14.)*.38;
    base+=sun_color*smoothstep(.99935,.99985,sun)*.55;
    COLOR=mix(horizon*.35,base,smoothstep(-.05,.04,d.y));
  }else{
    vec3 twilight=mix(vec3(.32,.22,.20),vec3(.045,.085,.15),pow(h,.50));
    vec3 light_dir=normalize(vec3(-.78,.12,-.59));
    float sun=max(dot(d,light_dir),0.0);
    twilight+=vec3(.57,.23,.085)*pow(sun,9.0)*exp(-h*2.0);
    vec3 cloud_col=mix(vec3(.09,.13,.19),vec3(.66,.32,.19),pow(sun,6.0)*.7);
    vec3 col=mix(twilight,cloud_col,wisps*.77);
    col+=vec3(.94,.48,.17)*smoothstep(.99935,.99992,sun)*.75;
    COLOR=mix(vec3(.075,.115,.13),col,smoothstep(-.04,.035,d.y));
  }
}
