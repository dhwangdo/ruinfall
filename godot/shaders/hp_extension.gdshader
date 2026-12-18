shader_type canvas_item;
render_mode unshaded;

uniform vec2 extent;
uniform float radius;

void fragment() {
	// The left edge meets the original HP. Only the moving end is exposed.
	float r = min(radius, extent.x);
	vec2 edge = vec2(1.0 - UV.x, min(UV.y, 1.0 - UV.y)) * extent;
	float d = length(max(vec2(r) - edge, vec2(0.0))) - r;
	float aa = max(fwidth(d) * 0.5, 0.001);
	COLOR.a *= 1.0 - smoothstep(-aa, aa, d);
}
