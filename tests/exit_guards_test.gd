extends SceneTree
## Rivals contest the exit: once the storm warning shows, armed roamers gather at the open
## exit tower and stay near it. Run: godot --headless --path . --script res://tests/exit_guards_test.gd

var _fails := 0


func _init() -> void:
	var tn: Tuning = load("res://tuning/tuning.tres")
	tn.god_mode = false
	tn.infinite_grip = false
	tn.rival_roamers = 6
	tn.rival_exit_guards = 2
	_run.call_deferred()


func _run() -> void:
	var inv: Node = root.get_node("Inventory")
	inv.profile_path = "user://test_profile.cfg"
	root.get_node("MapData").set("path", "user://test_map.cfg")
	inv.reset_profile()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(60)
	var world: CombatWorld = main.get_node("CombatWorld")
	var deadline := 0
	while world.roamers.is_empty() and deadline < 600:
		await _frames(10)
		deadline += 10
	_check(not world.roamers.is_empty(), "there are roamers (%d)" % world.roamers.size())
	var foot := world.exit_foot()
	_check(foot != Vector3.INF, "the open exit has a foot")
	_check(not world._guards_done, "no guards before the storm warning")
	var storm: Storm = main.get_node("Storm")
	storm.elapsed = storm.tuning.storm_start_sec - 30.0
	await _frames(10)
	_check(world._guards_done, "the warning sends the guards")
	var guards := world.roamers.filter(func(b: RivalBot) -> bool: return b.brain.guard_home != Vector3.INF)
	_check(guards.size() == 2, "two guards (%d)" % guards.size())
	for g: RivalBot in guards:
		var d := Vector2(g.body.global_position.x - foot.x, g.body.global_position.z - foot.z).length()
		_check(d < 20.0, "a guard stands by the exit (%.1f m)" % d)
		_check(g.weapon != &"" and g.has_ammo(), "and is armed")
	var others := world.roamers.filter(func(b: RivalBot) -> bool: return b.brain.guard_home == Vector3.INF)
	_check(others.size() == world.roamers.size() - 2, "the rest keep roaming")
	print("EXIT GUARDS TEST PASSED" if _fails == 0 else "EXIT GUARDS TEST FAILED (%d)" % _fails)
	quit(_fails)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, what: String) -> void:
	if ok:
		print("  ok: ", what)
	else:
		_fails += 1
		print("  FAIL: ", what)
