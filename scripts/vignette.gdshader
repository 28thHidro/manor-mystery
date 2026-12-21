shader_type canvas_item;

uniform vec4 tint : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float strength : hint_range(0.0, 1.0) = 0.75;
uniform float inner : hint_range(0.0, 1.0) = 0.3;   // vùng sáng ở giữa
uniform float outer : hint_range(0.0, 1.5) = 0.8;   // nơi tối hẳn

void fragment() {
	float d = length(UV - vec2(0.5));
	float v = smoothstep(inner, outer, d) * strength;
	COLOR = vec4(tint.rgb, v);
}
