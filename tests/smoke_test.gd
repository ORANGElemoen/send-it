extends SceneTree
## Headless smoke test. Run from the project folder:
##   godot --headless --path . --script res://tests/smoke_test.gd
## Loads the test wall, moves limbs through the same functions the mouse uses,
## and checks grabbing, body movement, grip drain, falling and landing. Then a
## simple bot climbs the whole route with infinite grip to prove it's climbable.

var _failures: PackedStringArray = []
var _main: Node
var _c: Climber


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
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
	await _check_map(player)
	player.global_position.x = 0.0  # line up with the route
	await _frames(5)
	var p0 := player.global_position
	player.debug_move = Vector2(0, -1)  # forward, towards the wall
	await _frames(40)
	_check(player.current_animation() == "Jog_Fwd", "jog animation plays when moving (%s)" % player.current_animation())
	await _frames(200)
	player.debug_move = Vector2.ZERO
	await _frames(40)
	_check(player.global_position.z < p0.z - 2.0, "player walked towards the wall (z %.2f -> %.2f)" % [p0.z, player.global_position.z])
	_check(player.global_position.z > 0.2, "the wall stops the player (z %.2f)" % player.global_position.z)
	_check(player.current_animation() == "Idle", "idle animation when stopped (%s)" % player.current_animation())
	_check(player.near_wall(), "player is close enough to climb")
	player.start_climbing()
	await _frames(10)
	_check(player.climbing and _c.active and not player.visible, "climbing hands off to the climber")
	_check(_c.is_standing(), "climber starts standing on the ground")
	var start_y := _c.torso.y

	# Grab a hold with each hand.
	_check(await _move(Climber.Limb.RIGHT_HAND), "right hand grabs a hold")
	_check(await _move(Climber.Limb.LEFT_HAND), "left hand grabs a hold")
	_check(_c.hands_on() == 2, "both hands on")

	# Feet up onto holds: the body should leave the ground and rise.
	_check(await _move(Climber.Limb.RIGHT_FOOT), "right foot onto a foothold")
	_check(await _move(Climber.Limb.LEFT_FOOT), "left foot onto a foothold")
	await _frames(60)
	_check(not _c.is_standing(), "off the ground once both feet are on holds")
	_check(_c.torso.y > start_y + 0.05, "body rose (%.2f -> %.2f)" % [start_y, _c.torso.y])

	# Grip drains while hanging, faster with a foot off.
	var g := _c.grip[0]
	await _frames(60)
	_check(_c.grip[0] < g, "grip drains on the wall (%.1f -> %.1f)" % [g, _c.grip[0]])
	var drain_feet := _c.drain_of(0)
	_c.lift_limb(Climber.Limb.LEFT_FOOT)
	var drain_one_foot := _c.drain_of(0)
	_c.place_limb(Climber.Limb.LEFT_FOOT)
	_check(drain_one_foot > drain_feet, "lifting a foot loads the hands more (%.1f -> %.1f)" % [drain_feet, drain_one_foot])

	# Run out of grip: hands slip, climber falls and lands on the ground.
	_c.grip[0] = 0.2
	_c.grip[1] = 0.2
	await _frames(240)
	_check(_c.state != Climber.State.FALLING and _c.is_standing(), "pumped climber falls and lands (%s)" % Climber.State.keys()[_c.state])
	await _frames(120)
	_check(_c.grip[0] > 20.0, "grip recovers on the ground (%.1f)" % _c.grip[0])

	# Step off the wall and walk again, then come back.
	_check(_c.can_step_off(), "can step off the wall when standing on the ground")
	player.stop_climbing()
	await _frames(20)
	_check(not player.climbing and player.visible and not _c.active, "stepping off returns to walking")
	player.start_climbing()
	await _frames(20)
	_check(_c.is_standing(), "back on the wall")

	# Bot climb with infinite grip.
	_c.tuning.infinite_grip = true
	var summit: float = _main.summit_height
	var moves := 0
	var order: Array[int] = [1, 0, 3, 2]
	while _c.torso.y < summit and moves < 400 and _c.state != Climber.State.FALLING:
		var limb: int = order[moves % 4]
		moves += 1
		await _move(limb)
	_c.tuning.infinite_grip = false
	_check(_c.torso.y >= summit, "bot reaches the summit (height %.2f of %.2f, %d moves, %s)" % [
		_c.torso.y, summit, moves, Climber.State.keys()[_c.state]])

	if _failures.is_empty():
		print("SMOKE TEST PASSED")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


## Moves one limb to the best hold it can reach: highest for hands, highest
## below the hip for feet. Returns true if it attached.
func _move(limb: int) -> bool:
	if _c.is_hand(limb) and _c.hands_on() == 1 and _c.hold_of(limb) != null and not _c.is_standing():
		return false  # never let go of the only hand
	var root := _c.root_of(limb)
	var best: Hold = null
	for node in _main.get_tree().get_nodes_in_group("holds"):
		var h := node as Hold
		var p := Vector2(h.global_position.x, h.global_position.y)
		if _c.is_hand(limb) and not h.for_hands():
			continue
		if not _c.is_hand(limb) and (p.y > root.y - 0.05 or h.for_hands() and h.type != Hold.Type.JUG):
			continue
		if p.distance_to(root) > _c.reach_of(limb) * 0.95:
			continue
		if best == null or p.y > best.global_position.y:
			best = h
	if best == null:
		return false
	_c.lift_limb(limb)
	_c.set_aim(Vector2(best.global_position.x, best.global_position.y))
	await _frames(6)
	_c.place_limb(limb)
	await _frames(30)
	return _c.hold_of(limb) == best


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
	map.teleport(-1)
	await _frames(30)
	_check(player.is_on_floor() and player.global_position.z > 4.0, "teleport 0 goes back to the start")
