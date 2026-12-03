extends Node2D

const INTERACTION_RADIUS := 66.0

var elapsed := 0.0
var base_position := Vector2.ZERO
var reaction_strength := 0.0
var last_dialogue_line_index := -1
var whisper_played_this_visit := false
var release_progress := 0.0
var release_animation_elapsed := 0.0
var release_animation_active := false
var release_animation_played := false
var player: CharacterBody2D

@onready var world: Node2D = get_parent().get_node_or_null("World") as Node2D
@onready var session_state: Node = get_parent().get_node_or_null("SessionState")


func _ready() -> void:
	base_position = position
	add_to_group("world_interactables")
	var candidate := get_parent().get_node_or_null("Player")
	if candidate is CharacterBody2D:
		player = candidate
	else:
		push_error("The bound stranger requires a CharacterBody2D named 'Player'.")
	call_deferred("sync_saved_release_state")


func _process(delta: float) -> void:
	elapsed += delta
	if release_animation_active:
		release_animation_elapsed += delta
		release_progress = clampf(release_animation_elapsed / 1.4, 0.0, 1.0)
		if release_progress >= 1.0:
			release_animation_active = false

	var guardian_dialogue_active := (
		is_instance_valid(world)
		and bool(world.get("guardian_dialogue_active"))
	)
	if guardian_dialogue_active:
		var line_index := int(world.get("dialogue_line_index"))
		if line_index != last_dialogue_line_index:
			last_dialogue_line_index = line_index
			reaction_strength = 1.0
	else:
		last_dialogue_line_index = -1
	reaction_strength = move_toward(reaction_strength, 0.0, delta * 2.4)
	position = base_position + Vector2(
		0.0,
		sin(elapsed * 1.15) * 1.4 * (1.0 - release_progress)
		- reaction_strength * 1.8
		- release_progress * 7.0
	)
	queue_redraw()


func sync_saved_release_state() -> void:
	if is_instance_valid(session_state) and bool(session_state.get("hollow_core_restored")):
		release_progress = 1.0
		release_animation_played = true
		position = base_position + Vector2(0.0, -7.0)


func play_release_animation() -> void:
	if release_animation_played:
		return
	release_animation_played = true
	release_animation_active = true
	release_animation_elapsed = 0.0
	release_progress = 0.0


func interaction_is_available(candidate: CharacterBody2D) -> bool:
	return (
		candidate == player
		and is_instance_valid(candidate)
		and candidate.is_physics_processing()
		and is_instance_valid(world)
		and int(world.get("dialogue_stage")) == -1
		and candidate.global_position.distance_to(global_position) <= INTERACTION_RADIUS
	)


func interaction_position() -> Vector2:
	return global_position


func interaction_prompt_text() -> String:
	return (
		"E — Speak to the Guardian"
		if bool(session_state.get("hollow_core_restored"))
		else "E — Speak to the Trapped Guardian"
	)


func interaction_target_changed(is_selected: bool) -> void:
	if not is_selected or whisper_played_this_visit:
		return
	whisper_played_this_visit = true
	AudioManager.play_sfx(&"auren_emerge", -30.0, 0.82)


func perform_interaction(candidate: CharacterBody2D) -> void:
	if candidate != player or not interaction_is_available(candidate):
		return
	world.call("begin_bound_stranger_dialogue")


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(elapsed * 1.35)
	var binding_alpha := (0.20 + pulse * 0.10 + reaction_strength * 0.18) * (1.0 - release_progress)
	var blink := fposmod(elapsed + 0.4, 5.2) > 5.0

	draw_circle(
		Vector2(0.0, -25.0),
		33.0 + pulse * 4.0 + reaction_strength * 4.0,
		Color(0.28, 0.82, 0.66, 0.055 + pulse * 0.045 + reaction_strength * 0.025)
	)
	draw_oval(Vector2(0.0, 4.0), Vector2(18.0, 6.0), Color(0.004, 0.015, 0.021, 0.48))

	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-10.0, -35.0), Vector2(-14.0, -29.0), Vector2(-12.0, -12.0),
			Vector2(-6.0, -8.0), Vector2(7.0, -9.0), Vector2(13.0, -17.0),
			Vector2(11.0, -32.0), Vector2(5.0, -38.0)
		]),
		Color(0.055, 0.13, 0.15, 0.98)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-9.0, -31.0), Vector2(-5.0, -35.0), Vector2(3.0, -35.0),
			Vector2(8.0, -30.0), Vector2(7.0, -20.0), Vector2(-7.0, -19.0)
		]),
		Color(0.18, 0.36, 0.34, 0.95)
	)
	draw_line(Vector2(-5.0, -10.0), Vector2(-7.0, 1.0), Color(0.12, 0.20, 0.21), 4.0)
	draw_line(Vector2(5.0, -10.0), Vector2(8.0, 1.0), Color(0.12, 0.20, 0.21), 4.0)
	draw_line(Vector2(-12.0, -28.0), Vector2(-21.0, -17.0), Color(0.16, 0.28, 0.26), 4.0)
	draw_line(Vector2(11.0, -28.0), Vector2(20.0, -18.0), Color(0.16, 0.28, 0.26), 4.0)

	draw_oval(Vector2(0.0, -43.0), Vector2(8.5, 10.0), Color(0.64, 0.60, 0.48, 0.96))
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-10.0, -48.0), Vector2(-7.0, -57.0), Vector2(1.0, -60.0),
			Vector2(9.0, -54.0), Vector2(10.0, -45.0), Vector2(5.0, -48.0),
			Vector2(-3.0, -49.0)
		]),
		Color(0.10, 0.24, 0.25, 0.98)
	)
	draw_line(Vector2(-5.0, -43.0), Vector2(5.0, -43.0), Color(0.18, 0.30, 0.28, 0.72), 1.2)
	if blink:
		draw_line(Vector2(-3.0, -44.0), Vector2(3.0, -44.0), Color(0.89, 0.92, 0.73, 0.92), 1.5)
	else:
		draw_circle(Vector2(2.0, -44.0), 1.1, Color(0.91, 0.94, 0.75, 0.96))
	draw_circle(Vector2(0.0, -24.0), 6.0 + pulse * 2.0, Color(0.40, 0.96, 0.73, 0.08 + pulse * 0.12))
	draw_circle(Vector2(0.0, -24.0), 2.0, Color(0.68, 1.0, 0.79, 0.65 + pulse * 0.25))

	draw_polyline(
		PackedVector2Array([
			Vector2(-25.0, -42.0), Vector2(-17.0, -38.0), Vector2(-13.0, -30.0),
			Vector2(-16.0, -22.0), Vector2(-12.0, -14.0), Vector2(-14.0, -7.0)
		]),
		Color(0.34, 0.66, 0.50, 0.9 * (1.0 - release_progress)),
		2.6,
		true
	)
	draw_polyline(
		PackedVector2Array([
			Vector2(25.0, -48.0), Vector2(18.0, -39.0), Vector2(14.0, -31.0),
			Vector2(18.0, -23.0), Vector2(13.0, -14.0), Vector2(16.0, -5.0)
		]),
		Color(0.34, 0.66, 0.50, 0.9 * (1.0 - release_progress)),
		2.6,
		true
	)
	var binding_roots := PackedVector2Array([
		Vector2(-14.0, -31.0), Vector2(-7.0, -25.0), Vector2(1.0, -28.0),
		Vector2(9.0, -23.0), Vector2(15.0, -28.0), Vector2(9.0, -17.0),
		Vector2(1.0, -19.0), Vector2(-8.0, -14.0), Vector2(-15.0, -19.0)
	])
	draw_polyline(
		binding_roots,
		Color(0.035, 0.15, 0.14, 0.96 * (1.0 - release_progress)),
		4.2,
		true
	)
	draw_polyline(
		binding_roots,
		Color(0.55, 0.91, 0.72, binding_alpha),
		1.2 + reaction_strength * 0.5,
		true
	)
	draw_circle(Vector2(0.0, -24.0), 3.2 + reaction_strength, Color(0.78, 0.67, 0.39, 0.55))
	if release_animation_active:
		for particle_index in range(10):
			var angle := TAU * float(particle_index) / 10.0
			var particle_position := Vector2(cos(angle), sin(angle)) * (8.0 + release_progress * 34.0)
			particle_position += Vector2(0.0, -27.0)
			draw_circle(
				particle_position,
				1.2 + (1.0 - release_progress) * 1.5,
				Color(0.68, 1.0, 0.79, 0.82 * (1.0 - release_progress))
			)
func draw_oval(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for index in range(25):
		var angle := TAU * float(index) / 24.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)
