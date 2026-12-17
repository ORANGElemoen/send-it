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

## Ground flatter than this (up-component of its normal) can hold dressing props.
const SETTLE_MIN_UP := 0.8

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
		# Dressing that reaches past the flat pad follows the real ground (if it is built yet:
		# otherwise the terrain calls settle() itself when it finishes).
		var terrain := get_tree().get_first_node_in_group(WorldTerrain.GROUP) as WorldTerrain
		if terrain != null and terrain.is_built():
			settle(terrain)


## Loose pebbles and dry grass over the flattened pad, so the ground round a stage
## isn't a bare plate. Uses its own random numbers, so it never moves a stage's props.
func _dress_ground() -> void:
	var dress := RandomNumberGenerator.new()
	dress.seed = seed_value * 7919 + 13
	MapKit.scatter(self, dress, MapKit.PEBBLES, int(radius * 2.5), Vector3.ZERO, 2.0, radius, 0.7, 1.6)
	MapKit.scatter(self, dress, ["Grass_Wispy_Short", "Grass_Wispy_Tall"], int(radius * 1.5), Vector3.ZERO, 3.0, radius, 0.6, 1.1)


## Override: true for the one extraction tower that is the way out on this run.
func is_open_exit() -> bool:
	return false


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


## Rock the stage sculpts into the ground (see RockButte): a list of dictionaries with
## pos (Vector2 world x, z of the middle), yaw, half (Vector2), corner, y0, height, edge, wobble.
func terrain_buttes() -> Array[Dictionary]:
	return []


## Drops scattered dressing (tagged by MapKit.scatter) onto the terrain: pebbles, grass,
## rocks and dead trees at the edge of the pad stand on the slope instead of hanging over
## it, and anything on ground too steep to stand on is removed. Safe to call twice.
func settle(terrain: WorldTerrain) -> void:
	for child in get_children():
		if not (child is Node3D) or not child.has_meta(MapKit.SETTLE_Y):
			continue
		var n := child as Node3D
		var p := n.global_position
		if terrain.slope_up(p.x, p.z) < SETTLE_MIN_UP:
			n.queue_free()
			continue
		# The lowest ground within a trunk's reach, so nothing hovers on a bumpy edge.
		var h := terrain.height_at(p.x, p.z)
		for d: Vector2 in [Vector2(0.7, 0), Vector2(-0.7, 0), Vector2(0, 0.7), Vector2(0, -0.7)]:
			h = minf(h, terrain.height_at(p.x + d.x, p.z + d.y))
		n.global_position.y = h + float(n.get_meta(MapKit.SETTLE_Y))
