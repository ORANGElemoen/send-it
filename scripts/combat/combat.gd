class_name Combat
extends Node
## Combat rules for the prototype (see docs/combat.md).
## On the wall you don't lose health, you lose grip: every hit drains the
## climber's grip, the ice axe also shoves them along the wall, and at zero grip
## the climber slips off by itself. Gravity does the rest. On the ground a hit
## leaves you winded (low grip), so you can't jump straight onto a wall.
## Talks to players only through public values (Player.climbing, body_center,
## landed; Climber.grip, velocity), so it doesn't care how climbing works.

signal hit_landed(target: Player, kind: StringName)
signal hit_blocked(target: Player, reason: String)

const ROCK := &"rock"
const AXE := &"axe"
const GUN := &"gun"
## Only real falls give a grace window (Player.landed fires from 0.5 m).
const MIN_FALL_FOR_GRACE := 1.0

@export var tuning: Tuning

## Game time in seconds (follows physics frames, so pauses and tests behave).
var time := 0.0

var _players: Array[Player] = []
var _climbers: Dictionary = {}  # Player -> Climber
var _grace_until: Dictionary = {}  # Player -> time
var _hit_until: Dictionary = {}  # Player -> time


func _physics_process(delta: float) -> void:
	time += delta


func register(p: Player, c: Climber) -> void:
	if p in _players:
		return
	_players.append(p)
	_climbers[p] = c
	p.landed.connect(func(fall_m: float, _hard: bool) -> void:
		if fall_m >= MIN_FALL_FOR_GRACE:
			_grace_until[p] = time + tuning.fall_grace_sec)


func players() -> Array[Player]:
	return _players


func climber_of(p: Player) -> Climber:
	return _climbers.get(p) as Climber


## Centre of a player's body in world space, on the wall or on foot.
static func body_pos(p: Player) -> Vector3:
	return p.body_center()


## Launch velocity that lands a ballistic throw from `from` on `to`.
static func aim_velocity(from: Vector3, to: Vector3, speed: float, gravity: float) -> Vector3:
	var t := maxf(from.distance_to(to) / speed, 0.05)
	return (to - from) / t + Vector3.UP * 0.5 * gravity * t


## "" when the player can be hit right now, else why not.
func protected_reason(p: Player) -> String:
	if not p.climbing and not p.is_on_floor():
		return "falling"
	if time < float(_grace_until.get(p, 0.0)):
		return "grace"
	if time < float(_hit_until.get(p, 0.0)):
		return "cooldown"
	return ""


## Applies a hit coming from `from`. Returns false if fairness rules blocked it.
func hit(p: Player, kind: StringName, from: Vector3) -> bool:
	var why := protected_reason(p)
	if why != "":
		hit_blocked.emit(p, why)
		return false
	var c := climber_of(p)
	var dmg := tuning.rock_grip_damage
	if kind == AXE:
		dmg = tuning.axe_grip_damage
	elif kind == GUN:
		dmg = tuning.gun_grip_damage
	c.grip = maxf(c.grip - dmg, 0.0)  # at 0 on a wall, the climber slips by itself
	if kind == AXE and p.climbing:
		var side := signf((c.torso() - from).dot(c.right))
		c.velocity.x += (side if side != 0.0 else 1.0) * tuning.axe_shove
	_hit_until[p] = time + tuning.hit_cooldown_sec
	hit_landed.emit(p, kind)
	return true
