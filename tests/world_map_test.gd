extends SceneTree
## Headless test for the world map (M), visiting and map pins. Run from the project folder:
##   godot --headless --path . --script res://tests/world_map_test.gd
## Uses its own map file, so it never touches your saved map.

var _failures: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var md: Node = root.get_node("MapData")
	md.path = "user://test_map.cfg"
	md.reset()
	root.get_node("Inventory").set("profile_path", "user://test_profile.cfg")
	root.get_node("Inventory").call("reset_profile")

	# Pins: add, cap, save and load.
	for i in 8:
		md.add_marker(Vector3(i * 10.0, 0, -50))
	_check(md.markers.size() == md.MAX_MARKERS, "pins cap at %d" % md.MAX_MARKERS)
	_check(md.markers[0].pos.x == 20.0, "the oldest pins go first")
	_check(md.marker_near(41.0, -49.0, 5.0) == 2, "marker_near finds the pin")
	md.remove_marker(2)
	_check(md.markers.size() == md.MAX_MARKERS - 1, "remove a pin")
	md.visit("Red Spire")
	md.load_map()
	_check(md.markers.size() == md.MAX_MARKERS - 1 and md.is_visited("Red Spire"), "pins and visits saved")
	md.reset()

	# In the real world.
	var scene: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 5:
		await process_frame
	var map := scene.get_node_or_null("WorldMap")
	_check(map != null, "main scene has a world map")
	if map == null:
		_finish()
		return
	_check(map.places().size() >= 8, "map knows the places (%d)" % map.places().size())
	var known := 0
	for pl: Dictionary in map.places():
		if map.is_known(pl):
			known += 1
	_check(known == 1, "a new player only sees the extraction (%d known)" % known)

	# Walking up to a place visits it.
	var stages: Node = scene.get_node("MapStages")
	var slab: Node3D = stages.stage_named("Practice Slab")
	var player: Node3D = scene.get_node("Player")
	player.call("teleport", slab.call("spawn_point"))
	for i in 3:
		await physics_frame
	map.check_visits()
	_check(md.is_visited("Practice Slab"), "visiting the Practice Slab marks it found")
	_check(not md.is_visited("Red Spire"), "far places stay hidden")

	# Opening the map paints it, then a click drops a pin.
	var ev := InputEventAction.new()
	ev.action = &"world_map"
	ev.pressed = true
	Input.parse_input_event(ev)
	await process_frame
	await process_frame
	_check(map.is_open, "M opens the map")
	_check(map._texture != null, "map texture painted")
	if map._image != null:
		var mid: Color = map._image.get_pixel(250, 250)
		_check(mid.a > 0.9 and mid.r > 0.2, "map image has colour")
	map.place_pin(Vector2(100, -300))
	_check(md.markers.size() == 1, "click drops a pin")
	_check(absf(md.markers[0].pos.y - scene.get_node("Terrain").height_at(100, -300)) < 0.01, "pin sits on the ground")
	map.remove_pin_near(Vector2(103, -301), 10.0)
	_check(md.markers.is_empty(), "right-click removes the pin")
	map.toggle()
	_check(not map.is_open, "map closes")
	_check(InputMap.has_action(&"world_map"), "world_map action registered")
	md.reset()
	_finish()


func _finish() -> void:
	if _failures.is_empty():
		print("WORLD MAP TEST PASSED")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)
		printerr("  x ", what)
	else:
		print("  ok ", what)
