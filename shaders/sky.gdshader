shader_type canvas_item;

float hash21(vec2 point) {
	point = fract(point * vec2(123.34, 456.21));
	point += dot(point, point + 45.32);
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
		vec3(0.035, 0.082, 0.116),
		vec3(0.012, 0.022, 0.060),
		smoothstep(0.0, 1.0, uv.y)
	);

	vec2 haze_drift = vec2(sin(TIME * 0.018) * 0.018, cos(TIME * 0.014) * 0.008);
	float teal_haze = exp(-distance(uv + haze_drift, vec2(0.50, 0.43)) * 4.2);
	float gold_haze = exp(-distance(uv - haze_drift * 0.5, vec2(0.78, 0.28)) * 8.0);
	sky += vec3(0.018, 0.090, 0.092) * teal_haze;
	sky += vec3(0.075, 0.043, 0.018) * gold_haze;

	vec2 cloud_uv = uv * vec2(8.0, 4.5) + vec2(TIME * 0.02, TIME * 0.003);
	float cloud_shape = value_noise(cloud_uv);
	float cloud_density = smoothstep(0.54, 0.72, cloud_shape);
	float cloud_band = smoothstep(0.16, 0.27, uv.y) * (1.0 - smoothstep(0.59, 0.76, uv.y));
	float cloud = cloud_density * cloud_band;
	sky = mix(sky, vec3(0.14, 0.24, 0.30), cloud * 0.14);
	sky += vec3(0.012, 0.025, 0.032) * exp(-abs(uv.y - 0.70) * 12.0);

	vec2 cell = floor(uv * vec2(150.0, 90.0));
	float star = step(0.994, hash21(cell));
	float twinkle = 0.55 + 0.45 * sin(TIME * 1.4 + hash21(cell) * 6.283);
	sky += vec3(0.48, 0.72, 0.76) * star * twinkle * 0.6;

	COLOR = vec4(sky, 1.0);
}
