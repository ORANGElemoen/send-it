extends SceneTree
## Headless smoke test. Run from the project folder:
##   godot --headless --script res://tests/smoke_test.gd
## Loads the test wall, checks the route is climbable, then drives the climber
## with fake input and checks grabbing, grip drain, letting go and landing.

var _failures: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var scene: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await _frames(5)
	var climber: Climber = scene.get_node("Climber")
	var holds := scene.get_tree().get_nodes_in_group("holds")
	_check(holds.size() >= 30, "test wall has at least 30 holds (%d)" % holds.size())
	_check(climber.state == Climber.State.STANDING, "climber starts standing (%s)" % Climber.State.keys()[climber.state])

	# Reach up from the ground.
	climber.debug_input_override = Vector2.UP
	await _frames(40)
	_check(climber.state in [Climber.State.HANGING, Climber.State.REACHING], "pressing up grabs a hold")
	_check(climber.global_position.y < -60.0, "climber moved up (y=%.0f)" % climber.global_position.y)

	# Hang still and drain grip.
	climber.debug_input_override = Vector2.ZERO
	await _frames(10)
	var before := climber.grip
	await _frames(60)
	_check(climber.state == Climber.State.HANGING, "climber keeps hanging")
	if climber.current_hold != null and not climber.current_hold.is_rest():
		_check(climber.grip < before, "grip drains while hanging (%.1f -> %.1f)" % [before, climber.grip])

	# Run out of grip and fall to the ground.
	climber.grip = 0.5
	await _frames(240)
	_check(climber.state in [Climber.State.STANDING, Climber.State.STUNNED], "pumped climber falls and lands (%s)" % Climber.State.keys()[climber.state])

	# Grip recovers on the ground.
	var low := climber.grip
	await _frames(120)
	_check(climber.grip > low, "grip recovers standing (%.1f -> %.1f)" % [low, climber.grip])

	# Infinite grip + hold up: the route should top out.
	climber.tuning.infinite_grip = true
	var won := [false]
	scene.get_node("Summit").reached.connect(func(_c: Climber) -> void: won[0] = true)
	climber.debug_input_override = Vector2.UP
	var steps := 0
	while not won[0] and steps < 2400:
		await physics_frame
		steps += 1
		# Climbing straight up hits ledges: step off them sideways like a player would.
		if climber.state == Climber.State.HANGING and climber.aim_hold == null:
			climber.debug_input_override = Vector2(0.6, -0.8) if steps % 240 < 120 else Vector2(-0.6, -0.8)
		elif climber.state == Climber.State.STANDING:
			climber.debug_input_override = Vector2(0.5, -0.86) if climber.global_position.x < 150 else Vector2(-0.5, -0.86)
	climber.tuning.infinite_grip = false
	_check(won[0], "holding up with infinite grip reaches the summit (y=%.0f, %d frames)" % [climber.global_position.y, steps])

	if _failures.is_empty():
		print("SMOKE TEST PASSED")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		_failures.append(what)
