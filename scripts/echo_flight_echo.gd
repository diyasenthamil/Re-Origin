extends Area2D

signal collected(echo: Area2D)

var elapsed := 0.0
var already_collected := false
var active := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	monitoring = false
	hide()
	set_process(false)


func set_active(value: bool) -> void:
	active = value
	already_collected = false
	visible = value
	set_deferred("monitoring", value)
	var collision_shape: CollisionShape2D = $CollisionShape2D
	collision_shape.set_deferred("disabled", not value)
	set_process(value)
	queue_redraw()


func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if not active or already_collected or not body.is_in_group("echo_flight_player"):
		return

	already_collected = true
	active = false
	hide()
	set_deferred("monitoring", false)
	$CollisionShape2D.set_deferred("disabled", true)
	collected.emit(self)


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(elapsed * 3.2)
	var radius := 17.0 + pulse * 2.5
	draw_circle(Vector2.ZERO, radius * 2.0, Color(0.16, 0.88, 0.68, 0.08 + pulse * 0.04))
	draw_arc(Vector2.ZERO, radius + 5.0, 0.0, TAU, 48, Color(0.52, 0.90, 0.70, 0.52), 1.2, true)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(0.35, 0.91, 0.74, 0.76), 1.5, true)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(0.0, -radius), Vector2(radius * 0.55, 0.0), Vector2(0.0, radius),
			Vector2(-radius * 0.55, 0.0)
		]),
		Color(0.30, 0.92, 0.73, 0.32)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(0.0, -radius * 0.70), Vector2(radius * 0.29, 0.0),
			Vector2(0.0, radius * 0.70), Vector2(-radius * 0.29, 0.0)
		]),
		Color(0.82, 0.94, 0.67, 0.92)
	)
	draw_circle(Vector2(-2.0, -4.0), 2.1, Color(1.0, 0.96, 0.76, 0.92))
