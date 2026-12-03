extends Node

var player: CharacterBody2D
var selected_target: Node2D
var interactions_were_blocked := true

@onready var context_prompt: Label = $"../Interface/ContextPrompt"
@onready var player_menus: CanvasLayer = get_node_or_null("../PlayerMenus") as CanvasLayer
@onready var world: Node2D = get_node_or_null("../World") as Node2D
@onready var auren: Node2D = get_node_or_null("../Auren") as Node2D
@onready var core_restoration: CanvasLayer = get_node_or_null("../CoreRestoration") as CanvasLayer
@onready var memory_matrix: CanvasLayer = get_node_or_null("../MemoryMatrix") as CanvasLayer
@onready var echo_flight: CanvasLayer = get_node_or_null("../EchoFlight") as CanvasLayer


func _ready() -> void:
	var candidate := get_parent().get_node_or_null("Player")
	if candidate is CharacterBody2D:
		player = candidate
	else:
		push_error("WorldInteractions requires the main scene's CharacterBody2D named 'Player'.")
		set_process(false)
		return
	context_prompt.hide()


func _process(_delta: float) -> void:
	if not world_interactions_allowed():
		set_selected_target(null)
		interactions_were_blocked = true
		return

	var interactions_just_unblocked := interactions_were_blocked
	interactions_were_blocked = false
	var closest_target := find_closest_target()
	if closest_target != selected_target:
		set_selected_target(closest_target)

	if not is_instance_valid(selected_target):
		return

	context_prompt.text = String(selected_target.call("interaction_prompt_text"))
	context_prompt.show()
	if interactions_just_unblocked:
		return
	if Input.is_action_just_pressed("interact"):
		var target := selected_target
		set_selected_target(null)
		if target.call("interaction_is_available", player):
			target.call("perform_interaction", player)


func world_interactions_allowed() -> bool:
	var world_dialogue_open := (
		is_instance_valid(world)
		and world.get("dialogue_stage") != null
		and int(world.get("dialogue_stage")) >= 0
	)
	var auren_busy := (
		is_instance_valid(auren)
		and (
			bool(auren.get("dialogue_active"))
			or bool(auren.get("intro_active"))
			or bool(auren.get("controls_restoring"))
		)
	)
	return (
		not RealmTransition.is_transition_locked()
		and is_instance_valid(player)
		and player.is_physics_processing()
		and (not is_instance_valid(player_menus) or (
			not bool(player_menus.get("is_menu_open"))
			and not bool(player_menus.get("controls_restoring"))
		))
		and not world_dialogue_open
		and not auren_busy
		and (not is_instance_valid(core_restoration) or not bool(core_restoration.get("is_running")))
		and (not is_instance_valid(memory_matrix) or not memory_matrix.visible)
		and (not is_instance_valid(echo_flight) or not echo_flight.visible)
	)


func find_closest_target() -> Node2D:
	var closest: Node2D
	var closest_distance_squared := INF
	for candidate in get_tree().get_nodes_in_group("world_interactables"):
		if not candidate is Node2D or not candidate.has_method("interaction_is_available"):
			continue
		if not candidate.call("interaction_is_available", player):
			continue

		var target := candidate as Node2D
		var target_position: Vector2 = target.call("interaction_position")
		var distance_squared := player.global_position.distance_squared_to(target_position)
		if distance_squared < closest_distance_squared:
			closest = target
			closest_distance_squared = distance_squared
	return closest


func set_selected_target(target: Node2D) -> void:
	var previous_target := selected_target
	if (
		is_instance_valid(previous_target)
		and previous_target != target
		and previous_target.has_method("interaction_target_changed")
	):
		previous_target.call("interaction_target_changed", false)

	selected_target = target
	if not is_instance_valid(selected_target):
		selected_target = null
		context_prompt.hide()
		return

	if (
		selected_target != previous_target
		and selected_target.has_method("interaction_target_changed")
	):
		selected_target.call("interaction_target_changed", true)
