@tool
class_name LootCache
extends Area2D
## Loot on the wall. Picking it up adds value and weight, and weight makes
## every hold drain faster. That's the greed decision.

@export var item_name: String = "Supply bag"
@export_range(0, 30, 0.5) var weight_kg: float = 3.0:
	set(value):
		weight_kg = value
		queue_redraw()
@export_range(0, 1000, 5) var value: int = 50

var _t := 0.0


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	var shape := CircleShape2D.new()
	shape.radius = 20.0
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += delta
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if body is Climber:
		(body as Climber).add_loot(self)
		queue_free()


func _draw() -> void:
	var bob := sin(_t * 3.0) * 2.0
	var s := 10.0 + weight_kg * 0.8
	var glow := 0.25 + 0.15 * sin(_t * 4.0)
	draw_circle(Vector2(0, bob), s + 8, Color(1, 0.85, 0.4, glow))
	draw_rect(Rect2(-s * 0.7, bob - s * 0.6, s * 1.4, s * 1.4), Color("8a4f2a"))
	draw_rect(Rect2(-s * 0.7, bob - s * 0.6, s * 1.4, s * 0.45), Color("c0763c"))
	draw_rect(Rect2(-2, bob - s * 0.2, 4, 6), Color("f2c14e"))
	var font := ThemeDB.fallback_font
	var label := "%s  %d kg" % [item_name, int(weight_kg)]
	draw_string(font, Vector2(-60, bob - s - 8), label, HORIZONTAL_ALIGNMENT_CENTER, 120, 12, Color(1, 1, 1, 0.9))
