extends SceneTree
## Headless combat test. Run from the project folder:
##   godot --headless --path . --script res://tests/combat_test.gd
## Loads the main world and checks that rivals wait at the walls, race up their
## routes, and that rocks, the ice axe, the flare pistol and the fairness rules
## work both on the wall and on the ground.

var _failures: PackedStringArray = []
## Untyped: scripts that use autoloads can't be named here, tests compile first.
var _world: Node
var _player: Player
var _c: Climber
var _rival: Climber
var _bot: RivalBot
var _pc: PlayerCombat
var _combat: Combat


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# Never touch the real save: use a fresh test profile.
	var inv: Node = root.get_node("Inventory")
	inv.profile_path = "user://test_profile.cfg"
	root.get_node("MapData").set("path", "user://test_map.cfg")  # never the real map
	inv.reset_profile()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(20)
	_world = main.get_node("CombatWorld")
	_player = main.get_node("Player")
	_c = main.get_node("Climber")
	_pc = _world.player_combat
	_combat = _world.combat
	var faces := get_nodes_in_group("climb_faces").size()
	_check(_world.bots.size() == faces + 1, "a rival at the start wall and each route, the tower's one is the race (%d)" % _world.bots.size())
	_check(_world.race_bot != null and _world.bots.has(_world.race_bot), "the Extraction Tower has a racing rival")
	_check(_combat.climbers().size() == faces + 2 + _world.roamers.size(), "you, the rivals at the walls and the roamers are registered")
	_player.debug_move = Vector2.ZERO
	_combat.tuning.rival_start_delay = 0.0
	for b: RivalBot in _world.bots:
		b.needs_challenge = false  # these tests want rivals that set off when you come near
	# Roaming rivals have their own test (rivals_test.gd); here they would shoot the bot climber.
	for r: RivalBot in _world.roamers:
		r.set_physics_process(false)
		r.body.process_mode = Node.PROCESS_MODE_DISABLED

	# Every rival can climb its own route to the top.
	for bot: RivalBot in _world.bots:
		var other: int = _world.bots.find(bot)
		_put(bot.foot + bot.out * 12.0)
		await _frames(30)
		_check(bot.started, "rival %d wakes up when you come near" % other)
		await _until(func() -> bool: return bot.finished, 120 * 120)
		_check(bot.finished, "rival %d climbs its route (y %.1f of %.1f)" % [other, bot.body.global_position.y, bot.height])
		_put(Vector3(0, 0.05, 50.0) if other != 0 else Vector3(0, 0.05, 60.0))
		await _frames(30)
		_check(not bot.started and bot.body.global_position.y < bot.foot.y + 0.5, "rival %d goes back when you leave" % other)

	# Rivals far away sleep (it's what keeps the frame rate up) and wake up in time.
	var last: RivalBot = _world.bots.back()
	_put(last.foot + last.out * 200.0)
	await _frames(120)
	_check(last.is_asleep(), "a waiting rival far away sleeps")
	_put(last.foot + last.out * 60.0)
	await _frames(5)
	_check(not last.is_asleep(), "it wakes before you're near")

	# You can climb every stage wall with your own grip, tower included.
	_combat.tuning.rival_wake_range = 0.0
	_combat.tuning.extract_hold_sec = 0.0  # this test isn't about the beacon hold
	for node in get_nodes_in_group("climb_faces"):
		await _climb_face(main, node as ClimbFace)
	_combat.tuning.rival_wake_range = 20.0
	_check(main.finished and _player.input_enabled, "topping the tower extracts, and you can keep playing")
	_put(Vector3(0, 0.05, 60.0))
	await _frames(60)

	_bot = _world.bots[0]
	_rival = _bot.climber
	var hits: Array = []
	_combat.hit_landed.connect(func(t: Climber, k: StringName, _s: bool) -> void: hits.append([t, k]))

	# On the ground a hit makes a rival stumble.
	_bot.set_physics_process(false)
	_put(_bot.body.global_position + Vector3(0, 0, 1.0))
	await _frames(20)
	# Pickups lie at the wall feet; keep them still until we test them, and start empty-handed.
	_combat.tuning.hit_stop_sec = 0.0  # no freeze frames: keep test timing exact
	for p: WeaponPickup in _world.pickups:
		p.set_physics_process(false)
		p.respawn()
	for id: StringName in [&"rocks", &"flares", &"flare_pistol"]:
		for c: int in [0, 1, 3]:
			inv.remove_from(c, id, 99)
	var rock_spots: Array = _world.pickups.filter(func(p: WeaponPickup) -> bool: return p.item_id == &"rocks")
	var gun_spots: Array = _world.pickups.filter(func(p: WeaponPickup) -> bool: return p.item_id == &"flare_pistol")
	_check(rock_spots.size() >= 9 and gun_spots.size() == 2, "rocks and two flare pistols lie at the wall feet (%d, %d)" % [rock_spots.size(), gun_spots.size()])

	# The ice axe: always in belt slot 1, only in your hand when that slot is picked.
	_check((inv.slots(3)[0] as Dictionary).get("id", &"") == &"climbing_axe", "the ice axe is in belt slot 1")
	_check(not inv.remove_item(&"climbing_axe") and not inv.move(3, 0, 0), "the ice axe can't be dropped or moved off slot 1")
	_check(not _pc.equip(&"banana"), "equip() refuses unknown items")
	_check((_pc.wielder.axe.get_parent() as BoneAttachment3D).bone_name == "DEF-hand.R", "the axe lives in the right hand, not on the backpack")
	inv.select_slot(3)
	_check(_pc.equipped == &"" and not _pc.wielder.axe.visible, "an empty belt slot: empty hands, no axe showing (%s)" % _pc.equipped)
	var thrown := _thrown_rocks()
	_pc.use_equipped()
	await _frames(2)
	_check(_thrown_rocks() == thrown and not _pc.wielder.is_swinging(), "left click with empty hands does nothing (no rock throw)")
	inv.select_slot(0)
	_check(_pc.equipped == &"climbing_axe" and _pc.wielder.axe.visible, "belt slot 1 puts the axe in your hand (%s)" % _pc.equipped)
	_check(_c.hand_drain_mult < 1.0, "the ice axe in hand makes climbing easier (%.2f)" % _c.hand_drain_mult)
	_pc.holster()
	_check(_pc.equipped == &"" and inv.selected == -1 and inv.equipped_item() == &"", "Z puts everything away")
	_check(is_equal_approx(_c.hand_drain_mult, 1.0), "empty hands climb at the normal rate")
	_check(not _pc.wielder.axe.visible, "nothing is in your hand after Z")
	inv.select_slot(0)
	_check(_pc.equipped == &"climbing_axe", "a number key takes the axe back out")
	_look_at_rival(main)
	await _frames(3)
	var swung: Array = []
	_pc.swung.connect(func(h: bool) -> void: swung.append(h), CONNECT_ONE_SHOT)
	var marks: Array = []
	_pc.hit_marked.connect(func(h: bool) -> void: marks.append(h))
	_pc.use_equipped()
	_check(_pc.wielder.is_swinging(), "left click with the axe swings it")
	_check(hits.is_empty(), "the blade hasn't landed yet on the wind-up")
	await _until(func() -> bool: return not swung.is_empty(), 120)
	_check([_rival, Combat.AXE] in hits, "the ice axe hits a rival on the ground")
	_check(_bot.body.velocity.length() > 1.0, "a hit on the ground knocks them back")
	_check(marks.size() == 1, "your hit shows a hit marker (no hit/miss text)")
	# Bullets on a grounded target: back-to-back hits all land, even while the
	# first one's stagger has them airborne (the old "falling" block ate them).
	await _frames(1)
	var ground_hits := 0
	for i in 3:
		_rival.grip = 100.0
		_bot.health = 100.0
		if _combat.hit(_rival, Combat.PISTOL, _player.global_position + Vector3.UP):
			ground_hits += 1
		await _frames(6)
	_check(ground_hits == 3, "3 pistol hits in a row on a grounded rival all register (%d)" % ground_hits)
	_check(_thrown_rocks() == thrown, "swinging never throws a rock")

	# Rocks on the ground: walk over one and it goes in your pack.
	await _frames(60)
	_check(_pc.throw_rock() == null, "no rock to throw on the ground until you pick one up")
	var spot: WeaponPickup = rock_spots[0]
	spot.set_physics_process(true)
	_put(spot.global_position)
	await _frames(15)
	_check(_pc.rocks == 0 and spot.visible, "walking over a rock does nothing: you have to press E")
	spot.interact_tap(null, null)
	await _frames(2)
	_check(_pc.rocks == 1 and inv.count_in(0, &"rocks") == 1, "pressing E on a rock picks it up into the pack (%d)" % _pc.rocks)
	_check(not spot.visible, "the picked-up rock is gone from the ground (it comes back later)")
	spot.set_physics_process(false)

	# Flare pistols: the first gives you the gun and flares, the next one just flares.
	var per := int(_combat.tuning.flares_per_pistol)
	var gun: WeaponPickup = gun_spots[0]
	gun.set_physics_process(true)
	_put(gun.global_position)
	await _frames(15)
	gun.interact_tap(null, null)
	await _frames(2)
	gun.set_physics_process(false)
	var gun_slot := -1
	for i in 5:
		if (inv.slots(3)[i] as Dictionary).get("id", &"") == &"flare_pistol":
			gun_slot = i
	_check(gun_slot > 0 and _pc.ammo == per, "picking up a flare pistol puts it on the belt with %d flares (slot %d, %d)" % [per, gun_slot + 1, _pc.ammo])
	gun = gun_spots[1]
	gun.set_physics_process(true)
	_put(gun.global_position)
	await _frames(15)
	gun.interact_tap(null, null)
	await _frames(2)
	gun.set_physics_process(false)
	_check(_pc.ammo == per * 2 and inv.count_of(&"flare_pistol") == 1, "another flare pistol just adds flares (%d)" % _pc.ammo)

	# Put the rival 3 m up the wall, then aim and shoot, and throw, from the ground.
	await _rival_up(3.0)
	_check(_rival.active, "rival is on the wall")
	_put(_bot.body.global_position * Vector3(1, 0, 1) + Vector3(0, 0.05, 4.0))
	await _frames(240)  # the camera eases over from wherever you were
	inv.select_slot(gun_slot)
	_check(_pc.equipped == &"flare_pistol" and _pc.wielder.holding == AxeWielder.PISTOL and not _pc.wielder.axe.visible,
		"picking its belt slot puts the flare pistol in your hand")
	_pc.use_equipped()
	var flare_mag := int(_combat.tuning.flare_mag_size)
	_check(_pc.mag_of(&"flare_pistol") == flare_mag, "left click without aiming doesn't fire")
	_pc.set_aiming(true, true)
	await _aim_camera_at(main, Combat.body_pos(_rival))
	_check(_pc.aiming and _pc._crosshair.aim, "right click aims: the crosshair shows")
	_rival.grip = 100.0
	_bot.health = 100.0
	_pc.use_equipped()
	_check(marks.size() == 2, "the flare hit shows a hit marker too")
	_check(_rival.grip < 70.0, "aim on a rival and left click: the flare hits and drains grip (%.0f)" % _rival.grip)
	_check(_pc.mag_of(&"flare_pistol") == flare_mag - 1 and _pc.ammo == per * 2, "a shot comes out of the flare gun's mag (%d in the mag, %d spare)" % [_pc.mag_of(&"flare_pistol"), _pc.ammo])
	_pc.set_aiming(false, true)
	await _frames(5)
	_check(not _pc._crosshair.aim, "let go of right click: the crosshair goes")
	await _frames(150)
	_rival.grip = 100.0
	_bot.health = 100.0
	inv.select_slot(0)
	_look_at_rival(main)
	await _frames(3)
	_check(_pc.throw_rock() != null and _pc.rocks == 0, "F throws the rock you picked up")
	await _frames(120)
	_check([_rival, Combat.ROCK] in hits and _rival.grip < 80.0, "the rock hits and drains grip (%.0f)" % _rival.grip)
	_check(_pc.throw_rock() == null, "out of rocks: nothing to throw on the ground")

	# Real guns: a pistol and a rifle, each with its own ammo. Found, not given.
	for id: StringName in [&"pistol", &"rifle", &"pistol_ammo", &"rifle_ammo"]:
		for c: int in [0, 1, 3]:
			inv.remove_from(c, id, 999)
	_check(_pc.pistol_rounds == 0 and _pc.rifle_rounds == 0 and inv.count_of(&"pistol") == 0 and inv.count_of(&"rifle") == 0, "you start with no guns or bullets")
	var pistols: Array = _world.pickups.filter(func(p: WeaponPickup) -> bool: return p.item_id == &"pistol")
	var rifles: Array = _world.pickups.filter(func(p: WeaponPickup) -> bool: return p.item_id == &"rifle")
	var boxes: Array = _world.pickups.filter(func(p: WeaponPickup) -> bool: return p.item_id == &"pistol_ammo")
	_check(pistols.size() >= 2 and rifles.size() >= 2 and boxes.size() >= 1, "pistols, rifles and ammo boxes lie around (%d, %d, %d)" % [pistols.size(), rifles.size(), boxes.size()])
	inv.remove_from(3, &"flare_pistol", 1)  # keep belt slots free
	inv.remove_from(0, &"flare_pistol", 1)
	var pistol_n := int(_combat.tuning.pistol_ammo_per_pickup)
	var rifle_n := int(_combat.tuning.rifle_ammo_per_pickup)
	await _walk_over(pistols[0])
	_check(inv.count_of(&"pistol") == 1 and _pc.pistol_rounds == pistol_n, "picking up a pistol gives the gun and %d rounds (%d)" % [pistol_n, _pc.pistol_rounds])
	await _walk_over(pistols[1])
	_check(inv.count_of(&"pistol") == 1 and _pc.pistol_rounds == pistol_n * 2, "a second pistol just adds rounds (%d)" % _pc.pistol_rounds)
	await _walk_over(boxes[0])
	_check(_pc.pistol_rounds == pistol_n * 3, "an ammo box adds rounds (%d)" % _pc.pistol_rounds)
	await _walk_over(rifles[0])
	_check(inv.count_of(&"rifle") == 1 and _pc.rifle_rounds == rifle_n, "picking up a rifle gives the gun and %d rounds (%d)" % [rifle_n, _pc.rifle_rounds])
	var pistol_slot := _belt_slot(inv, &"pistol")
	var rifle_slot := _belt_slot(inv, &"rifle")
	_check(pistol_slot > 0 and rifle_slot > 0 and pistol_slot != rifle_slot, "both guns sit on the belt (slots %d, %d)" % [pistol_slot + 1, rifle_slot + 1])
	_check(_pc.hud_label("pistol_rounds") == "%d/%d" % [int(_combat.tuning.pistol_mag_size), pistol_n * 3] and _pc.hud_label("rifle_rounds") == "%d/%d" % [int(_combat.tuning.rifle_mag_size), rifle_n],
		"the hotbar shows rounds in the mag / reserve (%s, %s)" % [_pc.hud_label("pistol_rounds"), _pc.hud_label("rifle_rounds")])

	# Aim and shoot a rival hanging on the wall from the ground.
	_put(_bot.body.global_position * Vector3(1, 0, 1) + Vector3(0, 0.05, 4.0))
	await _frames(240)
	_rival.grip = 100.0
	_bot.health = 100.0
	inv.select_slot(pistol_slot)
	_check(_pc.equipped == &"pistol" and _pc.wielder.holding == &"pistol" and _pc.wielder.guns[&"pistol"].visible and not _pc.wielder.guns[&"rifle"].visible,
		"the pistol is in your hand, the rifle isn't")
	_check(_c.hand_drain_mult > 1.0, "a gun in hand makes climbing harder (%.2f)" % _c.hand_drain_mult)
	var rounds := _pc.mag_of(&"pistol")
	_pc.use_equipped()
	_check(_pc.mag_of(&"pistol") == rounds, "left click without aiming doesn't fire")
	_pc.set_aiming(true, true)
	await _aim_camera_at(main, Combat.body_pos(_rival))
	var marks_before := marks.size()
	_pc.use_equipped()
	_check(_rival.grip < 100.0 - _combat.tuning.pistol_grip_damage + 1.0 and _pc.mag_of(&"pistol") == rounds - 1,
		"the pistol hits for %d grip and uses a round from the mag (%.0f, %d left)" % [_combat.tuning.pistol_grip_damage, _rival.grip, _pc.mag_of(&"pistol")])
	_check(marks.size() == marks_before + 1, "a gun hit shows the hit marker")
	# Hit registration: every bullet counts, not one a second; head and legs count too.
	var step := int(Engine.physics_ticks_per_second * (_combat.tuning.pistol_cooldown_sec + 0.05))
	await _frames(step)
	_rival.grip = 100.0
	_bot.health = 100.0
	var shots_hit := 0
	for i in 3:
		var before := _rival.grip
		_pc.fire_gun()
		if _rival.grip < before:
			shots_hit += 1
		await _frames(step)
		_rival.grip = 100.0
		_bot.health = 100.0
	_check(shots_hit == 3, "3 pistol shots in a row all register (%d of 3)" % shots_hit)
	var legs := Combat.body_pos(_rival) + Vector3.DOWN * 0.55
	await _aim_camera_at(main, legs)
	var before_legs := _rival.grip
	_pc.fire_gun()
	_check(_rival.grip < before_legs and not _pc.last_shot_head, "a shot at the legs hits and isn't a headshot (%.0f)" % _rival.grip)
	await _frames(step)
	_rival.grip = 100.0
	_bot.health = 100.0
	await _aim_camera_at(main, Combat.body_pos(_rival) + Vector3.UP * 0.5)
	var heads := _pc.headshots
	_pc.fire_gun()
	_check(_pc.last_shot_head and _pc.headshots == heads + 1, "a shot at the head is a headshot")
	_check(absf((100.0 - _rival.grip) - _combat.tuning.pistol_grip_damage * _combat.tuning.headshot_mult) < 2.0, "a headshot does %.1fx damage (%.0f)" % [_combat.tuning.headshot_mult, 100.0 - _rival.grip])
	await _aim_camera_at(main, Combat.body_pos(_rival))
	_pc.set_aiming(false, true)
	await _frames(150)
	_rival.grip = 100.0
	_bot.health = 100.0
	inv.select_slot(rifle_slot)
	_check(_pc.wielder.holding == &"rifle" and _pc.wielder.guns[&"rifle"].visible, "the rifle is in your hand")
	_pc.set_aiming(true, true)
	await _aim_camera_at(main, Combat.body_pos(_rival))
	var rifle_rounds := _pc.mag_of(&"rifle")
	var rifle_hits := 0
	for i in 3:
		var before_r := _rival.grip
		_pc.fire_gun()
		if _rival.grip < before_r:
			rifle_hits += 1
		await _frames(int(Engine.physics_ticks_per_second * (_combat.tuning.rifle_cooldown_sec + 0.05)))
	_check(_pc.mag_of(&"rifle") == rifle_rounds - 3 and _pc.rifle_rounds == rifle_n, "the rifle fires a round per shot from the mag (%d left, %d spare)" % [_pc.mag_of(&"rifle"), _pc.rifle_rounds])
	_check(rifle_hits == 3, "all 3 rifle shots register, not one in a few (%d of 3, grip %.0f)" % [rifle_hits, _rival.grip])
	_pc.fire_gun()
	_pc.fire_gun()
	_check(_pc.mag_of(&"rifle") == rifle_rounds - 4, "the rifle's fire rate is limited (%d left)" % _pc.mag_of(&"rifle"))
	_rival.grip = 100.0
	_bot.health = 100.0
	await _frames(150)

	# Reloading: R moves rounds from the reserve into the mag, which takes a moment.
	var rsec := float(_combat.tuning.rifle_reload_sec)
	var wait := int(Engine.physics_ticks_per_second * (rsec + 0.15))
	_pc._mags[&"rifle"] = 5
	var spare := _pc.rifle_rounds
	var loaded: Array[StringName] = []
	_pc.reloaded.connect(func(g: StringName) -> void: loaded.append(g))
	_check(_pc.reload() and _pc.reloading, "R starts a reload")
	_check(not _pc.reload(), "you can't start a second reload")
	await _frames(int(Engine.physics_ticks_per_second * rsec * 0.4))
	_check(_pc.reload_progress() > 0.2 and _pc.reload_progress() < 0.8, "a reload bar fills while it runs (%.2f)" % _pc.reload_progress())
	var spent := _pc.mag_of(&"rifle")
	_pc.fire_gun()
	_check(_pc.mag_of(&"rifle") == spent and _pc.rifle_rounds == spare, "you can't fire mid-reload")
	await _frames(wait)
	var want := int(_combat.tuning.rifle_mag_size)
	_check(not _pc.reloading and _pc.mag_of(&"rifle") == want and _pc.rifle_rounds == spare - (want - 5) and loaded == [&"rifle"],
		"the reload fills the mag from the reserve (mag %d, spare %d of %d)" % [_pc.mag_of(&"rifle"), _pc.rifle_rounds, spare])
	_check(not _pc.reload(), "a full mag doesn't reload")
	_pc._mags[&"rifle"] = want - 2
	var spare_now := _pc.rifle_rounds
	_pc.reload()
	await _frames(wait)
	_check(_pc.mag_of(&"rifle") == want and _pc.rifle_rounds == spare_now - 2, "a part-empty mag only takes what it needs (spare %d)" % _pc.rifle_rounds)
	# An empty mag reloads by itself.
	inv.add_to(0, &"rifle_ammo", 40)
	_rival.grip = 100.0
	_bot.health = 100.0
	_pc._mags[&"rifle"] = 1
	await _frames(int(Engine.physics_ticks_per_second * 0.3))
	_pc.fire_gun()
	await _frames(int(Engine.physics_ticks_per_second * (_combat.tuning.auto_reload_delay + 0.3)))
	_check(_pc.reloading, "an empty mag starts reloading by itself")
	await _frames(wait)
	_check(not _pc.reloading and _pc.mag_of(&"rifle") == want, "the auto-reload finishes (%d)" % _pc.mag_of(&"rifle"))
	_rival.grip = 100.0
	_bot.health = 100.0
	# Switching away cancels it.
	_pc._mags[&"rifle"] = 3
	_pc.reload()
	inv.select_slot(0)
	_check(not _pc.reloading and _pc.mag_of(&"rifle") == 3, "putting the gun away cancels the reload")
	inv.select_slot(rifle_slot)
	# No spare rounds: an empty mag clicks and nothing happens.
	inv.remove_from(0, &"rifle_ammo", 999)
	_pc._mags[&"rifle"] = 0
	await _frames(60)
	_check(_pc.rifle_rounds == 0 and not _pc.fire_gun() and not _pc.reloading and not _pc.reload(), "out of rounds: the rifle clicks and doesn't fire or reload")
	_pc.set_aiming(false, true)
	inv.select_slot(0)
	await _frames(30)

	# Rock in the way protects you.
	_put(Vector3(0, 0.05, -8.0))
	await _frames(20)
	_check(not Combat.can_see(_player, Combat.body_pos(_c), Combat.body_pos(_rival)), "no shooting through the wall")

	# On the wall: throwing up works, the pistol doesn't, and hits add up to a fall.
	_put(Vector3(0.4, 0.02, 0.55))  # in front of the crash pad that now lies at the foot
	(main.get_node("CameraRig") as CameraRig).yaw = 0.0  # walking forward means towards the wall
	await _frames(10)
	# Grab on straight away instead of waiting out the walk-in delay (it depends on frame
	# timing in the big world); the walking grab is covered by the smoke and climb tests.
	_player._regrab_left = 0.0
	_c.try_grab(Vector3.FORWARD, false)
	await _until(func() -> bool: return _player.climbing, 120)
	await _frames(20)
	_check(_player.climbing, "grabbed the start wall")
	_check(not _pc.is_planted() and not _pc.fire_gun(), "no pistol while hanging on the wall")
	var my_grip := _c.grip
	_rival.grip = 100.0
	_bot.health = 100.0
	hits.clear()
	_check(_pc.rocks == 0 and _pc.throw_rock() != null and _c.grip < my_grip, "on the wall you break a rock off (no pickup needed); it costs grip")
	await _frames(120)
	_check([_rival, Combat.ROCK] in hits, "a rock thrown up the wall hits")

	# The rival throws back.
	hits.clear()
	_c.grip = 100.0
	_check(_bot.can_see_target(), "the rival sees you below it")
	_bot.throw_at(_c)
	await _frames(120)
	_check([_c, Combat.ROCK] in hits and _c.grip < 80.0, "the rival's rock hits you")

	_rival.grip = 100.0
	_bot.health = 100.0
	_check(_combat.hit(_rival, Combat.AXE, Combat.body_pos(_c)), "the axe hits a climber")
	_check(not _combat.hit(_rival, Combat.AXE, Combat.body_pos(_c)), "no second hit straight away")
	await _frames(150)
	_rival.grip = 5.0
	_combat.hit(_rival, Combat.ROCK, Combat.body_pos(_c))
	await _frames(5)
	_check(not _rival.active, "at zero grip the rival falls")
	await _until(func() -> bool: return _bot.body.is_on_floor(), 300)
	_check(not _combat.hit(_rival, Combat.ROCK, Combat.body_pos(_c)), "no hits just after a fall")

	inv.lose_pack()
	_check((inv.slots(3)[0] as Dictionary).get("id", &"") == &"climbing_axe", "going down keeps the ice axe in belt slot 1")

	# Killing a rival: bullets cost health, the rival drops a lootable bag, then comes back.
	_bot.reset()
	await _frames(10)
	_combat._grace_until.clear()  # the fall above left a grace period
	var bags_before: int = get_nodes_in_group(&"rival_bags").size()
	var shots := 0
	while not _bot.dead and shots < 40:
		_combat.hit(_rival, Combat.PISTOL, _player.global_position + Vector3.UP)
		shots += 1
		await _frames(2)
	_check(_bot.dead and shots >= 2 and shots <= 12, "a rival dies after a handful of pistol hits (%d)" % shots)
	_check(not (_rival in _combat.climbers()), "a dead rival can't be hit")
	_check(not _bot.body.visible, "a dead rival disappears")
	var bags: Array = get_nodes_in_group(&"rival_bags")
	_check(bags.size() == bags_before + 1, "it leaves a bag to loot")
	if bags.size() > bags_before:
		var bag: RivalBag = bags[bags.size() - 1]
		_check(not bag.items.is_empty(), "the bag has items in it")
		_check(not bag.is_in_group(&"death_bags"), "it isn't mistaken for your own death bag")
	_bot._respawn_in = 0.0
	_bot.reset()
	await _frames(5)
	_check(not _bot.dead and _bot.body.visible and _rival in _combat.climbers(), "the rival comes back later")

	if _failures.is_empty():
		print("COMBAT TEST PASSED")
		quit(0)
	else:
		print("COMBAT TEST FAILED: %d" % _failures.size())
		quit(1)


## Climbs a route as the player, steering with the rival's eyes.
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
	_put(face.start_point() + out * 1.0)
	var lowest := [100.0]
	var top := face.top_point()
	var started := _combat.time
	await _until(func() -> bool:
		rig.yaw = 0.0  # the steering is in world directions
		lowest[0] = minf(lowest[0], _c.grip)
		_player.debug_move = guide._steer()
		return _player.is_on_floor() and not _player.climbing and _player.global_position.y > top.y - 0.3, 120 * 180)
	_player.debug_move = Vector2.ZERO
	_check(_player.global_position.y > top.y - 0.3, "you can climb %s (%.1f of %.1f m, %.0f s, lowest grip %.0f)" % [
		face.route_name, _player.global_position.y, top.y, _combat.time - started, lowest[0]])
	guide.queue_free()
	await _frames(40)


func _put(pos: Vector3) -> void:
	if _c.active:
		_c.let_go()
	# Ground-level spots are given at y 0; underground ones (cave pitches) are below it.
	_player.teleport(Vector3(pos.x, pos.y + 0.05 if pos.y < -1.0 else maxf(pos.y, 0.05), pos.z))


## Gets the frozen first rival hanging this high on the start wall.
func _rival_up(y: float) -> void:
	_bot.body.global_position = Vector3(0.4, 0.02, 1.0)
	_bot.body.velocity = Vector3.ZERO
	await _frames(90)
	_bot.body.debug_move = Vector2(0, -1)
	await _until(func() -> bool: return _bot.body.climbing and _bot.body.global_position.y > y, 1200)
	_bot.body.debug_move = Vector2.ZERO
	await _frames(30)


func _look_at_rival(main: Node) -> void:
	var rig: CameraRig = main.get_node("CameraRig")
	var to := Combat.body_pos(_rival) - (Combat.body_pos(_c) + Vector3.UP * 0.45)
	rig.yaw = atan2(-to.x, -to.z)
	rig.pitch = minf(atan2(to.y, Vector2(to.x, to.z).length()), rig.max_pitch)


## Walks over a pickup so it gets collected (then waits for the camera to catch up).
func _walk_over(spot: WeaponPickup) -> void:
	spot.respawn()
	spot.set_physics_process(true)
	_put(spot.global_position)
	await _frames(15)
	spot.interact_tap(null, null)
	await _frames(2)
	spot.set_physics_process(false)


func _belt_slot(inv: Node, id: StringName) -> int:
	for i in 5:
		if (inv.slots(3)[i] as Dictionary).get("id", &"") == id:
			return i
	return -1


## Turns the camera until the crosshair (screen centre) sits on this point.
func _aim_camera_at(main: Node, p: Vector3) -> void:
	var rig: CameraRig = main.get_node("CameraRig")
	# The camera moves in _process, which runs far less often than physics in the
	# big world: snap it onto you and wait for real frames, not just physics ticks.
	rig._focus = rig._target_focus()
	rig._distance = rig._target_distance()
	for i in 8:
		await _frames(6)
		await process_frame
		await process_frame
		var ray: Array = _pc._crosshair_ray()
		var fwd: Vector3 = ray[1]
		var to := (p - (ray[0] as Vector3)).normalized()
		rig.yaw += wrapf(atan2(-to.x, -to.z) - atan2(-fwd.x, -fwd.z), -PI, PI)
		rig.pitch = clampf(rig.pitch + asin(to.y) - asin(fwd.y), rig.min_pitch, rig.max_pitch)
	await _frames(6)


func _thrown_rocks() -> int:
	return _pc.get_children().filter(func(n: Node) -> bool: return n is ThrownRock).size()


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
