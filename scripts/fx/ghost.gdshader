shader_type spatial;
// Lena trong ký ức: tô bằng màu khoá để lớp ký hoạ đổi thành màu nước đỏ
render_mode unshaded, cull_back;
uniform float strength = 1.0;

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.5);
	ALBEDO = vec3(1.0, 0.0, 1.0) * (0.55 + 0.45 * rim);
	float n = fract(sin(dot(floor(FRAGCOORD.xy / 3.0), vec2(12.9898, 78.233))) * 43758.5453);
	ALPHA = step(n, strength);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
