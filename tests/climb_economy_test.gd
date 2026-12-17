extends SceneTree
## Headless climbing-economy test: a steady climber (no hesitating, rests only on
## ledges) should be able to top every stage wall, and the harder walls should
## really use up their grip. Run from the project folder:
##   godot --headless --path . --script res://tests/climb_economy_test.gd

var _failures: PackedStringArray = []
var _player: Player
var _c: Climber
var _combat: Combat
var _results := {}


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
	# Roaming rivals wander into caves and shoot the bot climber; they have their own test.
	(load("res://tuning/tuning.tres") as Tuning).rival_roamers = 0
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(20)
	var world: Node = main.get_node("CombatWorld")
	_player = main.get_node("Player")
	_c = main.get_node("Climber")
	_combat = world.combat
	_combat.tuning.rival_wake_range = 0.0
	# The soft storm starts after 10 minutes of run time and drains grip faster; this test is
	# long enough to reach it, so switch it off (tests/storm_test.gd covers it).
	_combat.tuning.storm_start_sec = 100000.0
	await _check_loose_hold(main)
	# Optional: `-- Last` climbs only walls whose name contains "Last".
	var only := "" if OS.get_cmdline_user_args().is_empty() else OS.get_cmdline_user_args()[0]
	for node in get_nodes_in_group("climb_faces"):
		if only == "" or (node as ClimbFace).route_name.contains(only):
			await _climb_face(main, node as ClimbFace)
	for grade in [1, 2, 3]:
		print("grade %d: lowest grip per wall %s" % [grade, _results.get(grade, [])])
	var easy: Array = _results.get(1, [100.0])
	var hard: Array = _results.get(3, [100.0])
	if only != "":
		quit(0 if _failures.is_empty() else 1)
		return
	_check((hard.min() as float) < 45.0, "the hardest walls use most of your grip (lowest %.0f)" % hard.min())
	_check((easy.min() as float) > (hard.min() as float), "easy walls are easier than hard ones")
	if _failures.is_empty():
		print("CLIMB ECONOMY TEST PASSED")
		quit(0)
	else:
		print("CLIMB ECONOMY TEST FAILED: %d" % _failures.size())
		quit(1)


## A loose hold crumbles after a hand takes it, can't be grabbed, then grows back.
func _check_loose_hold(main: Node) -> void:
	var h := Hold.new()
	h.type = Hold.Type.LOOSE
	main.add_child(h)
	h.global_position = Vector3(300, 50, 300)
	_check(Hold.near(h.global_position, 0.5).has(h), "a loose hold can be grabbed")
	h.touched(0.2, 0.4)
	await _frames(10)
	_check(not h.crumbled, "a loose hold holds for a moment")
	await _frames(40)
	_check(h.crumbled and not Hold.near(h.global_position, 0.5).has(h), "then it crumbles and can't be grabbed")
	await _frames(80)
	_check(not h.crumbled and Hold.near(h.global_position, 0.5).has(h), "and grows back")
	h.queue_free()
	var plain := Hold.new()
	plain.type = Hold.Type.EDGE
	main.add_child(plain)
	plain.touched(0.1, 0.1)
	await _frames(30)
	_check(not plain.crumbled, "ordinary holds never crumble")
	plain.queue_free()


func _climb_face(main: Node, face: ClimbFace) -> void:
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
	# Each wall starts fresh: the steady climber chalks up as it climbs, and chalk used
	# on one wall made the next (easier) wall look hard.
	root.get_node("Inventory").reset_profile()
	var vitals: Node = root.get_node_or_null("Vitals")
	if vitals != null:
		vitals.call("reset")
	if _c.active:
		_c.let_go()
	var pos := face.start_point() + out * 1.0
	_player.teleport(Vector3(pos.x, pos.y + 0.05 if pos.y < -1.0 else maxf(pos.y, 0.05), pos.z))
	var lowest := [100.0]
	var top := face.top_point()
	var started := _combat.time
	for i in 120 * 90:
		rig.yaw = 0.0
		lowest[0] = minf(lowest[0], _c.grip)
		_player.debug_move = guide._steer()
		if _player.is_on_floor() and not _player.climbing and _player.global_position.y > top.y - 0.3:
			break
		await physics_frame
	_player.debug_move = Vector2.ZERO
	var ok := _player.global_position.y > top.y - 0.3
	print("%s (grade %d, %.0f m): %s, %.0f s, lowest grip %.0f" % [face.route_name, face.grade, face.height, "topped" if ok else "FELL", _combat.time - started, lowest[0]])
	_check(ok, "a steady climber can top %s" % face.route_name)
	if not _results.has(face.grade):
		_results[face.grade] = []
	_results[face.grade].append(snappedf(lowest[0], 1.0))
	guide.queue_free()
	await _frames(40)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, what: String) -> void:
	if ok:
		print("  ok: ", what)
	else:
		print("  FAIL: ", what)
		_failures.append(what)
