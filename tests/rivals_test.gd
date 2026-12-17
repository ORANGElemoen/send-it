extends SceneTree
## Headless test for roaming, looting rivals, loot containers and race challenges:
##   godot --headless --path . --script res://tests/rivals_test.gd
## Must print RIVALS TEST PASSED.

var _failures: PackedStringArray = []
var _world: Node
var _player: Player
var _c: Climber


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var inv: Node = root.get_node("Inventory")
	inv.profile_path = "user://test_profile.cfg"
	root.get_node("MapData").set("path", "user://test_map.cfg")
	inv.reset_profile()

	# The world is built a slice at a time behind the loading screen: rivals must wait for
	# it (they used to be made too early, so only the start wall had one).
	var fake := GDScript.new()
	fake.source_code = "extends Node\nvar building := true\n"
	fake.reload()
	var stage := Node.new()
	stage.set_script(fake)
	stage.add_to_group("map_stages")
	root.add_child(stage)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(30)
	_world = main.get_node("CombatWorld")
	_check(_world.bots.is_empty(), "no rivals are made while the world is still building")
	stage.set("building", false)
	await _frames(40)
	var faces := get_nodes_in_group("climb_faces").size()
	_check(_world.bots.size() == faces + 1, "once built, a rival waits at the start wall and at every route (%d of %d)" % [_world.bots.size(), faces + 1])
	root.remove_child(stage)

	_player = main.get_node("Player")
	_c = main.get_node("Climber")
	_player.debug_move = Vector2.ZERO
	var tuning: Tuning = _world.combat.tuning
	# Orange's own tuning.tres (cheats, ranges) must not change what this test checks.
	tuning.god_mode = false
	tuning.infinite_grip = false
	tuning.fly_enabled = false
	tuning.noclip = false
	tuning.max_health = 100.0
	tuning.rifle_range = 80.0
	tuning.pistol_range = 45.0
	tuning.rifle_health_damage = 12.0
	tuning.pistol_health_damage = 18.0
	tuning.rival_fire_slowdown = 2.5
	tuning.rifle_cooldown_sec = 0.13
	tuning.rival_aggro_range = 28.0
	tuning.rival_accuracy_falloff = 0.01
	tuning.rival_aim_sec = 0.8
	tuning.rival_walk_scale = 0.85
	tuning.rival_roamers = 6
	for g: RivalBot in _world.bots:
		g.set_physics_process(false)  # guards stay put until their test

	# --- Loot containers ----------------------------------------------------------------
	var boxes: Array = _world.containers
	_check(boxes.size() >= 20, "chests, crates and backpacks are scattered over the map (%d)" % boxes.size())
	var kinds := {}
	for b: LootContainer in boxes:
		kinds[b.kind] = true
		pass
	_check(kinds.size() == 3, "all three kinds are out there")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var gun_crates := 0
	for i in 40:
		var rolled := LootContainer.roll(LootContainer.Kind.CRATE, 2, rng)
		for s: Dictionary in rolled:
			if GunDB.is_gun(s.id):
				gun_crates += 1
				break
	_check(gun_crates == 40, "every supply crate holds a gun (%d of 40)" % gun_crates)
	var pack_guns := 0
	var flares := 0
	for i in 200:
		for s: Dictionary in LootContainer.roll(LootContainer.Kind.CHEST, 1, rng):
			if s.id == &"flare_pistol":
				flares += 1
	_check(flares > 5, "chests sometimes hold a flare pistol (%d of 200)" % flares)
	for i in 400:
		for s: Dictionary in LootContainer.roll(LootContainer.Kind.PACK, 1, rng):
			if s.id == &"pistol":
				pack_guns += 1
	_check(pack_guns > 5, "backpacks sometimes hold a pistol (%d of 400)" % pack_guns)

	# E opens it, hold E takes it all.
	var crate := LootContainer.new()
	crate.kind = LootContainer.Kind.CRATE
	crate.items = [{"id": &"pistol", "count": 1}, {"id": &"pistol_ammo", "count": 12}, {"id": &"bandage", "count": 2}]
	crate.respawn_sec = 5.0
	_world.add_child(crate)
	_put(Vector3(40, 0, 40))
	crate.global_position = _player.global_position + Vector3(1.0, 0, 0)
	_check(crate.can_interact() and crate.interact_prompt() == "Open supply crate", "a crate says what E does")
	_check(crate.interact_hold_seconds() > 0.0 and crate.interact_hold_prompt() == "Take all", "holding E takes it all")
	var before: int = inv.carried_count(&"pistol_ammo")
	crate.interact_hold(_player, null)
	_check(crate.is_empty() and inv.carried_count(&"pistol_ammo") == before + 12, "taking all moves the guns and ammo into your pack")
	_check(not crate.can_interact() and not crate.is_in_group(&"interactables"), "an emptied crate can't be opened")
	await _frames(800)
	_check(not crate.is_empty(), "a looted crate is refilled after a while")
	crate.free()

	# --- Rivals loot and arm themselves ---------------------------------------------------
	_check(_world.roamers.size() == int(tuning.rival_roamers), "roaming rivals are on the map (%d)" % _world.roamers.size())
	var bot: RivalBot = _world.roamers[0]
	for r: RivalBot in _world.roamers:
		r.set_physics_process(false)  # keep the others out of this
	bot.set_physics_process(true)
	bot.brain.loot_bias = 1.0
	_check(bot.brain != null and bot.body.walk_only, "a roamer has a brain and walks instead of climbing")
	bot.weapon = &""
	bot.rounds = 0
	bot.pack.clear()
	var far := Vector3(0, 0, 10)
	_put(far)
	var spot := Vector3(0, 0, 62)
	var stash := LootContainer.new()
	stash.kind = LootContainer.Kind.CRATE
	stash.items = [{"id": &"rifle", "count": 1}, {"id": &"rifle_ammo", "count": 30}, {"id": &"bandage", "count": 1}]
	stash.respawn_sec = 0.0
	_world.add_child(stash)
	bot.body.teleport(_ground(spot + Vector3(6, 0, 0)) + Vector3.UP * 0.2)
	stash.global_position = _ground(spot)
	# It heads for the nearest unclaimed chest: with the rest claimed, that is this one.
	for other in get_nodes_in_group(&"loot_containers"):
		if other != stash:
			(other as LootContainer).claimed_by = _world
	for w in get_nodes_in_group(&"interactables"):
		if w is WeaponPickup:
			w.visible = false
	bot.brain._has_goal = false
	bot.brain._wander_wait = 0.0
	await _until(func() -> bool: return stash.is_empty(), 120 * 20)
	_check(stash.is_empty(), "a rival walks to a chest and rummages through it")
	_check(bot.weapon == GunDB.RIFLE and bot.rounds == 30, "it takes the rifle and loads the rounds (%s, %d)" % [bot.weapon, bot.rounds])
	_check(bot.wielder != null and bot.wielder.holding == GunDB.RIFLE, "the rifle is in its hand")
	stash.free()
	for other in get_nodes_in_group(&"loot_containers"):
		(other as LootContainer).claimed_by = null
	for w in get_nodes_in_group(&"interactables"):
		if w is WeaponPickup:
			w.visible = true

	# --- ...and shoot back --------------------------------------------------------------------
	tuning.rival_accuracy = 1.0
	tuning.rival_aim_sec = 0.2
	var shots: Array = []
	bot.shot.connect(func(_f: Vector3, _t: Vector3, hit: bool, _g: StringName) -> void: shots.append(hit))
	var vit: Node = root.get_node("Vitals")
	vit.set("health", 100.0)
	vit.set("is_downed", false)
	var hp_before: float = vit.health
	bot.brain._wander_wait = 0.0
	bot.brain._has_goal = false
	_put(_ground(bot.body.global_position + Vector3(0, 0, 14)))
	# Shots can miss at range and a fresh landing gives a moment of grace: wait for one to land.
	await _until(func() -> bool: return shots.size() >= 2 and vit.health < hp_before, 120 * 40)
	_check(shots.size() >= 2, "an armed rival opens fire when you come near (%d shots)" % shots.size())
	_check(bot.rounds < 30, "firing uses its rounds (%d left)" % bot.rounds)
	_check(shots.has(true) and vit.health < hp_before, "its bullets hurt you (%.0f to %.0f)" % [hp_before, vit.health])

	# Unarmed, it fights with thrown rocks instead.
	var unarmed: RivalBot = _world.roamers[1]
	unarmed.set_physics_process(true)
	unarmed.weapon = &""
	unarmed.rounds = 0
	_check(not unarmed.has_ammo(), "a rival with no gun has no ammo")

	# A roamer that hops a step can be shot straight after (no landing grace for small hops).
	var hopper: RivalBot = _world.roamers[2]
	hopper.set_physics_process(false)
	hopper.body.process_mode = Node.PROCESS_MODE_INHERIT  # it may have fallen asleep far away
	var pad := Vector3(0, 0, 10)
	_put(pad)
	await _frames(30)
	hopper.body.teleport(_ground(pad + Vector3(4, 0, 0)) + Vector3.UP * 1.6)  # a 1.6 m drop
	await _frames(120)
	_check(hopper.body.is_on_floor() and hopper.body.global_position.y < pad.y + 1.0 and not _world.combat.in_grace(hopper.climber), "a small drop gives a roamer no landing grace")
	hopper.body.teleport(_ground(pad + Vector3(4, 0, 0)) + Vector3.UP * 5.0)
	await _until(func() -> bool: return _world.combat.in_grace(hopper.climber), 120 * 4)
	_check(_world.combat.in_grace(hopper.climber), "a real fall still gives grace")

	# Roamers take fall damage like you do.
	var faller: RivalBot = _world.roamers[2]
	faller.health = 100.0
	faller.body.teleport(_ground(pad + Vector3(4, 0, 0)) + Vector3.UP * 12.0)
	await _until(func() -> bool: return faller.health < 100.0, 120 * 5)
	_check(faller.health < 100.0, "a roamer hurts itself in a long fall (%.0f health)" % faller.health)

	# A dead rival drops what it looted: the rifle is yours to pick up.
	var dropped: Array = []
	bot.died.connect(func(_w: Vector3, items: Array) -> void: dropped.assign(items))
	bot.rounds = 17
	bot._hurt(999.0)
	var ids := dropped.map(func(s: Dictionary) -> StringName: return s.id)
	_check(bot.dead and ids.has(&"rifle") and ids.has(&"rifle_ammo"), "a dead rival drops the rifle and its rounds you can loot")

	# --- Challenge a rival to a race --------------------------------------------------------
	vit.set("is_downed", false)
	var guard: RivalBot = _world.bots[0]
	for g: RivalBot in _world.bots:
		g.set_physics_process(g == guard)
	_put(guard.foot + guard.out * 5.0)
	await _frames(20)
	_check(guard.needs_challenge, "waiting rivals only set off when challenged")
	await _frames(120 * 9)
	_check(not guard.started and guard.body.global_position.y < guard.foot.y + 0.5, "standing next to a waiting rival (past its start delay) doesn't start it")
	_check(_world.can_challenge(guard), "you can challenge the rival waiting at the start wall")
	_check(not _world.can_challenge(_world.race_bot), "the tower's rival races you by itself, no challenge")
	var posts := get_nodes_in_group(&"interactables").filter(func(n: Node) -> bool: return n.name.begins_with("Duel"))
	_check(posts.size() == _world.bots.size() - 1, "every waiting rival has a challenge prompt (%d)" % posts.size())
	var ticks: Array = []
	var outcome: Array = []
	tuning.duel_countdown_sec = 2.0
	var race: RaceChallenge = _world.start_duel(guard)
	race.tick.connect(func(n: int) -> void: ticks.append(n))
	race.finished.connect(func(w: Climber, _l: Climber) -> void: outcome.append(w))
	await _frames(60)
	_check(not guard.started and guard.hold_start, "the rival waits for GO")
	_check(not _world.can_challenge(guard), "a race in progress can't be challenged again")
	await _until(func() -> bool: return guard.started, 120 * 4)
	_check(guard.started and ticks.has(2) and ticks.has(1), "countdown, then the rival sets off (%s)" % [ticks])
	await _until(func() -> bool: return not outcome.is_empty(), 120 * 90)
	_check(not outcome.is_empty() and outcome[0] == guard.climber, "if you don't climb, the rival wins the race")
	await _frames(5)
	_check(_world.duel == null and not guard.duel, "the duel is over")

	# Walking away calls it off.
	_put(guard.foot + guard.out * 5.0)
	guard.reset()
	await _frames(10)
	var cancelled: Array = []
	var race2: RaceChallenge = _world.start_duel(guard)
	_check(race2 != null, "a second challenge can start once the first is over")
	race2.cancelled.connect(func(why: String) -> void: cancelled.append(why))
	_put(guard.foot + guard.out * 70.0)
	await _frames(10)
	_check(not cancelled.is_empty() and not guard.duel, "leaving the route cancels the race")

	# Climbing before GO is a false start.
	_put(guard.foot + guard.out * 4.0)
	guard.reset()
	await _frames(40)
	var false_starts: Array = []
	var race3: RaceChallenge = _world.start_duel(guard)
	race3.false_start.connect(func(_c: Climber) -> void: false_starts.append(1))
	_c.active = true
	await _frames(3)
	_c.active = false
	_check(not false_starts.is_empty(), "climbing before GO is a false start")
	race3.cancel("test over")

	# The quest for it exists.
	var quests: Node = root.get_node("Quests")
	_check(quests.QUESTS.has(&"rival_duel"), "Mags has a race-a-rival quest")

	print("")
	if _failures.is_empty():
		print("RIVALS TEST PASSED")
		quit(0)
	else:
		print("RIVALS TEST FAILED (%d)" % _failures.size())
		quit(1)


func _ground(at: Vector3) -> Vector3:
	var hit := _player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 40.0, at + Vector3.DOWN * 40.0, 1))
	return hit["position"] if not hit.is_empty() else at


func _put(pos: Vector3) -> void:
	if _c.active:
		_c.let_go()
	_player.teleport(Vector3(pos.x, maxf(pos.y, 0.05) + 0.05, pos.z))


func _until(done: Callable, max_frames: int) -> void:
	for i in max_frames:
		if done.call():
			return
		await physics_frame


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		_failures.append(what)
