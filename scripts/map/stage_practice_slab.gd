@tool
extends MapStage
## Practice Slab: the easy wall. 9 m high and wide, with a rest ledge halfway.
## A walking ramp on its right side leads to the flat top, so you can look
## down the route before climbing it.

const HEIGHT := 9.0
const WIDTH := 14.0
const DEPTH := 8.0


func _build_stage() -> void:
	# The rock: front face is the climbing plane z = 0, top is flat.
	MapKit.block(self, Vector3(WIDTH, HEIGHT + 0.5, DEPTH), Vector3(0, (HEIGHT - 0.5) * 0.5, -DEPTH * 0.5), 0.0, MapKit.SAND[0])
	# Darker band near the top, like the canyon strata.
	MapKit.block(self, Vector3(WIDTH + 0.04, 1.2, DEPTH + 0.04), Vector3(0, HEIGHT - 0.6, -DEPTH * 0.5), 0.0, MapKit.SAND[3])
	var face := ClimbFace.new()
	face.route_name = "Warm-up Slab"
	face.seed_value = seed_value
	face.grade = 1
	face.width = 6.0
	face.height = HEIGHT
	face.position = Vector3(0, 0, 0.02)  # on the strata band's surface
	add_child(face)
	# Rest ledge halfway up the route.
	var ledge_x := face.route_x(4.4)
	MapKit.block(self, Vector3(2.4, 0.35, 0.8), Vector3(ledge_x, 4.4, 0.3), 0.0, MapKit.SAND[3])

	# Walking ramp up the right side (about 35 degrees).
	MapKit.ramp(self, Vector3(WIDTH * 0.5, HEIGHT, -DEPTH * 0.5), Vector3(WIDTH * 0.5 + HEIGHT / tan(deg_to_rad(35)), 0, -DEPTH * 0.5), 3.0)

	# On top: flag, loot, a few boulders for a ragged skyline.
	MapKit.flag(self, Vector3(3.0, HEIGHT, -1.5), MapKit.GRADE_COLORS[1])
	MapKit.loot_spot(self, Vector3(-3.0, HEIGHT, -2.0), 2)
	MapKit.loot_spot(self, Vector3(ledge_x + 0.7, 4.575, 0.25), 1)  # on the rest ledge
	for x: float in [-5.5, -1.0, 5.0]:
		MapKit.prop(self, MapKit.ROCKS[rng.randi() % 3], Vector3(x, HEIGHT - 0.4, -DEPTH + 1.5), rng.randf_range(0, TAU), Vector3.ONE * rng.randf_range(1.0, 1.6), "hull")
	# Boulders framing the foot of the wall, clear of the route.
	for x: float in [-6.5, 5.8, -8.5]:
		MapKit.prop(self, MapKit.ROCKS[rng.randi() % 3], Vector3(x, -0.3, 0.8), rng.randf_range(0, TAU), Vector3.ONE * rng.randf_range(0.8, 1.3), "hull")
	MapKit.scatter(self, rng, ["Grass_Wispy_Short", "Grass_Wispy_Tall", "Plant_1"], 20, Vector3(0, 0, 6), 1, 7, 0.6, 1.1)
	MapKit.scatter(self, rng, MapKit.PEBBLES, 15, Vector3(0, 0, 4), 0.5, 6, 0.8, 1.4)


func spawn_local() -> Vector3:
	return Vector3(0.0, 0.1, 7.0)  # lined up with the route
