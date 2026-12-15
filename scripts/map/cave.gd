@tool
class_name Cave
extends MapStage
## A cave going into the ridge: a tunnel to a big chamber with loot, and a
## climbing route up a shaft in the chamber's back wall to a crystal grotto
## with rare loot. Built from rock slabs in code. WorldTerrain places one at
## each cave mouth and cuts the ridge away in front of it.
##
## Local space: the mouth's floor is the origin, -z goes into the ridge.

const MOUTH_WIDTH := 8.0
const MOUTH_HEIGHT := 7.0
const TUNNEL_LENGTH := 32.0
## The chamber: x half width, height, depth (it starts where the tunnel ends).
const CHAMBER := Vector3(13.0, 14.0, 26.0)
## The shaft rises from the chamber's ceiling in the back-left corner.
const SHAFT_X := Vector2(-13.0, -5.0)
const SHAFT_TOP := 39.0
## The grotto behind the top of the shaft.
const GROTTO := Vector3(12.0, 8.0, 12.0)
const WALL := 1.5
const DARK := Color("8a5a44")

@export var cave_name: String = "Cave"

var _mat: StandardMaterial3D


func _init() -> void:
	radius = 45.0


func terrain_pads() -> Array[Vector4]:
	return []


func spawn_local() -> Vector3:
	return Vector3(0, 0.1, 12.0)


## The climbing route up the shaft.
func shaft_face() -> ClimbFace:
	return get_node_or_null("ShaftRoute") as ClimbFace


func _build_stage() -> void:
	stage_name = cave_name
	blurb = "Explore the cave. Climb the shaft at the back for the grotto"
	_mat = MapKit.rock_material(DARK)
	var back := -TUNNEL_LENGTH  # where the tunnel meets the chamber
	var deep := back - CHAMBER.z  # chamber's back wall
	var w := MOUTH_WIDTH * 0.5
	var h := MOUTH_HEIGHT

	# Tunnel: floor, walls and roof, poking 3 m out of the ridge face.
	var t_len := TUNNEL_LENGTH + 3.0
	var t_mid := 3.0 - t_len * 0.5
	_slab(Vector3(MOUTH_WIDTH + WALL * 2, WALL, t_len), Vector3(0, -WALL * 0.5, t_mid))
	_slab(Vector3(MOUTH_WIDTH + WALL * 2, WALL, t_len), Vector3(0, h + WALL * 0.5, t_mid))
	for sx: float in [-1.0, 1.0]:
		_slab(Vector3(WALL, h, t_len), Vector3(sx * (w + WALL * 0.5), h * 0.5, t_mid))

	# Chamber, with a doorway in its front wall for the tunnel.
	var c_mid := back - CHAMBER.z * 0.5
	var cw := CHAMBER.x
	var ch := CHAMBER.y
	_slab(Vector3(cw * 2 + WALL * 2, WALL, CHAMBER.z + WALL * 2), Vector3(0, -WALL * 0.5, c_mid))
	for sx: float in [-1.0, 1.0]:
		_slab(Vector3(WALL, ch, CHAMBER.z + WALL * 2), Vector3(sx * (cw + WALL * 0.5), ch * 0.5, c_mid))
	# Front wall either side of the doorway, and above it.
	var side_w := cw - w
	for sx: float in [-1.0, 1.0]:
		_slab(Vector3(side_w, ch, WALL), Vector3(sx * (w + side_w * 0.5), ch * 0.5, back + WALL * 0.5))
	_slab(Vector3(MOUTH_WIDTH, ch - h, WALL), Vector3(0, h + (ch - h) * 0.5, back + WALL * 0.5))
	# Back wall: the climbing wall. Full height up to the grotto on the shaft side.
	_slab(Vector3(cw * 2, ch, WALL), Vector3(0, ch * 0.5, deep - WALL * 0.5))
	# Roof, with the shaft's hole in the back-left corner.
	var shaft_w := SHAFT_X.y - SHAFT_X.x
	var shaft_d := 6.0
	_slab(Vector3(cw * 2 - shaft_w, WALL, CHAMBER.z), Vector3((SHAFT_X.y + cw) * 0.5, ch + WALL * 0.5, c_mid))
	_slab(Vector3(shaft_w, WALL, CHAMBER.z - shaft_d), Vector3((SHAFT_X.x + SHAFT_X.y) * 0.5, ch + WALL * 0.5, c_mid + shaft_d * 0.5))

	# Shaft: four walls from the chamber roof up to the grotto floor.
	var s_mid_x := (SHAFT_X.x + SHAFT_X.y) * 0.5
	var s_h := SHAFT_TOP - ch
	var s_y := ch + s_h * 0.5
	_slab(Vector3(shaft_w + WALL * 2, s_h, WALL), Vector3(s_mid_x, s_y, deep + shaft_d + WALL * 0.5))  # front
	_slab(Vector3(shaft_w + WALL * 2, s_h, WALL), Vector3(s_mid_x, s_y, deep - WALL * 0.5))  # back (route)
	for sx: float in [SHAFT_X.x - WALL * 0.5, SHAFT_X.y + WALL * 0.5]:
		_slab(Vector3(WALL, s_h + GROTTO.y, shaft_d), Vector3(sx, ch + (s_h + GROTTO.y) * 0.5, deep + shaft_d * 0.5))

	# Grotto behind the top of the shaft: you pull up onto its floor.
	var g_mid := Vector3(s_mid_x, SHAFT_TOP, deep - GROTTO.z * 0.5)
	# The floor stops flush with the route's wall so its lip doesn't overhang the climb.
	_slab(Vector3(GROTTO.x + WALL * 2, WALL, GROTTO.z + WALL), g_mid + Vector3(0, -WALL * 0.5, -WALL * 0.5))
	_slab(Vector3(GROTTO.x + WALL * 2, WALL, GROTTO.z + shaft_d + WALL * 2), g_mid + Vector3(0, GROTTO.y + WALL * 0.5, shaft_d * 0.5))
	_slab(Vector3(GROTTO.x + WALL * 2, GROTTO.y, WALL), g_mid + Vector3(0, GROTTO.y * 0.5, -GROTTO.z * 0.5 - WALL * 0.5))
	for sx: float in [-1.0, 1.0]:
		_slab(Vector3(WALL, GROTTO.y, GROTTO.z), g_mid + Vector3(sx * (GROTTO.x * 0.5 + WALL * 0.5), GROTTO.y * 0.5, 0))
	# Shaft front wall continues up to the grotto roof.
	_slab(Vector3(shaft_w + WALL * 2, GROTTO.y, WALL), Vector3(s_mid_x, SHAFT_TOP + GROTTO.y * 0.5, deep + shaft_d + WALL * 0.5))

	# The route: up the chamber's back wall and on up the shaft.
	var face := ClimbFace.new()
	face.name = "ShaftRoute"
	face.route_name = cave_name + " Shaft"
	face.grade = 2
	face.width = shaft_w - 2.0
	face.height = SHAFT_TOP
	face.seed_value = seed_value
	face.position = Vector3(s_mid_x, 0, deep)
	add_child(face)
	var ledge_y := RouteWall.LEDGE_EVERY
	while ledge_y < SHAFT_TOP - 3.0:
		var y := ledge_y
		ledge_y += RouteWall.LEDGE_EVERY
		MapKit.block(self, Vector3(2.4, 0.3, 0.7), Vector3(s_mid_x + face.route_x(y), y - 0.15, deep + 0.35), 0.0, DARK)

	# Light: lanterns down the tunnel, a fire in the chamber, glowing crystals.
	for z: float in [-8.0, -22.0]:
		_lamp(Vector3(w - 0.4, 3.0, z), Color("ffb060"), 1.2, 9.0)
	_lamp(Vector3(4.0, 2.0, c_mid), Color("ff8a3a"), 2.5, 18.0)
	_crystals(Vector3(s_mid_x, SHAFT_TOP, deep - GROTTO.z * 0.5))
	_lamp(Vector3(s_mid_x, 8.0, deep + 3.0), Color("80c0ff"), 1.0, 14.0)

	# Loot: two good finds in the chamber, a rare one in the grotto.
	MapKit.loot_spot(self, Vector3(8.0, 0, c_mid - 6.0), 2)
	MapKit.loot_spot(self, Vector3(9.0, 0, back - 3.0), 1)
	MapKit.loot_spot(self, Vector3(s_mid_x + 2.0, SHAFT_TOP, deep - GROTTO.z * 0.6), 3)

	# Rubble on the floors.
	for i in 10:
		var p := Vector3(rng.randf_range(-cw + 1.5, cw - 1.5), 0, rng.randf_range(deep + 2.0, back - 1.5))
		if p.x < SHAFT_X.y + 1.0 and p.z < deep + 4.0:
			continue  # keep the foot of the route clear
		MapKit.prop(self, MapKit.PEBBLES[rng.randi() % MapKit.PEBBLES.size()], p, rng.randf_range(0, TAU), Vector3.ONE * rng.randf_range(1.5, 3.0))
	# Big rocks framing the mouth.
	for sx: float in [-1.0, 1.0]:
		MapKit.prop(self, MapKit.ROCKS[rng.randi() % 3], Vector3(sx * (w + 3.5), -0.5, 2.0), rng.randf_range(0, TAU), Vector3(2.4, 3.0, 2.4), "hull")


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


func _crystals(center: Vector3) -> void:
	var col := Color("7fd8ff")
	for i in 9:
		var p := center + Vector3(rng.randf_range(-5.0, 5.0), 0, rng.randf_range(-5.0, 4.0))
		var c := MeshInstance3D.new()
		var prism := PrismMesh.new()
		var s := rng.randf_range(0.3, 0.9)
		prism.size = Vector3(s, s * 2.5, s)
		c.mesh = prism
		var mat := MapKit.flat(col)
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 1.5
		c.material_override = mat
		c.position = p + Vector3(0, s * 1.2, 0)
		c.rotation = Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(0, TAU), rng.randf_range(-0.4, 0.4))
		add_child(c)
	var light := OmniLight3D.new()
	light.light_color = col
	light.light_energy = 2.0
	light.omni_range = 12.0
	light.position = center + Vector3(0, 3.0, 0)
	add_child(light)
