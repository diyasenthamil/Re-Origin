extends CanvasLayer

enum FlightState {
	CLOSED,
	FLYING,
	COMPLETE,
	EXITING
}

const ECHO_COUNT := 5
const FLIGHT_START_X := 160.0
const DESTINATION_X := 6900.0
const VIEWPORT_WIDTH := 1280.0

var flight_state := FlightState.CLOSED
var echoes_collected := 0
var obstacle_slow_timer := 0.0
var obstacle_cooldown := 0.0
var status_timer := 0.0
var active_island_player: CharacterBody2D

@onready var flight_world: Node2D = $FlightWorld
@onready var scenery: Node2D = $FlightWorld/Scenery
@onready var flight_player: CharacterBody2D = $FlightWorld/FlightPlayer
@onready var echoes: Array[Area2D] = [
	$FlightWorld/Echo1,
	$FlightWorld/Echo2,
	$FlightWorld/Echo3,
	$FlightWorld/Echo4,
	$FlightWorld/Echo5
]
@onready var destination: Area2D = $FlightWorld/DestinationPortal
@onready var echo_count_label: Label = $FlightUI/EchoCount
@onready var progress_label: Label = $FlightUI/ProgressLabel
@onready var progress_bar: ProgressBar = $FlightUI/ProgressBar
@onready var status_label: Label = $FlightUI/Status
@onready var exit_button: Button = $FlightUI/ExitButton
@onready var completion_overlay: Control = $FlightUI/CompletionOverlay
@onready var completion_message: Label = $FlightUI/CompletionOverlay/CompletionPanel/Content/Message
@onready var return_button: Button = $FlightUI/CompletionOverlay/CompletionPanel/Content/ReturnButton
@onready var session_state: Node = $"../SessionState"


func _ready() -> void:
	flight_player.set_physics_process(false)
	for echo in echoes:
		echo.call("set_active", false)
		echo.collected.connect(_on_echo_collected)
	destination.call("set_active", false)
	destination.body_entered.connect(_on_destination_entered)
	exit_button.pressed.connect(request_exit)
	return_button.pressed.connect(request_exit)
	completion_overlay.hide()
	hide()
	set_process(false)


func open_flight(island_player: CharacterBody2D) -> void:
	if flight_state != FlightState.CLOSED or not is_instance_valid(island_player):
		return

	active_island_player = island_player
	active_island_player.velocity = Vector2.ZERO
	active_island_player.set_physics_process(false)
	AudioManager.set_core_hum_enabled(false)
	AudioManager.set_ambience(&"flight")

	flight_state = FlightState.FLYING
	echoes_collected = 0
	obstacle_slow_timer = 0.0
	obstacle_cooldown = 0.0
	status_timer = 0.0
	flight_world.position = Vector2.ZERO
	scenery.position = Vector2.ZERO
	flight_player.call("prepare_for_flight")
	flight_player.set_physics_process(true)
	for echo in echoes:
		echo.call("set_active", true)
	destination.call("set_active", true)

	completion_overlay.hide()
	exit_button.disabled = false
	set_status("", Color(0.82, 0.88, 0.79, 1.0), 0.0)
	update_hud()
	show()
	set_process(true)


func _process(delta: float) -> void:
	if flight_state == FlightState.EXITING:
		if gameplay_keys_are_released():
			finish_exit()
		return
	if flight_state != FlightState.FLYING:
		return

	if obstacle_cooldown > 0.0:
		obstacle_cooldown = maxf(obstacle_cooldown - delta, 0.0)
	if obstacle_slow_timer > 0.0:
		obstacle_slow_timer = maxf(obstacle_slow_timer - delta, 0.0)
		if obstacle_slow_timer == 0.0:
			flight_player.call("restore_flight_speed")
	if status_timer > 0.0:
		status_timer = maxf(status_timer - delta, 0.0)
		if status_timer == 0.0:
			set_status("", Color(0.82, 0.88, 0.79, 1.0), 0.0)

	var camera_offset := clampf(
		flight_player.position.x - VIEWPORT_WIDTH * 0.5,
		0.0,
		DESTINATION_X - VIEWPORT_WIDTH * 0.5
	)
	flight_world.position.x = -camera_offset
	scenery.position.x = camera_offset * 0.58
	update_hud()


func _unhandled_input(event: InputEvent) -> void:
	if flight_state == FlightState.CLOSED or flight_state == FlightState.EXITING:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		request_exit()
		get_viewport().set_input_as_handled()


func _on_echo_collected(_echo: Area2D) -> void:
	if flight_state != FlightState.FLYING:
		return
	AudioManager.play_sfx(&"echo_collect", -15.0)
	echoes_collected = mini(echoes_collected + 1, ECHO_COUNT)
	set_status("An Echo joins your flight.", Color(0.59, 0.91, 0.72, 1.0), 1.5)
	update_hud()
	if echoes_collected == ECHO_COUNT:
		set_status("All five Echoes gathered. The portal is ahead.", Color(0.78, 0.86, 0.58, 1.0), 2.5)


func _on_destination_entered(body: Node2D) -> void:
	if flight_state != FlightState.FLYING or body != flight_player:
		return
	if echoes_collected < ECHO_COUNT:
		flight_player.position.x = DESTINATION_X - 150.0
		flight_player.velocity.x = -90.0
		set_status("The portal waits for all five Echoes.", Color(0.94, 0.65, 0.43, 1.0), 2.2)
		return
	complete_flight()


func on_obstacle_hit() -> void:
	if flight_state != FlightState.FLYING or obstacle_cooldown > 0.0:
		return
	obstacle_cooldown = 1.35
	obstacle_slow_timer = 0.95
	flight_player.call("apply_obstacle_hit")
	AudioManager.play_sfx(&"obstacle_hit", -18.0)
	set_status("A floating stone slows your flight.", Color(0.92, 0.63, 0.47, 1.0), 1.4)


func complete_flight() -> void:
	flight_state = FlightState.COMPLETE
	AudioManager.play_sfx(&"flight_complete", -14.0)
	flight_player.set_physics_process(false)
	destination.call("set_active", false)
	exit_button.hide()
	progress_bar.value = 100.0
	progress_label.text = "ROUTE 100%"
	echo_count_label.text = "ECHOES  5 / 5"

	var first_completion := bool(session_state.call("mark_echo_flight_completed"))
	if first_completion:
		completion_message.text = "All five Echoes have found their way home."
	else:
		completion_message.text = "This crossing is already remembered. You may fly it again."
	completion_overlay.show()


func update_hud() -> void:
	echo_count_label.text = "ECHOES  %d / %d" % [echoes_collected, ECHO_COUNT]
	var progress := clampf(
		(flight_player.position.x - FLIGHT_START_X) / (DESTINATION_X - FLIGHT_START_X),
		0.0,
		1.0
	)
	progress_bar.value = progress * 100.0
	progress_label.text = "ROUTE  %d%%" % roundi(progress * 100.0)


func set_status(message: String, color: Color, duration: float) -> void:
	status_label.text = message
	status_label.add_theme_color_override("font_color", color)
	status_timer = duration


func request_exit() -> void:
	if flight_state == FlightState.CLOSED or flight_state == FlightState.EXITING:
		return
	flight_state = FlightState.EXITING
	flight_player.set_physics_process(false)
	for echo in echoes:
		echo.call("set_active", false)
	destination.call("set_active", false)
	exit_button.disabled = true
	completion_overlay.hide()
	set_status("Returning to the island...", Color(0.82, 0.88, 0.79, 1.0), 0.0)


func gameplay_keys_are_released() -> bool:
	var keys := [
		KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E,
		KEY_W, KEY_A, KEY_S, KEY_D,
		KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT
	]
	for key in keys:
		if Input.is_key_pressed(key):
			return false
	return true


func finish_exit() -> void:
	hide()
	set_process(false)
	flight_world.position = Vector2.ZERO
	scenery.position = Vector2.ZERO
	exit_button.show()
	exit_button.disabled = false
	completion_overlay.hide()
	flight_state = FlightState.CLOSED
	AudioManager.set_ambience(&"island")
	AudioManager.set_core_hum_enabled(true)
	if is_instance_valid(active_island_player):
		active_island_player.velocity = Vector2.ZERO
		active_island_player.set_physics_process(true)
	active_island_player = null
	SaveManager.request_save()
