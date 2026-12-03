extends StaticBody2D

@export var rock_size := 42.0
@export_range(0, 20) var shape_seed := 0


func _ready() -> void:
	add_to_group("echo_flight_obstacles")
	var collision_shape := $CollisionShape2D
	if collision_shape.shape is CircleShape2D:
		collision_shape.shape = collision_shape.shape.duplicate()
		collision_shape.shape.radius = rock_size * 0.76
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, rock_size * 1.18, Color(0.16, 0.43, 0.52, 0.08))

	draw_set_transform(Vector2.ZERO, float(shape_seed) * 0.19)
	var points := PackedVector2Array([
		Vector2(0.0, -rock_size), Vector2(rock_size * 0.58, -rock_size * 0.78),
		Vector2(rock_size, -rock_size * 0.12), Vector2(rock_size * 0.82, rock_size * 0.55),
		Vector2(rock_size * 0.14, rock_size), Vector2(-rock_size * 0.62, rock_size * 0.73),
		Vector2(-rock_size, rock_size * 0.12), Vector2(-rock_size * 0.72, -rock_size * 0.58)
	])
	draw_colored_polygon(points, Color(0.075, 0.14, 0.19))
	draw_polyline(points, Color(0.29, 0.48, 0.52, 0.9), 2.0, true)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(0.0, -rock_size * 0.75),
			Vector2(rock_size * 0.45, -rock_size * 0.5),
			Vector2(-rock_size * 0.08, rock_size * 0.08)
		]),
		Color(0.18, 0.30, 0.34, 0.82)
	)
	draw_line(
		Vector2(-rock_size * 0.38, -rock_size * 0.22),
		Vector2(rock_size * 0.12, -rock_size * 0.40),
		Color(0.48, 0.64, 0.60, 0.55),
		1.5
	)
	draw_set_transform(Vector2.ZERO, 0.0)
