shader_type canvas_item;
render_mode unshaded;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	// Treat dark outlines as cutouts so the panel shows through the single-color glyph.
	vec4 texel = texture(TEXTURE, UV);
	float light = dot(texel.rgb, vec3(0.299, 0.587, 0.114));
	COLOR = vec4(tint.rgb, tint.a * texel.a * smoothstep(0.09, 0.49, light));
}
