@tool
class_name RouteWall
extends MapStage
## A climbing route up one of the mountain's cliff bands: a buttress of
## sandstone set into the cliff, with holds for its grade and a rest ledge
## every 8 m. Its flat top is level with the plateau above, so you pull up
## and walk on. The terrain flattens itself at the foot and behind the top.

@export var route_name: String = "Route"
@export_range(1, 3) var grade: int = 1
## Height of the climb (the plateau above is this much higher than the foot).
@export_range(4, 80, 0.5) var height: float = 30.0
## Optional pitch styles bottom to top, see RoutePitches (dyno, roof, slab). Empty = plain face.
@export var pitch_plan: PackedStringArray = PackedStringArray()
const WIDTH := 8.0
const DEPTH := 14.0
const LEDGE_EVERY := 8.0


func _init() -> void:
	radius = 8.0


func terrain_pads() -> Array[Vector4]:
	var foot := global_transform * Vector3(0, 0, 4.0)
	var top := global_transform * Vector3(0, 0, -DEPTH - 2.0)
	return [Vector4(foot.x, foot.z, 5.0, global_position.y), Vector4(top.x, top.z, 8.0, global_position.y + height)]


func spawn_local() -> Vector3:
	return Vector3(0, 0.1, 6.0)


func _build_stage() -> void:
	var tint: Color = [Color("f0b88c"), Color("e8946a"), Color("d98256")][grade - 1]
	var styled := not pitch_plan.is_empty()
	if not styled:
		MapKit.block(self, Vector3(WIDTH, height + 1.0, DEPTH), Vector3(0, (height - 1.0) * 0.5, -DEPTH * 0.5), 0.0, tint)
	var face := ClimbFace.new()
	if styled:
		# The face builds its own rock, because roofs and slabs change its shape.
		face.build_rock = true
		face.rock_width = WIDTH
		face.rock_depth = DEPTH
		face.rock_tint = tint
		face.rock_natural = true
		face.pitch_plan = pitch_plan
	face.route_name = route_name
	face.grade = grade
	face.width = 4.0
	face.height = height
	face.seed_value = seed_value
	add_child(face)
	var y := LEDGE_EVERY
	while not styled and y < height - 3.0:
		MapKit.block(self, Vector3(2.4, 0.3, 0.7), Vector3(face.route_x(y), y - 0.15, 0.35), 0.0, tint.darkened(0.2))
		y += LEDGE_EVERY
	MapKit.flag(self, Vector3(2.5, height, face.top_z() - 1.5), MapKit.GRADE_COLORS[grade])
	for sx: float in [-1.0, 1.0]:
		MapKit.prop(self, MapKit.ROCKS[rng.randi() % 3], Vector3(sx * (WIDTH * 0.5 + 1.5), -0.6, 1.0), rng.randf_range(0, TAU), Vector3.ONE * rng.randf_range(1.0, 1.5), "hull")
