extends SceneTree
## Headless test of the route pitches (dyno, roof, slab) on the Proving Wall: a bot climbs it,
## (RivalBot leaps when it is stuck under the smooth dyno band). Run:
##   godot --headless --path . --script res://tests/pitches_test.gd
## Prints a progress line every 2 s of game time.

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
	var world: Node = main.get_node("CombatWorld")
	var player: Player = main.get_node("Player")
	var c: Climber = main.get_node("Climber")
	world.combat.tuning.rival_wake_range = 0.0
	var face: ClimbFace
	for f in get_nodes_in_group("climb_faces"):
		if (f as ClimbFace).route_name == "Proving Wall":
			face = f
	_check(face != null, "the Proving Wall exists")
	if face == null:
		quit(1)
		return
	var pitches := RoutePitches.plan(face.pitch_plan, face.height)
	_check(pitches.size() == 6, "the plan has 6 pitches")
	_check(RoutePitches.z_at(pitches, 17.9) > 1.5, "the roof sticks out")
	_check(RoutePitches.z_at(pitches, 23.9) < -1.0, "the slab leans back")
	var out := face.global_basis.z.normalized()
	var guide := RivalBot.new()
	root.add_child(guide)
	guide.set_physics_process(false)
	guide.climber = c
	guide.body = player
	guide.foot = face.global_position
	guide.out = out
	guide.height = face.height
	var rig: CameraRig = main.get_node("CameraRig")
	var top := face.top_point()
	var pos := face.start_point() + out * 1.0
	player.teleport(Vector3(pos.x, maxf(pos.y, 0.05), pos.z))
	c.grip = 100.0
	root.get_node("Inventory").reset_profile()
	var vitals: Node = root.get_node_or_null("Vitals")
	if vitals != null:
		vitals.call("reset")
	var lowest := 100.0
	var ok := false
	var max_y := 0.0
	for i in 120 * 240:
		rig.yaw = 0.0
		c.grip = maxf(c.grip, 0.0)
		var mv: Vector2 = guide._steer()
		var y := player.global_position.y - face.global_position.y
		max_y = maxf(max_y, y)
		lowest = minf(lowest, c.grip)
		# Off the wall (ground or a ledge), wait for the grip to come back before climbing on.
		if not player.climbing and c.grip_ratio() < 0.75:
			mv = Vector2.ZERO
		player.debug_move = mv
		if i % 240 == 0:
			print("t=%3ds y=%5.1f grip=%3.0f climbing=%s" % [i / 120, y, c.grip, player.climbing])
		if player.is_on_floor() and not player.climbing and player.global_position.y > top.y - 0.3:
			ok = true
			break
		await physics_frame
	print("max height %.1f, lowest grip %.0f" % [max_y, lowest])
	_check(ok, "the bot topped the Proving Wall (%.1f of %.0f m)" % [max_y, face.height])
	if _failures.is_empty():
		print("PITCHES TEST PASSED")
		quit(0)
	else:
		print("PITCHES TEST FAILED: %d" % _failures.size())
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

