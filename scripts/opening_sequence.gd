extends CanvasLayer

enum SequenceStage {
	BLACK_HOLD,
	WORLD_FADE_IN,
	CHAPTER_FADE_IN,
	CHAPTER_HOLD,
	CHAPTER_FADE_OUT,
	CHAPTER_I_FADE_IN,
	CHAPTER_I_HOLD,
	CHAPTER_I_FADE_OUT,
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
const NARRATION_HOLD_DURATIONS := [1.75, 2.1, 2.1, 1.9, 1.8, 1.7, 1.7]
const SKIP_FADE_DURATION := 0.55
const TRANSITION_SHADER := preload("res://shaders/realm_transition.gdshader")

const NARRATION_LINES := [
	"Once, there was a world that gave without end.",
	"Forests stretched beyond the horizon. Rivers connected every living thing.",
	"But humanity learned to take... and forgot to restore.",
	"The forests fell silent. The waters turned. The balance broke.",
	"And the worlds began to fracture.",
	"When everything else faded, one light remained.",
	"A place to begin again."
]

var stage := SequenceStage.BLACK_HOLD
var stage_elapsed := 0.0
var active_line := 0
var skip_was_pressed := false
var skip_black_start_alpha := 0.0
var skip_chapter_start_alpha := 0.0
var skip_narration_start_alpha := 0.0
var player: CharacterBody2D
var distortion_overlay: ColorRect
var distortion_material: ShaderMaterial

@onready var black_overlay: ColorRect = $BlackOverlay
@onready var chapter_title: Control = $ChapterTitle
@onready var chapter_label: Label = $ChapterTitle/ChapterLabel
@onready var chapter_name: Label = $ChapterTitle/ChapterName
@onready var narration: Control = $Narration
@onready var narration_line: Label = $Narration/Line
@onready var session_state: Node = $"../SessionState"


func _ready() -> void:
	resolve_player_reference()
	if not is_instance_valid(player):
		push_error("OpeningSequence requires a CharacterBody2D named 'Player' beside it.")
		set_process(false)
		return
	create_distortion_overlay()
	chapter_label.text = "RE:ORIGIN"
	chapter_name.text = "THE AWAKENING"

	if bool(session_state.get("loaded_from_save")) or RealmTransition.skip_opening_sequence:
		stage = SequenceStage.FINISHED
		set_black_alpha(0.0)
		chapter_title.hide()
		narration.hide()
		distortion_overlay.hide()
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
	if bool(RealmTransition.get("restart_overlay_pending")):
		RealmTransition.call_deferred("release_restart_overlay")


func _process(delta: float) -> void:
	if stage == SequenceStage.FINISHED:
		return
	update_collapse_distortion()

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
				chapter_label.text = "CHAPTER I"
				chapter_name.text = "THE ORIGIN"
				enter_stage(SequenceStage.CHAPTER_I_FADE_IN)

		SequenceStage.CHAPTER_I_FADE_IN:
			set_group_alpha(chapter_title, eased_progress(CHAPTER_FADE_DURATION))
			if stage_elapsed >= CHAPTER_FADE_DURATION:
				set_group_alpha(chapter_title, 1.0)
				enter_stage(SequenceStage.CHAPTER_I_HOLD)

		SequenceStage.CHAPTER_I_HOLD:
			if stage_elapsed >= CHAPTER_HOLD_DURATION:
				enter_stage(SequenceStage.CHAPTER_I_FADE_OUT)

		SequenceStage.CHAPTER_I_FADE_OUT:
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
					play_narration_cue(active_line)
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
	play_narration_cue(active_line)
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
	distortion_overlay.hide()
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


func create_distortion_overlay() -> void:
	distortion_overlay = ColorRect.new()
	distortion_overlay.name = "CollapseDistortion"
	distortion_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	distortion_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	distortion_overlay.hide()
	distortion_material = ShaderMaterial.new()
	distortion_material.shader = TRANSITION_SHADER
	distortion_material.set_shader_parameter("fade_alpha", 0.0)
	distortion_material.set_shader_parameter("fracture_strength", 0.0)
	distortion_material.set_shader_parameter("vortex_progress", 0.0)
	distortion_material.set_shader_parameter("rgb_split_strength", 0.0)
	distortion_material.set_shader_parameter("edge_glitch_strength", 0.0)
	distortion_material.set_shader_parameter("effect_direction", 1.0)
	distortion_overlay.material = distortion_material
	add_child(distortion_overlay)
	move_child(distortion_overlay, 1)


func update_collapse_distortion() -> void:
	var is_collapse_line := active_line >= 2 and active_line <= 4
	var is_narrating := stage in [
		SequenceStage.NARRATION_FADE_IN,
		SequenceStage.NARRATION_HOLD,
		SequenceStage.NARRATION_FADE_OUT
	]
	distortion_overlay.visible = is_collapse_line and is_narrating
	if not distortion_overlay.visible:
		return

	var intensity := 0.16 + sin(Time.get_ticks_msec() * 0.004) * 0.025
	distortion_material.set_shader_parameter("fracture_strength", intensity)
	distortion_material.set_shader_parameter("rgb_split_strength", 0.0035)
	distortion_material.set_shader_parameter("edge_glitch_strength", 0.24)


func play_narration_cue(line_index: int) -> void:
	match line_index:
		2:
			AudioManager.play_sfx(&"rune_wrong", -25.0, 0.78)
		5:
			AudioManager.play_sfx(&"core_pulse", -23.0, 0.78)
		6:
			AudioManager.play_sfx(&"core_restoration", -23.0, 0.82)
