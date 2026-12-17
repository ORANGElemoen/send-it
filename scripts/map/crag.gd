@tool
class_name Crag
extends MapStage
## A free-standing sandstone crag out in the valley: a closed block of rock (every side is rock)
## with a climbing route up its front to a flat summit. On top: a flag, a chest only a climber
## can reach, and a find or two. Something worth walking to across the empty valley.
## Origin at the foot of the route, +z out, the rock behind.

@export var crag_name: String = "Crag"
@export_range(1, 3) var grade: int = 1
@export_range(8, 40, 0.5) var height: float = 16.0
## Pitch styles bottom to top (see RoutePitches). Empty = a plain face.
@export var pitch_plan: PackedStringArray = PackedStringArray()
@export_range(1, 3) var loot_tier: int = 1

const WIDTH := 11.0
const DEPTH := 11.0


func _init() -> void:
	radius = 9.0


func terrain_pads() -> Array[Vector4]:
	var foot := global_transform * Vector3(0, 0, 4.0)
	return [Vector4(foot.x, foot.z, 5.5, global_position.y)]


func spawn_local() -> Vector3:
	return Vector3(0, 0.1, 6.0)


func face() -> ClimbFace:
	return get_node_or_null("Route") as ClimbFace


func summit_point() -> Vector3:
	return global_transform * Vector3(0, height + 0.1, -DEPTH * 0.5)


func _build_stage() -> void:
	stage_name = crag_name
	blurb = "%s, %d m up" % [MapKit.GRADE_NAMES[grade], roundi(height)]
	var tint: Color = [Color("f0b88c"), Color("e8946a"), Color("d98256")][grade - 1]
	var plan := pitch_plan
	if plan.is_empty():
		plan = PackedStringArray(["plain:%s" % String.num(height, 1)])
	var route := ClimbFace.new()
	route.name = "Route"
	route.build_rock = true
	route.rock_width = WIDTH
	route.rock_depth = DEPTH
	route.rock_tint = tint
	route.pitch_plan = plan
	route.route_name = crag_name
	route.grade = grade
	route.width = 4.0
	route.height = height
	route.seed_value = seed_value
	add_child(route)
	var tz := route.top_z()
	# Summit: finds, a chest and a flag.
	MapKit.flag(self, Vector3(WIDTH * 0.5 - 1.2, height, tz - 1.6), MapKit.GRADE_COLORS[grade], 3.2)
	MapKit.container_spot(self, Vector3(-WIDTH * 0.5 + 2.0, height, (tz - DEPTH) * 0.5), 0, loot_tier)
	MapKit.loot_spot(self, Vector3(1.0, height, (tz - DEPTH) * 0.5 + 1.0), loot_tier)
	MapKit.loot_spot(self, Vector3(WIDTH * 0.5 - 2.0, height, (tz - DEPTH) * 0.5 - 1.5), maxi(1, loot_tier - 1))
	# Stepped blocks and boulders at the foot, so it is not a bare box.
	for side in 2:
		var sx := -1.0 if side == 0 else 1.0
		var step_h := height * (0.4 if side == 0 else 0.22)
		MapKit.block(self, Vector3(4.2, step_h + 1.0, 8.0), Vector3(sx * (WIDTH * 0.5 + 1.8), step_h * 0.5 - 0.5, -3.0), 0.0, tint.darkened(0.1))
		MapKit.prop(self, MapKit.ROCKS[rng.randi() % 3], Vector3(sx * (WIDTH * 0.5 + 5.0), -0.6, 2.0), rng.randf_range(0, TAU), Vector3.ONE * rng.randf_range(1.2, 1.8), "hull")
