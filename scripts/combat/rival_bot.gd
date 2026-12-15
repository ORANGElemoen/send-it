class_name RivalBot
extends Node
## Drives an AI rival: a second Player with its own Climber, steered through
## the same movement input you use (Player.debug_move), so it runs at the wall,
## climbs, rests on ledges and slips exactly like you do. Throws rocks down at
## you when you climb below it, always shouting "ROCK!" first.

signal summited
signal threw_rock

var rival: Player
var climber: Climber
var target: Player
var combat: Combat
var summit_height := 14.0
var started := false
var finished := false
## func(p: Player) -> float: the x to follow up the wall at p's height.
var route_x: Callable

var _throw_timer := 0.0
var _warn_timer := -1.0
var _start_timer := 0.0
var _label: Label3D


func setup(me: Player, my_climber: Climber, player: Player, rules: Combat, summit: float) -> void:
	rival = me
	climber = my_climber
	target = player
	combat = rules
	summit_height = summit
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 28
	_label.outline_size = 8
	_label.pixel_size = 0.005
	_label.no_depth_test = true
	add_child(_label)


func _tuning() -> Tuning:
	return combat.tuning


func _physics_process(delta: float) -> void:
	if rival == null:
		return
	_update_label()
	if not started:
		rival.debug_move = Vector2.ZERO
		_start_timer += delta
		if _start_timer >= _tuning().rival_start_delay or target.climbing:
			started = true
		return
	if finished:
		rival.debug_move = Vector2.ZERO
		return
	if not rival.climbing and rival.is_on_floor() and rival.global_position.y >= summit_height - 0.2:
		finished = true
		summited.emit()
		return
	_update_throw(delta)
	rival.debug_move = Vector2.ZERO if _warn_timer >= 0.0 else _steer()


## Same idea as the smoke-test bot: head for the route, push up, and rest on a
## ledge until grip is nearly full.
func _steer() -> Vector2:
	var effort := _tuning().rival_effort
	if not rival.climbing and rival.is_on_floor() and rival.global_position.y > 0.5 and climber.grip_ratio() < 0.95:
		return Vector2.ZERO
	var want_x: float = route_x.call(rival) if route_x.is_valid() else rival.global_position.x
	var steer := clampf((want_x - rival.global_position.x) * 4.0, -1.0, 1.0)
	return Vector2(steer, -1.0) * effort


func can_see_target() -> bool:
	if not target.climbing or combat.protected_reason(target) != "":
		return false
	var d := Combat.body_pos(target) - Combat.body_pos(rival)
	return d.y < -0.8 and d.y > -_tuning().rival_throw_range and absf(d.x) < 2.5


func _update_throw(delta: float) -> void:
	if _warn_timer >= 0.0:
		_warn_timer -= delta
		if _warn_timer < 0.0:
			throw_at(target)
		return
	_throw_timer -= delta
	if _throw_timer <= 0.0 and can_see_target() and not climber.is_leaping() and not climber.mantling:
		_warn_timer = _tuning().rival_warn_sec
		_throw_timer = _tuning().rival_throw_cooldown


## Throws a rock at a player right now (also used by tests).
func throw_at(who: Player) -> ThrownRock:
	var rock := ThrownRock.new()
	rock.combat = combat
	rock.thrower = rival
	var from := Combat.body_pos(rival) + Vector3(0, -0.3, 0) + climber.normal * 0.15
	rock.velocity = Combat.aim_velocity(from, Combat.body_pos(who), _tuning().rock_speed, _tuning().rock_gravity)
	rival.get_parent().add_child(rock)
	rock.global_position = from
	threw_rock.emit()
	return rock


func is_warning() -> bool:
	return _warn_timer >= 0.0


func _update_label() -> void:
	_label.global_position = Combat.body_pos(rival) + Vector3(0, 0.75, 0)
	if _warn_timer >= 0.0:
		_label.text = "ROCK!"
		_label.modulate = Color("ff6b3d")
		_label.font_size = 56
		return
	_label.font_size = 28
	_label.modulate = Color("fff3e0")
	_label.text = "RIVAL\n" + ("Sent it!" if finished else "Grip %d%%" % roundi(climber.grip_ratio() * 100.0))
