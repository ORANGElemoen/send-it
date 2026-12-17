extends SceneTree
## Headless test of the valley crags: each has its route, a loot spot and chest on a solid
## summit, and the rock is closed on every side (rays from beside it hit rock). Run:
##   godot --headless --path . --script res://tests/crag_test.gd

var _failures: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.get_node("Inventory").profile_path = "user://test_profile.cfg"
	root.get_node("MapData").set("path", "user://test_map.cfg")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 240:
		await physics_frame
	var found := 0
	for s in get_nodes_in_group("map_stages"):
		if not (s is Crag):
			continue
		found += 1
		var n := String(s.stage_name)
		_check(s.face() != null, "%s has its route" % n)
		var spots := 0
		for m in s.get_children():
			if m is Marker3D and m.is_in_group("loot_spots"):
				spots += 1
		_check(spots >= 2, "%s has loot on top (%d)" % [n, spots])
		var space: PhysicsDirectSpaceState3D = s.get_world_3d().direct_space_state
		var top: Vector3 = s.summit_point()
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(top + Vector3.UP * 1.5, top + Vector3.DOWN * 1.5, 1))
		_check(not hit.is_empty() and absf(hit["position"].y - (s.global_position.y + s.height)) < 0.3, "%s: the summit is solid" % n)
		# Closed on every side: a ray into the rock from the back, left and right hits it.
		var mid_y: float = s.global_position.y + s.height * 0.5
		var centre: Vector3 = s.global_transform * Vector3(0, s.height * 0.5, -Crag.DEPTH * 0.5)
		var closed := 0
		for d: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.DOWN]:
			var dir: Vector3 = s.global_basis * d
			var from: Vector3 = centre + dir * 20.0
			var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, centre, 1))
			if not r.is_empty():
				closed += 1
		_check(closed == 4, "%s: rock on every side (%d of 4)" % [n, closed])
	_check(found >= 6, "there are 6 crags (%d)" % found)
	if _failures.is_empty():
		print("CRAG TEST PASSED")
		quit(0)
	else:
		print("CRAG TEST FAILED: %d" % _failures.size())
		quit(1)


func _check(ok: bool, what: String) -> void:
	if ok:
		print("  ok: ", what)
	else:
		print("  FAIL: ", what)
		_failures.append(what)
