extends SceneTree
## Headless test for climbing the bare mountain: no holds, just terrain.
##   godot --headless --path . --script res://tests/mountain_climb_test.gd
## Grabs each mountain cliff band at several places round the mountain and
## holds "up" until the climber tops out and stands on the level above. Also
## climbs sideways along a cliff, climbs down a slab, stands on a slope that's
## a bit too steep to walk, and times the hold lookups.

var _failures: PackedStringArray = []
var _main: Node
var _c: Climber
var _player: Player
var _terrain: WorldTerrain


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var inv: Node = root.get_node("Inventory")
	inv.profile_path = "user://test_profile.cfg"
	root.get_node("MapData").set("path", "user://test_map.cfg")  # never the real map
	inv.reset_profile()
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(10)
	for bot: RivalBot in _main.get_node("CombatWorld").bots:
		bot.set_physics_process(false)
	_c = _main.get_node("Climber")
	_player = _main.get_node("Player")
	_terrain = _main.get_node("Terrain")
	# This test is about the shape of the rock, not stamina or patience.
	_c.tuning.infinite_grip = true
	_c.tuning.climb_speed = 4.0
	_c.tuning.climb_accel = 30.0

	_report_slopes()
	await _check_topouts()
	await _check_traverse()
	await _check_slab()
	await _check_hold_lookup()

	_c.tuning.infinite_grip = false
	if _failures.is_empty():
		print("MOUNTAIN CLIMB TEST PASSED")
	else:
		print("MOUNTAIN CLIMB TEST FAILED")
		for f in _failures:
			printerr("FAIL: ", f)
	quit(0 if _failures.is_empty() else 1)


## How steep the mountain's cliff bands are, so the numbers in Tuning make sense.
func _report_slopes() -> void:
	var space := _space()
	var bins := [0, 0, 0, 0, 0, 0]  # <45, 45-55, 55-65, 65-75, 75-85, >85 deg
	for level in range(1, 4):
		for k in 24:
			var foot := _terrain.cliff_foot(level, TAU * k / 24.0)
			var into := _into(level, foot)
			for s in 40:
				var p := foot + into * (s * 0.25)
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 80.0, p + Vector3.DOWN * 10.0, 1))
				if hit.is_empty():
					continue
				var deg := rad_to_deg((hit["normal"] as Vector3).angle_to(Vector3.UP))
				bins[clampi(int((deg - 35.0) / 10.0), 0, 5)] += 1
	print("    cliff slopes: <45 %d, 45-55 %d, 55-65 %d, 65-75 %d, 75-85 %d, >85 %d" % bins)


## Climb straight up each cliff band, from several places round the mountain.
func _check_topouts() -> void:
	var tops := 0
	var tries := 0
	for level in range(1, 4):
		for k in 5:
			var angle := TAU * (k + 0.15 * level) / 5.0
			var foot := _terrain.cliff_foot(level, angle)
			if _terrain.on_trail(foot.x, foot.z, 6.0):
				continue
			tries += 1
			if not await _grab_cliff(level, foot):
				print("    level %d at %.0f deg: couldn't grab the cliff" % [level, rad_to_deg(angle)])
				continue
			var result := await _climb_until_done(Vector2(0, -1), 60.0)
			var stood := result == "stood" and _player.global_position.y > WorldTerrain.LEVELS[level].y - 6.0
			print("    level %d at %3.0f deg: %s at y %.1f (top %.0f)" % [level, rad_to_deg(angle), result,
				_player.global_position.y, WorldTerrain.LEVELS[level].y])
			tops += int(stood)
			# Standing on top means standing still on the plateau, not sliding off it.
			if stood:
				var y := _player.global_position.y
				_player.debug_move = Vector2.ZERO
				await _frames(120)
				if not _player.is_on_floor() or absf(_player.global_position.y - y) > 0.5:
					tops -= 1
					print("      ...but then slid off (y %.1f)" % _player.global_position.y)
	_check(tops == tries and tries >= 10, "tops out onto every mountain level climbed (%d of %d)" % [tops, tries])


## Climb sideways along a cliff band: it should keep going round the bumps.
func _check_traverse() -> void:
	var worst := INF
	for k in 3:
		var foot := _terrain.cliff_foot(2, 1.0 + k * 1.7)
		if not await _grab_cliff(2, foot):
			continue
		# Up a bit first, then sideways for six seconds.
		_player.debug_move = Vector2(0, -1)
		await _frames(_sec(1.5))
		var start := _c.torso()
		_player.debug_move = Vector2(1, 0)
		await _frames(_sec(6.0))
		var moved := Vector2(_c.torso().x - start.x, _c.torso().z - start.z).length()
		print("    traverse %d: %.1f m sideways, still climbing: %s" % [k, moved, _c.active])
		worst = minf(worst, moved if _c.active else 0.0)
		_c.let_go()
	_check(worst > 8.0, "climbs sideways along a cliff band (worst %.1f m in 6 s)" % worst)


## A 60 degree slab: you can climb down it, and at the bottom you're standing.
## A 50 degree slope is too steep to walk, but you don't slide off it either.
func _check_slab() -> void:
	var at := _clear_spot()
	var slab := _ramp(at, 60.0, 8.0)
	_player.teleport(at + Vector3(0, 0.2, 2.0))
	await _frames(10)
	# Start near the top of the slab, facing it.
	var top := at + Vector3(0, 5.0, -5.0 / tan(deg_to_rad(60.0)))
	_player.teleport(top + Vector3(0, -1.0, 1.0))
	_c.try_grab(Vector3.FORWARD, false)
	_check(_c.active, "grabs a 60 degree slab")
	var y0 := _c.torso().y
	var result := await _climb_until_done(Vector2(0, 1), 10.0)
	_check(result == "stood" and _c.torso().y < y0 - 2.0,
		"climbs down a 60 degree slab and stands at the bottom (%s, %.1f m down)" % [result, y0 - _player.global_position.y])
	slab.queue_free()

	var steep := _ramp(at, 50.0, 6.0)
	_player.debug_move = Vector2.ZERO
	_player.teleport(at + Vector3(0, 2.5, -2.5 / tan(deg_to_rad(50.0)) + 0.3))
	await _frames(_sec(2.0))
	_check(_c.active or _player.global_position.y > 1.5,
		"doesn't slide off a 50 degree slope (climbing %s, y %.1f)" % [_c.active, _player.global_position.y])
	if _c.active:
		_c.let_go()
	steep.queue_free()
	await _frames(5)


## The hold lookups that run every physics frame, timed with ~1,700 holds loaded.
func _check_hold_lookup() -> void:
	var holds := root.get_tree().get_nodes_in_group("holds")
	var face: Hold = holds[holds.size() / 2]
	var t0 := Time.get_ticks_usec()
	var n := 0
	for i in 2000:
		n += Hold.near(face.global_position + Vector3(0.1, 0.2, 0.1), 0.6).size()
	var per := float(Time.get_ticks_usec() - t0) / 2000.0
	t0 = Time.get_ticks_usec()
	for i in 200:
		for node in root.get_tree().get_nodes_in_group("holds"):
			n += int((node as Hold).global_position.distance_to(face.global_position) < 0.6)
	var old := float(Time.get_ticks_usec() - t0) / 200.0
	print("    %d holds: lookup %.1f us (looping over all of them: %.0f us)" % [holds.size(), per, old])
	_check(Hold.near(face.global_position, 0.05).has(face), "the hold grid finds a hold")
	_check(per * 10.0 < old, "hold lookups are at least 10x faster than looping over every hold")


# --- Helpers --------------------------------------------------------------------

## A patch of the start clearing with nothing standing on it, for test ramps.
func _clear_spot() -> Vector3:
	var box := BoxShape3D.new()
	box.size = Vector3(10, 12, 14)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.collision_mask = 1
	for x in range(-40, 41, 10):
		for z in range(15, 66, 10):
			query.transform.origin = Vector3(x, 6.3, z - 5.0)
			if _space().intersect_shape(query, 1).is_empty():
				return Vector3(x, 0, z)
	_check(false, "found a clear spot for the test ramps")
	return Vector3(0, 0, 40)

## Horizontal direction into the cliff of this level (towards its middle).
func _into(level: int, from: Vector3) -> Vector3:
	var c := WorldTerrain.MOUNTAIN + WorldTerrain.LEVEL_OFFSET[level]
	return Vector3(c.x - from.x, 0, c.y - from.z).normalized()


## Puts the player against the cliff above this foot point and grabs it.
func _grab_cliff(level: int, foot: Vector3) -> bool:
	if _c.active:
		_c.let_go()
	_player.debug_move = Vector2.ZERO
	var into := _into(level, foot)
	var hit := _space().intersect_ray(PhysicsRayQueryParameters3D.create(foot + Vector3.UP * 2.5, foot + Vector3.UP * 2.5 + into * 15.0, 1))
	if hit.is_empty():
		return false
	var at: Vector3 = hit["position"] - into * 0.45
	at.y = _terrain.height_at(at.x, at.z) + 0.05
	_player.teleport(at)
	_player.velocity = Vector3.ZERO
	await _frames(3)
	var n: Vector3 = hit["normal"]
	# Landing against steep rock may already have caught hold, by itself.
	return _c.try_grab(-Vector3(n.x, 0, n.z).normalized(), false) or _c.active


## Holds this input until the climber stands (or falls, or stops moving).
func _climb_until_done(input: Vector2, max_sec: float) -> String:
	_player.debug_move = input
	var last := _c.torso()
	var still := 0.0
	var start_y := _player.global_position.y
	for i in _sec(max_sec):
		await physics_frame
		if not _c.active:
			_player.debug_move = Vector2.ZERO
			await _frames(_sec(1.0))
			if _c.active:
				return "regrabbed"
			return "stood" if _player.is_on_floor() and _player.global_position.y > start_y - 10.0 else "fell"
		var p := _c.torso()
		still = still + 1.0 / Engine.physics_ticks_per_second if p.distance_to(last) < 0.02 else 0.0
		last = p
		if still > 2.0:
			_player.debug_move = Vector2.ZERO
			return "stuck"
	_player.debug_move = Vector2.ZERO
	return "timed out"


## A flat ramp rising away from the player (towards -z) at this angle.
func _ramp(at: Vector3, deg: float, height: float) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	var length := height / sin(deg_to_rad(deg))
	box.size = Vector3(6.0, 0.4, length)
	shape.shape = box
	body.add_child(shape)
	_main.add_child(body)
	body.global_transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(deg)), at + Vector3(0, height * 0.5, -height * 0.5 / tan(deg_to_rad(deg))))
	return body


func _space() -> PhysicsDirectSpaceState3D:
	return (_main as Node3D).get_world_3d().direct_space_state


func _sec(s: float) -> int:
	return int(s * Engine.physics_ticks_per_second)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		_failures.append(what)
