shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float cinematic_time : hint_range(0.0, 10.0) = 0.0;
uniform vec2 core_uv = vec2(0.5, 0.5);

float hash21(vec2 point) {
	point = fract(point * vec2(127.1, 311.7));
	point += dot(point, point + 37.53);
	return fract(point.x * point.y);
}

float value_noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 local = fract(point);
	local = local * local * (3.0 - 2.0 * local);
	float lower = mix(hash21(cell), hash21(cell + vec2(1.0, 0.0)), local.x);
	float upper = mix(hash21(cell + vec2(0.0, 1.0)), hash21(cell + vec2(1.0, 1.0)), local.x);
	return mix(lower, upper, local.y);
}

float segment_distance(vec2 point, vec2 start, vec2 finish) {
	vec2 segment = finish - start;
	float along = clamp(dot(point - start, segment) / max(dot(segment, segment), 0.0001), 0.0, 1.0);
	return length(point - (start + segment * along));
}

void fragment() {
	float time = clamp(cinematic_time, 0.0, 10.0);
	vec2 uv = SCREEN_UV;
	vec2 p = (uv - core_uv) * vec2(1.77778, 1.0);
	vec3 scene_color = texture(screen_texture, uv).rgb;
	vec3 void_color = mix(vec3(0.002, 0.006, 0.016), vec3(0.008, 0.022, 0.030), 1.0 - uv.y);

	float nebula = value_noise(uv * vec2(4.0, 7.0) + vec2(time * 0.018, -time * 0.011));
	float nebula_mask = smoothstep(0.52, 0.86, nebula) * 0.035;
	void_color += vec3(0.012, 0.072, 0.056) * nebula_mask;

	vec2 star_cell = floor(uv * vec2(92.0, 52.0));
	float star_seed = hash21(star_cell);
	float star = step(0.991, star_seed);
	float twinkle = 0.48 + 0.52 * sin(time * 1.3 + star_seed * 31.0);
	void_color += vec3(0.19, 0.32, 0.34) * star * twinkle * 0.24;

	for (int index = 0; index < 6; index++) {
		float mote_index = float(index);
		vec2 seed = vec2(mote_index * 7.13 + 1.7, mote_index * 3.91 + 8.2);
		vec2 mote_origin = vec2(hash21(seed), hash21(seed + vec2(4.2, 9.1)));
		vec2 mote_position = fract(mote_origin + vec2(0.012, -0.008) * time);
		float mote_radius = length((uv - mote_position) * vec2(1.77778, 1.0));
		float mote = 1.0 - smoothstep(0.002, 0.009, mote_radius);
		void_color += vec3(0.08, 0.32, 0.24) * mote * 0.22;
	}

	vec2 planet_position = p + vec2(0.16, 0.0);
	float planet_radius = length(planet_position);
	float planet_noise = value_noise(planet_position * 14.0 + vec2(4.1, 9.3));
	float continent_noise = value_noise(planet_position * 5.2 + vec2(2.8, 1.6));
	float forest_noise = value_noise(planet_position * 21.0 + vec2(7.0, 3.1));
	float planet_surface = 1.0 - smoothstep(0.286, 0.296, planet_radius);
	float planet_strength = 1.0 - smoothstep(1.65, 4.65, time);
	float land = smoothstep(0.43, 0.67, continent_noise);
	float forest = smoothstep(0.57, 0.79, forest_noise) * land;
	vec3 earth_color = mix(vec3(0.12, 0.15, 0.17), vec3(0.27, 0.23, 0.19), land);
	earth_color = mix(earth_color, vec3(0.17, 0.22, 0.18), forest * 0.42);
	earth_color += (planet_noise - 0.5) * 0.055;
	earth_color *= 0.52 + 0.48 * max(0.0, dot(normalize(planet_position + vec2(0.001)), normalize(vec2(-0.55, -0.6))));

	float angle = atan(planet_position.y, planet_position.x);
	float fracture_lines = 1.0 - smoothstep(
		0.0,
		0.022,
		abs(sin(angle * 4.0 + sin(angle * 2.0) * 0.7 + planet_radius * 5.0))
	);
	fracture_lines *= smoothstep(0.11, 0.39, planet_radius) * smoothstep(1.15, 2.8, time);
	earth_color = mix(earth_color, vec3(0.018, 0.027, 0.031), fracture_lines * 0.9);
	float planet_edge = exp(-abs(planet_radius - 0.291) * 70.0) * 0.22;
	void_color = mix(void_color, earth_color, planet_surface * planet_strength);
	void_color += vec3(0.17, 0.24, 0.22) * planet_edge * planet_strength;

	float convergence = smoothstep(2.0, 5.0, time);
	float fragments_visibility = smoothstep(1.8, 2.45, time) * (1.0 - smoothstep(4.6, 5.25, time));
	vec3 fragments_color = vec3(0.0);
	for (int index = 0; index < 7; index++) {
		float shard_index = float(index);
		float seed = hash21(vec2(shard_index + 4.0, 21.0));
		float shard_angle = 6.2831853 * (shard_index / 7.0) + seed * 0.6;
		vec2 source = vec2(cos(shard_angle) * 0.50, sin(shard_angle) * 0.43);
		vec2 destination = vec2(0.0);
		vec2 shard_position = mix(source, destination, convergence);
		vec2 offset = p - shard_position;
		float rotation = shard_angle + time * 0.08;
		vec2 local = vec2(
			cos(rotation) * offset.x + sin(rotation) * offset.y,
			-sin(rotation) * offset.x + cos(rotation) * offset.y
		);
		float chip_size = mix(0.018, 0.036, seed);
		float chip_shape = abs(local.x) / chip_size + abs(local.y) / (chip_size * 0.68);
		float chip = 1.0 - smoothstep(0.78, 1.0, chip_shape);
		float trail = 1.0 - smoothstep(0.002, 0.007, segment_distance(p, source, shard_position));
		trail *= (1.0 - convergence) * 0.22;
		vec3 shard_color = mix(vec3(0.23, 0.24, 0.22), vec3(0.12, 0.48, 0.34), convergence);
		fragments_color += shard_color * chip + vec3(0.12, 0.48, 0.32) * trail;
	}
	void_color += fragments_color * fragments_visibility;

	float scene_reveal = smoothstep(4.75, 7.65, time);
	vec3 color = mix(void_color, scene_color, scene_reveal);

	float origin_strength = smoothstep(3.8, 5.45, time) * (1.0 - smoothstep(7.7, 9.0, time));
	float core_radius = length(p);
	float core_glow = exp(-core_radius * 11.0) * origin_strength;
	float energy_ring_radius = 0.065 + sin(time * 2.4) * 0.008;
	float energy_ring = 1.0 - smoothstep(0.004, 0.012, abs(core_radius - energy_ring_radius));
	color += vec3(0.075, 0.42, 0.25) * core_glow * 0.46;
	color += vec3(0.10, 0.42, 0.29) * energy_ring * origin_strength * 0.12;

	float title_delta = (time - 8.12) / 0.22;
	float title_pulse = exp(-(title_delta * title_delta)) * 0.10;
	color += vec3(0.48, 0.74, 0.57) * title_pulse;

	float cinematic_alpha = 1.0 - smoothstep(9.42, 10.0, time);
	COLOR = vec4(color, cinematic_alpha);
}
