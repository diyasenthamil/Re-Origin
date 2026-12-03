extends Area2D

var elapsed := 0.0


func _ready() -> void:
	monitoring = false
	set_process(false)


func set_active(value: bool) -> void:
	set_deferred("monitoring", value)
	$CollisionShape2D.set_deferred("disabled", not value)
	set_process(value)


func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(elapsed * 1.6)
	draw_circle(Vector2.ZERO, 87.0 + pulse * 5.0, Color(0.11, 0.78, 0.58, 0.075))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.72, 1.0))
	draw_arc(Vector2.ZERO, 72.0 + pulse * 3.0, 0.0, TAU, 64, Color(0.58, 0.80, 0.51, 0.9), 4.0, true)
	draw_arc(Vector2.ZERO, 59.0, 0.0, TAU, 64, Color(0.18, 0.76, 0.62, 0.62), 2.0, true)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(0.0, -55.0), Vector2(29.0, -29.0), Vector2(43.0, 0.0),
			Vector2(29.0, 31.0), Vector2(0.0, 55.0), Vector2(-29.0, 31.0),
			Vector2(-43.0, 0.0), Vector2(-29.0, -29.0)
		]),
		Color(0.06, 0.24, 0.28, 0.9)
	)
	draw_arc(Vector2.ZERO, 45.0, -PI * 0.78, PI * 0.78, 32, Color(0.25, 0.88, 0.71, 0.72), 2.0, true)
	draw_arc(Vector2.ZERO, 45.0, PI * 0.22, PI * 1.78, 32, Color(0.80, 0.70, 0.43, 0.58), 1.5, true)
	draw_circle(Vector2.ZERO, 5.0 + pulse * 2.0, Color(0.90, 0.96, 0.73, 0.9))
	draw_set_transform(Vector2.ZERO, 0.0)
