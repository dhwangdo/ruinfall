shader_type canvas_item;
render_mode unshaded;

// Terrain vertices are in 32 px atlas tiles before the camera transform.
uniform vec2 player_center;
uniform int region_index = 1;
uniform int source_count;
uniform vec3 sources[8]; // xy = tile center, z = light kind
varying vec2 map_pixels;
varying float visible_tile;

void vertex() {
	map_pixels = VERTEX;
	// MapView modulates remembered terrain before drawing it.
	visible_tile = step(0.75, COLOR.g);
}

float grain(vec2 p) {
	return fract(52.982 * fract(dot(p, vec2(0.06711056, 0.00583715)))) - 0.5;
}

vec3 reflected_light(vec2 point) {
	vec3 spill = vec3(0.0);
	for (int i = 0; i < source_count; i++) {
		vec3 source = sources[i];
		vec2 delta = (point - source.xy) / 1.85;
		float strength = max(0.0, 1.0 - dot(delta, delta));
		vec3 tint;
		if (source.z < 0.5) {
			tint = vec3(0.085, -0.040, 0.195); // portal
		} else if (source.z < 1.5) {
			tint = vec3(-0.090, 0.026, 0.170); // mirror
		} else if (source.z < 2.5) {
			tint = vec3(0.160, 0.150, 0.135); // statue
		} else {
			tint = vec3(0.155, -0.048, -0.036); // enemy
		}
		spill += tint * strength * strength;
	}
	return 0.3 * clamp(spill, vec3(-0.10), vec3(0.2));
}

// Two faint diagonal streaks on occasional slabs, clipped at the grout.
float frost_streaks(vec2 pixel, vec2 point) {
	float seed = grain(floor(point) + vec2(1.0, 7.0));
	vec2 p = mod(pixel, 32.0);
	if (seed <= 0.27 || p.x <= 1.0 || p.y <= 1.0 || p.x >= 31.0 || p.y >= 31.0) {
		return 0.0;
	}
	float line = p.x + floor(p.y * 1.6);
	float d = line - 38.5 + (floor(seed * 128.0) - 48.0);
	float glint = max(0.0, 1.0 - abs(d) * 0.15);
	return glint * 0.055 + (abs(d - 11.0) < 1.0 ? 0.035 : 0.0);
}

// Broken crests follow the wind across tile boundaries in world space.
vec3 windblown_sand(vec3 stone, vec2 pixel) {
	float bend = sin(dot(pixel, vec2(0.078, -0.034)));
	float patchiness = sin(dot(pixel, vec2(0.035, 0.067))) + 0.55 * bend;
	float drift = smoothstep(-0.8, 0.95, patchiness);
	float phase = dot(pixel, vec2(0.022, 0.093)) + 0.28 * bend
		+ 0.09 * sin(dot(pixel, vec2(0.163, 0.054)));
	float wave = fract(phase);
	float crest = 1.0 - smoothstep(0.02, 0.19, wave);
	float lee = smoothstep(0.68, 1.0, wave);
	vec3 sand = mix(stone, vec3(0.86, 0.68, 0.345), drift * 0.52);
	sand += drift * (crest * vec3(0.075, 0.10, 0.07) - lee * vec3(0.095, 0.107, 0.058));
	return sand;
}

void fragment() {
	vec2 pixel = floor(map_pixels) + 0.5;
	vec2 point = pixel / 32.0;
	vec2 offset = (point - player_center) * vec2(1.0, 1.09);
	float dist = length(offset);
	bool forest = region_index == 4;
	vec3 stone = COLOR.rgb;
	bool floor_pixel;
	float inner_radius = 0.8;
	float grain_strength = 0.014;
	vec3 memory_tint = vec3(0.68, 0.74, 0.85);
	vec3 wall_near = vec3(1.08);
	vec3 wall_far = vec3(0.69, 0.75, 0.84);
	float rim_strength = 0.24;
	float decay;
	vec3 shade;
	vec3 lamp;
	vec3 rim = vec3(0.0);
	if (region_index == 6) { // Tomb of the Gods
		// Keep the pale masonry distinct from the darker violet slabs.
		floor_pixel = stone.r > 0.27 && stone.r < 0.56 && stone.g > 0.21 && stone.b > 0.34;
		decay = 0.132;
		shade = vec3(0.59, 0.54, 0.68);
		lamp = vec3(0.169, 0.148, 0.175);
		rim = vec3(0.34, 0.29, 0.47);
		rim_strength = 0.16;
		memory_tint = vec3(0.76, 0.705, 0.85);
		wall_near = vec3(0.96, 0.94, 0.99);
		wall_far = vec3(0.635, 0.59, 0.76);
	} else if (region_index == 5) { // Colony
		floor_pixel = stone.r > 0.36 && stone.g > 0.30 && stone.b > 0.20;
		inner_radius = 0.83;
		decay = 0.14;
		shade = vec3(0.46, 0.41, 0.62);
		lamp = vec3(0.20, 0.147, 0.115);
		rim = vec3(0.85, 0.38, 0.46);
		rim_strength = 0.20;
		memory_tint = vec3(0.74, 0.68, 0.86);
		wall_near = vec3(1.03);
		wall_far = vec3(0.72, 0.65, 0.83);
		grain_strength = 0.015;
	} else if (forest) { // Crystal Forest
		floor_pixel = stone.g > 0.33 && stone.b > 0.55;
		inner_radius = 0.85;
		decay = 0.135;
		shade = vec3(0.40, 0.46, 0.67);
		lamp = vec3(0.128, 0.189, 0.182);
		rim = vec3(0.37, 0.67, 0.93);
		rim_strength = 0.19;
		memory_tint = vec3(0.67, 0.69, 0.86);
		wall_near = vec3(1.04);
		wall_far = vec3(0.61, 0.69, 0.82);
	} else if (region_index == 3) { // Dry Sea
		floor_pixel = stone.r > 0.68 && stone.g > 0.50 && stone.b > 0.25 && stone.r - stone.g < 0.25;
		decay = 0.125;
		shade = vec3(0.73, 0.53, 0.47);
		lamp = vec3(0.116, 0.151, 0.184);
		rim = vec3(0.53, 0.39, 0.22);
		grain_strength = 0.034;
		memory_tint = vec3(0.76, 0.69, 0.72);
		wall_far = vec3(0.76, 0.63, 0.67);
	} else if (region_index == 2) { // Rusted Prison
		floor_pixel = stone.r > 0.30 && stone.g > 0.26;
		decay = 0.144;
		shade = vec3(0.43, 0.55, 0.74);
		lamp = vec3(0.295, 0.144, 0.025);
		rim = vec3(0.65, 0.36, 0.20);
	} else { // Landing
		floor_pixel = stone.r > 0.23 && stone.g > 0.36 && stone.r < stone.g * 1.13;
		inner_radius = 0.9;
		decay = 0.135;
		shade = vec3(0.44, 0.63, 0.75);
		lamp = vec3(0.085, 0.048, 0.007);
		memory_tint = vec3(0.71, 0.87, 0.98);
		wall_near = vec3(1.11, 1.07, 1.0);
		wall_far = vec3(0.68, 0.82, 0.89);
	}
	float falloff = smoothstep(inner_radius, 6.1, dist);
	float warmth = exp(-dist * dist * decay);
	if (visible_tile < 0.5) {
		COLOR.rgb = stone * memory_tint;
	} else if (floor_pixel) {
		if (region_index == 3) {
			stone = windblown_sand(stone, pixel);
		}
		vec3 lit = stone * mix(vec3(1.0), shade, falloff);
		lit += warmth * lamp + reflected_light(point);
		if (forest) {
			lit += rim * frost_streaks(pixel, point);
		}
		// Anchor dithering to the stone so it doesn't swim when the camera moves.
		float noise = grain(pixel);
		lit += grain(floor(pixel / vec2(3.0, 2.0))) * grain_strength + noise * 0.016;
		COLOR.rgb = floor(lit * 48.0 + 0.52 + noise * 0.52) / 48.0;
	} else {
		COLOR.rgb = stone * mix(wall_near, wall_far, falloff) + stone * rim * rim_strength * warmth;
	}
}

