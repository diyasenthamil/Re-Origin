extends Node2D

var player: CharacterBody2D

@onready var interaction_area: Area2D = $InteractionArea
@onready var session_state: Node = get_parent().get_node_or_null("SessionState")
@onready var world: Node2D = get_parent().get_node_or_null("World") as Node2D


func _ready() -> void:
	add_to_group("world_interactables")
	var candidate := get_parent().get_node_or_null("Player")
	if candidate is CharacterBody2D:
		player = candidate
	else:
		push_error("The Mossy Wave Stone requires a CharacterBody2D named 'Player'.")


func interaction_is_available(candidate: CharacterBody2D) -> bool:
	return (
		candidate == player
		and is_instance_valid(candidate)
		and candidate.is_physics_processing()
		and is_instance_valid(session_state)
		and not bool(session_state.get("hollow_core_restored"))
		and is_instance_valid(world)
		and int(world.get("dialogue_stage")) == -1
		and not bool(world.get("restoration_active"))
		and interaction_area.overlaps_body(candidate)
	)


func interaction_position() -> Vector2:
	return global_position


func interaction_prompt_text() -> String:
	if not bool(session_state.get("hollow_guardian_spoken")):
		return "E — Read the Mossy Wave Stone"
	if int(session_state.call("get_stabilized_hollow_root_count")) < 3:
		return "E — Read the Mossy Wave Stone"
	return "E — Restore the Mystical Core"


func interaction_target_changed(is_selected: bool) -> void:
	if is_selected and not bool(session_state.get("hollow_core_restored")):
		AudioManager.play_sfx(&"core_pulse", -31.0, 0.84)


func perform_interaction(candidate: CharacterBody2D) -> void:
	if candidate != player or not interaction_is_available(candidate):
		return
	world.call("begin_waystone_interaction")
