extends Node2D

const INTERACTION_RADIUS := 48.0

@export_range(0, 2, 1) var root_index := 0

var elapsed := 0.0
var player: CharacterBody2D

@onready var session_state: Node = get_parent().get_node_or_null("SessionState")
@onready var world: Node2D = get_parent().get_node_or_null("World") as Node2D


func _ready() -> void:
	add_to_group("world_interactables")
	var candidate := get_parent().get_node_or_null("Player")
	if candidate is CharacterBody2D:
		player = candidate
	else:
		push_error("A fractured root requires a CharacterBody2D named 'Player'.")


func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()


func interaction_is_available(candidate: CharacterBody2D) -> bool:
	return (
		candidate == player
		and is_instance_valid(candidate)
		and candidate.is_physics_processing()
		and is_instance_valid(session_state)
		and not bool(session_state.call("is_hollow_root_stabilized", root_index))
		and is_instance_valid(world)
		and int(world.get("dialogue_stage")) == -1
		and candidate.global_position.distance_to(global_position) <= INTERACTION_RADIUS
	)


func interaction_position() -> Vector2:
	return global_position


func interaction_prompt_text() -> String:
	return (
		"E — Calm the Fractured Root"
		if bool(session_state.get("hollow_heart_quest_started"))
		else "E — Examine Fractured Root"
	)


func perform_interaction(candidate: CharacterBody2D) -> void:
	if candidate != player or not interaction_is_available(candidate):
		return
	if not bool(session_state.get("hollow_heart_quest_started")):
		world.call("begin_root_discovery_dialogue")
		return

	if bool(session_state.call("stabilize_hollow_root", root_index)):
		AudioManager.play_sfx(&"core_pulse", -21.0, 0.92 + float(root_index) * 0.04)
		world.call("on_hollow_root_stabilized")


func _draw() -> void:
	var stabilized := (
		is_instance_valid(session_state)
		and bool(session_state.call("is_hollow_root_stabilized", root_index))
	)
	var pulse := 0.5 + 0.5 * sin(elapsed * (1.7 if not stabilized else 0.8) + root_index)
	var glow_color := (
		Color(0.31, 0.94, 0.70, 0.78)
		if stabilized
		else Color(0.43, 0.48, 0.68, 0.72)
	)

	draw_oval(Vector2(0.0, 4.0), Vector2(26.0, 8.0), Color(0.005, 0.018, 0.024, 0.42))
	draw_circle(Vector2.ZERO, 19.0 + pulse * 3.0, Color(glow_color.r, glow_color.g, glow_color.b, 0.08 + pulse * 0.08))

	draw_polyline(
		PackedVector2Array([
			Vector2(-42.0, 9.0), Vector2(-30.0, 5.0), Vector2(-20.0, 1.0),
			Vector2(-11.0, 5.0), Vector2(0.0, 1.0), Vector2(12.0, 5.0),
			Vector2(24.0, 0.0), Vector2(42.0, 4.0)
		]),
		Color(0.11, 0.25, 0.25, 0.96),
		6.0,
		true
	)
	draw_line(
		Vector2(-40.0, 7.0),
		Vector2(40.0, 3.0),
		Color(glow_color.r, glow_color.g, glow_color.b, 0.32 + pulse * 0.28),
		1.8
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-11.0, 2.0), Vector2(-8.0, -11.0), Vector2(-1.0, -17.0),
			Vector2(8.0, -10.0), Vector2(12.0, 1.0), Vector2(4.0, 10.0),
			Vector2(-5.0, 9.0)
		]),
		Color(0.075, 0.17, 0.19, 0.98)
	)
	draw_polyline(
		PackedVector2Array([
			Vector2(-5.0, 5.0), Vector2(2.0, -4.0), Vector2(-1.0, -10.0),
			Vector2(5.0, -14.0)
		]),
		Color(glow_color.r, glow_color.g, glow_color.b, 0.58 + pulse * 0.36),
		2.0,
		true
	)
	draw_circle(Vector2(0.0, -2.0), 3.5 + pulse * 1.8, Color(glow_color.r, glow_color.g, glow_color.b, 0.24 + pulse * 0.36))


func draw_oval(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for index in range(25):
		var angle := TAU * float(index) / 24.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)
