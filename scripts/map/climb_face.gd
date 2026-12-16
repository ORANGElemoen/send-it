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
## Extract by topping out this route.
@export var is_extraction := false:
	set(value):
		is_extraction = value
		_rebuild()

var _built: Node3D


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
		bolt.position = Vector3(sin(i * 1.7) * width * 0.15, y, 0.03)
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
	var gap: float = SPACING[grade]
	var mix: Array = MIX[grade]
	var y := 0.35
	var side := -1.0
	var rest_every: float = REST_EVERY[grade]
	var next_rest := rest_every
	var rest_left := 0
	while y < height - 0.15:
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
		_hold(Vector3(x, y, 0.0), type)
		# Foot chips low on the route, where the feet are.
		_hold(Vector3(wander - side * rng.randf_range(0.05, 0.2), y - gap * 0.5, 0.0), Hold.Type.FOOT)
		y += gap * rng.randf_range(0.85, 1.15)
		side = -side


## Where the route runs across the face at height y (local x).
func route_x(y: float) -> float:
	return sin(y * 0.35 + seed_value) * width * 0.18


func _hold(pos: Vector3, type: int) -> void:
	var h := HOLD_SCENE.instantiate() as Hold
	h.type = type
	h.position = pos
	_built.add_child(h)


## Where a climber starts this route, in world space (foot of the face).
func start_point() -> Vector3:
	return global_transform * Vector3(0, 0, 0.6)


## The top of the route, in world space.
func top_point() -> Vector3:
	return global_transform * Vector3(0, height, -0.5)
