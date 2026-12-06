extends CanvasLayer

const JOYSTICK_MAX_DISTANCE := 54.0
const JOYSTICK_DEADZONE := 0.14
const MOUSE_POINTER_INDEX := -2

@export var debug_preview_in_editor := true

var touch_detected := false
var joystick_pointer_index := -1
var interact_pointer_index := -1
var jump_pointer_index := -1
var joystick_vector := Vector2.ZERO
var interact_pressed := false
var jump_pressed := false

var base_normal_style: StyleBoxFlat
var base_active_style: StyleBoxFlat
var knob_normal_style: StyleBoxFlat
var knob_active_style: StyleBoxFlat
var interact_normal_style: StyleBoxFlat
var interact_pressed_style: StyleBoxFlat
var jump_normal_style: StyleBoxFlat
var jump_pressed_style: StyleBoxFlat

@onready var root_control: Control = $Root
@onready var joystick_control: Control = $Root/VirtualJoystick
@onready var joystick_base_ring: Panel = $Root/VirtualJoystick/BaseRing
@onready var joystick_thumb_knob: Panel = $Root/VirtualJoystick/ThumbKnob
@onready var interact_control: Control = $Root/InteractButton
@onready var interact_background: Panel = $Root/InteractButton/Background
@onready var interact_label: Label = $Root/InteractButton/Label
@onready var jump_control: Control = $Root/JumpButton
@onready var jump_background: Panel = $Root/JumpButton/Background

@onready var player: CharacterBody2D = get_parent().get_node_or_null("Player") as CharacterBody2D
@onready var echo_flight: CanvasLayer = get_parent().get_node_or_null("EchoFlight") as CanvasLayer
@onready var player_menus: CanvasLayer = get_parent().get_node_or_null("PlayerMenus") as CanvasLayer
@onready var world: Node2D = get_parent().get_node_or_null("World") as Node2D
@onready var auren: Node2D = get_parent().get_node_or_null("Auren") as Node2D
@onready var core_restoration: CanvasLayer = get_parent().get_node_or_null("CoreRestoration") as CanvasLayer
@onready var memory_matrix: CanvasLayer = get_parent().get_node_or_null("MemoryMatrix") as CanvasLayer
@onready var opening_sequence: CanvasLayer = get_parent().get_node_or_null("OpeningSequence") as CanvasLayer
@onready var context_prompt: Label = get_parent().get_node_or_null("Interface/ContextPrompt") as Label
@onready var controls_hint: Label = get_parent().get_node_or_null("Interface/Controls") as Label


func _ready() -> void:
	add_to_group("touch_controls")
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 100
	touch_detected = (
		DisplayServer.is_touchscreen_available()
		or OS.has_feature("mobile")
		or OS.has_feature("android")
		or OS.has_feature("ios")
		or OS.has_feature("web_android")
		or OS.has_feature("web_ios")
	)
	prepare_styles()
	center_joystick_knob()
	apply_visual_styles()
	sync_visibility()


func prepare_styles() -> void:
	base_normal_style = make_circle_style(
		72,
		Color(0.008, 0.022, 0.035, 0.56),
		Color(0.32, 0.58, 0.46, 0.78),
		2
	)
	base_active_style = make_circle_style(
		72,
		Color(0.012, 0.036, 0.048, 0.68),
		Color(0.54, 0.84, 0.62, 0.94),
		2
	)
	knob_normal_style = make_circle_style(
		26,
		Color(0.035, 0.11, 0.10, 0.92),
		Color(0.76, 0.68, 0.44, 0.86),
		2
	)
	knob_active_style = make_circle_style(
		26,
		Color(0.055, 0.17, 0.14, 0.98),
		Color(0.94, 0.85, 0.52, 0.98),
		2
	)
	interact_normal_style = make_circle_style(
		12,
		Color(0.012, 0.035, 0.043, 0.88),
		Color(0.42, 0.70, 0.52, 0.90),
		2
	)
	interact_pressed_style = make_circle_style(
		12,
		Color(0.035, 0.095, 0.075, 0.96),
		Color(0.84, 0.76, 0.48, 0.98),
		2
	)
	jump_normal_style = make_circle_style(
		42,
		Color(0.012, 0.035, 0.043, 0.88),
		Color(0.42, 0.70, 0.52, 0.90),
		2
	)
	jump_pressed_style = make_circle_style(
		42,
		Color(0.035, 0.095, 0.075, 0.96),
		Color(0.84, 0.76, 0.48, 0.98),
		2
	)


func make_circle_style(
	radius: int,
	bg_color: Color,
	border_color: Color,
	border_width: int
) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg_color
	style.border_color = border_color
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	return style


func _process(_delta: float) -> void:
	sync_visibility()


func is_controls_enabled() -> bool:
	return touch_detected or debug_preview_in_editor


func sync_visibility() -> void:
	var enabled := is_controls_enabled()
	if not enabled:
		visible = false
		if is_instance_valid(controls_hint):
			controls_hint.visible = true
		reset_touch_state()
		return

	var echo_flight_player := (
		echo_flight.get_node_or_null("FlightWorld/FlightPlayer") as CharacterBody2D
		if is_instance_valid(echo_flight)
		else null
	)
	var transition_locked := RealmTransition.is_transition_locked()
	var menu_open := (
		is_instance_valid(player_menus)
		and (
			bool(player_menus.get("is_menu_open"))
			or bool(player_menus.get("controls_restoring"))
		)
	)
	var opening_active := (
		is_instance_valid(opening_sequence)
		and not bool(opening_sequence.call("is_complete"))
	)
	var world_dialogue_open := (
		is_instance_valid(world)
		and world.get("dialogue_stage") != null
		and int(world.get("dialogue_stage")) >= 0
	)
	var auren_dialogue_open := (
		is_instance_valid(auren)
		and bool(auren.get("dialogue_active"))
	)
	var auren_busy := (
		is_instance_valid(auren)
		and (
			bool(auren.get("intro_active"))
			or bool(auren.get("controls_restoring"))
		)
	)
	var core_busy := (
		is_instance_valid(core_restoration)
		and bool(core_restoration.get("is_running"))
	)
	var matrix_open := is_instance_valid(memory_matrix) and memory_matrix.visible
	var flight_flying := (
		is_instance_valid(echo_flight)
		and echo_flight.visible
		and is_instance_valid(echo_flight_player)
		and echo_flight_player.is_physics_processing()
	)
	var player_can_walk := (
		is_instance_valid(player)
		and player.is_physics_processing()
	)

	var blocked := (
		transition_locked
		or menu_open
		or opening_active
		or auren_busy
		or core_busy
		or matrix_open
	)
	var show_joystick := not blocked and (player_can_walk or flight_flying)
	var show_jump := not blocked and player_can_walk
	var interact_ready := (
		not transition_locked
		and not menu_open
		and not opening_active
		and not auren_busy
		and not core_busy
		and not matrix_open
		and (
			world_dialogue_open
			or auren_dialogue_open
			or (is_instance_valid(context_prompt) and context_prompt.visible and player_can_walk)
		)
	)
	var show_interact := interact_ready or (debug_preview_in_editor and show_joystick)

	visible = show_joystick or show_jump or show_interact
	joystick_control.visible = show_joystick
	jump_control.visible = show_jump
	interact_control.visible = show_interact
	if is_instance_valid(controls_hint):
		controls_hint.visible = not show_joystick

	if show_interact:
		interact_control.modulate.a = 1.0 if interact_ready else 0.42
		interact_label.text = (
			"CONTINUE"
			if (world_dialogue_open or auren_dialogue_open)
			else "INTERACT"
		)

	if not show_joystick and joystick_pointer_index != -1:
		clear_joystick_state()
	if not show_jump and jump_pointer_index != -1:
		release_jump_action()
	if not interact_ready and interact_pointer_index != -1:
		release_interact_action()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if not touch_detected:
			touch_detected = true
			sync_visibility()
		var touch_event := event as InputEventScreenTouch
		if touch_event.pressed:
			handle_pointer_pressed(touch_event.index, touch_event.position)
		else:
			handle_pointer_released(touch_event.index)
	elif event is InputEventScreenDrag:
		var drag_event := event as InputEventScreenDrag
		if drag_event.index == joystick_pointer_index and joystick_control.visible:
			update_joystick_from_screen_position(drag_event.position)
	elif debug_preview_in_editor and event is InputEventMouseButton:
		var mouse_button := event as InputEventMouseButton
		if mouse_button.button_index == MOUSE_BUTTON_LEFT:
			if mouse_button.pressed:
				handle_pointer_pressed(MOUSE_POINTER_INDEX, mouse_button.position)
			else:
				handle_pointer_released(MOUSE_POINTER_INDEX)
	elif debug_preview_in_editor and event is InputEventMouseMotion:
		var mouse_motion := event as InputEventMouseMotion
		if joystick_pointer_index == MOUSE_POINTER_INDEX and joystick_control.visible:
			update_joystick_from_screen_position(mouse_motion.position)


func handle_pointer_pressed(pointer_index: int, screen_position: Vector2) -> void:
	if not visible:
		return

	if interact_control.visible and interact_control.modulate.a > 0.9 and interact_pointer_index == -1:
		var interact_local := to_control_local(interact_control, screen_position)
		if Rect2(Vector2.ZERO, interact_control.size).has_point(interact_local):
			interact_pointer_index = pointer_index
			trigger_interact_press()
			get_viewport().set_input_as_handled()
			return

	if jump_control.visible and jump_pointer_index == -1:
		var jump_local := to_control_local(jump_control, screen_position)
		var jump_radius := jump_control.size.x * 0.5 + 8.0
		if jump_local.distance_to(jump_control.size * 0.5) <= jump_radius:
			jump_pointer_index = pointer_index
			trigger_jump_press()
			get_viewport().set_input_as_handled()
			return

	if joystick_control.visible and joystick_pointer_index == -1:
		var joy_local := to_control_local(joystick_control, screen_position)
		if Rect2(Vector2(-12.0, -12.0), joystick_control.size + Vector2(24.0, 24.0)).has_point(joy_local):
			joystick_pointer_index = pointer_index
			update_joystick_from_screen_position(screen_position)
			apply_visual_styles()
			get_viewport().set_input_as_handled()


func handle_pointer_released(pointer_index: int) -> void:
	if pointer_index == joystick_pointer_index:
		clear_joystick_state()
	if pointer_index == interact_pointer_index:
		release_interact_action()
	if pointer_index == jump_pointer_index:
		release_jump_action()


func to_control_local(control: Control, screen_position: Vector2) -> Vector2:
	return control.get_global_transform_with_canvas().affine_inverse() * screen_position


func update_joystick_from_screen_position(screen_position: Vector2) -> void:
	var local_pos := to_control_local(joystick_control, screen_position)
	var center := joystick_control.size * 0.5
	var offset := local_pos - center
	var distance := offset.length()
	if distance > JOYSTICK_MAX_DISTANCE:
		offset = offset / distance * JOYSTICK_MAX_DISTANCE
		distance = JOYSTICK_MAX_DISTANCE

	joystick_thumb_knob.position = center - joystick_thumb_knob.size * 0.5 + offset
	var strength := distance / JOYSTICK_MAX_DISTANCE
	if strength < JOYSTICK_DEADZONE:
		joystick_vector = Vector2.ZERO
	else:
		var scaled := (strength - JOYSTICK_DEADZONE) / (1.0 - JOYSTICK_DEADZONE)
		joystick_vector = offset.normalized() * clampf(scaled, 0.0, 1.0)


func center_joystick_knob() -> void:
	if is_instance_valid(joystick_control) and is_instance_valid(joystick_thumb_knob):
		joystick_thumb_knob.position = (
			joystick_control.size * 0.5 - joystick_thumb_knob.size * 0.5
		)


func apply_visual_styles() -> void:
	if is_instance_valid(joystick_base_ring) and is_instance_valid(joystick_thumb_knob):
		var joy_active := joystick_pointer_index != -1
		joystick_base_ring.add_theme_stylebox_override(
			"panel",
			base_active_style if joy_active else base_normal_style
		)
		joystick_thumb_knob.add_theme_stylebox_override(
			"panel",
			knob_active_style if joy_active else knob_normal_style
		)
	if is_instance_valid(interact_background):
		interact_background.add_theme_stylebox_override(
			"panel",
			interact_pressed_style if interact_pressed else interact_normal_style
		)
	if is_instance_valid(jump_background):
		jump_background.add_theme_stylebox_override(
			"panel",
			jump_pressed_style if jump_pressed else jump_normal_style
		)


func trigger_jump_press() -> void:
	jump_pressed = true
	apply_visual_styles()
	Input.action_press(&"jump")


func release_jump_action() -> void:
	var was_pressed := jump_pressed
	jump_pointer_index = -1
	jump_pressed = false
	apply_visual_styles()
	if was_pressed:
		Input.action_release(&"jump")


func trigger_interact_press() -> void:
	interact_pressed = true
	apply_visual_styles()

	if is_instance_valid(auren) and bool(auren.get("dialogue_active")):
		auren.call("advance_dialogue")
		return

	var press_event := InputEventAction.new()
	press_event.action = &"interact"
	press_event.pressed = true
	Input.parse_input_event(press_event)


func release_interact_action() -> void:
	var was_pressed := interact_pressed
	interact_pointer_index = -1
	interact_pressed = false
	apply_visual_styles()
	if was_pressed:
		var release_event := InputEventAction.new()
		release_event.action = &"interact"
		release_event.pressed = false
		Input.parse_input_event(release_event)


func clear_joystick_state() -> void:
	joystick_pointer_index = -1
	joystick_vector = Vector2.ZERO
	center_joystick_knob()
	apply_visual_styles()


func reset_touch_state() -> void:
	if joystick_pointer_index != -1 or joystick_vector != Vector2.ZERO:
		clear_joystick_state()
	if interact_pointer_index != -1 or interact_pressed:
		release_interact_action()
	if jump_pointer_index != -1 or jump_pressed:
		release_jump_action()


func get_movement_vector() -> Vector2:
	if not is_controls_enabled():
		return Vector2.ZERO
	return joystick_vector
