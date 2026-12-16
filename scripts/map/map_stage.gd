@tool
class_name MapStage
extends Node3D
## One area of the canyon map. Each stage builds its own rocks and props in
## code (in _build_stage) and has a spawn point you can teleport to for testing.
## Move a whole stage by moving its node in map_stages.tscn.

## Stage pieces are only drawn this close to the camera (the stages are far apart).
const DRAW_RANGE := 260.0

@export var stage_name: String = "Stage"
@export_multiline var blurb: String = ""
## Rough size of the stage on the floor, for knowing when you are in it.
@export_range(4, 40, 1) var radius: float = 14.0
## Float this stage's name over it when you're far away.
@export var show_pointer := true
@export var seed_value: int = 1:
	set(value):
		seed_value = value
		if is_inside_tree():
			rebuild()

var rng := RandomNumberGenerator.new()


## True while the stage waits its turn to build (only behind a loading screen).
var building := false
signal built


func _ready() -> void:
	add_to_group("map_stages")
	var loading := get_node_or_null(^"/root/Loading")
	if loading != null and bool(loading.get("active")) and not Engine.is_editor_hint():
		# One stage per frame, so the first frame after the switch isn't one big block.
		building = true
		_build_later()
	else:
		rebuild()


func _build_later() -> void:
	for i in 1 + get_index() % 6:
		await get_tree().process_frame
	rebuild()
	building = false
	built.emit()


func rebuild() -> void:
	for child in get_children():
		child.queue_free()
	rng.seed = seed_value
	_build_stage()
	_dress_ground()
	if not Engine.is_editor_hint():
		MapKit.limit_range(self, DRAW_RANGE)


## Loose pebbles and dry grass over the flattened pad, so the ground round a stage
## isn't a bare plate. Uses its own random numbers, so it never moves a stage's props.
func _dress_ground() -> void:
	var dress := RandomNumberGenerator.new()
	dress.seed = seed_value * 7919 + 13
	MapKit.scatter(self, dress, MapKit.PEBBLES, int(radius * 2.5), Vector3.ZERO, 2.0, radius, 0.7, 1.6)
	MapKit.scatter(self, dress, ["Grass_Wispy_Short", "Grass_Wispy_Tall"], int(radius * 1.5), Vector3.ZERO, 3.0, radius, 0.6, 1.1)


## Override: add the stage's rocks and props as children.
func _build_stage() -> void:
	pass


## Override: where the player lands when teleporting here (local space).
func spawn_local() -> Vector3:
	return Vector3(0, 0.1, radius + 2.0)


func spawn_point() -> Vector3:
	return global_transform * spawn_local()


## Where the terrain should be flat for this stage: Vector4(x, z, radius,
## height) in world space. The ground under the stage by default.
func terrain_pads() -> Array[Vector4]:
	var p := global_position
	return [Vector4(p.x, p.z, radius, p.y)]
