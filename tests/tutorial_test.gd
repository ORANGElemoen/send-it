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

	root.get_node("Loading").min_seconds = 0.0  # no waiting on the loading screen in tests
	# A new player boots into Getting Started.
	change_scene_to_file("res://scenes/boot.tscn")
	await _frames(30)
	_check(_scene_is("res://scenes/main_menu.tscn"), "the game opens on the main menu")
	var ver := current_scene.get_node_or_null("VersionLabel") as Label
	_check(ver != null and ver.text.begins_with("v" + MainMenu.version_text()), "the menu shows the game version")
	_check(MainMenu.version_text() != "0.0.0", "project settings define a version")
	current_scene.start_game()
	await _until(func() -> bool: return not root.get_node("Loading").active, 600)
	_check(_scene_is("res://scenes/getting_started.tscn"), "Start takes a new player to Getting Started")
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

	# The belt: slot 1 is the axe, 2 is chalk (used on the spot).
	_check(inv.equipped_item() == &"climbing_axe", "belt slot 1 holds the ice axe")
	var key := InputEventAction.new()
	key.action = &"hotbar_2"
	key.pressed = true
	_gs._unhandled_input(key)
	await _until(func() -> bool: return _gs.step >= steps["AXE"], 60)
	_check(_gs.step == steps["AXE"], "pressing a belt key moves on to the ice axe")
	var dummy: TargetDummy = _gs.dummy
	var pc: PlayerCombat = _gs.combat_world.player_combat
	_check(pc.rocks == 0 and not inv.has_item(&"flare_pistol"), "rocks and the flare pistol aren't in the starter kit")
	player.teleport(dummy.global_position + Vector3(0, 0.05, 1.4))
	player.velocity = Vector3.ZERO
	await _frames(20)
	pc.swing_axe()
	await _until(func() -> bool: return dummy.hits.has(Combat.AXE), 240)
	_check(dummy.hits.has(Combat.AXE), "the ice axe hits the dummy")
	await _until(func() -> bool: return _gs.step >= steps["ROCK"], 60)
	_check(_gs.step == steps["ROCK"], "axe hit moves on to rocks")
	await _frames(int(Engine.physics_ticks_per_second * 1.2))  # hit cooldown

	# Rocks and the pistol are on the range floor: press E on them.
	_check(_gs.combat_world.pickups.size() == TrailheadBuilder.ROCK_SPOTS.size() + 1, "the range has rocks and a flare pistol to pick up")
	for spot in TrailheadBuilder.ROCK_SPOTS:
		player.teleport(spot + Vector3(0, 0.05, 0))
		player.velocity = Vector3.ZERO
		await _frames(8)
		_tap_nearest(player)
		await _frames(2)
	_check(pc.rocks == TrailheadBuilder.ROCK_SPOTS.size(), "pressing E on the rocks picks them up (%d)" % pc.rocks)
	player.teleport(Vector3(0, 0.05, TrailheadBuilder.RANGE_Z - 0.5))
	player.velocity = Vector3.ZERO
	await _frames(20)
	_check(pc.throw_rock() != null, "threw a rock from the range")
	await _until(func() -> bool: return dummy.hits.has(Combat.ROCK), 400)
	_check(dummy.hits.has(Combat.ROCK), "the rock hits the dummy")
	await _until(func() -> bool: return _gs.step >= steps["FLARE"], 60)
	_check(_gs.step == steps["FLARE"], "rock hit moves on to the flare pistol")
	await _frames(int(Engine.physics_ticks_per_second * 1.2))
	player.teleport(TrailheadBuilder.FLARE_PISTOL_SPOT + Vector3(0, 0.05, 0))
	player.velocity = Vector3.ZERO
	await _frames(8)
	_check(not inv.has_item(&"flare_pistol"), "walking over the pistol does nothing")
	_tap_nearest(player)
	await _frames(2)
	_check(inv.has_item(&"flare_pistol") and inv.has_item(&"flares"), "pressing E on the pistol picks it up with flares")
	player.teleport(Vector3(0, 0.05, TrailheadBuilder.RANGE_Z - 0.5))
	player.velocity = Vector3.ZERO
	inv.select_slot(3)  # the pistol lands in the first free belt slot
	pc.set_aiming(true, true)
	# The shot goes along the crosshair: swing the camera onto the dummy (it
	# catches up in _process, so give it real frames).
	var rig: CameraRig = _gs.get_node("CameraRig")
	rig._focus = rig._target_focus()
	rig._distance = rig._target_distance()
	for i in 8:
		await _frames(6)
		await process_frame
		await process_frame
		var ray: Array = pc._crosshair_ray()
		var fwd: Vector3 = ray[1]
		var to := (Combat.body_pos(dummy.climber) - (ray[0] as Vector3)).normalized()
		rig.yaw += wrapf(atan2(-to.x, -to.z) - atan2(-fwd.x, -fwd.z), -PI, PI)
		rig.pitch = clampf(rig.pitch + asin(to.y) - asin(fwd.y), rig.min_pitch, rig.max_pitch)
	await _frames(6)
	_check(pc.equipped == &"flare_pistol", "picked the pistol on the belt")
	_check(pc.fire_gun(), "the flare pistol hits the dummy")
	await _until(func() -> bool: return _gs.step >= steps["PACK"], 60)
	_check(_gs.step == steps["PACK"], "flare hit moves on to the pack")
	pc.set_aiming(false, true)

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
	await _frames(30)
	_check(_gs._near_van(), "standing by the van lets you get in")
	var press := InputEventAction.new()
	press.action = &"interact"
	press.pressed = true
	_gs._unhandled_input(press)
	await _until(func() -> bool: return _scene_is("res://scenes/base_camp.tscn"), 600)
	_check(_scene_is("res://scenes/base_camp.tscn"), "E at the van rides to Base Camp")
	_check(TutorialProgress.is_done(), "finishing the tutorial is saved")
	await _until(func() -> bool: return not root.get_node("Loading").active, 600)

	# Returning players boot straight into Base Camp.
	change_scene_to_file("res://scenes/boot.tscn")
	await _frames(30)
	current_scene.start_game()
	await _until(func() -> bool: return not root.get_node("Loading").active, 600)
	_check(_scene_is("res://scenes/base_camp.tscn"), "Start takes a returning player to Base Camp")

	# Base Camp's pause menu offers the tutorial again.
	var menu: Node = root.get_node("PauseMenu")
	menu.open()
	_check(menu.get("_tutorial_button").visible, "the pause menu in Base Camp offers Replay Tutorial")
	menu.replay_tutorial()
	await _until(func() -> bool: return _scene_is("res://scenes/getting_started.tscn"), 600)
	await _frames(30)
	_check(_scene_is("res://scenes/getting_started.tscn") and not paused, "Replay Tutorial opens Getting Started, unpaused")

	# N skips one step at a time, up to the van.
	_gs = current_scene
	var next := InputEventAction.new()
	next.action = &"tutorial_next"
	next.pressed = true
	_check(_gs.step == 0, "a replayed tutorial starts at step 1")
	_gs._unhandled_input(next)
	await _until(func() -> bool: return _gs.step == 1, 60)
	_check(_gs.step == 1, "N skips to the next step")
	for i in 12:
		_gs._unhandled_input(next)
		await _frames(2)
	await _until(func() -> bool: return _gs.step == _gs.Step.VAN, 60)
	_check(_gs.step == _gs.Step.VAN, "N stops at the van step (step %d)" % _gs.step)
	_gs._unhandled_input(next)
	await _frames(5)
	_check(_gs.step == _gs.Step.VAN and _scene_is("res://scenes/getting_started.tscn"), "N at the van does nothing")

	# A missed rock still counts: pick one up and throw it at the wall.
	_gs.step = _gs.Step.ROCK
	var pc2: PlayerCombat = _gs.combat_world.player_combat
	var p2: Player = _gs.player
	p2.teleport(TrailheadBuilder.ROCK_SPOTS[0] + Vector3(0, 0.05, 0))
	await _frames(10)
	_tap_nearest(p2)
	await _frames(2)
	_check(pc2.rocks > 0, "rocks are picked up in a replayed tutorial")
	_gs._rock_thrown = false
	_check(pc2.throw_rock() != null, "threw a rock at nothing")
	await _until(func() -> bool: return _gs._done(_gs.Step.ROCK), 120)
	_check(_gs._done(_gs.Step.ROCK), "a thrown rock completes the rock step even if it misses")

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


## Presses E on the closest interactable (what the Interactor does for a player).
func _tap_nearest(who: Node3D) -> void:
	var best: Node = null
	var best_d := 2.0
	for n in get_nodes_in_group(&"interactables"):
		if n is Node3D and n.is_visible_in_tree() and n.has_method(&"interact_tap"):
			var d: float = (n as Node3D).global_position.distance_to(who.global_position)
			if d < best_d:
				best_d = d
				best = n
	if best != null:
		best.call(&"interact_tap", who, null)
