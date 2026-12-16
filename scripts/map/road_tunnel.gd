@tool
class_name RoadTunnel
extends MapStage
## A road tunnel into the ridge with the Canyon Shuttle parked at its mouth and a driver
## beside it. Pay the driver Bolts to be driven back to Base Camp early (see ShuttleDriver).
## The tunnel is short and ends at a rockslide, so it is only a way out, not a place to
## explore. WorldTerrain puts one at each road mouth and cuts the ridge away in front of it.
##
## Local space like Cave: the mouth's floor is the origin, -z goes into the ridge.

const LENGTH := 24.0
const WALL := 1.5
const ROAD_WIDTH := 5.0
## How far the dirt road runs out of the mouth, over the levelled ground.
const ROAD_OUT := 24.0
const TRUCK := "res://assets/vehicles/kenney_racing/vehicle-truck-yellow.glb"
const TRUCK_SCALE := 1.9
const ROCK := Color("8a5a44")

@export var driver_name := "Marlo"
@export var driver_tone := Color("2f7f86")

var driver: ShuttleDriver
var _mat: StandardMaterial3D


func _init() -> void:
	radius = 30.0


func terrain_pads() -> Array[Vector4]:
	return []


func spawn_local() -> Vector3:
	return Vector3(0, 0.1, 12.0)


func _build_stage() -> void:
	stage_name = "%s's Shuttle" % driver_name
	blurb = "A road tunnel. The Canyon Shuttle waits here to take you home, for a fare"
	_mat = MapKit.rock_material(ROCK)
	var w := Cave.MOUTH_WIDTH * 0.5
	var h := Cave.MOUTH_HEIGHT
	var t_len := LENGTH + 3.0
	var t_mid := 3.0 - t_len * 0.5
	# Floor, roof and walls, poking 3 m out of the ridge face.
	_slab(Vector3(Cave.MOUTH_WIDTH + WALL * 2, WALL, t_len), Vector3(0, -WALL * 0.5, t_mid))
	_slab(Vector3(Cave.MOUTH_WIDTH + WALL * 2, WALL, t_len), Vector3(0, h + WALL * 0.5, t_mid))
	for sx: float in [-1.0, 1.0]:
		_slab(Vector3(WALL, h, t_len), Vector3(sx * (w + WALL * 0.5), h * 0.5, t_mid))
	# Back wall, with a rockslide piled against it: the old road is closed beyond here.
	_slab(Vector3(Cave.MOUTH_WIDTH + WALL * 2, h + WALL, WALL), Vector3(0, h * 0.5, -LENGTH - WALL * 0.5))
	for i in 7:
		var p := Vector3(rng.randf_range(-w + 1.0, w - 1.0), 0, -LENGTH + 1.5 + rng.randf_range(0.0, 3.0))
		MapKit.prop(self, "Rock_Medium_%d" % (1 + i % 3), p, rng.randf() * TAU,
			Vector3.ONE * rng.randf_range(1.0, 1.9), "hull")
	# The dirt road: out of the tunnel and across the levelled ground.
	var road_len := LENGTH + ROAD_OUT
	var road := MapKit.box(self, Vector3(ROAD_WIDTH, 0.04, road_len), Vector3(0, 0.02, ROAD_OUT * 0.5 - LENGTH * 0.5),
		Color("b98a63"), 0.0, false)
	(road.material_override as StandardMaterial3D).roughness = 1.0
	# Lanterns along the roof so it reads as a lit road tunnel, not a cave.
	for z in [-4.0, -12.0, -20.0]:
		for sx: float in [-1.0, 1.0]:
			_lamp(Vector3(sx * (w - 0.4), h - 0.8, z), Color("ffd9a0"), 1.6, 9.0)
	# Orange timber frame at the mouth.
	for sx: float in [-1.0, 1.0]:
		MapKit.box(self, Vector3(0.5, h + 0.5, 0.5), Vector3(sx * (w + 0.1), (h + 0.5) * 0.5, 2.6), Color("a8714a"), 0.0, true)
	MapKit.box(self, Vector3(Cave.MOUTH_WIDTH + 1.2, 0.5, 0.5), Vector3(0, h + 0.3, 2.6), Color("a8714a"), 0.0, true)
	_shuttle()
	MapKit.flag(self, Vector3(-w - 1.2, 0, 7.0), Color("4fb2a8"), 4.5)


## The Canyon Shuttle, nose out, with the driver standing beside it.
func _shuttle() -> void:
	var packed := load(TRUCK) as PackedScene
	if packed != null:
		var pivot := Node3D.new()
		pivot.name = "Shuttle"
		pivot.position = Vector3(1.9, 0, 4.5)
		pivot.scale = Vector3.ONE * TRUCK_SCALE
		add_child(pivot)
		pivot.add_child(packed.instantiate())
		for side in [-1.0, 1.0]:
			VertexLogo.stick(pivot, Vector3(1.14 * side, 1.4, -0.1) / TRUCK_SCALE, Vector3(side, 0, 0), 0.7 / TRUCK_SCALE)
		if not Engine.is_editor_hint():
			var body := StaticBody3D.new()
			body.add_to_group(Climber.NO_CLIMB)
			var shape := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = Vector3(2.3, 2.4, 5.3)
			shape.shape = bs
			shape.position = Vector3(0, 1.2, 0)
			body.add_child(shape)
			body.position = pivot.position
			add_child(body)
	if Engine.is_editor_hint():
		return
	driver = ShuttleDriver.new()
	driver.name = "Driver"
	driver.driver_name = driver_name
	driver.tone = driver_tone
	driver.position = Vector3(-1.3, 0, 4.0)
	add_child(driver)
	driver.build()
	driver.rotation.y = 0.5


func _slab(size: Vector3, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	mi.material_override = _mat
	mi.position = pos
	add_child(mi)
	if not Engine.is_editor_hint():
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		shape.shape = bs
		body.add_child(shape)
		body.position = pos
		add_child(body)


func _lamp(pos: Vector3, col: Color, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.light_color = col
	light.light_energy = energy
	light.omni_range = reach
	light.position = pos
	add_child(light)
	var bulb := MapKit.box(self, Vector3(0.25, 0.35, 0.25), pos, col, 0.0, false)
	var mat := bulb.material_override as StandardMaterial3D
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.0
