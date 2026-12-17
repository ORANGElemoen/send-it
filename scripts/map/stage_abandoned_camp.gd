@tool
extends MapStage
## Abandoned Camp: an abandoned climbers' camp. Tents, a dead campfire, crates
## to hop on, a lookout deck and the most loot spots on the map (all low tier).


func _build_stage() -> void:
	# Campfire: a ring of pebbles around glowing embers.
	for i in 8:
		var a := TAU * i / 8.0
		MapKit.prop(self, MapKit.PEBBLES[i % MapKit.PEBBLES.size()], Vector3(sin(a), 0, cos(a)) * 0.75,
			rng.randf_range(0, TAU), Vector3.ONE * 1.2)
	var embers := MapKit.box(self, Vector3(0.6, 0.12, 0.6), Vector3(0, 0.06, 0), Color("ff7a2e"), 0.4, false)
	var em := embers.material_override as StandardMaterial3D
	em.emission_enabled = true
	em.emission = Color("ff5a1e")
	em.emission_energy_multiplier = 1.5
	var glow := OmniLight3D.new()
	glow.light_color = Color("ff9a4a")
	glow.light_energy = 1.2
	glow.omni_range = 5.0
	glow.position = Vector3(0, 0.5, 0)
	add_child(glow)
	# By day the fire is a faint glow, by night the camp's warm heart.
	glow.light_energy = 2.6
	NightLight.tag(glow, 0.25, 60.0)
	# Lanterns on the tents, so the camp is lit up after dark.
	for lp: Vector3 in [Vector3(-3.6, 0.9, -2.2), Vector3(0.0, 0.9, -4.6), Vector3(3.8, 0.9, -2.6), Vector3(-4.8, 0.9, 2.4)]:
		NightLight.lantern(self, lp)
	# Logs to sit on.
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		MapKit.box(self, Vector3(1.4, 0.3, 0.3), Vector3(sin(a), 0, cos(a)) * 2.0 + Vector3(0, 0.15, 0), MapKit.WOOD, a)

	# Tents in a loose arc, doors to the fire.
	var tents := [Vector3(-5.0, 0, -3.0), Vector3(0.0, 0, -6.0), Vector3(5.5, 0, -3.5), Vector3(-6.5, 0, 3.0)]
	for i in tents.size():
		var p: Vector3 = tents[i]
		var yaw := atan2(p.x, p.z)  # the model's door is on its -Z side
		if MapKit.camp_prop(self, "tent", p, yaw, 0.9, true, MapKit.CANVAS[i % MapKit.CANVAS.size()]) == null:
			MapKit.tent(self, p, yaw + PI, MapKit.CANVAS[i % MapKit.CANVAS.size()])
	# Camp dressing: a cauldron over the fire, chairs, sleeping bags and packs left behind.
	MapKit.camp_prop(self, "Cauldron", Vector3(0, 0, 0), 0.0, 0.5)
	for i in 3:
		var a := TAU * i / 3.0 + 1.2
		MapKit.camp_prop(self, "chair", Vector3(sin(a), 0, cos(a)) * 2.6, a + PI, 0.9)
	MapKit.camp_prop(self, "sleeping_bag", Vector3(-3.4, 0, -1.0), 0.5, 0.6)
	MapKit.camp_prop(self, "sleeping_bag", Vector3(3.0, 0, -1.6), -0.4, 0.6)
	MapKit.camp_prop(self, "backpack", Vector3(-4.2, 0, 0.6), 0.8, 0.45)
	MapKit.camp_prop(self, "backpack", Vector3(2.2, 0, -4.4), -0.3, 0.45)
	MapKit.camp_prop(self, "sign", Vector3(-1.5, 0, 10.0), 0.3, 0.8)

	# Crate stacks: each step is a jump (0.5 m) up to the lookout deck.
	var crates := [Vector3(4.0, 0.25, 3.0), Vector3(5.3, 0.5, 3.6), Vector3(6.6, 0.75, 4.2)]
	for p: Vector3 in crates:
		MapKit.box(self, Vector3(1.0, p.y * 2.0, 1.0), Vector3(p.x, p.y, p.z), Color("b07a4c"), 0.1)
	# Lookout deck on stilts, 2 m up: the top crate (1.5 m) is a 0.5 m hop below its edge.
	var deck := Vector3(8.6, 2.0, 5.2)
	MapKit.box(self, Vector3(3.0, 0.2, 3.0), deck - Vector3(0, 0.1, 0), Color("9c6a45"))
	for sx: float in [-1.3, 1.3]:
		for sz: float in [-1.3, 1.3]:
			MapKit.box(self, Vector3(0.18, 1.9, 0.18), deck + Vector3(sx, -1.05, sz), MapKit.WOOD, 0.0, true, false)
	MapKit.crash_pad(self, deck + Vector3(2.9, -2.0, 0), PI * 0.5, 1)
	# Railing on the far sides so nobody walks off by accident.
	MapKit.box(self, Vector3(3.0, 0.8, 0.08), deck + Vector3(0, 0.4, 1.46), MapKit.WOOD)
	MapKit.box(self, Vector3(0.08, 0.8, 3.0), deck + Vector3(1.46, 0.4, 0), MapKit.WOOD)
	MapKit.flag(self, deck + Vector3(0.8, 0, -0.8), Color("f2c14e"), 2.5)
	MapKit.loot_spot(self, deck + Vector3(-0.6, 0, -0.6), 2)

	# Supply drop: crates and barrels near the tents, all loot spots.
	for p: Vector3 in [Vector3(-3.0, 0, -6.5), Vector3(3.2, 0, -7.0), Vector3(-8.5, 0, -0.5), Vector3(2.5, 0, 6.0)]:
		MapKit.loot_spot(self, p, 1)
	for i in 6:
		var p := Vector3(rng.randf_range(-9, -6), 0, rng.randf_range(-6, -3))
		var s := rng.randf_range(0.5, 0.8)
		MapKit.box(self, Vector3(s, s, s), p + Vector3(0, s * 0.5, 0), Color("b07a4c").darkened(rng.randf_range(0, 0.25)), rng.randf_range(0, 1))

	# Washing line between two poles.
	MapKit.box(self, Vector3(0.1, 2.0, 0.1), Vector3(-2.0, 1.0, 7.0), MapKit.WOOD, 0.0, true, false)
	MapKit.box(self, Vector3(0.1, 2.0, 0.1), Vector3(2.0, 1.0, 7.5), MapKit.WOOD, 0.0, true, false)
	MapKit.box(self, Vector3(4.03, 0.02, 0.02), Vector3(0, 1.9, 7.25), Color("e8dccb"), -0.124, false)
	for i in 4:
		MapKit.box(self, Vector3(0.4, 0.5, 0.02), Vector3(-1.2 + i * 0.8, 1.6, 7.1 + i * 0.1), MapKit.CANVAS[i], -0.124, false)

	# Dressing: dead trees, bushes and grass round the edge, a few big rocks.
	MapKit.scatter(self, rng, ["DeadTree_1", "DeadTree_2", "DeadTree_3"], 5, Vector3.ZERO, 11, 15, 0.5, 0.8, "trunk")
	MapKit.scatter(self, rng, ["Bush_Common", "Plant_1", "Plant_7"], 14, Vector3.ZERO, 9, 15, 0.6, 1.0)
	MapKit.scatter(self, rng, ["Grass_Wispy_Short", "Grass_Wispy_Tall"], 40, Vector3.ZERO, 3, 15, 0.6, 1.2)
	MapKit.scatter(self, rng, MapKit.ROCKS, 4, Vector3.ZERO, 13, 16, 1.2, 2.0, "hull")


func spawn_local() -> Vector3:
	return Vector3(0, 0.1, 13.0)
