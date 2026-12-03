extends Node2D

const LAND_CENTER := Vector2(-235.0, 0.0)

var elapsed := 0.0
var emergence_target := Vector2.ZERO
var emergence_tween: Tween


func _ready() -> void:
	z_index = 1
	set_process(true)


func play_emergence() -> Tween:
	emergence_target = position
	position += Vector2(0.0, 28.0)
	scale = Vector2(0.78, 0.72)
	modulate.a = 0.0
	emergence_tween = create_tween().set_parallel(true)
	emergence_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	emergence_tween.tween_property(self, "position", emergence_target, 2.0)
	emergence_tween.tween_property(self, "scale", Vector2.ONE, 2.0)
	emergence_tween.tween_property(self, "modulate:a", 1.0, 1.4)
	return emergence_tween


func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()


func _draw() -> void:
	var bridge_outline := PackedVector2Array([
		Vector2(2.0, -19.0), Vector2(-42.0, -25.0), Vector2(-93.0, -22.0),
		Vector2(-157.0, -15.0), Vector2(-160.0, 9.0), Vector2(-106.0, 16.0),
		Vector2(-48.0, 17.0), Vector2(3.0, 11.0)
	])
	draw_colored_polygon(bridge_outline, Color(0.035, 0.12, 0.12))
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(0.0, -13.0), Vector2(-42.0, -18.0), Vector2(-93.0, -16.0),
			Vector2(-151.0, -10.0), Vector2(-153.0, 5.0), Vector2(-105.0, 11.0),
			Vector2(-48.0, 12.0), Vector2(1.0, 7.0)
		]),
		Color(0.20, 0.33, 0.25)
	)
	draw_line(Vector2(-4.0, -11.0), Vector2(-148.0, -8.0), Color(0.61, 0.62, 0.42, 0.42), 1.0)

	for index in range(5):
		var step_x := -24.0 - float(index) * 28.0
		var sway := sin(elapsed * 0.7 + float(index)) * 1.0
		draw_line(
			Vector2(step_x, -14.0 + sway),
			Vector2(step_x - 2.0, 7.0 + sway),
			Color(0.07, 0.16, 0.15, 0.8),
			1.0
		)
		draw_line(
			Vector2(step_x - 5.0, -15.0 + sway),
			Vector2(step_x + 2.0, -15.0 + sway),
			Color(0.69, 0.65, 0.45, 0.46),
			1.0
		)

	draw_oval(LAND_CENTER + Vector2(0.0, 34.0), Vector2(119.0, 40.0), Color(0.008, 0.035, 0.043, 0.48))
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-342.0, -3.0), Vector2(-322.0, -31.0), Vector2(-292.0, -43.0),
			Vector2(-260.0, -48.0), Vector2(-231.0, -42.0), Vector2(-203.0, -49.0),
			Vector2(-169.0, -36.0), Vector2(-140.0, -28.0), Vector2(-128.0, -4.0),
			Vector2(-145.0, 18.0), Vector2(-162.0, 39.0), Vector2(-190.0, 48.0),
			Vector2(-221.0, 58.0), Vector2(-253.0, 51.0), Vector2(-286.0, 43.0),
			Vector2(-315.0, 31.0), Vector2(-336.0, 15.0)
		]),
		Color(0.035, 0.12, 0.12)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-321.0, 10.0), Vector2(-300.0, 30.0), Vector2(-278.0, 40.0),
			Vector2(-259.0, 46.0), Vector2(-270.0, 21.0), Vector2(-289.0, 7.0)
		]),
		Color(0.07, 0.20, 0.18, 0.9)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-225.0, 6.0), Vector2(-204.0, 25.0), Vector2(-197.0, 46.0),
			Vector2(-220.0, 56.0), Vector2(-237.0, 39.0)
		]),
		Color(0.025, 0.085, 0.095, 0.86)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-168.0, -12.0), Vector2(-142.0, -3.0), Vector2(-149.0, 21.0),
			Vector2(-168.0, 38.0), Vector2(-184.0, 22.0)
		]),
		Color(0.075, 0.21, 0.18, 0.82)
	)

	draw_oval(LAND_CENTER + Vector2(0.0, 4.0), Vector2(109.0, 48.0), Color(0.12, 0.27, 0.20))
	draw_oval(LAND_CENTER + Vector2(-5.0, -3.0), Vector2(99.0, 43.0), Color(0.20, 0.36, 0.24))
	draw_oval(LAND_CENTER + Vector2(-12.0, -8.0), Vector2(74.0, 28.0), Color(0.25, 0.41, 0.27, 0.76))
	draw_arc(
		LAND_CENTER + Vector2(-5.0, -3.0),
		48.0 + sin(elapsed * 0.7) * 1.2,
		0.0,
		TAU,
		48,
		Color(0.62, 0.69, 0.43, 0.35),
		1.1,
		true
	)

	for index in range(4):
		var x := -290.0 + float(index) * 40.0
		var y := 2.0 + sin(float(index) * 1.9) * 16.0
		draw_rock(Vector2(x, y), 1.0 + float(index % 2) * 0.28)

	draw_crystal(Vector2(-248.0, -5.0), 19.0, Color(0.30, 0.72, 0.52))
	draw_crystal(Vector2(-196.0, 1.0), 12.0, Color(0.67, 0.67, 0.40))
	draw_plant(Vector2(-282.0, 0.0), 0.2)
	draw_plant(Vector2(-164.0, 2.0), -0.25)

	for index in range(4):
		var phase := elapsed * 0.45 + float(index) * TAU / 4.0
		var mote := LAND_CENTER + Vector2(cos(phase) * 61.0, -22.0 + sin(phase) * 15.0)
		draw_circle(mote, 2.4, Color(0.23, 0.74, 0.55, 0.12))
		draw_circle(mote, 0.9, Color(0.79, 0.83, 0.58, 0.62))


func draw_rock(center: Vector2, size: float) -> void:
	draw_colored_polygon(
		PackedVector2Array([
			center + Vector2(-7.0, 2.0) * size,
			center + Vector2(-4.0, -5.0) * size,
			center + Vector2(2.0, -7.0) * size,
			center + Vector2(8.0, -2.0) * size,
			center + Vector2(6.0, 4.0) * size
		]),
		Color(0.20, 0.27, 0.22, 0.9)
	)
	draw_line(
		center + Vector2(-3.0, -3.0) * size,
		center + Vector2(2.0, -5.0) * size,
		Color(0.63, 0.60, 0.42, 0.4),
		1.0
	)


func draw_crystal(base: Vector2, height: float, color: Color) -> void:
	draw_circle(base + Vector2(0.0, -height * 0.4), height, Color(color.r, color.g, color.b, 0.08))
	draw_colored_polygon(
		PackedVector2Array([
			base + Vector2(0.0, -height), base + Vector2(height * 0.28, -height * 0.35),
			base + Vector2(height * 0.2, 0.0), base + Vector2(-height * 0.22, 0.0),
			base + Vector2(-height * 0.3, -height * 0.42)
		]),
		color
	)
	draw_line(
		base + Vector2(0.0, -height * 0.84),
		base + Vector2(-height * 0.04, -height * 0.12),
		Color(0.87, 0.94, 0.69, 0.8),
		1.0
	)


func draw_plant(base: Vector2, lean: float) -> void:
	draw_line(base, base + Vector2(lean * 12.0, -16.0), Color(0.29, 0.50, 0.31), 1.8)
	draw_line(base + Vector2(lean * 6.0, -8.0), base + Vector2(-8.0, -13.0), Color(0.41, 0.58, 0.35), 1.7)
	draw_line(base + Vector2(lean * 7.0, -9.0), base + Vector2(7.0, -15.0), Color(0.35, 0.51, 0.32), 1.7)
	draw_circle(base + Vector2(lean * 12.0, -17.0), 1.8, Color(0.79, 0.67, 0.39))


func draw_oval(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for index in range(33):
		var angle := TAU * float(index) / 32.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)
