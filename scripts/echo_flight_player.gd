extends CharacterBody2D

const FLIGHT_SPEED := 220.0
const FLIGHT_ACCELERATION := 1000.0
const MIN_HEIGHT := 82.0
const MAX_HEIGHT := 638.0

@export var max_flight_x := 7050.0

var animation_time := 0.0
var speed_multiplier := 1.0
var hit_flash_timer := 0.0


func _ready() -> void:
	add_to_group("echo_flight_player")
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	animation_time += delta
	hit_flash_timer = maxf(hit_flash_timer - delta, 0.0)

	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if Input.is_key_pressed(KEY_A):
		direction.x -= 1.0
	if Input.is_key_pressed(KEY_D):
		direction.x += 1.0
	if Input.is_key_pressed(KEY_W):
		direction.y -= 1.0
	if Input.is_key_pressed(KEY_S):
		direction.y += 1.0
	var touch_controls := get_tree().get_first_node_in_group("touch_controls")
	if is_instance_valid(touch_controls) and touch_controls.has_method("get_movement_vector"):
		direction += touch_controls.call("get_movement_vector")
	if direction.length() > 1.0:
		direction = direction.normalized()

	var target_velocity := direction * FLIGHT_SPEED * speed_multiplier
	velocity = velocity.move_toward(target_velocity, FLIGHT_ACCELERATION * delta)
	move_and_slide()
	position.x = clampf(position.x, 120.0, max_flight_x)
	position.y = clampf(position.y, MIN_HEIGHT, MAX_HEIGHT)

	for collision_index in range(get_slide_collision_count()):
		var collider: Object = get_slide_collision(collision_index).get_collider()
		if is_instance_valid(collider) and collider.is_in_group("echo_flight_obstacles"):
			get_parent().get_parent().call("on_obstacle_hit")

	queue_redraw()


func prepare_for_flight() -> void:
	velocity = Vector2.ZERO
	speed_multiplier = 1.0
	hit_flash_timer = 0.0
	animation_time = 0.0
	position = Vector2(160.0, 360.0)


func apply_obstacle_hit() -> void:
	speed_multiplier = 0.42
	hit_flash_timer = 0.55
	velocity *= 0.35


func restore_flight_speed() -> void:
	speed_multiplier = 1.0


func _draw() -> void:
	var bob := sin(animation_time * 2.8) * 1.4
	var tilt := clampf(velocity.y / FLIGHT_SPEED, -1.0, 1.0) * 0.09
	var hurt_color := Color(1.0, 0.48, 0.35, 0.75) if hit_flash_timer > 0.0 else Color(0.45, 0.88, 0.76, 0.12)
	draw_circle(Vector2.ZERO, 29.0, Color(0.16, 0.71, 0.66, 0.045))
	draw_set_transform(Vector2(0.0, bob), tilt)

	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-5.0, -6.0), Vector2(-24.0, -19.0), Vector2(-34.0, -16.0),
			Vector2(-20.0, -5.0), Vector2(-31.0, 4.0), Vector2(-15.0, 2.0)
		]),
		Color(0.65, 0.42, 0.29)
	)
	draw_line(Vector2(-27.0, -15.0), Vector2(-15.0, -8.0), Color(0.94, 0.75, 0.48, 0.85), 1.4)

	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-9.0, -5.0), Vector2(-2.0, -21.0), Vector2(10.0, -18.0),
			Vector2(18.0, -9.0), Vector2(3.0, -7.0), Vector2(-2.0, 5.0)
		]),
		Color(0.14, 0.38, 0.38)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-3.0, -19.0), Vector2(8.0, -34.0), Vector2(24.0, -30.0),
			Vector2(30.0, -21.0), Vector2(21.0, -17.0), Vector2(8.0, -20.0)
		]),
		Color(0.19, 0.45, 0.42)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-6.0, -10.0), Vector2(-7.0, -1.0), Vector2(8.0, 7.0),
			Vector2(19.0, 4.0), Vector2(17.0, -8.0), Vector2(7.0, -15.0)
		]),
		Color(0.72, 0.66, 0.52)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(4.0, -11.0), Vector2(11.0, -12.0), Vector2(19.0, -6.0),
			Vector2(18.0, 1.0), Vector2(9.0, 4.0), Vector2(4.0, -2.0)
		]),
		Color(0.18, 0.28, 0.29)
	)
	draw_circle(Vector2(16.0, -4.0), 1.3, Color(0.95, 0.83, 0.61))
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(3.0, -9.0), Vector2(5.0, -21.0), Vector2(13.0, -27.0),
			Vector2(22.0, -24.0), Vector2(25.0, -16.0), Vector2(18.0, -10.0),
			Vector2(9.0, -8.0)
		]),
		Color(0.11, 0.30, 0.31)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(8.0, -18.0), Vector2(11.0, -24.0), Vector2(18.0, -25.0),
			Vector2(22.0, -20.0), Vector2(19.0, -14.0), Vector2(12.0, -13.0)
		]),
		Color(0.80, 0.66, 0.50)
	)
	draw_line(Vector2(-7.0, -5.0), Vector2(-14.0, -13.0), hurt_color, 2.0)
	draw_line(Vector2(-8.0, 0.0), Vector2(-17.0, 5.0), hurt_color, 1.5)
	draw_circle(Vector2(20.0, -20.0), 1.0, Color(0.11, 0.12, 0.12))
	draw_circle(Vector2(2.0, -3.0), 2.5, Color(0.82, 0.69, 0.42))
	draw_set_transform(Vector2.ZERO, 0.0)
