@tool
class_name RockWall
extends Node2D
## Draws the climbing wall and the ground as flat low-detail shapes.
## Dawn oranges and pinks on the rock, cold blue shadows.

@export var top_y: float = -2560.0:
	set(value):
		top_y = value
		queue_redraw()
@export var half_width: float = 430.0:
	set(value):
		half_width = value
		queue_redraw()
@export var seed_value: int = 11:
	set(value):
		seed_value = value
		queue_redraw()


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var rock := Color("b8614f")
	var light := Color("d9896a")
	var pink := Color("e8a08a")
	var shadow := Color("6e3b4a")

	# Jagged outline.
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var y := 60.0
	while y > top_y:
		var taper := clampf((top_y + 500.0 - y) / 500.0, 0.0, 1.0)  # narrow to a peak
		var w := half_width * (1.0 - taper * 0.75)
		left.append(Vector2(-w - rng.randf_range(0, 50), y))
		right.append(Vector2(w + rng.randf_range(0, 50), y))
		y -= rng.randf_range(60, 140)
	var outline := PackedVector2Array()
	outline.append_array(left)
	outline.append(Vector2(rng.randf_range(-30, 30), top_y - 80))
	right.reverse()
	outline.append_array(right)
	draw_colored_polygon(outline, rock)

	# Facets: lit triangles and shadow cracks.
	for i in 90:
		var cy := rng.randf_range(top_y + 200, 0)
		var cx := rng.randf_range(-half_width * 0.9, half_width * 0.9)
		if cy < top_y + 500:
			cx *= 0.4
		var sz := rng.randf_range(25, 80)
		var col := light if rng.randf() < 0.6 else pink
		col.a = rng.randf_range(0.15, 0.4)
		draw_colored_polygon(PackedVector2Array([
			Vector2(cx, cy), Vector2(cx + sz, cy + sz * 0.3), Vector2(cx + sz * 0.2, cy + sz),
		]), col)
	for i in 40:
		var cx := rng.randf_range(-half_width * 0.8, half_width * 0.8)
		var cy := rng.randf_range(top_y + 300, -40)
		var crack_len := rng.randf_range(40, 160)
		draw_line(Vector2(cx, cy), Vector2(cx + rng.randf_range(-30, 30), cy + crack_len), shadow, rng.randf_range(2, 5))

	# Snow cap.
	draw_colored_polygon(PackedVector2Array([
		Vector2(-140, top_y + 60), Vector2(0, top_y - 80), Vector2(150, top_y + 70),
		Vector2(60, top_y + 30), Vector2(-20, top_y + 80),
	]), Color("f3e9dc"))

	# Ground / scree.
	draw_rect(Rect2(-3000, 0, 6000, 900), Color("3d4a5c"))
	draw_rect(Rect2(-3000, 0, 6000, 8), Color("5b6b80"))
	for i in 60:
		var gx := rng.randf_range(-1500, 1500)
		draw_circle(Vector2(gx, rng.randf_range(4, 40)), rng.randf_range(3, 9), Color("4c5a6e"))
