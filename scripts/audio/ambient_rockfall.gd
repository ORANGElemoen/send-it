class_name AmbientRockfall
extends Node
## Now and then, rocks tumble somewhere far off in the canyon. Pure atmosphere:
## it only plays sound (AudioManager.rockfall_burst) and touches nothing else.

@export var min_gap := 50.0
@export var max_gap := 120.0

var _timer := 0.0


func _ready() -> void:
	_timer = randf_range(min_gap * 0.4, max_gap)


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = randf_range(min_gap, max_gap)
	var audio := get_node_or_null(^"/root/Audio")
	if audio != null:
		audio.call(&"rockfall_burst", randf())
