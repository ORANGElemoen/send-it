extends SceneTree
## Headless combat test. Run from the project folder:
##   godot --headless --path . --script res://tests/combat_test.gd
## Loads the combat test scene and checks the rival climbs, rocks, the ice axe
## and the flare pistol drain grip, a climber at zero grip slips, and the
## fairness rules hold.

var _failures: PackedStringArray = []
var _scene: Node
var _p: Player
var _c: Climber
var _rival: Player
var _rc: Climber
var _bot: RivalBot
var _pc: PlayerCombat
var _combat: Combat
var _hits: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_scene = load("res://scenes/combat_test.tscn").instantiate()
	root.add_child(_scene)
	await _frames(10)
	_p = _scene.player
	_c = _scene.climber
	_rival = _scene.rival
	_rc = _scene.rival_climber
	_bot = _scene.bot
	_pc = _scene.player_combat
	_combat = _scene.combat
	_combat.hit_landed.connect(func(t: Player, k: StringName) -> void: _hits.append([t, k]))
	_check(_combat.players().size() == 2, "you and the rival are registered")
	await _frames(30)
	_check(_rival.is_on_floor() and not _rival.climbing, "rival stands on the ground")

	# The rival runs at the wall and climbs on its own.
	_combat.tuning.rival_start_delay = 0.0
	await _until(func() -> bool: return _rival.climbing, 600)
	_check(_bot.started and _rival.climbing, "rival runs onto the wall by itself")
	await _until(func() -> bool: return _rival.global_position.y > 2.5, 900)
	_check(_rival.global_position.y > 2.5, "rival climbs (%.2f m up)" % _rival.global_position.y)
	_bot.set_physics_process(false)  # freeze the rival's brain for the hit tests
	_rival.debug_move = Vector2(0, -0.01)  # hold on, barely moving

	# From the ground: a rock at the rival drains its grip.
	_check(_pc.is_planted(), "standing on the ground is a planted stance")
	_check(_pc.rocks == _combat.tuning.rocks_max, "start with full rocks (%d)" % _pc.rocks)
	_rc.tuning.infinite_grip = true  # only hits change its grip now
	_rc.grip = 100.0
	_p.global_position = Vector3(_rival.global_position.x, 0.05, 4.0)
	await _frames(5)
	var rock_id := _throw(_p, _rival).get_instance_id()
	await _until(func() -> bool: return not is_instance_id_valid(rock_id), 180)
	_check(_hit(_rival, Combat.ROCK), "a rock from the ground hits the rival")
	_check(_rc.grip <= 100.0 - _combat.tuning.rock_grip_damage + 0.5, "rock drains the rival's grip (%.0f)" % _rc.grip)

	# Hit cooldown: an instant second hit is blocked.
	_check(not _combat.hit(_rival, Combat.GUN, _p.global_position), "no second hit inside the hit cooldown")
	await _frames(_secs(_combat.tuning.hit_cooldown_sec) + 2)
	var why := _combat.protected_reason(_rival)
	_check(_combat.hit(_rival, Combat.GUN, _p.global_position), "a flare hits after the cooldown (%s)" % why)

	# Grip at zero on the wall: the rival slips off by itself.
	await _frames(_secs(_combat.tuning.hit_cooldown_sec) + 2)
	_rc.grip = 5.0
	_check(_combat.hit(_rival, Combat.AXE, _p.global_position), "axe hit lands")
	await _frames(5)
	_check(not _rival.climbing, "at zero grip the rival slips off the wall")
	_rc.tuning.infinite_grip = false
	await _until(func() -> bool: return _rival.is_on_floor(), 300)
	_check(_combat.protected_reason(_rival) == "grace", "grace window after the fall (%s)" % _combat.protected_reason(_rival))
	_check(not _combat.hit(_rival, Combat.ROCK, _p.global_position), "no hits during the grace window")

	# On the wall: no gun, but rocks cost grip.
	_rival.debug_move = Vector2.ZERO
	_p.debug_move = Vector2(0, -1)
	_p.global_position = Vector3(0.4, 0.05, 1.5)
	await _until(func() -> bool: return _p.climbing, 360)
	_check(_p.climbing, "you run onto the wall")
	await _frames(40)
	_p.debug_move = Vector2(0, -0.01)
	_check(not _pc.is_planted() and not _pc.fire_gun(), "can't fire the pistol while climbing")
	_c.tuning.infinite_grip = true
	_c.grip = 80.0
	await _frames(_secs(_combat.tuning.throw_cooldown_sec) + 2)
	_check(_pc.throw_rock() != null, "can throw a rock from the wall")
	_check(_c.grip <= 80.0 - _combat.tuning.wall_attack_grip_cost + 0.01, "throwing on the wall costs grip (%.0f)" % _c.grip)
	_c.tuning.infinite_grip = false

	# The rival throws at you from above.
	_rival.global_position = _p.global_position + Vector3(0.3, 3.0, 0.5)
	await _frames(_secs(_combat.tuning.fall_grace_sec))
	var rr_id := _bot.throw_at(_p).get_instance_id()
	await _until(func() -> bool: return not is_instance_id_valid(rr_id), 180)
	_check(_hit(_p, Combat.ROCK), "the rival's rock hits you")

	if _failures.is_empty():
		print("COMBAT TEST PASSED")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		print("COMBAT TEST FAILED: %d" % _failures.size())
		quit(1)


func _hit(who: Player, kind: StringName) -> bool:
	for h in _hits:
		if h[0] == who and h[1] == kind:
			return true
	return false


## Headless there's no camera to aim with: throw straight at the target.
func _throw(from_p: Player, at: Player) -> ThrownRock:
	var from := from_p.global_position + Vector3(0, 1.5, 0)
	var rock := ThrownRock.new()
	rock.combat = _combat
	rock.thrower = from_p
	rock.velocity = Combat.aim_velocity(from, Combat.body_pos(at), _combat.tuning.rock_speed, _combat.tuning.rock_gravity)
	_scene.add_child(rock)
	rock.global_position = from
	return rock


## Physics frames in t seconds (the project runs physics at 120 Hz).
func _secs(t: float) -> int:
	return int(ceil(t * Engine.physics_ticks_per_second))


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
