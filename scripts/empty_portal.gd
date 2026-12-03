extends Node2D

const INTERACTION_RADIUS := 52.0
const PROXIMITY_CUE_COOLDOWN_MSEC := 2200
const ACTIVATION_DURATION := 1.7
const PLAYER_PULL_DURATION := 0.42

@export var destination_realm: StringName = &"verdant_hollow"
@export var destination_scene_path: String = "res://scenes/verdant_hollow.tscn"
@export var prompt_text: String = "E — Enter Verdant Hollow"
@export var requires_core_restored: bool = true
@export var use_custom_spawn: bool = false
@export var custom_spawn_position: Vector2 = Vector2.ZERO
@export var idle_energy_level: float = 0.14

var elapsed := 0.0
var last_proximity_cue_msec := -PROXIMITY_CUE_COOLDOWN_MSEC
var proximity_glow := 0.0
var is_selected_target := false
var is_activating := false
var activation_progress := 0.0
var player: CharacterBody2D

@onready var session_state: Node = get_node_or_null("../SessionState")
@onready var portal_particles: CPUParticles2D = get_node_or_null("PortalParticles")


func _ready() -> void:
	add_to_group("world_interactables")
	var candidate := get_parent().get_node_or_null("Player")
	if candidate is CharacterBody2D:
		player = candidate
	else:
		push_error("Portal requires a CharacterBody2D named 'Player' beside it.")

	configure_particles()
	update_portal_visibility()


func configure_particles() -> void:
	if not is_instance_valid(portal_particles):
		return

	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([
		Color(0.86, 0.98, 0.84, 0.95),
		Color(0.32, 0.86, 0.64, 0.48),
		Color(0.18, 0.56, 0.48, 0.0)
	])
	gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	var particle_texture := GradientTexture2D.new()
	particle_texture.width = 16
	particle_texture.height = 16
	particle_texture.fill = GradientTexture2D.FILL_RADIAL
	particle_texture.fill_from = Vector2(0.5, 0.5)
	particle_texture.fill_to = Vector2(0.5, 0.0)
	particle_texture.gradient = gradient
	portal_particles.texture = particle_texture

	var life_ramp := Gradient.new()
	life_ramp.colors = PackedColorArray([
		Color(0.42, 0.92, 0.68, 0.0),
		Color(0.68, 0.96, 0.74, 0.85),
		Color(0.92, 0.84, 0.52, 0.62),
		Color(0.26, 0.76, 0.56, 0.0)
	])
	life_ramp.offsets = PackedFloat32Array([0.0, 0.22, 0.72, 1.0])
	portal_particles.color_ramp = life_ramp


func is_portal_unlocked() -> bool:
	if not requires_core_restored:
		return true
	return is_instance_valid(session_state) and bool(session_state.get("origin_core_restored"))


func update_portal_visibility() -> void:
	var unlocked := is_portal_unlocked()
	if visible != unlocked:
		visible = unlocked
	if is_instance_valid(portal_particles):
		portal_particles.emitting = unlocked


func _process(delta: float) -> void:
	update_portal_visibility()
	if not visible:
		return

	elapsed += delta
	var target_proximity := 1.0 if is_selected_target else 0.0
	proximity_glow = move_toward(proximity_glow, target_proximity, delta * 3.4)
	if is_instance_valid(portal_particles):
		portal_particles.speed_scale = 1.0 + activation_progress * 1.65 + proximity_glow * 0.25
		portal_particles.initial_velocity_max = 30.0 + activation_progress * 34.0
	queue_redraw()


func interaction_is_available(candidate: CharacterBody2D) -> bool:
	return (
		is_portal_unlocked()
		and not is_activating
		and not RealmTransition.is_transition_locked()
		and candidate == player
		and is_instance_valid(player)
		and candidate.is_physics_processing()
		and candidate.global_position.distance_to(global_position) <= INTERACTION_RADIUS
	)


func interaction_prompt_text() -> String:
	return prompt_text


func interaction_target_changed(is_selected: bool) -> void:
	is_selected_target = is_selected
	if not is_selected or is_activating or Input.is_action_just_pressed("interact"):
		return

	var now := Time.get_ticks_msec()
	if now - last_proximity_cue_msec < PROXIMITY_CUE_COOLDOWN_MSEC:
		return

	last_proximity_cue_msec = now
	AudioManager.play_sfx(&"ui_click", -29.0, 0.94)


func interaction_position() -> Vector2:
	return global_position


func perform_interaction(candidate: CharacterBody2D) -> void:
	if (
		candidate != player
		or is_activating
		or RealmTransition.is_transition_locked()
		or not is_portal_unlocked()
	):
		return

	begin_portal_activation()


func begin_portal_activation() -> void:
	is_activating = true
	is_selected_target = false
	activation_progress = 0.0
	var show_arrival_intro := false
	if is_instance_valid(player):
		player.velocity = Vector2.ZERO
		player.set_physics_process(false)

	if is_instance_valid(session_state):
		if destination_realm == RealmTransition.VERDANT_HOLLOW_REALM_ID:
			show_arrival_intro = not bool(session_state.get("verdant_hollow_visited"))
			session_state.call("mark_portal_inspected")
			session_state.call("mark_verdant_hollow_visited")

	if is_instance_valid(portal_particles):
		portal_particles.emitting = true

	var activation_tween := create_tween()
	activation_tween.tween_property(
		self,
		"activation_progress",
		1.0,
		ACTIVATION_DURATION
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	var rising_audio := create_tween().set_parallel(true)
	rising_audio.tween_callback(_play_activation_pulse.bind(-20.0, 0.78)).set_delay(0.04)
	rising_audio.tween_callback(_play_activation_pulse.bind(-18.0, 0.92)).set_delay(0.58)
	rising_audio.tween_callback(_play_activation_pulse.bind(-16.0, 1.08)).set_delay(1.12)
	rising_audio.tween_callback(_play_mid_activation_chime).set_delay(1.42)

	await activation_tween.finished
	if is_instance_valid(player):
		var pull_tween := create_tween()
		pull_tween.tween_property(
			player,
			"global_position",
			global_position + Vector2(0.0, -22.0),
			PLAYER_PULL_DURATION
		).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		await pull_tween.finished

	var transition_pitch := 1.18 if destination_realm == RealmTransition.VERDANT_HOLLOW_REALM_ID else 0.86
	AudioManager.play_sfx(&"core_interact", -21.0, transition_pitch)
	await RealmTransition.begin_realm_transition(
		destination_realm,
		destination_scene_path,
		custom_spawn_position,
		use_custom_spawn,
		session_state,
		show_arrival_intro
	)
	is_activating = false


func _play_activation_pulse(volume_db: float, pitch_scale: float) -> void:
	if not is_inside_tree():
		return
	var pitch := pitch_scale
	if destination_realm != RealmTransition.VERDANT_HOLLOW_REALM_ID:
		pitch = 1.12 - (pitch_scale - 0.78)
	var effect := &"core_pulse" if pitch_scale < 0.9 else &"rune_wrong"
	AudioManager.play_sfx(effect, volume_db, pitch)


func _play_mid_activation_chime() -> void:
	if is_inside_tree():
		if destination_realm == RealmTransition.VERDANT_HOLLOW_REALM_ID:
			AudioManager.play_sfx(&"rune_wrong", -17.0, 1.32)
		else:
			AudioManager.play_sfx(&"core_pulse", -19.0, 0.82)


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(elapsed * (0.9 + activation_progress * 2.8))
	var energy := clampf(idle_energy_level + proximity_glow * 0.16 + activation_progress * 0.85, 0.0, 1.15)
	var rune_lit := clampf(proximity_glow * 0.35 + activation_progress, 0.0, 1.0)
	var glow_alpha := 0.045 + pulse * 0.035 + energy * 0.14

	draw_oval(Vector2(0.0, 9.0), Vector2(62.0, 14.0), Color(0.008, 0.025, 0.03, 0.48))
	draw_oval(Vector2(0.0, 5.0), Vector2(54.0, 12.0), Color(0.075, 0.16, 0.14))
	draw_oval(Vector2(0.0, 1.0), Vector2(46.0, 8.0), Color(0.19, 0.28, 0.21))
	draw_arc(
		Vector2.ZERO,
		43.0 + pulse * 1.5 + activation_progress * 6.0,
		0.0,
		TAU,
		48,
		Color(0.69, 0.62, 0.39, 0.35 + pulse * 0.14 + rune_lit * 0.36).lerp(
			Color(0.50, 0.94, 0.72, 0.78),
			activation_progress * 0.65
		),
		1.2 + activation_progress * 0.8,
		true
	)

	if activation_progress > 0.02:
		var ripple_radius := lerpf(24.0, 86.0, activation_progress)
		var ripple_alpha := (1.0 - activation_progress) * 0.42
		draw_set_transform(Vector2(0.0, 3.0), 0.0, Vector2(1.0, 0.34))
		draw_arc(Vector2.ZERO, ripple_radius, 0.0, TAU, 48, Color(0.45, 0.95, 0.72, ripple_alpha), 2.2, true)
		draw_set_transform(Vector2.ZERO, 0.0)

	var outer_arch := PackedVector2Array([
		Vector2(-50.0, 3.0), Vector2(-49.0, -57.0), Vector2(-45.0, -79.0),
		Vector2(-35.0, -99.0), Vector2(-20.0, -113.0), Vector2(0.0, -120.0),
		Vector2(20.0, -113.0), Vector2(35.0, -99.0), Vector2(45.0, -79.0),
		Vector2(49.0, -57.0), Vector2(50.0, 3.0)
	])
	draw_colored_polygon(outer_arch, Color(0.075, 0.15, 0.15))
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-47.0, -58.0), Vector2(-44.0, -80.0), Vector2(-34.0, -99.0),
			Vector2(-19.0, -112.0), Vector2(-4.0, -117.0), Vector2(-8.0, -108.0),
			Vector2(-25.0, -92.0), Vector2(-34.0, -74.0), Vector2(-37.0, -56.0),
			Vector2(-37.0, 0.0), Vector2(-46.0, 0.0)
		]),
		Color(0.22, 0.30, 0.25)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(12.0, -111.0), Vector2(24.0, -107.0), Vector2(37.0, -90.0),
			Vector2(45.0, -72.0), Vector2(46.0, -54.0), Vector2(39.0, -54.0),
			Vector2(35.0, -77.0), Vector2(25.0, -94.0), Vector2(13.0, -103.0)
		]),
		Color(0.035, 0.085, 0.095)
	)

	var empty_opening := PackedVector2Array([
		Vector2(-29.0, 2.0), Vector2(-29.0, -57.0), Vector2(-25.0, -77.0),
		Vector2(-15.0, -93.0), Vector2(0.0, -101.0), Vector2(15.0, -93.0),
		Vector2(25.0, -77.0), Vector2(29.0, -57.0), Vector2(29.0, 2.0)
	])
	draw_colored_polygon(empty_opening, Color(0.006, 0.018, 0.032, 0.98))
	draw_portal_energy(energy, pulse)

	draw_polyline(
		PackedVector2Array([
			Vector2(-37.0, -4.0), Vector2(-37.0, -57.0), Vector2(-34.0, -76.0),
			Vector2(-25.0, -94.0), Vector2(-12.0, -106.0), Vector2(0.0, -111.0),
			Vector2(12.0, -106.0), Vector2(25.0, -94.0), Vector2(34.0, -76.0),
			Vector2(37.0, -57.0), Vector2(37.0, -4.0)
		]),
		Color(0.28, 0.52, 0.39, glow_alpha).lerp(Color(0.56, 0.96, 0.74, 0.85), rune_lit),
		1.4 + rune_lit * 1.1
	)
	draw_arc(
		Vector2(0.0, -57.0),
		47.0,
		PI,
		TAU,
		48,
		Color(0.35, 0.70, 0.53, glow_alpha * 1.4).lerp(Color(0.75, 0.95, 0.68, 0.72), rune_lit),
		1.4 + rune_lit * 0.9,
		true
	)

	draw_stone_details(rune_lit, pulse)
	draw_ambient_motes(pulse, energy)


func draw_portal_energy(energy: float, pulse: float) -> void:
	if energy <= 0.01:
		return

	var portal_center := Vector2(0.0, -49.0)
	var veil_color := Color(0.04, 0.28, 0.25, 0.25 + energy * 0.52)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-28.0, 1.0), Vector2(-28.0, -56.0), Vector2(-24.0, -76.0),
			Vector2(-14.0, -92.0), Vector2(0.0, -99.0), Vector2(14.0, -92.0),
			Vector2(24.0, -76.0), Vector2(28.0, -56.0), Vector2(28.0, 1.0)
		]),
		veil_color
	)

	draw_circle(
		portal_center,
		26.0 + pulse * 4.0 + activation_progress * 10.0,
		Color(0.14, 0.68, 0.52, 0.08 + energy * 0.28)
	)
	draw_circle(
		portal_center,
		16.0 + pulse * 2.5 + activation_progress * 6.0,
		Color(0.38, 0.92, 0.69, 0.08 + energy * 0.34)
	)
	draw_circle(
		portal_center,
		6.0 + activation_progress * 7.5,
		Color(0.88, 0.94, 0.68, energy * 0.42)
	)

	for ring_index in range(3):
		var ring_phase := elapsed * (1.2 + float(ring_index) * 0.35 + activation_progress * 1.8) + float(ring_index) * 2.1
		var rx := (10.0 + float(ring_index) * 6.0) * (0.86 + 0.14 * sin(ring_phase))
		var ry := (18.0 + float(ring_index) * 10.0) * (0.9 + 0.1 * cos(ring_phase))
		var ring_alpha := (0.14 + energy * 0.42) * (1.0 - float(ring_index) * 0.22)
		var ring_points := PackedVector2Array()
		for step in range(25):
			var angle := TAU * float(step) / 24.0 + ring_phase * 0.25
			ring_points.append(portal_center + Vector2(cos(angle) * rx, sin(angle) * ry))
		var ring_color := Color(0.35, 0.88, 0.66, ring_alpha) if ring_index != 1 else Color(0.84, 0.82, 0.49, ring_alpha)
		draw_polyline(ring_points, ring_color, 1.1 + activation_progress * 0.9)

	var ribbon_alpha := 0.12 + energy * 0.42
	for strand: float in [-1.0, 0.0, 1.0]:
		var sway := sin(elapsed * 2.4 + strand * 1.7) * (3.0 + activation_progress * 4.0)
		var base_x := strand * 9.0
		draw_polyline(
			PackedVector2Array([
				Vector2(base_x, 0.0),
				Vector2(base_x + sway * 0.5, -34.0),
				Vector2(base_x - sway * 0.4, -66.0),
				Vector2(base_x * 0.35, -94.0)
			]),
			Color(0.60, 0.96, 0.75, ribbon_alpha),
			1.1 + activation_progress * 0.8
		)


func draw_stone_details(rune_lit: float, pulse: float) -> void:
	var dim_rune := Color(0.70, 0.66, 0.43, 0.75)
	var bright_rune := Color(0.84, 0.98, 0.72, 0.98)
	var rune_color := dim_rune.lerp(bright_rune, rune_lit)
	var gold_rune := Color(0.74, 0.66, 0.43, 0.84).lerp(Color(0.98, 0.88, 0.52, 1.0), rune_lit)
	var rune_width := 1.1 + rune_lit * 0.9

	draw_line(Vector2(-47.0, -19.0), Vector2(-37.0, -19.0), Color(0.42, 0.48, 0.37, 0.65), 1.0)
	draw_line(Vector2(37.0, -19.0), Vector2(47.0, -19.0), Color(0.23, 0.30, 0.27, 0.75), 1.0)
	draw_line(Vector2(-48.0, -53.0), Vector2(-37.0, -53.0), Color(0.43, 0.48, 0.36, 0.62), 1.0)
	draw_line(Vector2(37.0, -53.0), Vector2(48.0, -53.0), Color(0.22, 0.29, 0.27, 0.72), 1.0)
	draw_line(Vector2(-28.0, -98.0), Vector2(-21.0, -106.0), gold_rune, 1.2 + rune_lit * 0.8)
	draw_line(Vector2(21.0, -106.0), Vector2(28.0, -98.0), gold_rune, 1.2 + rune_lit * 0.8)

	if rune_lit > 0.04:
		draw_circle(Vector2(-24.5, -102.0), 6.0 + pulse * 2.0, Color(0.44, 0.92, 0.68, rune_lit * 0.24))
		draw_circle(Vector2(24.5, -102.0), 6.0 + pulse * 2.0, Color(0.44, 0.92, 0.68, rune_lit * 0.24))
		draw_circle(Vector2(0.0, -116.0), 8.5 + pulse * 2.5, Color(0.95, 0.85, 0.52, rune_lit * 0.30))

	for side: float in [-1.0, 1.0]:
		var glyph_center := Vector2(side * 42.0, -37.0)
		if rune_lit > 0.04:
			draw_circle(glyph_center, 7.0 + pulse * 2.0, Color(0.42, 0.92, 0.68, rune_lit * 0.26))
		draw_line(
			glyph_center + Vector2(0.0, -4.0),
			glyph_center + Vector2(0.0, 4.0),
			rune_color,
			rune_width
		)
		draw_line(
			glyph_center + Vector2(-2.5, 0.0),
			glyph_center + Vector2(2.5, 0.0),
			rune_color,
			rune_width
		)

		var upper_glyph := Vector2(side * 40.0, -70.0)
		if rune_lit > 0.04:
			draw_circle(upper_glyph, 5.5, Color(0.42, 0.92, 0.68, rune_lit * 0.22))
			draw_line(upper_glyph + Vector2(-2.0, -2.5), upper_glyph + Vector2(2.0, 2.5), rune_color, rune_width)
			draw_line(upper_glyph + Vector2(2.0, -2.5), upper_glyph + Vector2(-2.0, 2.5), rune_color, rune_width)

	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-3.0, -116.0), Vector2(0.0, -121.0), Vector2(3.0, -116.0),
			Vector2(0.0, -111.0)
		]),
		gold_rune
	)
	draw_line(Vector2(-43.0, -77.0), Vector2(-35.0, -74.0), Color(0.49, 0.53, 0.41, 0.52), 1.0)
	draw_line(Vector2(-39.0, -91.0), Vector2(-32.0, -87.0), Color(0.49, 0.53, 0.41, 0.48), 1.0)
	draw_line(Vector2(-29.0, -104.0), Vector2(-23.0, -99.0), Color(0.49, 0.53, 0.41, 0.44), 1.0)
	draw_line(Vector2(43.0, -77.0), Vector2(35.0, -74.0), Color(0.25, 0.32, 0.29, 0.52), 1.0)
	draw_line(Vector2(39.0, -91.0), Vector2(32.0, -87.0), Color(0.25, 0.32, 0.29, 0.48), 1.0)
	draw_line(Vector2(29.0, -104.0), Vector2(23.0, -99.0), Color(0.25, 0.32, 0.29, 0.44), 1.0)
	draw_arc(Vector2(0.0, 5.0), 34.0, PI * 0.12, PI * 0.88, 24, Color(0.69, 0.62, 0.39, 0.42 + rune_lit * 0.35), 1.0 + rune_lit * 0.6, true)
	draw_line(Vector2(-51.0, 1.0), Vector2(-39.0, -2.0), Color(0.53, 0.58, 0.43, 0.8), 1.3)
	draw_line(Vector2(39.0, -2.0), Vector2(51.0, 1.0), Color(0.31, 0.38, 0.30, 0.8), 1.3)


func draw_ambient_motes(pulse: float, energy: float) -> void:
	var mote_count := 4 + roundi(activation_progress * 6.0)
	for index in range(mote_count):
		var phase := elapsed * (0.38 + activation_progress * 1.15) + float(index) * TAU / float(mote_count)
		var orbit_scale := 1.0 - activation_progress * 0.32
		var mote_position := Vector2(
			cos(phase) * 58.0 * orbit_scale,
			-59.0 + sin(phase) * 53.0 * orbit_scale
		)
		var alpha := 0.28 + pulse * 0.24 + energy * 0.28
		draw_circle(mote_position, 3.0 + activation_progress * 1.5, Color(0.18, 0.72, 0.55, alpha * 0.22))
		draw_circle(mote_position, 1.1 + activation_progress * 0.5, Color(0.71, 0.84, 0.58, clampf(alpha, 0.0, 1.0)))


func draw_oval(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for index in range(33):
		var angle := TAU * float(index) / 32.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)
