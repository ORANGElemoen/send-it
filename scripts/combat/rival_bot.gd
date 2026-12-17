class_name RivalBot
extends Node
## Drives an AI rival: a Player like yours, steered instead of controlled. It
## waits at the foot of its route, races you up when you come near, and throws
## rocks down when you climb below it. Every throw is telegraphed with "ROCK!".
## Once it has topped out and you've gone far away, it goes back to the start.
## Waiting rivals far from you sleep: walking physics and animation for a whole
## map of them, 120 times a second, cost more than everything else together.

signal summited
## Killed: where they fell and what was in their pack (a bag for you to loot).
signal died(where: Vector3, items: Array)
signal threw_rock
## About to throw: the target has rival_warn_sec to get out of the way.
signal warned

var climber: Climber
var body: Player
var target: Climber
var combat: Combat
var started := false
var finished := false
var health := 100.0
var dead := false
var _respawn_in := 0.0
var _layer := 0

## The route: the point on the floor at its foot, the way the wall faces, and
## how high the top is.
var foot := Vector3.ZERO
var out := Vector3.BACK
var height := 14.0

var _start_timer := 0.0
var _throw_timer := 0.0
var _warn_timer := -1.0
var _resting := false
var _idle_time := 0.0

## How far past the longest gun's range a rival has to be before it sleeps (m).
const SLEEP_MARGIN := 10.0


func setup(rival: Climber, player_climber: Climber, rules: Combat, route_foot: Vector3, route_out: Vector3, route_height: float) -> void:
	climber = rival
	body = rival.player
	target = player_climber
	combat = rules
	foot = route_foot
	out = route_out
	height = route_height
	_layer = body.collision_layer
	combat.hit_landed.connect(_on_hit_landed)
	body.landed.connect(_on_landed)
	reset()


## Back to the foot of the route, waiting for you.
func reset() -> void:
	_revive()
	_set_asleep(false)
	if climber.active:
		climber.let_go()
	var side := Vector3.UP.cross(out)
	body.global_position = foot + out * 2.0 + side * 1.6 + Vector3.UP * 0.05
	body.velocity = Vector3.ZERO
	body.debug_move = Vector2.ZERO
	climber.grip = climber.tuning.max_grip
	started = false
	finished = false
	_start_timer = 0.0
	_warn_timer = -1.0


func _physics_process(delta: float) -> void:
	if climber == null:
		return
	body.debug_move = Vector2.ZERO
	if dead:
		_respawn_in -= delta
		if _respawn_in <= 0.0 and _flat_distance(target.player.global_position, foot) > combat.tuning.rival_wake_range:
			reset()
		return
	var away := _flat_distance(target.player.global_position, foot)
	_update_sleep(away, delta)
	if not started:
		if away > combat.tuning.rival_wake_range:
			_start_timer = 0.0
			return
		_start_timer += delta
		started = _start_timer >= combat.tuning.rival_start_delay or target.active
		return
	if away > combat.tuning.rival_wake_range * 2.0:
		reset()
		return
	if finished:
		return
	if not body.climbing and body.is_on_floor() and body.global_position.y > foot.y + height - 0.3:
		finished = true
		summited.emit()
		return
	_update_throw(delta)
	if _warn_timer < 0.0:
		body.debug_move = _steer()


func is_asleep() -> bool:
	return body.process_mode == Node.PROCESS_MODE_DISABLED


## Sleeps once it has stood still at the foot for a moment with you far away.
func _update_sleep(away: float, delta: float) -> void:
	var far := away > maxf(combat.tuning.rifle_range, combat.tuning.rival_wake_range) + SLEEP_MARGIN
	if is_asleep():
		if not far:
			_set_asleep(false)
		return
	var idle := far and not started and not body.climbing and body.is_on_floor()
	_idle_time = _idle_time + delta if idle else 0.0
	if _idle_time > 0.5:
		_set_asleep(true)


func _set_asleep(asleep: bool) -> void:
	_idle_time = 0.0
	body.process_mode = Node.PROCESS_MODE_DISABLED if asleep else Node.PROCESS_MODE_INHERIT


func _steer() -> Vector2:
	var side := Vector3.UP.cross(out)
	var pos := body.global_position
	var across := clampf((_route_x() - (pos - foot).dot(side)) * 3.0, -1.0, 1.0)
	if body.climbing:
		return Vector2(across, -1.0)
	var move: Vector3
	if pos.y > foot.y + 0.5:
		# On a rest ledge: wait for the grip to come back, then carry on.
		if climber.grip_ratio() < 0.6:
			_resting = true
		elif climber.grip_ratio() > 0.95:
			_resting = false
		if _resting:
			return Vector2.ZERO
		move = -out + side * across * 0.3
	elif _flat_distance(pos, foot) > 1.5:
		move = foot + out * 0.5 - pos
	else:
		move = -out
	move.y = 0.0
	move = move.normalized()
	return Vector2(move.x, move.z)  # without a camera, this is in world space


## Where the hand holds just above are, along the wall from the foot.
func _route_x() -> float:
	var side := Vector3.UP.cross(out)
	var sum := 0.0
	var count := 0
	var around := foot + Vector3.UP * (body.global_position.y - foot.y + 2.0)
	for h in Hold.near(around, 1.4):
		var v := h.global_position - foot
		if h.for_hands() and absf(v.dot(out)) < 0.6 and absf(v.dot(side)) < 1.1 \
				and absf(v.y - (body.global_position.y - foot.y) - 2.0) < 0.6:
			sum += v.dot(side)
			count += 1
	return sum / count if count > 0 else 0.0


func can_see_target() -> bool:
	if not climber.active or climber.mantling or not target.active or combat.protected_reason(target) != "":
		return false
	var d := Combat.body_pos(target) - Combat.body_pos(climber)
	return d.y < -0.8 and d.length() < combat.tuning.rival_throw_range \
		and Combat.can_see(body, Combat.body_pos(climber), Combat.body_pos(target))


func _update_throw(delta: float) -> void:
	if _warn_timer >= 0.0:
		_warn_timer -= delta
		if _warn_timer < 0.0 and can_see_target():
			throw_at(target)
		return
	_throw_timer -= delta
	if _throw_timer <= 0.0 and can_see_target():
		_warn_timer = combat.tuning.rival_warn_sec
		_throw_timer = combat.tuning.rival_throw_cooldown / _storm_boost()
		warned.emit()


## Throws a rock at a climber right now (also used by tests).
func throw_at(who: Climber) -> ThrownRock:
	var rock := ThrownRock.new()
	rock.combat = combat
	rock.thrower = climber
	var from := Combat.body_pos(climber) + climber.normal * 0.15
	rock.velocity = Combat.aim_velocity(from, Combat.body_pos(who), combat.tuning.rock_speed, combat.tuning.rock_gravity)
	add_child(rock)
	rock.global_position = from
	threw_rock.emit()
	return rock


static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## A hit on this rival: bullets always cost health, other blows only on the ground
## (on a wall they drain grip, as for you).
func _on_hit_landed(who: Climber, kind: StringName, _slipped: bool) -> void:
	if who != climber or dead:
		return
	var t := combat.tuning
	if Combat.is_bullet(kind):
		_hurt(combat.last_damage * t.rival_health_per_grip)
	elif not climber.active:
		match kind:
			Combat.AXE:
				_hurt(t.axe_health_damage)
			_:
				_hurt(t.rock_health_damage)


func _on_landed(fall_m: float, _hard: bool) -> void:
	var over := fall_m - combat.tuning.fall_damage_from_m
	# Not before it has set off: it may drop in from where the world put it.
	if over > 0.0 and started and not dead:
		_hurt(over * combat.tuning.fall_damage_per_m)


func _hurt(amount: float) -> void:
	health = maxf(health - amount, 0.0)
	if health <= 0.0:
		_die()


func _die() -> void:
	dead = true
	_respawn_in = combat.tuning.rival_respawn_sec
	var where := body.global_position
	if climber.active:
		climber.let_go()
	combat.set_dead(climber, true)
	body.debug_move = Vector2.ZERO
	body.visible = false
	body.collision_layer = 0
	_set_asleep(true)
	died.emit(where, _pack_items())


func _revive() -> void:
	dead = false
	health = combat.tuning.rival_health
	combat.set_dead(climber, false)
	body.visible = true
	if _layer != 0:
		body.collision_layer = _layer


## What a rival was carrying: some supplies, now and then a weapon or a find.
func _pack_items() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var items: Array = [
		{"id": &"energy_bar", "count": rng.randi_range(1, 2)},
		{"id": &"bolts", "count": rng.randi_range(40, 160)},
	]
	var extras: Array[Dictionary] = [
		{"id": &"chalk", "count": 2}, {"id": &"bandage", "count": 1},
		{"id": &"rope", "count": 1}, {"id": &"pitons", "count": 3},
		{"id": &"pistol_ammo", "count": 12}, {"id": &"rifle_ammo", "count": 30},
		{"id": &"old_watch", "count": 1}, {"id": &"water", "count": 1},
	]
	extras.shuffle()
	for i in rng.randi_range(2, 3):
		items.append(extras[i])
	return items


## Rivals throw faster while you are in the storm.
func _storm_boost() -> float:
	var storm := get_tree().get_first_node_in_group(&"storm")
	return float(storm.call(&"throw_boost")) if storm != null else 1.0
