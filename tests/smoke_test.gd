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
	# Orange's own tuning.tres may have cheats on; tests check the real rules.
	var _cheat_t: Tuning = load("res://tuning/tuning.tres")
	_cheat_t.god_mode = false
	_cheat_t.infinite_grip = false
	_cheat_t.fly_enabled = false
	_cheat_t.noclip = false
	_run.call_deferred()


func _run() -> void:
	# Never touch the real save: use a fresh test profile.
	var inv: Node = root.get_node("Inventory")
	inv.profile_path = "user://test_profile.cfg"
	root.get_node("MapData").set("path", "user://test_map.cfg")  # never the real map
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
	for bot: RivalBot in _main.get_node("CombatWorld").bots:
		bot.set_physics_process(false)  # rivals have their own test
	_check(not _c.active and not player.climbing, "starts on foot, not climbing")
	await _frames(30)
	_check(player.is_on_floor(), "player stands on the ground")
	_check_world()
	await _check_map(player)
	await _check_dark_pitch(player)
	await _check_crash_pads(player)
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


## The start clearing is flat, the 1 km terrain is there, and the ridge plus
## the edge walls leave no way out.
func _check_world() -> void:
	var space := (_main as Node3D).get_world_3d().direct_space_state
	var terrain: WorldTerrain = _main.get_node("Terrain")
	var level := true
	for x in range(-40, 41, 10):
		for z in range(10, 51, 10):  # behind the wall (z < 0) is the start crag
			var q := PhysicsRayQueryParameters3D.create(Vector3(x, 3.0, z), Vector3(x, -5, z), 1)
			var hit := space.intersect_ray(q)
			if hit.is_empty() or absf(hit["position"].y) > 0.05 and (hit["collider"] as Node).get_parent() == terrain:
				level = false
	_check(level, "the start clearing is flat")
	_check(terrain.height_at(0, -20) > WorldTerrain.CRAG_TOP - 2.0 and terrain.height_at(0, -60) < WorldTerrain.CRAG_TOP - 5.0,
			"the start wall is the face of a crag that slopes down behind (%.0f m)" % terrain.height_at(0, -20))
	var corner := terrain.height_at(WorldTerrain.CENTER.x - 480.0, WorldTerrain.CENTER.y - 480.0)
	var summit := terrain.height_at(WorldTerrain.MOUNTAIN.x + WorldTerrain.LEVEL_OFFSET[3].x, WorldTerrain.MOUNTAIN.y + WorldTerrain.LEVEL_OFFSET[3].y)
	_check(corner > 150.0 and summit > 160.0, "ridge round the edge (%.0f m) and a mountain in the middle (%.0f m)" % [corner, summit])
	_check(terrain.forest.tree_count > 3000, "the valley has a forest (%d trees)" % terrain.forest.tree_count)
	var gaps := 0
	for i in 360:
		var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * (i + 0.37) / 360.0)
		for y: float in [5.0, 60.0, 250.0]:
			var from := Vector3(WorldTerrain.CENTER.x, y, WorldTerrain.CENTER.y)
			var q := PhysicsRayQueryParameters3D.create(from, from + dir * 1200.0, WorldTerrain.EDGE_LAYER)
			if space.intersect_ray(q).is_empty():
				gaps += 1
	_check(gaps == 0, "nothing gets out past the edge of the map (%d gaps)" % gaps)


## The map: every stage, route and cave is there; the valley, the shelf and
## the terraces can be walked to, the higher places only climbed to; the
## stage walls work; teleports land on solid ground.
func _check_map(player: Player) -> void:
	var map: MapStages = _main.get_node("MapStages")
	var stages := map.stages()
	for n in ["Practice Slab", "Abandoned Camp", "Boulder Field", "Red Spire", "Lookout Hut", "Extraction Tower",
			"Shelf Route", "Terrace Crack", "High Wall", "Summit Headwall"]:
		_check(map.stage_named(n) != null, "%s is on the map" % n)
	var caves := 0
	for st in stages:
		caves += int(st is Cave)
	_check(caves == 3, "three caves in the ridge (%d)" % caves)
	var grades := {}
	for f in _main.get_tree().get_nodes_in_group("climb_faces"):
		grades[(f as ClimbFace).grade] = true
	_check(grades.size() == 3, "easy, medium and hard climbs")
	_check(_main.get_tree().get_nodes_in_group("loot_spots").size() >= 20, "loot spots placed")
	var extraction := 0
	for f in _main.get_tree().get_nodes_in_group("climb_faces"):
		extraction += int((f as ClimbFace).is_extraction)
	_check(extraction == 1, "exactly one extraction route")

	_check_open_world(player, map)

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

	# No two stages overlap.
	var space := (_main as Node3D).get_world_3d().direct_space_state
	for i in stages.size():
		for j in range(i + 1, stages.size()):
			var d := stages[i].global_position.distance_to(stages[j].global_position)
			_check(d > stages[i].radius + stages[j].radius, "%s and %s don't overlap" % [stages[i].stage_name, stages[j].stage_name])

	# Ramps: walk down each one with rays; the surface must be continuous and gentle.
	for n in ["Practice Slab", "Red Spire"]:
		var s := map.stage_named(n)
		var top := s.global_transform * (Vector3(7.0, 9.0, -4.0) if n == "Practice Slab" else Vector3(4.5, 6.0, -7.5))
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
			if not hit.is_empty() and hit["position"].y < s.global_position.y + 0.05:
				break
		_check(missing == 0 and steepest < 40.0, "%s ramp is walkable (steepest %.0f deg)" % [n, steepest])

	# Teleports land on the floor at each stage and cave.
	var list := map.teleport_list()
	for i in list.size():
		map.teleport(i)
		await _frames(40)
		_check(player.is_on_floor() and map.stage_at(player.global_position) == list[i],
			"teleport %d lands at %s (y %.1f)" % [i + 1, list[i].stage_name, player.global_position.y])
	var tower := map.stage_named("Extraction Tower")
	map.teleport_summit()
	await _frames(30)
	_check(player.is_on_floor() and player.global_position.y > tower.global_position.y + 29.0, "summit teleport lands on the tower top (y %.1f)" % player.global_position.y)
	_check(not _main.finished, "the summit teleport doesn't count as extracting")
	map.teleport(-1)
	await _frames(30)
	map._summit_preview = false  # as if you'd climbed there
	_check(map.is_extraction_top(tower.call("summit_point")), "standing on the tower top is extraction")
	var spire := map.stage_named("Red Spire")
	_check(not map.is_extraction_top(spire.global_transform * Vector3(0, 17.0, -1.5)), "the Red Spire top is not extraction")

	# The stage walls are climbable with the run-at-it climbing: walk at the
	# Practice Slab, climb it and pull up onto the top; start up the Red Spire.
	_c.tuning.infinite_grip = true
	for n in ["Practice Slab", "Red Spire"]:
		var s := map.stage_named(n)
		map.teleport(list.find(s))
		await _frames(20)
		player.debug_move = Vector2(0, -1)
		await _until(func() -> bool: return player.climbing, 360)
		_check(player.climbing, "running at %s starts climbing" % n)
		# Keep pushing up: the slab ends in a pull-up onto its flat top.
		var target := s.global_position.y + (9.0 if n == "Practice Slab" else 8.0)
		await _until(func() -> bool: return player.global_position.y > target - 0.05 and (n == "Red Spire" or player.is_on_floor() and not player.climbing), 1800)
		_check(player.global_position.y > target - 0.05, "climbs %s (y %.2f of %.2f)" % [n, player.global_position.y, target])
		if n == "Practice Slab":
			_check(not player.climbing and player.is_on_floor(), "pulls up onto the top of the Practice Slab")
		player.debug_move = Vector2.ZERO
		_c.let_go()
		await _until(func() -> bool: return player.is_on_floor(), 600)
		map.teleport(-1)
		await _frames(30)
	_c.tuning.infinite_grip = false
	_check(not _main.finished, "the side trips didn't end the run")

	# The easy wall should be easy: real grip, straight up, no resting.
	var slab := map.stage_named("Practice Slab")
	map.teleport(list.find(slab))
	await _frames(20)
	_c.grip = _c.tuning.max_grip
	player.debug_move = Vector2(0, -1)
	var low := 100.0
	var slab_top := slab.global_position.y + 8.95
	for k in 60 * 60:
		await physics_frame
		low = minf(low, _c.grip)
		if player.global_position.y > slab_top and player.is_on_floor() and not player.climbing:
			break
	_check(player.global_position.y > slab_top, "Practice Slab climbed with real grip (y %.2f, lowest grip %.0f)" % [player.global_position.y, low])
	player.debug_move = Vector2.ZERO
	_c.let_go()
	await _until(func() -> bool: return player.is_on_floor(), 600)
	map.teleport(-1)
	await _frames(30)
	var map_holds := 0
	for f in _main.get_tree().get_nodes_in_group("climb_faces"):
		map_holds += (f as Node).find_children("*", "Hold", true, false).size()
	_check(map_holds > 400, "the map's routes have holds (%d)" % map_holds)
	_check(player.is_on_floor() and player.global_position.z > 4.0, "teleport 0 goes back to the start")


## Walking only (no climbing, jumping up or teleports): floods the terrain
## on a 2.5 m grid through places a person fits, never stepping up more than
## a slope you can walk. The valley, the shelf and the terraces are reachable
## on foot; High Camp and the summit are only reachable by climbing.
## Each cave has a ramp down to a pitch-black hall; the headlamp lights it and eats batteries.
func _check_dark_pitch(player: Player) -> void:
	var map: MapStages = _main.get_node("MapStages")
	var cave: Cave = null
	for s in map.stages():
		if s is Cave:
			cave = s
			break
	_check(cave != null and cave.dark_face() != null, "the cave has a climbing route in its dark hall")
	var rig: CameraRig = _main.get_node("CameraRig")
	var down := cave.global_basis.z  # the ramp runs towards the cave's +z
	rig.yaw = atan2(-down.x, -down.z)
	var x := (Cave.RAMP_X.x + Cave.RAMP_X.y) * 0.5
	player.teleport(cave.to_global(Vector3(x, 0.1, Cave.RAMP_Z.x + 1.0)))
	_check(not map.underground.is_underground(player.global_position), "the chamber floor is not underground")
	player.debug_move = Vector2(0, -1)
	await _until(func() -> bool: return cave.to_local(player.global_position).y < Cave.DARK_FLOOR + 0.5, 120 * 20)
	var local := cave.to_local(player.global_position)
	_check(local.y < Cave.DARK_FLOOR + 0.5 and not player.climbing,
			"you can walk down the ramp into the dark hall (%.1f m below the cave floor)" % -local.y)
	_check(map.underground.is_underground(player.global_position), "the dark hall counts as underground")
	await _frames(240)
	_check(map.underground.dark > 0.95, "daylight fades out underground (%.2f)" % map.underground.dark)
	player.debug_move = Vector2.ZERO
	# The headlamp: new profiles start with one and two batteries.
	var lamp: Headlamp = _main.find_children("*", "Headlamp", true, false)[0]
	var inv: Node = root.get_node("Inventory")
	Headlamp.charge = 0.0
	var spare: int = inv.carried_count(&"battery")
	_check(lamp.has_lamp() and spare >= 1, "you carry a headlamp and batteries (%d)" % spare)
	_check(lamp.toggle() and inv.carried_count(&"battery") == spare - 1, "L turns the headlamp on and puts a battery in")
	Headlamp.charge = 0.05
	await _frames(30)
	_check(lamp.on and inv.carried_count(&"battery") == spare - 2, "a flat battery is swapped for a spare")
	while inv.consume_carried(&"battery"):
		pass
	Headlamp.charge = 0.05
	await _frames(30)
	_check(not lamp.on, "with no batteries left the headlamp goes out")
	_check(not lamp.toggle(), "and won't turn on again without batteries")
	inv.add_item(&"battery", 2)
	_check(lamp.toggle(), "a new battery gets it going again")
	lamp.toggle()
	map.teleport(-1)
	await _frames(240)
	_check(map.underground.dark < 0.05, "daylight comes back outside")


## Crash pads at the foot of routes and by structures; landing on one is free.
func _check_crash_pads(player: Player) -> void:
	var pads := _main.get_tree().get_nodes_in_group("crash_pads")
	_check(pads.size() >= 15, "crash pads at the routes and structures (%d)" % pads.size())
	var terrain: WorldTerrain = _main.get_node("Terrain")
	_check(terrain.forest.rock_count > 300, "boulders for cover all over (%d)" % terrain.forest.rock_count)
	_check(terrain.lost_gear.spots.size() >= 50, "lost gear to find all over the map (%d spots)" % terrain.lost_gear.spots.size())
	var vitals: Node = root.get_node("Vitals")
	var pad: Node3D = null
	for p: Node3D in pads:
		if pad == null or p.global_position.length() < pad.global_position.length():
			pad = p  # the start wall's
	var before: float = vitals.health
	player.teleport(pad.global_position + Vector3(0, 10.0, 0))
	await _frames(20)
	await _until(func() -> bool: return player.is_on_floor(), 600)
	await _frames(10)
	_check(vitals.health == before and absf(player.global_position.y - pad.global_position.y - 0.25) < 0.2,
			"a 10 m fall onto a crash pad costs no health (%.0f -> %.0f)" % [before, vitals.health])
	player.teleport(pad.global_position + Vector3(0, 10.0, 4.0))
	await _frames(20)
	await _until(func() -> bool: return player.is_on_floor(), 600)
	await _frames(10)
	_check(vitals.health < before, "the same fall onto bare ground hurts (%.0f -> %.0f)" % [before, vitals.health])
	vitals.reset()
	var map: MapStages = _main.get_node("MapStages")
	map.teleport(-1)
	await _frames(240)  # let the hard landing's stumble wear off


func _check_open_world(player: Player, map: MapStages) -> void:
	const STEP := 2.5
	var space := player.get_world_3d().direct_space_state
	var terrain: WorldTerrain = _main.get_node("Terrain")
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.4
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.collision_mask = 1
	var start := Vector2i(0, 4)
	var seen: Dictionary[Vector2i, float] = {start: 0.0}
	var queue: Array[Vector2i] = [start]
	var at := 0
	var half := int(WorldTerrain.SIZE * 0.5 / STEP)
	var c := Vector2i(roundi(WorldTerrain.CENTER.x / STEP), roundi(WorldTerrain.CENTER.y / STEP))
	while at < queue.size():
		var here := queue[at]
		at += 1
		var h0: float = seen[here]
		for dir: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := here + dir
			if next in seen or absi(next.x - c.x) > half or absi(next.y - c.y) > half:
				continue
			var p := Vector2(next) * STEP
			# The ground under this spot (the terrain, or a stage's floor).
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, h0 + 2.0, p.y), Vector3(p.x, h0 - 4.0, p.y), 1))
			if hit.is_empty():
				continue
			var h: float = hit["position"].y
			if h - h0 > STEP * 0.95 or (hit["normal"] as Vector3).y < 0.7:
				continue  # too steep to walk up
			# Nothing in the way between here and there (a cliff face, a wall).
			var from := Vector3(here.x * STEP, h0 + 0.7, here.y * STEP)
			if not space.intersect_ray(PhysicsRayQueryParameters3D.create(from, Vector3(p.x, h + 0.7, p.y), 1)).is_empty():
				continue
			query.transform.origin = Vector3(p.x, h + 0.95, p.y)
			if space.intersect_shape(query, 1).is_empty():
				seen[next] = h
				queue.append(next)
	print("    walked over %d spots" % seen.size())
	var walk := ["Practice Slab", "Abandoned Camp", "Boulder Field", "Red Spire", "Shelf Route", "Terrace Crack",
		"High Wall", "Lookout Hut", "Summit Headwall"]
	var climb := ["Extraction Tower", "West Tower", "Centre Tower", "East Tower"]
	for s in map.stages():
		var goal := s.spawn_point()
		var found := false
		for x in range(-2, 3):
			for z in range(-2, 3):
				var cell := Vector2i(roundi(goal.x / STEP) + x, roundi(goal.z / STEP) + z)
				if cell in seen and absf(seen[cell] - goal.y) < 3.0:
					found = true
		if s.stage_name in climb:
			_check(not found, "%s can only be reached by climbing" % s.stage_name)
		elif s.stage_name in walk or s is Cave:
			_check(found, "you can walk from the start to %s" % s.stage_name)
