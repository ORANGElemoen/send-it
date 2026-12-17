extends SceneTree
## The soft storm: the safe zone closes on schedule, depth builds past the wall, and
## grip drain, fog and rival throws respond. Run: godot --headless --path . --script res://tests/storm_test.gd

var _failures: PackedStringArray = []
var _checks := 0


func _initialize() -> void:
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
	storm.stop()
	_check(not storm.running, "stop ends the storm")
	tuning.storm_start_sec = old[0]
	tuning.storm_close_sec = old[1]
	if _checks < 10:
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
