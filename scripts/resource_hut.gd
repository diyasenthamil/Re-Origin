extends Node2D

const INTERACTION_RADIUS := 58.0
const ENTRANCE_OFFSET := Vector2(0.0, 16.0)

var elapsed := 0.0
var is_selected_target := false
var player: CharacterBody2D

@onready var player_menus: CanvasLayer = get_node_or_null("../PlayerMenus") as CanvasLayer


func _ready() -> void:
	z_index = 3
	add_to_group("world_interactables")
	var candidate := get_parent().get_node_or_null("Player")
	if candidate is CharacterBody2D:
		player = candidate
	else:
		push_error("Resource Hut requires a CharacterBody2D named 'Player' beside it.")


func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()


func interaction_is_available(candidate: CharacterBody2D) -> bool:
	return (
		candidate == player
		and is_instance_valid(candidate)
		and candidate.is_physics_processing()
		and candidate.global_position.distance_to(interaction_position()) <= INTERACTION_RADIUS
	)


func interaction_position() -> Vector2:
	return to_global(ENTRANCE_OFFSET)


func interaction_prompt_text() -> String:
	return "E — Open: Resource Hut"


func interaction_target_changed(is_selected: bool) -> void:
	is_selected_target = is_selected
	if is_selected:
		AudioManager.play_sfx(&"core_interact", -29.0, 0.88)


func perform_interaction(candidate: CharacterBody2D) -> void:
	if candidate != player or not is_instance_valid(player_menus):
		return
	player_menus.call("open_resource_storage")


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(elapsed * 1.35)
	var lantern_glow := 0.06 + pulse * 0.04 + (0.12 if is_selected_target else 0.0)
	draw_oval(Vector2(0.0, 11.0), Vector2(48.0, 12.0), Color(0.008, 0.025, 0.028, 0.48))
	draw_oval(Vector2(0.0, 7.0), Vector2(37.0, 8.0), Color(0.25, 0.31, 0.22, 0.78))
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-31.0, 0.0), Vector2(-27.0, -36.0), Vector2(27.0, -36.0),
			Vector2(31.0, 0.0), Vector2(24.0, 5.0), Vector2(-24.0, 5.0)
		]),
		Color(0.22, 0.17, 0.10)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-26.0, -4.0), Vector2(-24.0, -34.0), Vector2(24.0, -34.0),
			Vector2(26.0, -4.0)
		]),
		Color(0.37, 0.27, 0.14)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-8.0, 1.0), Vector2(-8.0, -21.0), Vector2(-5.0, -27.0),
			Vector2(5.0, -27.0), Vector2(8.0, -21.0), Vector2(8.0, 1.0)
		]),
		Color(0.065, 0.11, 0.085)
	)
	draw_arc(Vector2(0.0, -20.0), 8.0, PI, TAU, 20, Color(0.70, 0.55, 0.28, 0.82), 1.3, true)
	draw_line(Vector2(-20.0, -32.0), Vector2(-19.0, -2.0), Color(0.63, 0.44, 0.23, 0.88), 2.0)
	draw_line(Vector2(20.0, -32.0), Vector2(19.0, -2.0), Color(0.63, 0.44, 0.23, 0.88), 2.0)
	draw_line(Vector2(-24.0, -9.0), Vector2(-9.0, -9.0), Color(0.59, 0.43, 0.24, 0.65), 1.2)
	draw_line(Vector2(9.0, -9.0), Vector2(24.0, -9.0), Color(0.59, 0.43, 0.24, 0.65), 1.2)

	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-40.0, -33.0), Vector2(-1.0, -62.0), Vector2(4.0, -39.0),
			Vector2(-26.0, -19.0), Vector2(-34.0, -20.0)
		]),
		Color(0.045, 0.18, 0.14)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-1.0, -62.0), Vector2(40.0, -33.0), Vector2(34.0, -20.0),
			Vector2(4.0, -39.0)
		]),
		Color(0.075, 0.25, 0.18)
	)
	draw_line(Vector2(-37.0, -32.0), Vector2(-2.0, -58.0), Color(0.65, 0.60, 0.38, 0.84), 1.4)
	draw_line(Vector2(2.0, -58.0), Vector2(37.0, -32.0), Color(0.65, 0.60, 0.38, 0.84), 1.4)
	draw_line(Vector2(-34.0, -20.0), Vector2(34.0, -20.0), Color(0.56, 0.46, 0.26, 0.9), 2.0)

	for side in [-1.0, 1.0]:
		var lantern_position := Vector2(side * 32.0, -25.0)
		draw_circle(lantern_position, 11.0 + pulse * 2.0, Color(0.96, 0.67, 0.28, lantern_glow))
		draw_circle(lantern_position, 4.0, Color(0.98, 0.79, 0.45, 0.78))
		draw_line(lantern_position + Vector2(0.0, -4.0), lantern_position + Vector2(0.0, -9.0), Color(0.61, 0.49, 0.28, 0.9), 1.0)

	draw_oval(Vector2(24.0, -7.0), Vector2(12.0, 6.0), Color(0.035, 0.12, 0.10, 0.9))
	draw_circle(Vector2(24.0, -22.0), 12.0 + pulse * 2.0, Color(0.14, 0.84, 0.58, 0.08 + lantern_glow))
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(24.0, -39.0), Vector2(31.0, -28.0), Vector2(29.0, -12.0),
			Vector2(19.0, -12.0), Vector2(17.0, -28.0)
		]),
		Color(0.25, 0.79, 0.52, 0.78 + pulse * 0.18)
	)
	draw_line(Vector2(24.0, -35.0), Vector2(23.0, -15.0), Color(0.88, 0.96, 0.64, 0.84), 1.2)

	for index in range(3):
		var mote_phase := elapsed * 0.55 + float(index) * TAU / 3.0
		var mote := Vector2(24.0, -25.0) + Vector2(cos(mote_phase) * 18.0, sin(mote_phase) * 9.0)
		draw_circle(mote, 1.3, Color(0.76, 0.98, 0.68, 0.35 + pulse * 0.25))

	if is_selected_target:
		draw_arc(Vector2(0.0, 3.0), 43.0 + pulse * 2.0, 0.0, TAU, 40, Color(0.50, 0.88, 0.56, 0.38), 1.2, true)


func draw_oval(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for index in range(25):
		var angle := TAU * float(index) / 24.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)
