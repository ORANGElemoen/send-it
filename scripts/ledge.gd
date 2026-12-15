@tool
class_name Ledge
extends StaticBody2D
## A rock ledge you can stand on to recover grip. Its position is the middle of
## the top surface. One-way, so you can climb up through it from below.

@export_range(40, 1200, 10) var width: float = 220.0:
	set(value):
		width = value
		queue_redraw()


func _ready() -> void:
	add_to_group("ledges")
	if Engine.is_editor_hint():
		return
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, 14)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, 7)
	col.one_way_collision = true
	add_child(col)


func _draw() -> void:
	var half := width * 0.5
	var pts := PackedVector2Array([
		Vector2(-half - 6, 0), Vector2(half + 6, 0), Vector2(half - 8, 22),
		Vector2(half * 0.3, 30), Vector2(-half * 0.4, 26), Vector2(-half + 4, 18),
	])
	draw_colored_polygon(pts, Color("6e3b4a"))
	draw_rect(Rect2(-half - 6, -3, width + 12, 6), Color("f3e9dc"))
