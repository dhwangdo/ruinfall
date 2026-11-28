shader_type canvas_item;
render_mode unshaded;

uniform vec2 camera_center = vec2(0.5, 4.0);
uniform float tile_size = 85.0;
uniform vec2 viewport_size = vec2(1280.0, 820.0);
uniform vec2 room_origin = vec2(0.0, 0.0);
uniform float cosmos_time = 0.0;
uniform float paradox_blend = 0.0;

uint uhash(uint x) {
	x ^= x >> 16u;
	x *= 0x7feb352du;
	x ^= x >> 15u;
	x *= 0x846ca68bu;
	x ^= x >> 16u;
	return x;
}

float hash21(vec2 p) {
	ivec2 ip = ivec2(floor(p));
	uint h = uhash(uint(ip.x) * 374761393u ^ uhash(uint(ip.y) * 668265263u + 0x9e3779b9u));
	return float(h & 0x00ffffffu) / 16777216.0;
}

vec3 hash23(vec2 p, uint salt) {
	ivec2 ip = ivec2(floor(p));
	uint h1 = uhash(uint(ip.x) * 374761393u ^ uhash(uint(ip.y) * 668265263u + salt));
	uint h2 = uhash(h1 ^ 0x27d4eb2du);
	uint h3 = uhash(h2 ^ 0x165667b1u);
	return vec3(
		float(h1 & 0x00ffffffu) / 16777216.0,
		float(h2 & 0x00ffffffu) / 16777216.0,
		float(h3 & 0x00ffffffu) / 16777216.0
	);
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

	// Multi-layer non-periodic world-space starfield (rotated irrational grids + true 32-bit integer hash).
	mat2 star_rot1 = mat2(vec2(0.9171, 0.3986), vec2(-0.3986, 0.9171));
	vec2 sp1 = star_rot1 * world_tile * 2.15 + vec2(37.4, -19.8);
	vec2 cell1 = floor(sp1);
	vec2 local1 = fract(sp1) - 0.5;
	vec3 r1 = hash23(cell1, 0x9e3779b9u);
	if (r1.x > 0.946) {
		vec2 jitter1 = (r1.yz - 0.5) * 0.76;
		float d1 = length(local1 - jitter1);
		vec3 r1b = hash23(cell1, 0x85ebca6bu);
		float radius1 = mix(0.085, 0.165, r1b.x);
		float twinkle1 = 0.42 + 0.58 * sin(active_time * (1.3 + r1b.y * 2.6) + r1b.z * 62.83);
		float star1 = smoothstep(radius1, 0.015, d1) * twinkle1 * smoothstep(0.946, 0.996, r1.x);
		vec3 cool_star = mix(vec3(0.64, 0.82, 1.0), vec3(0.96, 0.93, 0.84), smoothstep(0.62, 0.96, r1b.x));
		vec3 star_col1 = mix(cool_star, vec3(1.0, 0.62, 0.58), paradox_blend);
		col += star_col1 * star1 * 0.56;
	}

	mat2 star_rot2 = mat2(vec2(0.6448, -0.7643), vec2(0.7643, 0.6448));
	vec2 sp2 = star_rot2 * world_tile * 4.35 + vec2(-83.1, 51.7);
	vec2 cell2 = floor(sp2);
	vec2 local2 = fract(sp2) - 0.5;
	vec3 r2 = hash23(cell2, 0xc2b2ae35u);
	if (r2.x > 0.968) {
		vec2 jitter2 = (r2.yz - 0.5) * 0.78;
		float d2 = length(local2 - jitter2);
		vec3 r2b = hash23(cell2, 0x27d4eb2fu);
		float twinkle2 = 0.35 + 0.65 * sin(active_time * (1.8 + r2b.x * 3.1) + r2b.y * 62.83);
		float star2 = smoothstep(0.11, 0.02, d2) * twinkle2 * smoothstep(0.968, 0.998, r2.x);
		vec3 star_col2 = mix(vec3(0.55, 0.74, 0.98), vec3(0.96, 0.58, 0.56), paradox_blend);
		col += star_col2 * star2 * 0.34;
	}

	COLOR = vec4(col, 1.0);
}
