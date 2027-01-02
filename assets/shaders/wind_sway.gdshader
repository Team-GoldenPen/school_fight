shader_type canvas_item;

uniform float speed : hint_range(0.2, 8.0) = 2.1;
uniform float amplitude : hint_range(0.0, 12.0) = 2.6;
uniform float wave_freq : hint_range(0.5, 10.0) = 3.2;
uniform float phase_offset : hint_range(0.0, 50.0) = 0.0;
uniform bool anchor_top = true;

void vertex() {
	float weight = anchor_top ? UV.y : (1.0 - UV.y);
	weight = weight * weight;
	float t = TIME * speed + phase_offset;
	float wave = sin(t + UV.y * wave_freq) * 0.72 + sin(t * 1.9 + UV.y * wave_freq * 1.7) * 0.28;
	VERTEX.x += wave * amplitude * weight;
}
