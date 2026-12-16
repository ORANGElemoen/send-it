extends SceneTree
## Headless test for Getting Started. Run from the project folder:
##   godot --headless --path . --script res://tests/tutorial_test.gd
## Plays the tutorial through: walks, jumps the log, climbs the practice wall,
## hits the dummy with the axe, a rock and a flare, opens the pack and rides
## the van to Base Camp. Then checks the boot scene and the skip key.

var _failures: PackedStringArray = []
## Untyped: scripts that use autoloads can't be named here, tests compile first.
var _gs: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# Never touch the real saves.
	var inv: Node = root.get_node("Inventory")
	inv.profile_path = "user://test_profile.cfg"
	inv.reset_profile()
	TutorialProgress.path = "user://test_progress.cfg"
	TutorialProgress.set_done(false)

	# A new player boots into Getting Started.
	change_scene_to_file("res://scenes/boot.tscn")
	await _frames(30)
	_check(_scene_is("res://scenes/getting_started.tscn"), "a new player starts in Getting Started")
	_gs = current_scene
	await _frames(30)
	var player: Player = _gs.player
	var steps := _gs.Step as Dictionary
	_check(player.is_on_floor(), "player stands on the gully floor")
	_check(_gs.step == steps["MOVE"], "first step: look around and move")
	_check(_gs.hud.card.visible, "the tutorial card is showing")
	_check(_gs.get_node("CombatWorld").bots.is_empty(), "no AI rivals in the tutorial")

	# Walk up the gully.
	player.debug_move = Vector2(0, -1)
	await _until(func() -> bool: return _gs.step > steps["MOVE"], 600)
	_check(_gs.step == steps["SPRINT"], "walking 4 m moves on to sprint (step %d)" % _gs.step)
	_gs._sprint_t = 5.0  # bots can't hold Shift
	await _until(func() -> bool: return _gs.step == steps["JUMP"], 60)
	_check(_gs.step == steps["JUMP"], "sprinting moves on to the log jump")
	await _until(func() -> bool: return player.global_position.z < TrailheadBuilder.LOG_Z + 1.6, 600)
	player.jump()
	await _until(func() -> bool: return player.global_position.z < TrailheadBuilder.LOG_Z - 1.0, 400)
	_check(player.global_position.z < TrailheadBuilder.LOG_Z - 1.0, "jumped over the log (z %.1f)" % player.global_position.z)
	await _until(func() -> bool: return _gs.step >= steps["CLIMB"], 60)
	_check(_gs.step == steps["CLIMB"], "over the log: grab the wall")

	# Climb the practice wall.
	await _until(func() -> bool: return player.climbing, 900)
	_check(player.climbing, "walking into the practice wall starts climbing")
	await _until(func() -> bool: return _gs.step >= steps["TOP_OUT"], 60)
	_check(_gs.step == steps["TOP_OUT"], "climbing moves on to top out")
	await _until(func() -> bool: return _gs.step >= steps["BELT"], 2400)
	_check(_gs.step == steps["BELT"], "topping out the wall moves on to the belt (y %.1f)" % player.global_position.y)
	# Walk over the top and down the ramp.
	await _until(func() -> bool: return player.global_position.z < TrailheadBuilder.RAMP_END_Z, 1200)
	_check(player.global_position.z < TrailheadBuilder.RAMP_END_Z and player.global_position.y < 0.5,
		"walked over the top and down the ramp (%s)" % player.global_position)
	player.debug_move = Vector2.ZERO

	# The belt, then the dummy.
	inv.select_slot(3)  # an empty slot: hands down
	await _until(func() -> bool: return _gs.step >= steps["AXE"], 60)
	_check(_gs.step == steps["AXE"], "picking a belt slot moves on to the ice axe")
	var dummy: TargetDummy = _gs.dummy
	var pc: PlayerCombat = _gs.combat_world.player_combat
	player.teleport(dummy.global_position + Vector3(0, 0.05, 1.4))
	player.velocity = Vector3.ZERO
	await _frames(20)
	inv.select_slot(0)
	_check(pc.equipped == &"climbing_axe", "slot 1 is the ice axe")
	pc.use_equipped()  # left click
	await _until(func() -> bool: return dummy.hits.has(Combat.AXE), 240)
	_check(dummy.hits.has(Combat.AXE), "the ice axe hits the dummy")
	await _until(func() -> bool: return _gs.step >= steps["ROCK"], 60)
	_check(_gs.step == steps["ROCK"], "axe hit moves on to rocks")
	await _frames(int(Engine.physics_ticks_per_second * 1.2))  # hit cooldown
	_check(pc.throw_rock() == null, "no rock to throw until you pick one up")
	for p: WeaponPickup in _gs.combat_world.pickups:
		if p.item_id == &"rocks":
			player.teleport(p.global_position + Vector3(0, 0.05, 0))
			await _frames(10)
			break
	_check(pc.rocks >= 1, "walking over the rocks picks them up (%d)" % pc.rocks)
	player.teleport(Vector3(0, 0.05, TrailheadBuilder.RANGE_Z - 0.5))
	player.velocity = Vector3.ZERO
	await _frames(20)
	_check(pc.throw_rock() != null, "threw a rock from the range")
	await _until(func() -> bool: return dummy.hits.has(Combat.ROCK), 400)
	_check(dummy.hits.has(Combat.ROCK), "the rock hits the dummy")
	await _until(func() -> bool: return _gs.step >= steps["FLARE"], 60)
	await _frames(int(Engine.physics_ticks_per_second * 1.2))
	for p: WeaponPickup in _gs.combat_world.pickups:
		if p.item_id == &"flare_pistol":
			player.teleport(p.global_position + Vector3(0, 0.05, 0))
			await _frames(10)
			break
	_check(pc.ammo > 0, "the flare pistol pickup gives flares (%d)" % pc.ammo)
	player.teleport(Vector3(0, 0.05, TrailheadBuilder.RANGE_Z - 0.5))
	player.velocity = Vector3.ZERO
	for i in 5:
		if (inv.slots(3)[i] as Dictionary).get("id", &"") == &"flare_pistol":
			inv.select_slot(i)
	pc.set_aiming(true, true)
	var cam_rig: CameraRig = _gs.get_node("CameraRig")
	await _frames(240)  # the camera eases over from where you were
	for i in 8:
		await _frames(6)
		var ray: Array = pc._crosshair_ray()
		var fwd: Vector3 = ray[1]
		var to := (Combat.body_pos(dummy.climber) - (ray[0] as Vector3)).normalized()
		cam_rig.yaw += wrapf(atan2(-to.x, -to.z) - atan2(-fwd.x, -fwd.z), -PI, PI)
		cam_rig.pitch = clampf(cam_rig.pitch + asin(to.y) - asin(fwd.y), cam_rig.min_pitch, cam_rig.max_pitch)
	_check(pc.fire_gun(), "the flare pistol hits the dummy")
	pc.set_aiming(false, true)
	await _until(func() -> bool: return _gs.step >= steps["PACK"], 60)
	_check(_gs.step == steps["PACK"], "flare hit moves on to the pack")

	# Open and close the inventory.
	var screen: Node = _find_inventory_screen()
	_check(screen != null, "the tutorial has an inventory screen")
	if screen != null:
		screen.call(&"toggle")
		await _frames(5)
		screen.call(&"toggle")
	await _until(func() -> bool: return _gs.step >= steps["VAN"], 60)
	_check(_gs.step == steps["VAN"], "opening the pack moves on to the van")

	# Ride to Base Camp.
	player.teleport(TrailheadBuilder.VAN_POS + Vector3(0, 0.05, 4.0))
	await _frames(10)
	_check(_gs._near_van(), "standing by the van lets you get in")
	var press := InputEventAction.new()
	press.action = &"interact"
	press.pressed = true
	_gs._unhandled_input(press)
	await _until(func() -> bool: return _scene_is("res://scenes/base_camp.tscn"), 600)
	_check(_scene_is("res://scenes/base_camp.tscn"), "E at the van rides to Base Camp")
	_check(TutorialProgress.is_done(), "finishing the tutorial is saved")

	# Returning players boot straight into Base Camp.
	change_scene_to_file("res://scenes/boot.tscn")
	await _frames(30)
	_check(_scene_is("res://scenes/base_camp.tscn"), "a returning player starts in Base Camp")

	# Base Camp's pause menu offers the tutorial again.
	var menu: Node = root.get_node("PauseMenu")
	menu.open()
	_check(menu.get("_tutorial_button").visible, "the pause menu in Base Camp offers Replay Tutorial")
	menu.replay_tutorial()
	await _frames(30)
	_check(_scene_is("res://scenes/getting_started.tscn") and not paused, "Replay Tutorial opens Getting Started, unpaused")

	# Holding Enter skips the tutorial.
	TutorialProgress.set_done(false)
	change_scene_to_file("res://scenes/getting_started.tscn")
	await _frames(30)
	Input.action_press(&"skip_tutorial")
	await _until(func() -> bool: return _scene_is("res://scenes/base_camp.tscn"), 900)
	Input.action_release(&"skip_tutorial")
	_check(_scene_is("res://scenes/base_camp.tscn"), "holding Enter skips to Base Camp")
	_check(TutorialProgress.is_done(), "skipping is saved too")

	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_progress.cfg"))
	if _failures.is_empty():
		print("TUTORIAL TEST PASSED")
	else:
		print("TUTORIAL TEST FAILED")
		for f in _failures:
			print("  - " + f)
	quit(0 if _failures.is_empty() else 1)


func _find_inventory_screen() -> Node:
	for child in _gs.get_children():
		if child is CanvasLayer and child.has_method(&"toggle"):
			return child
	return null


func _scene_is(path: String) -> bool:
	return current_scene != null and current_scene.scene_file_path == path


func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		_failures.append(what)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _until(cond: Callable, max_frames: int) -> void:
	for i in max_frames:
		if cond.call():
			return
		await physics_frame
