extends Node

const ORIGIN_SCENE_PATH := "res://scenes/main.tscn"
const VERDANT_HOLLOW_SCENE_PATH := "res://scenes/verdant_hollow.tscn"
const ORIGIN_REALM_ID := &"origin"
const VERDANT_HOLLOW_REALM_ID := &"verdant_hollow"
const ORIGIN_RETURN_SPAWN := Vector2(176.0, 166.0)
const FADE_OUT_DURATION := 0.45
const FADE_IN_DURATION := 0.55
const ARRIVAL_COOLDOWN_SECONDS := 0.45
const ARRIVAL_REVEAL_DURATION := 2.2
const ARRIVAL_LINE_HOLD_DURATION := 1.0
const FRACTURE_OUT_DURATION := 1.9
const FRACTURE_REVEAL_DURATION := 1.1
const TRANSITION_SHADER := preload("res://shaders/realm_transition.gdshader")
const SHARD_SCREEN_POSITIONS := [
	Vector2(0.07, 0.12), Vector2(0.29, 0.04), Vector2(0.52, 0.08),
	Vector2(0.83, 0.10), Vector2(0.96, 0.28), Vector2(0.91, 0.52),
	Vector2(0.98, 0.82), Vector2(0.72, 0.94), Vector2(0.45, 0.91),
	Vector2(0.18, 0.97), Vector2(0.03, 0.72), Vector2(0.12, 0.43)
]
const SHARD_COLORS := [
	Color(0.30, 0.58, 0.66, 0.78), Color(0.16, 0.43, 0.48, 0.82),
	Color(0.42, 0.61, 0.67, 0.74), Color(0.25, 0.49, 0.54, 0.82)
]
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
var pending_homecoming_narrative := false
var skip_opening_sequence := false
var startup_save_checked := false
var restart_overlay_pending := false

var fade_layer: CanvasLayer
var fade_rect: ColorRect
var fracture_shard_layer: Node2D
var fracture_shards: Array[Polygon2D] = []
var shard_home_positions: Array[Vector2] = []
var shard_home_scales: Array[Vector2] = []
var transition_card: Control
var transition_title: Label
var transition_subtitle: Label
var transition_material: ShaderMaterial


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
	transition_material = ShaderMaterial.new()
	transition_material.shader = TRANSITION_SHADER
	transition_material.set_shader_parameter("fade_alpha", 0.0)
	transition_material.set_shader_parameter("fracture_strength", 0.0)
	transition_material.set_shader_parameter("vortex_progress", 0.0)
	transition_material.set_shader_parameter("rgb_split_strength", 0.0)
	transition_material.set_shader_parameter("edge_glitch_strength", 0.0)
	fade_rect.material = transition_material
	fade_layer.add_child(fade_rect)

	fracture_shard_layer = Node2D.new()
	fracture_shard_layer.name = "FractureShards"
	fracture_shard_layer.hide()
	fade_layer.add_child(fracture_shard_layer)
	create_fracture_shards()

	transition_card = Control.new()
	transition_card.name = "TransitionCard"
	transition_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	transition_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	transition_card.hide()
	fade_layer.add_child(transition_card)

	transition_title = Label.new()
	transition_title.name = "Title"
	transition_title.anchor_left = 0.5
	transition_title.anchor_top = 0.5
	transition_title.anchor_right = 0.5
	transition_title.anchor_bottom = 0.5
	transition_title.offset_left = -500.0
	transition_title.offset_top = -27.0
	transition_title.offset_right = 500.0
	transition_title.offset_bottom = 10.0
	transition_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	transition_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	transition_title.add_theme_color_override("font_color", Color(0.87, 0.92, 0.82, 1.0))
	transition_title.add_theme_font_size_override("font_size", 25)
	transition_card.add_child(transition_title)

	transition_subtitle = Label.new()
	transition_subtitle.name = "Subtitle"
	transition_subtitle.anchor_left = 0.5
	transition_subtitle.anchor_top = 0.5
	transition_subtitle.anchor_right = 0.5
	transition_subtitle.anchor_bottom = 0.5
	transition_subtitle.offset_left = -500.0
	transition_subtitle.offset_top = 15.0
	transition_subtitle.offset_right = 500.0
	transition_subtitle.offset_bottom = 48.0
	transition_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	transition_subtitle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	transition_subtitle.add_theme_color_override("font_color", Color(0.72, 0.80, 0.68, 0.9))
	transition_subtitle.add_theme_font_size_override("font_size", 16)
	transition_card.add_child(transition_subtitle)


func create_fracture_shards() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	for index in range(SHARD_SCREEN_POSITIONS.size()):
		var shard := Polygon2D.new()
		shard.name = "FractureShard%d" % index
		var width := 36.0 + float(index % 4) * 15.0
		var height := 24.0 + float(index % 3) * 13.0
		shard.polygon = PackedVector2Array([
			Vector2(-width * 0.52, -height * 0.30),
			Vector2(width * 0.18, -height * 0.58),
			Vector2(width * 0.56, height * 0.12),
			Vector2(-width * 0.14, height * 0.52)
		])
		shard.color = SHARD_COLORS[index % SHARD_COLORS.size()]
		shard_home_positions.append(viewport_size * SHARD_SCREEN_POSITIONS[index])
		var home_scale := Vector2(
			0.82 + float(index % 3) * 0.12,
			0.84 + float(index % 2) * 0.18
		)
		shard_home_scales.append(home_scale)
		shard.position = shard_home_positions[index]
		shard.scale = home_scale
		fracture_shard_layer.add_child(shard)
		fracture_shards.append(shard)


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
	session_state: Node,
	show_arrival_intro: bool = false
) -> void:
	if is_transitioning:
		return

	var previous_realm := current_realm
	var previous_player := get_tree().current_scene.get_node_or_null("Player") as CharacterBody2D
	pending_homecoming_narrative = (
		previous_realm == VERDANT_HOLLOW_REALM_ID
		and target_realm == ORIGIN_REALM_ID
		and is_instance_valid(session_state)
		and bool(session_state.get("heart_fragment_awarded"))
		and not bool(session_state.get("heart_fragment_deposited"))
	)
	is_transitioning = true
	fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	fade_rect.show()
	set_screen_fade(0.0)
	fracture_shard_layer.show()
	transition_title.text = (
		"BEYOND THE ORIGIN"
		if target_realm == VERDANT_HOLLOW_REALM_ID
		else "THE ORIGIN REFORMS"
	)
	transition_subtitle.text = (
		"A world forgotten by time..."
		if target_realm == VERDANT_HOLLOW_REALM_ID
		else "The path home remembers you."
	)
	var transition_direction := 1.0 if target_realm == VERDANT_HOLLOW_REALM_ID else -1.0
	var pieces_move_outward := target_realm == ORIGIN_REALM_ID
	transition_card.show()
	transition_card.modulate.a = 0.0
	AudioManager.set_core_hum_enabled(false)
	AudioManager.play_sfx(&"core_pulse", -13.0, 0.72)
	var fracture_audio := create_tween().set_parallel(true)
	fracture_audio.tween_callback(AudioManager.play_sfx.bind(&"rune_wrong", -18.0, 1.08)).set_delay(0.38)
	fracture_audio.tween_callback(AudioManager.play_sfx.bind(&"rune_wrong", -15.0, 1.24)).set_delay(0.82)
	fracture_audio.tween_callback(AudioManager.play_sfx.bind(&"core_restoration", -13.0, 0.76)).set_delay(1.38)
	fracture_audio.tween_callback(AudioManager.play_sfx.bind(&"core_interact", -12.0, 0.72)).set_delay(1.62)

	var first_fracture := create_tween().set_parallel(true)
	first_fracture.tween_method(
		set_fracture_progress.bind(transition_direction),
		0.0,
		0.34,
		0.55
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	first_fracture.tween_property(transition_card, "modulate:a", 1.0, 0.42)
	await first_fracture.finished

	var shard_tween := animate_fracture_shards(pieces_move_outward, FRACTURE_OUT_DURATION)
	var collapse_tween := create_tween().set_parallel(true)
	collapse_tween.tween_method(
		set_fracture_progress.bind(transition_direction),
		0.34,
		1.0,
		FRACTURE_OUT_DURATION
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	collapse_tween.tween_property(transition_card, "modulate:a", 0.0, 0.4).set_delay(0.72)
	await await_parallel_tweens(collapse_tween, shard_tween)
	transition_card.hide()
	AudioManager.play_sfx(&"core_restoration", -10.0, 0.68)
	AudioManager.fade_audio_for_transition(0.2)
	await get_tree().create_timer(0.2).timeout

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
		pending_homecoming_narrative = false
		current_realm = previous_realm
		set_screen_fade(0.0)
		set_fracture_progress(0.0, transition_direction)
		fade_rect.hide()
		fracture_shard_layer.hide()
		fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if is_instance_valid(previous_player):
			previous_player.set_physics_process(true)
		AudioManager.set_core_hum_enabled(previous_realm == ORIGIN_REALM_ID)
		is_transitioning = false
		return

	await get_tree().process_frame
	await get_tree().process_frame
	await finish_realm_arrival(show_arrival_intro, target_realm, true)


func prepare_resume_fade() -> void:
	if is_instance_valid(fade_rect):
		set_screen_fade(1.0)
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
	set_fracture_progress(0.0, 1.0)
	set_screen_fade(1.0)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	fade_rect.show()

	var change_error := get_tree().change_scene_to_file(VERDANT_HOLLOW_SCENE_PATH)
	if change_error != OK:
		push_error("Could not resume saved realm Verdant Hollow: %s" % error_string(change_error))
		current_realm = ORIGIN_REALM_ID
		set_screen_fade(0.0)
		fade_rect.hide()
		fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		is_transitioning = false
		return false

	await get_tree().process_frame
	await get_tree().process_frame
	await finish_realm_arrival()
	return true


func finish_realm_arrival(
	show_arrival_intro: bool = false,
	arriving_realm: StringName = ORIGIN_REALM_ID,
	use_fracture_reveal: bool = false
) -> void:
	var scene := get_tree().current_scene
	var player := scene.get_node_or_null("Player") as CharacterBody2D if is_instance_valid(scene) else null
	if is_instance_valid(player):
		player.velocity = Vector2.ZERO
		player.set_physics_process(false)
		var camera := player.get_node_or_null("Camera2D") as Camera2D
		if is_instance_valid(camera):
			camera.reset_smoothing()

	if use_fracture_reveal:
		await play_fracture_arrival_reveal(
			show_arrival_intro and arriving_realm == VERDANT_HOLLOW_REALM_ID,
			arriving_realm
		)
	else:
		transition_card.hide()
		var reveal_tween := create_tween().set_parallel(true)
		reveal_tween.tween_method(set_screen_fade, 1.0, 0.0, FADE_IN_DURATION)
		await reveal_tween.finished

	if pending_homecoming_narrative and arriving_realm == ORIGIN_REALM_ID:
		var arrival_state := scene.get_node_or_null("SessionState") if is_instance_valid(scene) else null
		if (
			is_instance_valid(arrival_state)
			and arrival_state.has_method("mark_returned_to_origin_with_heart_fragment")
			and bool(arrival_state.call("mark_returned_to_origin_with_heart_fragment"))
		):
			await play_homecoming_narrative()
		pending_homecoming_narrative = false

	fade_rect.hide()
	fracture_shard_layer.hide()
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	while not gameplay_keys_are_released():
		await get_tree().process_frame

	if is_instance_valid(player):
		player.velocity = Vector2.ZERO
		player.set_physics_process(true)

	arrival_cooldown = ARRIVAL_COOLDOWN_SECONDS
	is_transitioning = false
	SaveManager.request_save()


func play_homecoming_narrative() -> void:
	transition_title.text = "A living memory comes home."
	transition_subtitle.text = "The Heart Fragment carries a promise: this world can grow again."
	AudioManager.play_sfx(&"core_restoration", -21.0, 1.08)
	transition_card.modulate.a = 0.0
	transition_card.show()
	var fade_in := create_tween()
	fade_in.tween_property(transition_card, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_SINE)
	await fade_in.finished
	await get_tree().create_timer(2.4).timeout
	var fade_out := create_tween()
	fade_out.tween_property(transition_card, "modulate:a", 0.0, 0.32).set_trans(Tween.TRANS_SINE)
	await fade_out.finished
	transition_card.hide()


func play_fracture_arrival_reveal(show_intro: bool, arriving_realm: StringName) -> void:
	set_screen_fade(1.0)
	fracture_shard_layer.show()
	var transition_direction := -1.0 if arriving_realm == ORIGIN_REALM_ID else 1.0
	var reveal_duration := ARRIVAL_REVEAL_DURATION if show_intro else FRACTURE_REVEAL_DURATION
	AudioManager.play_sfx(&"echo_collect", -26.0, 0.82)

	if show_intro:
		transition_card.show()
		transition_title.text = "BEYOND THE ORIGIN"
		transition_subtitle.text = "A world forgotten by time..."
		transition_card.modulate.a = 1.0
	else:
		transition_card.hide()

	var shard_tween := animate_fracture_shards(true, reveal_duration)
	var reveal_tween := create_tween().set_parallel(true)
	reveal_tween.tween_method(
		set_fracture_progress.bind(transition_direction),
		1.0,
		0.0,
		reveal_duration
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if show_intro:
		reveal_tween.tween_property(transition_card, "modulate:a", 1.0, 0.28)
	await await_parallel_tweens(reveal_tween, shard_tween)
	set_screen_fade(0.0)

	if show_intro:
		await get_tree().create_timer(0.55).timeout
		for line in [
			"The air feels different here.",
			"Ancient life stirs beneath the silence.",
			"Somewhere in this forgotten place, something waits."
		]:
			transition_title.text = line
			transition_subtitle.text = ""
			transition_card.modulate.a = 0.0
			var line_in := create_tween()
			line_in.tween_property(transition_card, "modulate:a", 1.0, 0.28)
			await line_in.finished
			await get_tree().create_timer(ARRIVAL_LINE_HOLD_DURATION).timeout
			var line_out := create_tween()
			line_out.tween_property(transition_card, "modulate:a", 0.0, 0.32)
			await line_out.finished

	transition_card.hide()
	fracture_shard_layer.hide()


func animate_fracture_shards(flow_outward: bool, duration: float) -> Tween:
	var viewport_center := get_viewport().get_visible_rect().size * 0.5
	fracture_shard_layer.show()
	var tween := create_tween().set_parallel(true)
	for index in range(fracture_shards.size()):
		var shard := fracture_shards[index]
		var home := shard_home_positions[index]
		var center_offset := Vector2(
			cos(float(index) * 2.4) * 18.0,
			sin(float(index) * 1.8) * 16.0
		)
		var center := viewport_center + center_offset
		var home_scale := shard_home_scales[index]
		shard.position = center if flow_outward else home
		shard.scale = Vector2(0.12, 0.12) if flow_outward else home_scale
		shard.rotation = float(index) * 0.71
		shard.modulate.a = 0.7
		var target_position := home if flow_outward else center
		var target_scale := home_scale if flow_outward else Vector2(0.08, 0.08)
		tween.tween_property(shard, "position", target_position, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tween.tween_property(shard, "scale", target_scale, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tween.tween_property(shard, "rotation", shard.rotation + 1.5, duration)
		tween.tween_property(shard, "modulate:a", 0.0, duration)
	return tween


func await_parallel_tweens(primary: Tween, secondary: Tween) -> void:
	await primary.finished
	# The secondary tween may finish on the same frame as the primary one.
	if secondary.is_running():
		await secondary.finished


func set_screen_fade(alpha: float) -> void:
	transition_material.set_shader_parameter("fade_alpha", clampf(alpha, 0.0, 1.0))


func set_fracture_progress(progress: float, direction: float) -> void:
	var strength := clampf(progress, 0.0, 1.0)
	transition_material.set_shader_parameter("fracture_strength", strength)
	transition_material.set_shader_parameter("vortex_progress", strength)
	transition_material.set_shader_parameter("rgb_split_strength", strength * 0.02)
	transition_material.set_shader_parameter("edge_glitch_strength", strength)
	transition_material.set_shader_parameter(
		"fade_alpha",
		smoothstep(0.72, 1.0, strength)
	)
	transition_material.set_shader_parameter("effect_direction", direction)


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


func reset_for_new_journey(keep_restart_fade: bool = false) -> void:
	current_realm = ORIGIN_REALM_ID
	is_transitioning = false
	arrival_cooldown = 0.0
	has_pending_transition = false
	pending_session_snapshot.clear()
	pending_spawn_position = Vector2.ZERO
	has_pending_spawn_position = false
	pending_homecoming_narrative = false
	skip_opening_sequence = false
	startup_save_checked = false
	restart_overlay_pending = keep_restart_fade
	if is_instance_valid(transition_card):
		transition_card.hide()
	if is_instance_valid(transition_material):
		set_fracture_progress(0.0, 1.0)
		set_screen_fade(0.0)
	if is_instance_valid(fracture_shard_layer):
		fracture_shard_layer.hide()
	if is_instance_valid(fade_rect):
		if keep_restart_fade:
			set_screen_fade(1.0)
			fade_rect.show()
			fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
		else:
			fade_rect.hide()
			fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE


func release_restart_overlay() -> void:
	if not restart_overlay_pending or not is_instance_valid(fade_rect):
		return
	restart_overlay_pending = false
	var fade := create_tween()
	fade.tween_method(set_screen_fade, 1.0, 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	await fade.finished
	fade_rect.hide()
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE


func gameplay_keys_are_released() -> bool:
	for key in RELEASE_KEYS:
		if Input.is_key_pressed(key):
			return false
	return true
