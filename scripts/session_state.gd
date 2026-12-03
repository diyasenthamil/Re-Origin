extends Node

signal progression_changed

var memory_fragments := 0
var memory_matrix_completed := false
var echo_flight_completed := false
var origin_core_restored := false
var chapter_two_completed := false
var chapter_three_unlocked := false
var auren_appeared := false
var auren_first_conversation_completed := false
var portal_inspected := false
var island_extension_installed := false
var verdant_hollow_visited := false
var loaded_from_save := false


func _ready() -> void:
	var transition_payload := RealmTransition.consume_pending_transition()
	if not transition_payload.is_empty():
		var transition_progression: Variant = transition_payload.get("progression", {})
		if transition_progression is Dictionary:
			apply_progression(transition_progression)
		loaded_from_save = true
		var player := get_parent().get_node_or_null("Player") as CharacterBody2D
		if is_instance_valid(player):
			if bool(transition_payload.get("has_spawn_position", false)):
				var spawn_pos: Vector2 = transition_payload.get("spawn_position", player.position)
				restore_player_position(player, spawn_pos)
			else:
				var spawn_marker := get_parent().get_node_or_null("PlayerSpawn") as Node2D
				if is_instance_valid(spawn_marker):
					restore_player_position(player, spawn_marker.position)
		return

	var saved_data := SaveManager.get_loaded_save()
	if saved_data.is_empty():
		return

	var progression: Variant = saved_data.get("progression", {})
	if not progression is Dictionary:
		return

	apply_progression(progression)
	loaded_from_save = true

	var saved_realm := String(saved_data.get("current_realm", String(RealmTransition.ORIGIN_REALM_ID)))
	if saved_realm == String(RealmTransition.VERDANT_HOLLOW_REALM_ID) and RealmTransition.current_realm == RealmTransition.ORIGIN_REALM_ID:
		RealmTransition.prepare_resume_fade()
		RealmTransition.call_deferred("resume_saved_realm_if_needed")
		return

	var player := get_parent().get_node_or_null("Player") as CharacterBody2D
	var saved_position: Variant = saved_data.get("player_position", {})
	if is_instance_valid(player) and saved_position is Dictionary:
		var position := Vector2(
			saved_float(saved_position.get("x"), player.position.x),
			saved_float(saved_position.get("y"), player.position.y)
		)
		restore_player_position(player, position)


func apply_progression(progression: Dictionary) -> void:
	memory_fragments = maxi(0, saved_int(progression, "memory_fragments"))
	memory_matrix_completed = saved_bool(progression, "memory_matrix_completed")
	echo_flight_completed = saved_bool(progression, "echo_flight_completed")
	origin_core_restored = saved_bool(progression, "origin_core_restored")
	chapter_two_completed = saved_bool(progression, "chapter_two_completed")
	chapter_three_unlocked = saved_bool(progression, "chapter_three_unlocked")
	auren_appeared = saved_bool(progression, "auren_appeared")
	auren_first_conversation_completed = saved_bool(
		progression,
		"auren_first_conversation_completed"
	)
	portal_inspected = saved_bool(progression, "portal_inspected")
	island_extension_installed = saved_bool(progression, "island_extension_installed")
	verdant_hollow_visited = saved_bool(progression, "verdant_hollow_visited")


func export_state() -> Dictionary:
	return {
		"memory_fragments": memory_fragments,
		"memory_matrix_completed": memory_matrix_completed,
		"echo_flight_completed": echo_flight_completed,
		"origin_core_restored": origin_core_restored,
		"chapter_two_completed": chapter_two_completed,
		"chapter_three_unlocked": chapter_three_unlocked,
		"auren_appeared": auren_appeared,
		"auren_first_conversation_completed": auren_first_conversation_completed,
		"portal_inspected": portal_inspected,
		"island_extension_installed": island_extension_installed,
		"verdant_hollow_visited": verdant_hollow_visited
	}


func restore_player_position(player: CharacterBody2D, target_position: Vector2) -> void:
	player.call(
		"restore_saved_position",
		target_position,
		origin_core_restored,
		island_extension_installed
	)


func saved_bool(source: Dictionary, key: String) -> bool:
	var value: Variant = source.get(key, false)
	return value if value is bool else false


func saved_int(source: Dictionary, key: String) -> int:
	var value: Variant = source.get(key, 0)
	if value is int:
		return value
	if value is float and is_finite(value) and floor(value) == value:
		return int(value)
	return 0


func saved_float(value: Variant, fallback: float) -> float:
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return fallback
	var number := float(value)
	return number if is_finite(number) else fallback


func notify_progression_changed() -> void:
	progression_changed.emit()


func award_memory_fragment() -> bool:
	if memory_matrix_completed:
		return false

	memory_matrix_completed = true
	memory_fragments += 1
	SaveManager.request_save()
	notify_progression_changed()
	return true


func has_memory_matrix_completed() -> bool:
	return memory_matrix_completed


func get_inventory_items() -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	if memory_fragments > 0:
		items.append({
			"id": "memory_fragment",
			"name": "Memory Fragment",
			"quantity": memory_fragments,
			"icon_id": "memory_fragment",
			"description": "A recovered shard of the island's past. The Origin Core needed it to awaken."
		})
	return items


func mark_echo_flight_completed() -> bool:
	if echo_flight_completed:
		return false

	echo_flight_completed = true
	SaveManager.request_save()
	notify_progression_changed()
	return true


func complete_origin_restoration() -> bool:
	if origin_core_restored or memory_fragments <= 0 or not memory_matrix_completed:
		return false

	origin_core_restored = true
	chapter_two_completed = true
	SaveManager.request_save()
	notify_progression_changed()
	return true


func unlock_chapter_three() -> bool:
	if not origin_core_restored or chapter_three_unlocked:
		return false

	chapter_three_unlocked = true
	SaveManager.request_save()
	notify_progression_changed()
	return true


func mark_auren_appeared() -> void:
	if auren_appeared:
		return
	auren_appeared = true
	SaveManager.request_save()
	notify_progression_changed()


func mark_auren_first_conversation_completed() -> void:
	if auren_first_conversation_completed:
		return
	auren_first_conversation_completed = true
	SaveManager.request_save()
	notify_progression_changed()


func mark_portal_inspected() -> void:
	if portal_inspected:
		return
	portal_inspected = true
	SaveManager.request_save()
	notify_progression_changed()


func mark_verdant_hollow_visited() -> void:
	if verdant_hollow_visited:
		return
	verdant_hollow_visited = true
	SaveManager.request_save()
	notify_progression_changed()


func install_island_extension() -> bool:
	if island_extension_installed or not origin_core_restored or not echo_flight_completed:
		return false
	island_extension_installed = true
	SaveManager.request_save()
	notify_progression_changed()
	return true
