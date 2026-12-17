extends SceneTree
## The soft storm: the safe zone closes on schedule, depth builds past the wall, and
## grip drain, fog and rival throws respond. Run: godot --headless --path . --script res://tests/storm_test.gd

var _failures: PackedStringArray = []
var _checks := 0


func _initialize() -> void:
	# Orange's own tuning.tres may have cheats on; tests check the real rules.
	var _cheat_t: Tuning = load("res://tuning/tuning.tres")
	_cheat_t.god_mode = false
	_cheat_t.infinite_grip = false
	_cheat_t.fly_enabled = false
	_cheat_t.noclip = false
	_run.call_deferred()


func _run() -> void:
	var tuning: Tuning = load("res://tuning/tuning.tres")
	var old := [tuning.storm_start_sec, tuning.storm_close_sec]
	tuning.storm_start_sec = 10.0
	tuning.storm_close_sec = 20.0
	var player := Node3D.new()
	root.add_child(player)
	var storm := Storm.new()
	storm.player = player
	storm.center = Vector3(100, 0, 0)
	storm.tuning = tuning
	root.add_child(storm)
	_check(storm.radius_at(0.0) > 1.0e6, "no zone before the storm starts")
	_check(is_equal_approx(storm.radius_at(10.0), tuning.storm_start_radius), "zone starts at the start radius")
	_check(is_equal_approx(storm.radius_at(30.0), tuning.storm_end_radius), "zone ends at the end radius")
	_check(storm.radius_at(20.0) < storm.radius_at(15.0), "zone keeps shrinking")
	_check(storm.depth_for(100.0, 200.0) == 0.0, "inside the zone: no storm")
	_check(is_equal_approx(storm.depth_for(500.0, 200.0), 1.0), "far outside: full storm")
	_check(is_equal_approx(storm.throw_boost(), 1.0), "no throw boost outside the storm")
	# Run the clock: far from the exit after the zone has closed.
	player.global_position = Vector3(-300, 0, 0)
	for i in 60 * 40:
		storm.call(&"_process", 1.0 / 60.0)
	_check(storm.depth() > 0.99, "deep in the storm after it has closed (%.2f)" % storm.depth())
	_check(storm.throw_boost() > 1.9, "rivals throw faster in the storm")
	# Back at the exit it clears.
	player.global_position = Vector3(100, 0, 0)
	for i in 60 * 5:
		storm.call(&"_process", 1.0 / 60.0)
	_check(storm.depth() < 0.01, "at the exit the storm clears")
	# Drain: stamina falls, health falls to the floor and stops.
	var vit: Node = root.get_node("Vitals")
	player.global_position = Vector3(-300, 0, 0)
	for i in 60 * 40:
		storm.call(&"_process", 1.0 / 60.0)
	vit.call(&"reset")
	var hp0: float = vit.get(&"health")
	var st0: float = vit.get(&"stamina")
	for i in 60 * 10:
		storm.call(&"_process", 1.0 / 60.0)
	_check(float(vit.get(&"stamina")) < st0 - 10.0, "stamina drains in the storm (%.0f)" % float(vit.get(&"stamina")))
	_check(float(vit.get(&"health")) < hp0, "health ticks down in the storm")
	_check(storm.severity() > 2.0, "the closed storm bites harder than the first edge")
	for i in 60 * 400:
		storm.call(&"_process", 1.0 / 60.0)
	_check(float(vit.get(&"health")) >= tuning.storm_health_floor - 0.01, "health never drops below the floor")
	_check(not bool(vit.get(&"is_downed")), "the storm alone does not down you")
	vit.call(&"reset")
	player.global_position = Vector3(100, 0, 0)
	for i in 60 * 5:
		storm.call(&"_process", 1.0 / 60.0)
	var hp1: float = vit.get(&"health")
	for i in 60 * 5:
		storm.call(&"_process", 1.0 / 60.0)
	_check(is_equal_approx(float(vit.get(&"health")), hp1), "no drain at the exit")
	storm.stop()
	_check(not storm.running, "stop ends the storm")
	# The world clock keeps running while you are away from the canyon.
	_check(is_equal_approx(DayNight.advanced_hour(9.0, 600.0, 20.0), 21.0), "10 minutes in camp is 12 hours with a 20 minute day")
	_check(is_equal_approx(DayNight.advanced_hour(20.0, 600.0, 20.0), 8.0), "the hour wraps past midnight")
	_check(is_equal_approx(DayNight.advanced_hour(9.0, 0.0, 20.0), 9.0), "no time, no change")
	_check(is_equal_approx(DayNight.advanced_hour(9.0, 600.0, 0.0), 9.0), "no cycle, no change")
	# Extracting does not end the storm: it runs on how long you have been out.
	var inv: Node = root.get_node("Inventory")
	inv.profile_path = "user://test_profile.cfg"
	root.get_node("MapData").set("path", "user://test_map.cfg")
	storm.remove_from_group(&"storm")  # the canyon has its own
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 30:
		await physics_frame
	var live := main.get_node("Storm") as Storm
	_check(live != null and live.running, "the storm runs in the canyon")
	main.call(&"_on_extracted")
	_check(main.get("finished") == true, "the run is extracted")
	_check(live.running, "the storm keeps going after you extract")
	tuning.storm_start_sec = old[0]
	tuning.storm_close_sec = old[1]
	if _checks < 22:
		_failures.append("only %d checks ran" % _checks)
	if _failures.is_empty():
		print("STORM TEST PASSED")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures.append(what)
