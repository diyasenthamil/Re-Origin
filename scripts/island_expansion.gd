extends Node2D

const ISLAND_EXTENSION_SCENE: PackedScene = preload("res://scenes/island_extension.tscn")
const ORIGIN_EXPANSION_SCENE: PackedScene = preload("res://scenes/origin_expansion.tscn")
const MARKER_INTERACTION_RADIUS := 36.0
const LEGACY_EXTENSION_ORIGIN := Vector2(-315.0, 100.0)
const ORIGIN_EXPANSION_ORIGIN := Vector2(370.0, 100.0)
const EXPANSION_ENERGY_DURATION := 2.0

var elapsed := 0.0
var expansion_sequence_running := false
var expansion_progress := 0.0
var legacy_extension_instance: Node2D
var origin_expansion_instance: Node2D

@onready var player: CharacterBody2D = $"../Player"
@onready var session_state: Node = $"../SessionState"
@onready var world: Node2D = $"../World"
@onready var player_menus: CanvasLayer = $"../PlayerMenus"


func _ready() -> void:
	z_index = 3
	add_to_group("world_interactables")
	session_state.progression_changed.connect(_on_progression_changed)
	if bool(session_state.get("island_extension_installed")):
		ensure_legacy_extension()
	if is_extension_installed():
		ensure_origin_expansion(false)


func _process(delta: float) -> void:
	elapsed += delta
	if expansion_sequence_running:
		expansion_progress = clampf(
			expansion_progress + delta / EXPANSION_ENERGY_DURATION,
			0.0,
			1.0
		)
	queue_redraw()


func _on_progression_changed() -> void:
	queue_redraw()


func is_expansion_available() -> bool:
	return (
		bool(session_state.get("heart_fragment_deposited"))
		and not bool(session_state.get("origin_expansion_created"))
	)


func is_extension_installed() -> bool:
	return bool(session_state.get("origin_expansion_created"))


func ensure_legacy_extension() -> void:
	if is_instance_valid(legacy_extension_instance):
		return
	var extension := ISLAND_EXTENSION_SCENE.instantiate() as Node2D
	if not is_instance_valid(extension):
		push_error("Could not load the saved legacy Re:Origin island extension.")
		return
	extension.position = LEGACY_EXTENSION_ORIGIN
	world.add_child(extension)
	legacy_extension_instance = extension


func ensure_origin_expansion(animate: bool) -> Tween:
	if not is_instance_valid(origin_expansion_instance):
		var expansion := ORIGIN_EXPANSION_SCENE.instantiate() as Node2D
		if not is_instance_valid(expansion):
			push_error("Could not load the saved Re:Origin eastern land expansion.")
			return null
		expansion.position = ORIGIN_EXPANSION_ORIGIN
		world.add_child(expansion)
		origin_expansion_instance = expansion

	if not animate:
		return null

	var tween: Tween = origin_expansion_instance.call("play_emergence")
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
		or is_instance_valid(origin_expansion_instance)
	):
		return null

	expansion_sequence_running = true
	expansion_progress = 0.0
	AudioManager.play_sfx(&"core_pulse", -19.0)
	var tween := ensure_origin_expansion(true)
	if not is_instance_valid(tween):
		expansion_sequence_running = false
		return null
	return tween


func _on_expansion_sequence_finished() -> void:
	expansion_sequence_running = false
	expansion_progress = 1.0
	if not bool(session_state.call("mark_origin_expansion_created")):
		push_error("The Origin expansion emerged but could not be recorded in progression.")
		return
	AudioManager.play_sfx(&"core_restoration", -20.0)
	if is_instance_valid(player_menus):
		player_menus.call(
			"show_milestone_notification",
			"THE ORIGIN GROWS",
			"Every journey leaves something behind."
		)
	queue_redraw()


func _draw() -> void:
	if expansion_sequence_running:
		draw_expansion_energy_wave()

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


func draw_expansion_energy_wave() -> void:
	var core_position := to_local(world.to_global(Vector2(122.0, 52.0)))
	var pulse_radius := lerpf(9.0, 58.0, expansion_progress)
	var pulse_alpha := 0.58 * (1.0 - expansion_progress * 0.45)
	draw_arc(
		core_position,
		pulse_radius,
		0.0,
		TAU,
		48,
		Color(0.52, 0.96, 0.64, pulse_alpha),
		2.0,
		true
	)
	var route := PackedVector2Array([
		core_position,
		to_local(world.to_global(Vector2(370.0, 62.0))),
		to_local(world.to_global(ORIGIN_EXPANSION_ORIGIN + Vector2(235.0, 12.0)))
	])
	draw_polyline(route, Color(0.19, 0.61, 0.43, 0.18), 5.0, true)
	draw_polyline(route, Color(0.62, 0.82, 0.50, 0.42), 1.1, true)

	var segment_lengths := PackedFloat32Array()
	var total_length := 0.0
	for index in range(route.size() - 1):
		var segment_length := route[index].distance_to(route[index + 1])
		segment_lengths.append(segment_length)
		total_length += segment_length

	var remaining_distance := total_length * expansion_progress
	var traveled_points := PackedVector2Array([route[0]])
	var pulse_position := route[0]
	for index in range(segment_lengths.size()):
		var segment_length := segment_lengths[index]
		if remaining_distance >= segment_length:
			remaining_distance -= segment_length
			pulse_position = route[index + 1]
			traveled_points.append(pulse_position)
		else:
			pulse_position = route[index].lerp(
				route[index + 1],
				remaining_distance / maxf(segment_length, 0.001)
			)
			traveled_points.append(pulse_position)
			break

	draw_polyline(traveled_points, Color(0.54, 0.97, 0.65, 0.88), 2.0, true)
	draw_circle(pulse_position, 7.0, Color(0.25, 0.88, 0.57, 0.12))
	draw_circle(pulse_position, 2.2, Color(0.91, 0.98, 0.68, 0.96))


func draw_oval(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for index in range(25):
		var angle := TAU * float(index) / 24.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)
