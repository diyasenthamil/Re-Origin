extends CanvasLayer

enum MenuType {
	NONE,
	INVENTORY,
	STATS,
	QUESTS,
	EXPANSION,
	STORAGE,
	PAUSE
}

const INVENTORY_SLOT_COUNT := 12
const MENU_VIEWPORT_INSET := Vector2(48.0, 48.0)
const INVENTORY_ITEM_ICON_PATHS := {
	"memory_fragment": "res://assets/ui/memory_fragment.svg",
	"heart_fragment": "res://assets/ui/heart_fragment.svg"
}
const RELEASE_KEYS := [
	KEY_ESCAPE, KEY_E, KEY_I, KEY_TAB, KEY_SPACE,
	KEY_W, KEY_A, KEY_S, KEY_D,
	KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT
]

var active_menu := MenuType.NONE
var is_menu_open := false
var controls_restoring := false
var player_was_physics_processing := false
var restart_in_progress := false
var time_scale_before_pause := 1.0
var menu_transition: Tween
var milestone_tween: Tween
var inventory_items: Array[Dictionary] = []
var inventory_slots: Array[Button] = []
var quest_entry_buttons: Array[Button] = []
var selected_slot := -1
var selected_quest_id := &""

@onready var menu_root: Control = $Root
@onready var backdrop: ColorRect = $Root/Backdrop
@onready var sidebar: PanelContainer = $Sidebar
@onready var inventory_sidebar_button: Button = $Sidebar/Buttons/InventoryButton
@onready var status_sidebar_button: Button = $Sidebar/Buttons/StatusButton
@onready var quest_tracker: PanelContainer = $QuestTracker
@onready var quest_tracker_header: Label = $QuestTracker/Content/Header/HeaderLabel
@onready var quest_tracker_name: Label = $QuestTracker/Content/QuestName
@onready var quest_tracker_objective: Label = $QuestTracker/Content/Objective
@onready var quest_tracker_progress: Label = $QuestTracker/Content/Progress
@onready var quest_journal_button: Button = $QuestTracker/Content/Header/JournalButton
@onready var inventory_center: CenterContainer = $Root/InventoryCenter
@onready var inventory_panel: PanelContainer = $Root/InventoryCenter/InventoryPanel
@onready var inventory_close_button: Button = $Root/InventoryCenter/InventoryPanel/Content/TitleBar/CloseButton
@onready var all_filter_button: Button = $Root/InventoryCenter/InventoryPanel/Content/FilterRow/AllFilter
@onready var inventory_grid: GridContainer = $Root/InventoryCenter/InventoryPanel/Content/Body/ItemsColumn/InventoryGrid
@onready var echo_status: Label = $Root/InventoryCenter/InventoryPanel/Content/Body/ItemsColumn/EchoStatus
@onready var item_icon: TextureRect = $Root/InventoryCenter/InventoryPanel/Content/Body/Details/Content/Icon
@onready var item_name: Label = $Root/InventoryCenter/InventoryPanel/Content/Body/Details/Content/ItemName
@onready var item_quantity: Label = $Root/InventoryCenter/InventoryPanel/Content/Body/Details/Content/ItemQuantity
@onready var item_description: Label = $Root/InventoryCenter/InventoryPanel/Content/Body/Details/Content/ItemDescription
@onready var inventory_count: Label = $Root/InventoryCenter/InventoryPanel/Content/Footer/InventoryCount
@onready var stats_center: CenterContainer = $Root/StatsCenter
@onready var stats_panel: PanelContainer = $Root/StatsCenter/StatsPanel
@onready var stats_close_button: Button = $Root/StatsCenter/StatsPanel/Content/TitleBar/CloseButton
@onready var new_journey_button: Button = $Root/StatsCenter/StatsPanel/Content/Footer/NewJourneyButton
@onready var new_journey_confirmation: ConfirmationDialog = $NewJourneyConfirmation
@onready var pause_center: CenterContainer = $Root/PauseCenter
@onready var pause_resume_button: Button = $Root/PauseCenter/PausePanel/Content/Buttons/ResumeButton
@onready var pause_restart_button: Button = $Root/PauseCenter/PausePanel/Content/Buttons/RestartOriginButton
@onready var pause_quit_button: Button = $Root/PauseCenter/PausePanel/Content/Buttons/QuitButton
@onready var restart_error_label: Label = $Root/PauseCenter/PausePanel/Content/RestartError
@onready var quests_center: CenterContainer = $Root/QuestsCenter
@onready var quests_panel: PanelContainer = $Root/QuestsCenter/QuestsPanel
@onready var quests_close_button: Button = $Root/QuestsCenter/QuestsPanel/Content/TitleBar/CloseButton
@onready var expansion_center: CenterContainer = $Root/ExpansionCenter
@onready var expansion_panel: PanelContainer = $Root/ExpansionCenter/ExpansionPanel
@onready var expansion_close_button: Button = $Root/ExpansionCenter/ExpansionPanel/Content/TitleBar/CloseButton
@onready var expansion_status: Label = $Root/ExpansionCenter/ExpansionPanel/Content/Status
@onready var expansion_description: Label = $Root/ExpansionCenter/ExpansionPanel/Content/Description
@onready var expansion_requirement: Label = $Root/ExpansionCenter/ExpansionPanel/Content/Requirement
@onready var expansion_button: Button = $Root/ExpansionCenter/ExpansionPanel/Content/Actions/ExpandButton
@onready var expansion_later_button: Button = $Root/ExpansionCenter/ExpansionPanel/Content/Actions/LaterButton
@onready var storage_center: CenterContainer = $Root/StorageCenter
@onready var storage_panel: PanelContainer = $Root/StorageCenter/StoragePanel
@onready var storage_close_button: Button = $Root/StorageCenter/StoragePanel/Content/TitleBar/CloseButton
@onready var storage_memory_value: Label = $Root/StorageCenter/StoragePanel/Content/MemoryRow/Value
@onready var storage_heart_carried: Label = $Root/StorageCenter/StoragePanel/Content/HeartRow/Counts/CarriedValue
@onready var storage_heart_stored: Label = $Root/StorageCenter/StoragePanel/Content/HeartRow/Counts/StoredValue
@onready var storage_deposit_button: Button = $Root/StorageCenter/StoragePanel/Content/Actions/DepositButton
@onready var milestone_toast: PanelContainer = $MilestoneToast
@onready var milestone_title: Label = $MilestoneToast/Content/Title
@onready var milestone_message: Label = $MilestoneToast/Content/Message
@onready var quest_list: VBoxContainer = $Root/QuestsCenter/QuestsPanel/Content/Body/QuestListPanel/ListContent/QuestList
@onready var quest_name: Label = $Root/QuestsCenter/QuestsPanel/Content/Body/QuestDetailsPanel/DetailsContent/QuestName
@onready var quest_status: Label = $Root/QuestsCenter/QuestsPanel/Content/Body/QuestDetailsPanel/DetailsContent/QuestStatus
@onready var quest_description: Label = $Root/QuestsCenter/QuestsPanel/Content/Body/QuestDetailsPanel/DetailsContent/QuestDescription
@onready var quest_objective: Label = $Root/QuestsCenter/QuestsPanel/Content/Body/QuestDetailsPanel/DetailsContent/QuestObjective
@onready var quest_progress: Label = $Root/QuestsCenter/QuestsPanel/Content/Body/QuestDetailsPanel/DetailsContent/QuestProgress
@onready var chapter_value: Label = $Root/StatsCenter/StatsPanel/Content/Progress/ChapterValue
@onready var core_value: Label = $Root/StatsCenter/StatsPanel/Content/Progress/CoreValue
@onready var fragment_value: Label = $Root/StatsCenter/StatsPanel/Content/Progress/FragmentValue
@onready var matrix_value: Label = $Root/StatsCenter/StatsPanel/Content/Progress/MatrixValue
@onready var flight_value: Label = $Root/StatsCenter/StatsPanel/Content/Progress/FlightValue
@onready var auren_value: Label = $Root/StatsCenter/StatsPanel/Content/Progress/AurenValue
@onready var player: CharacterBody2D = $"../Player"
@onready var session_state: Node = $"../SessionState"
@onready var world: Node2D = get_node_or_null("../World") as Node2D
@onready var auren: Node2D = get_node_or_null("../Auren") as Node2D
@onready var core_restoration: CanvasLayer = get_node_or_null("../CoreRestoration") as CanvasLayer
@onready var memory_matrix: CanvasLayer = get_node_or_null("../MemoryMatrix") as CanvasLayer
@onready var echo_flight: CanvasLayer = get_node_or_null("../EchoFlight") as CanvasLayer
@onready var quest_system: Node = $"../QuestSystem"
@onready var island_expansion: Node = get_node_or_null("../IslandExpansion")
@onready var context_prompt: Label = $"../Interface/ContextPrompt"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	menu_root.hide()
	sidebar.hide()
	inventory_center.hide()
	stats_center.hide()
	quests_center.hide()
	expansion_center.hide()
	storage_center.hide()
	pause_center.hide()
	milestone_toast.hide()
	inventory_sidebar_button.pressed.connect(open_menu.bind(MenuType.INVENTORY))
	status_sidebar_button.pressed.connect(open_menu.bind(MenuType.STATS))
	quest_journal_button.pressed.connect(open_menu.bind(MenuType.QUESTS))
	inventory_close_button.pressed.connect(close_menu)
	stats_close_button.pressed.connect(close_menu)
	quests_close_button.pressed.connect(close_menu)
	expansion_close_button.pressed.connect(close_menu)
	storage_close_button.pressed.connect(close_menu)
	expansion_later_button.pressed.connect(close_menu)
	expansion_button.pressed.connect(_on_expansion_button_pressed)
	storage_deposit_button.pressed.connect(_on_storage_deposit_pressed)
	new_journey_button.pressed.connect(_on_new_journey_pressed)
	new_journey_confirmation.confirmed.connect(_on_new_journey_confirmed)
	pause_resume_button.pressed.connect(close_menu)
	pause_restart_button.pressed.connect(_on_pause_restart_pressed)
	pause_quit_button.pressed.connect(_on_pause_quit_pressed)
	quest_system.quests_changed.connect(_on_quests_changed)
	configure_sidebar_button(inventory_sidebar_button)
	configure_sidebar_button(status_sidebar_button)
	configure_close_button(inventory_close_button)
	configure_close_button(stats_close_button)
	configure_close_button(quests_close_button)
	configure_close_button(expansion_close_button)
	configure_close_button(storage_close_button)
	configure_expansion_button(expansion_button, true)
	configure_expansion_button(expansion_later_button, false)
	configure_expansion_button(storage_deposit_button, true)
	configure_pause_button(pause_resume_button, false)
	configure_pause_button(pause_restart_button, true)
	configure_pause_button(pause_quit_button, false)
	configure_new_journey_button()
	configure_quest_journal_button()
	create_inventory_slots()
	update_quest_tracker()
	all_filter_button.pressed.connect(_on_all_filter_pressed)
	all_filter_button.button_pressed = true
	all_filter_button.add_theme_stylebox_override(
		"normal",
		make_slot_style(Color(0.014, 0.045, 0.045), Color(0.36, 0.52, 0.42, 0.9))
	)
	all_filter_button.add_theme_stylebox_override(
		"hover",
		make_slot_style(Color(0.025, 0.075, 0.070), Color(0.52, 0.70, 0.49, 1.0))
	)
	all_filter_button.add_theme_stylebox_override(
		"pressed",
		make_slot_style(Color(0.035, 0.095, 0.070), Color(0.74, 0.65, 0.39, 1.0))
	)
	get_viewport().size_changed.connect(queue_responsive_layout)
	inventory_panel.resized.connect(queue_responsive_layout)
	stats_panel.resized.connect(queue_responsive_layout)
	expansion_panel.resized.connect(queue_responsive_layout)
	storage_panel.resized.connect(queue_responsive_layout)
	call_deferred("apply_responsive_layout")


func _process(_delta: float) -> void:
	var sidebar_is_available := can_open_menu()
	var pause_menu_open := is_menu_open and active_menu == MenuType.PAUSE
	sidebar.visible = (
		(sidebar_is_available or is_menu_open or controls_restoring)
		and not pause_menu_open
	)
	inventory_sidebar_button.disabled = not sidebar_is_available
	status_sidebar_button.disabled = not sidebar_is_available
	quest_tracker.visible = sidebar_is_available and not is_menu_open and not controls_restoring


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	if restart_in_progress:
		get_viewport().set_input_as_handled()
		return

	var inventory_key_pressed := key_event.keycode == KEY_I or key_event.physical_keycode == KEY_I
	var journal_key_pressed := key_event.keycode == KEY_J or key_event.physical_keycode == KEY_J
	if is_menu_open:
		if (
			key_event.keycode == KEY_ESCAPE
			or active_menu == MenuType.INVENTORY and inventory_key_pressed
			or active_menu == MenuType.QUESTS and journal_key_pressed
		):
			close_menu()
			get_viewport().set_input_as_handled()
		return
	if controls_restoring or not can_open_menu():
		return

	if key_event.keycode == KEY_ESCAPE or key_event.physical_keycode == KEY_ESCAPE:
		open_menu(MenuType.PAUSE)
		get_viewport().set_input_as_handled()
	elif inventory_key_pressed:
		open_menu(MenuType.INVENTORY)
		get_viewport().set_input_as_handled()
	elif key_event.keycode == KEY_TAB or key_event.physical_keycode == KEY_TAB:
		open_menu(MenuType.STATS)
		get_viewport().set_input_as_handled()
	elif journal_key_pressed:
		open_menu(MenuType.QUESTS)
		get_viewport().set_input_as_handled()


func can_open_menu() -> bool:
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
		and not world_dialogue_open
		and not auren_busy
		and (not is_instance_valid(core_restoration) or not bool(core_restoration.get("is_running")))
		and (not is_instance_valid(memory_matrix) or not memory_matrix.visible)
		and (not is_instance_valid(echo_flight) or not echo_flight.visible)
	)


func open_menu(menu_type: MenuType) -> void:
	if active_menu != MenuType.NONE or not can_open_menu():
		return

	active_menu = menu_type
	update_sidebar_selection()
	is_menu_open = true
	controls_restoring = false
	player_was_physics_processing = player.is_physics_processing()
	player.velocity = Vector2.ZERO
	player.set_physics_process(false)
	context_prompt.hide()

	backdrop.show()
	if menu_type == MenuType.INVENTORY:
		update_inventory()
		inventory_center.show()
	elif menu_type == MenuType.STATS:
		update_stats()
		stats_center.show()
	elif menu_type == MenuType.QUESTS:
		update_quest_journal()
		quests_center.show()
	elif menu_type == MenuType.EXPANSION:
		update_expansion_preview()
		expansion_center.show()
	elif menu_type == MenuType.STORAGE:
		update_resource_storage()
		storage_center.show()
	elif menu_type == MenuType.PAUSE:
		restart_error_label.hide()
		pause_center.show()
		time_scale_before_pause = Engine.time_scale

	menu_root.show()
	menu_root.modulate.a = 0.0
	menu_transition = create_tween()
	menu_transition.tween_property(menu_root, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_SINE)
	AudioManager.play_sfx(&"ui_click", -22.0)
	if menu_type == MenuType.PAUSE:
		get_tree().paused = true
	call_deferred("apply_responsive_layout")


func open_expansion_preview() -> void:
	open_menu(MenuType.EXPANSION)


func open_resource_storage() -> void:
	open_menu(MenuType.STORAGE)


func close_menu() -> void:
	if not is_menu_open or restart_in_progress:
		return

	var was_pause_menu := active_menu == MenuType.PAUSE
	is_menu_open = false
	active_menu = MenuType.NONE
	update_sidebar_selection()
	controls_restoring = true
	if was_pause_menu:
		get_tree().paused = false
		Engine.time_scale = time_scale_before_pause
	if is_instance_valid(menu_transition) and menu_transition.is_running():
		menu_transition.kill()
	menu_transition = create_tween()
	menu_transition.tween_property(menu_root, "modulate:a", 0.0, 0.14).set_trans(Tween.TRANS_SINE)
	menu_transition.finished.connect(finish_menu_close)
	AudioManager.play_sfx(&"ui_click", -22.0)
	restore_player_after_key_release()


func finish_menu_close() -> void:
	inventory_center.hide()
	stats_center.hide()
	quests_center.hide()
	expansion_center.hide()
	storage_center.hide()
	pause_center.hide()
	backdrop.hide()
	menu_root.hide()
	menu_root.modulate.a = 1.0


func restore_player_after_key_release() -> void:
	while not gameplay_keys_are_released():
		await get_tree().process_frame
	while is_instance_valid(menu_transition) and menu_transition.is_running():
		await get_tree().process_frame

	if is_instance_valid(player):
		player.velocity = Vector2.ZERO
		if player_was_physics_processing:
			player.set_physics_process(true)
	controls_restoring = false


func gameplay_keys_are_released() -> bool:
	for key in RELEASE_KEYS:
		if Input.is_key_pressed(key):
			return false
	return true


func configure_sidebar_button(button: Button) -> void:
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.add_theme_stylebox_override(
		"normal",
		make_slot_style(Color(0.014, 0.038, 0.044, 0.76), Color(0.24, 0.39, 0.35, 0.78))
	)
	button.add_theme_stylebox_override(
		"hover",
		make_slot_style(Color(0.025, 0.075, 0.070, 0.96), Color(0.46, 0.68, 0.48, 0.95))
	)
	button.add_theme_stylebox_override(
		"pressed",
		make_slot_style(Color(0.035, 0.095, 0.070, 1.0), Color(0.74, 0.65, 0.39, 1.0))
	)
	button.add_theme_stylebox_override(
		"disabled",
		make_slot_style(Color(0.012, 0.026, 0.033, 0.72), Color(0.17, 0.26, 0.27, 0.55))
	)
	button.add_theme_stylebox_override(
		"focus",
		make_slot_style(Color(0.025, 0.075, 0.070, 0.96), Color(0.74, 0.65, 0.39, 0.95))
	)


func update_sidebar_selection() -> void:
	inventory_sidebar_button.button_pressed = active_menu == MenuType.INVENTORY
	status_sidebar_button.button_pressed = active_menu == MenuType.STATS


func configure_close_button(button: Button) -> void:
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_color_override("font_color", Color(0.69, 0.76, 0.70, 0.88))
	button.add_theme_color_override("font_hover_color", Color(0.91, 0.86, 0.68, 1.0))
	button.add_theme_color_override("font_pressed_color", Color(0.98, 0.82, 0.48, 1.0))
	button.add_theme_stylebox_override(
		"normal",
		make_slot_style(Color(0.014, 0.038, 0.044, 0.22), Color(0.24, 0.39, 0.35, 0.42))
	)
	button.add_theme_stylebox_override(
		"hover",
		make_slot_style(Color(0.025, 0.075, 0.070, 0.92), Color(0.46, 0.68, 0.48, 0.95))
	)
	button.add_theme_stylebox_override(
		"pressed",
		make_slot_style(Color(0.035, 0.095, 0.070, 1.0), Color(0.74, 0.65, 0.39, 1.0))
	)


func configure_expansion_button(button: Button, highlighted: bool) -> void:
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 11)
	button.add_theme_color_override("font_color", Color(0.82, 0.85, 0.73, 1.0))
	button.add_theme_color_override("font_hover_color", Color(0.95, 0.89, 0.70, 1.0))
	button.add_theme_color_override("font_pressed_color", Color(0.98, 0.82, 0.48, 1.0))
	var normal_background := Color(0.025, 0.075, 0.070, 0.88) if highlighted else Color(0.014, 0.038, 0.044, 0.48)
	var normal_border := Color(0.38, 0.61, 0.43, 0.88) if highlighted else Color(0.24, 0.39, 0.35, 0.55)
	button.add_theme_stylebox_override(
		"normal",
		make_slot_style(normal_background, normal_border)
	)
	button.add_theme_stylebox_override(
		"hover",
		make_slot_style(Color(0.035, 0.095, 0.078, 0.98), Color(0.56, 0.72, 0.49, 1.0))
	)
	button.add_theme_stylebox_override(
		"pressed",
		make_slot_style(Color(0.045, 0.12, 0.085, 1.0), Color(0.74, 0.65, 0.39, 1.0))
	)
	button.add_theme_stylebox_override(
		"disabled",
		make_slot_style(Color(0.012, 0.026, 0.033, 0.72), Color(0.17, 0.26, 0.27, 0.55))
	)


func configure_pause_button(button: Button, highlighted: bool) -> void:
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 12)
	button.add_theme_color_override("font_color", Color(0.82, 0.85, 0.73, 1.0))
	button.add_theme_color_override("font_hover_color", Color(0.95, 0.89, 0.70, 1.0))
	button.add_theme_color_override("font_pressed_color", Color(0.98, 0.82, 0.48, 1.0))
	var normal_background := Color(0.025, 0.075, 0.070, 0.88) if highlighted else Color(0.014, 0.038, 0.044, 0.48)
	var normal_border := Color(0.38, 0.61, 0.43, 0.88) if highlighted else Color(0.24, 0.39, 0.35, 0.55)
	button.add_theme_stylebox_override(
		"normal",
		make_slot_style(normal_background, normal_border)
	)
	button.add_theme_stylebox_override(
		"hover",
		make_slot_style(Color(0.035, 0.095, 0.078, 0.98), Color(0.56, 0.72, 0.49, 1.0))
	)
	button.add_theme_stylebox_override(
		"pressed",
		make_slot_style(Color(0.045, 0.12, 0.085, 1.0), Color(0.74, 0.65, 0.39, 1.0))
	)


func configure_new_journey_button() -> void:
	new_journey_button.focus_mode = Control.FOCUS_NONE
	new_journey_button.add_theme_font_size_override("font_size", 10)
	new_journey_button.add_theme_color_override("font_color", Color(0.69, 0.76, 0.70, 0.84))
	new_journey_button.add_theme_color_override("font_hover_color", Color(0.91, 0.86, 0.68, 1.0))
	new_journey_button.add_theme_color_override("font_pressed_color", Color(0.98, 0.82, 0.48, 1.0))
	new_journey_button.add_theme_stylebox_override(
		"normal",
		make_slot_style(Color(0.014, 0.038, 0.044, 0.22), Color(0.24, 0.39, 0.35, 0.42))
	)
	new_journey_button.add_theme_stylebox_override(
		"hover",
		make_slot_style(Color(0.025, 0.075, 0.070, 0.92), Color(0.46, 0.68, 0.48, 0.95))
	)
	new_journey_button.add_theme_stylebox_override(
		"pressed",
		make_slot_style(Color(0.035, 0.095, 0.070, 1.0), Color(0.74, 0.65, 0.39, 1.0))
	)


func configure_quest_journal_button() -> void:
	quest_journal_button.focus_mode = Control.FOCUS_NONE
	quest_journal_button.add_theme_color_override("font_color", Color(0.76, 0.79, 0.68, 0.9))
	quest_journal_button.add_theme_color_override("font_hover_color", Color(0.91, 0.86, 0.68, 1.0))
	quest_journal_button.add_theme_color_override("font_pressed_color", Color(0.98, 0.82, 0.48, 1.0))
	quest_journal_button.add_theme_stylebox_override(
		"normal",
		make_slot_style(Color(0.014, 0.038, 0.044, 0.38), Color(0.24, 0.39, 0.35, 0.52))
	)
	quest_journal_button.add_theme_stylebox_override(
		"hover",
		make_slot_style(Color(0.025, 0.075, 0.070, 0.92), Color(0.46, 0.68, 0.48, 0.95))
	)
	quest_journal_button.add_theme_stylebox_override(
		"pressed",
		make_slot_style(Color(0.035, 0.095, 0.070, 1.0), Color(0.74, 0.65, 0.39, 1.0))
	)


func _on_quests_changed() -> void:
	update_quest_tracker()
	if is_menu_open and active_menu == MenuType.QUESTS:
		update_quest_journal()


func update_quest_tracker() -> void:
	var quest: Dictionary = quest_system.call("get_tracker_quest")
	if quest.is_empty():
		quest_tracker_header.text = "JOURNEY COMPLETE"
		quest_tracker_name.text = "Journey remembered"
		quest_tracker_objective.text = "All known paths are complete."
		quest_tracker_progress.text = ""
		return

	var status := String(quest["status"])
	quest_tracker_header.text = "PATH AHEAD" if status == "locked" else "CURRENT QUEST"
	quest_tracker_name.text = String(quest["name"])
	quest_tracker_objective.text = String(quest["objective"])
	if status == "locked":
		quest_tracker_progress.text = "LOCKED"
	else:
		quest_tracker_progress.text = "%d / %d" % [
			int(quest["progress"]),
			int(quest["progress_total"])
		]


func update_quest_journal() -> void:
	for child in quest_list.get_children():
		child.queue_free()
	quest_entry_buttons.clear()

	var quests: Array = quest_system.call("get_quests")
	if quests.is_empty():
		selected_quest_id = &""
		update_selected_quest()
		return

	var selected_exists := false
	for quest in quests:
		if StringName(quest["id"]) == selected_quest_id:
			selected_exists = true
			break
	if not selected_exists:
		selected_quest_id = StringName(quests[0]["id"])

	for quest in quests:
		var quest_id := StringName(quest["id"])
		var status := String(quest["status"])
		var entry := Button.new()
		entry.custom_minimum_size = Vector2(280.0, 56.0)
		entry.toggle_mode = true
		entry.button_pressed = quest_id == selected_quest_id
		entry.focus_mode = Control.FOCUS_NONE
		entry.alignment = HORIZONTAL_ALIGNMENT_LEFT
		entry.add_theme_font_size_override("font_size", 11)
		entry.add_theme_color_override("font_color", quest_status_color(status))
		entry.add_theme_stylebox_override(
			"normal",
			make_slot_style(Color(0.014, 0.038, 0.044, 0.82), Color(0.24, 0.39, 0.35, 0.62))
		)
		entry.add_theme_stylebox_override(
			"hover",
			make_slot_style(Color(0.025, 0.075, 0.070, 0.96), Color(0.46, 0.68, 0.48, 0.95))
		)
		entry.add_theme_stylebox_override(
			"pressed",
			make_slot_style(Color(0.035, 0.095, 0.070, 0.98), Color(0.74, 0.65, 0.39, 1.0))
		)
		entry.text = "%s\n%s  ·  %d / %d" % [
			String(quest["name"]),
			status.to_upper(),
			int(quest["progress"]),
			int(quest["progress_total"])
		]
		entry.pressed.connect(_on_quest_selected.bind(quest_id))
		quest_list.add_child(entry)
		quest_entry_buttons.append(entry)

	update_selected_quest()


func _on_quest_selected(quest_id: StringName) -> void:
	selected_quest_id = quest_id
	var quests: Array = quest_system.call("get_quests")
	for index in range(mini(quest_entry_buttons.size(), quests.size())):
		var quest: Dictionary = quests[index]
		quest_entry_buttons[index].button_pressed = StringName(quest["id"]) == selected_quest_id
	update_selected_quest()
	AudioManager.play_sfx(&"ui_click", -25.0)


func update_selected_quest() -> void:
	var quest: Dictionary = quest_system.call("get_quest", selected_quest_id)
	if quest.is_empty():
		quest_name.text = "No quests recorded"
		quest_status.text = ""
		quest_description.text = "Your journey will be recorded here."
		quest_objective.text = ""
		quest_progress.text = ""
		return

	var status := String(quest["status"])
	quest_name.text = String(quest["name"])
	quest_status.text = status.to_upper()
	quest_status.add_theme_color_override("font_color", quest_status_color(status))
	quest_description.text = String(quest["description"])
	quest_objective.text = String(quest["objective"])
	if status == "locked":
		quest_progress.text = "LOCKED"
	elif status == "completed":
		quest_progress.text = "COMPLETED  %d / %d" % [
			int(quest["progress"]),
			int(quest["progress_total"])
		]
	else:
		quest_progress.text = "PROGRESS  %d / %d" % [
			int(quest["progress"]),
			int(quest["progress_total"])
		]


func quest_status_color(status: String) -> Color:
	match status:
		"completed":
			return Color(0.78, 0.70, 0.45, 1.0)
		"locked":
			return Color(0.48, 0.56, 0.53, 0.86)
		_:
			return Color(0.62, 0.83, 0.67, 1.0)


func _on_new_journey_pressed() -> void:
	if not is_menu_open or active_menu != MenuType.STATS:
		return
	AudioManager.play_sfx(&"ui_click", -25.0)
	new_journey_confirmation.popup_centered(Vector2i(440, 180))


func _on_new_journey_confirmed() -> void:
	start_restart_origin()


func _on_pause_restart_pressed() -> void:
	if not is_menu_open or active_menu != MenuType.PAUSE or restart_in_progress:
		return
	AudioManager.play_sfx(&"ui_click", -25.0)
	new_journey_confirmation.popup_centered(Vector2i(460, 190))


func _on_pause_quit_pressed() -> void:
	if restart_in_progress:
		return
	get_tree().paused = false
	Engine.time_scale = time_scale_before_pause
	get_tree().quit()


func start_restart_origin() -> void:
	if restart_in_progress:
		return

	restart_in_progress = true
	pause_resume_button.disabled = true
	pause_restart_button.disabled = true
	pause_quit_button.disabled = true
	new_journey_button.disabled = true
	restart_error_label.hide()
	time_scale_before_pause = Engine.time_scale
	get_tree().paused = true

	var transition_fade: ColorRect = RealmTransition.get("fade_rect")
	if not is_instance_valid(transition_fade):
		restart_failed("The restart fade could not be initialized.")
		return
	transition_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	transition_fade.show()
	RealmTransition.call("set_screen_fade", 0.0)
	var fade_in := create_tween()
	fade_in.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	fade_in.tween_method(
		RealmTransition.set_screen_fade,
		0.0,
		1.0,
		0.45
	).set_trans(Tween.TRANS_SINE)
	await fade_in.finished

	if not bool(SaveManager.call("delete_save_file")):
		await restart_failed("The save could not be cleared. Your journey was not reset.")
		return

	session_state.call("reset_for_new_journey")
	RealmTransition.call("reset_for_new_journey", true)
	AudioManager.set_core_hum_enabled(true)
	AudioManager.set_ambience(&"island")
	Engine.time_scale = 1.0
	get_tree().paused = false

	var reload_error := get_tree().change_scene_to_file(RealmTransition.ORIGIN_SCENE_PATH)
	if reload_error != OK:
		RealmTransition.call("reset_for_new_journey")
		await restart_failed(
			"Could not reload the Origin scene: %s" % error_string(reload_error)
		)


func restart_failed(message: String) -> void:
	push_error(message)
	restart_error_label.text = message
	restart_error_label.show()
	if is_menu_open and active_menu != MenuType.PAUSE:
		inventory_center.hide()
		stats_center.hide()
		quests_center.hide()
		expansion_center.hide()
		storage_center.hide()
		active_menu = MenuType.PAUSE
		update_sidebar_selection()
		pause_center.show()
	var transition_fade: ColorRect = RealmTransition.get("fade_rect")
	if is_instance_valid(transition_fade):
		RealmTransition.call("set_screen_fade", 1.0)
		transition_fade.show()
		var fade_out := create_tween()
		fade_out.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		fade_out.tween_method(
			RealmTransition.set_screen_fade,
			1.0,
			0.0,
			0.35
		).set_trans(Tween.TRANS_SINE)
		await fade_out.finished
		transition_fade.hide()
		transition_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Engine.time_scale = time_scale_before_pause
	get_tree().paused = true
	restart_in_progress = false
	pause_resume_button.disabled = false
	pause_restart_button.disabled = false
	pause_quit_button.disabled = false
	new_journey_button.disabled = false


func update_expansion_preview() -> void:
	if not is_instance_valid(island_expansion):
		return
	var is_installed := bool(island_expansion.call("is_extension_installed"))
	var is_available := bool(island_expansion.call("is_expansion_available"))
	if is_installed:
		expansion_status.text = "THE EASTERN REACH IS JOINED"
		expansion_status.add_theme_color_override("font_color", Color(0.80, 0.72, 0.48, 1.0))
		expansion_description.text = "A new floating landmass has risen beyond the eastern platforms."
		expansion_requirement.text = "This land is already connected. It will remain here when you return."
		expansion_button.text = "ALREADY EXPANDED"
		expansion_button.disabled = true
	elif is_available:
		expansion_status.text = "READY TO GROW"
		expansion_status.add_theme_color_override("font_color", Color(0.55, 0.83, 0.61, 1.0))
		expansion_description.text = "The Heart Fragment can raise a new landmass beyond the eastern platforms."
		expansion_requirement.text = "The Heart Fragment is stored. The eastern reach is ready to join the island."
		expansion_button.text = "GROW THE ISLAND"
		expansion_button.disabled = false
	else:
		expansion_status.text = "LOCKED"
		expansion_status.add_theme_color_override("font_color", Color(0.56, 0.62, 0.57, 0.9))
		expansion_description.text = "A quiet shrine marks land that may one day join the island."
		expansion_requirement.text = "Deposit the Heart Fragment in the resource hut to awaken this growth."
		expansion_button.text = "EXPANSION LOCKED"
		expansion_button.disabled = true


func update_resource_storage() -> void:
	var memory_count := int(session_state.get("memory_fragments"))
	var has_heart_fragment := (
		bool(session_state.get("heart_fragment_awarded"))
		and not bool(session_state.get("heart_fragment_deposited"))
	)
	var heart_is_stored := bool(session_state.get("heart_fragment_deposited"))
	storage_memory_value.text = "Carried: %d" % memory_count
	storage_heart_carried.text = "Carried: %d" % (1 if has_heart_fragment else 0)
	storage_heart_stored.text = "Stored: %d" % (1 if heart_is_stored else 0)

	if heart_is_stored:
		storage_deposit_button.text = "HEART FRAGMENT STORED"
		storage_deposit_button.disabled = true
	elif has_heart_fragment:
		storage_deposit_button.text = "DEPOSIT HEART FRAGMENT"
		storage_deposit_button.disabled = false
	else:
		storage_deposit_button.text = "NO HEART FRAGMENT TO DEPOSIT"
		storage_deposit_button.disabled = true


func _on_storage_deposit_pressed() -> void:
	if not is_menu_open or active_menu != MenuType.STORAGE:
		return
	if bool(session_state.call("deposit_heart_fragment")):
		AudioManager.play_sfx(&"core_restoration", -21.0, 0.92)
	update_resource_storage()


func show_milestone_notification(title: String, message: String) -> void:
	milestone_title.text = title
	milestone_message.text = message
	if is_instance_valid(milestone_tween) and milestone_tween.is_running():
		milestone_tween.kill()
	milestone_toast.show()
	milestone_toast.modulate.a = 0.0
	milestone_tween = create_tween()
	milestone_tween.tween_property(milestone_toast, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_SINE)
	milestone_tween.tween_interval(2.6)
	milestone_tween.tween_property(milestone_toast, "modulate:a", 0.0, 0.36).set_trans(Tween.TRANS_SINE)
	milestone_tween.tween_callback(milestone_toast.hide)


func _on_expansion_button_pressed() -> void:
	if not is_menu_open or active_menu != MenuType.EXPANSION:
		return
	var expansion_tween: Tween = island_expansion.call("begin_expansion_sequence")
	if not is_instance_valid(expansion_tween):
		update_expansion_preview()
		return

	is_menu_open = false
	active_menu = MenuType.NONE
	update_sidebar_selection()
	controls_restoring = true
	if is_instance_valid(menu_transition) and menu_transition.is_running():
		menu_transition.kill()
	menu_transition = create_tween()
	menu_transition.tween_property(menu_root, "modulate:a", 0.0, 0.2).set_trans(Tween.TRANS_SINE)
	AudioManager.play_sfx(&"ui_click", -22.0)
	await menu_transition.finished
	finish_menu_close()
	await expansion_tween.finished
	await restore_player_after_key_release()


func create_inventory_slots() -> void:
	for slot_index in range(INVENTORY_SLOT_COUNT):
		var slot := Button.new()
		slot.custom_minimum_size = Vector2(76.0, 76.0)
		slot.toggle_mode = true
		slot.focus_mode = Control.FOCUS_ALL
		slot.add_theme_font_size_override("font_size", 11)
		slot.add_theme_color_override("font_color", Color(0.80, 0.87, 0.79, 1.0))
		slot.add_theme_color_override("font_disabled_color", Color(0.35, 0.42, 0.40, 0.62))
		slot.add_theme_stylebox_override("normal", make_slot_style(Color(0.014, 0.038, 0.044), Color(0.24, 0.39, 0.35, 0.78)))
		slot.add_theme_stylebox_override("hover", make_slot_style(Color(0.025, 0.075, 0.070), Color(0.46, 0.68, 0.48, 0.95)))
		slot.add_theme_stylebox_override("pressed", make_slot_style(Color(0.035, 0.095, 0.070), Color(0.74, 0.65, 0.39, 1.0)))
		slot.add_theme_stylebox_override("disabled", make_slot_style(Color(0.012, 0.026, 0.033, 0.72), Color(0.17, 0.26, 0.27, 0.55)))
		slot.pressed.connect(_on_inventory_slot_pressed.bind(slot_index))
		inventory_grid.add_child(slot)
		inventory_slots.append(slot)


func make_slot_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(7)
	style.content_margin_left = 4.0
	style.content_margin_top = 4.0
	style.content_margin_right = 4.0
	style.content_margin_bottom = 4.0
	return style


func update_inventory() -> void:
	inventory_items.clear()
	all_filter_button.button_pressed = true
	var stored_items: Array = session_state.call("get_inventory_items")
	for item in stored_items:
		if item is Dictionary:
			inventory_items.append(item)

	echo_status.text = (
		"ECHO FLIGHT RECORDED · ECHOES ARE NOT CARRIED ITEMS"
		if bool(session_state.get("echo_flight_completed"))
		else "ECHOES COLLECTED IN FLIGHT ARE NOT STORED HERE"
	)
	selected_slot = 0 if not inventory_items.is_empty() else -1
	for slot_index in range(inventory_slots.size()):
		var slot := inventory_slots[slot_index]
		if slot_index < inventory_items.size():
			var item: Dictionary = inventory_items[slot_index]
			var short_name := String(item["name"]).to_upper()
			if short_name.length() > 12:
				short_name = short_name.substr(0, 12)
			slot.disabled = false
			slot.text = "◇\n%s\n×%d" % [short_name, int(item["quantity"])]
			slot.tooltip_text = String(item["name"])
			slot.button_pressed = slot_index == selected_slot
		else:
			slot.disabled = true
			slot.text = "◇\nEMPTY"
			slot.tooltip_text = "Empty inventory slot"
			slot.button_pressed = false

	inventory_count.text = "%d / %d SLOTS USED" % [inventory_items.size(), INVENTORY_SLOT_COUNT]
	if selected_slot >= 0:
		show_inventory_item(selected_slot)
	else:
		item_icon.texture = null
		item_name.text = "No items recovered"
		item_quantity.text = ""
		item_description.text = "Complete Memory Matrix to recover your first Memory Fragment."


func _on_all_filter_pressed() -> void:
	update_inventory()
	AudioManager.play_sfx(&"ui_click", -25.0)


func _on_inventory_slot_pressed(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= inventory_items.size():
		return
	selected_slot = slot_index
	for index in range(inventory_slots.size()):
		inventory_slots[index].button_pressed = index == selected_slot
	show_inventory_item(slot_index)
	AudioManager.play_sfx(&"ui_click", -25.0)


func show_inventory_item(slot_index: int) -> void:
	var item: Dictionary = inventory_items[slot_index]
	var icon_id := String(item.get("icon_id", ""))
	if not INVENTORY_ITEM_ICON_PATHS.has(icon_id):
		push_error("Inventory item '%s' has no registered icon." % String(item.get("id", "unknown")))
		return
	var icon_resource: Resource = ResourceLoader.load(INVENTORY_ITEM_ICON_PATHS[icon_id])
	if not icon_resource is Texture2D:
		push_error("Inventory item '%s' icon could not be loaded as a Texture2D." % String(item.get("id", "unknown")))
		return
	item_icon.texture = icon_resource as Texture2D
	item_name.text = String(item["name"])
	item_quantity.text = "QUANTITY  %d" % int(item["quantity"])
	item_description.text = String(item["description"])


func update_stats() -> void:
	if bool(session_state.get("chapter_three_unlocked")):
		chapter_value.text = "CHAPTER III — THE FIRST PRESENCE"
	elif bool(session_state.get("chapter_two_completed")):
		chapter_value.text = "CHAPTER II — THE ECHO"
	else:
		chapter_value.text = "CHAPTER I — THE ORIGIN"

	core_value.text = "Restored" if bool(session_state.get("origin_core_restored")) else "Dormant"
	fragment_value.text = str(int(session_state.get("memory_fragments")))
	matrix_value.text = "Remembered" if bool(session_state.get("memory_matrix_completed")) else "Not yet completed"
	flight_value.text = "Remembered" if bool(session_state.get("echo_flight_completed")) else "Not yet completed"
	var auren_is_present := (
		bool(auren.get("appeared"))
		if is_instance_valid(auren)
		else bool(session_state.get("auren_appeared"))
	)
	auren_value.text = "Present" if auren_is_present else "Not yet awakened"


func queue_responsive_layout() -> void:
	call_deferred("apply_responsive_layout")


func apply_responsive_layout() -> void:
	if not is_inside_tree() or get_viewport() == null:
		return
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	var available_size := Vector2(
		maxf(viewport_size.x - MENU_VIEWPORT_INSET.x, 1.0),
		maxf(viewport_size.y - MENU_VIEWPORT_INSET.y, 1.0)
	)
	for panel in [inventory_panel, stats_panel, quests_panel, expansion_panel, storage_panel]:
		if panel.size.x <= 0.0 or panel.size.y <= 0.0:
			continue
		var fit_scale := minf(
			1.0,
			minf(available_size.x / panel.size.x, available_size.y / panel.size.y)
		)
		panel.pivot_offset = panel.size * 0.5
		panel.scale = Vector2.ONE * fit_scale
