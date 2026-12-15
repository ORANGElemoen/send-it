class_name RivalBot
extends Node
## Drives an AI rival Climber with the same limb moves a player makes
## (lift, aim, place), races up the route, and throws rocks down at you when
## you climb below it. Every throw is telegraphed with a "ROCK!" warning.

signal summited
signal threw_rock

const ORDER: Array[int] = [Climber.Limb.RIGHT_HAND, Climber.Limb.LEFT_HAND, Climber.Limb.RIGHT_FOOT, Climber.Limb.LEFT_FOOT]
const PLACE_DELAY := 0.12

var climber: Climber
var target: Climber
var combat: Combat
var summit_height := 12.2
var started := false
var finished := false

var _move_timer := 0.0
var _place_timer := -1.0
var _aim_point := Vector2.ZERO
var _next_limb := 0
var _throw_timer := 0.0
var _warn_timer := -1.0
var _start_timer := 0.0
var _label: Label3D


func setup(rival: Climber, player_climber: Climber, rules: Combat, summit: float) -> void:
	climber = rival
	target = player_climber
	combat = rules
	summit_height = summit
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 28
	_label.outline_size = 8
	_label.pixel_size = 0.005
	_label.no_depth_test = true
	climber.add_child(_label)
	climber.landed.connect(func(_m: float, _h: bool) -> void: _move_timer = -combat.tuning.fall_grace_sec)


func _tuning() -> Tuning:
	return combat.tuning


func _physics_process(delta: float) -> void:
	if climber == null:
		return
	_update_label()
	if not started:
		_start_timer += delta
		if _start_timer >= _tuning().rival_start_delay or target.active:
			started = true
		return
	if finished or climber.state != Climber.State.CLIMBING:
		_place_timer = -1.0
		_warn_timer = -1.0
		return
	if climber.torso.y >= summit_height:
		finished = true
		summited.emit()
		return
	_update_throw(delta)
	if _warn_timer >= 0.0:
		return  # winding up a throw, not climbing
	if _place_timer >= 0.0:
		climber.set_aim(_aim_point)
		_place_timer -= delta
		if _place_timer < 0.0:
			climber.place_limb(climber.active_limb)
		return
	_move_timer += delta
	if _move_timer >= _tuning().rival_move_interval:
		_move_timer = 0.0
		_try_move()


func _try_move() -> void:
	for attempt in ORDER.size():
		var limb: int = ORDER[_next_limb]
		_next_limb = (_next_limb + 1) % ORDER.size()
		var hold := _best_hold(limb)
		if hold == null:
			continue
		_aim_point = Vector2(hold.global_position.x, hold.global_position.y)
		climber.lift_limb(limb)
		climber.set_aim(_aim_point)
		_place_timer = PLACE_DELAY
		return


## Highest hold this limb can reach, like the smoke-test bot.
func _best_hold(limb: int) -> Hold:
	var c := climber
	if c.is_hand(limb) and c.hands_on() == 1 and c.hold_of(limb) != null and not c.is_standing():
		return null  # never let go of the only hand
	var root := c.root_of(limb)
	var best: Hold = null
	for node in get_tree().get_nodes_in_group("holds"):
		var h := node as Hold
		var p := Vector2(h.global_position.x, h.global_position.y)
		if c.is_hand(limb) and not h.for_hands():
			continue
		if not c.is_hand(limb) and (p.y > root.y - 0.05 or h.for_hands() and h.type != Hold.Type.JUG):
			continue
		if p.distance_to(root) > c.reach_of(limb) * 0.95:
			continue
		if best == null or p.y > best.global_position.y:
			best = h
	if best != null and c.hold_of(limb) == best:
		return null
	return best


func can_see_target() -> bool:
	if not target.active or combat.protected_reason(target) != "":
		return false
	var d := target.torso - climber.torso
	return d.y < -0.8 and d.y > -_tuning().rival_throw_range and absf(d.x) < 2.5


func _update_throw(delta: float) -> void:
	if _warn_timer >= 0.0:
		_warn_timer -= delta
		if _warn_timer < 0.0:
			throw_at(target)
		return
	_throw_timer -= delta
	if _throw_timer <= 0.0 and can_see_target() and climber.active_limb < 0:
		_warn_timer = _tuning().rival_warn_sec
		_throw_timer = _tuning().rival_throw_cooldown


## Throws a rock at a climber right now (also used by tests).
func throw_at(who: Climber) -> ThrownRock:
	var rock := ThrownRock.new()
	rock.combat = combat
	rock.thrower = climber
	var from := Combat.body_pos(climber) + Vector3(0, -0.3, 0.15)
	rock.velocity = Combat.aim_velocity(from, Combat.body_pos(who), _tuning().rock_speed, _tuning().rock_gravity)
	climber.get_parent().add_child(rock)
	rock.global_position = from
	threw_rock.emit()
	return rock


func _update_label() -> void:
	_label.position = Combat.body_pos(climber) + Vector3(0, 0.75, 0.1)
	if _warn_timer >= 0.0:
		_label.text = "ROCK!"
		_label.modulate = Color("ff6b3d")
		_label.font_size = 56
		return
	_label.font_size = 28
	_label.modulate = Color("fff3e0")
	var grip := "L %d%%  R %d%%" % [roundi(climber.grip_ratio(0) * 100.0), roundi(climber.grip_ratio(1) * 100.0)]
	_label.text = "RIVAL\n" + ("Sent it!" if finished else grip)
