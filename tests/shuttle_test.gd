extends SceneTree
## Headless test for the Canyon Shuttle road tunnels. Run from the project folder:
##   godot --headless --path . --script res://tests/shuttle_test.gd

var _failures: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.get_node("Inventory").set("profile_path", "user://test_profile.cfg")
	root.get_node("Inventory").call("reset_profile")
	var scene: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 5:
		await process_frame
	var wallet: Node = root.get_node("Wallet")
	var inv: Node = root.get_node("Inventory")
	var terrain: Node = scene.get_node("Terrain")
	_check(terrain.shuttles.size() == 2, "two road tunnels (%d)" % terrain.shuttles.size())
	for t in terrain.shuttles:
		print("  tunnel ", t.name, " at ", t.global_position, " facing ", -t.global_basis.z)
		_check(t.driver != null, "%s has a driver" % t.name)
	if terrain.shuttles.is_empty() or terrain.shuttles[0].driver == null:
		_finish()
		return
	var d: Node = terrain.shuttles[0].driver
	_check(d.is_in_group(&"interactables"), "the driver can be talked to")
	_check(d.fare() == 120, "default fare is 120 Bolts")

	# Paying: pack Bolts go first, then the wallet. Too poor changes nothing.
	wallet.money = 100
	_check(not d.pay(), "100 Bolts can't cover 120")
	_check(wallet.money == 100, "a refused fare costs nothing")
	wallet.money = 200
	_check(d.pay() and wallet.money == 80, "the fare comes out of the wallet (%d left)" % wallet.money)
	inv.add_to(0, &"bolts", 50)  # 0 = PACK
	wallet.money = 100
	_check(d.pay(), "pack Bolts plus wallet cover the fare")
	_check(inv.count_in(0, &"bolts") == 0 and wallet.money == 30,
		"pack Bolts are spent first (wallet %d)" % wallet.money)
	_finish()


func _finish() -> void:
	if _failures.is_empty():
		print("SHUTTLE TEST PASSED")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)
		printerr("  x ", what)
	else:
		print("  ok ", what)
