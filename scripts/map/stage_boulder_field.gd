@tool
extends MapStage
## Boulder Field: a jumping route over rock pillars up to Lookout Rock (3.7 m),
## with a riskier side line of longer sprint jumps to a rare loot spot.
## Every step is at most 0.45 m higher than the last (a jump clears about 0.65 m).

## Each pillar: Vector4(x, z, top height, top radius), in walking order.
const MAIN_LINE: Array[Vector4] = [
	Vector4(0.0, 9.0, 0.45, 0.9),
	Vector4(1.6, 7.0, 0.9, 0.8),
	Vector4(3.6, 5.6, 1.3, 0.8),
	Vector4(4.4, 3.4, 1.7, 0.7),
	Vector4(3.4, 1.3, 2.1, 0.8),
	Vector4(0.9, 0.2, 2.1, 0.7),
	Vector4(-1.2, -1.2, 2.5, 0.8),
	Vector4(-2.8, -3.0, 2.9, 0.8),
	Vector4(-2.4, -5.4, 3.3, 0.7),
	Vector4(0.0, -7.6, 3.7, 1.8),  # Lookout Rock
]
## Branches off MAIN_LINE[4]: needs sprint jumps.
const RISKY_LINE: Array[Vector4] = [
	Vector4(6.2, 0.0, 2.1, 0.7),
	Vector4(8.2, -2.2, 2.5, 0.9),  # Risky Rock
]


func _build_stage() -> void:
	for p in MAIN_LINE + RISKY_LINE:
		_pillar(p)
	var lookout: Vector4 = MAIN_LINE[-1]
	MapKit.flag(self, Vector3(lookout.x + 0.9, lookout.z, lookout.y), Color("e4572e"))
	MapKit.loot_spot(self, Vector3(lookout.x - 0.5, lookout.z, lookout.y), 2)
	var risky: Vector4 = RISKY_LINE[-1]
	MapKit.loot_spot(self, Vector3(risky.x, risky.z, risky.y), 3)

	# The field: loose boulders all around, kept clear of the jumping line.
	var placed := 0
	var tries := 0
	while placed < 26 and tries < 400:
		tries += 1
		var a := rng.randf_range(0, TAU)
		var r := rng.randf_range(2.0, radius)
		var pos := Vector3(sin(a) * r, 0, cos(a) * r)
		var sc := rng.randf_range(0.6, 1.7)
		if _near_line(pos, sc * 1.7 + 1.2):
			continue
		MapKit.prop(self, MapKit.ROCKS[rng.randi() % MapKit.ROCKS.size()], pos + Vector3(0, -0.3 * sc, 0),
			rng.randf_range(0, TAU), Vector3(sc, sc * rng.randf_range(0.6, 1.1), sc), "hull")
		placed += 1
	MapKit.scatter(self, rng, MapKit.PEBBLES, 40, Vector3.ZERO, 1, radius, 0.8, 1.8)
	MapKit.scatter(self, rng, ["Grass_Wispy_Short", "Plant_7"], 25, Vector3.ZERO, 2, radius, 0.6, 1.0)
	MapKit.sign(self, stage_name, "Jump the pillars to Lookout Rock", Vector3(-2.2, 0, 11.5), 0.0)


func spawn_local() -> Vector3:
	return Vector3(0, 0.1, 12.5)


## True if pos is within margin of the edge of any pillar.
func _near_line(pos: Vector3, margin: float) -> bool:
	for p in MAIN_LINE + RISKY_LINE:
		if Vector2(pos.x, pos.z).distance_to(Vector2(p.x, p.y)) < p.w + margin:
			return true
	return false


## A faceted rock pillar standing on the floor (sunk 0.5 m so no seam shows).
func _pillar(p: Vector4) -> void:
	var h := p.z + 0.5
	var mi := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = p.w
	m.bottom_radius = p.w * 1.4
	m.height = h
	m.radial_segments = 6
	m.rings = 1
	mi.mesh = m
	mi.material_override = MapKit.rock_material(MapKit.SAND[rng.randi() % MapKit.SAND.size()])
	mi.position = Vector3(p.x, p.z - h * 0.5, p.y)
	mi.rotation.y = rng.randf_range(0, TAU)
	add_child(mi)
	if not Engine.is_editor_hint():
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var cs := CylinderShape3D.new()
		cs.radius = p.w
		cs.height = h
		shape.shape = cs
		body.add_child(shape)
		body.position = mi.position
		add_child(body)
