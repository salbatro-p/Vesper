shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color = vec4(1.0,0.10,0.025,0.65);
uniform float strength=1.0;
void fragment(){
    float front=abs(dot(normalize(NORMAL),normalize(VIEW)));
    float soft=pow(front,2.7);
    ALBEDO=tint.rgb*strength;
    ALPHA=soft*tint.a*(0.72+0.09*sin(TIME*15.0+UV.y*23.0));
}
