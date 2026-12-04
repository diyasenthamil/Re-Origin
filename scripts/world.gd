extends Node2D

const ISLAND_CENTER := Vector2(0.0, 102.0)
const CORE_POSITION := Vector2(122.0, 52.0)
const CORE_INTERACTION_RADIUS := 100.0
const DIALOGUE_PAUSE := 2.25
const CORE_RESTORATION_ANIMATION_DURATION := 4.2
const DIALOGUE_RELEASE_KEYS := [
	KEY_ESCAPE, KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE,
	KEY_W, KEY_A, KEY_S, KEY_D,
	KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT
]
const AMBIENT_PARTICLE_ANCHORS := [
	Vector2(-320.0, -115.0),
	Vector2(-230.0, -82.0),
	Vector2(-135.0, -125.0),
	Vector2(-20.0, -93.0),
	Vector2(100.0, -115.0),
	Vector2(230.0, -90.0),
	Vector2(330.0, -128.0),
	Vector2(-345.0, -42.0),
	Vector2(340.0, -52.0)
]

var elapsed := 0.0
var core_restoration_elapsed := 0.0
var core_restoration_animation_active := false
var dialogue_stage := -1
var dialogue_elapsed := 0.0
var dialogue_followup := ""
var player_physics_was_enabled_before_dialogue := false
var enter_was_pressed := false
var player_reference_error_reported := false
var narrative_transition: Tween

var player: CharacterBody2D

@onready var narrative_panel: PanelContainer = $"../Interface/NarrativePanel"
@onready var narrative_caption: Label = $"../Interface/NarrativePanel/Content/Caption"
@onready var narrative_text: Label = $"../Interface/NarrativePanel/Content/Message"
@onready var session_state: Node = $"../SessionState"
@onready var core_restoration: CanvasLayer = $"../CoreRestoration"


func _ready() -> void:
	RealmTransition.current_realm = RealmTransition.ORIGIN_REALM_ID
	AudioManager.set_ambience(&"island")
	AudioManager.set_core_hum_enabled(true)
	add_to_group("world_interactables")
	resolve_player_reference()
	if not is_instance_valid(player):
		call_deferred("report_missing_player")


func _process(delta: float) -> void:
	elapsed += delta
	if not is_instance_valid(player):
		resolve_player_reference()

	if core_restoration_animation_active:
		core_restoration_elapsed += delta
		if core_restoration_elapsed >= CORE_RESTORATION_ANIMATION_DURATION:
			core_restoration_elapsed = CORE_RESTORATION_ANIMATION_DURATION
			core_restoration_animation_active = false

	var enter_pressed := Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_KP_ENTER)
	var enter_just_pressed := enter_pressed and not enter_was_pressed
	enter_was_pressed = enter_pressed

	if is_instance_valid(player):
		AudioManager.update_core_hum(
			player.global_position.distance_to(to_global(CORE_POSITION)),
			bool(session_state.get("origin_core_restored"))
		)
	else:
		AudioManager.update_core_hum(INF, false)

	if dialogue_stage >= 0:
		update_dialogue(delta, enter_just_pressed)

	queue_redraw()


func resolve_player_reference() -> void:
	var parent := get_parent()
	if parent == null:
		return

	var candidate := parent.get_node_or_null("Player")
	if candidate is CharacterBody2D:
		player = candidate


func report_missing_player() -> void:
	if not is_instance_valid(player) and not player_reference_error_reported:
		push_error(
			"World could not find a CharacterBody2D named 'Player' beside it. "
			+ "Expected the main scene path '../Player'."
		)
		player_reference_error_reported = true


func begin_core_interaction() -> void:
	AudioManager.play_sfx(&"core_interact", -19.0)
	if bool(session_state.get("origin_core_restored")):
		begin_core_dialogue(
			"THE CORE REMEMBERS",
			"The restored light answers your presence.",
			""
		)
	elif (
		int(session_state.get("memory_fragments")) > 0
		and bool(session_state.call("has_memory_matrix_completed"))
	):
		core_restoration.call("start_restoration", player)
	else:
		begin_core_dialogue(
			"THE CORE REMAINS DORMANT",
			"The Core is silent, its light barely stirring.",
			"It is incomplete, awaiting a memory."
		)


func interaction_is_available(candidate: CharacterBody2D) -> bool:
	return (
		candidate == player
		and is_instance_valid(candidate)
		and candidate.is_physics_processing()
		and dialogue_stage == -1
		and not bool(core_restoration.get("is_running"))
		and candidate.global_position.distance_to(to_global(CORE_POSITION)) <= CORE_INTERACTION_RADIUS
	)


func interaction_position() -> Vector2:
	return to_global(CORE_POSITION)


func interaction_prompt_text() -> String:
	if bool(session_state.get("origin_core_restored")):
		return "E — Listen: Origin Core"
	if (
		int(session_state.get("memory_fragments")) > 0
		and bool(session_state.call("has_memory_matrix_completed"))
	):
		return "E — Restore: Origin Core"
	return "E — Approach: Origin Core"


func perform_interaction(candidate: CharacterBody2D) -> void:
	if candidate == player:
		begin_core_interaction()


func begin_core_dialogue(caption: String, message: String, followup: String) -> void:
	if dialogue_stage != -1:
		return
	player_physics_was_enabled_before_dialogue = (
		is_instance_valid(player) and player.is_physics_processing()
	)
	if player_physics_was_enabled_before_dialogue:
		player.velocity = Vector2.ZERO
		player.set_physics_process(false)
	narrative_caption.text = caption
	narrative_text.text = message
	dialogue_followup = followup
	dialogue_stage = 0 if not followup.is_empty() else 1
	dialogue_elapsed = 0.0
	if is_instance_valid(narrative_transition) and narrative_transition.is_running():
		narrative_transition.kill()
	narrative_panel.modulate.a = 0.0
	narrative_panel.show()
	narrative_transition = create_tween()
	narrative_transition.tween_property(
		narrative_panel,
		"modulate:a",
		1.0,
		0.16
	).set_trans(Tween.TRANS_SINE)


func update_dialogue(delta: float, enter_just_pressed: bool) -> void:
	var advance_pressed := Input.is_action_just_pressed("interact") or enter_just_pressed
	if dialogue_stage == 0:
		dialogue_elapsed += delta
		if advance_pressed or dialogue_elapsed >= DIALOGUE_PAUSE:
			dialogue_stage = 1
			dialogue_elapsed = 0.0
			narrative_text.text = dialogue_followup
	elif dialogue_stage == 1 and advance_pressed:
		dialogue_stage = -1
		dialogue_followup = ""
		if is_instance_valid(narrative_transition) and narrative_transition.is_running():
			narrative_transition.kill()
		narrative_transition = create_tween()
		narrative_transition.tween_property(
			narrative_panel,
			"modulate:a",
			0.0,
			0.14
		).set_trans(Tween.TRANS_SINE)
		narrative_transition.finished.connect(finish_narrative_close)


func finish_narrative_close() -> void:
	narrative_panel.hide()
	narrative_panel.modulate.a = 1.0
	while not gameplay_keys_are_released():
		await get_tree().process_frame
	if is_instance_valid(player) and player_physics_was_enabled_before_dialogue:
		player.velocity = Vector2.ZERO
		player.set_physics_process(true)
	player_physics_was_enabled_before_dialogue = false


func _unhandled_input(event: InputEvent) -> void:
	if dialogue_stage < 0 or not event is InputEventKey:
		return
	var key_event := event as InputEventKey
	if key_event.pressed and not key_event.echo and key_event.keycode == KEY_ESCAPE:
		dialogue_stage = -1
		dialogue_followup = ""
		if is_instance_valid(narrative_transition) and narrative_transition.is_running():
			narrative_transition.kill()
		narrative_transition = create_tween()
		narrative_transition.tween_property(
			narrative_panel,
			"modulate:a",
			0.0,
			0.14
		).set_trans(Tween.TRANS_SINE)
		narrative_transition.finished.connect(finish_narrative_close)
		get_viewport().set_input_as_handled()


func gameplay_keys_are_released() -> bool:
	for key in DIALOGUE_RELEASE_KEYS:
		if Input.is_key_pressed(key):
			return false
	return true


func begin_restoration_animation() -> void:
	core_restoration_elapsed = 0.0
	core_restoration_animation_active = true
	queue_redraw()


func _draw() -> void:
	draw_distant_islets()
	draw_island()
	if bool(session_state.get("origin_core_restored")):
		draw_restored_expansion()
		draw_island_growth_link()
	draw_restoration_energy_wave()
	draw_origin_core()
	draw_ambient_motes()
	if bool(session_state.get("origin_core_restored")):
		draw_first_presence_foreshadow()


func draw_distant_islets() -> void:
	for index in range(5):
		var x := -700.0 + float(index) * 350.0
		var y := 250.0 + sin(float(index) * 2.1) * 100.0
		draw_circle(Vector2(x, y), 2.0, Color(0.40, 0.62, 0.64, 0.30))
		draw_circle(Vector2(x + 24.0, y - 16.0), 1.2, Color(0.74, 0.70, 0.52, 0.22))


func draw_island() -> void:
	var cliff := PackedVector2Array([
		Vector2(-390.0, 63.0), Vector2(-350.0, 145.0), Vector2(-307.0, 186.0),
		Vector2(-266.0, 240.0), Vector2(-198.0, 260.0), Vector2(-139.0, 312.0),
		Vector2(-55.0, 326.0), Vector2(18.0, 348.0), Vector2(102.0, 323.0),
		Vector2(179.0, 293.0), Vector2(241.0, 273.0), Vector2(302.0, 233.0),
		Vector2(349.0, 183.0), Vector2(390.0, 89.0), Vector2(350.0, 106.0),
		Vector2(-345.0, 101.0)
	])
	draw_colored_polygon(cliff, Color(0.035, 0.105, 0.105))
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-307.0, 186.0), Vector2(-266.0, 240.0), Vector2(-198.0, 260.0),
			Vector2(-139.0, 312.0), Vector2(-183.0, 225.0), Vector2(-247.0, 185.0)
		]),
		Color(0.055, 0.16, 0.15)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(18.0, 348.0), Vector2(102.0, 323.0), Vector2(179.0, 293.0),
			Vector2(137.0, 223.0), Vector2(71.0, 244.0)
		]),
		Color(0.045, 0.14, 0.14)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-55.0, 326.0), Vector2(18.0, 348.0), Vector2(71.0, 244.0),
			Vector2(6.0, 228.0)
		]),
		Color(0.07, 0.19, 0.17)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-350.0, 150.0), Vector2(-306.0, 190.0), Vector2(-268.0, 236.0),
			Vector2(-300.0, 211.0), Vector2(-335.0, 188.0)
		]),
		Color(0.09, 0.22, 0.20, 0.78)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-138.0, 312.0), Vector2(-55.0, 326.0), Vector2(-18.0, 279.0),
			Vector2(-82.0, 294.0)
		]),
		Color(0.025, 0.09, 0.10, 0.78)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(102.0, 323.0), Vector2(179.0, 293.0), Vector2(222.0, 264.0),
			Vector2(169.0, 278.0), Vector2(129.0, 296.0)
		]),
		Color(0.025, 0.085, 0.095, 0.76)
	)

	draw_filled_oval(ISLAND_CENTER + Vector2(0.0, -3.0), Vector2(395.0, 164.0), Color(0.075, 0.21, 0.18))
	draw_filled_oval(ISLAND_CENTER + Vector2(-3.0, -13.0), Vector2(374.0, 146.0), Color(0.13, 0.28, 0.22))
	draw_filled_oval(ISLAND_CENTER + Vector2(-7.0, -22.0), Vector2(344.0, 119.0), Color(0.18, 0.32, 0.24))

	draw_shoreline_rim()
	draw_surface_details()
	draw_plants()
	draw_island_shards()


func draw_shoreline_rim() -> void:
	var rim := PackedVector2Array()
	var surface_center := ISLAND_CENTER + Vector2(-7.0, -22.0)
	for index in range(49):
		var angle := PI + PI * float(index) / 48.0
		rim.append(surface_center + Vector2(cos(angle) * 344.0, sin(angle) * 119.0))
	draw_polyline(rim, Color(0.55, 0.72, 0.47, 0.22), 1.2)


func draw_island_shards() -> void:
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-326.0, 350.0), Vector2(-311.0, 355.0), Vector2(-304.0, 368.0),
			Vector2(-318.0, 365.0)
		]),
		Color(0.035, 0.11, 0.12, 0.82)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(284.0, 316.0), Vector2(299.0, 324.0), Vector2(303.0, 337.0),
			Vector2(290.0, 332.0)
		]),
		Color(0.035, 0.11, 0.12, 0.78)
	)
	draw_line(Vector2(-322.0, 353.0), Vector2(-313.0, 357.0), Color(0.27, 0.43, 0.39, 0.55), 1.0)
	draw_line(Vector2(287.0, 319.0), Vector2(297.0, 325.0), Color(0.27, 0.43, 0.39, 0.48), 1.0)


func draw_restored_expansion() -> void:
	draw_filled_oval(Vector2(374.0, 111.0), Vector2(63.0, 23.0), Color(0.035, 0.13, 0.12, 0.92))
	draw_filled_oval(Vector2(370.0, 101.0), Vector2(57.0, 17.0), Color(0.20, 0.39, 0.25, 0.98))
	draw_filled_oval(Vector2(361.0, 96.0), Vector2(42.0, 10.0), Color(0.28, 0.48, 0.29, 0.92))
	draw_line(Vector2(181.0, 63.0), Vector2(260.0, 74.0), Color(0.15, 0.43, 0.31, 0.85), 5.0)
	draw_line(Vector2(260.0, 74.0), Vector2(321.0, 91.0), Color(0.15, 0.43, 0.31, 0.85), 5.0)
	draw_line(Vector2(181.0, 62.0), Vector2(260.0, 73.0), Color(0.65, 0.73, 0.43, 0.75), 1.2)
	draw_line(Vector2(260.0, 73.0), Vector2(321.0, 90.0), Color(0.65, 0.73, 0.43, 0.75), 1.2)
	draw_restored_crystal(Vector2(340.0, 89.0), 19.0, Color(0.25, 0.78, 0.55))
	draw_restored_crystal(Vector2(374.0, 83.0), 27.0, Color(0.39, 0.86, 0.63))
	draw_restored_crystal(Vector2(405.0, 97.0), 16.0, Color(0.72, 0.72, 0.43))

	for index in range(5):
		var x := 333.0 + float(index) * 19.0
		var sway := sin(elapsed * 1.0 + float(index) * 0.8) * 2.0
		draw_line(
			Vector2(x, 100.0),
			Vector2(x + sway, 88.0 - float(index % 2) * 3.0),
			Color(0.53, 0.76, 0.45, 0.86),
			1.8
		)
		draw_circle(Vector2(x + sway, 87.0 - float(index % 2) * 3.0), 1.5, Color(0.82, 0.77, 0.49, 0.9))


func draw_island_growth_link() -> void:
	var pulse := 0.5 + 0.5 * sin(elapsed * 0.8)
	var echo_flight_complete := bool(session_state.get("echo_flight_completed"))
	var alpha := 0.08 + pulse * 0.04
	if echo_flight_complete:
		alpha += 0.1
	draw_polyline(
		PackedVector2Array([
			Vector2(120.0, 67.0), Vector2(115.0, 99.0), Vector2(101.0, 139.0),
			Vector2(89.0, 174.0)
		]),
		Color(0.25, 0.68, 0.47, alpha),
		1.4
	)
	draw_circle(Vector2(102.0, 137.0), 2.0, Color(0.60, 0.78, 0.48, alpha * 1.5))


func draw_restored_crystal(base: Vector2, height: float, color: Color) -> void:
	draw_circle(base + Vector2(0.0, -height * 0.35), height * 1.1, Color(color.r, color.g, color.b, 0.08))
	draw_colored_polygon(
		PackedVector2Array([
			base + Vector2(0.0, -height),
			base + Vector2(height * 0.30, -height * 0.42),
			base + Vector2(height * 0.24, 0.0),
			base + Vector2(-height * 0.22, 0.0),
			base + Vector2(-height * 0.30, -height * 0.42)
		]),
		color
	)
	draw_line(
		base + Vector2(0.0, -height * 0.82),
		base + Vector2(-height * 0.06, -height * 0.14),
		Color(0.88, 0.96, 0.70, 0.83),
		1.0
	)


func draw_first_presence_foreshadow() -> void:
	var silhouette_base := Vector2(535.0, -52.0)
	draw_filled_oval(silhouette_base + Vector2(0.0, 5.0), Vector2(34.0, 7.0), Color(0.025, 0.09, 0.11, 0.66))
	draw_colored_polygon(
		PackedVector2Array([
			silhouette_base + Vector2(-8.0, 3.0), silhouette_base + Vector2(-6.0, -12.0),
			silhouette_base + Vector2(0.0, -19.0), silhouette_base + Vector2(7.0, -11.0),
			silhouette_base + Vector2(10.0, 3.0), silhouette_base + Vector2(2.0, 8.0)
		]),
		Color(0.025, 0.075, 0.095, 0.82)
	)
	draw_circle(silhouette_base + Vector2(1.0, -19.0), 4.0, Color(0.035, 0.09, 0.11, 0.9))
	draw_circle(silhouette_base + Vector2(3.0, -19.0), 0.9, Color(0.78, 0.79, 0.54, 0.76))

func draw_surface_details() -> void:
	draw_line(Vector2(-270.0, 75.0), Vector2(-165.0, 58.0), Color(0.43, 0.43, 0.30, 0.32), 2.0)
	draw_line(Vector2(-165.0, 58.0), Vector2(-87.0, 69.0), Color(0.43, 0.43, 0.30, 0.32), 2.0)
	draw_line(Vector2(-87.0, 69.0), Vector2(-32.0, 90.0), Color(0.43, 0.43, 0.30, 0.32), 2.0)
	draw_line(Vector2(-32.0, 90.0), Vector2(43.0, 91.0), Color(0.43, 0.43, 0.30, 0.32), 2.0)
	draw_line(Vector2(194.0, 38.0), Vector2(250.0, 23.0), Color(0.43, 0.43, 0.30, 0.26), 2.0)
	draw_line(Vector2(250.0, 23.0), Vector2(290.0, 31.0), Color(0.43, 0.43, 0.30, 0.26), 2.0)

	var path_points := PackedVector2Array([
		Vector2(-244.0, 143.0), Vector2(-165.0, 123.0), Vector2(-80.0, 106.0),
		Vector2(5.0, 91.0), Vector2(77.0, 72.0), Vector2(116.0, 56.0)
	])
	draw_polyline(path_points, Color(0.035, 0.12, 0.12, 0.30), 7.0)
	draw_polyline(path_points, Color(0.72, 0.66, 0.43, 0.18), 1.1)

	for index in range(8):
		var x := -255.0 + float(index) * 71.0
		var y := 102.0 + sin(float(index) * 1.8) * 48.0
		draw_filled_oval(Vector2(x, y), Vector2(7.0, 3.5), Color(0.30, 0.34, 0.27, 0.62))
		draw_circle(Vector2(x - 1.0, y - 1.0), 1.2, Color(0.63, 0.58, 0.38, 0.65))

	for index in range(6):
		var x := -214.0 + float(index) * 55.0
		var y := 128.0 - float(index) * 13.5
		var stone_color := Color(0.25, 0.31, 0.25, 0.66)
		draw_filled_oval(Vector2(x, y), Vector2(7.0, 3.2), stone_color)
		draw_line(Vector2(x - 3.0, y - 1.0), Vector2(x + 2.0, y - 1.5), Color(0.72, 0.68, 0.49, 0.34), 0.8)

	for index in range(5):
		var x := -170.0 + float(index) * 90.0
		var y := 201.0 + sin(float(index) * 1.9) * 27.0
		draw_line(Vector2(x, y), Vector2(x + 10.0, y + 34.0), Color(0.18, 0.34, 0.28, 0.70), 2.0)
		draw_circle(Vector2(x + 10.0, y + 34.0), 2.0, Color(0.58, 0.50, 0.34, 0.65))


func draw_plants() -> void:
	for index in range(9):
		var x := -295.0 + float(index) * 73.0
		var y := 73.0 + sin(float(index) * 2.6) * 57.0
		if absf(x - CORE_POSITION.x) < 70.0:
			continue
		draw_swaying_plant(Vector2(x, y), index)

	for index in range(6):
		var x := -320.0 + float(index) * 128.0
		var y := 40.0 + cos(float(index) * 2.0) * 52.0
		var breathing := 1.0 + sin(elapsed * 0.65 + float(index)) * 0.018
		draw_circle(Vector2(x, y), 11.0 * breathing, Color(0.11, 0.27, 0.20))
		draw_circle(Vector2(x - 4.0, y - 4.0), 6.0 * breathing, Color(0.17, 0.35, 0.24))


func draw_swaying_plant(base: Vector2, index: int) -> void:
	var phase := float(index) * 1.7
	var sway := sin(elapsed * 0.9 + phase) * 0.055
	draw_set_transform(base, sway)
	draw_line(Vector2.ZERO, Vector2(-3.0, -15.0), Color(0.27, 0.47, 0.31), 2.0)
	draw_line(Vector2(-2.0, -8.0), Vector2(-10.0, -13.0), Color(0.36, 0.55, 0.34), 2.0)
	draw_line(Vector2(-2.0, -9.0), Vector2(6.0, -15.0), Color(0.43, 0.58, 0.35), 2.0)
	draw_circle(Vector2(-3.0, -17.0), 2.0, Color(0.82, 0.68, 0.38))
	draw_set_transform(Vector2.ZERO, 0.0)


func draw_origin_core() -> void:
	var is_restored := bool(session_state.get("origin_core_restored"))
	var restoration_strength := 1.0 if is_restored else 0.0
	var player_proximity := 0.0
	if is_instance_valid(player):
		var distance_to_core := to_local(player.global_position).distance_to(CORE_POSITION)
		player_proximity = 1.0 - clampf(distance_to_core / 190.0, 0.0, 1.0)
	if core_restoration_animation_active:
		var progress := clampf(core_restoration_elapsed / CORE_RESTORATION_ANIMATION_DURATION, 0.0, 1.0)
		restoration_strength = progress * progress * (3.0 - 2.0 * progress)
	var idle_breath := 0.5 + 0.5 * sin(elapsed * 0.75)
	var pulse := 1.0 + sin(elapsed * (1.8 + player_proximity * 0.5)) * (
		0.045 + restoration_strength * 0.025 + player_proximity * 0.025
	)
	if core_restoration_animation_active:
		pulse += sin(core_restoration_elapsed * 4.0) * 0.035 * restoration_strength
	var glow_size := 1.0 + restoration_strength * 0.26 + player_proximity * 0.08
	var glow_alpha := 0.032 + idle_breath * 0.012 + restoration_strength * 0.12 + player_proximity * 0.025
	draw_circle(
		CORE_POSITION + Vector2(0.0, 4.0),
		59.0 * pulse * glow_size,
		Color(0.09, 0.63, 0.40, glow_alpha * 0.72)
	)
	draw_circle(
		CORE_POSITION + Vector2(0.0, 4.0),
		42.0 * pulse * glow_size,
		Color(0.12, 0.79, 0.48, glow_alpha * 1.1)
	)
	draw_circle(CORE_POSITION + Vector2(0.0, 30.0), 34.0, Color(0.035, 0.13, 0.11, 0.52))

	for index in range(3):
		var idle_ring_breath := 1.0 + sin(elapsed * 0.65 + float(index) * 0.4) * (0.012 + restoration_strength * 0.012)
		var radius := (34.0 + float(index) * 8.0) * idle_ring_breath
		radius *= 1.0 + restoration_strength * 0.12
		var alpha := 0.42 - float(index) * 0.12 + idle_breath * 0.04
		alpha += restoration_strength * 0.3
		var orbit := PackedVector2Array()
		for point_index in range(49):
			var angle := TAU * float(point_index) / 48.0
			orbit.append(CORE_POSITION + Vector2(cos(angle) * radius, sin(angle) * radius * 0.48))
		var ring_color := Color(0.54, 0.76, 0.45).lerp(Color(0.69, 0.88, 0.55), restoration_strength)
		draw_polyline(orbit, Color(ring_color.r, ring_color.g, ring_color.b, alpha), 1.5 + restoration_strength)

	draw_set_transform(CORE_POSITION, 0.0, Vector2(pulse, pulse))
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-23.0, 8.0), Vector2(-14.0, -24.0), Vector2(2.0, -43.0),
			Vector2(20.0, -18.0), Vector2(25.0, 10.0), Vector2(1.0, 34.0)
		]),
		Color(0.035, 0.42, 0.27).lerp(Color(0.06, 0.68, 0.39), restoration_strength)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-14.0, -24.0), Vector2(2.0, -43.0), Vector2(4.0, -4.0), Vector2(-23.0, 8.0)
		]),
		Color(0.13, 0.77, 0.46).lerp(Color(0.38, 0.98, 0.62), restoration_strength)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(2.0, -43.0), Vector2(20.0, -18.0), Vector2(25.0, 10.0), Vector2(4.0, -4.0)
		]),
		Color(0.33, 0.91, 0.58).lerp(Color(0.72, 1.0, 0.77), restoration_strength)
	)
	draw_line(
		Vector2(2.0, -43.0), Vector2(4.0, -4.0),
		Color(0.80, 0.97, 0.67, 0.85 + restoration_strength * 0.15), 1.5
	)
	draw_circle(Vector2(-8.0, -18.0), 4.0, Color(0.82, 0.97, 0.68, 0.78 + restoration_strength * 0.22))
	draw_circle(Vector2(0.0, -53.0), 2.0 + restoration_strength, Color(0.94, 0.81, 0.48))
	draw_set_transform(Vector2.ZERO, 0.0)

	var mote_count := 2 + roundi(restoration_strength * 3.0)
	for index in range(mote_count):
		var angle := elapsed * (0.24 + restoration_strength * 0.18) + float(index) * TAU / float(mote_count)
		var mote_position := CORE_POSITION + Vector2(cos(angle) * 54.0, sin(angle) * 30.0)
		var mote_alpha := 0.20 + restoration_strength * 0.32
		draw_circle(mote_position, 3.2, Color(0.18, 0.75, 0.50, mote_alpha * 0.18))
		draw_circle(mote_position, 1.15, Color(0.78, 0.92, 0.61, mote_alpha))


func draw_restoration_energy_wave() -> void:
	if not core_restoration_animation_active:
		return

	var progress := clampf(core_restoration_elapsed / CORE_RESTORATION_ANIMATION_DURATION, 0.0, 1.0)
	var eased_progress := progress * progress * (3.0 - 2.0 * progress)
	var radius := lerpf(20.0, 540.0, eased_progress)
	var alpha := (1.0 - progress) * 0.32
	draw_set_transform(CORE_POSITION + Vector2(0.0, 4.0), 0.0, Vector2(1.0, 0.52))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 96, Color(0.31, 0.91, 0.69, alpha), 3.0, true)
	draw_arc(Vector2.ZERO, radius - 13.0, 0.0, TAU, 96, Color(0.79, 0.84, 0.53, alpha * 0.55), 1.5, true)
	draw_set_transform(Vector2.ZERO, 0.0)


func draw_ambient_motes() -> void:
	var player_position := to_local(player.global_position) if is_instance_valid(player) else Vector2(INF, INF)
	var restored_glow := 1.0 if bool(session_state.get("origin_core_restored")) else 0.0
	for index in range(AMBIENT_PARTICLE_ANCHORS.size()):
		var phase := float(index) * 1.37
		var drift := Vector2(
			sin(elapsed * 0.09 + phase) * 18.0,
			sin(elapsed * 0.12 + phase * 1.6) * 11.0
		)
		var mote_position: Vector2 = AMBIENT_PARTICLE_ANCHORS[index] + drift
		var alpha := 0.12 + (0.5 + 0.5 * sin(elapsed * 0.8 + phase)) * (0.08 + restored_glow * 0.09)
		if is_instance_valid(player):
			var distance_from_player := mote_position.distance_to(player_position)
			var fade := clampf((distance_from_player - 44.0) / 46.0, 0.0, 1.0)
			fade = fade * fade * (3.0 - 2.0 * fade)
			alpha *= fade

		draw_circle(mote_position, 4.5, Color(0.22, 0.57, 0.47, alpha * 0.10))
		draw_circle(mote_position, 1.2, Color(0.57, 0.81, 0.67, alpha))
		if index % 3 == 0:
			draw_circle(mote_position + Vector2(1.0, -1.0), 0.7, Color(0.84, 0.72, 0.48, alpha * 0.65))

	if restored_glow > 0.0:
		for index in range(6):
			var phase := elapsed * 0.7 + float(index) * 1.04
			var position := Vector2(305.0 + float(index) * 20.0, 74.0 + sin(phase) * 17.0)
			var alpha := 0.22 + (0.5 + 0.5 * sin(phase * 1.7)) * 0.24
			draw_circle(position, 3.0, Color(0.23, 0.80, 0.58, alpha * 0.20))
			draw_circle(position, 1.1, Color(0.73, 0.91, 0.65, alpha))


func draw_filled_oval(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for index in range(49):
		var angle := TAU * float(index) / 48.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)
