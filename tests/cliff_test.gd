extends SceneTree
## Headless test of the raised caves and ledge camps: each exists, has a loot spot and a chest
## marker up on its shelf, the shelf is solid ground at the route's top, and the cave is closed
## (a ray from inside the chamber hits rock in every direction). Run:
##   godot --headless --path . --script res://tests/cliff_test.gd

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
		if not (s is RockButte):
			continue
		found += 1
		var n := String(s.stage_name)
		var spots := 0
		for m in s.get_children():
			if m is Marker3D and m.is_in_group("loot_spots"):
				spots += 1
		_check(spots >= 2, "%s has loot spots (%d)" % [n, spots])
		_check(s.face() != null, "%s has its climbing route" % n)
		var space: PhysicsDirectSpaceState3D = s.get_world_3d().direct_space_state
		var shelf: Vector3 = s.shelf_point()
		var q := PhysicsRayQueryParameters3D.create(shelf + Vector3.UP * 1.5, shelf + Vector3.DOWN * 1.5, 1)
		var hit := space.intersect_ray(q)
		_check(not hit.is_empty() and absf(hit["position"].y - (s.global_position.y + s.height)) < 0.3, "%s: the shelf is solid ground at the top of the route" % n)
		if int(s.kind) == RockButte.Kind.CAVE:
			var mouths: Dictionary = main.get_node("Terrain").raised_mouths
			_check(mouths.has(s), "%s has a cave mouth" % n)
			if mouths.has(s):
				var info: Dictionary = mouths[s]
				var pos: Vector3 = info.pos
				var dir: Vector3 = info.dir
				var mid: Vector3 = pos + dir * (float(info.length) + RockButte.CHAMBER_DEPTH * 0.5 + 1.5) + Vector3.UP * 2.0
				var side := dir.cross(Vector3.UP)
				var open := 0
				for d: Vector3 in [side, -side, Vector3.UP, dir]:
					var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(mid, mid + d * 30.0, 1))
					if r.is_empty():
						open += 1
				_check(open == 0, "%s: chamber is closed on every side but the tunnel (%d open)" % [n, open])
	_check(found >= 16, "there are at least 16 cliff stages (%d)" % found)
	var chests := 0
	for m in get_nodes_in_group("container_spots"):
		chests += 1
	_check(chests >= 10, "chest markers placed (%d)" % chests)
	var up := 0
	for c in get_nodes_in_group("loot_containers"):
		if c.has_meta("climb_only"):
			up += 1
	_check(up == chests, "a climb-only container for each marker (%d of %d)" % [up, chests])
	if _failures.is_empty():
		print("CLIFF TEST PASSED")
		quit(0)
	else:
		print("CLIFF TEST FAILED: %d" % _failures.size())
		quit(1)


func _check(ok: bool, what: String) -> void:
	if ok:
		print("  ok: ", what)
	else:
		print("  FAIL: ", what)
		_failures.append(what)
