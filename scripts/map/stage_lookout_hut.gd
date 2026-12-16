@tool
extends MapStage
## Lookout Hut: an old ranger's hut on High Camp, only reachable by climbing.
## The best loot outside the caves, and a view over the whole valley.


func _build_stage() -> void:
	# Hut: floor, three walls, a roof; open side faces +z.
	var wood := Color("9c6a45")
	MapKit.box(self, Vector3(5.0, 0.25, 4.0), Vector3(0, 0.125, -1.0), wood.darkened(0.2))
	MapKit.box(self, Vector3(5.0, 2.6, 0.2), Vector3(0, 1.55, -3.0), wood)
	for sx: float in [-1.0, 1.0]:
		MapKit.box(self, Vector3(0.2, 2.6, 4.0), Vector3(sx * 2.5, 1.55, -1.0), wood)
	var roof := MapKit.box(self, Vector3(5.8, 0.2, 5.0), Vector3(0, 3.0, -0.8), Color("7a4a30"))
	roof.rotation.x = 0.12
	MapKit.box(self, Vector3(1.6, 0.8, 0.8), Vector3(-1.2, 0.65, -2.2), MapKit.WOOD)
	MapKit.loot_spot(self, Vector3(-1.2, 1.05, -2.2), 3)
	NightLight.lantern(self, Vector3(1.6, 0.35, -2.4), 2.2, 9.0)
	MapKit.loot_spot(self, Vector3(1.4, 0.25, -2.0), 2)
	MapKit.loot_spot(self, Vector3(3.8, 0, 2.5), 3)
	MapKit.crash_pad(self, Vector3(-3.0, 0, 3.0), 0.3, 3)
	MapKit.flag(self, Vector3(3.5, 0, -2.5), Color("f2c14e"), 4.0)
	MapKit.scatter(self, rng, ["Pine_1", "Pine_3"], 4, Vector3.ZERO, 7, radius, 0.8, 1.2, "trunk")
	MapKit.scatter(self, rng, MapKit.PEBBLES, 12, Vector3.ZERO, 3, radius, 0.8, 1.4)


func spawn_local() -> Vector3:
	return Vector3(0, 0.1, 7.0)
