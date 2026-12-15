class_name PlayerCombat
extends Node
## Your combat inputs: G throws a rock, V swings the ice axe, T fires the
## flare pistol. On the wall you need a free hand for the rock or the axe (hang
## off one hand, or hold a hand button so that hand is off its hold). The pistol
## needs a planted stance: on the ground, or standing on a ledge with no hands on.
## Rocks and shots lock on to a rival in front of you; on the wall "in front"
## means above you.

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
var _flash: Callable


func setup(rules: Combat, player_climber: Climber, ground_player: Player, flash: Callable) -> void:
	combat = rules
	climber = player_climber
	player = ground_player
	_flash = flash
	rocks = combat.tuning.rocks_max
	ammo = combat.tuning.gun_ammo
	_register_input(&"throw_rock", KEY_G)
	_register_input(&"axe_swing", KEY_V)
	_register_input(&"fire_gun", KEY_T)


func _register_input(action: StringName, key: Key) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	InputMap.action_add_event(action, ev)


func _unhandled_input(event: InputEvent) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event.is_action_pressed(&"throw_rock"):
		throw_rock()
	elif event.is_action_pressed(&"axe_swing"):
		swing_axe()
	elif event.is_action_pressed(&"fire_gun"):
		fire_gun()


func _process(_delta: float) -> void:
	# Pick up rocks (and, for the prototype, flares) back on the ground.
	if not player.climbing and (rocks < combat.tuning.rocks_max or ammo < combat.tuning.gun_ammo):
		rocks = combat.tuning.rocks_max
		ammo = combat.tuning.gun_ammo
		rocks_changed.emit(rocks)


func has_free_hand() -> bool:
	if not player.climbing:
		return true
	return climber.state == Climber.State.CLIMBING and (climber.hands_on() < 2 or climber.is_standing())


## Ground, or standing on a ledge with both hands off: you can aim a gun.
func is_planted() -> bool:
	if not player.climbing:
		return player.is_on_floor()
	return climber.state == Climber.State.CLIMBING and climber.is_standing() and climber.hands_on() == 0


## Hitscan flare pistol. Returns true if it hit a rival.
func fire_gun() -> bool:
	if combat.time < _gun_ready_at:
		return false
	if not is_planted():
		_flash.call("Can't aim a gun while hanging: stand on a ledge or the ground", Color("f2c14e"))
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
	var to := Combat.body_pos(target) if target != null else from + dir * combat.tuning.gun_range
	fired.emit(from, to, hit)
	return hit


func throw_rock() -> ThrownRock:
	if combat.time < _throw_ready_at:
		return null
	if rocks <= 0:
		_flash.call("Out of rocks: walk on the ground to pick some up", Color("f2c14e"))
		return null
	if not has_free_hand():
		_flash.call("Free a hand to throw", Color("f2c14e"))
		return null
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
	get_parent().add_child(rock)
	rock.global_position = from
	rocks -= 1
	rocks_changed.emit(rocks)
	_throw_ready_at = combat.time + combat.tuning.throw_cooldown_sec
	return rock


## Returns true if the swing connected with a rival.
func swing_axe() -> bool:
	if combat.time < _axe_ready_at:
		return false
	if not has_free_hand():
		_flash.call("Free a hand to swing the axe", Color("f2c14e"))
		return false
	_axe_ready_at = combat.time + combat.tuning.axe_cooldown_sec
	var from := _body_pos()
	var best: Climber = null
	for c in combat.climbers():
		if c == climber or not c.active:
			continue
		var d := from.distance_to(Combat.body_pos(c))
		if d <= combat.tuning.axe_reach and (best == null or d < from.distance_to(Combat.body_pos(best))):
			best = c
	var hit := best != null and combat.hit(best, Combat.AXE, from)
	if best == null:
		_flash.call("Swing! (nobody in reach)", Color("fff3e0"))
	swung.emit(hit)
	return hit


func _body_pos() -> Vector3:
	if player.climbing:
		return Combat.body_pos(climber)
	return player.global_position + Vector3(0, 1.1, 0)


func _hand_pos() -> Vector3:
	if player.climbing:
		return Combat.body_pos(climber) + Vector3(0, 0.45, 0.12)
	return player.global_position + Vector3(0, 1.5, 0)


func _aim_dir() -> Vector3:
	if player.climbing:
		return Vector3.UP
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return Vector3.FORWARD
	return -cam.global_transform.basis.z


## A rival within range inside the aim-assist cone, nearest to the aim line.
func _lock_on(from: Vector3, dir: Vector3, max_range: float) -> Climber:
	var best: Climber = null
	var cone := combat.tuning.wall_aim_assist_deg if player.climbing else combat.tuning.aim_assist_deg
	var best_angle := deg_to_rad(cone)
	for c in combat.climbers():
		if c == climber or not c.active:
			continue
		var to := Combat.body_pos(c) - from
		if to.length() > max_range:
			continue
		var angle := dir.angle_to(to)
		if angle <= best_angle:
			best_angle = angle
			best = c
	return best
