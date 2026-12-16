@tool
extends MapStage
## Red Spire: the medium wall. A stepped, free-standing 17 m spire. A ramp at the
## back reaches the 6 m shoulder; the last 11 m to the top are climbing only.
## Two small rest ledges on the route (5.5 m and 11.5 m).

const TIERS: Array[Vector3] = [  # width, top height, depth
	Vector3(9.0, 6.0, 9.0),
	Vector3(5.0, 12.0, 5.0),
	Vector3(3.4, 17.0, 3.6),
]
const TINTS: Array[Color] = [Color("f0a27a"), Color("e8946a"), Color("f5b98a")]


func _build_stage() -> void:
	var bottom := -0.5
	for i in TIERS.size():
		var t := TIERS[i]
		MapKit.block(self, Vector3(t.x, t.y - bottom, t.z), Vector3(0, (t.y + bottom) * 0.5, -t.z * 0.5), 0.0, TINTS[i])
		bottom = t.y - 0.5
	var top_y := TIERS[-1].y
	var face := ClimbFace.new()
	face.route_name = "Red Spire"
	face.seed_value = seed_value
	face.grade = 2
	face.width = 3.0
	face.height = top_y
	add_child(face)

	# Rest ledges a third and two thirds of the way up.
	for y: float in [5.5, 11.5]:
		MapKit.block(self, Vector3(2.4, 0.3, 0.7), Vector3(face.route_x(y), y - 0.15, 0.35), 0.0, TINTS[1])
		# A lantern on each ledge: a light to climb toward at night.
		NightLight.lantern(self, Vector3(face.route_x(y) + 0.9, y, 0.35), 1.8, 8.0)

	# Ramp at the back up to the shoulder.
	var base := TIERS[0]
	MapKit.ramp(self, Vector3(base.x * 0.5, base.y, -base.z + 1.5), Vector3(base.x * 0.5 + base.y / tan(deg_to_rad(35)), 0, -base.z + 1.5), 2.5)

	# Jagged sides: big MegaKit rocks leaning on the tiers, away from the front.
	for i in 6:
		var side := -1.0 if i % 2 == 0 else 1.0
		var t := TIERS[mini(i / 2, TIERS.size() - 1)]
		var y := 0.0 if i < 2 else TIERS[i / 2 - 1].y - 0.6
		var sc := rng.randf_range(1.0, 1.6)
		if side > 0 and i < 2:
			continue  # keep the ramp's foot clear
		MapKit.prop(self, MapKit.ROCKS[rng.randi() % 3], Vector3(side * (t.x * 0.5 + 0.6), y - 0.3, -t.z * 0.6),
			rng.randf_range(0, TAU), Vector3(sc, sc * 1.5, sc), "hull")

	MapKit.flag(self, Vector3(0.6, top_y, -1.8), MapKit.GRADE_COLORS[2])
	MapKit.loot_spot(self, Vector3(-0.8, top_y, -2.2), 3)
	MapKit.loot_spot(self, Vector3(-3.2, base.y, -7.0), 2)  # on the shoulder
	MapKit.scatter(self, rng, MapKit.PEBBLES, 20, Vector3(0, 0, 4), 1, 7, 0.8, 1.6)
	MapKit.scatter(self, rng, ["DeadTree_2", "DeadTree_3"], 2, Vector3(0, 0, 3), 6, 8, 0.5, 0.7, "trunk")


func spawn_local() -> Vector3:
	return Vector3(0.0, 0.1, 7.0)  # lined up with the route
