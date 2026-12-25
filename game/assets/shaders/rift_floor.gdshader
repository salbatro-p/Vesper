shader_type spatial;
render_mode cull_back;
uniform vec3 slate:source_color=vec3(.115,.145,.18);
uniform float tile_size=3.0;
uniform sampler2D stone_albedo:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D stone_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D masonry_albedo:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D masonry_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D metal_albedo:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D metal_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 world_p;
void vertex(){world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 p=world_p.xz;vec2 uv=p*.30;
 float refuge=1.-smoothstep(132.,140.,p.y);
 float ruin=smoothstep(7.,23.,abs(p.x));
 float arena=smoothstep(143.,152.,p.y)*(1.-smoothstep(175.,184.,p.y))*(1.-smoothstep(12.,23.,abs(p.x)));
 vec3 al=texture(stone_albedo,uv).rgb*vec3(.62,.67,.88);
 vec3 nm=texture(stone_normal,uv).rgb;
 if(ruin>.005){al=mix(al,texture(masonry_albedo,uv*.82).rgb*vec3(.63,.65,.76),ruin);nm=mix(nm,texture(masonry_normal,uv*.82).rgb,ruin);}
 if(refuge>.005){al=mix(al,texture(metal_albedo,uv).rgb*vec3(.64,.77,.85),refuge*.85);nm=mix(nm,texture(metal_normal,uv).rgb,refuge*.85);}
 float rr=length(p-vec2(0.,162.));
 float sigil=1.-smoothstep(.055,.11,abs(fract(rr*.25)-.5));
 vec2 f=fract(p/tile_size);vec2 edge=min(f,1.-f);float seam=smoothstep(.006,.025,min(edge.x,edge.y));
 ALBEDO=al*(.74+.26*seam)+arena*sigil*vec3(.055,.025,.10)+slate*.11;
 NORMAL_MAP=nm;NORMAL_MAP_DEPTH=.72;
 ROUGHNESS=mix(.82,.53,refuge);METALLIC=.22*refuge;
}
