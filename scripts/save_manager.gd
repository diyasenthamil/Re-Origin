extends Node

const SAVE_PATH := "user://reorigin_save.json"
const SAVE_VERSION := 1
const AUTOSAVE_INTERVAL := 20.0
const SAVE_DEBOUNCE := 0.75

var loaded_save: Dictionary = {}
var pending_save := false
var debounce_remaining := 0.0
var autosave_elapsed := 0.0
var last_saved_text := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	loaded_save = read_save_file()
	set_process(true)


func _process(delta: float) -> void:
	autosave_elapsed += delta
	if pending_save:
		debounce_remaining -= delta
		if debounce_remaining <= 0.0:
			pending_save = false
			save_now()
	elif autosave_elapsed >= AUTOSAVE_INTERVAL:
		save_now()


func _notification(what: int) -> void:
	if (
		what == NOTIFICATION_WM_CLOSE_REQUEST
		or what == NOTIFICATION_APPLICATION_PAUSED
	):
		save_now()


func _exit_tree() -> void:
	save_now()


func get_loaded_save() -> Dictionary:
	return loaded_save.duplicate(true)


func request_save() -> void:
	pending_save = true
	debounce_remaining = SAVE_DEBOUNCE


func save_now() -> bool:
	autosave_elapsed = 0.0
	var save_data := capture_game_state()
	if save_data.is_empty():
		return false
	return write_save_dictionary(save_data)


func save_for_realm_transition(
	target_realm: String,
	progression_snapshot: Dictionary,
	spawn_position: Vector2,
	use_spawn_position: bool
) -> bool:
	var fallback_position := Vector2(-425.0, 52.0) if target_realm == "verdant_hollow" else Vector2(176.0, 166.0)
	var saved_pos := spawn_position if use_spawn_position else fallback_position
	var save_data := {
		"save_version": SAVE_VERSION,
		"current_realm": target_realm,
		"player_position": {
			"x": saved_pos.x,
			"y": saved_pos.y
		},
		"progression": progression_snapshot.duplicate(true)
	}
	return write_save_dictionary(save_data)


func write_save_dictionary(save_data: Dictionary) -> bool:
	var save_text := JSON.stringify(save_data, "\t")
	if save_text == last_saved_text:
		return true

	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Could not open the Re:Origin save file for writing: %s" % error_string(FileAccess.get_open_error()))
		return false

	file.store_string(save_text)
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		push_error("Could not write the Re:Origin save file: %s" % error_string(write_error))
		return false

	last_saved_text = save_text
	loaded_save = save_data.duplicate(true)
	autosave_elapsed = 0.0
	return true


func capture_game_state() -> Dictionary:
	if RealmTransition.is_transitioning:
		return {}

	var current_scene := get_tree().current_scene
	if not is_instance_valid(current_scene):
		return {}

	var session_state := current_scene.get_node_or_null("SessionState")
	var player := current_scene.get_node_or_null("Player") as CharacterBody2D
	if not is_instance_valid(session_state) or not is_instance_valid(player):
		return {}

	var opening_sequence := current_scene.get_node_or_null("OpeningSequence")
	if (
		is_instance_valid(opening_sequence)
		and not bool(opening_sequence.call("is_complete"))
	):
		return {}

	var progression: Dictionary = (
		session_state.call("export_state")
		if session_state.has_method("export_state")
		else {}
	)

	return {
		"save_version": SAVE_VERSION,
		"current_realm": String(RealmTransition.current_realm),
		"player_position": {
			"x": player.position.x,
			"y": player.position.y
		},
		"progression": progression
	}


func read_save_file() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return {}

	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		push_warning("The Re:Origin save file could not be opened; starting a new game.")
		return {}

	var json := JSON.new()
	var parse_error := json.parse(file.get_as_text())
	file.close()
	if parse_error != OK or not json.data is Dictionary:
		push_warning("The Re:Origin save file is malformed; starting a new game.")
		return {}

	var save_data: Dictionary = json.data
	if int(save_data.get("save_version", -1)) != SAVE_VERSION:
		push_warning("The Re:Origin save file uses an unsupported version; starting a new game.")
		return {}
	if not save_data.get("progression") is Dictionary:
		push_warning("The Re:Origin save file has invalid progression data; starting a new game.")
		return {}
	if not save_data.get("player_position") is Dictionary:
		push_warning("The Re:Origin save file has invalid player-position data; starting a new game.")
		return {}

	return save_data.duplicate(true)


func delete_save_file() -> bool:
	if FileAccess.file_exists(SAVE_PATH):
		var absolute_path := ProjectSettings.globalize_path(SAVE_PATH)
		var remove_error := DirAccess.remove_absolute(absolute_path)
		if remove_error != OK:
			push_error("Could not delete the Re:Origin save file: %s" % error_string(remove_error))
			return false

	pending_save = false
	debounce_remaining = 0.0
	autosave_elapsed = 0.0
	last_saved_text = ""
	loaded_save.clear()
	return true
