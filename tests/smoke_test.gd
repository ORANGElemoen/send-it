extends SceneTree
## Headless smoke test. Run from the project folder:
##   godot --headless --path . --script res://tests/smoke_test.gd
## Loads the test wall and plays it through the same functions the keys use:
## run onto the wall, climb, leap, let go, slip, pull up onto a ledge, and climb
## the whole route to the flag.

var _failures: PackedStringArray = []
var _main: Node
var _c: Climber


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# Never touch the real save: use a fresh test profile.
	var inv: Node = root.get_node("Inventory")
	inv.profile_path = "user://test_profile.cfg"
	inv.reset_profile()
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(10)
	_c = _main.get_node("Climber")
	var player: Player = _main.get_node("Player")
	var holds := _main.get_tree().get_nodes_in_group("holds")
	_check(holds.size() >= 40, "test wall has at least 40 holds (%d)" % holds.size())

	# Ground movement with the animated mannequin.
	for anim in ["Idle", "Walk", "Jog_Fwd", "Sprint", "Jump", "Crouch_Idle"]:
		_check(player.has_animation(anim), "mannequin has %s" % anim)
	_check(not _c.active and not player.climbing, "starts on foot, not climbing")
	await _frames(30)
	_check(player.is_on_floor(), "player stands on the ground")
	_check_world()
	player.global_position.x = 0.0  # line up with the route
	await _frames(5)
	var p0 := player.global_position
	player.debug_move = Vector2(0, -1)  # forward, towards the wall
	await _frames(40)
	_check(player.current_animation() == "Jog_Fwd", "jog animation plays when moving (%s)" % player.current_animation())
	var found: Array[int] = [0]
	_c.grabbed.connect(func(_limb: int, _hold: Hold) -> void: found[0] += 1)
	await _until(func() -> bool: return player.climbing, 360)
	_check(player.climbing, "running at the wall starts climbing, with no key press")
	await _frames(90)
	_check(player.global_position.y > 0.8, "holding forward climbs (%.2f m up)" % player.global_position.y)
	_check(found[0] >= 2, "hands find holds by themselves (%d)" % found[0])
	var stretched := 0
	for i in 4:
		if _c.end_of(i).distance_to(_c.root_of(i)) > _c.reach_of(i) * 1.2:
			stretched += 1
	_check(stretched == 0, "hands and feet stay within reach")

	# Grip.
	var g := _c.grip
	await _frames(60)
	_check(_c.grip < g, "climbing tires you (%.1f -> %.1f)" % [g, _c.grip])
	var moving := _c.grip_rate()
	player.debug_move = Vector2.ZERO
	await _frames(60)
	_check(_c.grip_rate() > moving, "hanging still tires you less (%.1f, %.1f per s)" % [moving, _c.grip_rate()])

	# Leap up, then sideways movement, then let go.
	var y0 := player.global_position.y
	player.debug_move = Vector2(0, -1)
	player.jump()
	_check(_c.is_leaping(), "jump on the wall leaps")
	await _until(func() -> bool: return not _c.is_leaping(), 120)
	_check(player.climbing and player.global_position.y > y0 + 0.7, "leap carries you up (%.2f m)" % (player.global_position.y - y0))
	var x0 := player.global_position.x
	player.debug_move = Vector2(-1, 0)
	await _frames(60)
	_check(player.global_position.x < x0 - 0.3, "climbs sideways")
	player.debug_move = Vector2.ZERO
	_c.let_go()
	await _until(func() -> bool: return player.is_on_floor(), 300)
	_check(not player.climbing and player.is_on_floor(), "letting go drops you to the ground")
	await _frames(400)
	_check(_c.grip_ratio() > 0.99, "grip recovers on the ground")

	# Jumping at the wall grabs it in the air; pulling back jumps off again.
	player.global_position = Vector3(0.4, 0.02, 2.0)
	player.velocity = Vector3.ZERO
	player.debug_move = Vector2(0, -1)
	await _frames(20)
	player.jump()
	await _until(func() -> bool: return player.climbing, 120)
	_check(player.climbing and player.global_position.y > 0.2, "a running jump grabs the wall in the air (%.2f m up)" % player.global_position.y)
	await _frames(60)
	player.debug_move = Vector2(0, 1)
	player.jump()
	_check(not player.climbing and player.velocity.z > 2.0, "back + jump springs off the wall")
	await _until(func() -> bool: return player.is_on_floor(), 300)

	# Climbing down walks you off at the bottom.
	await _climb_at(player, 0.4)
	await _frames(60)
	player.debug_move = Vector2(0, 1)
	await _until(func() -> bool: return not player.climbing, 400)
	_check(not player.climbing and player.global_position.y < 0.1, "climbing down steps off onto the ground")
	await _frames(30)

	# Slip when the grip runs out.
	await _climb_at(player, 0.4)
	await _frames(60)
	_c.grip = 0.2
	await _until(func() -> bool: return not player.climbing, 60)
	_check(not player.climbing, "out of grip slips off")
	player.debug_move = Vector2.ZERO
	await _frames(500)

	# Pull up onto the ledge from below.
	_c.tuning.infinite_grip = true
	await _climb_at(player, -0.9)
	await _until(func() -> bool: return not player.climbing, 1200)
	player.debug_move = Vector2.ZERO
	await _frames(30)
	_check(player.is_on_floor() and absf(player.global_position.y - 6.6) < 0.05, "pulls up onto the ledge (y %.2f)" % player.global_position.y)
	player.global_position = Vector3(0.4, 0.02, 2.0)
	player.velocity = Vector3.ZERO
	_c.tuning.infinite_grip = false
	await _frames(400)

	# Climb the route with real grip: follow the holds, resting on the ledge.
	await _climb_at(player, 0.4)
	var lowest := 100.0
	var rested := false
	var summit: float = _main.summit_height
	for i in 120 * 60:
		await physics_frame
		lowest = minf(lowest, _c.grip)
		if _main.finished or not player.climbing and player.global_position.y < 0.1:
			break
		if not player.climbing and player.is_on_floor() and _c.grip_ratio() < 0.95:
			player.debug_move = Vector2.ZERO  # rest on the ledge
			rested = true
		else:
			player.debug_move = Vector2(clampf((_route_x(player) - player.global_position.x) * 4.0, -1.0, 1.0), -1.0)
	_check(_main.finished, "climbs the route to the flag with real grip (y %.2f of %.2f, lowest grip %.0f, rested %s)" % [
		player.global_position.y, summit, lowest, rested])

	if _failures.is_empty():
		print("SMOKE TEST PASSED")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


## Runs the player onto the wall at this x and keeps pushing up.
func _climb_at(player: Player, x: float) -> void:
	player.global_position = Vector3(x, 0.02, 1.5)
	player.velocity = Vector3.ZERO
	player.debug_move = Vector2(0, -1)
	await _until(func() -> bool: return player.climbing, 360)
	_check(player.climbing, "climbs from the ground at x %.1f" % x)


## Where the hand holds just above the player are. Below the ledge it aims for
## the ledge, so the test also proves you can rest there.
func _route_x(player: Player) -> float:
	var y := player.global_position.y
	if y > 4.5 and y < 6.5:
		return -0.6
	var sum := 0.0
	var n := 0
	for node in _main.get_tree().get_nodes_in_group("holds"):
		var p := (node as Hold).global_position
		if (node as Hold).for_hands() and absf(p.x) < 0.95 and absf(p.y - y - 2.0) < 0.6:
			sum += p.x
			n += 1
	return sum / n if n > 0 else player.global_position.x


func _until(done: Callable, max_frames: int) -> void:
	for i in max_frames:
		if done.call():
			return
		await physics_frame


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		_failures.append(what)


## The floor is level everywhere and the cliffs leave no way out.
func _check_world() -> void:
	var space := (_main as Node3D).get_world_3d().direct_space_state
	var ground: Node = _main.get_node("Ground")
	var level := true
	for x in range(-400, 401, 50):
		for z in range(-400, 401, 50):
			# From just above the floor, so rocks standing on it don't count.
			var q := PhysicsRayQueryParameters3D.create(Vector3(x, 0.05, z), Vector3(x, -5, z))
			var hit := space.intersect_ray(q)
			if hit.is_empty() or (ground.is_ancestor_of(hit["collider"]) and absf(hit["position"].y) > 0.01):
				level = false
	_check(level, "floor is flat everywhere")
	var gaps := 0
	for i in 720:
		var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * (i + 0.37) / 720.0)  # off the mesh seams
		for y: float in [0.5, 10.0, 25.0]:
			var from := Canyon.CLIFF_CENTER + Vector3(0, y, 0)
			var q := PhysicsRayQueryParameters3D.create(from, from + dir * 400.0, Canyon.CLIFF_LAYER)
			if space.intersect_ray(q).is_empty():
				gaps += 1
	_check(gaps == 0, "cliffs close off the map (%d gaps)" % gaps)
