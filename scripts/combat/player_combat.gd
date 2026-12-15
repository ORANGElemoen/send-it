class_name PlayerCombat
extends Node
## Your weapons: left click (or G) throws a rock, right click (or V) swings the
## ice axe, F (or T) fires the flare pistol. On the wall, throwing or swinging takes a
## hand off the rock for a moment, so it costs some grip. The pistol only works
## standing up, on the ground or a ledge.
## Rocks and shots lock on to a rival in front of you; on the wall, to the
## nearest one in sight.

signal rocks_changed(count: int)
signal swung(hit: bool)
signal fired(from: Vector3, to: Vector3, hit: bool)

var combat: Combat
var climber: Climber
var player: Player
var rocks := 0
var ammo := 0

var _throw_ready_at := 0.0
var _axe_ready_at := 0.0
var _gun_ready_at := 0.0
var _refill_t := 0.0
var _flash: Callable


func setup(rules: Combat, player_climber: Climber, ground_player: Player, flash: Callable) -> void:
	combat = rules
	climber = player_climber
	player = ground_player
	_flash = flash
	rocks = int(combat.tuning.rocks_max)
	ammo = int(combat.tuning.gun_ammo)


func _unhandled_input(event: InputEvent) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or not player.input_enabled:
		return
	if event.is_action_pressed(&"throw_rock"):
		throw_rock()
	elif event.is_action_pressed(&"axe_swing"):
		swing_axe()
	elif event.is_action_pressed(&"fire_gun"):
		fire_gun()


func _physics_process(delta: float) -> void:
	# Pick up rocks (and, for the prototype, flares) one by one on the ground.
	if player == null or player.climbing or player.global_position.y > 0.5:
		return
	_refill_t += delta
	if _refill_t < combat.tuning.refill_sec:
		return
	_refill_t = 0.0
	ammo = mini(ammo + 1, int(combat.tuning.gun_ammo))
	if rocks < int(combat.tuning.rocks_max):
		rocks += 1
		rocks_changed.emit(rocks)


## Standing on the ground or a ledge: you can aim a gun.
func is_planted() -> bool:
	return not player.climbing and player.is_on_floor()


## Hitscan flare pistol. Returns true if it hit a rival.
func fire_gun() -> bool:
	if combat.time < _gun_ready_at:
		return false
	if not is_planted():
		_flash.call("You need both feet down to aim: stand on a ledge or the ground", Color("f2c14e"))
		return false
	if ammo <= 0:
		_flash.call("Out of flares", Color("f2c14e"))
		return false
	ammo -= 1
	_gun_ready_at = combat.time + combat.tuning.gun_cooldown_sec
	var from := _hand_pos()
	var dir := _aim_dir()
	var target := _lock_on(from, dir, combat.tuning.gun_range)
	var hit := target != null and combat.hit(target, Combat.GUN, from)
	var to := from + dir * combat.tuning.gun_range
	if target != null:
		to = Combat.body_pos(target)
	else:
		var wall := player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
		if not wall.is_empty():
			to = wall["position"]
	fired.emit(from, to, hit)
	return hit


func throw_rock() -> ThrownRock:
	if combat.time < _throw_ready_at or climber.mantling:
		return null
	if rocks <= 0:
		_flash.call("Out of rocks: walk on the ground to pick some up", Color("f2c14e"))
		return null
	_pay_grip()
	var from := _hand_pos()
	var dir := _aim_dir()
	var rock := ThrownRock.new()
	rock.combat = combat
	rock.thrower = climber
	var target := _lock_on(from, dir, combat.tuning.rock_range)
	if target != null:
		rock.velocity = Combat.aim_velocity(from, Combat.body_pos(target), combat.tuning.rock_speed, combat.tuning.rock_gravity)
	else:
		rock.velocity = dir * combat.tuning.rock_speed + Vector3.UP * 2.0
	add_child(rock)
	rock.global_position = from
	rocks -= 1
	rocks_changed.emit(rocks)
	_throw_ready_at = combat.time + combat.tuning.throw_cooldown_sec
	return rock


## Returns true if the swing connected with a rival.
func swing_axe() -> bool:
	if combat.time < _axe_ready_at or climber.mantling:
		return false
	_axe_ready_at = combat.time + combat.tuning.axe_cooldown_sec
	_pay_grip()
	var from := Combat.body_pos(climber)
	var best: Climber = null
	var best_d := combat.tuning.axe_reach
	for c in combat.climbers():
		var d := from.distance_to(Combat.body_pos(c))
		if c != climber and d <= best_d:
			best = c
			best_d = d
	var hit := best != null and combat.hit(best, Combat.AXE, from)
	if best == null:
		_flash.call("Swing! (nobody in reach)", Color("fff3e0"))
	swung.emit(hit)
	return hit


## Never knocks yourself off: the last bit of grip is yours to keep.
func _pay_grip() -> void:
	if player.climbing and not combat.tuning.infinite_grip:
		climber.grip = maxf(climber.grip - combat.tuning.wall_attack_cost, minf(climber.grip, 1.0))


func _hand_pos() -> Vector3:
	var out := climber.normal * 0.15 if player.climbing else Vector3.ZERO
	return Combat.body_pos(climber) + Vector3.UP * 0.45 + out


func _aim_dir() -> Vector3:
	var cam := player.get_viewport().get_camera_3d()
	if player.climbing or cam == null:
		return Vector3.UP if player.climbing else Vector3.FORWARD
	return -cam.global_basis.z


## On foot: the visible rival nearest to the aim line, inside the aim-assist
## cone. On the wall: the nearest visible rival.
func _lock_on(from: Vector3, dir: Vector3, max_range: float) -> Climber:
	var best: Climber = null
	var best_score := INF if player.climbing else deg_to_rad(combat.tuning.aim_assist_deg)
	for c in combat.climbers():
		if c == climber:
			continue
		var to := Combat.body_pos(c) - from
		var score := to.length() if player.climbing else dir.angle_to(to)
		if to.length() <= max_range and score <= best_score and Combat.can_see(player, from, Combat.body_pos(c)):
			best = c
			best_score = score
	return best
