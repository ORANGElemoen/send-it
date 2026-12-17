extends SceneTree
## Headless piton test: X on a wall hammers in a piton (costs grip and one piton),
## and a slip is caught by the highest piton below you. Run:
##   godot --headless --path . --script res://tests/piton_test.gd

var _failures: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var inv: Node = root.get_node("Inventory")
	inv.profile_path = "user://test_profile.cfg"
	root.get_node("MapData").set("path", "user://test_map.cfg")
	inv.reset_profile()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(20)
	var c: Climber = main.get_node("Climber")
	var player: Player = main.get_node("Player")
	for bot: RivalBot in main.get_node("CombatWorld").bots:
		bot.set_physics_process(false)
	c.tuning.infinite_grip = true
	var reasons: Array[String] = []
	c.piton_failed.connect(func(r: String) -> void: reasons.append(r))
	var caught: Array[Vector3] = []
	c.piton_caught.connect(func(p: Vector3) -> void: caught.append(p))

	# Climb a few metres up the start wall.
	player.global_position = Vector3(0.4, 0.02, 1.5)
	player.velocity = Vector3.ZERO
	player.debug_move = Vector2(0, -1)
	for i in 120 * 6:
		await physics_frame
		if player.climbing and player.global_position.y > 4.0:
			break
	player.debug_move = Vector2.ZERO
	_check(player.climbing and player.global_position.y > 4.0, "up the wall (y %.1f)" % player.global_position.y)

	# No piton in the pack: nothing happens, with a reason.
	while inv.consume_carried(&"pitons"):
		pass
	_check(not c.place_piton() and not reasons.is_empty() and c.pitons.is_empty(), "no pitons: it says so and sets nothing (%s)" % [reasons])

	# With one: it goes in, the count drops, grip is spent.
	inv.add_item(&"pitons", 2)
	c.tuning.infinite_grip = false
	c.grip = 100.0
	var y_placed := player.global_position.y
	_check(c.place_piton(), "a piton goes in")
	_check(inv.carried_count(&"pitons") == 1 and c.grip < 100.0 - c.tuning.piton_grip_cost + 1.0 and c.pitons.size() == 1,
		"it uses a piton and costs grip (%.0f)" % c.grip)
	_check(get_nodes_in_group(&"pitons").size() == 1, "it shows on the wall")

	# X next to it pulls it back out (after the hammering cooldown) and returns the piton.
	await _frames(100)
	var recovered: Array[Vector3] = []
	c.piton_recovered.connect(func(p: Vector3) -> void: recovered.append(p))
	_check(c.place_piton() and not recovered.is_empty() and c.pitons.is_empty() and inv.carried_count(&"pitons") == 2,
		"X next to your piton pulls it back out and returns it (%d pitons)" % inv.carried_count(&"pitons"))
	await physics_frame
	_check(get_nodes_in_group(&"pitons").is_empty() or (get_nodes_in_group(&"pitons")[0] as Node).is_queued_for_deletion(), "the peg leaves the wall")
	c.grip = 100.0
	y_placed = player.global_position.y
	_check(not c.place_piton() and c.pitons.is_empty(), "a double tap right after does nothing")
	await _frames(100)
	_check(c.place_piton() and c.pitons.size() == 1, "and you can set it again")

	# Slip right where you hammered it in (the piton is at your hands, above your chest):
	# it still catches you.
	caught.clear()
	c.tuning.infinite_grip = false
	c.grip = -5.0  # (hanging by a piton rests you a little each tick, so go well under zero)
	for i in 30:
		await physics_frame
		if not caught.is_empty():
			break
	_check(not caught.is_empty() and c.active, "slipping right at the piton you just placed is caught")
	c.grip = 100.0

	# Climb higher, then run out of grip: the piton catches you.
	player.debug_move = Vector2(0, -1)
	c.tuning.infinite_grip = true
	for i in 120 * 3:
		await physics_frame
		if player.global_position.y > y_placed + 2.5:
			break
	player.debug_move = Vector2.ZERO
	var y_high := player.global_position.y
	_check(y_high > y_placed + 1.5, "climbed above the piton (%.1f over %.1f)" % [y_high, y_placed])
	c.tuning.infinite_grip = false
	c.grip = 0.0
	await _frames(3)
	_check(player.climbing and not caught.is_empty(), "at zero grip you are still on the wall: the piton held")
	_check(player.global_position.y < y_high - 1.0 and player.global_position.y > y_placed - 1.5, "hanging near the piton (%.1f, piton at %.1f)" % [player.global_position.y, y_placed])
	_check(absf(c.grip - c.tuning.piton_catch_grip) < 8.0, "the catch leaves some grip (%.0f)" % c.grip)

	# Hanging still on it gives grip back, so you can climb on instead of looping.
	var after_catch := c.grip
	await _frames(240)
	_check(player.climbing and c.grip > after_catch + 4.0, "hanging still on a piton rests you (%.0f -> %.0f)" % [after_catch, c.grip])
	# Climbing past it is never blocked: with full grip you go well above it.
	c.grip = 100.0
	c.tuning.infinite_grip = true
	player.debug_move = Vector2(0, -1)
	var y_hang := player.global_position.y
	for i in 120 * 3:
		await physics_frame
	player.debug_move = Vector2.ZERO
	c.tuning.infinite_grip = false
	_check(player.climbing and player.global_position.y > y_placed + 1.5 and player.global_position.y > y_hang + 1.5,
		"you can climb past a piton (%.1f over %.1f)" % [player.global_position.y, y_placed])

	# Too far above it, the piton rips out and you fall.
	c.tuning.infinite_grip = true
	player.debug_move = Vector2(0, -1)
	for i in 120 * 4:
		await physics_frame
		if player.global_position.y > y_placed + 3.0:
			break
	player.debug_move = Vector2.ZERO
	c.tuning.infinite_grip = false
	c.tuning.piton_max_fall = 0.5
	c.grip = 0.0
	await _frames(3)
	_check(not player.climbing, "a piton too far below rips out and you fall")
	_check(c.pitons.is_empty(), "the piton that ripped out is gone")
	c.tuning.piton_max_fall = 14.0

	c.tuning.infinite_grip = false
	inv.reset_profile()
	if _failures.is_empty():
		print("PITON TEST PASSED")
		quit(0)
	else:
		print("PITON TEST FAILED: %d" % _failures.size())
		quit(1)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, what: String) -> void:
	if ok:
		print("  ok: ", what)
	else:
		print("  FAIL: ", what)
		_failures.append(what)
