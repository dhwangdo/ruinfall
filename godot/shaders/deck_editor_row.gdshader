shader_type canvas_item;
render_mode unshaded;

uniform vec2 panel_size;
uniform float radius;
uniform float heading_width;
uniform vec4 heading : source_color;
uniform vec4 body : source_color;
uniform vec4 edge : source_color;
uniform bool selected;

void fragment() {
	vec2 p = UV * panel_size;
	vec2 center = panel_size * 0.5;
	// One rounded contour for both halves prevents seams at the corners.
	vec2 q = abs(p - center) - center + radius;
	float dist = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - radius;
	float aa = max(fwidth(dist) * 0.5, 0.001);
	float grain = fract(52.982 * fract(dot(floor(p), vec2(0.06711, 0.00584)))) - 0.5;
	vec3 fill = p.x < heading_width ? heading.rgb : body.rgb + grain * 0.018;
	vec2 delta = abs(p - vec2(heading_width - 0.5, center.y));
	float diamond = delta.x + delta.y;
	float divider = min(delta.x - 0.5, diamond - (selected ? 6.0 : 3.0));
	float band = min(divider, -dist - 1.0);
	// Keep the outline and divider opaque while the row lets the map show through.
	vec4 ink = mix(edge, vec4(fill * 0.84, 0.72), smoothstep(-aa, aa, band));
	if (selected && diamond < 3.0) {
		ink = heading;
	}
	ink.a *= 1.0 - smoothstep(-aa, aa, dist);
	COLOR *= ink;
}
