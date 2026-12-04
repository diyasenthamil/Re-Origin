extends CanvasLayer

const STORY_LINES := [
	"The memory returns to the Core.",
	"Light travels through the broken roots.",
	"The Origin remembers how to grow.",
	"Beyond the clouds, another world still waits."
]
const STORY_HOLD_DURATIONS := [1.6, 1.8, 1.8, 2.0]
const FADE_DURATION := 0.4
const RELEASE_KEYS := [
	KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E,
	KEY_W, KEY_A, KEY_S, KEY_D,
	KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT
]

var is_running := false
var active_player: CharacterBody2D

@onready var world: Node = $"../World"
@onready var session_state: Node = $"../SessionState"
@onready var dimmer: ColorRect = $Dimmer
@onready var story_stack: VBoxContainer = $CenterContainer/Story
@onready var caption_label: Label = $CenterContainer/Story/Caption
@onready var message_label: Label = $CenterContainer/Story/Message


func _ready() -> void:
	hide()


func start_restoration(player: CharacterBody2D) -> void:
	if is_running or not is_instance_valid(player):
		return
	if bool(session_state.get("origin_core_restored")):
		return
	if (
		int(session_state.get("memory_fragments")) <= 0
		or not bool(session_state.call("has_memory_matrix_completed"))
	):
		return

	is_running = true
	active_player = player
	active_player.velocity = Vector2.ZERO
	active_player.set_physics_process(false)
	world.call("begin_restoration_animation")
	AudioManager.play_sfx(&"core_pulse", -16.0)

	dimmer.color = Color(0.004, 0.016, 0.031, 0.0)
	story_stack.modulate = Color(1.0, 1.0, 1.0, 0.0)
	caption_label.text = "THE ORIGIN CORE"
	show()
	play_restoration_sequence()


func play_restoration_sequence() -> void:
	var opening_tween := create_tween()
	opening_tween.tween_property(dimmer, "color:a", 0.30, 0.7).set_trans(Tween.TRANS_SINE)
	await opening_tween.finished

	for index in range(STORY_LINES.size()):
		if index == 1:
			if not bool(session_state.call("complete_origin_restoration")):
				push_error("Origin restoration could not be recorded after its required Memory Fragment.")
			AudioManager.play_sfx(&"core_restoration", -15.0)
			world.queue_redraw()
		if index == 3:
			if not bool(session_state.call("unlock_chapter_three")):
				push_error("Chapter III could not be unlocked after Origin Core restoration.")
			caption_label.text = "CHAPTER III  /  THE FIRST PRESENCE"
		message_label.text = STORY_LINES[index]
		await fade_story_to(1.0)
		await get_tree().create_timer(STORY_HOLD_DURATIONS[index]).timeout
		await fade_story_to(0.0)

	var closing_tween := create_tween()
	closing_tween.set_parallel(true)
	closing_tween.tween_property(dimmer, "color:a", 0.0, 0.7).set_trans(Tween.TRANS_SINE)
	closing_tween.tween_property(story_stack, "modulate:a", 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	await closing_tween.finished

	hide()
	while not gameplay_keys_are_released():
		await get_tree().process_frame

	if is_instance_valid(active_player):
		active_player.velocity = Vector2.ZERO
		active_player.set_physics_process(true)
	active_player = null
	is_running = false


func fade_story_to(alpha: float) -> void:
	var tween := create_tween()
	tween.tween_property(story_stack, "modulate:a", alpha, FADE_DURATION).set_trans(Tween.TRANS_SINE)
	await tween.finished


func gameplay_keys_are_released() -> bool:
	for key in RELEASE_KEYS:
		if Input.is_key_pressed(key):
			return false
	return true
