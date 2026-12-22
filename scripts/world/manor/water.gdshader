shader_type spatial;
// Mặt nước hồ: gợn sóng nhẹ chuyển động, phản chiếu ánh trăng, hơi trong
render_mode cull_disabled, specular_schlick_ggx;
uniform vec4 deep : source_color = vec4(0.06, 0.12, 0.14, 1.0);
uniform vec4 shallow : source_color = vec4(0.16, 0.26, 0.28, 1.0);
uniform float ripple_scale = 3.0;

float h(vec2 p) {
	return sin(p.x * 1.7 + TIME * 0.9) * 0.5 + sin(p.y * 2.3 - TIME * 0.7) * 0.5
		+ sin((p.x + p.y) * 3.1 + TIME * 1.3) * 0.25;
}
void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 p = wp.xz * ripple_scale;
	float e = 0.05;
	float dx = h(p + vec2(e, 0.0)) - h(p - vec2(e, 0.0));
	float dz = h(p + vec2(0.0, e)) - h(p - vec2(0.0, e));
	NORMAL_MAP = normalize(vec3(-dx * 2.0, -dz * 2.0, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.6;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(deep.rgb, shallow.rgb, fres);
	ROUGHNESS = 0.04;
	METALLIC = 0.0;
	SPECULAR = 0.9;
	EMISSION = vec3(0.02, 0.04, 0.05) + vec3(0.15, 0.2, 0.25) * fres;
}
