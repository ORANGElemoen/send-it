class_name Combat
extends Node
## Combat rules for the prototype (see docs/combat.md).
## On the wall you don't lose health, you lose grip: a hit drains grip from a
## hand, and an ice axe can knock a hand off its hold. Gravity does the rest.
## Works on any Climber through its public grip, torso and state, so it doesn't
## depend on how the climbing itself is controlled.

signal hit_landed(target: Climber, kind: StringName, knocked_hand: int)
signal hit_blocked(target: Climber, reason: String)

const ROCK := &"rock"
const AXE := &"axe"
const GUN := &"gun"
## Stepping onto the wall also counts as a "landing"; only real falls give grace.
const MIN_FALL_FOR_GRACE := 0.3

@export var tuning: Tuning

## Game time in seconds (follows physics frames, so pauses and tests behave).
var time := 0.0

var _climbers: Array[Climber] = []
var _grace_until: Dictionary = {}  # Climber -> time
var _knock_until: Dictionary = {}  # Climber -> time


func _physics_process(delta: float) -> void:
	time += delta


func register(c: Climber) -> void:
	if c in _climbers:
		return
	_climbers.append(c)
	c.landed.connect(func(fall_m: float, _hard: bool) -> void:
		if fall_m > MIN_FALL_FOR_GRACE:
			_grace_until[c] = time + tuning.fall_grace_sec)


func climbers() -> Array[Climber]:
	return _climbers


## Centre of a climber's body in world space.
static func body_pos(c: Climber) -> Vector3:
	return Vector3(c.torso.x, c.torso.y, Climber.BODY_Z)


## Launch velocity that lands a ballistic throw from `from` on `to`.
static func aim_velocity(from: Vector3, to: Vector3, speed: float, gravity: float) -> Vector3:
	var t := maxf(from.distance_to(to) / speed, 0.05)
	return (to - from) / t + Vector3.UP * 0.5 * gravity * t


## "" when the climber can be hit right now, else why not.
func protected_reason(c: Climber) -> String:
	if not c.active:
		return "not climbing"
	if c.state == Climber.State.FALLING:
		return "falling"
	if time < float(_grace_until.get(c, 0.0)):
		return "grace"
	return ""


func in_grace(c: Climber) -> bool:
	return time < float(_grace_until.get(c, 0.0))


## Applies a hit coming from `from`. Returns false if fairness rules blocked it.
func hit(c: Climber, kind: StringName, from: Vector3) -> bool:
	var why := protected_reason(c)
	if why != "":
		hit_blocked.emit(c, why)
		return false
	var hand := _hand_facing(c, from)
	var knocked := -1
	if kind == AXE and c.hold_of(hand) != null and time >= float(_knock_until.get(c, 0.0)):
		c.grip[hand] = 0.0  # the climber's own grip check makes the hand slip
		knocked = hand
		_knock_until[c] = time + tuning.knock_cooldown_sec
	else:
		var dmg := tuning.rock_grip_damage
		if kind == AXE:
			dmg = tuning.axe_grip_damage
		elif kind == GUN:
			dmg = tuning.gun_grip_damage
		c.grip[hand] = maxf(c.grip[hand] - dmg, 0.0)
	hit_landed.emit(c, kind, knocked)
	return true


## The hand on the side the hit comes from, or the other one if that is free.
func _hand_facing(c: Climber, from: Vector3) -> int:
	var hand := Climber.Limb.LEFT_HAND if from.x < c.torso.x else Climber.Limb.RIGHT_HAND
	if c.hold_of(hand) == null and c.hold_of(1 - hand) != null:
		hand = 1 - hand
	return hand

