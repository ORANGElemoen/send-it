class_name PlayerCombat
extends Node
## Your combat inputs: left mouse throws a rock, right mouse swings the ice axe,
## F fires the flare pistol. On the wall, throwing or swinging costs grip. The
## pistol needs a planted stance: on the ground or standing on a ledge, never
## while climbing. Rocks and shots lock on to a rival in front of you; on the
## wall "in front" means above you.

signal fired(from: Vector3, to: Vector3, hit: bool)

var combat: Combat
var player: Player
var climber: Climber
var rocks := 0
var ammo := 0

var _throw_ready_at := 0.0
var _axe_ready_at := 0.0
var _gun_ready_at := 0.0
var _flash: Callable


func setup(rules: Combat, me: Player, my_climber: Climber, flash: Callable) -> void:
	combat = rules
	player = me
	climber = my_climber
	_flash = flash
	rocks = combat.tuning.rocks_max
	ammo = combat.tuning.gun_ammo
	_register_mouse(&"throw_rock", MOUSE_BUTTON_LEFT)
	_register_mouse(&"axe_swing", MOUSE_BUTTON_RIGHT)
	_register_key(&"fire_gun", KEY_F)


func _register_key(action: StringName, key: Key) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	InputMap.action_add_event(action, ev)


func _register_mouse(action: StringName, button: MouseButton) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	var ev := InputEventMouseButton.new()
	ev.button_index = button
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
	if not player.climbing and player.is_on_floor() and player.global_position.y < 0.5 \
			and (rocks < combat.tuning.rocks_max or ammo < combat.tuning.gun_ammo):
		rocks = combat.tuning.rocks_max
		ammo = combat.tuning.gun_ammo


## On the ground or a ledge (not climbing, not in the air): you can aim a gun.
func is_planted() -> bool:
	return not player.climbing and player.is_on_floor()


## Can use a hand right now. On the wall it costs grip, and not mid-leap.
func _can_attack(what: String) -> bool:
	if not player.climbing:
		return true
	if climber.mantling or climber.is_leaping():
		return false
	if climber.grip <= combat.tuning.wall_attack_grip_cost:
		_flash.call("Too pumped to %s" % what, Color("f2c14e"))
		return false
	climber.grip -= combat.tuning.wall_attack_grip_cost
	return true


## Hitscan flare pistol. Returns true if it hit a rival.
func fire_gun() -> bool:
	if combat.time < _gun_ready_at:
		return false
	if not is_planted():
		_flash.call("Can't aim a gun while climbing: stand on a ledge or the ground", Color("f2c14e"))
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
	if not _can_attack("throw"):
		return null
	var from := _hand_pos()
	var dir := _aim_dir()
	var rock := ThrownRock.new()
	rock.combat = combat
	rock.thrower = player
	var target := _lock_on(from, dir, combat.tuning.rock_range)
	if target != null:
		rock.velocity = Combat.aim_velocity(from, Combat.body_pos(target), combat.tuning.rock_speed, combat.tuning.rock_gravity)
	else:
		rock.velocity = dir * combat.tuning.rock_speed + Vector3.UP * 2.0
	get_parent().add_child(rock)
	rock.global_position = from
	rocks -= 1
	_throw_ready_at = combat.time + combat.tuning.throw_cooldown_sec
	return rock


## Returns true if the swing connected with a rival.
func swing_axe() -> bool:
	if combat.time < _axe_ready_at:
		return false
	if not _can_attack("swing"):
		return false
	_axe_ready_at = combat.time + combat.tuning.axe_cooldown_sec
	var from := Combat.body_pos(player)
	var best: Player = null
	for p in combat.players():
		if p == player:
			continue
		var d := from.distance_to(Combat.body_pos(p))
		if d <= combat.tuning.axe_reach and (best == null or d < from.distance_to(Combat.body_pos(best))):
			best = p
	if best == null:
		_flash.call("Swing! (nobody in reach)", Color("fff3e0"))
		return false
	return combat.hit(best, Combat.AXE, from)


func _hand_pos() -> Vector3:
	if player.climbing:
		return Combat.body_pos(player) + climber.up * 0.45 + climber.normal * 0.12
	return player.global_position + Vector3(0, 1.5, 0)


func _aim_dir() -> Vector3:
	if player.climbing:
		return climber.up
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return Vector3.FORWARD
	return -cam.global_transform.basis.z


## A rival within range inside the aim-assist cone, nearest to the aim line.
func _lock_on(from: Vector3, dir: Vector3, max_range: float) -> Player:
	var best: Player = null
	var cone := combat.tuning.wall_aim_assist_deg if player.climbing else combat.tuning.aim_assist_deg
	var best_angle := deg_to_rad(cone)
	for p in combat.players():
		if p == player:
			continue
		var to := Combat.body_pos(p) - from
		if to.length() > max_range:
			continue
		var angle := dir.angle_to(to)
		if angle <= best_angle:
			best_angle = angle
			best = p
	return best
