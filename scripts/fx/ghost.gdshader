shader_type spatial;
// Bóng người trong ký ức: sáng viền, trong suốt, cộng sáng
render_mode unshaded, blend_add, depth_draw_never, cull_back;
uniform vec4 glow : source_color = vec4(1.0, 0.82, 0.55, 1.0);
uniform float strength = 1.0;

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	float flick = 0.9 + 0.1 * sin(TIME * 7.0 + VERTEX.y * 3.0);
	ALBEDO = glow.rgb * (0.07 + rim * 1.9) * strength * flick;
}
