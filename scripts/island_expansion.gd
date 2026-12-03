extends Node2D

const ISLAND_EXTENSION_SCENE: PackedScene = preload("res://scenes/island_extension.tscn")
const MARKER_INTERACTION_RADIUS := 36.0
const EXTENSION_ORIGIN := Vector2(-315.0, 100.0)

var elapsed := 0.0
var expansion_sequence_running := false
var extension_instance: Node2D

@onready var player: CharacterBody2D = $"../Player"
@onready var session_state: Node = $"../SessionState"
@onready var world: Node2D = $"../World"
@onready var player_menus: CanvasLayer = $"../PlayerMenus"


func _ready() -> void:
	z_index = 3
	add_to_group("world_interactables")
	session_state.progression_changed.connect(_on_progression_changed)
	if is_extension_installed():
		ensure_extension(false)


func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()


func _on_progression_changed() -> void:
	queue_redraw()


func is_expansion_available() -> bool:
	return (
		bool(session_state.get("origin_core_restored"))
		and bool(session_state.get("echo_flight_completed"))
	)


func is_extension_installed() -> bool:
	return bool(session_state.get("island_extension_installed"))


func ensure_extension(animate: bool) -> Tween:
	if is_instance_valid(extension_instance):
		return null
	var extension := ISLAND_EXTENSION_SCENE.instantiate() as Node2D
	if not is_instance_valid(extension):
		push_error("Could not load the saved Re:Origin island extension.")
		return null
	extension.position = EXTENSION_ORIGIN
	world.add_child(extension)
	extension_instance = extension
	if not animate:
		return null
	var tween: Tween = extension.call("play_emergence")
	tween.finished.connect(_on_expansion_sequence_finished)
	return tween


func interaction_is_available(candidate: CharacterBody2D) -> bool:
	return (
		candidate == player
		and is_instance_valid(candidate)
		and candidate.is_physics_processing()
		and not expansion_sequence_running
		and candidate.global_position.distance_to(global_position) <= MARKER_INTERACTION_RADIUS
	)


func interaction_position() -> Vector2:
	return global_position


func interaction_prompt_text() -> String:
	if is_extension_installed():
		return "E — View: Expanded Isle"
	if is_expansion_available():
		return "E — Shape: Island Growth"
	return "E — Inspect: Growth Shrine"


func interaction_target_changed(is_selected: bool) -> void:
	if (
		is_selected
		and not Input.is_action_just_pressed("interact")
		and is_expansion_available()
		and not is_extension_installed()
	):
		AudioManager.play_sfx(&"core_interact", -28.0, 0.92)


func perform_interaction(candidate: CharacterBody2D) -> void:
	if candidate != player or expansion_sequence_running:
		return
	player_menus.call("open_expansion_preview")


func begin_expansion_sequence() -> Tween:
	if (
		expansion_sequence_running
		or is_extension_installed()
		or not is_expansion_available()
		or is_instance_valid(extension_instance)
	):
		return null

	if not bool(session_state.call("install_island_extension")):
		return null

	expansion_sequence_running = true
	AudioManager.play_sfx(&"core_pulse", -19.0)
	var tween := ensure_extension(true)
	if not is_instance_valid(tween):
		expansion_sequence_running = false
		return null
	return tween


func _on_expansion_sequence_finished() -> void:
	expansion_sequence_running = false
	AudioManager.play_sfx(&"core_restoration", -20.0)
	queue_redraw()


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(elapsed * 1.15)
	var color := Color(0.43, 0.50, 0.37, 0.76)
	if is_extension_installed():
		color = Color(0.75, 0.68, 0.45, 0.92)
	elif is_expansion_available():
		color = Color(0.29, 0.75, 0.52, 0.86)

	draw_oval(Vector2(0.0, 4.0), Vector2(24.0 + pulse * 2.0, 8.0), Color(0.008, 0.028, 0.03, 0.5))
	draw_arc(Vector2(0.0, 1.0), 21.0 + pulse * 1.4, 0.0, TAU, 40, Color(color.r, color.g, color.b, 0.34 + pulse * 0.18), 1.2, true)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-18.0, 1.0), Vector2(-14.0, -4.0), Vector2(-8.0, -8.0),
			Vector2(0.0, -10.0), Vector2(8.0, -8.0), Vector2(14.0, -4.0),
			Vector2(18.0, 1.0), Vector2(13.0, 6.0), Vector2(-13.0, 6.0)
		]),
		Color(0.12, 0.20, 0.18)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-14.0, -1.0), Vector2(-10.0, -5.0), Vector2(0.0, -7.0),
			Vector2(10.0, -5.0), Vector2(14.0, -1.0), Vector2(11.0, 3.0),
			Vector2(-11.0, 3.0)
		]),
		Color(0.27, 0.34, 0.25)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-6.0, -6.0), Vector2(-5.0, -27.0), Vector2(-2.0, -33.0),
			Vector2(2.0, -33.0), Vector2(5.0, -27.0), Vector2(6.0, -6.0)
		]),
		Color(0.15, 0.24, 0.22)
	)
	draw_line(Vector2(-3.0, -26.0), Vector2(0.0, -30.0), Color(color.r, color.g, color.b, 0.82), 1.1)
	draw_line(Vector2(0.0, -30.0), Vector2(3.0, -26.0), Color(color.r, color.g, color.b, 0.82), 1.1)
	draw_circle(Vector2(0.0, -20.0), 2.1 + pulse * 0.35, color)
	draw_line(Vector2(-15.0, -2.0), Vector2(-10.0, -3.0), Color(0.69, 0.66, 0.45, 0.72), 1.0)
	draw_line(Vector2(10.0, -3.0), Vector2(15.0, -2.0), Color(0.69, 0.66, 0.45, 0.72), 1.0)


func draw_oval(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for index in range(25):
		var angle := TAU * float(index) / 24.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)
