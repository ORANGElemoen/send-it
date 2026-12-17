@tool
class_name ClimbFace
extends Node3D
## A climbing route on a rock face. The face is the node's x/y plane and the
## rock is behind it: climbers hang on the +z side, like the test wall.
## It fills the route with holds to suit its grade (easy: close jugs; hard:
## far-apart crimps and slopers with a few jugs to rest on), and shows bolts,
## coloured tape at the start and a grade sign. Every face is in the
## "climb_faces" group. Change the holds with `seed_value`.

@export var route_name: String = "Route":
	set(value):
		route_name = value
		_rebuild()
@export_range(1, 3) var grade: int = 1:
	set(value):
		grade = value
		_rebuild()
@export_range(1, 20, 0.5) var width: float = 4.0:
	set(value):
		width = value
		_rebuild()
@export_range(2, 60, 0.5) var height: float = 8.0:
	set(value):
		height = value
		_rebuild()
@export var seed_value: int = 1:
	set(value):
		seed_value = value
		_rebuild()
## Pitch styles from the bottom up, e.g. ["plain:5", "dyno:6", "roof:6", "slab:8"]
## (see RoutePitches). Empty = one plain face, as before.
@export var pitch_plan: PackedStringArray = PackedStringArray():
	set(value):
		pitch_plan = value
		_rebuild()
## With a pitch plan, build the rock itself (roofs and slabs change its shape),
## this wide and this deep behind the face. The stage adds no block of its own.
@export var build_rock := false:
	set(value):
		build_rock = value
		_rebuild()
## Rounder, more natural rock: the sides taper in towards the top and are wrapped in boulders.
@export var rock_natural := false:
	set(value):
		rock_natural = value
		_rebuild()
@export var rock_width := 8.0
@export var rock_depth := 14.0
@export var rock_tint := Color("e8946a")
## Extract by topping out this route.
@export var is_extraction := false:
	set(value):
		is_extraction = value
		_rebuild()

var _built: Node3D
var _pitches: Array[Dictionary] = []


func _ready() -> void:
	add_to_group("climb_faces")
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _built != null:
		_built.queue_free()
	_built = Node3D.new()
	add_child(_built)
	var col: Color = MapKit.GRADE_COLORS[grade]
	_pitches.clear()
	if not pitch_plan.is_empty():
		_pitches = RoutePitches.plan(pitch_plan, height)
	for pitch in _pitches:
		pitch["grade"] = grade
	if build_rock and not _pitches.is_empty():
		RoutePitches.build_rock(_built, _pitches, rock_width, rock_depth, rock_tint, rock_natural, seed_value)
	# Bolts every 1.5 m, wandering left and right a little.
	var bolt_mat := MapKit.flat(Color("d8d4cc"))
	bolt_mat.metallic = 0.6
	var y := 1.5
	var i := 0
	while y < height - 0.3:
		var bolt := MeshInstance3D.new()
		var m := CylinderMesh.new()
		m.top_radius = 0.045
		m.bottom_radius = 0.045
		m.height = 0.06
		bolt.mesh = m
		bolt.material_override = bolt_mat
		bolt.rotation.x = PI * 0.5
		bolt.position = Vector3(sin(i * 1.7) * width * 0.15, y, 0.03 + _z_at(y))
		bolt.rotation.x = PI * 0.5 + _tilt_at(y)
		_built.add_child(bolt)
		y += 1.5
		i += 1
	# A crash pad at the foot, under the line, so a fall off the start is soft.
	MapKit.crash_pad(_built, Vector3(route_x(1.0), 0.0, 1.3), 0.0, grade)
	# Tape at the start of the route.
	var tape := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(0.5, 0.12, 0.02)
	tape.mesh = tm
	var tape_mat := MapKit.flat(col)
	tape_mat.emission_enabled = true
	tape_mat.emission = col
	tape_mat.emission_energy_multiplier = 0.5
	tape.material_override = tape_mat
	tape.position = Vector3(0, 1.0, 0.02)
	_built.add_child(tape)
	_route_plate()
	_add_holds()


## Size of the route plate and where it hangs beside the start tape.
const PLATE_SIZE := 0.34
const PLATE_POS := Vector3(-0.75, 0.85, 0.0)


## A little steel plate bolted to the rock beside the start, with the VERTEX logo
## enamelled on it, like the name plates at real crags. Not climbable, no collision.
func _route_plate() -> void:
	var plate := MeshInstance3D.new()
	plate.name = "RoutePlate"
	var pm := BoxMesh.new()
	pm.size = Vector3(PLATE_SIZE, PLATE_SIZE, 0.02)
	plate.mesh = pm
	plate.material_override = MapKit.flat(Color("3b3b44"))
	plate.position = PLATE_POS + Vector3(0, 0, 0.02)
	_built.add_child(plate)
	VertexLogo.stick(plate, Vector3(0, 0, 0.01), Vector3.BACK, PLATE_SIZE * 0.86)


const HOLD_SCENE := preload("res://scenes/hold.tscn")
## Per grade: vertical spacing between hand holds, and the chance of each hand
## hold type (jug, edge, crimp, sloper).
const SPACING := {1: 0.38, 2: 0.5, 3: 0.58}
const MIX := {1: [0.6, 0.4, 0.0, 0.0], 2: [0.15, 0.55, 0.2, 0.1], 3: [0.0, 0.35, 0.4, 0.25]}
## Chance that a hand hold is loose (crumbles a moment after you take it).
const LOOSE_CHANCE := {1: 0.0, 2: 0.08, 3: 0.16}
## A pair of rest jugs (hang on both to get your breath) every this many metres.
const REST_EVERY := {1: 6.0, 2: 9.0, 3: 12.0}


## Two zig-zagging columns of hand holds up the route, with foot chips
## between them, like the test wall.
func _add_holds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 7919 + grade
	if _pitches.is_empty():
		plain_holds({"y0": 0.0, "y1": height}, _pitches, rng)
	else:
		RoutePitches.add_holds(self, _pitches, rng)


## The ordinary holds for the stretch p.y0 .. p.y1 (the whole face unless it has a pitch plan).
func plain_holds(p: Dictionary, pitches: Array[Dictionary], rng: RandomNumberGenerator) -> void:
	var gap: float = SPACING[grade]
	var mix: Array = MIX[grade]
	var y := maxf(float(p.y0), 0.0) + 0.35
	var y_end := float(p.y1)
	var side := -1.0
	var rest_every: float = REST_EVERY[grade]
	var next_rest := float(p.y0) + rest_every
	var rest_left := 0
	while y < y_end - 0.15:
		var wander := route_x(y)
		var x := wander + side * rng.randf_range(0.2, 0.32)
		var type := Hold.Type.JUG
		if y >= next_rest and rest_left == 0:
			rest_left = 2
			next_rest += rest_every
		if rest_left > 0:
			rest_left -= 1
		else:
			var r := rng.randf()
			var acc := 0.0
			for t in 4:
				acc += mix[t]
				if r <= acc:
					type = t
					break
			if type != Hold.Type.JUG and rng.randf() < float(LOOSE_CHANCE[grade]):
				type = Hold.Type.LOOSE
		hold_on(pitches, x, y, type)
		# Foot chips low on the route, where the feet are.
		hold_on(pitches, wander - side * rng.randf_range(0.05, 0.2), y - gap * 0.5, Hold.Type.FOOT)
		y += gap * rng.randf_range(0.85, 1.15)
		side = -side


## Where the route runs across the face at height y (local x).
func route_x(y: float) -> float:
	return sin(y * 0.35 + seed_value) * width * 0.18


## A hold at x across and y up the face, sitting on the face wherever it sticks out.
func hold_on(pitches: Array[Dictionary], x: float, y: float, type: int) -> void:
	_hold(Vector3(x, y, _z_at(y)), type, _tilt_at(y))


## A smear of chalk beside a hold, to point at the catch of a dyno.
func chalk_mark(_pitches_unused: Array[Dictionary], x: float, y: float) -> void:
	var m := MeshInstance3D.new()
	var q := BoxMesh.new()
	q.size = Vector3(0.34, 0.05, 0.012)
	m.mesh = q
	m.material_override = MapKit.flat(Color("f4f1ea"))
	m.position = Vector3(x, y - 0.22, _z_at(y) + 0.012)
	m.rotation = Vector3(_tilt_at(y), 0, 0.5)
	_built.add_child(m)


## A small standing ledge just under height y, where the face is at z (rest there).
## `fill` > 0 adds solid rock that tall under the ledge (down to the face below it), for a ledge on a
## slab that would otherwise hang out in the air.
func rest_ledge(y: float, z: float, depth := 0.8, fill := 0.0) -> void:
	var tint := rock_tint.darkened(0.2)
	MapKit.block(_built, Vector3(2.4, 0.3, depth), Vector3(route_x(y), y - 0.15, z + depth * 0.5), 0.0, tint)
	if fill > 0.0:
		MapKit.block(_built, Vector3(2.4, fill, depth + 2.0), Vector3(route_x(y), y - fill * 0.5, z + depth * 0.5 - 1.0), 0.0, tint)


## How far the face sticks out at the very top (local z): flags and props go behind it.
func top_z() -> float:
	return _z_at(height)


func _z_at(y: float) -> float:
	return RoutePitches.z_at(_pitches, y) if not _pitches.is_empty() else 0.0


func _tilt_at(y: float) -> float:
	return RoutePitches.tilt_at(_pitches, y) if not _pitches.is_empty() else 0.0


func _hold(pos: Vector3, type: int, tilt := 0.0) -> void:
	var h := HOLD_SCENE.instantiate() as Hold
	h.type = type
	h.position = pos
	h.rotation.x = tilt
	_built.add_child(h)


## Where a climber starts this route, in world space (foot of the face).
func start_point() -> Vector3:
	return global_transform * Vector3(0, 0, 0.6)


## The top of the route, in world space.
func top_point() -> Vector3:
	return global_transform * Vector3(0, height, -0.5)
