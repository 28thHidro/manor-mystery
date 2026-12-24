shader_type spatial;
// Mặt biển: sóng chồng nhiều lớp ở đỉnh lưới + màu theo góc nhìn (gần xanh lục trong, xa phản chiếu trời).
render_mode cull_disabled;

uniform vec3 deep_color : source_color = vec3(0.02, 0.12, 0.18);
uniform vec3 shallow_color : source_color = vec3(0.06, 0.32, 0.36);
uniform vec3 sky_color : source_color = vec3(0.85, 0.62, 0.45);
uniform float wave_height = 0.35;
uniform float wave_speed = 0.6;

varying vec3 wpos;

float waves(vec2 p, float t) {
	float h = 0.0;
	h += sin(dot(p, vec2(0.11, 0.05)) + t * 0.9) * 0.55;
	h += sin(dot(p, vec2(-0.07, 0.13)) + t * 1.2) * 0.3;
	h += sin(dot(p, vec2(0.31, -0.22)) + t * 2.1) * 0.12;
	h += sin(dot(p, vec2(-0.45, -0.37)) + t * 2.9) * 0.06;
	return h;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * wave_speed;
	VERTEX.y += waves(wpos.xz, t) * wave_height;
	float e = 0.5;
	float hx = waves(wpos.xz + vec2(e, 0.0), t) - waves(wpos.xz - vec2(e, 0.0), t);
	float hz = waves(wpos.xz + vec2(0.0, e), t) - waves(wpos.xz - vec2(0.0, e), t);
	NORMAL = normalize(vec3(-hx * wave_height / (2.0 * e), 1.0, -hz * wave_height / (2.0 * e)));
}

void fragment() {
	// gợn nhỏ ở mặt điểm ảnh cho lấp lánh
	float t = TIME * 1.5;
	vec2 p = wpos.xz;
	vec3 n = NORMAL;
	n.x += sin(p.x * 1.7 + t) * 0.04 + sin(p.y * 2.3 - t * 1.3) * 0.03;
	n.z += cos(p.y * 1.9 + t * 0.8) * 0.04 + cos(p.x * 2.9 + t * 1.1) * 0.03;
	NORMAL = normalize(n);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	vec3 water = mix(shallow_color, deep_color, clamp(length(wpos.xz - vec2(50.0, 0.0)) / 120.0, 0.0, 1.0));
	ALBEDO = mix(water, sky_color * 0.6, fres * 0.8);
	ROUGHNESS = 0.06;
	METALLIC = 0.0;
	SPECULAR = 0.8;
}
