extends SceneTree
## The extraction finale: topping out the open tower lights the beacon and you must hold
## the pad for extract_hold_sec; stepping off resets it; a hold of 0 extracts at once. Run:
##   godot --headless --path . --script res://tests/finale_test.gd

var _fails := 0


func _init() -> void:
	var tn: Tuning = load("res://tuning/tuning.tres")
	tn.god_mode = false
	tn.infinite_grip = false
	tn.fly_enabled = false
	tn.noclip = false
	tn.rival_roamers = 0
	_run.call_deferred()


func _run() -> void:
	var inv: Node = root.get_node("Inventory")
	inv.profile_path = "user://test_profile.cfg"
	root.get_node("MapData").set("path", "user://test_map.cfg")
	inv.reset_profile()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(20)
	var player: Player = main.get_node("Player")
	var climber: Climber = main.get_node("Climber")
	climber.tuning.extract_hold_sec = 2.0
	var tower: ClimbFace
	for f: ClimbFace in get_nodes_in_group("climb_faces"):
		if f.is_extraction:
			tower = f
	var pad := tower.top_point() + Vector3(0, 0.7, 0) - tower.global_basis.z * 2.5
	player.teleport(pad)
	await _frames(30)
	_check(not main.finished, "topping out does not extract at once")
	_check(float(main.get("_hold_t")) > 0.0, "the hold timer runs on the pad")
	# Step off before it finishes: the timer resets.
	player.teleport(Vector3(0, 0.05, 60.0))
	await _frames(30)
	_check(not main.finished and float(main.get("_hold_t")) == 0.0, "leaving the pad resets the hold")
	# Stay the whole time.
	player.teleport(pad)
	await _frames(int(3.0 * Engine.physics_ticks_per_second))
	_check(main.finished, "holding the pad for the full time extracts")
	print("FINALE TEST PASSED" if _fails == 0 else "FINALE TEST FAILED (%d)" % _fails)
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
