@tool
class_name Summit
extends Area2D
## Top out here to "send" the route. In the full game this is the extraction point.

signal reached(climber: Climber)

@export var size: Vector2 = Vector2(900, 260):
	set(value):
		size = value
		queue_redraw()

var _done := false


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	var shape := RectangleShape2D.new()
	shape.size = size
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, -size.y * 0.5)
	add_child(col)
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if body is Climber and not _done:
		_done = true
		reached.emit(body)


func _draw() -> void:
	# Flag on a pole near the top.
	draw_line(Vector2(60, -10), Vector2(60, -120), Color("f3e9dc"), 3.0)
	draw_colored_polygon(PackedVector2Array([Vector2(62, -120), Vector2(110, -106), Vector2(62, -92)]), Color("e4572e"))
	if Engine.is_editor_hint():
		draw_rect(Rect2(-size.x * 0.5, -size.y, size.x, size.y), Color(0.3, 1, 0.5, 0.15))
