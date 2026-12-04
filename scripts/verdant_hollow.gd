extends Node2D

const ARRIVAL_CENTER := Vector2(-460.0, 40.0)
const ARRIVAL_RADIUS := Vector2(170.0, 95.0)
const CENTRAL_CENTER := Vector2(0.0, 20.0)
const CENTRAL_RADIUS := Vector2(230.0, 125.0)
const OVERLOOK_CENTER := Vector2(50.0, -215.0)
const OVERLOOK_RADIUS := Vector2(145.0, 82.0)
const GROVE_CENTER := Vector2(455.0, 36.0)
const GROVE_RADIUS := Vector2(165.0, 92.0)

const BRIDGE_WEST := Rect2(-315.0, 4.0, 145.0, 52.0)
const BRIDGE_NORTH := Rect2(6.0, -165.0, 62.0, 115.0)
const BRIDGE_EAST := Rect2(190.0, 4.0, 140.0, 52.0)

const DIALOGUE_PAUSE := 2.45
const RESTORATION_DURATION := 5.8
const MYSTICAL_TREE_HEART := Vector2(0.0, -124.0)

const AMBIENT_SPORE_ANCHORS := [
	Vector2(-540.0, -40.0),
	Vector2(-380.0, -65.0),
	Vector2(-240.0, -32.0),
	Vector2(-120.0, -90.0),
	Vector2(18.0, -135.0),
	Vector2(130.0, -245.0),
	Vector2(165.0, -68.0),
	Vector2(290.0, -20.0),
	Vector2(435.0, -62.0),
	Vector2(560.0, -24.0),
	Vector2(-60.0, 115.0),
	Vector2(465.0, 108.0)
]

const FAR_FOREST_GROUND := [
	Vector2(-1350.0, 132.0), Vector2(-1120.0, 116.0), Vector2(-860.0, 130.0),
	Vector2(-600.0, 114.0), Vector2(-340.0, 128.0), Vector2(0.0, 118.0),
	Vector2(260.0, 132.0), Vector2(520.0, 115.0), Vector2(800.0, 129.0),
	Vector2(1080.0, 117.0), Vector2(1350.0, 130.0)
]
const NEAR_FOREST_GROUND := [
	Vector2(-1350.0, 166.0), Vector2(-1040.0, 151.0), Vector2(-760.0, 166.0),
	Vector2(-480.0, 149.0), Vector2(-200.0, 161.0), Vector2(80.0, 148.0),
	Vector2(360.0, 164.0), Vector2(640.0, 150.0), Vector2(920.0, 165.0),
	Vector2(1160.0, 152.0), Vector2(1350.0, 163.0)
]
const FAR_FOREST_TREES := [
	Vector3(-1120.0, 116.0, 0.88), Vector3(-860.0, 130.0, 0.72),
	Vector3(-600.0, 114.0, 0.93), Vector3(-340.0, 128.0, 0.78),
	Vector3(260.0, 132.0, 0.87), Vector3(520.0, 115.0, 0.74),
	Vector3(800.0, 129.0, 0.95), Vector3(1080.0, 117.0, 0.80)
]
const NEAR_FOREST_TREES := [
	Vector3(-1040.0, 151.0, 1.08), Vector3(-760.0, 166.0, 1.22),
	Vector3(-480.0, 149.0, 0.98), Vector3(-200.0, 161.0, 1.12),
	Vector3(360.0, 164.0, 1.18), Vector3(640.0, 150.0, 1.02),
	Vector3(920.0, 165.0, 1.20), Vector3(1160.0, 152.0, 1.06)
]

var elapsed := 0.0
var dialogue_stage := -1
var dialogue_elapsed := 0.0
var dialogue_lines: Array[String] = []
var dialogue_line_index := 0
var show_quest_prompt_after_dialogue := false
var guardian_dialogue_active := false
var guardian_dialogue_pending_completion := false
var player_physics_was_enabled_before_dialogue := false
var restoration_active := false
var restoration_progress := 0.0
var next_restoration_rune := 0
var restoration_climax_played := false
var enter_was_pressed := false
var narrative_transition: Tween
var quest_prompt_transition: Tween
var restoration_tween: Tween
var restoration_camera_tween: Tween
var quest_prompt_remaining := 0.0
var restoration_camera_original_offset := Vector2.ZERO
var restoration_camera_original_zoom := Vector2.ONE
var player: CharacterBody2D
var environment_camera: Camera2D

@onready var narrative_panel: PanelContainer = $"../Interface/NarrativePanel"
@onready var narrative_caption: Label = $"../Interface/NarrativePanel/Content/Caption"
@onready var narrative_text: Label = $"../Interface/NarrativePanel/Content/Message"
@onready var quest_prompt_panel: PanelContainer = $"../Interface/QuestPromptPanel"
@onready var quest_prompt_title: Label = $"../Interface/QuestPromptPanel/Content/Title"
@onready var quest_prompt_message: Label = $"../Interface/QuestPromptPanel/Content/Message"
@onready var session_state: Node = $"../SessionState"
@onready var bound_guardian: Node2D = $"../BoundStranger"
@onready var mossy_wave_stone: Node2D = $"../MossyWaveStone"
@onready var player_menus: CanvasLayer = $"../PlayerMenus"


func _ready() -> void:
	RealmTransition.current_realm = RealmTransition.VERDANT_HOLLOW_REALM_ID
	AudioManager.set_ambience(&"flight")
	AudioManager.set_core_hum_enabled(true)

	var candidate := get_parent().get_node_or_null("Player")
	if candidate is CharacterBody2D:
		player = candidate
		environment_camera = player.get_node_or_null("Camera2D") as Camera2D
	else:
		push_error("Verdant Hollow requires a CharacterBody2D named 'Player'.")
	if not is_instance_valid(mossy_wave_stone):
		push_error("Verdant Hollow requires its existing MossyWaveStone node.")
	quest_prompt_panel.hide()


func _process(delta: float) -> void:
	elapsed += delta
	var enter_pressed := Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_KP_ENTER)
	var enter_just_pressed := enter_pressed and not enter_was_pressed
	enter_was_pressed = enter_pressed
	if is_instance_valid(player) and is_instance_valid(mossy_wave_stone):
		AudioManager.update_core_hum(
			player.global_position.distance_to(mossy_wave_stone.global_position),
			bool(session_state.get("hollow_core_restored"))
		)
	else:
		AudioManager.update_core_hum(INF, false)

	if dialogue_stage >= 0:
		update_dialogue(delta, enter_just_pressed)
	if quest_prompt_remaining > 0.0:
		quest_prompt_remaining = maxf(quest_prompt_remaining - delta, 0.0)
		if quest_prompt_remaining == 0.0:
			fade_hollow_quest_prompt()

	queue_redraw()


func is_position_walkable(candidate_position: Vector2) -> bool:
	if is_inside_ellipse(candidate_position, ARRIVAL_CENTER, ARRIVAL_RADIUS, 0.94):
		return true
	if is_inside_ellipse(candidate_position, CENTRAL_CENTER, CENTRAL_RADIUS, 0.94):
		return true
	if is_inside_ellipse(candidate_position, OVERLOOK_CENTER, OVERLOOK_RADIUS, 0.94):
		return true
	if is_inside_ellipse(candidate_position, GROVE_CENTER, GROVE_RADIUS, 0.94):
		return true
	if BRIDGE_WEST.has_point(candidate_position):
		return true
	if BRIDGE_NORTH.has_point(candidate_position):
		return true
	if BRIDGE_EAST.has_point(candidate_position):
		return true
	return false


func clamp_walkable_position(candidate_position: Vector2) -> Vector2:
	if is_position_walkable(candidate_position):
		return candidate_position
	var fallback := Vector2(-425.0, 52.0)
	var spawn_marker := get_parent().get_node_or_null("PlayerSpawn") as Node2D
	if is_instance_valid(spawn_marker):
		fallback = spawn_marker.position
	return fallback


func is_inside_ellipse(
	point: Vector2,
	center: Vector2,
	radii: Vector2,
	maximum_radius_squared: float
) -> bool:
	var offset := (point - center) / radii
	return offset.length_squared() <= maximum_radius_squared


func begin_dialogue(caption: String, message: String, followup: String) -> void:
	var lines: Array[String] = [message]
	if not followup.is_empty():
		lines.append(followup)
	begin_dialogue_lines(caption, lines)


func begin_dialogue_lines(caption: String, lines: Array[String]) -> void:
	if dialogue_stage == -1 and is_instance_valid(player):
		player_physics_was_enabled_before_dialogue = player.is_physics_processing()
		if player_physics_was_enabled_before_dialogue:
			player.velocity = Vector2.ZERO
			player.set_physics_process(false)

	narrative_caption.text = caption
	dialogue_lines = lines.duplicate()
	dialogue_line_index = 0
	narrative_text.text = dialogue_lines[dialogue_line_index]
	dialogue_stage = 0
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


func begin_waystone_interaction() -> void:
	if restoration_active or bool(session_state.get("hollow_core_restored")):
		return

	if not bool(session_state.get("hollow_guardian_spoken")):
		begin_dialogue(
			"MOSSY WAVE STONE",
			"The old runes stir, but the Heart's voice is faint.",
			"The trapped guardian may know how to reach it."
		)
		return

	var stabilized_roots := int(session_state.call("get_stabilized_hollow_root_count"))
	if stabilized_roots < 3:
		begin_dialogue(
			"MOSSY WAVE STONE",
			"Its runes answer the three fractured roots.",
			"Calm them all, then return to restore the Heart. (%d / 3)" % stabilized_roots
		)
		return

	start_hollow_restoration()


func start_hollow_restoration() -> void:
	restoration_active = true
	restoration_progress = 0.0
	next_restoration_rune = 0
	restoration_climax_played = false
	lock_player_for_cinematic()
	focus_camera_on_restoration()
	AudioManager.play_sfx(&"core_interact", -20.0, 0.84)
	show_hollow_quest_prompt(
		"A forgotten light travels through the roots.",
		"THE HEART REMEMBERS",
		2.8
	)
	restoration_tween = create_tween()
	restoration_tween.tween_method(
		set_restoration_progress,
		0.0,
		1.0,
		RESTORATION_DURATION
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	restoration_tween.finished.connect(finish_hollow_restoration)


func set_restoration_progress(progress: float) -> void:
	restoration_progress = clampf(progress, 0.0, 1.0)
	while next_restoration_rune < 4 and restoration_progress >= float(next_restoration_rune + 1) * 0.13:
		AudioManager.play_sfx(
			StringName("rune_%d" % next_restoration_rune),
			-22.0,
			0.84 + float(next_restoration_rune) * 0.08
		)
		next_restoration_rune += 1
	if restoration_progress >= 0.84 and not restoration_climax_played:
		restoration_climax_played = true
		AudioManager.play_sfx(&"core_restoration", -11.0, 0.92)
	queue_redraw()


func lock_player_for_cinematic() -> void:
	if is_instance_valid(player) and player.is_physics_processing():
		player_physics_was_enabled_before_dialogue = true
		player.velocity = Vector2.ZERO
		player.set_physics_process(false)


func restore_player_after_cinematic() -> void:
	if is_instance_valid(player) and player_physics_was_enabled_before_dialogue:
		player.velocity = Vector2.ZERO
		player.set_physics_process(true)
	player_physics_was_enabled_before_dialogue = false


func focus_camera_on_restoration() -> void:
	if not is_instance_valid(environment_camera):
		return
	restoration_camera_original_offset = environment_camera.offset
	restoration_camera_original_zoom = environment_camera.zoom
	var focus_point := (get_waystone_position() + MYSTICAL_TREE_HEART) * 0.5
	var target_offset := focus_point - environment_camera.global_position
	restoration_camera_tween = create_tween().set_parallel(true)
	restoration_camera_tween.tween_property(
		environment_camera,
		"offset",
		target_offset,
		0.9
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	restoration_camera_tween.tween_property(
		environment_camera,
		"zoom",
		restoration_camera_original_zoom * 1.08,
		0.9
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func restore_camera_after_restoration() -> void:
	if not is_instance_valid(environment_camera):
		return
	restoration_camera_tween = create_tween().set_parallel(true)
	restoration_camera_tween.tween_property(
		environment_camera,
		"offset",
		restoration_camera_original_offset,
		0.8
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	restoration_camera_tween.tween_property(
		environment_camera,
		"zoom",
		restoration_camera_original_zoom,
		0.8
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func finish_hollow_restoration() -> void:
	restoration_active = false
	restoration_progress = 1.0
	if (
		not bool(session_state.call("restore_hollow_core"))
		and not bool(session_state.get("hollow_core_restored"))
	):
		push_error("The Mystical Core restoration could not be committed.")
		restore_player_after_cinematic()
		restore_camera_after_restoration()
		return

	if is_instance_valid(bound_guardian) and bound_guardian.has_method("play_release_animation"):
		bound_guardian.call("play_release_animation")
	restore_camera_after_restoration()
	if is_instance_valid(player_menus):
		player_menus.call(
			"show_milestone_notification",
			"THE FOREST REMEMBERS",
			"SDG 15 — LIFE ON LAND\nYou restored the Heart and freed the Guardian."
		)
	show_hollow_quest_prompt("A Heart Fragment was added to your inventory.")
	AudioManager.play_sfx(&"core_pulse", -10.0, 1.12)
	guardian_dialogue_active = true
	restore_player_after_cinematic()
	begin_dialogue_lines(
		"THE HEART REMEMBERS",
		[
			"You have brought the Heart back.",
			"Life is returning through every root.",
			"I remember now—and I am free.",
			"Take this Heart Fragment. Let it carry life back to Origin."
		]
	)


func get_waystone_position() -> Vector2:
	if is_instance_valid(mossy_wave_stone):
		return to_local(mossy_wave_stone.global_position)
	return Vector2(560.0, 72.0)


func begin_bound_stranger_dialogue() -> void:
	var quest_started := bool(session_state.get("hollow_heart_quest_started"))
	if not quest_started:
		session_state.call("begin_hollow_heart_quest")

	guardian_dialogue_active = true
	if bool(session_state.get("hollow_core_restored")):
		AudioManager.play_sfx(&"core_pulse", -20.0, 1.04)
		begin_dialogue_lines(
			"THE FREE GUARDIAN",
			["The Heart's light is alive again. Carry its memory gently to Origin."]
		)
		return

	if not bool(session_state.get("hollow_guardian_spoken")):
		guardian_dialogue_pending_completion = true
		show_quest_prompt_after_dialogue = true
		AudioManager.play_sfx(&"auren_emerge", -22.0, 0.92)
		var first_encounter: Array[String] = [
			"Can you hear me? The Heart is failing.",
			"I remember this forest alive—with every root and wing connected.",
			"Now the Heart is bound. Its pain drains the life around us.",
			"I cannot leave while it falters.",
			"Help me calm its fractured roots. Then we can restore the Heart together."
		]
		begin_dialogue_lines("THE HEART OF THE HOLLOW", first_encounter)
		return

	show_quest_prompt_after_dialogue = false
	var stabilized_roots := int(session_state.call("get_stabilized_hollow_root_count"))
	var follow_up := (
		"The Heart has quieted, but the roots still hold me. Steady them, and we can free it."
		if stabilized_roots >= 3
		else "The fractured roots still drain the Mystical Core. Calm them to restore the forest."
	)
	AudioManager.play_sfx(&"core_pulse", -24.0, 0.88)
	begin_dialogue_lines("THE TRAPPED GUARDIAN", [follow_up])


func begin_root_discovery_dialogue() -> void:
	AudioManager.play_sfx(&"rune_wrong", -23.0, 0.96)
	begin_dialogue(
		"FRACTURED ROOT",
		"The root shudders as the failing Heart pulses.",
		"The trapped Guardian may know how the forest can be restored."
	)


func on_hollow_root_stabilized() -> void:
	var stabilized_roots := int(session_state.call("get_stabilized_hollow_root_count"))
	var prompt_message := (
		"The roots are steady. Return to the Mossy Wave Stone to restore the Heart."
		if stabilized_roots >= 3
		else "A root has steadied (%d / 3). Find the remaining fractured roots." % stabilized_roots
	)
	show_hollow_quest_prompt(prompt_message)


func show_hollow_quest_prompt(
	message: String,
	title: String = "THE HEART OF THE HOLLOW",
	duration: float = 6.0
) -> void:
	if is_instance_valid(quest_prompt_transition) and quest_prompt_transition.is_running():
		quest_prompt_transition.kill()
	quest_prompt_title.text = title
	quest_prompt_message.text = message
	quest_prompt_panel.modulate.a = 0.0
	quest_prompt_panel.show()
	quest_prompt_transition = create_tween()
	quest_prompt_transition.tween_property(quest_prompt_panel, "modulate:a", 1.0, 0.2)
	quest_prompt_remaining = duration


func fade_hollow_quest_prompt() -> void:
	quest_prompt_transition = create_tween()
	quest_prompt_transition.tween_property(quest_prompt_panel, "modulate:a", 0.0, 0.35)
	quest_prompt_transition.finished.connect(quest_prompt_panel.hide)


func update_dialogue(delta: float, enter_just_pressed: bool) -> void:
	var advance_pressed := Input.is_action_just_pressed("interact") or enter_just_pressed
	if dialogue_line_index < dialogue_lines.size() - 1:
		dialogue_elapsed += delta
		if advance_pressed or dialogue_elapsed >= DIALOGUE_PAUSE:
			dialogue_line_index += 1
			dialogue_elapsed = 0.0
			narrative_text.text = dialogue_lines[dialogue_line_index]
	elif advance_pressed:
		dialogue_stage = -1
		dialogue_lines.clear()
		if is_instance_valid(narrative_transition) and narrative_transition.is_running():
			narrative_transition.kill()
		narrative_transition = create_tween()
		narrative_transition.tween_property(
			narrative_panel,
			"modulate:a",
			0.0,
			0.14
		).set_trans(Tween.TRANS_SINE)
		narrative_transition.finished.connect(
			finish_narrative_close.bind(show_quest_prompt_after_dialogue)
		)
		show_quest_prompt_after_dialogue = false


func finish_narrative_close(show_quest_prompt: bool = false) -> void:
	narrative_panel.hide()
	narrative_panel.modulate.a = 1.0
	guardian_dialogue_active = false
	if guardian_dialogue_pending_completion:
		guardian_dialogue_pending_completion = false
		session_state.call("mark_hollow_guardian_spoken")
	if is_instance_valid(player) and player_physics_was_enabled_before_dialogue:
		player.velocity = Vector2.ZERO
		player.set_physics_process(true)
	player_physics_was_enabled_before_dialogue = false
	if show_quest_prompt:
		show_hollow_quest_prompt(
			"Discover what is weakening the Mystical Core. Examine its fractured roots."
		)


func _draw() -> void:
	var far_parallax_offset := get_camera_parallax_offset(0.14)
	var near_parallax_offset := get_camera_parallax_offset(0.34)
	draw_distant_monoliths(far_parallax_offset)
	draw_ancient_forest_silhouettes(far_parallax_offset, near_parallax_offset)
	draw_forest_mist(far_parallax_offset, near_parallax_offset)
	draw_bridges()
	draw_terrace_platform(OVERLOOK_CENTER, OVERLOOK_RADIUS, 1.0)
	draw_terrace_platform(ARRIVAL_CENTER, ARRIVAL_RADIUS, 1.0)
	draw_terrace_platform(GROVE_CENTER, GROVE_RADIUS, 1.0)
	draw_terrace_platform(CENTRAL_CENTER, CENTRAL_RADIUS, 1.15)
	draw_central_sanctuary_ring()
	draw_mystical_tree()
	draw_grove_shrine()
	draw_verdant_flora()
	draw_waystone()
	draw_restoration_energy()
	draw_ambient_spores()


func get_camera_parallax_offset(camera_depth: float) -> Vector2:
	if not is_instance_valid(environment_camera):
		return Vector2.ZERO
	return to_local(environment_camera.global_position) * (1.0 - camera_depth)


func draw_distant_monoliths(parallax_offset: Vector2) -> void:
	var silhouettes := [
		Vector2(-740.0, -180.0),
		Vector2(-320.0, -320.0),
		Vector2(290.0, -295.0),
		Vector2(730.0, -175.0),
		Vector2(-650.0, 260.0),
		Vector2(660.0, 240.0)
	]
	for index in range(silhouettes.size()):
		var base: Vector2 = silhouettes[index]
		var bob := sin(elapsed * 0.35 + float(index) * 1.4) * 4.0
		var pos := base + parallax_offset + Vector2(0.0, bob)
		draw_colored_polygon(
			PackedVector2Array([
				pos + Vector2(-26.0, 12.0),
				pos + Vector2(-18.0, -34.0),
				pos + Vector2(0.0, -48.0),
				pos + Vector2(19.0, -28.0),
				pos + Vector2(24.0, 14.0),
				pos + Vector2(2.0, 32.0)
			]),
			Color(0.018, 0.052, 0.072, 0.56)
		)
		draw_circle(pos + Vector2(0.0, -18.0), 2.0, Color(0.40, 0.78, 0.58, 0.28))
		draw_circle(pos + Vector2(12.0, -28.0), 1.2, Color(0.80, 0.74, 0.45, 0.24))


func draw_ancient_forest_silhouettes(
	far_offset: Vector2,
	near_offset: Vector2
) -> void:
	draw_forest_ground(
		FAR_FOREST_GROUND,
		far_offset,
		Color(0.024, 0.086, 0.103, 0.60),
		Color(0.14, 0.35, 0.35, 0.18)
	)
	draw_forest_layer(
		FAR_FOREST_TREES,
		far_offset,
		Color(0.022, 0.077, 0.092, 0.68),
		Color(0.030, 0.116, 0.122, 0.55),
		Color(0.10, 0.28, 0.27, 0.42),
		Color(0.11, 0.31, 0.27, 0.36)
	)
	draw_forest_ground(
		NEAR_FOREST_GROUND,
		near_offset,
		Color(0.014, 0.052, 0.069, 0.82),
		Color(0.10, 0.28, 0.28, 0.22)
	)
	draw_forest_layer(
		NEAR_FOREST_TREES,
		near_offset,
		Color(0.015, 0.061, 0.074, 0.86),
		Color(0.023, 0.092, 0.091, 0.78),
		Color(0.075, 0.23, 0.23, 0.68),
		Color(0.13, 0.35, 0.29, 0.52)
	)


func draw_forest_ground(
	ridge_points: Array,
	offset: Vector2,
	ground_color: Color,
	ridge_color: Color
) -> void:
	var ridge := PackedVector2Array()
	var ground := PackedVector2Array()
	for point_value in ridge_points:
		var point: Vector2 = point_value + offset
		ridge.append(point)
		ground.append(point)

	var last_point: Vector2 = ridge_points[ridge_points.size() - 1] + offset
	var first_point: Vector2 = ridge_points[0] + offset
	ground.append(Vector2(last_point.x, 700.0))
	ground.append(Vector2(first_point.x, 700.0))
	draw_colored_polygon(ground, ground_color)
	draw_polyline(ridge, ridge_color, 2.0, true)


func draw_forest_layer(
	trees: Array,
	offset: Vector2,
	trunk_color: Color,
	canopy_color: Color,
	root_color: Color,
	vegetation_color: Color
) -> void:
	for index in range(trees.size()):
		var tree_data: Vector3 = trees[index]
		var base := Vector2(tree_data.x, tree_data.y) + offset
		var size_scale := tree_data.z
		var height := (252.0 + float(index % 3) * 42.0) * size_scale
		var trunk_width := (15.0 + float(index % 3) * 3.0) * size_scale
		var base_width := trunk_width * 1.45
		var sway := sin(elapsed * 0.20 + float(index) * 1.6) * 3.0 * size_scale

		draw_filled_oval(
			base + Vector2(0.0, 5.0 * size_scale),
			Vector2(base_width * 2.2, 5.0 * size_scale),
			Color(0.004, 0.018, 0.027, 0.48)
		)
		draw_colored_polygon(
			PackedVector2Array([
				base + Vector2(-base_width, 5.0 * size_scale),
				base + Vector2(-trunk_width * 0.70, -height * 0.42),
				base + Vector2(-trunk_width * 0.34 + sway, -height),
				base + Vector2(trunk_width * 0.26 + sway, -height * 0.94),
				base + Vector2(trunk_width * 0.62, -height * 0.40),
				base + Vector2(base_width, 5.0 * size_scale)
			]),
			trunk_color
		)

		draw_line(
			base + Vector2(sway, -height * 0.46),
			base + Vector2(-trunk_width * 3.6 + sway, -height * 0.72),
			canopy_color,
			trunk_width * 0.38
		)
		draw_line(
			base + Vector2(sway, -height * 0.58),
			base + Vector2(trunk_width * 3.4 + sway, -height * 0.81),
			canopy_color,
			trunk_width * 0.32
		)

		for crown_index in range(3):
			var crown_offset := float(crown_index - 1) * trunk_width * 3.4
			var crown_center := base + Vector2(
				crown_offset + sway,
				-height + 10.0 * size_scale + absf(crown_offset) * 0.12
			)
			draw_filled_oval(
				crown_center,
				Vector2(
					(70.0 + float(crown_index % 2) * 20.0) * size_scale,
					(39.0 + float(index % 2) * 11.0) * size_scale
				),
				canopy_color
			)

		draw_line(
			base + Vector2(-trunk_width * 0.22, 1.0 * size_scale),
			base + Vector2(-base_width * 1.9, 8.0 * size_scale),
			root_color,
			maxf(2.0, trunk_width * 0.22)
		)
		draw_line(
			base + Vector2(trunk_width * 0.22, 1.0 * size_scale),
			base + Vector2(base_width * 1.8, 7.0 * size_scale),
			root_color,
			maxf(2.0, trunk_width * 0.20)
		)
		draw_line(
			base + Vector2(0.0, 0.0),
			base + Vector2(0.0, 10.0 * size_scale),
			root_color,
			maxf(2.0, trunk_width * 0.28)
		)

		for side: float in [-1.0, 1.0]:
			var grass_base := base + Vector2(side * base_width * 1.55, 3.0 * size_scale)
			var grass_height := (9.0 + float(index % 3) * 2.0) * size_scale
			draw_line(
				grass_base,
				grass_base + Vector2(side * 4.0, -grass_height),
				vegetation_color,
				1.8 * size_scale
			)
			draw_line(
				grass_base + Vector2(-side * 2.0, 0.0),
				grass_base + Vector2(-side * 6.0, -grass_height * 0.72),
				vegetation_color,
				1.5 * size_scale
			)


func draw_forest_mist(far_offset: Vector2, near_offset: Vector2) -> void:
	for band in range(3):
		var phase := elapsed * 0.12 + float(band) * 2.1
		var layer_offset := far_offset if band == 0 else near_offset
		var center := Vector2(
			sin(phase) * 55.0 + float(band - 1) * 360.0,
			6.0 + float(band) * 36.0 + cos(phase * 0.8) * 8.0
		) + layer_offset
		draw_filled_oval(
			center,
			Vector2(320.0 + float(band % 2) * 80.0, 26.0 + float(band % 2) * 8.0),
			Color(0.15, 0.48, 0.43, 0.055)
		)


func draw_mystical_tree() -> void:
	var dialogue_energy := 1.0 if guardian_dialogue_active else 0.0
	var restoration_strength := get_core_restore_visual_strength()
	var pulse := clampf(
		0.5 + 0.5 * sin(elapsed * (1.25 + dialogue_energy * 0.55)) + restoration_strength * 0.24,
		0.0,
		1.0
	)
	var heart := MYSTICAL_TREE_HEART
	var canopy_center := Vector2(-4.0, -253.0 + sin(elapsed * 0.28) * 2.0)
	draw_filled_oval(canopy_center, Vector2(174.0, 72.0), Color(0.015, 0.092, 0.078, 0.92))
	draw_filled_oval(canopy_center + Vector2(-58.0, 14.0), Vector2(95.0, 58.0), Color(0.025, 0.14, 0.108, 0.94))
	draw_filled_oval(canopy_center + Vector2(62.0, 9.0), Vector2(105.0, 62.0), Color(0.021, 0.12, 0.104, 0.94))
	draw_filled_oval(canopy_center + Vector2(4.0, -31.0), Vector2(82.0, 47.0), Color(0.033, 0.17, 0.122, 0.94))

	for branch_side: float in [-1.0, 1.0]:
		var branch_sway := sin(elapsed * 0.5 + branch_side) * 4.0
		draw_line(
			Vector2(branch_side * 20.0, -164.0),
			Vector2(branch_side * 102.0 + branch_sway, -237.0),
			Color(0.028, 0.12, 0.105, 0.98),
			24.0
		)
		draw_line(
			Vector2(branch_side * 82.0 + branch_sway, -222.0),
			Vector2(branch_side * 148.0 + branch_sway, -257.0),
			Color(0.031, 0.14, 0.116, 0.98),
			12.0
		)

	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-47.0, 44.0), Vector2(-68.0, 16.0), Vector2(-47.0, -28.0),
			Vector2(-57.0, -76.0), Vector2(-37.0, -112.0), Vector2(-43.0, -163.0),
			Vector2(-24.0, -200.0), Vector2(-6.0, -271.0), Vector2(15.0, -226.0),
			Vector2(34.0, -194.0), Vector2(24.0, -148.0), Vector2(52.0, -112.0),
			Vector2(38.0, -72.0), Vector2(62.0, -31.0), Vector2(47.0, 12.0),
			Vector2(61.0, 42.0), Vector2(23.0, 56.0), Vector2(-17.0, 52.0)
		]),
		Color(0.036, 0.13, 0.116, 1.0)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-29.0, 22.0), Vector2(-40.0, -21.0), Vector2(-22.0, -62.0),
			Vector2(-30.0, -110.0), Vector2(-9.0, -155.0), Vector2(-8.0, -222.0),
			Vector2(6.0, -246.0), Vector2(10.0, -172.0), Vector2(3.0, -129.0),
			Vector2(21.0, -88.0), Vector2(12.0, -42.0), Vector2(31.0, 6.0),
			Vector2(25.0, 30.0)
		]),
		Color(0.058, 0.19, 0.153, 0.96)
	)

	var root_paths := [
		PackedVector2Array([
			Vector2(-12.0, 8.0), Vector2(-48.0, 30.0), Vector2(-88.0, 45.0),
			Vector2(-116.0, 61.0), Vector2(-151.0, 63.0)
		]),
		PackedVector2Array([
			Vector2(16.0, 12.0), Vector2(50.0, 34.0), Vector2(91.0, 45.0),
			Vector2(116.0, 63.0), Vector2(155.0, 64.0)
		]),
		PackedVector2Array([
			Vector2(0.0, 19.0), Vector2(-5.0, 45.0), Vector2(8.0, 72.0),
			Vector2(2.0, 96.0), Vector2(0.0, 111.0)
		])
	]
	for root_path: PackedVector2Array in root_paths:
		draw_polyline(root_path, Color(0.024, 0.095, 0.092, 1.0), 19.0, true)
		draw_polyline(
			root_path,
			Color(0.09, 0.37, 0.31, 0.65 + dialogue_energy * 0.12 + restoration_strength * 0.18),
			7.0 + dialogue_energy * 0.7 + restoration_strength * 1.5,
			true
		)
		draw_polyline(
			root_path,
			Color(
				0.36,
				0.91,
				0.67,
				clampf(
					0.38 + pulse * 0.42 + dialogue_energy * 0.12 + restoration_strength * 0.18,
					0.0,
					1.0
				)
			),
			1.8 + dialogue_energy * 0.5 + restoration_strength * 1.2,
			true
		)

	draw_circle(
		heart,
		58.0 + pulse * 8.0 + dialogue_energy * 5.0,
		Color(
			0.22,
			0.88,
			0.63,
			0.045 + pulse * 0.035 + dialogue_energy * 0.018 + restoration_strength * 0.07
		)
	)
	draw_circle(
		heart,
		34.0 + pulse * 4.0 + dialogue_energy * 3.0,
		Color(
			0.28,
			0.91,
			0.66,
			0.085 + pulse * 0.07 + dialogue_energy * 0.025 + restoration_strength * 0.09
		)
	)
	draw_circle(
		heart,
		16.0 + pulse * 2.0 + restoration_strength * 5.0,
		Color(0.62, 1.0, 0.76, 0.16 + pulse * 0.2 + restoration_strength * 0.1)
	)
	draw_circle(
		heart,
		7.0 + pulse + restoration_strength * 2.0,
		Color(0.84, 1.0, 0.82, 0.6 + pulse * 0.3)
	)

	for vein_index in range(5):
		var side := -1.0 if vein_index % 2 == 0 else 1.0
		var start_y := -113.0 - float(vein_index) * 18.0
		var sway := sin(elapsed * 0.85 + float(vein_index)) * 4.0
		var vein := PackedVector2Array([
			heart + Vector2(0.0, 12.0),
			Vector2(side * (9.0 + float(vein_index) * 4.0) + sway, start_y),
			Vector2(side * (24.0 + float(vein_index % 3) * 7.0), start_y - 37.0),
			Vector2(side * (9.0 + float(vein_index) * 6.0), start_y - 78.0)
		])
		draw_polyline(
			vein,
			Color(0.21, 0.78, 0.56, 0.24 + pulse * 0.2 + restoration_strength * 0.32),
			5.0 + restoration_strength * 1.2,
			true
		)
		draw_polyline(
			vein,
			Color(0.60, 1.0, 0.75, 0.55 + pulse * 0.4),
			1.5 + restoration_strength * 1.0,
			true
		)

	for crystal_index in range(4):
		var crystal_side := -1.0 if crystal_index % 2 == 0 else 1.0
		var crystal_position := Vector2(
			crystal_side * (77.0 + float(crystal_index % 3) * 23.0),
			-178.0 - float(crystal_index) * 27.0 + sin(elapsed * 0.6 + crystal_index) * 3.0
		)
		draw_crystal(crystal_position, 23.0 + float(crystal_index % 2) * 9.0, Color(0.28, 0.79, 0.60, 0.8))


func draw_terrace_platform(center: Vector2, radii: Vector2, depth_scale: float) -> void:
	var cliff_depth := radii.y * 1.18 * depth_scale
	var cliff := PackedVector2Array([
		center + Vector2(-radii.x * 1.04, 0.0),
		center + Vector2(-radii.x * 0.88, cliff_depth * 0.58),
		center + Vector2(-radii.x * 0.54, cliff_depth * 0.94),
		center + Vector2(-radii.x * 0.14, cliff_depth * 1.12),
		center + Vector2(radii.x * 0.24, cliff_depth * 1.05),
		center + Vector2(radii.x * 0.62, cliff_depth * 0.84),
		center + Vector2(radii.x * 0.92, cliff_depth * 0.46),
		center + Vector2(radii.x * 1.04, 0.0)
	])
	draw_colored_polygon(cliff, Color(0.024, 0.078, 0.084))

	draw_colored_polygon(
		PackedVector2Array([
			center + Vector2(-radii.x * 0.88, cliff_depth * 0.58),
			center + Vector2(-radii.x * 0.54, cliff_depth * 0.94),
			center + Vector2(-radii.x * 0.34, cliff_depth * 0.42),
			center + Vector2(-radii.x * 0.68, cliff_depth * 0.24)
		]),
		Color(0.045, 0.135, 0.125, 0.9)
	)
	draw_colored_polygon(
		PackedVector2Array([
			center + Vector2(-radii.x * 0.14, cliff_depth * 1.12),
			center + Vector2(radii.x * 0.24, cliff_depth * 1.05),
			center + Vector2(radii.x * 0.32, cliff_depth * 0.45),
			center + Vector2(-radii.x * 0.05, cliff_depth * 0.42)
		]),
		Color(0.062, 0.175, 0.155, 0.88)
	)

	draw_filled_oval(center + Vector2(0.0, 5.0), radii + Vector2(10.0, 8.0), Color(0.055, 0.165, 0.145))
	draw_filled_oval(center + Vector2(-2.0, -3.0), radii, Color(0.105, 0.255, 0.205))
	draw_filled_oval(center + Vector2(-5.0, -10.0), radii * Vector2(0.88, 0.82), Color(0.155, 0.325, 0.235))

	var rim := PackedVector2Array()
	var rim_center := center + Vector2(-5.0, -10.0)
	var rim_radii := radii * Vector2(0.88, 0.82)
	for index in range(41):
		var angle := PI + PI * float(index) / 40.0
		rim.append(rim_center + Vector2(cos(angle) * rim_radii.x, sin(angle) * rim_radii.y))
	draw_polyline(rim, Color(0.56, 0.78, 0.52, 0.24), 1.3)

	for vine_index in range(4):
		var vx := center.x - radii.x * 0.55 + float(vine_index) * radii.x * 0.36
		var vy := center.y + radii.y * 0.56
		var vine_len := 26.0 + float(vine_index % 2) * 14.0
		var sway := sin(elapsed * 0.85 + float(vine_index) * 1.3) * 3.0
		draw_line(Vector2(vx, vy), Vector2(vx + sway, vy + vine_len), Color(0.15, 0.36, 0.28, 0.72), 1.8)
		draw_circle(Vector2(vx + sway, vy + vine_len), 2.0, Color(0.76, 0.78, 0.46, 0.72))


func draw_bridges() -> void:
	draw_horizontal_bridge(BRIDGE_WEST)
	draw_horizontal_bridge(BRIDGE_EAST)
	draw_vertical_bridge(BRIDGE_NORTH)


func draw_horizontal_bridge(rect: Rect2) -> void:
	var pad := 6.0
	var under := PackedVector2Array([
		Vector2(rect.position.x - 4.0, rect.position.y + rect.size.y * 0.55),
		Vector2(rect.position.x + rect.size.x + 4.0, rect.position.y + rect.size.y * 0.55),
		Vector2(rect.position.x + rect.size.x - 8.0, rect.position.y + rect.size.y + 18.0),
		Vector2(rect.position.x + 8.0, rect.position.y + rect.size.y + 18.0)
	])
	draw_colored_polygon(under, Color(0.025, 0.088, 0.092, 0.94))

	var deck := Rect2(rect.position.x - pad, rect.position.y, rect.size.x + pad * 2.0, rect.size.y)
	draw_rect(deck, Color(0.13, 0.26, 0.21))
	draw_rect(
		Rect2(deck.position.x, deck.position.y + 4.0, deck.size.x, deck.size.y - 8.0),
		Color(0.18, 0.33, 0.24)
	)
	draw_line(
		Vector2(deck.position.x, deck.position.y + 2.0),
		Vector2(deck.position.x + deck.size.x, deck.position.y + 2.0),
		Color(0.68, 0.68, 0.44, 0.42),
		1.2
	)
	draw_line(
		Vector2(deck.position.x, deck.position.y + deck.size.y - 2.0),
		Vector2(deck.position.x + deck.size.x, deck.position.y + deck.size.y - 2.0),
		Color(0.32, 0.62, 0.46, 0.38),
		1.2
	)

	var plank_count := 5
	for index in range(plank_count):
		var px := rect.position.x + 14.0 + float(index) * ((rect.size.x - 28.0) / float(plank_count - 1))
		draw_line(
			Vector2(px, rect.position.y + 5.0),
			Vector2(px, rect.position.y + rect.size.y - 5.0),
			Color(0.06, 0.15, 0.14, 0.65),
			1.4
		)
		draw_circle(Vector2(px, rect.position.y + rect.size.y * 0.5), 1.8, Color(0.65, 0.78, 0.50, 0.45))


func draw_vertical_bridge(rect: Rect2) -> void:
	var side_shadow := Rect2(rect.position.x - 5.0, rect.position.y, rect.size.x + 10.0, rect.size.y + 10.0)
	draw_rect(side_shadow, Color(0.025, 0.088, 0.092, 0.92))
	draw_rect(rect, Color(0.14, 0.28, 0.22))
	draw_rect(Rect2(rect.position.x + 5.0, rect.position.y, rect.size.x - 10.0, rect.size.y), Color(0.19, 0.34, 0.25))
	draw_line(
		Vector2(rect.position.x + 3.0, rect.position.y),
		Vector2(rect.position.x + 3.0, rect.position.y + rect.size.y),
		Color(0.68, 0.68, 0.44, 0.40),
		1.2
	)
	draw_line(
		Vector2(rect.position.x + rect.size.x - 3.0, rect.position.y),
		Vector2(rect.position.x + rect.size.x - 3.0, rect.position.y + rect.size.y),
		Color(0.32, 0.62, 0.46, 0.36),
		1.2
	)

	for index in range(5):
		var py := rect.position.y + 14.0 + float(index) * ((rect.size.y - 28.0) / 4.0)
		draw_line(
			Vector2(rect.position.x + 6.0, py),
			Vector2(rect.position.x + rect.size.x - 6.0, py),
			Color(0.06, 0.15, 0.14, 0.65),
			1.4
		)
		draw_circle(Vector2(rect.position.x + rect.size.x * 0.5, py), 1.8, Color(0.65, 0.78, 0.50, 0.42))


func draw_central_sanctuary_ring() -> void:
	var pulse := 0.5 + 0.5 * sin(elapsed * 0.9)
	var ring_center := CENTRAL_CENTER + Vector2(0.0, -4.0)
	draw_filled_oval(ring_center, Vector2(68.0, 34.0), Color(0.045, 0.16, 0.16, 0.72))
	draw_filled_oval(ring_center, Vector2(54.0, 26.0), Color(0.075, 0.25, 0.23, 0.76))
	draw_filled_oval(ring_center, Vector2(36.0, 17.0), Color(0.14, 0.48, 0.40, 0.35 + pulse * 0.12))

	draw_set_transform(ring_center, 0.0, Vector2(1.0, 0.5))
	draw_arc(Vector2.ZERO, 64.0, 0.0, TAU, 48, Color(0.69, 0.66, 0.42, 0.52 + pulse * 0.18), 1.6, true)
	draw_arc(Vector2.ZERO, 44.0 + pulse * 2.5, 0.0, TAU, 40, Color(0.38, 0.85, 0.64, 0.38 + pulse * 0.20), 1.4, true)
	draw_set_transform(Vector2.ZERO, 0.0)

	for index in range(6):
		var angle := float(index) * TAU / 6.0 + 0.3
		var stone_pos := ring_center + Vector2(cos(angle) * 76.0, sin(angle) * 38.0)
		draw_filled_oval(stone_pos + Vector2(0.0, 2.0), Vector2(8.0, 4.0), Color(0.04, 0.11, 0.11, 0.6))
		draw_colored_polygon(
			PackedVector2Array([
				stone_pos + Vector2(-6.0, 2.0),
				stone_pos + Vector2(-4.0, -9.0),
				stone_pos + Vector2(1.0, -13.0),
				stone_pos + Vector2(6.0, -7.0),
				stone_pos + Vector2(5.0, 3.0)
			]),
			Color(0.15, 0.26, 0.22)
		)
		draw_circle(stone_pos + Vector2(0.0, -6.0), 1.6, Color(0.75, 0.82, 0.52, 0.55 + pulse * 0.25))


func draw_waystone() -> void:
	var pulse := 0.5 + 0.5 * sin(elapsed * 1.1)
	var base := get_waystone_position()
	var core_restored := bool(session_state.get("hollow_core_restored"))
	var activation_progress := restoration_progress if restoration_active else (1.0 if core_restored else 0.0)
	draw_filled_oval(base + Vector2(0.0, 4.0), Vector2(24.0, 8.0), Color(0.01, 0.03, 0.03, 0.45))
	draw_circle(
		base + Vector2(0.0, -24.0),
		26.0 + pulse * 2.5 + activation_progress * 10.0,
		Color(0.20, 0.72, 0.54, 0.07 + pulse * 0.04 + activation_progress * 0.08)
	)
	draw_colored_polygon(
		PackedVector2Array([
			base + Vector2(-14.0, 2.0),
			base + Vector2(-11.0, -34.0),
			base + Vector2(0.0, -48.0),
			base + Vector2(11.0, -34.0),
			base + Vector2(14.0, 2.0)
		]),
		Color(0.11, 0.22, 0.20)
	)
	draw_colored_polygon(
		PackedVector2Array([
			base + Vector2(-10.0, 0.0),
			base + Vector2(-8.0, -31.0),
			base + Vector2(0.0, -42.0),
			base + Vector2(1.0, 0.0)
		]),
		Color(0.19, 0.31, 0.25)
	)
	draw_colored_polygon(
		PackedVector2Array([
			base + Vector2(0.0, -34.0),
			base + Vector2(5.0, -26.0),
			base + Vector2(0.0, -17.0),
			base + Vector2(-5.0, -26.0)
		]),
		Color(
			0.46,
			0.86,
			0.63,
			clampf(0.78 + pulse * 0.22 + activation_progress * 0.25, 0.0, 1.0)
		)
	)
	draw_line(base + Vector2(-5.0, -10.0), base + Vector2(5.0, -10.0), Color(0.78, 0.70, 0.44, 0.72), 1.3)
	draw_circle(base + Vector2(0.0, -51.0), 1.8 + pulse * 0.6, Color(0.86, 0.88, 0.58, 0.85))

	for rune_index in range(4):
		var rune_lit := core_restored or (
			restoration_active and activation_progress >= float(rune_index + 1) * 0.13
		)
		var rune_color := Color(0.31, 0.60, 0.42, 0.48)
		if rune_lit:
			rune_color = Color(0.78, 1.0, 0.73, 0.82 + pulse * 0.18)
		var rune_y := -36.0 + float(rune_index) * 8.0
		draw_line(
			base + Vector2(-4.0, rune_y + 1.0),
			base + Vector2(0.0, rune_y - 2.0),
			rune_color,
			1.5
		)
		draw_line(
			base + Vector2(0.0, rune_y - 2.0),
			base + Vector2(4.0, rune_y + 1.0),
			rune_color,
			1.5
		)

	if restoration_active:
		var ring_radius := 23.0 + restoration_progress * 72.0
		var ring_alpha := 0.58 * (1.0 - restoration_progress * 0.45)
		draw_arc(
			base + Vector2(0.0, -19.0),
			ring_radius,
			0.0,
			TAU,
			48,
			Color(0.45, 1.0, 0.74, ring_alpha),
			2.0,
			true
		)


func get_core_restore_visual_strength() -> float:
	if bool(session_state.get("hollow_core_restored")):
		return 1.0
	if not restoration_active:
		return 0.0
	return smoothstep(0.35, 0.94, restoration_progress)


func draw_restoration_energy() -> void:
	if not restoration_active:
		return
	var path_progress := clampf(inverse_lerp(0.14, 0.76, restoration_progress), 0.0, 1.0)
	if path_progress <= 0.0:
		return

	var start := get_waystone_position() + Vector2(0.0, -22.0)
	var finish := MYSTICAL_TREE_HEART
	var points := PackedVector2Array()
	const PATH_SEGMENTS := 32
	var visible_segments := maxi(1, int(ceil(float(PATH_SEGMENTS) * path_progress)))
	for segment in range(visible_segments + 1):
		var t := minf(float(segment) / float(PATH_SEGMENTS), path_progress)
		var arc := start.lerp(finish, t) + Vector2(0.0, -64.0 * sin(PI * t))
		points.append(arc)

	draw_polyline(points, Color(0.22, 0.85, 0.62, 0.23), 11.0, true)
	draw_polyline(points, Color(0.66, 1.0, 0.77, 0.88), 2.8, true)
	var energy_head := points[points.size() - 1]
	draw_circle(energy_head, 9.0, Color(0.35, 1.0, 0.72, 0.26))
	draw_circle(energy_head, 3.8, Color(0.88, 1.0, 0.84, 0.96))

	for mote_index in range(5):
		var mote_t := maxf(path_progress - float(mote_index + 1) * 0.045, 0.0)
		var mote_position := start.lerp(finish, mote_t)
		mote_position.y -= 64.0 * sin(PI * mote_t)
		var mote_size := 1.4 + 0.8 * (0.5 + 0.5 * sin(elapsed * 8.0 + mote_index))
		draw_circle(mote_position, mote_size * 2.4, Color(0.38, 0.98, 0.69, 0.18))
		draw_circle(mote_position, mote_size, Color(0.82, 1.0, 0.77, 0.86))

func draw_grove_shrine() -> void:
	var pulse := 0.5 + 0.5 * sin(elapsed * 0.95)
	var center := GROVE_CENTER + Vector2(18.0, -8.0)

	for side: float in [-1.0, 1.0]:
		var px := center.x + side * 44.0
		var py := center.y + 8.0
		draw_filled_oval(Vector2(px, py + 3.0), Vector2(13.0, 5.0), Color(0.01, 0.03, 0.03, 0.45))
		draw_colored_polygon(
			PackedVector2Array([
				Vector2(px - 8.0, py + 2.0),
				Vector2(px - 6.0, py - 46.0),
				Vector2(px + 2.0, py - 52.0),
				Vector2(px + 8.0, py - 42.0),
				Vector2(px + 8.0, py + 2.0)
			]),
			Color(0.12, 0.23, 0.20)
		)
		draw_line(Vector2(px - 3.0, py - 34.0), Vector2(px + 3.0, py - 34.0), Color(0.75, 0.69, 0.43, 0.68), 1.2)
		draw_circle(Vector2(px, py - 24.0), 2.2, Color(0.42, 0.88, 0.65, 0.65 + pulse * 0.25))

	draw_crystal(center + Vector2(0.0, 4.0), 32.0, Color(0.24, 0.78, 0.56))
	draw_crystal(center + Vector2(-18.0, 10.0), 19.0, Color(0.39, 0.86, 0.64))
	draw_crystal(center + Vector2(19.0, 11.0), 17.0, Color(0.76, 0.73, 0.43))


func draw_verdant_flora() -> void:
	var plant_positions := [
		Vector2(-565.0, 8.0), Vector2(-505.0, 92.0), Vector2(-365.0, 74.0),
		Vector2(-150.0, -34.0), Vector2(-115.0, 88.0), Vector2(125.0, -36.0),
		Vector2(140.0, 84.0), Vector2(-42.0, -225.0), Vector2(132.0, -210.0),
		Vector2(368.0, -12.0), Vector2(538.0, -6.0), Vector2(525.0, 86.0)
	]
	for index in range(plant_positions.size()):
		draw_swaying_reed(plant_positions[index], index)

	draw_crystal(Vector2(-385.0, -2.0), 18.0, Color(0.32, 0.78, 0.58))
	draw_crystal(Vector2(-120.0, -48.0), 21.0, Color(0.28, 0.76, 0.55))
	draw_crystal(Vector2(128.0, -40.0), 16.0, Color(0.74, 0.72, 0.44))
	draw_crystal(Vector2(-15.0, -198.0), 15.0, Color(0.35, 0.82, 0.60))


func draw_swaying_reed(base: Vector2, index: int) -> void:
	var phase := float(index) * 1.45
	var restoration_strength := get_core_restore_visual_strength()
	var sway := sin(elapsed * (0.95 + restoration_strength * 0.5) + phase) * (
		0.065 + restoration_strength * 0.025
	)
	draw_set_transform(base, sway)
	var leaf_color := Color(0.24, 0.50, 0.34).lerp(
		Color(0.40, 0.79, 0.48),
		restoration_strength * 0.65
	)
	draw_line(Vector2.ZERO, Vector2(-2.0, -18.0), leaf_color, 2.1)
	draw_line(Vector2(-1.0, -9.0), Vector2(-11.0, -15.0), leaf_color.lightened(restoration_strength * 0.15), 1.9)
	draw_line(Vector2(-1.0, -11.0), Vector2(8.0, -17.0), leaf_color.lightened(restoration_strength * 0.2), 1.9)
	draw_circle(
		Vector2(-2.0, -20.0),
		2.1 + restoration_strength,
		Color(0.84, 0.74, 0.42, 0.9)
	)
	draw_set_transform(Vector2.ZERO, 0.0)


func draw_crystal(base: Vector2, height: float, color: Color) -> void:
	draw_circle(base + Vector2(0.0, -height * 0.38), height * 1.05, Color(color.r, color.g, color.b, 0.09))
	draw_colored_polygon(
		PackedVector2Array([
			base + Vector2(0.0, -height),
			base + Vector2(height * 0.28, -height * 0.40),
			base + Vector2(height * 0.22, 0.0),
			base + Vector2(-height * 0.22, 0.0),
			base + Vector2(-height * 0.28, -height * 0.42)
		]),
		color
	)
	draw_line(
		base + Vector2(0.0, -height * 0.84),
		base + Vector2(-height * 0.05, -height * 0.12),
		Color(0.88, 0.97, 0.72, 0.84),
		1.1
	)


func draw_ambient_spores() -> void:
	var player_position := to_local(player.global_position) if is_instance_valid(player) else Vector2(INF, INF)
	var restoration_strength := get_core_restore_visual_strength()
	for index in range(AMBIENT_SPORE_ANCHORS.size()):
		var phase := float(index) * 1.29
		var drift := Vector2(
			sin(elapsed * 0.14 + phase) * 20.0,
			cos(elapsed * 0.18 + phase * 1.4) * 12.0
		)
		var spore_position: Vector2 = AMBIENT_SPORE_ANCHORS[index] + drift
		var alpha := (
			0.20 + (0.5 + 0.5 * sin(elapsed * 0.95 + phase)) * 0.22
			+ restoration_strength * 0.16
		)
		if is_instance_valid(player):
			var distance_from_player := spore_position.distance_to(player_position)
			var fade := clampf((distance_from_player - 40.0) / 48.0, 0.0, 1.0)
			fade = fade * fade * (3.0 - 2.0 * fade)
			alpha *= fade

		draw_circle(spore_position, 4.8 + restoration_strength * 1.8, Color(0.24, 0.78, 0.56, alpha * 0.16))
		draw_circle(spore_position, 1.35 + restoration_strength * 0.35, Color(0.64, 0.92, 0.70, alpha))
		if index % 3 == 0:
			draw_circle(spore_position + Vector2(1.0, -1.0), 0.8, Color(0.88, 0.78, 0.48, alpha * 0.75))


func draw_filled_oval(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for index in range(49):
		var angle := TAU * float(index) / 48.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)
