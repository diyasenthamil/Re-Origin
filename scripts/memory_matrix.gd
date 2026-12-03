extends CanvasLayer

enum GameState {
	CLOSED,
	READY,
	PLAYBACK,
	INPUT,
	SELECTION_FEEDBACK,
	FAILURE,
	ROUND_TRANSITION,
	COMPLETE,
	EXITING
}

const ROUND_COUNT := 3
const INITIAL_SEQUENCE_LENGTH := 2
const PLAYBACK_START_DELAY := 0.5
const RUNE_HIGHLIGHT_DURATION := 0.48
const RUNE_GAP_DURATION := 0.22
const STATUS_COLOR := Color(0.75, 0.84, 0.74, 1.0)
const FAILURE_COLOR := Color(0.91, 0.49, 0.40, 1.0)
const SUCCESS_COLOR := Color(0.82, 0.78, 0.52, 1.0)
const MUTED_FRAGMENT_COLOR := Color(0.31, 0.42, 0.39, 1.0)
const ACTIVE_FRAGMENT_COLOR := Color(0.43, 0.73, 0.60, 1.0)
const COMPLETE_FRAGMENT_COLOR := Color(0.82, 0.73, 0.43, 1.0)
const VIEWPORT_INSET := Vector2(48.0, 64.0)

var game_state := GameState.CLOSED
var sequence: Array[int] = []
var round_number := 1
var input_index := 0
var playback_generation := 0
var active_player: CharacterBody2D
var rune_buttons: Array[Button] = []
var progress_fragments: Array[Label] = []

@onready var panel: PanelContainer = $CenterContainer/Panel
@onready var session_state: Node = $"../SessionState"
@onready var instructions_label: Label = $CenterContainer/Panel/Content/Instructions
@onready var round_label: Label = $CenterContainer/Panel/Content/RoundLabel
@onready var status_label: Label = $CenterContainer/Panel/Content/Status
@onready var reward_label: Label = $CenterContainer/Panel/Content/Reward
@onready var rune_grid: GridContainer = $CenterContainer/Panel/Content/RuneGridCenter/RuneGrid
@onready var start_button: Button = $CenterContainer/Panel/Content/Footer/StartButton
@onready var exit_button: Button = $CenterContainer/Panel/Content/Footer/ExitButton


func _ready() -> void:
	rune_buttons = [
		$CenterContainer/Panel/Content/RuneGridCenter/RuneGrid/Rune0,
		$CenterContainer/Panel/Content/RuneGridCenter/RuneGrid/Rune1,
		$CenterContainer/Panel/Content/RuneGridCenter/RuneGrid/Rune2,
		$CenterContainer/Panel/Content/RuneGridCenter/RuneGrid/Rune3
	]
	progress_fragments = [
		$CenterContainer/Panel/Content/Progress/Fragment1,
		$CenterContainer/Panel/Content/Progress/Fragment2,
		$CenterContainer/Panel/Content/Progress/Fragment3
	]
	for index in range(rune_buttons.size()):
		rune_buttons[index].pressed.connect(_on_rune_pressed.bind(index))

	start_button.pressed.connect(_on_start_pressed)
	exit_button.pressed.connect(_on_exit_pressed)
	get_viewport().size_changed.connect(queue_responsive_layout)
	panel.resized.connect(queue_responsive_layout)
	hide()
	call_deferred("apply_responsive_layout")


func queue_responsive_layout() -> void:
	call_deferred("apply_responsive_layout")


func apply_responsive_layout() -> void:
	if not is_inside_tree() or get_viewport() == null:
		return
	if panel.size.x <= 0.0 or panel.size.y <= 0.0:
		return

	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	var available_size := Vector2(
		maxf(viewport_size.x - VIEWPORT_INSET.x, 1.0),
		maxf(viewport_size.y - VIEWPORT_INSET.y, 1.0)
	)
	var fit_scale := minf(
		1.0,
		minf(available_size.x / panel.size.x, available_size.y / panel.size.y)
	)
	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2.ONE * fit_scale


func open_matrix(player: CharacterBody2D) -> void:
	if game_state != GameState.CLOSED or not is_instance_valid(player):
		return

	active_player = player
	active_player.set_physics_process(false)
	playback_generation += 1
	sequence.clear()
	round_number = 1
	input_index = 0
	reset_rune_button_visuals()
	instructions_label.text = "Watch the runes illuminate, then repeat their order. Complete three rounds to restore a memory."
	update_fragment_progress(0)
	rune_grid.hide()
	start_button.show()
	exit_button.disabled = false
	exit_button.text = "Leave challenge"
	round_label.text = "THREE ROUNDS"

	if bool(session_state.call("has_memory_matrix_completed")):
		reward_label.text = "Memory Fragment held: %d" % int(session_state.get("memory_fragments"))
		reward_label.show()
	else:
		reward_label.hide()

	game_state = GameState.READY
	set_status("A forgotten pattern waits.")

	show()


func _process(_delta: float) -> void:
	if game_state == GameState.EXITING and gameplay_keys_are_released():
		finish_exit()


func _unhandled_input(event: InputEvent) -> void:
	if game_state == GameState.CLOSED or game_state == GameState.EXITING:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		request_exit()
		get_viewport().set_input_as_handled()


func _on_start_pressed() -> void:
	if game_state != GameState.READY:
		return

	AudioManager.play_sfx(&"ui_click", -22.0)
	sequence.clear()
	for _index in range(INITIAL_SEQUENCE_LENGTH):
		append_next_rune()
	round_number = 1
	input_index = 0
	rune_grid.show()
	start_button.hide()
	update_round_label()
	set_status("Watch the sequence...")
	await play_sequence()


func play_sequence() -> void:
	playback_generation += 1
	var current_generation := playback_generation
	game_state = GameState.PLAYBACK
	set_rune_buttons_enabled(false)
	set_status("Watch the sequence...")

	await get_tree().create_timer(PLAYBACK_START_DELAY).timeout
	if not playback_is_current(current_generation):
		return

	for rune_index in sequence:
		set_rune_highlight(rune_index, true)
		AudioManager.play_rune_tone(rune_index)
		await get_tree().create_timer(RUNE_HIGHLIGHT_DURATION).timeout
		if not playback_is_current(current_generation):
			return
		set_rune_highlight(rune_index, false)
		await get_tree().create_timer(RUNE_GAP_DURATION).timeout
		if not playback_is_current(current_generation):
			return

	input_index = 0
	game_state = GameState.INPUT
	set_status("Repeat the sequence.")
	set_rune_buttons_enabled(true)


func _on_rune_pressed(rune_index: int) -> void:
	if game_state != GameState.INPUT:
		return

	game_state = GameState.SELECTION_FEEDBACK
	set_rune_buttons_enabled(false)
	set_rune_highlight(rune_index, true)
	var correct_selection := sequence[input_index] == rune_index
	if correct_selection:
		AudioManager.play_rune_tone(rune_index, 1.08)
	else:
		AudioManager.play_sfx(&"rune_wrong", -18.0)
	set_rune_feedback(rune_index, "success" if correct_selection else "failure")
	await get_tree().create_timer(0.16).timeout
	set_rune_highlight(rune_index, false)
	set_rune_feedback(rune_index, "normal")

	if game_state != GameState.SELECTION_FEEDBACK:
		return

	if not correct_selection:
		game_state = GameState.FAILURE
		set_rune_buttons_enabled(false)
		set_status("The pattern slips. Watch it once more.", FAILURE_COLOR)
		await get_tree().create_timer(0.75).timeout
		if game_state == GameState.FAILURE:
			await play_sequence()
		return

	input_index += 1
	if input_index < sequence.size():
		game_state = GameState.INPUT
		set_rune_buttons_enabled(true)
		return

	if round_number >= ROUND_COUNT:
		complete_memory_matrix()
		return

	game_state = GameState.ROUND_TRANSITION
	set_rune_buttons_enabled(false)
	round_number += 1
	append_next_rune()
	update_round_label()
	set_status("The pattern holds. A new rune joins.", SUCCESS_COLOR)
	await get_tree().create_timer(0.75).timeout
	if game_state == GameState.ROUND_TRANSITION:
		await play_sequence()


func complete_memory_matrix() -> void:
	game_state = GameState.COMPLETE
	AudioManager.play_sfx(&"matrix_complete", -14.0)
	playback_generation += 1
	set_rune_buttons_enabled(false)
	for rune_index in range(rune_buttons.size()):
		set_rune_feedback(rune_index, "success")
		set_rune_highlight(rune_index, true)
	instructions_label.text = "The pattern settles into place."
	round_label.text = "ALL THREE ROUNDS COMPLETE"
	update_fragment_progress(ROUND_COUNT)
	set_status("Memory restored.", SUCCESS_COLOR)

	var reward_added := bool(session_state.call("award_memory_fragment"))
	if reward_added:
		reward_label.text = "You received 1 Memory Fragment."
	else:
		reward_label.text = "Memory Fragment held: %d" % int(session_state.get("memory_fragments"))
	reward_label.show()
	start_button.hide()
	exit_button.text = "Return to island"


func append_next_rune() -> void:
	var next_rune := randi_range(0, rune_buttons.size() - 1)
	if not sequence.is_empty() and rune_buttons.size() > 1:
		while next_rune == sequence.back():
			next_rune = randi_range(0, rune_buttons.size() - 1)
	sequence.append(next_rune)


func update_round_label() -> void:
	round_label.text = "ROUND %d / %d" % [round_number, ROUND_COUNT]
	update_fragment_progress(round_number - 1)


func update_fragment_progress(completed_rounds: int) -> void:
	for index in range(progress_fragments.size()):
		var fragment := progress_fragments[index]
		if index < completed_rounds:
			fragment.text = "◆"
			fragment.add_theme_color_override("font_color", COMPLETE_FRAGMENT_COLOR)
		elif index == completed_rounds and completed_rounds < ROUND_COUNT:
			fragment.text = "◇"
			fragment.add_theme_color_override("font_color", ACTIVE_FRAGMENT_COLOR)
		else:
			fragment.text = "◇"
			fragment.add_theme_color_override("font_color", MUTED_FRAGMENT_COLOR)


func set_status(message: String, color: Color = STATUS_COLOR) -> void:
	status_label.text = message
	status_label.add_theme_color_override("font_color", color)


func set_rune_buttons_enabled(enabled: bool) -> void:
	for button in rune_buttons:
		button.disabled = not enabled


func reset_rune_button_visuals() -> void:
	for button in rune_buttons:
		button.modulate = Color.WHITE
		button.scale = Vector2.ONE
		button.call("set_sequence_active", false)
		button.call("set_feedback", "normal")


func set_rune_highlight(rune_index: int, highlighted: bool) -> void:
	var button := rune_buttons[rune_index]
	button.call("set_sequence_active", highlighted)
	button.modulate = Color(1.32, 1.32, 1.20, 1.0) if highlighted else Color.WHITE
	var target_scale := Vector2(1.06, 1.06) if highlighted else Vector2.ONE
	var tween := create_tween()
	tween.tween_property(button, "scale", target_scale, 0.12).set_trans(Tween.TRANS_SINE)


func set_rune_feedback(rune_index: int, feedback: String) -> void:
	rune_buttons[rune_index].call("set_feedback", feedback)


func playback_is_current(generation: int) -> bool:
	return generation == playback_generation and game_state == GameState.PLAYBACK and visible


func _on_exit_pressed() -> void:
	request_exit()


func request_exit() -> void:
	if game_state == GameState.CLOSED or game_state == GameState.EXITING:
		return
	game_state = GameState.EXITING
	playback_generation += 1
	set_rune_buttons_enabled(false)
	start_button.disabled = true
	exit_button.disabled = true
	status_label.text = "Returning to the island..."


func gameplay_keys_are_released() -> bool:
	var keys := [
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE, KEY_E,
		KEY_W, KEY_A, KEY_S, KEY_D,
		KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT
	]
	for key in keys:
		if Input.is_key_pressed(key):
			return false
	return true


func finish_exit() -> void:
	hide()
	game_state = GameState.CLOSED
	start_button.disabled = false
	exit_button.disabled = false
	if is_instance_valid(active_player):
		active_player.set_physics_process(true)
	active_player = null
	SaveManager.request_save()
