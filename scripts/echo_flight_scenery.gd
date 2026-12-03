extends Node2D

var elapsed := 0.0


func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()


func _draw() -> void:
	draw_cloud(Vector2(340.0, 190.0), 0)
	draw_cloud(Vector2(1280.0, 545.0), 1)
	draw_cloud(Vector2(2350.0, 170.0), 2)
	draw_cloud(Vector2(3350.0, 545.0), 3)
	draw_cloud(Vector2(4450.0, 185.0), 4)
	draw_cloud(Vector2(5550.0, 545.0), 5)
	draw_cloud(Vector2(6500.0, 195.0), 6)

	draw_floating_island(Vector2(680.0, 106.0), 1.0)
	draw_floating_island(Vector2(1950.0, 625.0), 0.8)
	draw_floating_island(Vector2(3220.0, 100.0), 0.9)
	draw_floating_island(Vector2(4620.0, 618.0), 0.85)
	draw_floating_island(Vector2(5860.0, 112.0), 1.0)


func draw_cloud(center: Vector2, index: int) -> void:
	var drift := sin(elapsed * 0.16 + float(index)) * 14.0
	var position := center + Vector2(drift, sin(elapsed * 0.2 + float(index) * 2.0) * 4.0)
	var color := Color(0.36, 0.58, 0.66, 0.13)
	draw_circle(position, 39.0, color)
	draw_circle(position + Vector2(34.0, 4.0), 31.0, color)
	draw_circle(position + Vector2(-34.0, 9.0), 27.0, color)
	draw_circle(position + Vector2(5.0, -17.0), 27.0, Color(0.43, 0.64, 0.68, 0.11))


func draw_floating_island(center: Vector2, scale: float) -> void:
	draw_colored_polygon(
		PackedVector2Array([
			center + Vector2(-66.0, 0.0) * scale, center + Vector2(62.0, -2.0) * scale,
			center + Vector2(43.0, 22.0) * scale, center + Vector2(13.0, 55.0) * scale,
			center + Vector2(-18.0, 39.0) * scale, center + Vector2(-48.0, 24.0) * scale
		]),
		Color(0.025, 0.075, 0.105, 0.75)
	)
	draw_arc(center + Vector2(0.0, 3.0) * scale, 63.0 * scale, PI, TAU, 32, Color(0.18, 0.39, 0.42, 0.47), 2.0, true)
	draw_circle(center + Vector2(-22.0, -5.0) * scale, 2.0 * scale, Color(0.50, 0.70, 0.63, 0.45))
