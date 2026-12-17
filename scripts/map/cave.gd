@tool
class_name Cave
extends MapStage
## A cave going into the ridge: a tunnel to a big chamber with loot, and a
## climbing route up a shaft in the chamber's back wall to a crystal grotto
## with rare loot. Built from rock slabs in code. WorldTerrain places one at
## each cave mouth and cuts the ridge away in front of it.
##
## Local space: the mouth's floor is the origin, -z goes into the ridge.

## Metres between rest ledges on the dark pitch (the shafts use RouteWall.LEDGE_EVERY).
const DARK_LEDGE_EVERY := 6.0
## How far the tunnel box pokes out of the ridge face. Small, so the mouth does not read as a
## block stuck onto the cliff.
const PROTRUDE := 0.6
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
## The dark pitch: a ramp from a hole in the chamber floor (RAMP_X wide, from
## RAMP_Z.x down to RAMP_Z.y) into a pitch-black hall under the tunnel, with a
## climbing route up its far wall to an alcove. You need a headlamp down there.
const RAMP_X := Vector2(5.0, 11.0)
const RAMP_Z := Vector2(-56.0, -11.0)
const RAMP_HEADROOM := 5.0
const DARK_FLOOR := -26.0
const DARK_CEIL := -3.0
const HALL_X := 13.0
const HALL_Z := 15.0  # the route's wall; the hall runs from RAMP_Z.y to here
const ROUTE_TOP := -9.0
const ALCOVE := Vector2(12.0, 10.0)  # width, depth
const DARK := Color("8a5a44")

@export var cave_name: String = "Cave"

var _mat: StandardMaterial3D


func _init() -> void:
	radius = 45.0


func terrain_pads() -> Array[Vector4]:
	return []


func spawn_local() -> Vector3:
	return Vector3(0, 0.1, 12.0)


## The cave sits inside the ridge: pebbles and grass scattered round it would hang in
## the rock or over the mouth. It lays its own rubble on its floors instead.
func _dress_ground() -> void:
	pass


## True inside this cave's dark pitch (the ramp below the chamber and the hall).
func is_underground(world_pos: Vector3) -> bool:
	var p := to_local(world_pos)
	return p.y < -1.0 and p.y > DARK_FLOOR - 3.0 and absf(p.x) < HALL_X + 2.0 \
			and p.z > RAMP_Z.x - 2.0 and p.z < HALL_Z + ALCOVE.y + 2.0


## The climbing route up the dark hall's far wall.
func dark_face() -> ClimbFace:
	return get_node_or_null("DarkRoute") as ClimbFace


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
	var t_len := TUNNEL_LENGTH + PROTRUDE
	var t_mid := PROTRUDE - t_len * 0.5
	_slab(Vector3(MOUTH_WIDTH + WALL * 2, WALL, t_len), Vector3(0, -WALL * 0.5, t_mid))
	_slab(Vector3(MOUTH_WIDTH + WALL * 2, WALL, t_len), Vector3(0, h + WALL * 0.5, t_mid))
	for sx: float in [-1.0, 1.0]:
		_slab(Vector3(WALL, h, t_len), Vector3(sx * (w + WALL * 0.5), h * 0.5, t_mid))

	# Chamber, with a doorway in its front wall for the tunnel.
	var c_mid := back - CHAMBER.z * 0.5
	var cw := CHAMBER.x
	var ch := CHAMBER.y
	_floor_with_hole(-cw - WALL, cw + WALL, deep - WALL, back + WALL)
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
	_lamp(Vector3(0.0, 2.0, c_mid), Color("ff8a3a"), 2.5, 18.0)
	_crystals(Vector3(s_mid_x, SHAFT_TOP, deep - GROTTO.z * 0.5))
	_lamp(Vector3(s_mid_x, 8.0, deep + 3.0), Color("80c0ff"), 1.0, 14.0)

	# Loot: two good finds in the chamber, a rare one in the grotto.
	MapKit.loot_spot(self, Vector3(-1.0, 0, c_mid - 6.0), 2)
	MapKit.loot_spot(self, Vector3(9.0, 0, back - 3.0), 1)
	MapKit.loot_spot(self, Vector3(s_mid_x + 2.0, SHAFT_TOP, deep - GROTTO.z * 0.6), 3)

	# Rubble on the floors.
	for i in 10:
		var p := Vector3(rng.randf_range(-cw + 1.5, cw - 1.5), 0, rng.randf_range(deep + 2.0, back - 1.5))
		if p.x < SHAFT_X.y + 1.0 and p.z < deep + 4.0:
			continue  # keep the foot of the route clear
		if p.x > RAMP_X.x - 1.5 and p.x < RAMP_X.y + 1.5 and p.z < _hole_end() + 1.5:
			continue  # and the hole down to the dark pitch
		MapKit.prop(self, MapKit.PEBBLES[rng.randi() % MapKit.PEBBLES.size()], p, rng.randf_range(0, TAU), Vector3.ONE * rng.randf_range(1.5, 3.0))
	# Someone left a headlamp and a battery by the entrance.
	MapKit.item_spot(self, Vector3(-w + 1.2, 0, -4.0), &"headlamp", 1)
	MapKit.item_spot(self, Vector3(-w + 1.2, 0, -6.0), &"battery", 2)
	_build_dark_pitch()

	# Big rocks framing the mouth.
	for sx: float in [-1.0, 1.0]:
		MapKit.prop(self, MapKit.ROCKS[rng.randi() % 3], Vector3(sx * (w + 3.5), -0.5, 2.0), rng.randf_range(0, TAU), Vector3(2.4, 3.0, 2.4), "hull")


## Where the hole in the chamber floor ends: the ramp's roof is under the floor from here.
func _hole_end() -> float:
	var drop_per_m := -DARK_FLOOR / (RAMP_Z.y - RAMP_Z.x)
	return RAMP_Z.x + (RAMP_HEADROOM + WALL) / drop_per_m


## The chamber floor, with the hole for the ramp down.
func _floor_with_hole(x0: float, x1: float, z0: float, z1: float) -> void:
	var hz := Vector2(RAMP_Z.x, _hole_end())
	var y := -WALL * 0.5
	_slab_box(Vector3(x0, y, z0), Vector3(RAMP_X.x, y, z1))  # left of the hole
	_slab_box(Vector3(RAMP_X.y, y, z0), Vector3(x1, y, z1))  # right
	_slab_box(Vector3(RAMP_X.x, y, z0), Vector3(RAMP_X.y, y, hz.x))  # behind
	_slab_box(Vector3(RAMP_X.x, y, hz.y), Vector3(RAMP_X.y, y, z1))  # in front


## A floor slab between two corners (x, z), WALL thick, centred on y.
func _slab_box(a: Vector3, b: Vector3) -> void:
	if b.x - a.x < 0.01 or b.z - a.z < 0.01:
		return
	_slab(Vector3(b.x - a.x, WALL, b.z - a.z), (a + b) * 0.5)


## The ramp down from the chamber and the dark hall with its climbing route.
func _build_dark_pitch() -> void:
	var rw := RAMP_X.y - RAMP_X.x
	var rx := (RAMP_X.x + RAMP_X.y) * 0.5
	var run := RAMP_Z.y - RAMP_Z.x
	var tilt := atan2(-DARK_FLOOR, run)
	var slope := Basis(Vector3.RIGHT, tilt)
	var length := Vector2(run, DARK_FLOOR).length()
	# Ramp floor: its top runs from (RAMP_Z.x, 0) down to (RAMP_Z.y, DARK_FLOOR).
	var mid := Vector3(rx, DARK_FLOOR * 0.5, (RAMP_Z.x + RAMP_Z.y) * 0.5)
	_slab(Vector3(rw + WALL * 2, WALL, length), mid + slope * Vector3(0, -WALL * 0.5, 0), slope)
	# Its roof, from where it dips under the chamber floor.
	var z0 := _hole_end()
	var roof_len := (RAMP_Z.y - z0) / cos(tilt)
	var roof_mid_z := (z0 + RAMP_Z.y) * 0.5
	var roof_mid := Vector3(rx, _ramp_y(roof_mid_z) + RAMP_HEADROOM, roof_mid_z)
	_slab(Vector3(rw + WALL * 2, WALL, roof_len), roof_mid + slope * Vector3(0, WALL * 0.5, 0), slope)
	# Its side walls, floor to chamber floor.
	for sx: float in [RAMP_X.x - WALL * 0.5, RAMP_X.y + WALL * 0.5]:
		_slab(Vector3(WALL, -DARK_FLOOR + WALL, run), Vector3(sx, (DARK_FLOOR - WALL) * 0.5, (RAMP_Z.x + RAMP_Z.y) * 0.5))

	# The hall.
	var hz0 := RAMP_Z.y
	var hz1 := HALL_Z
	var hall_h := DARK_CEIL - DARK_FLOOR
	var h_mid_y := (DARK_FLOOR + DARK_CEIL) * 0.5
	var h_mid_z := (hz0 + hz1) * 0.5
	var depth := hz1 - hz0
	_slab(Vector3(HALL_X * 2 + WALL * 2, WALL, depth + WALL * 2), Vector3(0, DARK_FLOOR - WALL * 0.5, h_mid_z))
	_slab(Vector3(HALL_X * 2 + WALL * 2, WALL, depth + WALL * 2), Vector3(0, DARK_CEIL + WALL * 0.5, h_mid_z))
	for sx: float in [-1.0, 1.0]:
		_slab(Vector3(WALL, hall_h, depth), Vector3(sx * (HALL_X + WALL * 0.5), h_mid_y, h_mid_z))
	# Back wall (towards the chamber) with the ramp's doorway.
	var door_top := DARK_FLOOR + RAMP_HEADROOM
	var bz := hz0 - WALL * 0.5
	_slab(Vector3(RAMP_X.x + HALL_X, hall_h, WALL), Vector3((RAMP_X.x - HALL_X) * 0.5, h_mid_y, bz))
	_slab(Vector3(HALL_X - RAMP_X.y, hall_h, WALL), Vector3((RAMP_X.y + HALL_X) * 0.5, h_mid_y, bz))
	_slab(Vector3(rw, DARK_CEIL - door_top, WALL), Vector3(rx, (door_top + DARK_CEIL) * 0.5, bz))
	# Far wall: the route, up to the alcove's floor, then either side of the alcove.
	var fz := hz1 + WALL * 0.5
	var route_h := ROUTE_TOP - DARK_FLOOR
	_slab(Vector3(HALL_X * 2, route_h, WALL), Vector3(0, DARK_FLOOR + route_h * 0.5, fz))
	var aw := ALCOVE.x * 0.5
	var upper := DARK_CEIL - ROUTE_TOP
	for sx: float in [-1.0, 1.0]:
		_slab(Vector3(HALL_X - aw, upper, WALL), Vector3(sx * (aw + HALL_X) * 0.5, ROUTE_TOP + upper * 0.5, fz))
	# The alcove: you pull up onto its floor, which stops flush with the route's wall.
	var a_mid_z := hz1 + ALCOVE.y * 0.5
	_slab(Vector3(ALCOVE.x + WALL * 2, WALL, ALCOVE.y + WALL), Vector3(0, ROUTE_TOP - WALL * 0.5, a_mid_z + WALL * 0.5))
	_slab(Vector3(ALCOVE.x + WALL * 2, WALL, ALCOVE.y + WALL), Vector3(0, DARK_CEIL + WALL * 0.5, a_mid_z + WALL * 0.5))
	_slab(Vector3(ALCOVE.x, upper, WALL), Vector3(0, ROUTE_TOP + upper * 0.5, hz1 + ALCOVE.y + WALL * 0.5))
	for sx: float in [-1.0, 1.0]:
		_slab(Vector3(WALL, upper, ALCOVE.y), Vector3(sx * (aw + WALL * 0.5), ROUTE_TOP + upper * 0.5, a_mid_z))

	# The route faces back into the hall (-z).
	var face := ClimbFace.new()
	face.name = "DarkRoute"
	face.route_name = cave_name + " Dark Pitch"
	face.grade = 2
	face.width = 4.0
	face.height = route_h
	face.seed_value = seed_value + 7
	face.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0, DARK_FLOOR, hz1))
	add_child(face)
	# Rest ledges closer together than the shafts': in the dark you can't see the
	# next hold coming, and it's a short pitch with one hard section.
	var ledge_y := DARK_LEDGE_EVERY
	while ledge_y < route_h - 3.0:
		var at := face.transform * Vector3(face.route_x(ledge_y), ledge_y - 0.15, 0.35)
		MapKit.block(self, Vector3(2.4, 0.3, 0.7), at, PI, DARK)
		ledge_y += DARK_LEDGE_EVERY

	# No lamps down here: a few faint crystals, and the loot that makes it worth it.
	for i in 5:
		var p := Vector3(rng.randf_range(-HALL_X + 1.0, HALL_X - 1.0), DARK_FLOOR, rng.randf_range(hz0 + 2.0, hz1 - 3.0))
		if absf(p.x) < 5.0 and p.z > hz1 - 6.0:
			continue  # keep the foot of the route clear
		_crystal(p, 0.4)
	MapKit.loot_spot(self, Vector3(-HALL_X + 2.5, DARK_FLOOR, hz0 + 4.0), 2)
	MapKit.loot_spot(self, Vector3(HALL_X - 2.5, DARK_FLOOR, h_mid_z), 1)
	MapKit.loot_spot(self, Vector3(0, ROUTE_TOP, hz1 + ALCOVE.y * 0.6), 3)
	MapKit.item_spot(self, Vector3(2.0, ROUTE_TOP, hz1 + ALCOVE.y * 0.6), &"battery", 2)
	_crystal(Vector3(-3.0, ROUTE_TOP, hz1 + ALCOVE.y - 1.5), 0.8)


## Height of the ramp's floor at this z.
func _ramp_y(z: float) -> float:
	return DARK_FLOOR * (z - RAMP_Z.x) / (RAMP_Z.y - RAMP_Z.x)


## One glowing crystal cluster with a weak light.
func _crystal(pos: Vector3, energy: float) -> void:
	var col := Color("7fd8ff")
	for i in 3:
		var c := MeshInstance3D.new()
		var prism := PrismMesh.new()
		var s := rng.randf_range(0.25, 0.6)
		prism.size = Vector3(s, s * 2.5, s)
		c.mesh = prism
		var mat := MapKit.flat(col)
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 1.2
		c.material_override = mat
		c.position = pos + Vector3(rng.randf_range(-0.6, 0.6), s * 1.2, rng.randf_range(-0.6, 0.6))
		c.rotation = Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(0, TAU), rng.randf_range(-0.4, 0.4))
		add_child(c)
	var light := OmniLight3D.new()
	light.light_color = col
	light.light_energy = energy
	light.omni_range = 5.0
	light.position = pos + Vector3(0, 1.0, 0)
	add_child(light)


func _slab(size: Vector3, pos: Vector3, rot := Basis.IDENTITY) -> void:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	mi.material_override = _mat
	mi.transform = Transform3D(rot, pos)
	add_child(mi)
	if not Engine.is_editor_hint():
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		shape.shape = bs
		body.add_child(shape)
		body.transform = Transform3D(rot, pos)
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
