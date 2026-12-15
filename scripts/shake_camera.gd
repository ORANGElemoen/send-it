class_name ShakeCamera
extends Camera2D
## Follows the climber with smoothing and adds trauma-based screen shake.

@export var max_offset := Vector2(18, 12)
@export var decay := 1.8

var trauma := 0.0


func add_trauma(amount: float) -> void:
	trauma = minf(trauma + amount, 1.0)


func _process(delta: float) -> void:
	trauma = maxf(trauma - decay * delta, 0.0)
	var s := trauma * trauma
	offset = Vector2(randf_range(-1, 1) * max_offset.x * s, randf_range(-1, 1) * max_offset.y * s)
