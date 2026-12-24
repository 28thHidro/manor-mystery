shader_type canvas_item;
// Ký ức: cả thành phố như một trang ký hoạ bút chì của Lena.
// Chỉ riêng Lena (vẽ bằng màu khoá tím hồng) được tô màu nước đỏ.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float amount : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float lum(vec3 c) { return dot(c, vec3(0.3, 0.59, 0.11)); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * 1.3;
	vec3 c = textureLod(screen_tex, SCREEN_UV, 0.0).rgb;
	float tl = lum(textureLod(screen_tex, SCREEN_UV + px * vec2(-1, -1), 0.0).rgb);
	float t  = lum(textureLod(screen_tex, SCREEN_UV + px * vec2( 0, -1), 0.0).rgb);
	float tr = lum(textureLod(screen_tex, SCREEN_UV + px * vec2( 1, -1), 0.0).rgb);
	float l  = lum(textureLod(screen_tex, SCREEN_UV + px * vec2(-1,  0), 0.0).rgb);
	float r  = lum(textureLod(screen_tex, SCREEN_UV + px * vec2( 1,  0), 0.0).rgb);
	float bl = lum(textureLod(screen_tex, SCREEN_UV + px * vec2(-1,  1), 0.0).rgb);
	float b  = lum(textureLod(screen_tex, SCREEN_UV + px * vec2( 0,  1), 0.0).rgb);
	float br = lum(textureLod(screen_tex, SCREEN_UV + px * vec2( 1,  1), 0.0).rgb);
	float gx = -tl - 2.0 * l - bl + tr + 2.0 * r + br;
	float gy = -tl - 2.0 * t - tr + bl + 2.0 * b + br;
	float edge = smoothstep(0.08, 0.5, length(vec2(gx, gy)));
	float L = lum(c);
	vec2 sp = SCREEN_UV / SCREEN_PIXEL_SIZE;
	// nét gạch bóng chéo ở vùng tối
	float h1 = step(0.5, fract((sp.x + sp.y) / 7.0));
	float h2 = step(0.5, fract((sp.x - sp.y) / 9.0));
	float hatch = (1.0 - smoothstep(0.15, 0.55, L)) * h1 * 0.35 + (1.0 - smoothstep(0.05, 0.3, L)) * h2 * 0.3;
	float grain = noise(sp * 0.35) * 0.08 + noise(sp * 0.05) * 0.06;
	vec3 paper = vec3(0.95, 0.92, 0.85) - grain;
	vec3 graphite = vec3(0.24, 0.23, 0.25);
	vec3 sketch = mix(paper, graphite, clamp(edge * 0.9 + hatch, 0.0, 1.0));
	sketch = mix(sketch, sketch * vec3(0.92, 0.9, 0.86), 1.0 - L);
	// Lena: màu khoá (đỏ + lam cao, lục thấp) → màu nước đỏ son loang nhẹ
	float key = smoothstep(0.18, 0.4, min(c.r, c.b) - c.g);
	float wash = 0.55 + 0.45 * noise(sp * 0.08 + TIME * 0.3);
	vec3 red = mix(vec3(0.75, 0.2, 0.17), vec3(0.9, 0.45, 0.35), max(c.r, c.b) * wash);
	sketch = mix(sketch, red, key * 0.85);
	vec2 d = SCREEN_UV - 0.5;
	float vig = smoothstep(0.95, 0.35, length(d * vec2(1.2, 1.0)));
	sketch *= mix(0.8, 1.0, vig);
	COLOR = vec4(mix(c, sketch, amount), 1.0);
}
