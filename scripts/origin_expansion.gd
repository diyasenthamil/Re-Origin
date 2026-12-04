extends Node2D

var land_surface := PackedVector2Array([
	Vector2(104.0, -4.0), Vector2(116.0, -25.0), Vector2(141.0, -38.0),
	Vector2(170.0, -48.0), Vector2(198.0, -58.0), Vector2(228.0, -62.0),
	Vector2(257.0, -57.0), Vector2(285.0, -53.0), Vector2(314.0, -42.0),
	Vector2(341.0, -27.0), Vector2(360.0, -7.0), Vector2(353.0, 9.0),
	Vector2(336.0, 18.0), Vector2(314.0, 24.0), Vector2(294.0, 20.0),
	Vector2(277.0, 31.0), Vector2(251.0, 29.0), Vector2(230.0, 25.0),
	Vector2(207.0, 33.0), Vector2(184.0, 25.0), Vector2(162.0, 27.0),
	Vector2(142.0, 17.0), Vector2(125.0, 13.0), Vector2(110.0, 6.0)
])

var emergence_progress := 1.0
var emergence_tween: Tween
var emergence_target := Vector2.ZERO


func _ready() -> void:
	z_index = 1
	set_process(true)


func play_emergence() -> Tween:
	emergence_target = position
	emergence_progress = 0.0
	position += Vector2(0.0, -82.0)
	scale = Vector2(0.90, 0.86)
	emergence_tween = create_tween().set_parallel(true)
	emergence_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	emergence_tween.tween_property(self, "position", emergence_target, 3.0)
	emergence_tween.tween_property(self, "scale", Vector2.ONE, 2.8)
	emergence_tween.tween_method(set_emergence_progress, 0.0, 1.0, 3.0)
	return emergence_tween


func set_emergence_progress(value: float) -> void:
	emergence_progress = clampf(value, 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	var bridge_progress := clampf(emergence_progress / 0.48, 0.0, 1.0)
	var revealed_planks := floori(bridge_progress * 9.0)
	for plank_index in range(revealed_planks):
		var left := float(plank_index) * 15.0
		var right := left + 17.0
		var plank := PackedVector2Array([
			Vector2(left, -18.0), Vector2(right, -17.0),
			Vector2(right + 1.0, 2.0), Vector2(left - 1.0, 3.0)
		])
		draw_colored_polygon(plank, Color(0.035, 0.12, 0.12, 0.98))
		draw_colored_polygon(
			PackedVector2Array([
				Vector2(left + 1.0, -15.0), Vector2(right - 1.0, -14.0),
				Vector2(right, -1.0), Vector2(left, 0.0)
			]),
			Color(0.24, 0.38, 0.28, 0.98)
		)
		draw_line(
			Vector2(left + 2.0, -13.0),
			Vector2(right - 2.0, -12.0),
			Color(0.70, 0.68, 0.46, 0.55),
			0.8
		)

	if bridge_progress > 0.5:
		var rail_alpha := clampf((bridge_progress - 0.5) * 2.0, 0.0, 1.0) * 0.82
		for side in [-1.0, 1.0]:
			var rail_y := -18.0 if side < 0.0 else 4.0
			draw_line(Vector2(0.0, rail_y), Vector2(130.0, rail_y - 1.0), Color(0.07, 0.18, 0.15, rail_alpha), 1.8)
			for post_index in range(6):
				var post_x := 7.0 + float(post_index) * 24.0
				draw_line(
					Vector2(post_x, rail_y),
					Vector2(post_x - 1.0, rail_y + (8.0 if side < 0.0 else -8.0)),
					Color(0.52, 0.50, 0.34, rail_alpha * 0.76),
					1.0
				)

	var land_alpha := clampf((emergence_progress - 0.18) / 0.82, 0.0, 1.0)
	if land_alpha <= 0.0:
		return

	var shadow := PackedVector2Array()
	for point in land_surface:
		shadow.append(point + Vector2(0.0, 55.0))
	draw_colored_polygon(shadow, Color(0.005, 0.023, 0.030, land_alpha * 0.72))

	var floating_underside := PackedVector2Array([
		Vector2(112.0, 0.0), Vector2(141.0, 10.0), Vector2(158.0, 29.0),
		Vector2(180.0, 32.0), Vector2(194.0, 57.0), Vector2(212.0, 48.0),
		Vector2(232.0, 78.0), Vector2(249.0, 45.0), Vector2(270.0, 68.0),
		Vector2(288.0, 38.0), Vector2(310.0, 46.0), Vector2(319.0, 26.0),
		Vector2(350.0, 8.0), Vector2(360.0, -7.0)
	])
	draw_colored_polygon(floating_underside, Color(0.025, 0.085, 0.090, land_alpha))
	draw_polyline(
		PackedVector2Array([
			Vector2(129.0, 12.0), Vector2(159.0, 22.0), Vector2(184.0, 20.0),
			Vector2(208.0, 28.0), Vector2(230.0, 22.0), Vector2(251.0, 27.0),
			Vector2(278.0, 20.0), Vector2(313.0, 17.0), Vector2(340.0, 6.0)
		]),
		Color(0.11, 0.29, 0.23, land_alpha * 0.90),
		2.0,
		true
	)

	draw_colored_polygon(land_surface, Color(0.11, 0.24, 0.19, land_alpha))
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(117.0, -5.0), Vector2(130.0, -25.0), Vector2(158.0, -37.0),
			Vector2(185.0, -46.0), Vector2(205.0, -52.0), Vector2(229.0, -54.0),
			Vector2(254.0, -50.0), Vector2(283.0, -47.0), Vector2(311.0, -37.0),
			Vector2(335.0, -24.0), Vector2(350.0, -8.0), Vector2(342.0, 0.0),
			Vector2(318.0, 7.0), Vector2(289.0, 5.0), Vector2(266.0, 13.0),
			Vector2(235.0, 10.0), Vector2(207.0, 17.0), Vector2(182.0, 11.0),
			Vector2(158.0, 15.0), Vector2(137.0, 7.0)
		]),
		Color(0.23, 0.39, 0.25, land_alpha)
	)

	draw_colored_polygon(
		PackedVector2Array([
			Vector2(137.0, -4.0), Vector2(164.0, -25.0), Vector2(190.0, -31.0),
			Vector2(213.0, -25.0), Vector2(207.0, -16.0), Vector2(180.0, -10.0),
			Vector2(154.0, 1.0)
		]),
		Color(0.32, 0.48, 0.28, land_alpha * 0.70)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(286.0, -18.0), Vector2(313.0, -30.0), Vector2(337.0, -17.0),
			Vector2(343.0, -5.0), Vector2(318.0, 1.0), Vector2(292.0, -3.0)
		]),
		Color(0.30, 0.45, 0.26, land_alpha * 0.68)
	)

	draw_polyline(
		PackedVector2Array([
			Vector2(111.0, -4.0), Vector2(125.0, -27.0), Vector2(153.0, -41.0),
			Vector2(198.0, -59.0), Vector2(228.0, -63.0), Vector2(258.0, -58.0),
			Vector2(314.0, -43.0), Vector2(342.0, -27.0), Vector2(360.0, -7.0)
		]),
		Color(0.66, 0.78, 0.46, land_alpha * 0.54),
		1.2,
		true
	)

	var vegetation_alpha := clampf((emergence_progress - 0.48) / 0.52, 0.0, 1.0)
	if vegetation_alpha > 0.0:
		draw_tree(Vector2(156.0, -24.0), 0.76, vegetation_alpha)
		draw_tree(Vector2(332.0, -19.0), 0.88, vegetation_alpha)
		draw_tree(Vector2(191.0, -22.0), 0.52, vegetation_alpha * 0.86)

		draw_plant(Vector2(131.0, -7.0), -0.2, vegetation_alpha)
		draw_plant(Vector2(174.0, -10.0), 0.3, vegetation_alpha)
		draw_plant(Vector2(281.0, -6.0), -0.35, vegetation_alpha)
		draw_plant(Vector2(348.0, -5.0), 0.2, vegetation_alpha)

		draw_crystal(Vector2(144.0, -11.0), 16.0, Color(0.28, 0.76, 0.56), vegetation_alpha)
		draw_crystal(Vector2(322.0, -12.0), 22.0, Color(0.44, 0.84, 0.62), vegetation_alpha)
		draw_crystal(Vector2(266.0, -9.0), 12.0, Color(0.68, 0.70, 0.42), vegetation_alpha * 0.9)

		for mote_index in range(6):
			var mote_phase := float(mote_index) * TAU / 6.0 + emergence_progress * 2.0
			var mote_center := Vector2(238.0, -28.0) + Vector2(cos(mote_phase) * 82.0, sin(mote_phase) * 14.0)
			var mote_alpha := vegetation_alpha * (0.25 + 0.12 * sin(mote_phase * 1.7))
			draw_circle(mote_center, 3.2, Color(0.23, 0.85, 0.58, mote_alpha * 0.20))
			draw_circle(mote_center, 1.0, Color(0.80, 0.96, 0.65, mote_alpha))

	draw_building_plot(land_alpha, vegetation_alpha)


func draw_tree(base: Vector2, height_scale: float, alpha: float) -> void:
	var height := 44.0 * height_scale
	draw_line(base + Vector2(0.0, 7.0), base + Vector2(1.0, -height * 0.42), Color(0.13, 0.15, 0.10, alpha), 5.0 * height_scale)
	draw_line(base, base + Vector2(0.0, -height * 0.4), Color(0.42, 0.35, 0.20, alpha * 0.85), 1.0)
	draw_colored_polygon(
		PackedVector2Array([
			base + Vector2(-19.0, -height * 0.34), base + Vector2(-14.0, -height * 0.73),
			base + Vector2(-5.0, -height), base + Vector2(7.0, -height * 0.84),
			base + Vector2(19.0, -height * 0.47), base + Vector2(13.0, -height * 0.28),
			base + Vector2(-10.0, -height * 0.25)
		]),
		Color(0.09, 0.25, 0.16, alpha)
	)
	draw_colored_polygon(
		PackedVector2Array([
			base + Vector2(-12.0, -height * 0.47), base + Vector2(-7.0, -height * 0.78),
			base + Vector2(-1.0, -height * 0.91), base + Vector2(12.0, -height * 0.52),
			base + Vector2(8.0, -height * 0.39)
		]),
		Color(0.17, 0.34, 0.20, alpha * 0.90)
	)


func draw_plant(base: Vector2, lean: float, alpha: float) -> void:
	draw_line(base, base + Vector2(lean * 10.0, -13.0), Color(0.34, 0.57, 0.33, alpha), 1.6)
	draw_line(base + Vector2(lean * 4.0, -6.0), base + Vector2(-6.0, -10.0), Color(0.48, 0.62, 0.36, alpha), 1.4)
	draw_line(base + Vector2(lean * 6.0, -8.0), base + Vector2(6.0, -12.0), Color(0.42, 0.59, 0.34, alpha), 1.4)
	draw_circle(base + Vector2(lean * 10.0, -14.0), 1.5, Color(0.85, 0.75, 0.44, alpha))


func draw_crystal(base: Vector2, height: float, color: Color, alpha: float) -> void:
	draw_circle(base + Vector2(0.0, -height * 0.42), height * 0.9, Color(color.r, color.g, color.b, alpha * 0.10))
	draw_colored_polygon(
		PackedVector2Array([
			base + Vector2(0.0, -height), base + Vector2(height * 0.30, -height * 0.42),
			base + Vector2(height * 0.21, 0.0), base + Vector2(-height * 0.22, 0.0),
			base + Vector2(-height * 0.29, -height * 0.40)
		]),
		Color(color.r, color.g, color.b, alpha)
	)
	draw_line(
		base + Vector2(0.0, -height * 0.84),
		base + Vector2(-height * 0.04, -height * 0.12),
		Color(0.90, 0.98, 0.70, alpha * 0.90),
		1.0
	)


func draw_building_plot(land_alpha: float, vegetation_alpha: float) -> void:
	var plot := PackedVector2Array([
		Vector2(213.0, -11.0), Vector2(224.0, -18.0), Vector2(250.0, -18.0),
		Vector2(263.0, -10.0), Vector2(259.0, 0.0), Vector2(221.0, 2.0)
	])
	draw_colored_polygon(plot, Color(0.38, 0.46, 0.29, land_alpha * 0.82))
	draw_polyline(plot, Color(0.77, 0.70, 0.44, land_alpha * 0.45), 0.9, true)
	draw_circle(Vector2(236.0, -8.0), 1.0, Color(0.77, 0.70, 0.44, land_alpha * 0.45))
	draw_oval(Vector2(235.0, -18.0), Vector2(22.0, 8.0), Color(0.32, 0.68, 0.47, vegetation_alpha * 0.055))


func draw_oval(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for index in range(25):
		var angle := TAU * float(index) / 24.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)
