@tool
extends MapStage
## Proving Wall: a short test wall with one of each pitch style (see RoutePitches), so
## the new moves can be tried in one go. From the ground up: a plain start, a dyno
## (rest on the jugs, then leap the smooth band), a roof (overhang, pull over the lip onto
## a deep ledge), a slab (leans back, sparse crumbly chips) and a plain finish.
## A ramp on the right walks you back down from the top.

const WIDTH := 8.0
const DEPTH := 14.0
const PLAN: PackedStringArray = ["plain:4", "dyno:6", "plain:3", "roof:5", "slab:6", "plain:5"]
const HEIGHT := 29.0


func _build_stage() -> void:
	var face := ClimbFace.new()
	face.route_name = "Proving Wall"
	face.seed_value = seed_value
	face.grade = 2
	face.width = 4.0
	face.height = HEIGHT
	face.build_rock = true
	face.rock_width = WIDTH
	face.rock_depth = DEPTH
	face.pitch_plan = PLAN
	add_child(face)
	MapKit.flag(self, Vector3(2.5, HEIGHT, -1.5), MapKit.GRADE_COLORS[2])
	MapKit.ramp(self, Vector3(WIDTH * 0.5, HEIGHT, -DEPTH * 0.5), Vector3(WIDTH * 0.5 + HEIGHT / tan(deg_to_rad(35)), 0, -DEPTH * 0.5), 3.0)
	MapKit.scatter(self, rng, MapKit.PEBBLES, 12, Vector3(0, 0, 4), 0.5, 6, 0.8, 1.4)


func spawn_local() -> Vector3:
	return Vector3(0.0, 0.1, 7.0)
