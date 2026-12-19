shader_type canvas_item;

uniform float amplitude;
uniform float period;
uniform float phase_degrees;
instance uniform float glyph_index = 0.0;

void vertex() {
	VERTEX.y += amplitude * sin(TIME * TAU / period - glyph_index * radians(phase_degrees));
}
