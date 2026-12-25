shader_type spatial;
render_mode cull_back;
uniform sampler2D ground_albedo : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D ground_normal : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D ground_rough : filter_linear_mipmap,repeat_enable;
uniform sampler2D path_albedo : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D path_normal : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D site_a_albedo:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D site_a_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D site_b_albedo:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D site_b_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D terrain_variation : filter_linear_mipmap,repeat_enable;
uniform vec3 ground_tint : source_color=vec3(1.0);
uniform vec3 path_tint : source_color=vec3(1.0);
uniform vec3 rock_tint : source_color=vec3(.74,.72,.67);
varying vec3 wpos;
varying float slope;
void vertex(){wpos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;slope=1.0-clamp(NORMAL.y,0.0,1.0);}
float seam_grid(vec2 p,vec2 size){vec2 e=min(fract(p*size),1.-fract(p*size));return smoothstep(.009,.032,min(e.x,e.y));}
float ornament(vec2 p,float motif){
 if(motif<1.5)return seam_grid(p,vec2(.38,.38));
 if(motif<2.5)return seam_grid(vec2(p.x+.5*floor(p.y*.36),p.y),vec2(.7,.36));
 if(motif<3.5)return seam_grid(p,vec2(.22,.65));
 if(motif<4.5)return smoothstep(.03,.12,abs(fract(length(fract(p*.19)-.5)*5.)-.5));
 if(motif<5.5)return seam_grid(mat2(vec2(.707,.707),vec2(-.707,.707))*p,vec2(.45,.45));
 if(motif<6.5)return smoothstep(.04,.14,abs(fract((p.x+p.y)*.34)-.5));
 if(motif<7.5)return seam_grid(p,vec2(.17,.17))*smoothstep(.04,.15,abs(fract(length(fract(p*.11)-.5)*6.)-.5));
 return seam_grid(mat2(vec2(.707,.707),vec2(-.707,.707))*p,vec2(.21,.21));
}
void fragment(){
 vec2 p=wpos.xz;
 vec2 uv=p*.255;
 vec3 noise=texture(terrain_variation,p*.021).rgb;
 vec2 alt=mat2(vec2(.8,.6),vec2(-.6,.8))*p*.115+vec2(.33,.67);
 float blend=smoothstep(.24,.76,noise.r);
 float coverage=clamp(COLOR.r+(noise.g-.5)*.19,0.,1.);
 float exposed=smoothstep(.10,.34,slope)*(1.0-coverage);
 float macro=.83+.27*noise.r+.11*noise.b;
 // Interiors of a trail or ground patch fetch only its respective material.
 // Continuous blend at boundaries and exposed rock on steeper slopes.
 vec3 a=vec3(0.0),b=vec3(0.0),na=vec3(.5,.5,1.),nb=na;
 float rough=.86;
 if(coverage<.995){
   a=mix(texture(ground_albedo,uv).rgb,texture(ground_albedo,alt).rgb,blend*.64)*ground_tint*macro;
   na=texture(ground_normal,uv).rgb;
   rough=texture(ground_rough,uv).r;
 }
 if(coverage>.005 || exposed>.005){
   b=texture(path_albedo,p*.21).rgb*mix(path_tint,rock_tint,exposed)*(.87+.23*noise.r);
   nb=texture(path_normal,p*.21).rgb;
 }
 float surface_mix=max(coverage,exposed*.85);
 vec3 al=mix(a,b,surface_mix);vec3 nm=mix(na,nb,surface_mix);
 float plaza=clamp(COLOR.g+COLOR.b,0.,1.)*(1.-exposed*.9);
 if(plaza>.01){
  float f=COLOR.b/max(COLOR.g+COLOR.b,.01);
  vec3 pa=texture(site_a_albedo,p*.31).rgb;vec3 pb=texture(site_b_albedo,p*.24).rgb;
  vec3 pn=mix(texture(site_a_normal,p*.31).rgb,texture(site_b_normal,p*.24).rgb,f);
  float motif=floor(COLOR.a/max(COLOR.g+COLOR.b,.01)*8.+.5);
  float lines=ornament(p,motif);
  vec3 heritage=mix(pa,pb,f)*(.72+.28*lines)*mix(vec3(.94),ground_tint,.26);
  al=mix(al,heritage,plaza*.92);nm=mix(nm,pn,plaza*.9);
 }
 ALBEDO=al;
 NORMAL_MAP=nm;
 NORMAL_MAP_DEPTH=.40;
 ROUGHNESS=mix(rough,.86,surface_mix);
 METALLIC=0.;
}
