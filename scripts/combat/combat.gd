class_name Combat
extends Node
## Combat rules for the prototype (see docs/combat.md).
## On the wall you don't lose health, you lose grip, and at zero grip you slip.
## Gravity does the rest. On the ground a hit makes you stumble.
## Works on any Climber and the Player it belongs to, yours or a rival's.

signal hit_landed(target: Climber, kind: StringName, slipped: bool)
signal hit_blocked(target: Climber, reason: String)

const ROCK := &"rock"
const AXE := &"axe"
const GUN := &"gun"  # the flare pistol
const PISTOL := &"pistol"
const RIFLE := &"rifle"
## Small drops count as landings too; only real falls give grace.
const MIN_FALL_FOR_GRACE := 1.0
const ROAMER_MIN_FALL_FOR_GRACE := 3.0

@export var tuning: Tuning

## Game time in seconds (follows physics frames, so pauses and tests behave).
var time := 0.0
## Who landed (or tried) the latest hit, if known: lets the HUD show your hit markers.
var last_attacker: Climber
## Grip the latest hit took (after any bonus), for the damage number.
var last_damage := 0.0

var _climbers: Array[Climber] = []
var _grace_until: Dictionary[Climber, float] = {}
var _hit_until: Dictionary[Climber, float] = {}
var _dead: Dictionary = {}


func _physics_process(delta: float) -> void:
	time += delta


func register(c: Climber) -> void:
	if c in _climbers:
		return
	_climbers.append(c)
	c.player.landed.connect(func(fall_m: float, _hard: bool) -> void:
		# A roamer hopping a bush or stepping off a ledge isn't a faller: only a real drop
		# gives it grace (else bullets seemed to "do nothing" for 2 s after each hop).
		var needed := ROAMER_MIN_FALL_FOR_GRACE if c.player.walk_only else MIN_FALL_FOR_GRACE
		if fall_m > needed:
			_grace_until[c] = time + tuning.fall_grace_sec)


## Everyone who can be hit (the dead are left out).
func climbers() -> Array[Climber]:
	if _dead.is_empty():
		return _climbers
	var alive: Array[Climber] = []
	for c in _climbers:
		if not _dead.has(c):
			alive.append(c)
	return alive


## Dead climbers can't be hit, seen or targeted until they're revived.
func set_dead(c: Climber, dead: bool) -> void:
	if dead:
		_dead[c] = true
	else:
		_dead.erase(c)


## Centre of a climber's body in world space.
static func body_pos(c: Climber) -> Vector3:
	return c.player.body_center()


## Launch velocity that lands a ballistic throw from `from` on `to`.
static func aim_velocity(from: Vector3, to: Vector3, speed: float, gravity: float) -> Vector3:
	var t := maxf(from.distance_to(to) / speed, 0.05)
	return (to - from) / t + Vector3.UP * 0.5 * gravity * t


## True when no rock is in the way.
static func can_see(node: Node3D, from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	return node.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## "" when the climber can be hit right now, else why not.
func protected_reason(c: Climber, kind: StringName = &"") -> String:
	if in_grace(c):
		return "grace"
	# A staggered target is briefly airborne; bullets must not be blocked by that
	# (it made shots land only about once a second).
	if c.mantling or (not c.active and not c.player.is_on_floor() and not is_bullet(kind)):
		return "falling"
	# Bullets have their own fire rate; only slow hits (rocks, the axe) share a
	# per-target cooldown. It used to block most gun hits.
	if not is_bullet(kind) and time < float(_hit_until.get(c, 0.0)):
		return "cooldown"
	return ""


func in_grace(c: Climber) -> bool:
	return time < float(_grace_until.get(c, 0.0))


## Shots from a gun (the flare pistol, pistol and rifle).
static func is_bullet(kind: StringName) -> bool:
	return kind == GUN or kind == PISTOL or kind == RIFLE


## Grip lost to one hit of this kind.
func damage_for(kind: StringName) -> float:
	match kind:
		AXE:
			return tuning.axe_grip_damage
		GUN:
			return tuning.gun_grip_damage
		PISTOL:
			return tuning.pistol_grip_damage
		RIFLE:
			return tuning.rifle_grip_damage
	return tuning.rock_grip_damage


## Applies a hit coming from `from`. Returns false if fairness rules blocked it.
func hit(c: Climber, kind: StringName, from: Vector3, by: Climber = null, damage_scale := 1.0) -> bool:
	last_attacker = by
	last_damage = 0.0
	var why := protected_reason(c, kind)
	if why != "":
		hit_blocked.emit(c, why)
		return false
	if not is_bullet(kind):
		_hit_until[c] = time + tuning.hit_cooldown_sec
	last_damage = damage_for(kind) * damage_scale
	if not c.active:
		if not is_bullet(kind):
			c.player.stagger(body_pos(c) - from)
		hit_landed.emit(c, kind, false)
		return true
	var damage := damage_for(kind)
	damage *= damage_scale
	c.drain_grip(damage)  # the climber slips by itself at zero
	if kind == AXE:
		var side := signf((body_pos(c) - from).dot(c.right))
		c.velocity.x += (side if side != 0.0 else 1.0) * tuning.axe_shove
	# A piton below you catches the slip: not knocked off.
	hit_landed.emit(c, kind, c.grip <= 0.0 and c.pitons.is_empty())
	return true
