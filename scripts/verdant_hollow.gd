extends Node2D

const ARRIVAL_CENTER := Vector2(-460.0, 40.0)
const ARRIVAL_RADIUS := Vector2(170.0, 95.0)
const CENTRAL_CENTER := Vector2(0.0, 20.0)
const CENTRAL_RADIUS := Vector2(230.0, 125.0)
const OVERLOOK_CENTER := Vector2(50.0, -215.0)
const OVERLOOK_RADIUS := Vector2(145.0, 82.0)
const GROVE_CENTER := Vector2(455.0, 36.0)
const GROVE_RADIUS := Vector2(165.0, 92.0)

const BRIDGE_WEST := Rect2(-315.0, 4.0, 145.0, 52.0)
const BRIDGE_NORTH := Rect2(6.0, -165.0, 62.0, 115.0)
const BRIDGE_EAST := Rect2(190.0, 4.0, 140.0, 52.0)

const WAYSTONE_POSITION := Vector2(50.0, -226.0)
const WAYSTONE_INTERACTION_RADIUS := 72.0
const DIALOGUE_PAUSE := 1.1

const AMBIENT_SPORE_ANCHORS := [
	Vector2(-540.0, -40.0),
	Vector2(-380.0, -65.0),
	Vector2(-240.0, -32.0),
	Vector2(-120.0, -90.0),
	Vector2(18.0, -135.0),
	Vector2(130.0, -245.0),
	Vector2(165.0, -68.0),
	Vector2(290.0, -20.0),
	Vector2(435.0, -62.0),
	Vector2(560.0, -24.0),
	Vector2(-60.0, 115.0),
	Vector2(465.0, 108.0)
]

var elapsed := 0.0
var dialogue_stage := -1
var dialogue_elapsed := 0.0
var dialogue_followup := ""
var enter_was_pressed := false
var narrative_transition: Tween
var player: CharacterBody2D

@onready var narrative_panel: PanelContainer = $"../Interface/NarrativePanel"
@onready var narrative_caption: Label = $"../Interface/NarrativePanel/Content/Caption"
@onready var narrative_text: Label = $"../Interface/NarrativePanel/Content/Message"


func _ready() -> void:
	RealmTransition.current_realm = RealmTransition.VERDANT_HOLLOW_REALM_ID
	AudioManager.set_ambience(&"flight")
	AudioManager.set_core_hum_enabled(false)
	add_to_group("world_interactables")

	var candidate := get_parent().get_node_or_null("Player")
	if candidate is CharacterBody2D:
		player = candidate


func _process(delta: float) -> void:
	elapsed += delta
	var enter_pressed := Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_KP_ENTER)
	var enter_just_pressed := enter_pressed and not enter_was_pressed
	enter_was_pressed = enter_pressed

	if dialogue_stage >= 0:
		update_dialogue(delta, enter_just_pressed)

	queue_redraw()


func is_position_walkable(candidate_position: Vector2) -> bool:
	if is_inside_ellipse(candidate_position, ARRIVAL_CENTER, ARRIVAL_RADIUS, 0.94):
		return true
	if is_inside_ellipse(candidate_position, CENTRAL_CENTER, CENTRAL_RADIUS, 0.94):
		return true
	if is_inside_ellipse(candidate_position, OVERLOOK_CENTER, OVERLOOK_RADIUS, 0.94):
		return true
	if is_inside_ellipse(candidate_position, GROVE_CENTER, GROVE_RADIUS, 0.94):
		return true
	if BRIDGE_WEST.has_point(candidate_position):
		return true
	if BRIDGE_NORTH.has_point(candidate_position):
		return true
	if BRIDGE_EAST.has_point(candidate_position):
		return true
	return false


func clamp_walkable_position(candidate_position: Vector2) -> Vector2:
	if is_position_walkable(candidate_position):
		return candidate_position
	var fallback := Vector2(-425.0, 52.0)
	var spawn_marker := get_parent().get_node_or_null("PlayerSpawn") as Node2D
	if is_instance_valid(spawn_marker):
		fallback = spawn_marker.position
	return fallback


func is_inside_ellipse(
	point: Vector2,
	center: Vector2,
	radii: Vector2,
	maximum_radius_squared: float
) -> bool:
	var offset := (point - center) / radii
	return offset.length_squared() <= maximum_radius_squared


func interaction_is_available(candidate: CharacterBody2D) -> bool:
	return (
		candidate == player
		and is_instance_valid(candidate)
		and candidate.is_physics_processing()
		and dialogue_stage == -1
		and candidate.global_position.distance_to(to_global(WAYSTONE_POSITION)) <= WAYSTONE_INTERACTION_RADIUS
	)


func interaction_position() -> Vector2:
	return to_global(WAYSTONE_POSITION)


func interaction_prompt_text() -> String:
	return "E — Read: Mossy Waystone"


func perform_interaction(candidate: CharacterBody2D) -> void:
	if candidate != player or dialogue_stage >= 0:
		return
	AudioManager.play_sfx(&"core_interact", -24.0, 1.06)
	begin_dialogue(
		"VERDANT HOLLOW",
		"Roots remember what the sky forgot.",
		"Beyond the quiet canopy, older sanctuaries wait."
	)


func begin_dialogue(caption: String, message: String, followup: String) -> void:
	narrative_caption.text = caption
	narrative_text.text = message
	dialogue_followup = followup
	dialogue_stage = 0 if not followup.is_empty() else 1
	dialogue_elapsed = 0.0
	if is_instance_valid(narrative_transition) and narrative_transition.is_running():
		narrative_transition.kill()
	narrative_panel.modulate.a = 0.0
	narrative_panel.show()
	narrative_transition = create_tween()
	narrative_transition.tween_property(
		narrative_panel,
		"modulate:a",
		1.0,
		0.16
	).set_trans(Tween.TRANS_SINE)


func update_dialogue(delta: float, enter_just_pressed: bool) -> void:
	var advance_pressed := Input.is_action_just_pressed("interact") or enter_just_pressed
	if dialogue_stage == 0:
		dialogue_elapsed += delta
		if advance_pressed or dialogue_elapsed >= DIALOGUE_PAUSE:
			dialogue_stage = 1
			dialogue_elapsed = 0.0
			narrative_text.text = dialogue_followup
	elif dialogue_stage == 1 and advance_pressed:
		dialogue_stage = -1
		dialogue_followup = ""
		if is_instance_valid(narrative_transition) and narrative_transition.is_running():
			narrative_transition.kill()
		narrative_transition = create_tween()
		narrative_transition.tween_property(
			narrative_panel,
			"modulate:a",
			0.0,
			0.14
		).set_trans(Tween.TRANS_SINE)
		narrative_transition.finished.connect(finish_narrative_close)


func finish_narrative_close() -> void:
	narrative_panel.hide()
	narrative_panel.modulate.a = 1.0


func _draw() -> void:
	draw_distant_monoliths()
	draw_bridges()
	draw_terrace_platform(OVERLOOK_CENTER, OVERLOOK_RADIUS, 1.0)
	draw_terrace_platform(ARRIVAL_CENTER, ARRIVAL_RADIUS, 1.0)
	draw_terrace_platform(GROVE_CENTER, GROVE_RADIUS, 1.0)
	draw_terrace_platform(CENTRAL_CENTER, CENTRAL_RADIUS, 1.15)
	draw_central_sanctuary_ring()
	draw_waystone()
	draw_grove_shrine()
	draw_verdant_flora()
	draw_ambient_spores()


func draw_distant_monoliths() -> void:
	var silhouettes := [
		Vector2(-740.0, -180.0),
		Vector2(-320.0, -320.0),
		Vector2(290.0, -295.0),
		Vector2(730.0, -175.0),
		Vector2(-650.0, 260.0),
		Vector2(660.0, 240.0)
	]
	for index in range(silhouettes.size()):
		var base: Vector2 = silhouettes[index]
		var bob := sin(elapsed * 0.35 + float(index) * 1.4) * 4.0
		var pos := base + Vector2(0.0, bob)
		draw_colored_polygon(
			PackedVector2Array([
				pos + Vector2(-26.0, 12.0),
				pos + Vector2(-18.0, -34.0),
				pos + Vector2(0.0, -48.0),
				pos + Vector2(19.0, -28.0),
				pos + Vector2(24.0, 14.0),
				pos + Vector2(2.0, 32.0)
			]),
			Color(0.018, 0.052, 0.072, 0.56)
		)
		draw_circle(pos + Vector2(0.0, -18.0), 2.0, Color(0.40, 0.78, 0.58, 0.28))
		draw_circle(pos + Vector2(12.0, -28.0), 1.2, Color(0.80, 0.74, 0.45, 0.24))


func draw_terrace_platform(center: Vector2, radii: Vector2, depth_scale: float) -> void:
	var cliff_depth := radii.y * 1.18 * depth_scale
	var cliff := PackedVector2Array([
		center + Vector2(-radii.x * 1.04, 0.0),
		center + Vector2(-radii.x * 0.88, cliff_depth * 0.58),
		center + Vector2(-radii.x * 0.54, cliff_depth * 0.94),
		center + Vector2(-radii.x * 0.14, cliff_depth * 1.12),
		center + Vector2(radii.x * 0.24, cliff_depth * 1.05),
		center + Vector2(radii.x * 0.62, cliff_depth * 0.84),
		center + Vector2(radii.x * 0.92, cliff_depth * 0.46),
		center + Vector2(radii.x * 1.04, 0.0)
	])
	draw_colored_polygon(cliff, Color(0.024, 0.078, 0.084))

	draw_colored_polygon(
		PackedVector2Array([
			center + Vector2(-radii.x * 0.88, cliff_depth * 0.58),
			center + Vector2(-radii.x * 0.54, cliff_depth * 0.94),
			center + Vector2(-radii.x * 0.34, cliff_depth * 0.42),
			center + Vector2(-radii.x * 0.68, cliff_depth * 0.24)
		]),
		Color(0.045, 0.135, 0.125, 0.9)
	)
	draw_colored_polygon(
		PackedVector2Array([
			center + Vector2(-radii.x * 0.14, cliff_depth * 1.12),
			center + Vector2(radii.x * 0.24, cliff_depth * 1.05),
			center + Vector2(radii.x * 0.32, cliff_depth * 0.45),
			center + Vector2(-radii.x * 0.05, cliff_depth * 0.42)
		]),
		Color(0.062, 0.175, 0.155, 0.88)
	)

	draw_filled_oval(center + Vector2(0.0, 5.0), radii + Vector2(10.0, 8.0), Color(0.055, 0.165, 0.145))
	draw_filled_oval(center + Vector2(-2.0, -3.0), radii, Color(0.105, 0.255, 0.205))
	draw_filled_oval(center + Vector2(-5.0, -10.0), radii * Vector2(0.88, 0.82), Color(0.155, 0.325, 0.235))

	var rim := PackedVector2Array()
	var rim_center := center + Vector2(-5.0, -10.0)
	var rim_radii := radii * Vector2(0.88, 0.82)
	for index in range(41):
		var angle := PI + PI * float(index) / 40.0
		rim.append(rim_center + Vector2(cos(angle) * rim_radii.x, sin(angle) * rim_radii.y))
	draw_polyline(rim, Color(0.56, 0.78, 0.52, 0.24), 1.3)

	for vine_index in range(4):
		var vx := center.x - radii.x * 0.55 + float(vine_index) * radii.x * 0.36
		var vy := center.y + radii.y * 0.56
		var vine_len := 26.0 + float(vine_index % 2) * 14.0
		var sway := sin(elapsed * 0.85 + float(vine_index) * 1.3) * 3.0
		draw_line(Vector2(vx, vy), Vector2(vx + sway, vy + vine_len), Color(0.15, 0.36, 0.28, 0.72), 1.8)
		draw_circle(Vector2(vx + sway, vy + vine_len), 2.0, Color(0.76, 0.78, 0.46, 0.72))


func draw_bridges() -> void:
	draw_horizontal_bridge(BRIDGE_WEST)
	draw_horizontal_bridge(BRIDGE_EAST)
	draw_vertical_bridge(BRIDGE_NORTH)


func draw_horizontal_bridge(rect: Rect2) -> void:
	var pad := 6.0
	var under := PackedVector2Array([
		Vector2(rect.position.x - 4.0, rect.position.y + rect.size.y * 0.55),
		Vector2(rect.position.x + rect.size.x + 4.0, rect.position.y + rect.size.y * 0.55),
		Vector2(rect.position.x + rect.size.x - 8.0, rect.position.y + rect.size.y + 18.0),
		Vector2(rect.position.x + 8.0, rect.position.y + rect.size.y + 18.0)
	])
	draw_colored_polygon(under, Color(0.025, 0.088, 0.092, 0.94))

	var deck := Rect2(rect.position.x - pad, rect.position.y, rect.size.x + pad * 2.0, rect.size.y)
	draw_rect(deck, Color(0.13, 0.26, 0.21))
	draw_rect(
		Rect2(deck.position.x, deck.position.y + 4.0, deck.size.x, deck.size.y - 8.0),
		Color(0.18, 0.33, 0.24)
	)
	draw_line(
		Vector2(deck.position.x, deck.position.y + 2.0),
		Vector2(deck.position.x + deck.size.x, deck.position.y + 2.0),
		Color(0.68, 0.68, 0.44, 0.42),
		1.2
	)
	draw_line(
		Vector2(deck.position.x, deck.position.y + deck.size.y - 2.0),
		Vector2(deck.position.x + deck.size.x, deck.position.y + deck.size.y - 2.0),
		Color(0.32, 0.62, 0.46, 0.38),
		1.2
	)

	var plank_count := 5
	for index in range(plank_count):
		var px := rect.position.x + 14.0 + float(index) * ((rect.size.x - 28.0) / float(plank_count - 1))
		draw_line(
			Vector2(px, rect.position.y + 5.0),
			Vector2(px, rect.position.y + rect.size.y - 5.0),
			Color(0.06, 0.15, 0.14, 0.65),
			1.4
		)
		draw_circle(Vector2(px, rect.position.y + rect.size.y * 0.5), 1.8, Color(0.65, 0.78, 0.50, 0.45))


func draw_vertical_bridge(rect: Rect2) -> void:
	var side_shadow := Rect2(rect.position.x - 5.0, rect.position.y, rect.size.x + 10.0, rect.size.y + 10.0)
	draw_rect(side_shadow, Color(0.025, 0.088, 0.092, 0.92))
	draw_rect(rect, Color(0.14, 0.28, 0.22))
	draw_rect(Rect2(rect.position.x + 5.0, rect.position.y, rect.size.x - 10.0, rect.size.y), Color(0.19, 0.34, 0.25))
	draw_line(
		Vector2(rect.position.x + 3.0, rect.position.y),
		Vector2(rect.position.x + 3.0, rect.position.y + rect.size.y),
		Color(0.68, 0.68, 0.44, 0.40),
		1.2
	)
	draw_line(
		Vector2(rect.position.x + rect.size.x - 3.0, rect.position.y),
		Vector2(rect.position.x + rect.size.x - 3.0, rect.position.y + rect.size.y),
		Color(0.32, 0.62, 0.46, 0.36),
		1.2
	)

	for index in range(5):
		var py := rect.position.y + 14.0 + float(index) * ((rect.size.y - 28.0) / 4.0)
		draw_line(
			Vector2(rect.position.x + 6.0, py),
			Vector2(rect.position.x + rect.size.x - 6.0, py),
			Color(0.06, 0.15, 0.14, 0.65),
			1.4
		)
		draw_circle(Vector2(rect.position.x + rect.size.x * 0.5, py), 1.8, Color(0.65, 0.78, 0.50, 0.42))


func draw_central_sanctuary_ring() -> void:
	var pulse := 0.5 + 0.5 * sin(elapsed * 0.9)
	var ring_center := CENTRAL_CENTER + Vector2(0.0, -4.0)
	draw_filled_oval(ring_center, Vector2(68.0, 34.0), Color(0.045, 0.16, 0.16, 0.72))
	draw_filled_oval(ring_center, Vector2(54.0, 26.0), Color(0.075, 0.25, 0.23, 0.76))
	draw_filled_oval(ring_center, Vector2(36.0, 17.0), Color(0.14, 0.48, 0.40, 0.35 + pulse * 0.12))

	draw_set_transform(ring_center, 0.0, Vector2(1.0, 0.5))
	draw_arc(Vector2.ZERO, 64.0, 0.0, TAU, 48, Color(0.69, 0.66, 0.42, 0.52 + pulse * 0.18), 1.6, true)
	draw_arc(Vector2.ZERO, 44.0 + pulse * 2.5, 0.0, TAU, 40, Color(0.38, 0.85, 0.64, 0.38 + pulse * 0.20), 1.4, true)
	draw_set_transform(Vector2.ZERO, 0.0)

	for index in range(6):
		var angle := float(index) * TAU / 6.0 + 0.3
		var stone_pos := ring_center + Vector2(cos(angle) * 76.0, sin(angle) * 38.0)
		draw_filled_oval(stone_pos + Vector2(0.0, 2.0), Vector2(8.0, 4.0), Color(0.04, 0.11, 0.11, 0.6))
		draw_colored_polygon(
			PackedVector2Array([
				stone_pos + Vector2(-6.0, 2.0),
				stone_pos + Vector2(-4.0, -9.0),
				stone_pos + Vector2(1.0, -13.0),
				stone_pos + Vector2(6.0, -7.0),
				stone_pos + Vector2(5.0, 3.0)
			]),
			Color(0.15, 0.26, 0.22)
		)
		draw_circle(stone_pos + Vector2(0.0, -6.0), 1.6, Color(0.75, 0.82, 0.52, 0.55 + pulse * 0.25))


func draw_waystone() -> void:
	var pulse := 0.5 + 0.5 * sin(elapsed * 1.1)
	var base := WAYSTONE_POSITION
	draw_filled_oval(base + Vector2(0.0, 4.0), Vector2(24.0, 8.0), Color(0.01, 0.03, 0.03, 0.45))
	draw_circle(base + Vector2(0.0, -24.0), 26.0 + pulse * 2.5, Color(0.20, 0.72, 0.54, 0.07 + pulse * 0.04))
	draw_colored_polygon(
		PackedVector2Array([
			base + Vector2(-14.0, 2.0),
			base + Vector2(-11.0, -34.0),
			base + Vector2(0.0, -48.0),
			base + Vector2(11.0, -34.0),
			base + Vector2(14.0, 2.0)
		]),
		Color(0.11, 0.22, 0.20)
	)
	draw_colored_polygon(
		PackedVector2Array([
			base + Vector2(-10.0, 0.0),
			base + Vector2(-8.0, -31.0),
			base + Vector2(0.0, -42.0),
			base + Vector2(1.0, 0.0)
		]),
		Color(0.19, 0.31, 0.25)
	)
	draw_colored_polygon(
		PackedVector2Array([
			base + Vector2(0.0, -34.0),
			base + Vector2(5.0, -26.0),
			base + Vector2(0.0, -17.0),
			base + Vector2(-5.0, -26.0)
		]),
		Color(0.46, 0.86, 0.63, 0.78 + pulse * 0.22)
	)
	draw_line(base + Vector2(-5.0, -10.0), base + Vector2(5.0, -10.0), Color(0.78, 0.70, 0.44, 0.72), 1.3)
	draw_circle(base + Vector2(0.0, -51.0), 1.8 + pulse * 0.6, Color(0.86, 0.88, 0.58, 0.85))


func draw_grove_shrine() -> void:
	var pulse := 0.5 + 0.5 * sin(elapsed * 0.95)
	var center := GROVE_CENTER + Vector2(18.0, -8.0)

	for side: float in [-1.0, 1.0]:
		var px := center.x + side * 44.0
		var py := center.y + 8.0
		draw_filled_oval(Vector2(px, py + 3.0), Vector2(13.0, 5.0), Color(0.01, 0.03, 0.03, 0.45))
		draw_colored_polygon(
			PackedVector2Array([
				Vector2(px - 8.0, py + 2.0),
				Vector2(px - 6.0, py - 46.0),
				Vector2(px + 2.0, py - 52.0),
				Vector2(px + 8.0, py - 42.0),
				Vector2(px + 8.0, py + 2.0)
			]),
			Color(0.12, 0.23, 0.20)
		)
		draw_line(Vector2(px - 3.0, py - 34.0), Vector2(px + 3.0, py - 34.0), Color(0.75, 0.69, 0.43, 0.68), 1.2)
		draw_circle(Vector2(px, py - 24.0), 2.2, Color(0.42, 0.88, 0.65, 0.65 + pulse * 0.25))

	draw_crystal(center + Vector2(0.0, 4.0), 32.0, Color(0.24, 0.78, 0.56))
	draw_crystal(center + Vector2(-18.0, 10.0), 19.0, Color(0.39, 0.86, 0.64))
	draw_crystal(center + Vector2(19.0, 11.0), 17.0, Color(0.76, 0.73, 0.43))


func draw_verdant_flora() -> void:
	var plant_positions := [
		Vector2(-565.0, 8.0), Vector2(-505.0, 92.0), Vector2(-365.0, 74.0),
		Vector2(-150.0, -34.0), Vector2(-115.0, 88.0), Vector2(125.0, -36.0),
		Vector2(140.0, 84.0), Vector2(-42.0, -225.0), Vector2(132.0, -210.0),
		Vector2(368.0, -12.0), Vector2(538.0, -6.0), Vector2(525.0, 86.0)
	]
	for index in range(plant_positions.size()):
		draw_swaying_reed(plant_positions[index], index)

	draw_crystal(Vector2(-385.0, -2.0), 18.0, Color(0.32, 0.78, 0.58))
	draw_crystal(Vector2(-120.0, -48.0), 21.0, Color(0.28, 0.76, 0.55))
	draw_crystal(Vector2(128.0, -40.0), 16.0, Color(0.74, 0.72, 0.44))
	draw_crystal(Vector2(-15.0, -198.0), 15.0, Color(0.35, 0.82, 0.60))


func draw_swaying_reed(base: Vector2, index: int) -> void:
	var phase := float(index) * 1.45
	var sway := sin(elapsed * 0.95 + phase) * 0.065
	draw_set_transform(base, sway)
	draw_line(Vector2.ZERO, Vector2(-2.0, -18.0), Color(0.24, 0.50, 0.34), 2.1)
	draw_line(Vector2(-1.0, -9.0), Vector2(-11.0, -15.0), Color(0.34, 0.60, 0.38), 1.9)
	draw_line(Vector2(-1.0, -11.0), Vector2(8.0, -17.0), Color(0.42, 0.64, 0.39), 1.9)
	draw_circle(Vector2(-2.0, -20.0), 2.1, Color(0.84, 0.74, 0.42, 0.9))
	draw_set_transform(Vector2.ZERO, 0.0)


func draw_crystal(base: Vector2, height: float, color: Color) -> void:
	draw_circle(base + Vector2(0.0, -height * 0.38), height * 1.05, Color(color.r, color.g, color.b, 0.09))
	draw_colored_polygon(
		PackedVector2Array([
			base + Vector2(0.0, -height),
			base + Vector2(height * 0.28, -height * 0.40),
			base + Vector2(height * 0.22, 0.0),
			base + Vector2(-height * 0.22, 0.0),
			base + Vector2(-height * 0.28, -height * 0.42)
		]),
		color
	)
	draw_line(
		base + Vector2(0.0, -height * 0.84),
		base + Vector2(-height * 0.05, -height * 0.12),
		Color(0.88, 0.97, 0.72, 0.84),
		1.1
	)


func draw_ambient_spores() -> void:
	var player_position := to_local(player.global_position) if is_instance_valid(player) else Vector2(INF, INF)
	for index in range(AMBIENT_SPORE_ANCHORS.size()):
		var phase := float(index) * 1.29
		var drift := Vector2(
			sin(elapsed * 0.14 + phase) * 20.0,
			cos(elapsed * 0.18 + phase * 1.4) * 12.0
		)
		var spore_position: Vector2 = AMBIENT_SPORE_ANCHORS[index] + drift
		var alpha := 0.20 + (0.5 + 0.5 * sin(elapsed * 0.95 + phase)) * 0.22
		if is_instance_valid(player):
			var distance_from_player := spore_position.distance_to(player_position)
			var fade := clampf((distance_from_player - 40.0) / 48.0, 0.0, 1.0)
			fade = fade * fade * (3.0 - 2.0 * fade)
			alpha *= fade

		draw_circle(spore_position, 4.8, Color(0.24, 0.78, 0.56, alpha * 0.16))
		draw_circle(spore_position, 1.35, Color(0.64, 0.92, 0.70, alpha))
		if index % 3 == 0:
			draw_circle(spore_position + Vector2(1.0, -1.0), 0.8, Color(0.88, 0.78, 0.48, alpha * 0.75))


func draw_filled_oval(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for index in range(49):
		var angle := TAU * float(index) / 48.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)
