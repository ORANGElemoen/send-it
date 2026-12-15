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
	_check(_world.bots.size() == faces, "a rival at the start wall and each route except the extraction (%d)" % _world.bots.size())
	_check(_combat.climbers().size() == faces + 1, "you and the rivals are registered")
	_player.debug_move = Vector2.ZERO
	_combat.tuning.rival_start_delay = 0.0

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

	# You can climb every stage wall with your own grip, tower included.
	_combat.tuning.rival_wake_range = 0.0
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
	# The ice axe: hotbar hook, in the hand, a real swing that lands a moment later.
	_combat.tuning.hit_stop_sec = 0.0  # no freeze frames: keep test timing exact
	_check(not _pc.equip(&"banana"), "equip() refuses unknown items")
	_check(_pc.equip(&"") and not _pc.wielder.equipped, "empty hands: the axe stays on your back")
	_check(_pc.wielder.axe != null and (_pc.wielder.axe.get_parent() as BoneAttachment3D).bone_name == "DEF-spine.003", "the axe hangs on your back")
	_check(_pc.equip(&"climbing_axe") and (_pc.wielder.axe.get_parent() as BoneAttachment3D).bone_name == "DEF-hand.R", "equip(&\"climbing_axe\") puts it in your right hand")
	# The real hotbar (Inventory belt, keys 1-5) drives equip() too.
	var belt: Node = root.get_node("Inventory")
	belt.select_slot(1)
	_check(_pc.equipped == &"rocks" and not _pc.wielder.equipped, "hotbar slot 2 (rocks): the axe goes on your back (%s)" % _pc.equipped)
	belt.select_slot(0)
	_check(_pc.equipped == &"climbing_axe" and (_pc.wielder.axe.get_parent() as BoneAttachment3D).bone_name == "DEF-hand.R",
		"hotbar slot 1 puts the axe in your hand (%s)" % _pc.equipped)
	_look_at_rival(main)
	await _frames(3)
	var swung: Array = []
	_pc.swung.connect(func(h: bool) -> void: swung.append(h), CONNECT_ONE_SHOT)
	_check(_pc.swing_axe(), "a swing starts")
	_check(_pc.wielder.is_swinging(), "the swing animation plays")
	_check(hits.is_empty(), "the blade hasn't landed yet on the wind-up")
	await _until(func() -> bool: return not swung.is_empty(), 120)
	_check([_rival, Combat.AXE] in hits, "the ice axe hits a rival on the ground")
	_check(_bot.body.velocity.length() > 1.0, "a hit on the ground knocks them back")

	# Put the rival 3 m up the wall, then shoot and throw from the ground.
	await _rival_up(3.0)
	_check(_rival.active, "rival is on the wall")
	_put(_bot.body.global_position * Vector3(1, 0, 1) + Vector3(0, 0.05, 4.0))
	await _frames(20)
	_look_at_rival(main)
	await _frames(3)
	_rival.grip = 100.0
	_check(_pc.is_planted() and _pc.fire_gun(), "the flare pistol hits from the ground")
	_check(_rival.grip < 70.0, "a shot drains grip (%.0f)" % _rival.grip)
	await _frames(150)
	_rival.grip = 100.0
	_check(_pc.throw_rock() != null, "you can throw a rock")
	await _frames(120)
	_check([_rival, Combat.ROCK] in hits and _rival.grip < 80.0, "the rock hits and drains grip (%.0f)" % _rival.grip)

	# Rock in the way protects you.
	_put(Vector3(0, 0.05, -8.0))
	await _frames(20)
	_check(not Combat.can_see(_player, Combat.body_pos(_c), Combat.body_pos(_rival)), "no shooting through the wall")

	# On the wall: throwing up works, the pistol doesn't, and hits add up to a fall.
	_put(Vector3(0.2, 0.02, 1.2))
	_player.debug_move = Vector2(0, -1)
	await _until(func() -> bool: return _player.climbing, 300)
	await _frames(20)
	_player.debug_move = Vector2.ZERO
	await _frames(20)
	_check(not _pc.is_planted() and not _pc.fire_gun(), "no pistol while hanging on the wall")
	var my_grip := _c.grip
	_rival.grip = 100.0
	hits.clear()
	_check(_pc.throw_rock() != null and _c.grip < my_grip, "throwing on the wall costs grip")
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
	_check(_combat.hit(_rival, Combat.AXE, Combat.body_pos(_c)), "the axe hits a climber")
	_check(not _combat.hit(_rival, Combat.AXE, Combat.body_pos(_c)), "no second hit straight away")
	await _frames(150)
	_rival.grip = 5.0
	_combat.hit(_rival, Combat.ROCK, Combat.body_pos(_c))
	await _frames(5)
	_check(not _rival.active, "at zero grip the rival falls")
	await _until(func() -> bool: return _bot.body.is_on_floor(), 300)
	_check(not _combat.hit(_rival, Combat.ROCK, Combat.body_pos(_c)), "no hits just after a fall")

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
