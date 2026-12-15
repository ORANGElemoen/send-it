@tool
class_name MapStage
extends Node3D
## One area of the canyon map. Each stage builds its own rocks and props in
## code (in _build_stage) and has a spawn point you can teleport to for testing.
## Move a whole stage by moving its node in map_stages.tscn.

@export var stage_name: String = "Stage"
@export_multiline var blurb: String = ""
## Rough size of the stage on the floor, for knowing when you are in it.
@export_range(4, 40, 1) var radius: float = 14.0
@export var seed_value: int = 1:
	set(value):
		seed_value = value
		if is_inside_tree():
			rebuild()

var rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("map_stages")
	rebuild()


func rebuild() -> void:
	for child in get_children():
		child.queue_free()
	rng.seed = seed_value
	_build_stage()


## Override: add the stage's rocks and props as children.
func _build_stage() -> void:
	pass


## Override: where the player lands when teleporting here (local space).
func spawn_local() -> Vector3:
	return Vector3(0, 0.1, radius + 2.0)


func spawn_point() -> Vector3:
	return global_transform * spawn_local()
