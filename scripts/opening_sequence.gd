extends CanvasLayer

enum SequenceStage {
	BLACK_HOLD,
	WORLD_FADE_IN,
	CHAPTER_FADE_IN,
	CHAPTER_HOLD,
	CHAPTER_FADE_OUT,
	NARRATION_FADE_IN,
	NARRATION_HOLD,
	NARRATION_FADE_OUT,
	SKIP_FADE_OUT,
	WAIT_FOR_KEY_RELEASE,
	FINISHED
}

const BLACK_HOLD_DURATION := 0.35
const WORLD_FADE_DURATION := 1.5
const CHAPTER_FADE_DURATION := 0.8
const CHAPTER_HOLD_DURATION := 1.8
const NARRATION_FADE_DURATION := 0.55
const NARRATION_HOLD_DURATIONS := [2.0, 2.0, 5.2, 2.6]
const SKIP_FADE_DURATION := 0.55

const NARRATION_LINES := [
	"There was nothing.",
	"Then, a presence.",
	"You awaken somewhere unfamiliar — a fragment of land suspended in an endless sky.",
	"At its heart, something waits."
]

var stage := SequenceStage.BLACK_HOLD
var stage_elapsed := 0.0
var active_line := 0
var skip_was_pressed := false
var skip_black_start_alpha := 0.0
var skip_chapter_start_alpha := 0.0
var skip_narration_start_alpha := 0.0
var player: CharacterBody2D

@onready var black_overlay: ColorRect = $BlackOverlay
@onready var chapter_title: Control = $ChapterTitle
@onready var narration: Control = $Narration
@onready var narration_line: Label = $Narration/Line
@onready var session_state: Node = $"../SessionState"


func _ready() -> void:
	resolve_player_reference()
	if not is_instance_valid(player):
		push_error("OpeningSequence requires a CharacterBody2D named 'Player' beside it.")
		set_process(false)
		return

	if bool(session_state.get("loaded_from_save")) or RealmTransition.skip_opening_sequence:
		stage = SequenceStage.FINISHED
		set_black_alpha(0.0)
		chapter_title.hide()
		narration.hide()
		hide()
		player.set_physics_process(true)
		set_process(false)
		return

	player.set_physics_process(false)
	set_black_alpha(1.0)
	set_group_alpha(chapter_title, 0.0)
	set_group_alpha(narration, 0.0)
	chapter_title.show()
	narration.show()


func _process(delta: float) -> void:
	if stage == SequenceStage.FINISHED:
		return

	var skip_pressed := (
		Input.is_key_pressed(KEY_ENTER)
		or Input.is_key_pressed(KEY_KP_ENTER)
		or Input.is_key_pressed(KEY_SPACE)
	)
	var skip_just_pressed := skip_pressed and not skip_was_pressed
	skip_was_pressed = skip_pressed

	if skip_just_pressed and stage != SequenceStage.WAIT_FOR_KEY_RELEASE:
		begin_skip_fade()
		return

	advance_sequence(delta)


func advance_sequence(delta: float) -> void:
	stage_elapsed += delta

	match stage:
		SequenceStage.BLACK_HOLD:
			if stage_elapsed >= BLACK_HOLD_DURATION:
				enter_stage(SequenceStage.WORLD_FADE_IN)

		SequenceStage.WORLD_FADE_IN:
			set_black_alpha(1.0 - eased_progress(WORLD_FADE_DURATION))
			if stage_elapsed >= WORLD_FADE_DURATION:
				set_black_alpha(0.0)
				set_group_alpha(chapter_title, 0.0)
				enter_stage(SequenceStage.CHAPTER_FADE_IN)

		SequenceStage.CHAPTER_FADE_IN:
			set_group_alpha(chapter_title, eased_progress(CHAPTER_FADE_DURATION))
			if stage_elapsed >= CHAPTER_FADE_DURATION:
				set_group_alpha(chapter_title, 1.0)
				enter_stage(SequenceStage.CHAPTER_HOLD)

		SequenceStage.CHAPTER_HOLD:
			if stage_elapsed >= CHAPTER_HOLD_DURATION:
				enter_stage(SequenceStage.CHAPTER_FADE_OUT)

		SequenceStage.CHAPTER_FADE_OUT:
			set_group_alpha(chapter_title, 1.0 - eased_progress(CHAPTER_FADE_DURATION))
			if stage_elapsed >= CHAPTER_FADE_DURATION:
				set_group_alpha(chapter_title, 0.0)
				start_narration()

		SequenceStage.NARRATION_FADE_IN:
			set_group_alpha(narration, eased_progress(NARRATION_FADE_DURATION))
			if stage_elapsed >= NARRATION_FADE_DURATION:
				set_group_alpha(narration, 1.0)
				enter_stage(SequenceStage.NARRATION_HOLD)

		SequenceStage.NARRATION_HOLD:
			if stage_elapsed >= NARRATION_HOLD_DURATIONS[active_line]:
				enter_stage(SequenceStage.NARRATION_FADE_OUT)

		SequenceStage.NARRATION_FADE_OUT:
			set_group_alpha(narration, 1.0 - eased_progress(NARRATION_FADE_DURATION))
			if stage_elapsed >= NARRATION_FADE_DURATION:
				active_line += 1
				if active_line < NARRATION_LINES.size():
					narration_line.text = NARRATION_LINES[active_line]
					set_group_alpha(narration, 0.0)
					enter_stage(SequenceStage.NARRATION_FADE_IN)
				else:
					narration.hide()
					enter_stage(SequenceStage.WAIT_FOR_KEY_RELEASE)

		SequenceStage.SKIP_FADE_OUT:
			var progress := eased_progress(SKIP_FADE_DURATION)
			set_black_alpha(lerpf(skip_black_start_alpha, 0.0, progress))
			set_group_alpha(chapter_title, skip_chapter_start_alpha * (1.0 - progress))
			set_group_alpha(narration, skip_narration_start_alpha * (1.0 - progress))
			if stage_elapsed >= SKIP_FADE_DURATION:
				set_black_alpha(0.0)
				chapter_title.hide()
				narration.hide()
				enter_stage(SequenceStage.WAIT_FOR_KEY_RELEASE)

		SequenceStage.WAIT_FOR_KEY_RELEASE:
			if gameplay_keys_are_released():
				unlock_gameplay()


func begin_skip_fade() -> void:
	skip_black_start_alpha = black_overlay.color.a
	skip_chapter_start_alpha = chapter_title.modulate.a
	skip_narration_start_alpha = narration.modulate.a
	enter_stage(SequenceStage.SKIP_FADE_OUT)


func start_narration() -> void:
	active_line = 0
	narration_line.text = NARRATION_LINES[active_line]
	narration.show()
	set_group_alpha(narration, 0.0)
	enter_stage(SequenceStage.NARRATION_FADE_IN)


func gameplay_keys_are_released() -> bool:
	var keys := [
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE,
		KEY_W, KEY_A, KEY_S, KEY_D,
		KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT,
		KEY_E
	]
	for key in keys:
		if Input.is_key_pressed(key):
			return false
	return true


func unlock_gameplay() -> void:
	stage = SequenceStage.FINISHED
	player.set_physics_process(true)
	hide()
	set_process(false)


func is_complete() -> bool:
	return stage == SequenceStage.FINISHED


func resolve_player_reference() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var candidate := parent.get_node_or_null("Player")
	if candidate is CharacterBody2D:
		player = candidate


func enter_stage(next_stage: SequenceStage) -> void:
	stage = next_stage
	stage_elapsed = 0.0


func eased_progress(duration: float) -> float:
	var progress := clampf(stage_elapsed / duration, 0.0, 1.0)
	return progress * progress * (3.0 - 2.0 * progress)


func set_black_alpha(alpha: float) -> void:
	var color := black_overlay.color
	color.a = alpha
	black_overlay.color = color


func set_group_alpha(group: Control, alpha: float) -> void:
	var modulate := group.modulate
	modulate.a = alpha
	group.modulate = modulate
