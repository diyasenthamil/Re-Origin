extends Button

@export var rune_name := "TIDE"
@export var rune_color := Color(0.39, 0.78, 0.72, 1.0)
@export_range(0, 3) var rune_shape := 0

var elapsed := 0.0
var hover_amount := 0.0
var press_amount := 0.0
var sequence_active := false
var feedback := "normal"


func _ready() -> void:
	text = ""
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	button_down.connect(_on_button_down)
	button_up.connect(_on_button_up)
	set_process(true)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	elapsed += delta
	hover_amount = move_toward(hover_amount, 1.0 if is_hovered() and not disabled else 0.0, delta * 5.0)
	press_amount = move_toward(press_amount, 0.0, delta * 7.0)
	queue_redraw()


func set_sequence_active(active: bool) -> void:
	sequence_active = active
	queue_redraw()


func set_feedback(state: String) -> void:
	feedback = state
	queue_redraw()


func _draw() -> void:
	var center := Vector2(size.x * 0.5, size.y * 0.40)
	var pulse := 0.5 + 0.5 * sin(elapsed * 1.7 + float(rune_shape))
	var accent := rune_color
	if feedback == "success":
		accent = Color(0.85, 0.81, 0.52, 1.0)
	elif feedback == "failure":
		accent = Color(0.91, 0.43, 0.34, 1.0)
	elif sequence_active:
		accent = rune_color.lerp(Color.WHITE, 0.24 + pulse * 0.18)
	elif hover_amount > 0.0:
		accent = rune_color.lerp(Color.WHITE, hover_amount * 0.18)

	var glow_alpha := 0.045 + pulse * 0.025 + hover_amount * 0.08
	if sequence_active or feedback != "normal":
		glow_alpha = 0.15 + pulse * 0.12

	draw_circle(center, 31.0 + hover_amount * 2.0 + press_amount, Color(accent.r, accent.g, accent.b, glow_alpha))
	draw_arc(center, 24.0 + hover_amount, 0.0, TAU, 48, Color(accent.r, accent.g, accent.b, 0.68), 1.5, true)
	draw_arc(center, 19.0, 0.0, TAU, 48, Color(accent.r, accent.g, accent.b, 0.24 + glow_alpha), 1.0, true)
	draw_medallion_marks(center, accent)
	draw_rune(center, accent)

	var font := get_theme_default_font()
	if font != null:
		var label_color := Color(0.80, 0.84, 0.77, 0.92).lerp(accent, 0.24)
		draw_string(font, Vector2(size.x * 0.5, size.y - 11.0), rune_name, HORIZONTAL_ALIGNMENT_CENTER, -1.0, 12, label_color)


func draw_medallion_marks(center: Vector2, color: Color) -> void:
	for index in range(4):
		var angle := PI * 0.5 * float(index) + PI * 0.25
		var inner := center + Vector2(cos(angle), sin(angle)) * 27.0
		var outer := center + Vector2(cos(angle), sin(angle)) * 32.0
		draw_line(inner, outer, Color(color.r, color.g, color.b, 0.62), 1.0, true)


func draw_rune(center: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	match rune_shape:
		0:
			draw_arc(center, 13.0, -PI * 0.8, PI * 0.75, 24, color, 1.8, true)
			points = PackedVector2Array([
				center + Vector2(-11.0, 4.0), center + Vector2(-5.0, -2.0),
				center + Vector2(1.0, 4.0), center + Vector2(7.0, -2.0),
				center + Vector2(12.0, 3.0)
			])
		1:
			points = PackedVector2Array([
				center + Vector2(0.0, -15.0), center + Vector2(4.0, -5.0),
				center + Vector2(13.0, 0.0), center + Vector2(4.0, 4.0),
				center + Vector2(0.0, 15.0), center + Vector2(-4.0, 4.0),
				center + Vector2(-13.0, 0.0), center + Vector2(-4.0, -5.0),
				center + Vector2(0.0, -15.0)
			])
		2:
			draw_line(center + Vector2(0.0, 14.0), center + Vector2(0.0, -11.0), color, 2.0, true)
			draw_line(center + Vector2(0.0, -3.0), center + Vector2(-11.0, -12.0), color, 1.8, true)
			draw_line(center + Vector2(0.0, 0.0), center + Vector2(11.0, -10.0), color, 1.8, true)
			draw_line(center + Vector2(0.0, 7.0), center + Vector2(-10.0, 14.0), color, 1.5, true)
			draw_line(center + Vector2(0.0, 7.0), center + Vector2(10.0, 14.0), color, 1.5, true)
			draw_diamond(center + Vector2(-11.0, -12.0), 3.0, color)
			draw_diamond(center + Vector2(11.0, -10.0), 3.0, color)
			return
		3:
			draw_arc(center, 14.0, -PI * 0.78, PI * 0.78, 24, color, 1.8, true)
			draw_arc(center, 9.0, PI * 0.22, PI * 1.78, 24, Color(color.r, color.g, color.b, 0.78), 1.3, true)
			draw_diamond(center, 4.5, color)
			return

	draw_polyline(points, color, 2.0, true)


func draw_diamond(center: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array([
		center + Vector2(0.0, -radius),
		center + Vector2(radius * 0.7, 0.0),
		center + Vector2(0.0, radius),
		center + Vector2(-radius * 0.7, 0.0),
		center + Vector2(0.0, -radius)
	])
	draw_polyline(points, color, 1.5, true)


func _on_mouse_entered() -> void:
	queue_redraw()


func _on_mouse_exited() -> void:
	queue_redraw()


func _on_button_down() -> void:
	press_amount = 3.0
	queue_redraw()


func _on_button_up() -> void:
	queue_redraw()
