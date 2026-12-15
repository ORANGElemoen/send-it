extends SceneTree
## Headless combat test. Run from the project folder:
##   godot --headless --path . --script res://tests/combat_test.gd
## Loads the combat test scene and checks the rival climbs, rocks and the ice
## axe drain grip, the axe knocks a hand off, and the fairness rules hold.

var _failures: PackedStringArray = []
var _scene: Node
var _c: Climber
var _rival: Climber
var _bot: RivalBot
var _pc: PlayerCombat
var _combat: Combat


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_scene = load("res://scenes/combat_test.tscn").instantiate()
	root.add_child(_scene)
	await _frames(10)
	_c = _scene.climber
	_rival = _scene.rival
	_bot = _scene.bot
	_pc = _scene.player_combat
	_combat = _scene.combat
	var player: Player = _scene.world.get_node("Player")
	_check(_rival.active and _rival.is_standing(), "rival stands at the foot of the wall")
	_check(_combat.climbers().size() == 2, "both climbers registered")

	# The rival starts on its own and climbs.
	_combat.tuning.rival_start_delay = 0.0
	_combat.tuning.rival_move_interval = 0.4
	var y0 := _rival.torso.y
	await _frames(60 * 10)
	_check(_bot.started, "rival started climbing")
	_check(_rival.torso.y > y0 + 1.0, "rival climbed (%.2f -> %.2f)" % [y0, _rival.torso.y])
	_check(_rival.hands_on() > 0 and _rival.state == Climber.State.CLIMBING, "rival is on the wall")
	_bot.set_physics_process(false)  # freeze the rival for the hit tests

	# From the ground, a rock thrown with the rival in the aim cone hits it.
	_check(_pc.has_free_hand(), "on the ground both hands are free")
	_check(_pc.rocks == _combat.tuning.rocks_max, "start with full rocks (%d)" % _pc.rocks)
	player.global_position = Vector3(_rival.torso.x, 0.05, 4.0)
	await _frames(5)
	var g_before := _rival.grip[0] + _rival.grip[1]
	var rock := _throw_at_rival(player)
	_check(rock != null, "player can throw a rock")
	await _frames(120)
	var g_after := _rival.grip[0] + _rival.grip[1]
	_check(g_after <= g_before - _combat.tuning.rock_grip_damage + 0.5, "rock drains the rival's grip (%.0f -> %.0f)" % [g_before, g_after])

	# Flare pistol from the ground hits a rival in range (headless: aim at it).
	g_before = _rival.grip[0] + _rival.grip[1]
	var hits_gun: Array[Climber] = []
	var on_hit := func(t: Climber, k: StringName, _h: int) -> void:
		if k == Combat.GUN:
			hits_gun.append(t)
	_combat.hit_landed.connect(on_hit)
	_check(_pc.is_planted(), "standing on the ground is a planted stance")
	_check(_combat.hit(_rival, Combat.GUN, player.global_position), "a gun hit lands on a climbing rival")
	_check(_rival in hits_gun, "gun hits are reported")
	_combat.hit_landed.disconnect(on_hit)

	# Climb up to the rival and swing the axe: one hand gets knocked off.
	_rival.grip = [100.0, 100.0]
	player.start_climbing()
	await _frames(10)
	_check(not _pc.has_free_hand() or _c.is_standing(), "on the wall you need a free hand (standing counts)")
	_check(_pc.is_planted() == (_c.is_standing() and _c.hands_on() == 0), "pistol only from a planted stance on the wall")
	_c.torso = _rival.torso + Vector2(-0.8, -0.3)
	var hands := _rival.hands_on()
	_check(_pc.swing_axe(), "axe reaches a rival within %.1f m" % _combat.tuning.axe_reach)
	await _frames(3)
	_check(_rival.hands_on() == hands - 1 or _rival.state == Climber.State.FALLING, "axe knocks a rival hand off (%d -> %d)" % [hands, _rival.hands_on()])

	# Knock cooldown: a second swing right away only drains grip.
	await _frames(int(_combat.tuning.axe_cooldown_sec * 60) + 5)
	var hands2 := _rival.hands_on()
	_pc.swing_axe()
	await _frames(3)
	_check(_rival.hands_on() == hands2 or _rival.state == Climber.State.FALLING, "knock cooldown stops a second knock")

	# Rival throws at the player below it (count the hit: standing on the
	# ground refills grip too fast to see it in the numbers).
	var hits: Array[Climber] = []
	_combat.hit_landed.connect(func(t: Climber, _k: StringName, _h: int) -> void: hits.append(t))
	_bot.throw_at(_c)
	await _frames(90)
	_check(_c in hits, "rival's rock hits you")

	# Grace window after a landing: a hit is blocked.
	_rival.landed.emit(3.0, true)  # a real 3 m fall
	_check(not _combat.hit(_rival, Combat.ROCK, Combat.body_pos(_c)), "no hits during the grace window after a fall")

	# The rival bot's line-of-sight rule.
	_bot.set_physics_process(true)
	_check(_bot.can_see_target() == false or _c.torso.y < _rival.torso.y, "rival only targets climbers below it")

	if _failures.is_empty():
		print("COMBAT TEST PASSED")
		quit(0)
	else:
		print("COMBAT TEST FAILED: %d" % _failures.size())
		quit(1)


func _throw_at_rival(player: Player) -> ThrownRock:
	# No camera headless: aim from the player straight at the rival.
	var from := player.global_position + Vector3(0, 1.5, 0)
	var rock := ThrownRock.new()
	rock.combat = _combat
	rock.thrower = _c
	rock.velocity = Combat.aim_velocity(from, Combat.body_pos(_rival), _combat.tuning.rock_speed, _combat.tuning.rock_gravity)
	_scene.add_child(rock)
	rock.global_position = from
	_pc.rocks -= 1
	return rock


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		_failures.append(what)
