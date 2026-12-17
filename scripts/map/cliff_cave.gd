@tool
class_name CliffCave
extends MapStage
## A raised cave (or a ledge camp) in a big cliff: a buttress of sandstone climbs from the
## ground to a shelf, and the cave opens in the wall behind it. You have to climb to get in.
## Set into the ridge or a terrace cliff, the way a RouteWall is, so the rock behind it is
## the mountain itself. The stage's origin is the foot of the route; -z goes into the cliff.
##
## kind CAVE: a doorway from the shelf into a chamber with loot (a chest and finds),
## lit by a lantern. kind PERCH: no cave, a sheltered ledge with an old bivouac, a
## chest and a view. Both are closed on every side except the shelf's open edge.

enum Kind { CAVE, PERCH }

@export var cave_name: String = "Ledge Cave"
@export var kind: Kind = Kind.CAVE
@export_range(1, 3) var grade: int = 2
## Height of the shelf above the foot (the climb).
@export_range(8, 60, 0.5) var height: float = 20.0
## Pitch styles bottom to top (see RoutePitches). Empty = a plain face.
@export var pitch_plan: PackedStringArray = PackedStringArray()
## How good the loot is (1 common .. 3 rare).
@export_range(1, 3) var loot_tier: int = 2
## The standing room in front of the cave wall. Set it so the cliff behind reaches the shelf's
## height at the back of it (tools/place_probe.gd prints the number), or the wall floats.
@export_range(4, 12, 0.5) var shelf_depth: float = 6.0

const WIDTH := 16.0
const DEPTH := 30.0
const WALL := 1.5
## The chamber inside: half width, depth and height.
const CHAMBER_HALF := 5.5
const CHAMBER_DEPTH := 12.0
const CHAMBER_HEIGHT := 5.2
const DOOR_HALF := 2.3
const DOOR_HEIGHT := 4.2

var _tint := Color("e8946a")
## Local z of the front of the cave wall: shelf_depth back, or further if the route's top
## recedes (a slab), so there is always about 5 m of standing room on the shelf.
var _front_z := -6.0


func _init() -> void:
	radius = 9.0


## Only the foot is levelled: the rest is the cliff itself.
func terrain_pads() -> Array[Vector4]:
	var foot := global_transform * Vector3(0, 0, 5.0)
	return [Vector4(foot.x, foot.z, 6.0, global_position.y)]


func spawn_local() -> Vector3:
	return Vector3(0, 0.1, 6.0)


## The route up to the shelf.
func face() -> ClimbFace:
	return get_node_or_null("Route") as ClimbFace


## Where you stand on the shelf (world space).
func shelf_point() -> Vector3:
	return global_transform * Vector3(0, height + 0.1, (_front_z + _top_z()) * 0.5)


## Where the route's top edge is (local z): 0 unless the last pitch leans.
func _top_z() -> float:
	var f := face()
	return f.top_z() if f != null else 0.0


## Local z of the front of the cave wall.
func front_z() -> float:
	return _front_z


func _build_stage() -> void:
	stage_name = cave_name
	blurb = "%s, %d m up" % [MapKit.GRADE_NAMES[grade], roundi(height)]
	_tint = [Color("f0b88c"), Color("e8946a"), Color("d98256")][grade - 1]
	var plan := pitch_plan
	if plan.is_empty():
		plan = PackedStringArray(["plain:%s" % String.num(height, 1)])
	var route := ClimbFace.new()
	route.name = "Route"
	route.build_rock = true
	route.rock_width = WIDTH
	route.rock_depth = DEPTH
	route.rock_tint = _tint
	route.pitch_plan = plan
	route.route_name = cave_name
	route.grade = grade
	route.width = 4.0
	route.height = height
	route.seed_value = seed_value
	add_child(route)
	_front_z = minf(-shelf_depth, route.top_z() - 5.5)
	if kind == Kind.CAVE:
		_build_cave()
	else:
		_build_perch()
	# Stepped wings either side, so the buttress is not one flat slab.
	for side in 2:
		var sx := -1.0 if side == 0 else 1.0
		var wing_h := height * (0.52 if side == 0 else 0.3)
		var wing_w := 5.0 if side == 0 else 4.2
		MapKit.block(self, Vector3(wing_w, wing_h + 1.0, 9.0), Vector3(sx * (WIDTH * 0.5 + wing_w * 0.5 - 0.3), wing_h * 0.5 - 0.5, -3.5), 0.0, _tint.darkened(0.1 + 0.05 * side))
	# Boulders at the foot, set into the ground.
	for sx: float in [-1.0, 1.0]:
		MapKit.prop(self, MapKit.ROCKS[rng.randi() % 3], Vector3(sx * (WIDTH * 0.5 + 6.0), -0.6, 2.5), rng.randf_range(0, TAU), Vector3.ONE * rng.randf_range(1.2, 1.8), "hull")


func _slab(size: Vector3, pos: Vector3) -> void:
	MapKit.block(self, size, pos, 0.0, _tint.darkened(0.12))


## The cave: front wall with a doorway, two side walls, a back wall and a roof, all on top
## of the buttress (whose top is the shelf and the chamber floor).
func _build_cave() -> void:
	var z0 := _front_z  # the front of the front wall
	var hw := CHAMBER_HALF
	var ch := CHAMBER_HEIGHT
	var cd := CHAMBER_DEPTH
	var y := height
	var outer := hw + WALL
	# Front wall either side of the doorway, and above it.
	var side_w := outer - DOOR_HALF
	for sx: float in [-1.0, 1.0]:
		_slab(Vector3(side_w, ch, WALL), Vector3(sx * (DOOR_HALF + side_w * 0.5), y + ch * 0.5, z0 - WALL * 0.5))
	_slab(Vector3(DOOR_HALF * 2.0, ch - DOOR_HEIGHT, WALL), Vector3(0, y + DOOR_HEIGHT + (ch - DOOR_HEIGHT) * 0.5, z0 - WALL * 0.5))
	# The chamber's side walls, back wall and roof.
	var z_mid := z0 - WALL - cd * 0.5
	for sx: float in [-1.0, 1.0]:
		_slab(Vector3(WALL, ch, cd + WALL), Vector3(sx * (hw + WALL * 0.5), y + ch * 0.5, z_mid - WALL * 0.25))
	_slab(Vector3(hw * 2.0 + WALL * 2.0, ch, WALL), Vector3(0, y + ch * 0.5, z0 - WALL - cd - WALL * 0.5))
	_slab(Vector3(hw * 2.0 + WALL * 2.0, WALL, cd + WALL * 2.0), Vector3(0, y + ch + WALL * 0.5, z_mid - WALL * 0.5))
	# Lamps: one by the door, one deep inside, and a lantern on the shelf.
	NightLight.lantern(self, Vector3(DOOR_HALF + 1.2, y + 0.0, z0 + 1.6), 1.6, 8.0)
	NightLight.lantern(self, Vector3(-hw + 1.0, y + 0.0, z0 - WALL - cd + 1.2), 2.0, 12.0)
	# The finds: two in the chamber, a chest at the back, one on the shelf.
	MapKit.loot_spot(self, Vector3(hw - 1.4, y, z0 - WALL - 3.0), loot_tier)
	MapKit.loot_spot(self, Vector3(-hw + 1.6, y, z_mid), maxi(1, loot_tier - 1))
	MapKit.container_spot(self, Vector3(0.0, y, z0 - WALL - cd + 1.6), 0, loot_tier)
	MapKit.loot_spot(self, Vector3(-WIDTH * 0.5 + 2.0, y, _top_z() - 1.8), 1)
	_shelf_dressing(y)


## A sheltered ledge: a rock back wall with two short wings, an old bivouac and a chest.
func _build_perch() -> void:
	var y := height
	var z0 := _front_z
	var wall_h := 7.0
	_slab(Vector3(WIDTH - 2.0, wall_h, WALL), Vector3(0, y + wall_h * 0.5, z0 - WALL * 0.5))
	for sx: float in [-1.0, 1.0]:
		_slab(Vector3(WALL, 3.2, 4.0), Vector3(sx * (WIDTH * 0.5 - 1.75), y + 1.6, z0 + 2.0))
	MapKit.tent(self, Vector3(-3.0, y, z0 + 2.4), 0.2, MapKit.CANVAS[rng.randi() % MapKit.CANVAS.size()], 2.4)
	NightLight.lantern(self, Vector3(0.6, y, z0 + 1.0), 1.8, 10.0)
	MapKit.container_spot(self, Vector3(4.0, y, z0 + 1.8), 0, loot_tier)
	MapKit.loot_spot(self, Vector3(1.5, y, z0 + 3.4), loot_tier)
	MapKit.loot_spot(self, Vector3(-WIDTH * 0.5 + 2.0, y, _top_z() - 1.8), 1)
	_shelf_dressing(y)


## A flag on the shelf (so you can see it from the valley) and a few stones on it.
func _shelf_dressing(y: float) -> void:
	MapKit.flag(self, Vector3(WIDTH * 0.5 - 1.0, y, _top_z() - 1.2), MapKit.GRADE_COLORS[grade], 3.2)
	for i in 4:
		MapKit.prop(self, MapKit.PEBBLES[rng.randi() % MapKit.PEBBLES.size()],
				Vector3(rng.randf_range(-WIDTH * 0.5 + 1.0, WIDTH * 0.5 - 1.0), y, rng.randf_range(_front_z + 0.8, _top_z() - 0.8)),
				rng.randf_range(0, TAU), Vector3.ONE * rng.randf_range(1.5, 2.6))
