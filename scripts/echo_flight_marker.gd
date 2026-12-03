extends Node2D

const INTERACTION_RADIUS := 92.0

var elapsed := 0.0
var player: CharacterBody2D

@onready var echo_flight: CanvasLayer = $"../EchoFlight"


func _ready() -> void:
	add_to_group("world_interactables")
	var candidate := get_parent().get_node_or_null("Player")
	if candidate is CharacterBody2D:
		player = candidate
	else:
		push_error("EchoFlightMarker requires a CharacterBody2D named 'Player' beside it.")


func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()


func interaction_is_available(candidate: CharacterBody2D) -> bool:
	return (
		candidate == player
		and is_instance_valid(candidate)
		and candidate.is_physics_processing()
		and not echo_flight.visible
		and candidate.global_position.distance_to(global_position) <= INTERACTION_RADIUS
	)


func interaction_prompt_text() -> String:
	return "E — Begin: Echo Flight"


func interaction_position() -> Vector2:
	return global_position


func perform_interaction(candidate: CharacterBody2D) -> void:
	if candidate == player:
		echo_flight.open_flight(player)


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(elapsed * 1.8)
	draw_oval(Vector2(0.0, 3.0), Vector2(30.0, 8.0), Color(0.015, 0.04, 0.035, 0.42))
	draw_circle(Vector2.ZERO, 36.0 + pulse * 4.0, Color(0.12, 0.68, 0.56, 0.06 + pulse * 0.035))
	draw_arc(Vector2.ZERO, 26.0 + pulse * 2.0, 0.0, TAU, 48, Color(0.49, 0.77, 0.52, 0.72), 1.5, true)
	draw_arc(Vector2.ZERO, 18.0, 0.0, TAU, 48, Color(0.68, 0.64, 0.41, 0.48), 1.0, true)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-21.0, 3.0), Vector2(-14.0, -3.0), Vector2(-8.0, -3.0),
			Vector2(-1.0, -13.0), Vector2(3.0, -13.0), Vector2(0.0, -1.0),
			Vector2(15.0, -1.0), Vector2(21.0, 3.0), Vector2(14.0, 7.0),
			Vector2(1.0, 7.0), Vector2(3.0, 17.0), Vector2(-1.0, 17.0),
			Vector2(-9.0, 7.0), Vector2(-15.0, 7.0)
		]),
		Color(0.54, 0.78, 0.54, 0.90)
	)
	draw_line(Vector2(-13.0, 3.0), Vector2(13.0, 3.0), Color(0.95, 0.81, 0.48, 0.90), 1.5)
	draw_circle(Vector2(0.0, -21.0), 2.0 + pulse, Color(0.89, 0.94, 0.68, 0.82))


func draw_oval(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for index in range(25):
		var angle := TAU * float(index) / 24.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)
