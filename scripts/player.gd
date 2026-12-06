
extends CharacterBody2D

const WALK_SPEED := 190.0
const ISLAND_CENTER := Vector2(0.0, 102.0)
const ISLAND_RADIUS := Vector2(330.0, 106.0)
const LEGACY_ISLAND_EXTENSION_CENTER := Vector2(-550.0, 100.0)
const LEGACY_ISLAND_EXTENSION_RADIUS := Vector2(115.0, 64.0)
const LEGACY_ISLAND_EXTENSION_BRIDGE := Rect2(-474.0, 82.0, 162.0, 36.0)
const ORIGIN_EXPANSION_CENTER := Vector2(605.0, 100.0)
const ORIGIN_EXPANSION_RADIUS := Vector2(138.0, 66.0)
const ORIGIN_EXPANSION_BRIDGE := Rect2(385.0, 79.0, 126.0, 38.0)
const JUMP_DURATION := 0.5
const JUMP_HEIGHT := 52.0
const LANDING_SQUASH_DURATION := 0.12

var facing := 1.0
var animation_time := 0.0
var jump_elapsed := 0.0
var landing_timer := 0.0
var footstep_timer := 0.0
var is_jumping := false
var space_was_pressed := false

@onready var session_state: Node = get_node_or_null("../SessionState")
@onready var world: Node2D = get_node_or_null("../World") as Node2D
@onready var touch_controls: CanvasLayer = get_node_or_null("../TouchControls") as CanvasLayer


func restore_saved_position(
	saved_position: Vector2,
	island_expanded: bool,
	extension_installed: bool = false
) -> void:
	if is_instance_valid(world) and world.has_method("clamp_walkable_position"):
		position = world.call("clamp_walkable_position", saved_position)
	elif is_position_on_island(saved_position, island_expanded, extension_installed, 0.9):
		position = saved_position
	else:
		var allowed_radius := ISLAND_RADIUS
		if island_expanded:
			allowed_radius = Vector2(410.0, 120.0)
		var island_point := (saved_position - ISLAND_CENTER) / allowed_radius
		if island_point.length_squared() > 0.9:
			island_point = island_point.normalized() * sqrt(0.9)
		position = ISLAND_CENTER + island_point * allowed_radius
	velocity = Vector2.ZERO
	var camera := get_node_or_null("Camera2D") as Camera2D
	if is_instance_valid(camera):
		camera.reset_smoothing()


func _physics_process(delta: float) -> void:
	var space_pressed := Input.is_key_pressed(KEY_SPACE) or Input.is_action_pressed("jump")
	if space_pressed and not space_was_pressed and not is_jumping:
		is_jumping = true
		jump_elapsed = 0.0
		landing_timer = 0.0
		AudioManager.play_sfx(&"jump", -18.0)
	space_was_pressed = space_pressed

	if is_jumping:
		jump_elapsed += delta
		if jump_elapsed >= JUMP_DURATION:
			jump_elapsed = JUMP_DURATION
			is_jumping = false
			landing_timer = LANDING_SQUASH_DURATION
			AudioManager.play_sfx(&"landing", -20.0)
	elif landing_timer > 0.0:
		landing_timer = maxf(landing_timer - delta, 0.0)

	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if Input.is_key_pressed(KEY_A):
		direction.x -= 1.0
	if Input.is_key_pressed(KEY_D):
		direction.x += 1.0
	if Input.is_key_pressed(KEY_W):
		direction.y -= 1.0
	if Input.is_key_pressed(KEY_S):
		direction.y += 1.0
	if is_instance_valid(touch_controls) and touch_controls.has_method("get_movement_vector"):
		direction += touch_controls.call("get_movement_vector")

	if direction.length() > 1.0:
		direction = direction.normalized()
	velocity = direction * WALK_SPEED
	if not is_zero_approx(direction.x):
		facing = signf(direction.x)

	if direction.length_squared() > 0.0:
		animation_time += delta * 11.0
	else:
		animation_time += delta * 2.0

	var previous_position := position
	move_and_slide()
	if is_instance_valid(world) and world.has_method("is_position_walkable"):
		if not bool(world.call("is_position_walkable", position)):
			var slide_x := Vector2(position.x, previous_position.y)
			var slide_y := Vector2(previous_position.x, position.y)
			if bool(world.call("is_position_walkable", slide_x)):
				position = slide_x
			elif bool(world.call("is_position_walkable", slide_y)):
				position = slide_y
			else:
				position = previous_position
				velocity = Vector2.ZERO
	else:
		var core_restored := (
			is_instance_valid(session_state)
			and bool(session_state.get("origin_core_restored"))
		)
		var extension_installed := (
			is_instance_valid(session_state)
			and bool(session_state.get("island_extension_installed"))
		)
		if not is_position_on_island(position, core_restored, extension_installed, 0.94):
			position = previous_position
			velocity = Vector2.ZERO

	var moved := position.distance_squared_to(previous_position) > 0.25
	if moved and not is_jumping and landing_timer <= 0.0:
		footstep_timer -= delta
		if footstep_timer <= 0.0:
			AudioManager.play_sfx(&"footstep", -24.0, randf_range(0.94, 1.06))
			footstep_timer = 0.38
	else:
		footstep_timer = 0.0

	queue_redraw()


func is_position_on_island(
	candidate_position: Vector2,
	island_expanded: bool,
	extension_installed: bool,
	maximum_radius_squared: float = 0.94
) -> bool:
	var allowed_radius := ISLAND_RADIUS
	if island_expanded:
		allowed_radius = Vector2(410.0, 120.0)
	var island_point := (candidate_position - ISLAND_CENTER) / allowed_radius
	if island_point.length_squared() <= maximum_radius_squared:
		return true
	var origin_expansion_created := (
		is_instance_valid(session_state)
		and bool(session_state.get("origin_expansion_created"))
	)
	if not extension_installed:
		if not origin_expansion_created:
			return false
	else:
		if LEGACY_ISLAND_EXTENSION_BRIDGE.has_point(candidate_position):
			return true
		var legacy_extension_point := (
			(candidate_position - LEGACY_ISLAND_EXTENSION_CENTER) / LEGACY_ISLAND_EXTENSION_RADIUS
		)
		if legacy_extension_point.length_squared() <= maximum_radius_squared:
			return true

	if not origin_expansion_created:
		return false
	if ORIGIN_EXPANSION_BRIDGE.has_point(candidate_position):
		return true
	var expansion_point := (
		(candidate_position - ORIGIN_EXPANSION_CENTER) / ORIGIN_EXPANSION_RADIUS
	)
	return expansion_point.length_squared() <= maximum_radius_squared


func _draw() -> void:
	var jump_progress := clampf(jump_elapsed / JUMP_DURATION, 0.0, 1.0) if is_jumping else 0.0
	var jump_amount := 0.5 - 0.5 * cos(TAU * jump_progress)
	var jump_height := JUMP_HEIGHT * jump_amount
	var shadow_scale := 1.0 - jump_amount * 0.35
	var shadow_alpha := 0.42 - jump_amount * 0.18
	draw_filled_oval(
		Vector2.ZERO,
		Vector2(14.0 * shadow_scale, 5.0 * shadow_scale),
		Color(0.008, 0.022, 0.025, shadow_alpha)
	)

	var walking := velocity.length_squared() > 1.0
	var body_bob := -absf(sin(animation_time)) * 2.0 if walking else sin(animation_time) * 0.85
	var body_tilt := sin(animation_time) * 0.025 if walking else sin(animation_time * 0.7) * 0.012
	var breathing := sin(animation_time * 0.55) * 0.004
	var body_scale := Vector2(
		1.0 - jump_amount * 0.04 - breathing,
		1.0 + jump_amount * 0.07 + breathing
	)
	if landing_timer > 0.0:
		var landing_progress := landing_timer / LANDING_SQUASH_DURATION
		body_scale.y -= 0.1 * sin(landing_progress * PI)
	draw_set_transform(Vector2(0.0, body_bob - jump_height), body_tilt, body_scale)

	var leg_swing := sin(animation_time) * 3.2 if walking else sin(animation_time * 0.7) * 0.35
	draw_cape(walking)
	draw_legs(leg_swing)
	draw_satchel()
	draw_tunic()
	draw_hood()
	draw_adventurer_details()

	draw_set_transform(Vector2.ZERO, 0.0)


func draw_cape(walking: bool) -> void:
	var flutter := sin(animation_time * (1.8 if walking else 0.9)) * (2.0 if walking else 1.0)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-6.0, -32.0), Vector2(3.0, -33.0), Vector2(9.0, -28.0),
			Vector2(11.0 + flutter, -16.0), Vector2(3.0, -19.0),
			Vector2(-5.0, -12.0), Vector2(-9.0, -24.0)
		]),
		Color(0.10, 0.24, 0.25)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-6.0, -27.0), Vector2(1.0, -29.0), Vector2(6.0, -25.0),
			Vector2(8.0 + flutter * 0.7, -19.0), Vector2(2.0, -21.0),
			Vector2(-4.0, -16.0)
		]),
		Color(0.16, 0.34, 0.34)
	)
	draw_line(Vector2(-6.0, -22.0), Vector2(-3.0, -16.0), Color(0.64, 0.55, 0.37, 0.8), 1.0)


func draw_legs(leg_swing: float) -> void:
	draw_line(Vector2(-4.0, -14.0), Vector2(-4.0 - leg_swing, -5.0), Color(0.20, 0.22, 0.22), 4.0)
	draw_line(Vector2(4.0, -14.0), Vector2(4.0 + leg_swing, -5.0), Color(0.20, 0.22, 0.22), 4.0)
	draw_line(Vector2(-4.0 - leg_swing, -5.0), Vector2(-2.0 - leg_swing, -3.2), Color(0.34, 0.23, 0.17), 3.5)
	draw_line(Vector2(4.0 + leg_swing, -5.0), Vector2(6.0 + leg_swing, -3.2), Color(0.34, 0.23, 0.17), 3.5)
	draw_line(Vector2(-4.0, -14.0), Vector2(-4.0 - leg_swing, -7.0), Color(0.47, 0.39, 0.30), 1.0)
	draw_line(Vector2(4.0, -14.0), Vector2(4.0 + leg_swing, -7.0), Color(0.47, 0.39, 0.30), 1.0)


func draw_satchel() -> void:
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(5.0, -24.0), Vector2(10.0, -23.0), Vector2(12.0, -17.0),
			Vector2(10.0, -13.0), Vector2(5.0, -14.0), Vector2(4.0, -19.0)
		]),
		Color(0.34, 0.23, 0.16)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(5.0, -21.0), Vector2(10.0, -21.0), Vector2(11.0, -17.0),
			Vector2(6.0, -16.0)
		]),
		Color(0.57, 0.39, 0.25)
	)
	draw_line(Vector2(5.0, -22.0), Vector2(9.0, -24.0), Color(0.73, 0.59, 0.38), 1.2)
	draw_circle(Vector2(8.0, -18.0), 0.9, Color(0.88, 0.74, 0.48))


func draw_tunic() -> void:
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-7.0, -32.0), Vector2(-3.0, -35.0), Vector2(4.0, -34.0),
			Vector2(8.0, -30.0), Vector2(9.0, -19.0), Vector2(7.0, -13.0),
			Vector2(-6.0, -13.0), Vector2(-9.0, -18.0), Vector2(-8.0, -27.0)
		]),
		Color(0.73, 0.66, 0.52)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-6.0, -30.0), Vector2(-2.0, -33.0), Vector2(4.0, -32.0),
			Vector2(6.0, -19.0), Vector2(4.0, -15.0), Vector2(-5.0, -15.0),
			Vector2(-7.0, -19.0)
		]),
		Color(0.16, 0.34, 0.34)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-6.0, -30.0), Vector2(-2.0, -33.0), Vector2(-1.0, -16.0),
			Vector2(-5.0, -15.0), Vector2(-7.0, -19.0)
		]),
		Color(0.21, 0.41, 0.39)
	)
	draw_line(Vector2(-6.0, -14.0), Vector2(6.0, -14.0), Color(0.85, 0.76, 0.57), 1.2)


func draw_hood() -> void:
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-9.0, -32.0), Vector2(-11.0, -40.0), Vector2(-10.0, -48.0),
			Vector2(-6.0, -53.0), Vector2(0.0, -55.0), Vector2(7.0, -52.0),
			Vector2(10.0, -46.0), Vector2(10.0, -38.0), Vector2(7.0, -32.0),
			Vector2(2.0, -29.0), Vector2(-6.0, -30.0)
		]),
		Color(0.13, 0.29, 0.29)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-7.0, -41.0), Vector2(-6.0, -47.0), Vector2(-2.0, -51.0),
			Vector2(4.0, -50.0), Vector2(7.0, -45.0), Vector2(6.0, -38.0),
			Vector2(2.0, -34.0), Vector2(-4.0, -36.0)
		]),
		Color(0.075, 0.14, 0.15)
	)
	draw_filled_oval(Vector2(0.0, -41.5), Vector2(5.0, 6.3), Color(0.82, 0.67, 0.51))
	draw_filled_oval(Vector2(-1.0, -43.0), Vector2(3.0, 3.0), Color(0.91, 0.76, 0.59))
	draw_line(Vector2(-6.0, -46.0), Vector2(-3.0, -50.0), Color(0.40, 0.54, 0.47), 1.3)
	draw_line(Vector2(4.0, -50.0), Vector2(8.0, -45.0), Color(0.075, 0.14, 0.15), 2.0)
	draw_circle(Vector2(facing * 2.0, -42.0), 0.9, Color(0.12, 0.12, 0.11))
	draw_circle(Vector2(facing * 2.0 + 0.25, -42.25), 0.25, Color(0.94, 0.88, 0.72))


func draw_adventurer_details() -> void:
	var scarf_sway := sin(animation_time * 1.5) * 1.2
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-7.0, -33.0), Vector2(-3.0, -36.0), Vector2(5.0, -34.0),
			Vector2(8.0, -31.0), Vector2(4.0, -28.0), Vector2(-4.0, -29.0)
		]),
		Color(0.57, 0.34, 0.23)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(3.0, -31.0), Vector2(7.0, -32.0), Vector2(11.0, -29.0),
			Vector2(14.0 + scarf_sway, -25.0), Vector2(10.0 + scarf_sway, -26.0),
			Vector2(6.0, -28.0)
		]),
		Color(0.64, 0.39, 0.27)
	)
	draw_line(Vector2(-5.0, -28.0), Vector2(5.0, -24.0), Color(0.63, 0.51, 0.35), 1.5)
	draw_line(Vector2(5.0, -24.0), Vector2(7.0, -15.0), Color(0.45, 0.31, 0.22), 1.5)
	draw_line(Vector2(-7.0, -18.0), Vector2(7.0, -18.0), Color(0.45, 0.31, 0.22), 2.0)
	draw_rect(Rect2(-1.0, -19.0, 3.0, 2.5), Color(0.78, 0.65, 0.41))
	draw_circle(Vector2(-7.0, -26.0), 1.4, Color(0.84, 0.72, 0.52))
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(0.0, -28.0), Vector2(2.0, -25.0), Vector2(0.0, -22.0),
			Vector2(-2.0, -25.0)
		]),
		Color(0.84, 0.72, 0.49, 0.84)
	)


func draw_filled_oval(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for index in range(25):
		var angle := TAU * float(index) / 24.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)
