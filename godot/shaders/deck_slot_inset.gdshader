shader_type canvas_item;
render_mode unshaded;

uniform vec2 slot_size;
uniform bool inventory;
varying vec2 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	// Shade the slot and the bookmark together in slot coordinates.
	vec2 half_size = slot_size * 0.5;
	vec2 q = abs(local_pos - half_size) - half_size + 5.0;
	float depth = 5.0 - length(max(q, vec2(0.0))) - min(max(q.x, q.y), 0.0);
	float inner = mix(0.37, 1.0, smoothstep(0.0, 9.0, depth));
	float top = mix(0.56, 1.0, smoothstep(0.0, 14.0, local_pos.y));
	float lower = smoothstep(0.0, 5.0, local_pos.y - slot_size.y + 5.0);
	vec3 rim = inventory ? vec3(1.0) : vec3(1.0, 0.85, 0.68);
	COLOR.rgb *= inner * top;
	COLOR.rgb += rim * 0.16 * lower * (1.0 - smoothstep(0.45, 1.5, depth));
	COLOR.a *= smoothstep(-0.55, 0.55, depth);
}
