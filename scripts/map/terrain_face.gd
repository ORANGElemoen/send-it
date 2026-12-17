@tool
class_name TerrainFace
extends ClimbFace
## A climbing route up a face that is part of the terrain (a sculpted butte or a cliff): the holds
## are set on the real ground surface, found by marching along the face's z axis, instead of on a
## flat plane. Built by RockButte once the terrain exists (place()). The face's origin is the
## foot of the route, +z points out of the rock.

var terrain: WorldTerrain
const LEDGE_EVERY := 8.0


## Local z of the rock surface at across-position x and height y above the face's foot.
func surface_z(x: float, y: float) -> float:
	var xf := global_transform
	var target := global_position.y + y
	var lo := 9.0  # outside the rock: lower than target
	var hi := -9.0  # inside the rock: at least as high
	for _i in 14:
		var mid := (lo + hi) * 0.5
		var w := xf * Vector3(x, 0, mid)
		if terrain.height_at(w.x, w.z) >= target:
			hi = mid
		else:
			lo = mid
	return (lo + hi) * 0.5


func _rebuild() -> void:
	if terrain != null:
		place(terrain)


## Builds the holds, rest ledges and crash pad on the terrain.
func place(t: WorldTerrain) -> void:
	terrain = t
	if not is_inside_tree():
		return
	if _built != null:
		_built.queue_free()
	_built = Node3D.new()
	add_child(_built)
	_pitches.clear()
	MapKit.crash_pad(_built, Vector3(route_x(1.0), 0.0, surface_z(route_x(1.0), 0.5) + 1.8), 0.0, grade)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 7919 + grade
	plain_holds({"y0": 0.0, "y1": height}, _pitches, rng)
	# Rest ledges: small shelves of rock standing out of the face.
	var y := LEDGE_EVERY
	var tint := rock_tint.darkened(0.15)
	while y < height - 3.0:
		var x := route_x(y)
		MapKit.block(_built, Vector3(2.6, 0.35, 1.1), Vector3(x, y - 0.18, surface_z(x, y) + 0.4), 0.0, tint)
		y += LEDGE_EVERY


func hold_on(_pitches_unused: Array[Dictionary], x: float, y: float, type: int) -> void:
	var z := surface_z(x, y)
	var lean := atan((surface_z(x, y + 0.6) - surface_z(x, y - 0.6)) / 1.2)
	_hold(Vector3(x, y, z), type, lean)


func top_z() -> float:
	return surface_z(0.0, height - 0.3)


func top_point() -> Vector3:
	return global_transform * Vector3(0, height, top_z() - 1.5)
