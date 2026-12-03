shader_type canvas_item;

float hash21(vec2 point) {
	point = fract(point * vec2(127.1, 311.7));
	point += dot(point, point + 37.53);
	return fract(point.x * point.y);
}

float value_noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 local = fract(point);
	local = local * local * (3.0 - 2.0 * local);

	float top_left = hash21(cell);
	float top_right = hash21(cell + vec2(1.0, 0.0));
	float bottom_left = hash21(cell + vec2(0.0, 1.0));
	float bottom_right = hash21(cell + vec2(1.0, 1.0));
	float top = mix(top_left, top_right, local.x);
	float bottom = mix(bottom_left, bottom_right, local.x);
	return mix(top, bottom, local.y);
}

void fragment() {
	vec2 uv = UV;
	vec3 sky = mix(
		vec3(0.020, 0.072, 0.092),
		vec3(0.012, 0.030, 0.058),
		smoothstep(0.0, 1.0, uv.y)
	);

	vec2 drift = vec2(sin(TIME * 0.016) * 0.02, cos(TIME * 0.012) * 0.01);
	float emerald_haze = exp(-distance(uv + drift, vec2(0.46, 0.48)) * 3.4);
	float teal_horizon = exp(-abs(uv.y - 0.64) * 5.2);
	float gold_canopy = exp(-distance(uv - drift * 0.6, vec2(0.76, 0.24)) * 6.8);

	sky += vec3(0.023, 0.122, 0.096) * emerald_haze;
	sky += vec3(0.017, 0.082, 0.074) * teal_horizon * 0.72;
	sky += vec3(0.078, 0.058, 0.020) * gold_canopy;

	float forest_glow = exp(-distance(uv + drift * 0.4, vec2(0.50, 0.53)) * 3.1);
	sky += vec3(0.014, 0.040, 0.047) * forest_glow;

	float beam_coord = uv.x * 4.5 + uv.y * 1.4 - TIME * 0.015;
	float light_shaft = smoothstep(0.55, 0.95, sin(beam_coord) * 0.5 + 0.5);
	float shaft_mask = (1.0 - smoothstep(0.15, 0.85, uv.y)) * smoothstep(0.05, 0.35, uv.x);
	sky += vec3(0.022, 0.065, 0.045) * light_shaft * shaft_mask * 0.45;

	vec2 mist_uv = uv * vec2(7.0, 4.2) + vec2(TIME * 0.018, -TIME * 0.004);
	float mist_shape = value_noise(mist_uv);
	float mist_density = smoothstep(0.50, 0.74, mist_shape);
	float mist_band = smoothstep(0.22, 0.38, uv.y) * (1.0 - smoothstep(0.68, 0.88, uv.y));
	sky = mix(sky, vec3(0.075, 0.24, 0.21), mist_density * mist_band * 0.24);

	vec2 cell = floor(uv * vec2(140.0, 84.0));
	float star = step(0.992, hash21(cell));
	float twinkle = 0.45 + 0.55 * sin(TIME * 1.6 + hash21(cell) * 6.283);
	vec3 star_tint = mix(vec3(0.42, 0.84, 0.66), vec3(0.86, 0.80, 0.48), hash21(cell + 13.7));
	sky += star_tint * star * twinkle * 0.55;

	COLOR = vec4(sky, 1.0);
}
