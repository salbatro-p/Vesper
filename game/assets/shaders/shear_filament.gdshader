shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform vec4 filament_tint : source_color = vec4(1.0, 0.34, 0.045, 0.78);
uniform float heat = 0.0;
uniform float travel = 0.0;
void fragment() {
    float head_tail = smoothstep(0.0, 0.055, UV.y) * (1.0 - smoothstep(0.945, 1.0, UV.y));
    float packet = pow(max(0.0, cos((UV.y * 7.0 - travel) * 6.2831853)), 5.0);
    float edge = 1.0 - abs(UV.x * 2.0 - 1.0);
    ALBEDO = filament_tint.rgb * (0.85 + 0.55 * packet + heat * 0.32);
    ALPHA = filament_tint.a * head_tail * smoothstep(0.0, 0.4, edge) * (0.30 + 0.54 * packet);
}
