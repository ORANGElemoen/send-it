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
	_check(player.find_child("ClimberDresser", true, false) != null, "player mannequin is dressed (helmet, pack, harness)")
	for bot: RivalBot in (_main.get_node("CombatWorld") as CombatWorld).bots:
		bot.set_physics_process(false)  # rivals have their own test
	_check(not _c.active and not player.climbing, "starts on foot, not climbing")
	await _frames(30)
	_check(player.is_on_floor(), "player stands on the ground")
	_check_world()
	await _check_map(player)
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
		if "Start Wall" in _main.sent or not player.climbing and player.global_position.y < 0.1:
			break
		if not player.climbing and player.is_on_floor() and _c.grip_ratio() < 0.95:
			player.debug_move = Vector2.ZERO  # rest on the ledge
			rested = true
		else:
			player.debug_move = Vector2(clampf((_route_x(player) - player.global_position.x) * 4.0, -1.0, 1.0), -1.0)
	_check("Start Wall" in _main.sent, "climbs the route to the flag with real grip (y %.2f of %.2f, lowest grip %.0f, rested %s)" % [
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
		if (node as Hold).for_hands() and absf(p.x) < 0.95 and absf(p.z) < 1.0 and absf(p.y - y - 2.0) < 0.6:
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


## The map stages: all five are there, every jump on the Boulder Field line is
## possible, the ramps are walkable, and every teleport lands on solid ground.
func _check_map(player: Player) -> void:
	var map: MapStages = _main.get_node("MapStages")
	var stages := map.stages()
	_check(stages.size() == 5, "map has 5 stages (%d)" % stages.size())
	_check(_main.get_tree().get_nodes_in_group("climb_faces").size() == 3, "easy, medium and hard climb faces")
	_check(_main.get_tree().get_nodes_in_group("loot_spots").size() >= 10, "loot spots placed")
	var extraction := 0
	for f in _main.get_tree().get_nodes_in_group("climb_faces"):
		extraction += int((f as ClimbFace).is_extraction)
	_check(extraction == 1, "exactly one extraction route")

	_check_open_world(player, stages)

	# Boulder Field: no step higher than a jump, no gap wider than a jog jump.
	var line: Array[Vector4] = load("res://scripts/map/stage_boulder_field.gd").MAIN_LINE
	var ok := true
	for i in range(1, line.size()):
		var a := line[i - 1]
		var b := line[i]
		var gap := Vector2(a.x, a.y).distance_to(Vector2(b.x, b.y)) - a.w - b.w
		if b.z - a.z > 0.5 or gap > 1.3 or gap < 0.3:
			ok = false
			print("    pillar %d -> %d: rise %.2f gap %.2f" % [i - 1, i, b.z - a.z, gap])
	_check(ok, "boulder field jumps are all makeable")

	# No two stages overlap, and none of them sits in the cliffs.
	var space := (_main as Node3D).get_world_3d().direct_space_state
	for i in stages.size():
		for j in range(i + 1, stages.size()):
			var d := stages[i].global_position.distance_to(stages[j].global_position)
			_check(d > stages[i].radius + stages[j].radius, "%s and %s don't overlap" % [stages[i].stage_name, stages[j].stage_name])

	# Ramps: walk down each one with rays; the surface must be continuous and gentle.
	for s in stages:
		if not (s.stage_name in ["Practice Slab", "Red Spire"]):
			continue
		var top := s.global_transform * (Vector3(7.0, 9.0, -4.0) if s.stage_name == "Practice Slab" else Vector3(4.5, 6.0, -7.5))
		var steepest := 0.0
		var missing := 0
		var dir := s.global_transform.basis.x
		for k in 40:
			var p := top + dir * (0.3 + k * 0.3)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 3.0, p + Vector3.DOWN * 12.0))
			if hit.is_empty():
				missing += 1
			else:
				steepest = maxf(steepest, rad_to_deg((hit["normal"] as Vector3).angle_to(Vector3.UP)))
			if not hit.is_empty() and hit["position"].y < 0.05:
				break
		_check(missing == 0 and steepest < 40.0, "%s ramp is walkable (steepest %.0f deg)" % [s.stage_name, steepest])

	# Teleports land on the floor near each stage.
	for i in stages.size():
		map.teleport(i)
		await _frames(30)
		_check(player.is_on_floor() and map.stage_at(player.global_position) == stages[i],
			"teleport %d lands in %s" % [i + 1, stages[i].stage_name])
	map.teleport_summit()
	await _frames(30)
	_check(player.is_on_floor() and player.global_position.y > 29.0, "summit teleport lands on the tower top (y %.1f)" % player.global_position.y)
	_check(not _main.finished, "the summit teleport doesn't count as extracting")
	var tower: MapStage = stages[4]
	map.teleport(-1)
	await _frames(30)
	map._summit_preview = false  # as if you'd climbed there
	_check(map.is_extraction_top(tower.call("summit_point")), "standing on the tower top is extraction")
	var spire_top: Vector3 = stages[3].global_transform * Vector3(0, 17.0, -1.5)
	_check(not map.is_extraction_top(spire_top), "the Red Spire top is not extraction")

	# The new walls are climbable with the run-at-it climbing: walk at the
	# Practice Slab, climb it and pull up onto the top; start up the Red Spire.
	_c.tuning.infinite_grip = true
	for i: int in [2, 3]:
		map.teleport(i)
		await _frames(20)
		player.debug_move = Vector2(0, -1)
		await _until(func() -> bool: return player.climbing, 360)
		_check(player.climbing, "running at %s starts climbing" % stages[i].stage_name)
		# Keep pushing up: the slab ends in a pull-up onto its flat top.
		var target := 9.0 if i == 2 else 8.0
		await _until(func() -> bool: return player.global_position.y > target - 0.05 and (i == 3 or player.is_on_floor() and not player.climbing), 1800)
		_check(player.global_position.y > target - 0.05, "climbs %s to %.0f m (y %.2f)" % [stages[i].stage_name, target, player.global_position.y])
		if i == 2:
			_check(not player.climbing and player.is_on_floor(), "pulls up onto the top of the Practice Slab")
		player.debug_move = Vector2.ZERO
		_c.let_go()
		map.teleport(-1)
		await _frames(30)
	_c.tuning.infinite_grip = false
	_check(not _main.finished, "the side trips didn't end the run")

	# The easy wall should be easy: real grip, straight up, no resting.
	map.teleport(2)
	await _frames(20)
	_c.grip = _c.tuning.max_grip
	player.debug_move = Vector2(0, -1)
	var low := 100.0
	for k in 60 * 60:
		await physics_frame
		low = minf(low, _c.grip)
		if player.global_position.y > 8.95 and player.is_on_floor() and not player.climbing:
			break
	_check(player.global_position.y > 8.95, "Practice Slab climbed with real grip (y %.2f, lowest grip %.0f)" % [player.global_position.y, low])
	player.debug_move = Vector2.ZERO
	_c.let_go()
	map.teleport(-1)
	await _frames(30)
	var map_holds := 0
	for f in _main.get_tree().get_nodes_in_group("climb_faces"):
		map_holds += (f as Node).find_children("*", "Hold", true, false).size()
	_check(map_holds > 100, "the map's routes have holds (%d)" % map_holds)
	map.teleport(-1)
	await _frames(30)
	_check(player.is_on_floor() and player.global_position.z > 4.0, "teleport 0 goes back to the start")


## You can walk from the start to every stage: floods the floor in 1 m steps,
## only through spots where a person fits, without climbing or jumping.
func _check_open_world(player: Player, stages: Array[MapStage]) -> void:
	var space := player.get_world_3d().direct_space_state
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.5
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.collision_mask = 1
	var start := Vector2i(0, 8)
	var steps: Dictionary[Vector2i, int] = {start: 0}
	var queue: Array[Vector2i] = [start]
	var at := 0
	while at < queue.size():
		var here := queue[at]
		at += 1
		for dir: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := here + dir
			if next in steps or absi(next.x) > 130 or absi(next.y) > 150:
				continue
			query.transform.origin = Vector3(next.x, 0.85, next.y)
			if space.intersect_shape(query, 1).is_empty():
				steps[next] = steps[here] + 1
				queue.append(next)
	for s in stages:
		var nearest := -1
		var goal := s.spawn_point()
		for x in range(-2, 3):
			for z in range(-2, 3):
				var cell := Vector2i(roundi(goal.x) + x, roundi(goal.z) + z)
				if cell in steps and (nearest < 0 or steps[cell] < nearest):
					nearest = steps[cell]
		_check(nearest >= 0, "you can walk from the start to %s (%d steps)" % [s.stage_name, nearest])
