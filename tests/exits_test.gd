extends SceneTree
## The three summit exits: exactly one is open per run, all three are the same wall, and a
## steady bot loses the same grip on each, so none is easier. Run:
##   godot --headless --path . --script res://tests/exits_test.gd
## Optional: `-- 2` forces exit 2 (0 to 2) to be the open one.

var _failures: PackedStringArray = []
var _checks := 0
var _player: Player
var _c: Climber
var _combat: Combat


func _initialize() -> void:
	# Orange's own tuning.tres may have cheats on; tests check the real rules.
	var _cheat_t: Tuning = load("res://tuning/tuning.tres")
	_cheat_t.god_mode = false
	_cheat_t.infinite_grip = false
	_cheat_t.fly_enabled = false
	_cheat_t.noclip = false
	_run.call_deferred()


func _run() -> void:
	var inv: Node = root.get_node("Inventory")
	inv.profile_path = "user://test_profile.cfg"
	root.get_node("MapData").set("path", "user://test_map.cfg")
	inv.reset_profile()
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		MapStages.force_open = int(args[0]) + 1
	# Roaming rivals wander into caves and shoot the bot climber; they have their own test.
	(load("res://tuning/tuning.tres") as Tuning).rival_roamers = 0
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(20)
	_player = main.get_node("Player")
	_c = main.get_node("Climber")
	_combat = main.get_node("CombatWorld").combat
	_combat.tuning.rival_wake_range = 0.0
	_combat.tuning.finale_gust_grip = 0.0  # gusts only hit the open exit by design; this test compares the walls
	var map: MapStages = main.get_node("MapStages")
	var towers: Array[MapStage] = []
	for s in map.stages():
		if s.get_script() != null and (s.get_script() as Script).resource_path.ends_with("stage_extraction_tower.gd"):
			towers.append(s)
	_check(towers.size() == 3, "three summit towers (%d)" % towers.size())
	var open_count := 0
	var faces: Array[ClimbFace] = []
	for t in towers:
		if t.is_open_exit():
			open_count += 1
			_check(t.stage_name == "Extraction Tower", "the open tower is the Extraction Tower")
		else:
			_check(t.stage_name != "Extraction Tower", "closed towers have their own names (%s)" % t.stage_name)
		for child in t.get_children():
			if child is ClimbFace:
				faces.append(child)
				_check((child as ClimbFace).is_extraction == t.is_open_exit(), "%s: only the open tower extracts" % t.stage_name)
	_check(open_count == 1, "exactly one open exit (%d)" % open_count)
	_check(map.stage_named("Extraction Tower") == map.stages().filter(func(s: MapStage) -> bool: return s.is_open_exit())[0], "stage_named finds the open one")
	_check(faces.size() == 3, "three exit faces")
	for f in faces:
		_check(f.grade == faces[0].grade and is_equal_approx(f.height, faces[0].height) and is_equal_approx(f.width, faces[0].width)
			and f.seed_value == faces[0].seed_value, "%s has the same grade, height, width and climb as the others" % f.route_name)
	var tops := towers.map(func(t: MapStage) -> float: return t.global_position.y)
	_check(is_equal_approx(tops.min(), tops.max()), "all three stand at the same height")

	var results: Array[Dictionary] = []
	for f in faces:
		results.append(await _climb_face(main, f))
	var lows := results.map(func(r: Dictionary) -> float: return r.lowest)
	var times := results.map(func(r: Dictionary) -> float: return r.time)
	print("lowest grip per exit %s, seconds %s" % [lows, times])
	for r in results:
		_check(r.ok, "a steady climber tops %s" % r.name)
	_check(lows.max() - lows.min() <= 2.0, "grip used is the same on all three exits (spread %.1f)" % (lows.max() - lows.min()))
	_check(times.max() - times.min() <= times.max() * 0.08, "time is the same on all three exits (%.0f to %.0f s)" % [times.min(), times.max()])
	MapStages.force_open = 0
	if _checks < 15:
		_failures.append("only %d checks ran" % _checks)
	if _failures.is_empty():
		print("EXITS TEST PASSED")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


## The same steady bot as tests/climb_economy_test.gd. Returns {name, ok, lowest, time}.
func _climb_face(main: Node, face: ClimbFace) -> Dictionary:
	var out := face.global_basis.z.normalized()
	var guide := RivalBot.new()
	root.add_child(guide)
	guide.set_physics_process(false)
	guide.climber = _c
	guide.body = _player
	guide.foot = face.global_position
	guide.out = out
	guide.height = face.height
	var rig: CameraRig = main.get_node("CameraRig")
	_c.grip = 100.0
	root.get_node("Inventory").reset_profile()
	var vitals: Node = root.get_node_or_null("Vitals")
	if vitals != null:
		vitals.call("reset")
	if _c.active:
		_c.let_go()
	var pos := face.start_point() + out * 1.0
	_player.teleport(Vector3(pos.x, maxf(pos.y, 0.05), pos.z))
	var lowest := 100.0
	var top := face.top_point()
	var started := _combat.time
	for i in 120 * 120:
		rig.yaw = 0.0
		lowest = minf(lowest, _c.grip)
		_player.debug_move = guide._steer()
		if _player.is_on_floor() and not _player.climbing and _player.global_position.y > top.y - 0.3:
			break
		await physics_frame
	_player.debug_move = Vector2.ZERO
	var ok := _player.global_position.y > top.y - 0.3
	var result := {"name": face.route_name, "ok": ok, "lowest": snappedf(lowest, 1.0), "time": _combat.time - started}
	print("%s: %s, %.0f s, lowest grip %.0f" % [face.route_name, "topped" if ok else "FELL", result.time, lowest])
	guide.queue_free()
	await _frames(40)
	return result


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures.append(what)
