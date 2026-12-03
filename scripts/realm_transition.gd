extends Node

const ORIGIN_SCENE_PATH := "res://scenes/main.tscn"
const VERDANT_HOLLOW_SCENE_PATH := "res://scenes/verdant_hollow.tscn"
const ORIGIN_REALM_ID := &"origin"
const VERDANT_HOLLOW_REALM_ID := &"verdant_hollow"
const ORIGIN_RETURN_SPAWN := Vector2(176.0, 166.0)
const FADE_OUT_DURATION := 0.45
const FADE_IN_DURATION := 0.55
const ARRIVAL_COOLDOWN_SECONDS := 0.45
const RELEASE_KEYS := [
	KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER,
	KEY_W, KEY_A, KEY_S, KEY_D,
	KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT
]

var current_realm: StringName = ORIGIN_REALM_ID
var is_transitioning := false
var arrival_cooldown := 0.0
var has_pending_transition := false
var pending_session_snapshot: Dictionary = {}
var pending_spawn_position := Vector2.ZERO
var has_pending_spawn_position := false
var skip_opening_sequence := false
var startup_save_checked := false

var fade_layer: CanvasLayer
var fade_rect: ColorRect
var active_fade_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	fade_layer = CanvasLayer.new()
	fade_layer.name = "RealmTransitionLayer"
	fade_layer.layer = 100
	add_child(fade_layer)

	fade_rect = ColorRect.new()
	fade_rect.name = "FadeOverlay"
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_rect.color = Color(0.008, 0.016, 0.032, 0.0)
	fade_rect.hide()
	fade_layer.add_child(fade_rect)


func _process(delta: float) -> void:
	if arrival_cooldown > 0.0:
		arrival_cooldown = maxf(arrival_cooldown - delta, 0.0)


func is_transition_locked() -> bool:
	return is_transitioning or arrival_cooldown > 0.0


func begin_realm_transition(
	target_realm: StringName,
	target_scene_path: String,
	spawn_position: Vector2,
	use_spawn_position: bool,
	session_state: Node
) -> void:
	if is_transitioning:
		return

	is_transitioning = true
	fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	fade_rect.show()
	if is_instance_valid(active_fade_tween) and active_fade_tween.is_running():
		active_fade_tween.kill()

	active_fade_tween = create_tween()
	active_fade_tween.tween_property(
		fade_rect,
		"color:a",
		1.0,
		FADE_OUT_DURATION
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await active_fade_tween.finished

	if is_instance_valid(session_state) and session_state.has_method("export_state"):
		pending_session_snapshot = session_state.call("export_state")
	else:
		pending_session_snapshot = {}

	has_pending_transition = true
	pending_spawn_position = spawn_position
	has_pending_spawn_position = use_spawn_position
	skip_opening_sequence = true
	current_realm = target_realm

	SaveManager.save_for_realm_transition(
		String(target_realm),
		pending_session_snapshot,
		spawn_position if use_spawn_position else Vector2.ZERO,
		use_spawn_position
	)

	var change_error := get_tree().change_scene_to_file(target_scene_path)
	if change_error != OK:
		push_error("Could not load realm scene '%s': %s" % [target_scene_path, error_string(change_error)])
		has_pending_transition = false
		has_pending_spawn_position = false
		fade_rect.color.a = 0.0
		fade_rect.hide()
		fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		is_transitioning = false
		return

	await get_tree().process_frame
	await get_tree().process_frame
	finish_realm_arrival()


func prepare_resume_fade() -> void:
	if is_instance_valid(fade_rect):
		fade_rect.color.a = 1.0
		fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
		fade_rect.show()


func resume_saved_realm_if_needed() -> bool:
	if startup_save_checked or has_pending_transition:
		return false
	startup_save_checked = true

	var saved_data := SaveManager.get_loaded_save()
	if saved_data.is_empty():
		return false

	var saved_realm := String(saved_data.get("current_realm", String(ORIGIN_REALM_ID)))
	if saved_realm != String(VERDANT_HOLLOW_REALM_ID):
		current_realm = ORIGIN_REALM_ID
		return false

	is_transitioning = true
	current_realm = VERDANT_HOLLOW_REALM_ID
	skip_opening_sequence = true
	fade_rect.color.a = 1.0
	fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	fade_rect.show()

	var change_error := get_tree().change_scene_to_file(VERDANT_HOLLOW_SCENE_PATH)
	if change_error != OK:
		push_error("Could not resume saved realm Verdant Hollow: %s" % error_string(change_error))
		current_realm = ORIGIN_REALM_ID
		fade_rect.color.a = 0.0
		fade_rect.hide()
		fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		is_transitioning = false
		return false

	await get_tree().process_frame
	await get_tree().process_frame
	finish_realm_arrival()
	return true


func finish_realm_arrival() -> void:
	var scene := get_tree().current_scene
	var player := scene.get_node_or_null("Player") as CharacterBody2D if is_instance_valid(scene) else null
	if is_instance_valid(player):
		player.velocity = Vector2.ZERO
		player.set_physics_process(false)
		var camera := player.get_node_or_null("Camera2D") as Camera2D
		if is_instance_valid(camera):
			camera.reset_smoothing()

	if is_instance_valid(active_fade_tween) and active_fade_tween.is_running():
		active_fade_tween.kill()
	active_fade_tween = create_tween()
	active_fade_tween.tween_property(
		fade_rect,
		"color:a",
		0.0,
		FADE_IN_DURATION
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await active_fade_tween.finished

	fade_rect.hide()
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	while not gameplay_keys_are_released():
		await get_tree().process_frame

	if is_instance_valid(player):
		player.velocity = Vector2.ZERO
		player.set_physics_process(true)

	arrival_cooldown = ARRIVAL_COOLDOWN_SECONDS
	is_transitioning = false
	SaveManager.request_save()


func consume_pending_transition() -> Dictionary:
	if not has_pending_transition:
		return {}
	var payload := {
		"progression": pending_session_snapshot.duplicate(true),
		"has_spawn_position": has_pending_spawn_position,
		"spawn_position": pending_spawn_position
	}
	has_pending_transition = false
	has_pending_spawn_position = false
	pending_session_snapshot.clear()
	return payload


func reset_for_new_journey() -> void:
	current_realm = ORIGIN_REALM_ID
	is_transitioning = false
	arrival_cooldown = 0.0
	has_pending_transition = false
	pending_session_snapshot.clear()
	pending_spawn_position = Vector2.ZERO
	has_pending_spawn_position = false
	skip_opening_sequence = false
	startup_save_checked = false
	if is_instance_valid(fade_rect):
		fade_rect.color.a = 0.0
		fade_rect.hide()
		fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE


func gameplay_keys_are_released() -> bool:
	for key in RELEASE_KEYS:
		if Input.is_key_pressed(key):
			return false
	return true
