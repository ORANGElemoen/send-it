@tool
class_name Hold
extends Node2D
## A handhold on the wall. Drag instances around in the editor to build routes.
## JUG: big and safe, rest on it. EDGE: normal. CRIMP: tiny, drains fast.
## SLOPER: round, drains medium (and will get slick in the storm later).

enum Type { JUG, EDGE, CRIMP, SLOPER }

const COLORS := {
	Type.JUG: Color("4fb286"),
	Type.EDGE: Color("f2c14e"),
	Type.CRIMP: Color("e4572e"),
	Type.SLOPER: Color("7b8cde"),
}

@export var type: Type = Type.EDGE:
	set(value):
		type = value
		queue_redraw()

var highlighted := false:
	set(value):
		if value != highlighted:
			highlighted = value
			queue_redraw()

var chalked := false:
	set(value):
		if value != chalked:
			chalked = value
			queue_redraw()


func _ready() -> void:
	add_to_group("holds")


func is_rest() -> bool:
	return type == Type.JUG


func _draw() -> void:
	var col: Color = COLORS[type]
	var shade := col.darkened(0.45)
	draw_circle(Vector2(0, 1), 16.0, Color(0.16, 0.1, 0.16, 0.35))  # contact shadow so holds pop off the rock
	match type:
		Type.JUG:
			draw_circle(Vector2(0, 2), 12.0, shade)
			draw_circle(Vector2.ZERO, 11.0, col)
			draw_rect(Rect2(-7, -3, 14, 4), shade)
		Type.EDGE:
			draw_rect(Rect2(-13, -2, 26, 8), shade)
			draw_rect(Rect2(-12, -4, 24, 7), col)
		Type.CRIMP:
			draw_rect(Rect2(-8, -1, 16, 5), shade)
			draw_rect(Rect2(-7, -2, 14, 4), col)
		Type.SLOPER:
			draw_circle(Vector2(0, 3), 13.0, shade)
			draw_arc(Vector2(0, 3), 12.0, PI, TAU, 16, col, 8.0)
	if chalked:
		draw_circle(Vector2(-3, -2), 3.0, Color(1, 1, 1, 0.55))
		draw_circle(Vector2(3, -1), 2.5, Color(1, 1, 1, 0.45))
	if highlighted:
		draw_arc(Vector2.ZERO, 19.0, 0, TAU, 24, Color(1, 1, 1, 0.9), 2.0)
