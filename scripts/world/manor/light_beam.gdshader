shader_type spatial;
// Luồng sáng giả: cộng sáng, đậm ở cửa sổ, nhạt dần xuống sàn và hai mép
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.45, 0.58, 0.9, 1.0);
uniform float strength = 0.16;
void fragment() {
	float edge = smoothstep(0.0, 0.35, UV.x) * smoothstep(1.0, 0.65, UV.x);
	float fall = mix(1.0, 0.15, UV.y);
	float flicker = 0.92 + 0.08 * sin(TIME * 0.7 + UV.y * 6.0);
	ALBEDO = tint.rgb * strength * edge * fall * flicker;
}
