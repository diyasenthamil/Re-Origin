shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float fade_alpha : hint_range(0.0, 1.0) = 0.0;
uniform float fracture_strength : hint_range(0.0, 1.0) = 0.0;
uniform float vortex_progress : hint_range(0.0, 1.0) = 0.0;
uniform float rgb_split_strength : hint_range(0.0, 0.025) = 0.0;
uniform float edge_glitch_strength : hint_range(0.0, 1.0) = 0.0;
uniform float effect_direction = 1.0;

float hash21(vec2 point) {
	point = fract(point * vec2(127.1, 311.7));
	point += dot(point, point + 37.53);
	return fract(point.x * point.y);
}

void fragment() {
	vec2 center = vec2(0.5);
	vec2 offset = SCREEN_UV - center;
	float radius = length(offset);
	float angle = atan(offset.y, offset.x);

	vec2 cell = floor(SCREEN_UV * vec2(24.0, 14.0));
	float cell_random = hash21(cell);
	vec2 shard_shift = (center - SCREEN_UV) * fracture_strength * cell_random * 0.055;
	shard_shift *= step(0.48, cell_random);

	float edge_distance = min(
		min(SCREEN_UV.x, 1.0 - SCREEN_UV.x),
		min(SCREEN_UV.y, 1.0 - SCREEN_UV.y)
	);
	float edge_mask = 1.0 - smoothstep(0.02, 0.18, edge_distance);
	float glitch_row = floor(SCREEN_UV.y * 78.0);
	float glitch_phase = floor(TIME * 17.0);
	float glitch_noise = hash21(vec2(glitch_row, glitch_phase));
	float glitch_line = step(0.965, glitch_noise) * edge_mask * edge_glitch_strength;
	vec2 glitch_shift = vec2((glitch_noise - 0.5) * 0.13 * glitch_line, 0.0);

	float twist_mask = 1.0 - smoothstep(0.08, 0.76, radius);
	float twist = effect_direction * fracture_strength * twist_mask * 3.2;
	vec2 warped_uv = center + vec2(cos(angle + twist), sin(angle + twist)) * radius;
	float radial_ripple = sin(radius * 29.0 - TIME * 6.0) * fracture_strength * 0.012;
	warped_uv += normalize(offset + vec2(0.0001)) * radial_ripple;
	warped_uv += shard_shift + glitch_shift;
	warped_uv = clamp(warped_uv, vec2(0.0), vec2(1.0));

	vec2 split_offset = normalize(offset + vec2(0.0001)) * rgb_split_strength;
	float red_channel = texture(screen_texture, clamp(warped_uv + split_offset, vec2(0.0), vec2(1.0))).r;
	float green_channel = texture(screen_texture, warped_uv).g;
	float blue_channel = texture(screen_texture, clamp(warped_uv - split_offset, vec2(0.0), vec2(1.0))).b;
	vec3 scene_color = vec3(red_channel, green_channel, blue_channel);

	float vortex_edge = 0.018 + fracture_strength * 0.028;
	float vortex_mask = 1.0 - smoothstep(
		max(vortex_progress - vortex_edge, 0.0),
		vortex_progress + vortex_edge,
		radius
	);
	vortex_mask *= smoothstep(0.04, 0.28, vortex_progress);
	scene_color = mix(scene_color, vec3(0.001, 0.003, 0.008), vortex_mask);

	float glitch_flash = glitch_line * (0.25 + 0.75 * glitch_noise);
	scene_color += vec3(0.22, 0.34, 0.48) * glitch_flash * 0.32;
	scene_color = mix(scene_color, vec3(0.001, 0.003, 0.008), fade_alpha);
	float vortex_glow = exp(-radius * 9.0) * fracture_strength * (1.0 - fade_alpha);
	scene_color += vec3(0.10, 0.33, 0.38) * vortex_glow;

	COLOR = vec4(scene_color, 1.0);
}
