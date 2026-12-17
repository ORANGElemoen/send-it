@tool
extends MapStage
## Summit tower: the hard wall. There are three identical ones on the summit
## (exit_id 0, 1, 2) and each run exactly one is the way out: it is called the
## Extraction Tower, has an orange landing pad and the smoke beacon you can see from
## anywhere on the map, and topping out ends the run. The other two are dormant:
## same wall, same grip cost (the climb is generated from FACE_SEED, so it is the
## same wall on every tower), a grey pad and no beacon; topping out only counts as a send.

const TIERS: Array[Vector3] = [  # width, top height, depth
	Vector3(11.0, 10.0, 10.0),
	Vector3(8.0, 20.0, 8.0),
	Vector3(6.0, 30.0, 6.5),
]
const TINTS: Array[Color] = [Color("e39a68"), Color("f0b88c"), Color("d98256")]
## Every tower's climb is generated from this, so all three exits are the same wall.
const FACE_SEED := 2
const SPARE_NAMES: Array[String] = ["West Tower", "Centre Tower", "East Tower"]
const SPARE_ROUTES: Array[String] = ["West Pitch", "Centre Pitch", "East Pitch"]

## 0, 1 or 2: which slot on the summit this is (west to east).
@export_range(0, 2) var exit_id := 1

var _open := true


## Which tower is open is decided by the map (MapStages.open_exit) before any stage
## builds, so the name, markers and beacon are right from the start.
func _enter_tree() -> void:
	var stages := get_parent() as MapStages
	_open = stages == null or stages.open_exit == exit_id
	stage_name = "Extraction Tower" if _open else SPARE_NAMES[exit_id]
	show_pointer = _open
	blurb = "Hard wall, 30 m. Top out to extract" if _open else "Dormant exit, 30 m. Not the way out today"


func is_open_exit() -> bool:
	return _open


func _build_stage() -> void:
	var bottom := -0.5
	for i in TIERS.size():
		var t := TIERS[i]
		MapKit.block(self, Vector3(t.x, t.y - bottom, t.z), Vector3(0, (t.y + bottom) * 0.5, -t.z * 0.5), 0.0, TINTS[i])
		# Thin dark band at the top of each tier.
		MapKit.block(self, Vector3(t.x + 0.04, 0.8, t.z + 0.04), Vector3(0, t.y - 1.2, -t.z * 0.5), 0.0, Color("c25b3c"))
		bottom = t.y - 0.5
	var top_y := TIERS[-1].y
	var face := ClimbFace.new()
	face.route_name = "The Last Pitch" if _open else SPARE_ROUTES[exit_id]
	face.seed_value = FACE_SEED
	face.grade = 3
	face.width = 4.0
	face.height = top_y
	face.is_extraction = _open
	face.position = Vector3(0, 0, 0.02)  # on the bands' surface
	add_child(face)

	# Small rest ledges on the way up: stand on them to get your grip back.
	for y: float in [8.0, 16.0, 24.0]:
		MapKit.block(self, Vector3(2.6, 0.3, 0.7), Vector3(face.route_x(y), y - 0.15, 0.35), 0.0, Color("c25b3c"))
		# A lantern on each ledge: a light to climb toward at night.
		NightLight.lantern(self, Vector3(face.route_x(y) + 0.9, y, 0.35), 1.8, 8.0)

	# Summit: a wide cap with a landing pad.
	MapKit.block(self, Vector3(8.0, 0.6, 8.0), Vector3(0, top_y + 0.3, -3.5), 0.0, Color("f5b98a"))
	var pad := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 2.6
	disc.bottom_radius = 2.6
	disc.height = 0.04
	pad.mesh = disc
	var pad_col := Color("ff7a2e") if _open else Color("8a8178")
	var pad_mat := MapKit.flat(pad_col)
	if _open:
		pad_mat.emission_enabled = true
		pad_mat.emission = pad_col
		pad_mat.emission_energy_multiplier = 0.6
	pad.material_override = pad_mat
	pad.position = Vector3(0, top_y + 0.62, -4.0)
	add_child(pad)
	MapKit.flag(self, Vector3(3.2, top_y + 0.6, -0.6), Color("e4572e") if _open else Color("6f7a86"), 4.0)
	if _open:
		_beacon(Vector3(-3.0, top_y + 0.6, -6.5))

	# Rock buttresses up the sides so the tower isn't a clean box.
	for i in TIERS.size():
		var t := TIERS[i]
		var y0 := 0.0 if i == 0 else TIERS[i - 1].y
		for side: float in [-1.0, 1.0]:
			var sc := rng.randf_range(1.6, 2.2)
			MapKit.prop(self, MapKit.ROCKS[rng.randi() % 3], Vector3(side * (t.x * 0.5 + 0.3), y0 - 1.0, -t.z * 0.55),
				rng.randf_range(0, TAU), Vector3(sc, (t.y - y0) / 2.6, sc), "hull")

	# Big rocks around the foot, keeping the front clear.
	for i in 8:
		var a := rng.randf_range(PI * 0.6, PI * 1.4)  # behind and to the sides
		var r := rng.randf_range(7.0, 11.0)
		var sc := rng.randf_range(1.5, 2.8)
		MapKit.prop(self, MapKit.ROCKS[rng.randi() % 3], Vector3(sin(a) * r, -0.5, cos(a) * r - 4.0),
			rng.randf_range(0, TAU), Vector3(sc, sc * 1.4, sc), "hull")
	MapKit.scatter(self, rng, MapKit.PEBBLES, 20, Vector3(0, 0, 5), 1, 8, 0.8, 1.6)


func spawn_local() -> Vector3:
	return Vector3(0, 0.1, 10.0)


## Where the camera can look at the summit from: for the preview teleport.
func summit_point() -> Vector3:
	return global_transform * Vector3(0, TIERS[-1].y + 0.7, -4.0)


## Orange smoke rising from the summit: the landmark for extraction.
func _beacon(pos: Vector3) -> void:
	var can := MapKit.box(self, Vector3(0.4, 0.6, 0.4), pos + Vector3(0, 0.3, 0), Color("3a3a3a"), 0.0, false)
	can.name = "Beacon"
	var light := OmniLight3D.new()
	light.light_color = Color("ff7a2e")
	light.light_energy = 2.0
	light.omni_range = 6.0
	light.position = pos + Vector3(0, 1.0, 0)
	add_child(light)
	var smoke := CPUParticles3D.new()
	smoke.position = pos + Vector3(0, 0.7, 0)
	smoke.amount = 40
	smoke.lifetime = 7.0
	smoke.preprocess = 7.0
	smoke.direction = Vector3.UP
	smoke.spread = 8.0
	smoke.initial_velocity_min = 1.8
	smoke.initial_velocity_max = 2.6
	smoke.gravity = Vector3(0.35, 0.15, 0)  # drifts with the wind
	smoke.scale_amount_min = 1.0
	smoke.scale_amount_max = 2.0
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.4))
	curve.add_point(Vector2(1, 2.5))
	smoke.scale_amount_curve = curve
	var puff := SphereMesh.new()
	puff.radius = 0.5
	puff.height = 1.0
	puff.radial_segments = 8
	puff.rings = 4
	smoke.mesh = puff
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.55, 0.25, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smoke.material_override = mat
	add_child(smoke)
