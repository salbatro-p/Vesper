shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D concrete_albedo:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D concrete_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D metal_albedo:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D metal_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rust_albedo:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rust_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D stone_albedo:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D stone_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform bool surge_stage=false;
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float box_mask(vec2 p,vec2 center,vec2 extent){vec2 q=abs(p-center)-extent;return 1.-smoothstep(-.8,.8,max(q.x,q.y));}
float grid(vec2 p,float k){vec2 e=min(fract(p*k),1.-fract(p*k));return smoothstep(.009,.028,min(e.x,e.y));}
void fragment(){
 vec2 p=wp.xz;vec2 uv=p*.31;
 vec3 al=texture(concrete_albedo,uv).rgb*vec3(.80,.86,.89);
 vec3 nm=texture(concrete_normal,uv).rgb;
 float metalness=0.;float rough=.86;
 float lab=box_mask(p,vec2(-3.,27.8),vec2(10.,9.5));
 float crane=box_mask(p,vec2(25.,-24.),vec2(15.,18.));
 float cargo=box_mask(p,vec2(-28.,-19.),vec2(18.,26.));
 float beacon=box_mask(p,vec2(0.,-55.),vec2(14.,11.));
 float deck=max(lab,crane);
 if(deck>.005){
  vec3 c=texture(metal_albedo,uv*.77).rgb*mix(vec3(.55,.70,.82),vec3(.72,.79,.72),crane);
  float seam=mix(grid(p,.40),grid(vec2(p.x*1.8,p.y),.24),crane);
  al=mix(al,c*(.68+.32*seam),deck);nm=mix(nm,texture(metal_normal,uv*.77).rgb,deck);metalness=mix(metalness,.48,deck);rough=mix(rough,.52,deck);
 }
 if(cargo>.005){
  vec3 c=texture(rust_albedo,uv*.62).rgb*vec3(.77,.64,.52);
  al=mix(al,c*(.75+.25*grid(vec2(p.x,p.y*.4),.35)),cargo*.82);nm=mix(nm,texture(rust_normal,uv*.62).rgb,cargo*.82);metalness=max(metalness,.2*cargo);rough=mix(rough,.72,cargo);
 }
 if(beacon>.005){al=mix(al,texture(stone_albedo,uv).rgb*vec3(.91,.81,.65),beacon);nm=mix(nm,texture(stone_normal,uv).rgb,beacon);metalness*=1.-beacon;}
 if(surge_stage){
  float staging=box_mask(p,vec2(0.,10.),vec2(34.,33.));
  float seam=grid(vec2(p.x,p.y*.5),.22);
  al=mix(al,mix(al*vec3(.76,.85,.88),vec3(.18,.29,.32),.2)*(0.74+.26*seam),staging*.75);
  float track=1.-smoothstep(.16,.32,abs(fract(p.x*.13)-.5)*7.7);
  al=mix(al,vec3(.48,.31,.11),track*staging*.27);
 }
 ALBEDO=al;NORMAL_MAP=nm;NORMAL_MAP_DEPTH=.66;ROUGHNESS=rough;METALLIC=metalness;
}
