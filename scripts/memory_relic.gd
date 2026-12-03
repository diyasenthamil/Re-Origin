extends Node2D

const INTERACTION_RADIUS := 88.0

var elapsed := 0.0
var player: CharacterBody2D

@onready var memory_matrix: CanvasLayer = $"../MemoryMatrix"


func _ready() -> void:
	add_to_group("world_interactables")
	var candidate := get_parent().get_node_or_null("Player")
	if candidate is CharacterBody2D:
		player = candidate
	else:
		push_error("MemoryRelic requires the main scene's CharacterBody2D named 'Player'.")


func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()


func interaction_is_available(candidate: CharacterBody2D) -> bool:
	return (
		candidate == player
		and is_instance_valid(candidate)
		and candidate.is_physics_processing()
		and not memory_matrix.visible
		and candidate.global_position.distance_to(global_position) <= INTERACTION_RADIUS
	)


func interaction_prompt_text() -> String:
	return "E — Read: Memory Rune"


func interaction_position() -> Vector2:
	return global_position


func perform_interaction(candidate: CharacterBody2D) -> void:
	if candidate == player:
		memory_matrix.open_matrix(player)


func _draw() -> void:
	var glow := 0.5 + 0.5 * sin(elapsed * 0.8)
	draw_oval(Vector2(0.0, 1.0), Vector2(24.0, 8.0), Color(0.008, 0.025, 0.025, 0.38))
	draw_circle(Vector2(0.0, -23.0), 23.0 + glow * 2.0, Color(0.13, 0.55, 0.40, 0.045 + glow * 0.025))

	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-19.0, -3.0), Vector2(-15.0, -13.0), Vector2(13.0, -13.0),
			Vector2(19.0, -3.0), Vector2(15.0, 3.0), Vector2(-15.0, 3.0)
		]),
		Color(0.13, 0.20, 0.17)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-13.0, -12.0), Vector2(-10.0, -19.0), Vector2(10.0, -19.0),
			Vector2(13.0, -12.0), Vector2(9.0, -8.0), Vector2(-9.0, -8.0)
		]),
		Color(0.34, 0.31, 0.22)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-9.0, -17.0), Vector2(-7.0, -39.0), Vector2(0.0, -47.0),
			Vector2(7.0, -39.0), Vector2(9.0, -17.0), Vector2(0.0, -12.0)
		]),
		Color(0.035, 0.26, 0.22)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(0.0, -42.0), Vector2(5.0, -34.0), Vector2(0.0, -25.0),
			Vector2(-5.0, -34.0)
		]),
		Color(0.48, 0.77, 0.50, 0.88)
	)
	draw_line(Vector2(-7.0, -38.0), Vector2(-8.0, -20.0), Color(0.75, 0.66, 0.43, 0.72), 1.0)
	draw_line(Vector2(7.0, -38.0), Vector2(8.0, -20.0), Color(0.75, 0.66, 0.43, 0.72), 1.0)
	draw_circle(Vector2(0.0, -49.0), 1.5 + glow, Color(0.76, 0.91, 0.62, 0.76))


func draw_oval(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for index in range(25):
		var angle := TAU * float(index) / 24.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)
