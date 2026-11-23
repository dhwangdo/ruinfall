shader_type canvas_item;
render_mode unshaded;

uniform vec2 camera_center = vec2(0.5, 4.0);
uniform float tile_size = 85.0;
uniform vec2 viewport_size = vec2(1280.0, 820.0);
uniform vec2 room_origin = vec2(0.0, 0.0);
uniform float cosmos_time = 0.0;
uniform float paradox_blend = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.53);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.52;
	// Non-orthogonal irrational rotation avoids grid/stripe alignment even when zoomed far out.
	mat2 rot = mat2(vec2(0.824, 0.566), vec2(-0.566, 0.824));
	for (int i = 0; i < 5; i++) {
		v += amp * value_noise(p);
		p = rot * p * 2.07 + vec2(13.7, 7.3);
		amp *= 0.49;
	}
	return v;
}

void fragment() {
	vec2 screen_px = UV * viewport_size;
	vec2 world_tile = camera_center + (screen_px - viewport_size * 0.5) / max(tile_size, 1.0);
	vec2 p = (world_tile - (room_origin + vec2(0.5, 4.0))) * 0.085;

	// Two-stage domain-warped FBM for irregular, non-periodic organic cosmic clouds.
	// cosmos_time advances at 1x normally and 2x during Time Paradox without phase jumps.
	// When cosmos_time < 0.0 (e.g. battle background), drives directly from GPU TIME.
	float active_time = cosmos_time < 0.0 ? TIME * (1.0 + paradox_blend) : cosmos_time;
	float t = active_time * 0.13;
	vec2 q = vec2(
		fbm(p + vec2(t * 0.55, -t * 0.35)),
		fbm(p + vec2(-t * 0.42, t * 0.48) + vec2(5.2, 1.3))
	);
	vec2 r = vec2(
		fbm(p * 1.15 + 2.6 * q + vec2(1.7, 9.2) + vec2(t * 0.38, t * 0.24)),
		fbm(p * 1.15 + 2.6 * q + vec2(8.3, 2.8) + vec2(-t * 0.29, t * 0.41))
	);
	float macro = fbm(p * 0.42 + r * 0.85 - vec2(t * 0.18, -t * 0.14));
	float detail = fbm(p * 1.45 + 2.2 * r + vec2(-t * 0.22, t * 0.19));
	float density = clamp(mix(macro, detail, 0.58), 0.0, 1.0);

	// Calm deep-blue cosmos vs brighter ominous crimson Time Paradox cosmos.
	vec3 c_black = mix(vec3(0.008, 0.011, 0.026), vec3(0.045, 0.010, 0.014), paradox_blend);
	vec3 c_mid   = mix(vec3(0.025, 0.048, 0.132), vec3(0.215, 0.036, 0.048), paradox_blend);
	vec3 c_high  = mix(vec3(0.072, 0.158, 0.348), vec3(0.490, 0.088, 0.108), paradox_blend);
	vec3 c_glow  = mix(vec3(0.160, 0.325, 0.595), vec3(0.780, 0.210, 0.220), paradox_blend);

	vec3 col = mix(c_black, c_mid, smoothstep(mix(0.24, 0.16, paradox_blend), mix(0.54, 0.46, paradox_blend), density));
	col = mix(col, c_high, smoothstep(mix(0.50, 0.42, paradox_blend), mix(0.78, 0.72, paradox_blend), density));
	float wisp = smoothstep(0.68, 0.92, density) * smoothstep(0.32, 0.78, length(r - vec2(0.5)));
	col = mix(col, c_glow, clamp(wisp * mix(0.62, 0.78, paradox_blend), 0.0, 0.78));

	// Subtle world-space stardust speckles with gentle twinkle.
	vec2 star_cell = floor(world_tile * 2.6);
	vec2 star_local = fract(world_tile * 2.6) - 0.5;
	float star_rnd = hash21(star_cell);
	if (star_rnd > 0.948) {
		vec2 jitter = (vec2(hash21(star_cell + 17.0), hash21(star_cell + 31.0)) - 0.5) * 0.64;
		float d = length(star_local - jitter);
		float twinkle = 0.50 + 0.50 * sin(active_time * (1.6 + star_rnd * 2.8) + star_rnd * 40.0);
		float star = smoothstep(0.15, 0.02, d) * twinkle * smoothstep(0.948, 0.996, star_rnd);
		vec3 star_col = mix(vec3(0.65, 0.82, 1.0), vec3(1.0, 0.62, 0.58), paradox_blend);
		col += star_col * star * 0.52;
	}

	COLOR = vec4(col, 1.0);
}
