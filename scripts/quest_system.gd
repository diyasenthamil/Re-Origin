extends Node

signal quests_changed

const STATUS_LOCKED := "locked"
const STATUS_ACTIVE := "active"
const STATUS_COMPLETED := "completed"

@onready var session_state: Node = $"../SessionState"


func _ready() -> void:
	session_state.progression_changed.connect(_on_progression_changed)
	quests_changed.emit()


func _on_progression_changed() -> void:
	quests_changed.emit()


func get_quests() -> Array[Dictionary]:
	var matrix_completed := bool(session_state.get("memory_matrix_completed"))
	var core_restored := bool(session_state.get("origin_core_restored"))
	var flight_completed := bool(session_state.get("echo_flight_completed"))
	var auren_appeared := bool(session_state.get("auren_appeared"))
	var auren_conversation_completed := bool(
		session_state.get("auren_first_conversation_completed")
	)
	var portal_inspected := bool(session_state.get("portal_inspected"))
	var hollow_quest_started := bool(session_state.get("hollow_heart_quest_started"))
	var hollow_guardian_spoken := bool(session_state.get("hollow_guardian_spoken"))
	var hollow_core_restored := bool(session_state.get("hollow_core_restored"))
	var heart_fragment_awarded := bool(session_state.get("heart_fragment_awarded"))
	var returned_with_heart_fragment := bool(
		session_state.get("returned_to_origin_with_heart_fragment")
	)
	var heart_fragment_deposited := bool(session_state.get("heart_fragment_deposited"))
	var origin_expansion_created := bool(session_state.get("origin_expansion_created"))
	var hollow_quest_available := (
		hollow_quest_started
		or (
			RealmTransition.current_realm == RealmTransition.VERDANT_HOLLOW_REALM_ID
			and bool(session_state.get("verdant_hollow_visited"))
		)
	)
	var stabilized_roots := int(session_state.call("get_stabilized_hollow_root_count"))
	var core_quest_status := STATUS_LOCKED
	var auren_quest_status := STATUS_LOCKED
	var portal_quest_status := STATUS_LOCKED
	var hollow_objective := "Speak to the trapped guardian."
	var hollow_progress := 0
	var hollow_progress_total := 1
	var living_origin_objective := "Restore the Mystical Core in Verdant Hollow."
	var living_origin_progress := 0
	var living_origin_status := STATUS_LOCKED

	if heart_fragment_awarded:
		living_origin_status = STATUS_ACTIVE
		living_origin_objective = "Return to Origin carrying the Heart Fragment."
	if returned_with_heart_fragment:
		living_origin_progress = 1
		living_origin_objective = "Deposit the Heart Fragment in the resource hut."
	if heart_fragment_deposited:
		living_origin_progress = 2
		living_origin_objective = "Raise the new eastern landmass."
	if origin_expansion_created:
		living_origin_progress = 3
		living_origin_status = STATUS_COMPLETED
		living_origin_objective = "The new eastern reach has joined the Origin."

	if hollow_core_restored:
		hollow_objective = "The Mystical Core is restored and the guardian is free."
		hollow_progress = 1
	elif hollow_guardian_spoken:
		hollow_objective = (
			"Discover what is weakening the Mystical Core."
			if stabilized_roots < 3
			else "Awaken the Mossy Wave Stone to restore the Heart."
		)
		hollow_progress = stabilized_roots
		hollow_progress_total = 3

	if matrix_completed:
		core_quest_status = STATUS_ACTIVE
	if core_restored:
		core_quest_status = STATUS_COMPLETED
	if auren_appeared:
		auren_quest_status = STATUS_ACTIVE
	if auren_conversation_completed:
		auren_quest_status = STATUS_COMPLETED
	if core_restored:
		portal_quest_status = STATUS_ACTIVE
	if portal_inspected:
		portal_quest_status = STATUS_COMPLETED

	var quests := [
		make_quest(
			&"remember_the_rune",
			"The Forgotten Pattern",
			"The worlds have fractured, and the island remembers what was lost. Recover a memory to learn how the Origin can begin again.",
			"Complete the Memory Matrix at the Memory Rune.",
			STATUS_COMPLETED if matrix_completed else STATUS_ACTIVE,
			1 if matrix_completed else 0
		),
		make_quest(
			&"restore_the_core",
			"Awaken the Origin Core",
			"The Origin Core can bring life back to this broken world, but it needs the memory you recovered.",
			"Carry the Memory Fragment to the Origin Core and restore it.",
			core_quest_status,
			1 if core_restored else 0
		),
		make_quest(
			&"echo_flight",
			"Gather the Echoes",
			"Echoes of the island's past still drift through the fractured sky. Gather them before they fade.",
			"Complete Echo Flight and guide all five Echoes home.",
			STATUS_COMPLETED if flight_completed else STATUS_ACTIVE,
			1 if flight_completed else 0
		),
		make_quest(
			&"meet_auren",
			"A Presence in the Clouds",
			"Auren carries fragments of a memory older than the Core. Perhaps they can reveal what lies beyond the clouds.",
			"Speak with Auren after the Core is restored.",
			auren_quest_status,
			1 if auren_conversation_completed else 0
		),
		make_quest(
			&"inspect_the_gate",
			"Beyond the Ancient Gate",
			"The restored Core has awakened a passage to another fractured world. Follow its echo.",
			"Step through the portal into Verdant Hollow.",
			portal_quest_status,
			1 if portal_inspected else 0
		),
		make_quest(
			&"heart_of_the_hollow",
			"THE HEART OF THE HOLLOW",
			"The Verdant Guardian is bound to a failing Mystical Core. Restore its life to free them and let the forest recover.",
			hollow_objective,
			STATUS_COMPLETED if hollow_core_restored else STATUS_ACTIVE if hollow_quest_available else STATUS_LOCKED,
			hollow_progress,
			1 if hollow_core_restored else hollow_progress_total
		),
		make_quest(
			&"living_origin",
			"THE LIVING ORIGIN",
			"The Heart Fragment carries living memory home. Give it a place at the resource hut so its power can help new land take root.",
			living_origin_objective,
			living_origin_status,
			living_origin_progress,
			3
		),
		make_quest(
			&"beyond_the_first_reach",
			"Beyond the First Reach",
			"New land has joined the Origin. What lies beyond it is not yet known.",
			"A path ahead will reveal itself in time.",
			STATUS_LOCKED,
			0
		)
	]
	if hollow_core_restored:
		quests.append(make_quest(
			&"world_memory_forest",
			"THE FOREST REMEMBERS",
			"SDG 15 — LIFE ON LAND. Forests support interconnected ecosystems. Biodiversity matters, and restoring damaged ecosystems takes care and responsibility.",
			"You steadied the fractured roots, restored the Mystical Core, and freed the Verdant Guardian.",
			STATUS_COMPLETED,
			1
		))
	return quests


func make_quest(
	quest_id: StringName,
	quest_name: String,
	short_description: String,
	objective: String,
	status: String,
	progress: int,
	progress_total: int = 1
) -> Dictionary:
	var safe_total := maxi(progress_total, 1)
	var clamped_progress := clampi(progress, 0, safe_total)
	return {
		"id": quest_id,
		"name": quest_name,
		"description": short_description,
		"objective": objective,
		"status": status,
		"progress": clamped_progress,
		"progress_total": safe_total,
		"is_complete": status == STATUS_COMPLETED
	}


func get_tracker_quest() -> Dictionary:
	if (
		RealmTransition.current_realm == RealmTransition.VERDANT_HOLLOW_REALM_ID
		and (
			bool(session_state.get("hollow_heart_quest_started"))
			or bool(session_state.get("verdant_hollow_visited"))
		)
	):
		return get_quest(&"heart_of_the_hollow")
	if (
		RealmTransition.current_realm == RealmTransition.ORIGIN_REALM_ID
		and bool(session_state.get("heart_fragment_awarded"))
		and not bool(session_state.get("origin_expansion_created"))
	):
		return get_quest(&"living_origin")

	var first_locked_quest: Dictionary = {}
	for quest in get_quests():
		var status := String(quest["status"])
		if status == STATUS_ACTIVE:
			return quest
		if status == STATUS_LOCKED and first_locked_quest.is_empty():
			first_locked_quest = quest
	return first_locked_quest


func get_quest(quest_id: StringName) -> Dictionary:
	for quest in get_quests():
		if StringName(quest["id"]) == quest_id:
			return quest
	return {}
