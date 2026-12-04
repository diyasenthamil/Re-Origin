extends Node2D

const INTERACTION_RADIUS := 104.0
const INTRO_HOLD_DURATION := 2.8
const FADE_DURATION := 0.55
const INITIAL_DIALOGUE: Array[String] = [
	"You... woke the Core.",
	"I thought it had forgotten everything.",
	"No. Perhaps it was waiting.",
	"These clouds... I have seen them before. Or someone left that memory in me.",
	"I cannot remember what I was meant to protect."
]
const FOLLOW_UP_DIALOGUE: Array[String] = [
	"The Core remembers more than I do. A world beyond these clouds is calling.",
	"Then perhaps we can remember together."
]
const RELEASE_KEYS := [
	KEY_ESCAPE, KEY_E, KEY_SPACE,
	KEY_W, KEY_A, KEY_S, KEY_D,
	KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT
]

var elapsed := 0.0
var spawn_started := false
var appeared := false
var intro_active := false
var dialogue_active := false
var controls_restoring := false
var has_finished_first_conversation := false
var active_dialogue_is_initial := false
var dialogue_lines: Array[String] = []
var dialogue_index := 0
var dialogue_reaction_strength := 0.0
var save_restore_checked := false
var active_player: CharacterBody2D
var player: CharacterBody2D
var resting_position := Vector2.ZERO

@onready var chapter_intro: Control = $UI/ChapterIntro
@onready var chapter_title: Label = $UI/ChapterIntro/CenterContainer/Content/ChapterTitle
@onready var intro_message: Label = $UI/ChapterIntro/CenterContainer/Content/IntroMessage
@onready var dialogue_panel: PanelContainer = $UI/DialoguePanel
@onready var speaker_label: Label = $UI/DialoguePanel/Content/Speaker
@onready var dialogue_message: Label = $UI/DialoguePanel/Content/Message
@onready var advance_hint: Label = $UI/DialoguePanel/Content/AdvanceHint
@onready var session_state: Node = $"../SessionState"
@onready var core_restoration: CanvasLayer = $"../CoreRestoration"


func _ready() -> void:
	add_to_group("world_interactables")
	var candidate := get_parent().get_node_or_null("Player")
	if candidate is CharacterBody2D:
		player = candidate
	else:
		push_error("Auren requires the main scene's CharacterBody2D named 'Player'.")

	resting_position = position
	scale = Vector2(0.82, 0.82)
	modulate.a = 0.0
	chapter_intro.hide()
	dialogue_panel.hide()


func _process(delta: float) -> void:
	elapsed += delta
	if not save_restore_checked:
		save_restore_checked = true
		if bool(session_state.get("loaded_from_save")):
			appeared = bool(session_state.get("auren_appeared"))
			spawn_started = appeared
			has_finished_first_conversation = bool(
				session_state.get("auren_first_conversation_completed")
			)
			if appeared:
				position = resting_position
				scale = Vector2.ONE
				modulate.a = 1.0
				chapter_intro.hide()
				dialogue_panel.hide()

	if not spawn_started and bool(session_state.get("origin_core_restored")):
		if not bool(core_restoration.get("is_running")):
			begin_emergence()

	if spawn_started:
		dialogue_reaction_strength = move_toward(dialogue_reaction_strength, 0.0, delta * 2.0)
		queue_redraw()

	if dialogue_active or controls_restoring or intro_active:
		return


func interaction_is_available(candidate: CharacterBody2D) -> bool:
	return (
		candidate == player
		and appeared
		and not intro_active
		and not dialogue_active
		and not controls_restoring
		and is_instance_valid(candidate)
		and candidate.is_physics_processing()
		and candidate.global_position.distance_to(global_position) <= INTERACTION_RADIUS
	)


func interaction_prompt_text() -> String:
	return "E — Speak: Auren"


func interaction_position() -> Vector2:
	return global_position


func perform_interaction(candidate: CharacterBody2D) -> void:
	if candidate == player:
		open_dialogue()


func begin_emergence() -> void:
	spawn_started = true
	AudioManager.play_sfx(&"auren_emerge", -17.0)
	position = resting_position + Vector2(0.0, 12.0)
	scale = Vector2(0.82, 0.82)
	modulate.a = 0.0

	var tween := create_tween().set_parallel(true)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "position", resting_position, 1.35)
	tween.tween_property(self, "scale", Vector2.ONE, 1.35)
	tween.tween_property(self, "modulate:a", 1.0, 1.35)
	tween.finished.connect(finish_emergence)


func finish_emergence() -> void:
	appeared = true
	session_state.call("mark_auren_appeared")
	intro_active = true
	chapter_title.text = "CHAPTER III — THE FIRST PRESENCE"
	intro_message.text = "A quiet presence gathers at the island's edge.\nBeyond the clouds, old echoes stir."
	chapter_intro.modulate.a = 0.0
	chapter_intro.show()
	play_chapter_introduction()


func play_chapter_introduction() -> void:
	var fade_in := create_tween()
	fade_in.tween_property(chapter_intro, "modulate:a", 1.0, FADE_DURATION).set_trans(Tween.TRANS_SINE)
	await fade_in.finished
	await get_tree().create_timer(INTRO_HOLD_DURATION).timeout
	var fade_out := create_tween()
	fade_out.tween_property(chapter_intro, "modulate:a", 0.0, FADE_DURATION).set_trans(Tween.TRANS_SINE)
	await fade_out.finished
	chapter_intro.hide()
	intro_active = false


func open_dialogue() -> void:
	if (
		not appeared
		or intro_active
		or dialogue_active
		or controls_restoring
		or not is_instance_valid(player)
	):
		return

	active_player = player
	active_player.velocity = Vector2.ZERO
	active_player.set_physics_process(false)
	AudioManager.play_sfx(&"ui_click", -23.0)
	active_dialogue_is_initial = not has_finished_first_conversation
	dialogue_lines = INITIAL_DIALOGUE if active_dialogue_is_initial else FOLLOW_UP_DIALOGUE
	dialogue_index = 0
	dialogue_active = true
	dialogue_reaction_strength = 1.0
	speaker_label.text = "AUREN"
	dialogue_message.text = dialogue_lines[dialogue_index]
	update_advance_hint()
	dialogue_panel.show()


func advance_dialogue() -> void:
	if not dialogue_active:
		return

	if dialogue_index + 1 < dialogue_lines.size():
		dialogue_index += 1
		dialogue_reaction_strength = 1.0
		dialogue_message.text = dialogue_lines[dialogue_index]
		update_advance_hint()
		return

	if active_dialogue_is_initial:
		has_finished_first_conversation = true
		session_state.call("mark_auren_first_conversation_completed")
	close_dialogue()


func update_advance_hint() -> void:
	if dialogue_index + 1 < dialogue_lines.size():
		advance_hint.text = "E / SPACE — CONTINUE     ·     ESC — CLOSE"
	else:
		advance_hint.text = "E / SPACE — CLOSE     ·     ESC — CLOSE"


func close_dialogue() -> void:
	dialogue_active = false
	controls_restoring = true
	dialogue_panel.hide()
	restore_player_after_key_release()


func restore_player_after_key_release() -> void:
	while not gameplay_keys_are_released():
		await get_tree().process_frame

	if is_instance_valid(active_player):
		active_player.velocity = Vector2.ZERO
		active_player.set_physics_process(true)
	active_player = null
	controls_restoring = false


func gameplay_keys_are_released() -> bool:
	for key in RELEASE_KEYS:
		if Input.is_key_pressed(key):
			return false
	return true


func _unhandled_input(event: InputEvent) -> void:
	if not dialogue_active or not event is InputEventKey:
		return

	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return

	if (
		key_event.keycode == KEY_E
		or key_event.physical_keycode == KEY_E
		or key_event.keycode == KEY_SPACE
	):
		advance_dialogue()
		get_viewport().set_input_as_handled()
	elif key_event.keycode == KEY_ESCAPE:
		close_dialogue()
		get_viewport().set_input_as_handled()


func _draw() -> void:
	if not spawn_started:
		return

	var bob := sin(elapsed * 1.15) * 2.2
	var sway := sin(elapsed * 0.72) * 0.025
	var aura_breath := 0.5 + 0.5 * sin(elapsed * 0.8)
	var dialogue_glow := dialogue_reaction_strength * 0.025
	draw_set_transform(Vector2(0.0, bob), sway)

	draw_oval(Vector2(0.0, 2.0 - bob), Vector2(18.0, 5.0), Color(0.006, 0.018, 0.025, 0.42))
	draw_circle(
		Vector2(0.0, -30.0),
		35.0 + aura_breath * 2.0 + dialogue_reaction_strength * 2.0,
		Color(0.10, 0.70, 0.55, 0.045 + aura_breath * 0.02 + dialogue_glow)
	)
	draw_circle(
		Vector2(0.0, -31.0),
		24.0 + aura_breath + dialogue_reaction_strength,
		Color(0.20, 0.72, 0.57, 0.045 + aura_breath * 0.018 + dialogue_glow)
	)

	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-10.0, -37.0), Vector2(-17.0, -28.0), Vector2(-20.0, -8.0),
			Vector2(-13.0, -2.0), Vector2(14.0, -2.0), Vector2(20.0, -8.0),
			Vector2(15.0, -29.0), Vector2(8.0, -39.0), Vector2(0.0, -44.0)
		]),
		Color(0.035, 0.18, 0.19)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-13.0, -29.0), Vector2(-8.0, -42.0), Vector2(0.0, -47.0),
			Vector2(9.0, -40.0), Vector2(13.0, -27.0), Vector2(9.0, -11.0),
			Vector2(0.0, -5.0), Vector2(-10.0, -12.0)
		]),
		Color(0.075, 0.31, 0.29)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-7.0, -36.0), Vector2(-5.0, -43.0), Vector2(0.0, -46.0),
			Vector2(6.0, -40.0), Vector2(8.0, -31.0), Vector2(4.0, -21.0),
			Vector2(-4.0, -21.0), Vector2(-8.0, -30.0)
		]),
		Color(0.025, 0.10, 0.12)
	)
	draw_oval(Vector2(0.0, -30.0), Vector2(5.2, 8.0), Color(0.76, 0.78, 0.63, 0.88))
	draw_circle(Vector2(-2.2, -31.0), 1.0, Color(0.68, 0.94, 0.73, 0.95))
	draw_circle(Vector2(2.2, -31.0), 1.0, Color(0.68, 0.94, 0.73, 0.95))

	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-8.0, -21.0), Vector2(-4.0, -25.0), Vector2(5.0, -24.0),
			Vector2(9.0, -18.0), Vector2(6.0, -13.0), Vector2(-5.0, -14.0)
		]),
		Color(0.73, 0.67, 0.49)
	)
	draw_line(Vector2(-11.0, -12.0), Vector2(-6.0, -5.0), Color(0.73, 0.67, 0.49, 0.85), 1.2)
	draw_line(Vector2(11.0, -12.0), Vector2(6.0, -5.0), Color(0.73, 0.67, 0.49, 0.85), 1.2)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-11.0, -39.0), Vector2(-8.0, -49.0), Vector2(0.0, -56.0),
			Vector2(9.0, -49.0), Vector2(12.0, -39.0), Vector2(5.0, -43.0),
			Vector2(0.0, -45.0), Vector2(-6.0, -42.0)
		]),
		Color(0.13, 0.42, 0.37)
	)
	draw_line(Vector2(-8.0, -47.0), Vector2(0.0, -54.0), Color(0.80, 0.75, 0.51, 0.78), 1.3)
	draw_line(Vector2(0.0, -54.0), Vector2(7.0, -48.0), Color(0.80, 0.75, 0.51, 0.78), 1.3)
	draw_circle(Vector2(0.0, -16.0), 2.0, Color(0.90, 0.79, 0.48))
	draw_circle(Vector2(0.0, -16.0), 5.0, Color(0.73, 0.83, 0.55, 0.10))

	draw_arc(Vector2(0.0, -48.0), 17.0 + sin(elapsed) * 1.0, PI * 1.12, PI * 1.88, 32, Color(0.76, 0.72, 0.48, 0.66), 1.2, true)
	for index in range(4):
		var phase := elapsed * 0.55 + float(index) * TAU / 4.0
		var particle_position := Vector2(cos(phase) * 23.0, -28.0 + sin(phase) * 23.0)
		draw_circle(particle_position, 3.2, Color(0.29, 0.79, 0.61, 0.12))
		draw_circle(particle_position, 1.15, Color(0.76, 0.87, 0.60, 0.72))

	draw_set_transform(Vector2.ZERO, 0.0)


func draw_oval(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for index in range(25):
		var angle := TAU * float(index) / 24.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)
