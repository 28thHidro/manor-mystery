shader_type canvas_item;
// Ký ức: màu nâu sepia, viền tối, hạt phim nhẹ
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float amount : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec3 c = textureLod(screen_tex, SCREEN_UV, 0.0).rgb;
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	vec3 sep = vec3(l * 1.08 + 0.06, l * 0.86 + 0.03, l * 0.6 + 0.01);
	vec2 d = SCREEN_UV - 0.5;
	float vig = smoothstep(0.85, 0.25, length(d * vec2(1.25, 1.0)));
	float grain = (hash(SCREEN_UV * 900.0 + TIME) - 0.5) * 0.06;
	vec3 o = mix(c, (sep + grain) * mix(0.45, 1.05, vig), amount);
	COLOR = vec4(o, 1.0);
}
