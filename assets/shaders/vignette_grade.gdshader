shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;

uniform vec4 vignette_color : source_color = vec4(0.03, 0.02, 0.06, 1.0);
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.32;
uniform float vignette_softness : hint_range(0.2, 1.2) = 0.58;

uniform vec4 tint_color : source_color = vec4(1.0, 0.92, 0.85, 1.0);
uniform float tint_strength : hint_range(0.0, 0.45) = 0.06;

uniform vec2 shockwave_center = vec2(0.5, 0.5);
uniform float shockwave_radius : hint_range(0.0, 1.5) = 0.0;
uniform float shockwave_thickness : hint_range(0.01, 0.25) = 0.075;
uniform float shockwave_strength : hint_range(0.0, 0.12) = 0.0;

uniform float impact_flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 impact_tint : source_color = vec4(1.0, 0.96, 0.88, 1.0);

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 aspect = vec2(16.0 / 9.0, 1.0);
	vec2 delta = (uv - shockwave_center) * aspect;
	float dist = length(delta);

	vec2 sample_uv = uv;
	float ring_mask = 0.0;
	if (shockwave_strength > 0.0005) {
		float diff = abs(dist - shockwave_radius);
		ring_mask = smoothstep(shockwave_thickness, 0.0, diff) * smoothstep(0.0, 0.04, dist);
		vec2 dir = dist > 0.0001 ? normalize(delta) / aspect : vec2(0.0);
		sample_uv = clamp(uv - dir * ring_mask * shockwave_strength, vec2(0.0), vec2(1.0));
	}

	vec4 base_col = texture(screen_texture, sample_uv);
	if (ring_mask > 0.01 && shockwave_strength > 0.0005) {
		vec2 dir = dist > 0.0001 ? normalize(delta) / aspect : vec2(0.0);
		float ca = ring_mask * shockwave_strength * 0.65;
		base_col.r = texture(screen_texture, clamp(sample_uv + dir * ca, vec2(0.0), vec2(1.0))).r;
		base_col.b = texture(screen_texture, clamp(sample_uv - dir * ca, vec2(0.0), vec2(1.0))).b;
		base_col.rgb += vec3(0.18, 0.2, 0.24) * ring_mask;
	}

	// Subtle mood color grading
	base_col.rgb = mix(base_col.rgb, base_col.rgb * tint_color.rgb, tint_strength);

	// Anime high-contrast impact frame flash
	if (impact_flash > 0.01) {
		float luma = dot(base_col.rgb, vec3(0.299, 0.587, 0.114));
		float poster = smoothstep(0.32, 0.56, luma);
		vec3 high_contrast = mix(vec3(0.04, 0.03, 0.07), impact_tint.rgb, poster);
		base_col.rgb = mix(base_col.rgb, high_contrast, impact_flash);
	}

	// Cinematic vignette
	vec2 centered = (uv - vec2(0.5)) * vec2(1.25, 1.0);
	float vig = smoothstep(vignette_softness, 0.98, length(centered));
	base_col.rgb = mix(base_col.rgb, vignette_color.rgb, vig * vignette_strength);

	COLOR = vec4(base_col.rgb, 1.0);
}
