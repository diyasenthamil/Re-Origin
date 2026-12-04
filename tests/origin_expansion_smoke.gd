extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var appdata := OS.get_environment("APPDATA").replace("\\", "/")
	if appdata.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(appdata):
		fail("Godot user data is not isolated.")
		return

	var save_manager := root.get_node_or_null("SaveManager")
	var realm_transition := root.get_node_or_null("RealmTransition")
	if not is_instance_valid(save_manager) or not is_instance_valid(realm_transition):
		fail("Project autoloads are unavailable.")
		return
	save_manager.set("loaded_save", {})
	realm_transition.set("skip_opening_sequence", true)
	realm_transition.set("current_realm", &"origin")

	var scene := await add_origin_scene()
	if not is_instance_valid(scene):
		return
	var state: Node = scene.get_node("SessionState")
	var player: CharacterBody2D = scene.get_node("Player")
	var quest_system: Node = scene.get_node("QuestSystem")
	var expansion: Node2D = scene.get_node("IslandExpansion")
	var menus: CanvasLayer = scene.get_node("PlayerMenus")

	expect(
		not is_instance_valid(scene.get_node("World").get_node_or_null("OriginExpansion")),
		"Fresh Origin has no pre-generated major eastern land."
	)
	state.call("apply_progression", {
		"memory_matrix_completed": true,
		"origin_core_restored": true,
		"echo_flight_completed": true,
		"auren_appeared": true,
		"auren_first_conversation_completed": true,
		"portal_inspected": true,
		"verdant_hollow_visited": true,
		"hollow_heart_quest_started": true,
		"hollow_guardian_spoken": true,
		"hollow_root_mask": 7,
		"hollow_core_restored": true,
		"heart_fragment_awarded": true,
		"heart_fragment_deposited": true,
		"returned_to_origin_with_heart_fragment": true
	})
	expect(bool(expansion.call("is_expansion_available")), "Deposited fragment unlocks the major expansion.")
	expect(not bool(state.get("origin_expansion_created")), "Fresh expansion starts incomplete.")
	expect(
		String(quest_system.call("get_quest", &"living_origin")["status"]) == "active",
		"Expansion quest is active before the player starts the sequence."
	)
	expect(
		not bool(player.call("is_position_on_island", Vector2(605.0, 100.0), true, false)),
		"New land is unwalkable before creation."
	)

	player.position = expansion.global_position
	expect(
		bool(expansion.call("interaction_is_available", player)),
		"Player can interact with the expansion shrine."
	)
	expansion.call("perform_interaction", player)
	expect(bool(menus.get("is_menu_open")), "Expansion shrine opens its existing menu.")
	var expand_button: Button = menus.get_node("Root/ExpansionCenter/ExpansionPanel/Content/Actions/ExpandButton")
	expand_button.emit_signal("pressed")
	await process_frame
	var expansion_instance := expansion.get("origin_expansion_instance") as Node2D
	expect(is_instance_valid(expansion_instance), "Player-confirmed expansion creates a new land scene.")
	var emergence_tween := expansion_instance.get("emergence_tween") as Tween
	expect(is_instance_valid(emergence_tween), "Player-confirmed expansion sequence starts.")
	expect(not bool(state.get("origin_expansion_created")), "Quest remains incomplete during emergence.")
	expect(
		String(quest_system.call("get_quest", &"living_origin")["status"]) == "active",
		"Quest does not complete when the animation merely starts."
	)
	expect(
		is_instance_valid(scene.get_node("World").get_node_or_null("OriginExpansion")),
		"A distinct eastern land scene is created."
	)
	await emergence_tween.finished
	while bool(menus.get("controls_restoring")):
		await process_frame
	await process_frame

	expect(bool(state.get("origin_expansion_created")), "Expansion is recorded after emergence.")
	expect(
		String(quest_system.call("get_quest", &"living_origin")["status"]) == "completed",
		"Quest completes only after emergence."
	)
	expect(
		bool(player.call("is_position_on_island", Vector2(605.0, 100.0), true, false)),
		"New land is walkable."
	)
	expect(
		bool(player.call("is_position_on_island", Vector2(445.0, 97.0), true, false)),
		"New bridge is walkable."
	)
	expect(
		not bool(player.call("is_position_on_island", Vector2(605.0, 180.0), true, false)),
		"Unlanded space remains blocked."
	)
	expect(
		not is_instance_valid(expansion.call("begin_expansion_sequence")),
		"An installed landmass cannot be duplicated."
	)
	expect(bool(state.get("heart_fragment_deposited")), "Expansion does not consume or unset the stored fragment.")
	for item in state.call("get_inventory_items"):
		expect(String(item.get("id", "")) != "heart_fragment", "Stored reward is not duplicated as carried inventory.")
	var tracker_quest: Dictionary = quest_system.call("get_tracker_quest")
	expect(not tracker_quest.is_empty(), "A locked future path replaces the misleading journey-complete HUD.")
	expect(
		String(tracker_quest["status"]) == "locked",
		"Future progression remains locked instead of being marked complete."
	)

	save_manager.set("pending_save", false)
	expect(bool(save_manager.call("save_now")), "Completed expansion is saved.")
	var persisted_progression: Dictionary = save_manager.call("get_loaded_save").get("progression", {})
	expect(bool(persisted_progression.get("origin_expansion_created", false)), "Save includes the created land flag.")
	save_manager.set("pending_save", false)
	scene.queue_free()
	await process_frame

	var saved_scene := await add_origin_scene()
	if not is_instance_valid(saved_scene):
		return
	var saved_state: Node = saved_scene.get_node("SessionState")
	expect(bool(saved_state.get("origin_expansion_created")), "An expanded save reloads the new state.")
	expect(
		is_instance_valid(saved_scene.get_node("World").get_node_or_null("OriginExpansion")),
		"An expanded save reloads one eastern landmass."
	)
	expect(
		saved_scene.get_node("World").get_children().filter(
			func(child: Node) -> bool: return child.name == "OriginExpansion"
		).size() == 1,
		"Reload does not duplicate the new landmass."
	)

	var legacy_progression: Dictionary = saved_state.call("export_state")
	legacy_progression.erase("origin_expansion_created")
	legacy_progression["island_extension_installed"] = true
	var legacy_save := {
		"save_version": 1,
		"current_realm": "origin",
		"player_position": {"x": -550.0, "y": 100.0},
		"progression": legacy_progression
	}
	expect(
		bool(save_manager.call("write_save_dictionary", legacy_save)),
		"Legacy expanded save fixture is loaded."
	)
	save_manager.set("pending_save", false)
	saved_scene.queue_free()
	await process_frame

	var migrated_scene := await add_origin_scene()
	if not is_instance_valid(migrated_scene):
		return
	var migrated_state: Node = migrated_scene.get_node("SessionState")
	var migrated_world: Node = migrated_scene.get_node("World")
	expect(bool(migrated_state.get("origin_expansion_created")), "Legacy expansion state migrates as completed.")
	expect(
		(migrated_scene.get_node("Player") as CharacterBody2D).position.distance_to(Vector2(-550.0, 100.0)) < 0.1,
		"Legacy player position remains walkable after migration."
	)
	expect(
		is_instance_valid(migrated_world.get_node_or_null("OriginExpansion")),
		"Legacy expanded save receives the visible new eastern land."
	)
	expect(
		is_instance_valid(migrated_world.get_node_or_null("IslandExtension")),
		"Legacy western extension is preserved."
	)
	expect(
		not migrated_scene.get_node("QuestSystem").call("get_tracker_quest").is_empty(),
		"Legacy expanded save still presents a locked future path."
	)

	save_manager.set("pending_save", false)
	migrated_scene.queue_free()
	await process_frame
	print("ORIGIN_EXPANSION_SMOKE_PASS")
	quit()


func add_origin_scene() -> Node:
	var packed_scene := load("res://scenes/main.tscn") as PackedScene
	if not is_instance_valid(packed_scene):
		fail("Origin main scene could not be loaded.")
		return null
	var scene := packed_scene.instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	return scene


func expect(condition: bool, message: String) -> void:
	if not condition:
		fail(message)


func fail(message: String) -> void:
	push_error("ORIGIN_EXPANSION_SMOKE_FAIL: " + message)
	quit(1)
