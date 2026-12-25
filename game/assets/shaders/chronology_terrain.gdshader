shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D ground_albedo : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D ground_normal : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D ground_rough : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D path_albedo : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D path_normal : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D path_rough : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rock_albedo : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rock_normal : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform float path_metal=0.;
uniform int culture=0;
uniform float ground_scale=1.;
uniform sampler2D plaza_albedo : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D plaza_normal : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec4 ground_tint : source_color=vec4(1.);
uniform vec4 path_tint : source_color=vec4(1.);
uniform vec4 plaza_tint : source_color=vec4(1.);
uniform float normal_depth=.88;
float zone_pattern(vec2 p,float motif){
 vec2 f=fract(p*vec2(.38,.38));vec2 e=min(f,1.-f);
 if(motif<1.5)return smoothstep(.015,.048,min(e.x,e.y));
 if(motif<2.5)return smoothstep(.04,.13,abs(fract((p.x+p.y)*.38)-.5));
 if(motif<3.5)return smoothstep(.05,.14,abs(fract(length(fract(p*.19)-.5)*5.)-.5));
 if(motif<4.5){vec2 a=fract(vec2(p.x*.45+.5*floor(p.y*.45),p.y*.45));return smoothstep(.015,.045,min(min(a.x,1.-a.x),min(a.y,1.-a.y)));}
 if(motif<5.5)return smoothstep(.06,.15,abs(fract((p.x-p.y)*.31)-.5));
 return smoothstep(.02,.06,min(e.x,e.y))*smoothstep(.04,.15,abs(fract(length(fract(p*.09)-.5)*6.)-.5));
}
void fragment(){
 vec2 macro_uv=UV*.23;
 vec3 ground=texture(ground_albedo,UV*ground_scale).rgb*ground_tint.rgb;
 vec3 path=texture(path_albedo,UV*1.13).rgb*path_tint.rgb;
 vec3 rock=texture(rock_albedo,UV*.73).rgb*ground_tint.rgb;
 float blend=clamp(COLOR.r,0.0,1.0);
 float steep=clamp(COLOR.g*(1.-blend),0.0,1.0);
 float macro=0.88+0.12*texture(ground_albedo,macro_uv).r;
 vec3 col=mix(mix(ground*macro,path,blend),rock,steep);
 float plaza=clamp(COLOR.b,0.,1.);
 if(plaza>.01){
  float motif=floor(COLOR.a/max(plaza,.01)*6.+.5);
  float pattern=zone_pattern(UV/0.28,motif);
  vec3 inset=mix(texture(path_albedo,UV*.79).rgb*path_tint.rgb,texture(rock_albedo,UV*1.17).rgb*ground_tint.rgb,fract(motif*.29));
  col=mix(col,inset*(.68+.32*pattern),plaza*.94);
 }
 if(culture>0){
  // Actual material at the mechanism courts, coherent with its culture.
  vec3 inset=texture(plaza_albedo,UV*1.42).rgb*plaza_tint.rgb;
  col=mix(col,inset,plaza*.90);
 }
 ALBEDO=col;
 vec3 n=mix(texture(ground_normal,UV*ground_scale).rgb,texture(path_normal,UV*1.13).rgb,blend);
 NORMAL_MAP=mix(n,texture(rock_normal,UV*.73).rgb,steep);
 if(culture>0){NORMAL_MAP=mix(NORMAL_MAP,texture(plaza_normal,UV*1.42).rgb,plaza*.9);}
 NORMAL_MAP_DEPTH=normal_depth;
 ROUGHNESS=clamp(mix(texture(ground_rough,UV*ground_scale).r,texture(path_rough,UV*1.13).r,blend)+steep*.10,.30,1.);
 METALLIC=blend*path_metal;
}
