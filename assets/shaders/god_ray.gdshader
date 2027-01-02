shader_type canvas_item;
render_mode blend_add;

uniform vec4 ray_color : source_color = vec4(1.0, 0.85, 0.55, 0.26);
uniform float ray_density : hint_range(1.0, 16.0) = 4.5;
uniform float shimmer_speed : hint_range(0.0, 4.0) = 0.65;
uniform float slant : hint_range(-1.5, 1.5) = 0.32;
uniform float edge_softness : hint_range(0.05, 0.5) = 0.28;
uniform float vertical_fade : hint_range(0.2, 2.5) = 1.15;

void fragment() {
	vec2 uv = UV;
	float shifted_x = uv.x - uv.y * slant;
	float edge_x = smoothstep(0.0, edge_softness, uv.x) * (1.0 - smoothstep(1.0 - edge_softness, 1.0, uv.x));
	float fade_top = smoothstep(0.0, 0.12, uv.y);
	float fade_bottom = pow(clamp(1.0 - uv.y, 0.0, 1.0), vertical_fade);
	float band1 = sin(shifted_x * ray_density * 6.28318 + TIME * shimmer_speed) * 0.5 + 0.5;
	float band2 = sin(shifted_x * ray_density * 11.0 - TIME * shimmer_speed * 0.7) * 0.5 + 0.5;
	float shimmer = mix(0.55, 1.0, band1 * 0.65 + band2 * 0.35);
	float alpha = edge_x * fade_top * fade_bottom * shimmer * ray_color.a;
	COLOR = vec4(ray_color.rgb, clamp(alpha, 0.0, 1.0));
}
