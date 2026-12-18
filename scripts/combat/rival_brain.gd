class_name RivalBrain
extends Node
## The mind of a roaming rival: it wanders the map, heads for chests, backpacks and
## guns lying about and rummages through them (so the loot is gone when you get
## there), then fights you on sight with whatever it found: a gun if it has rounds,
## thrown rocks if not. Pushed by RivalBot._physics_process, which also runs the
## waiting-at-a-wall rivals the old way.
##
## States: WANDER (walk to a goal), LOOT (rummage), FIGHT (you are in range).
## Roamers far from you sleep (physics for a whole map of walkers costs too much).

enum State { WANDER, LOOT, FIGHT }

var bot: RivalBot
var terrain: WorldTerrain
var state := State.WANDER

var _goal := Vector3.ZERO
var _goal_node: Node3D
var _has_goal := false
var _loot_t := 0.0
var _alert := 0.0
var _check_t := 0.0
var _last_pos := Vector3.ZERO
var _stuck := 0
var _sidestep_t := 0.0
var _side := 1.0
var _throw_t := 2.0
var _wander_wait := 0.0
var _idle := 0.0
## Chance it heads for loot it knows of rather than ambling off (tests set 1).
var loot_bias := 0.8
## Set for exit guards (CombatWorld.assign_exit_guards): they stay around this point and
## leave the loot alone. Vector3.INF = a normal roamer.
var guard_home := Vector3.INF

const SLEEP_MARGIN := 15.0
## A goal counts as reached this close.
const ARRIVE := 1.6


func setup(rival: RivalBot, world_terrain: WorldTerrain) -> void:
	bot = rival
	terrain = world_terrain
	bot.body.walk_only = true
	bot.body.speed_scale = bot.combat.tuning.rival_walk_scale
	_last_pos = bot.body.global_position


## Back to wandering with a clean slate (it died or was put back).
func reset() -> void:
	_cancel_goal()
	state = State.WANDER
	_alert = 0.0
	_stuck = 0
	_wander_wait = 0.0
	_sidestep_t = 0.0
	_idle = 0.0
	if bot != null:
		_last_pos = bot.body.global_position


func tick(delta: float) -> void:
	var t := bot.combat.tuning
	var me := bot.body
	var you := bot.target.player
	var away := _flat(you.global_position, me.global_position)
	# Asleep when you are far away; wakes when you come back.
	var far := away > t.rival_roam_active_range
	if bot.is_asleep():
		if not far:
			bot._set_asleep(false)
		return
	if far:
		_idle += delta
		if _idle > 0.5:
			bot._set_asleep(true)
		return
	_idle = 0.0
	me.debug_move = Vector2.ZERO
	if bot.climber.active:
		# Slipped onto a wall by accident: let go and walk on.
		bot.climber.let_go()
		return
	_alert -= delta
	_throw_t -= delta
	var sees := _sees_you(away)
	if sees:
		_alert = 4.0
	match state:
		State.FIGHT:
			if _alert <= 0.0:
				bot.stand_down()
				state = State.WANDER
				_has_goal = false
			else:
				_fight(delta, away, sees)
				return
		State.LOOT:
			if sees:
				_cancel_goal()
				state = State.FIGHT
				return
			_loot(delta)
			return
		State.WANDER:
			if sees:
				_cancel_goal()
				state = State.FIGHT
				return
	_wander(delta)


# --- Seeing and fighting -----------------------------------------------------------------

func _sees_you(away: float) -> bool:
	var t := bot.combat.tuning
	var range_m := t.rival_aggro_range
	if bot.weapon != &"" and bot.has_ammo():
		range_m = maxf(range_m, bot.gun_range() * 0.5)
	if away > range_m or bot.combat.protected_reason(bot.target) == "grace":
		return false
	if Vitals_downed():
		return false
	var from := Combat.body_pos(bot.climber)
	return Combat.can_see(bot.body, from, Combat.body_pos(bot.target))


func Vitals_downed() -> bool:
	var vitals := get_node_or_null(^"/root/Vitals")
	return vitals != null and vitals.get(&"is_downed") == true


func _fight(delta: float, away: float, sees: bool) -> void:
	var me := bot.body
	var you := bot.target.player
	var to_you := you.global_position - me.global_position
	to_you.y = 0.0
	var dir := to_you.normalized() if to_you.length() > 0.01 else Vector3.FORWARD
	var armed := bot.has_ammo()
	var want_close := 16.0 if armed else 5.5
	var want_far := 7.0 if armed else 3.5
	var move := Vector3.ZERO
	if away > want_close:
		move = dir
	elif away < want_far:
		move = -dir * 0.6
	else:
		# Circle you a little so it isn't a still target.
		_sidestep_t -= delta
		if _sidestep_t <= 0.0:
			_sidestep_t = randf_range(0.8, 1.8)
			_side = -_side
		move = dir.rotated(Vector3.UP, PI * 0.5 * _side) * 0.5
	if sees and bot.has_ammo():
		bot.fire_at(bot.target, delta)
		if bot.wielder != null:
			bot.wielder.face(dir)
	elif sees and _throw_t <= 0.0 and away < bot.combat.tuning.rival_throw_range * 1.6 and not armed:
		_throw_t = bot.combat.tuning.rival_throw_cooldown
		bot.throw_at(bot.target)
	_walk(move, delta)


# --- Looting and wandering ----------------------------------------------------------------

func _loot(delta: float) -> void:
	bot.body.debug_move = Vector2.ZERO
	_loot_t -= delta
	if _loot_t > 0.0:
		return
	var found: Array = []
	if not is_instance_valid(_goal_node):
		_goal_node = null
	if _goal_node is LootContainer and (_goal_node as LootContainer).can_interact():
		found = (_goal_node as LootContainer).rival_loot()
	elif _goal_node is WeaponPickup:
		var stack := (_goal_node as WeaponPickup).rival_take()
		if not stack.is_empty():
			found = [stack]
	if not found.is_empty():
		bot.take_loot(found)
		bot.looted.emit(bot.body.global_position)
	_cancel_goal()
	state = State.WANDER
	_wander_wait = randf_range(0.5, 2.0)


func _cancel_goal() -> void:
	if is_instance_valid(_goal_node) and _goal_node is LootContainer and (_goal_node as LootContainer).claimed_by == bot:
		(_goal_node as LootContainer).claimed_by = null
	_goal_node = null
	_has_goal = false


func _wander(delta: float) -> void:
	if _wander_wait > 0.0:
		_wander_wait -= delta
		return
	if not _has_goal:
		_pick_goal()
	var to := _goal - bot.body.global_position
	to.y = 0.0
	if to.length() < ARRIVE:
		if is_instance_valid(_goal_node):
			state = State.LOOT
			_loot_t = bot.combat.tuning.rival_loot_sec
		else:
			_has_goal = false
			_wander_wait = randf_range(1.0, 3.5)
		return
	_walk(to.normalized(), delta)


## Heads for the nearest chest, backpack or gun nobody has looted, else a spot on the map.
func _pick_goal() -> void:
	_has_goal = true
	var here := bot.body.global_position
	if guard_home != Vector3.INF:
		_goal = _guard_point()
		return
	var best: Node3D
	var best_d := 1.0e9
	for n in get_tree().get_nodes_in_group(&"loot_containers"):
		var c := n as LootContainer
		if c == null or not c.can_interact() or (is_instance_valid(c.claimed_by) and c.claimed_by != bot):
			continue
		if c.has_meta("climb_only"):
			continue  # up a cliff: a walking rival would only stand below it
		var d := _flat(c.global_position, here)
		if d < best_d and d < 160.0:
			best = c
			best_d = d
	for n in get_tree().get_nodes_in_group(&"interactables"):
		var w := n as WeaponPickup
		if w == null or not w.can_interact() or w.item_id == PlayerCombat.ROCK:
			continue
		if bot.weapon != &"" and GunDB.is_gun(w.item_id) and int(RivalBot.GUN_RANK.get(w.item_id, 0)) <= int(RivalBot.GUN_RANK.get(bot.weapon, 0)):
			continue
		var d := _flat(w.global_position, here)
		if d < best_d and d < 160.0:
			best = w
			best_d = d
	if best != null and randf() < loot_bias:
		_goal_node = best
		_goal = best.global_position
		if best is LootContainer:
			(best as LootContainer).claimed_by = bot
		return
	# Nothing to loot nearby: amble somewhere new.
	var ang := randf() * TAU
	var r := randf_range(25.0, 70.0)
	var p := here + Vector3(sin(ang), 0, cos(ang)) * r
	if terrain != null:
		var h := terrain.height_at(p.x, p.z)
		var tries := 0
		while (terrain.edge_distance(p.x, p.z) < 12.0 or absf(h - here.y) > 8.0) and tries < 6:
			ang = randf() * TAU
			p = here + Vector3(sin(ang), 0, cos(ang)) * r
			h = terrain.height_at(p.x, p.z)
			tries += 1
		p.y = h
	_goal = p


## A spot near the exit for a guard to amble to.
func _guard_point() -> Vector3:
	var radius := bot.combat.tuning.rival_exit_guard_radius
	var ang := randf() * TAU
	var p := guard_home + Vector3(sin(ang), 0, cos(ang)) * randf_range(3.0, radius)
	if terrain != null:
		p.y = terrain.height_at(p.x, p.z)
	return p


## Walks along `dir` (flat, world space), hopping or sidestepping when stuck.
func _walk(dir: Vector3, delta: float) -> void:
	var me := bot.body
	var move := dir
	if _sidestep_t > 0.0 and state != State.FIGHT:
		_sidestep_t -= delta
		move = move.rotated(Vector3.UP, 1.1 * _side)
	me.debug_move = Vector2(move.x, move.z).limit_length(1.0)
	if bot.weapon != &"" and not bot.has_ammo() or state != State.FIGHT:
		bot.stand_down()
	_check_t += delta
	if _check_t >= 0.6:
		_check_t = 0.0
		var moved := _flat(me.global_position, _last_pos)
		_last_pos = me.global_position
		if dir.length() > 0.3 and moved < 0.35:
			_stuck += 1
			me.jump()
			if _stuck >= 2:
				_side = -_side if randf() < 0.5 else _side
				_sidestep_t = 1.2
			if _stuck >= 5:
				_stuck = 0
				_cancel_goal()
				if state != State.FIGHT:
					_has_goal = false
		else:
			_stuck = 0


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
