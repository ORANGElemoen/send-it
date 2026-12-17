class_name Climber
extends Node3D
## Climbing for the Player. Works on any solid surface too steep to walk on
## (Tuning.walk_max_slope_deg), from low-angle slabs to overhangs: push along it
## and the hands and feet find holds by themselves, or smear on bare rock.
## Climbing onto ground gentle enough to walk on stands you up on it.
##
## The Player asks try_grab() / try_mantle() when it runs or jumps at
## something, then calls tick() every physics frame while `active`. Good holds
## under the hands tire you slowly, bare rock quickly. At zero grip you slip.
##
## Bodies in the group "no_climb" can't be climbed.

signal grabbed(limb: int, hold: Hold)
signal slipped
## A piton went in (position), couldn't (reason), or caught a slip (position).
signal piton_placed(pos: Vector3)
signal piton_failed(reason: String)
signal piton_caught(pos: Vector3)
## You pulled one of your pitons back out (position).
signal piton_recovered(pos: Vector3)
## A hand's hold crumbled away under it.
signal hold_crumbled(hold: Hold)
signal loot_picked(item_name: String, weight_kg: float, value: int)
## Loot within reach but no room for it in the pack; it stays where it is.
signal loot_blocked(item_name: String)
signal started_climbing

enum Limb { LEFT_HAND, RIGHT_HAND, LEFT_FOOT, RIGHT_FOOT }

## Shoulders and hips relative to the torso centre (right, up), matched to the
## Universal Animation Library mannequin.
const ROOTS: Array[Vector2] = [Vector2(-0.19, 0.255), Vector2(0.19, 0.255), Vector2(-0.09, -0.255), Vector2(0.09, -0.255)]
## Where each hand and foot likes to be, relative to its shoulder or hip.
const REST: Array[Vector2] = [Vector2(-0.08, 0.36), Vector2(0.08, 0.36), Vector2(-0.08, -0.6), Vector2(0.08, -0.6)]
## Height of the torso centre above the mannequin's feet.
const TORSO_HEIGHT := 1.185
## Distance from the wall to the torso centre.
const BODY_DIST := 0.36
const NO_CLIMB := &"no_climb"
## Polished rock (see RoutePitches): only climbable while leaping across it.
const SMOOTH_ROCK := &"smooth_rock"

@export var tuning: Tuning

var player: Player
## True while on a wall or pulling up onto a ledge.
var active := false
var mantling := false
var grip := 100.0
## Spare grip from liquid chalk and chalk buckets, on top of a full bar. Spent first.
var grip_reserve := 0.0
## Multiplies grip drain on the wall. The Strong Grip skill lowers it for the player.
var drain_scale := 1.0
## Set by the storm: 1 outside it, more inside (grip drains faster).
var storm_scale := 1.0
## Set by what is in your hands (combat): empty hands 1, ice axe less, a gun more.
var hand_drain_mult := 1.0
var carried_weight := 0.0
var carried_value := 0
## The wall's outward direction, and "up" and "right" along it (seen facing it).
var normal := Vector3.BACK
var up := Vector3.UP
var right := Vector3.RIGHT
## Speed along the wall: x right, y up.
var velocity := Vector2.ZERO

var _center := Vector3.ZERO
## Where the body is drawn relative to _center; fades to zero so that grabbing
## a wall or rounding a corner never snaps.
var _offset := Vector3.ZERO
## "Up" for the drawn body; follows `up` smoothly when the slope changes.
var _body_up := Vector3.UP
var _leap_left := 0.0
var _leap := Vector2.ZERO
var _ends: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _anchors: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _step_from: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
## Progress of each limb's current step; 1 = planted.
var _step_t: Array[float] = [1.0, 1.0, 1.0, 1.0]
var _holds: Array[Hold] = [null, null, null, null]
var _mantle_t := 0.0
var _mantle_from := Vector3.ZERO
var _mantle_to := Vector3.ZERO
var _mantle_out := 0.0
var _started := false
var _anim_t := 0.0
var _highlight: Hold = null
## Pitons hammered in this run: {pos: Vector3, normal: Vector3}.
var pitons: Array[Dictionary] = []
var _piton_ready_msec := 0


func _ready() -> void:
	if tuning == null:
		tuning = Tuning.new()
	grip = tuning.max_grip


# --- Queries ------------------------------------------------------------------

func is_hand(limb: int) -> bool:
	return limb <= Limb.RIGHT_HAND


func hold_of(limb: int) -> Hold:
	return _holds[limb]


func end_of(limb: int) -> Vector3:
	return _ends[limb]


func is_leaping() -> bool:
	return _leap_left > 0.0


## Middle of the body as drawn.
func torso() -> Vector3:
	return _center + _offset


func root_of(limb: int) -> Vector3:
	return torso() + right * ROOTS[limb].x + up * ROOTS[limb].y


func reach_of(limb: int) -> float:
	return tuning.arm_length if is_hand(limb) else tuning.leg_length


func grip_ratio() -> float:
	return clampf(grip / tuning.max_grip, 0.0, 1.0)


func is_pumped() -> bool:
	return grip_ratio() < tuning.pump_warning


func weight_factor() -> float:
	return 1.0 + carried_weight * tuning.weight_drain_per_kg


## Grip change per second right now (negative = tiring).
func grip_rate() -> float:
	if not active or mantling:
		return 0.0
	var load := 0.0
	var big_holds := 0
	for hand in 2:
		var type := int(_holds[hand].type) if _holds[hand] != null else -1
		load += tuning.drain_for(type) * 0.5
		big_holds += int(type == Hold.Type.JUG)
	var still := velocity.length() < 0.15
	if still and big_holds == 2:
		return tuning.jug_rest_per_sec
	if still and _near_piton():
		return tuning.piton_rest_per_sec
	load *= tuning.slope_drain(normal)
	return -tuning.climb_drain_per_sec * drain_scale * storm_scale * hand_drain_mult * load * weight_factor() * (tuning.hang_drain_share if still else 1.0)


## Small shake for tired hands, used by the rig.
func pump_shake(hand: int) -> Vector3:
	if not is_pumped() or mantling:
		return Vector3.ZERO
	var amp := 0.012 * (1.0 - grip_ratio() / maxf(tuning.pump_warning, 0.01)) + 0.004
	return (right * sin(_anim_t * 70.0 + hand) + up * cos(_anim_t * 53.0 + hand)) * amp


# --- Getting on and off -------------------------------------------------------

## Grab a wall in this (horizontal, world) direction. `tall_only` ignores
## things too low to be worth climbing. Returns true if it worked.
func try_grab(dir: Vector3, tall_only: bool) -> bool:
	if active or grip < tuning.regrab_grip:
		return false
	var chest := player.global_position + Vector3.UP * TORSO_HEIGHT
	var hit := _wall(chest, dir * tuning.climb_reach)
	if hit.is_empty():
		# A slab leans away from you: reach for it lower down.
		hit = _wall(player.global_position + Vector3.UP * 0.5, dir * (tuning.climb_reach + 0.6))
	if hit.is_empty() or dir.dot(-_flat(hit["normal"])) < 0.4:
		return false
	if tall_only:
		# Worth climbing: there's still rock to climb a metre further up it.
		var n: Vector3 = hit["normal"]
		var above: Vector3 = hit["position"] + (Vector3.UP - n * n.y).normalized() * 1.0
		if (above.y < chest.y + 0.9 and hit["position"].y > chest.y - 0.3) or _wall(above + n * 0.4, -n * 0.8).is_empty():
			return false
	var v := player.velocity
	if v.y < -3.0:
		_spend(tuning.catch_cost * -v.y / 8.0)
	active = true
	mantling = false
	_leap_left = 0.0
	_center = chest
	_offset = Vector3.ZERO
	_body_up = Vector3.UP
	_attach(hit, chest)
	# Keep some speed, so a running jump carries you up the wall.
	velocity = Vector2(clampf(v.dot(right), -3.0, 3.0), clampf(v.dot(up), -2.0, tuning.jump_velocity))
	if player.is_on_floor():
		velocity.y = maxf(velocity.y, tuning.climb_hop)
	for i in 4:
		_ends[i] = _ideal(i, Vector3.ZERO)
		_plant(i, Vector3.ZERO)
	_mark_started()
	return true


## Pull up onto a ledge in front of the player, if there is one within reach.
func try_mantle(dir: Vector3) -> bool:
	if active:
		return false
	var feet := player.global_position
	var top := _ray(feet + dir * 0.7 + Vector3.UP * 2.3, Vector3.DOWN * 1.85)
	if top.is_empty() or not _standable(top):
		return false
	var edge_y: float = (top["position"] as Vector3).y - 0.1
	var face := _ray(Vector3(feet.x, edge_y, feet.z), dir * 0.8)
	if face.is_empty():
		return false
	var n := _flat(face["normal"])
	if n.length() < 0.5:
		return false
	active = true
	_offset = Vector3.ZERO
	_center = feet + Vector3.UP * TORSO_HEIGHT
	_set_normal(n)
	for i in 4:
		_ends[i] = _ideal(i, Vector3.ZERO)
	_start_mantle(top["position"], 0.0)
	return true


## Drop off the wall with this velocity.
func let_go(launch := Vector3.ZERO) -> void:
	if not active:
		return
	# Upright, the feet may end up inside a slanted rock: move out to clear it.
	var clearance := BODY_DIST - TORSO_HEIGHT * normal.y
	var out := maxf(0.36 - clearance, 0.05) / maxf(Vector2(normal.x, normal.z).length(), 0.5)
	player.move_smoothly(torso() + _flat(normal) * out - Vector3.UP * TORSO_HEIGHT)
	_finish()
	player.left_wall(launch)


## Leap along the wall, or away from it when pulling back. input: x right, y up.
func leap(input: Vector2) -> void:
	if not active or mantling or _leap_left > 0.0:
		return
	if input.y < -0.5:
		let_go((_flat(normal) + Vector3.UP) * tuning.jump_off_speed)
		return
	var dir := input.normalized() if input.length() > 0.2 else Vector2(0, 1)
	var target := _leap_target(dir)
	_leap = _leap_vector(target) if target != null else dir * tuning.leap_distance * 0.8
	_leap_left = tuning.leap_time
	for i in 4:
		_holds[i] = null
	_spend(tuning.leap_cost * weight_factor())


# --- Every physics frame while active -----------------------------------------

func tick(delta: float, input: Vector2) -> void:
	_anim_t += delta
	if mantling:
		_tick_mantle(delta)
		return
	input = input.limit_length()
	var landing := false
	if _leap_left > 0.0:
		# Fast at the start, slowing to a stop at the target.
		velocity = _leap * 2.0 * _leap_left / (tuning.leap_time * tuning.leap_time)
		_leap_left = maxf(_leap_left - delta, 0.0)
		landing = _leap_left == 0.0
	else:
		velocity = velocity.move_toward(input * tuning.climb_speed, tuning.climb_accel * delta)
	_offset *= exp(-10.0 * delta)
	_move_sideways(velocity.x * delta)
	_move_vertically(velocity.y * delta)
	if not active or mantling:
		return
	if landing:
		for i in 4:
			_plant(i, Vector3.ZERO)
	_update_limbs(delta)
	take_loot()
	var aiming := input.length() > 0.2 and input.y > -0.5 and _leap_left == 0.0
	_set_highlight(_leap_target(input.normalized()) if aiming else null)
	for hand in 2:
		var held := _holds[hand] as Hold
		if held != null and held.crumbled:
			# It gave way: the hand is on bare rock now, and the jolt costs grip.
			_holds[hand] = null
			_spend(tuning.loose_grip_hit)
			hold_crumbled.emit(held)
	var change := grip_rate() * delta
	if change > 0.0:
		grip = minf(grip + change, tuning.max_grip)
	else:
		_spend(-change)
	_body_up = _body_up.slerp(up, 1.0 - exp(-14.0 * delta)).normalized()
	player.global_position = torso() - _body_up * TORSO_HEIGHT
	if grip <= 0.0:
		if _catch_with_piton():
			return
		slipped.emit()
		let_go()


## Hammers a piton into the rock at your hands (X). Costs grip and one piton from
## your pack. A slip then catches you at the highest piton below you.
func place_piton() -> bool:
	if not active or mantling or _leap_left > 0.0:
		return false
	if Time.get_ticks_msec() < _piton_ready_msec:
		return false  # still hammering: a double tap does nothing
	# Next to one of yours: X pulls it back out instead (you keep the piton).
	if _recover_piton():
		return true
	var inv := get_node_or_null(^"/root/Inventory")
	if inv == null or int(inv.call(&"carried_count", &"pitons")) <= 0:
		piton_failed.emit("No pitons. Juniper sells them at Base Camp")
		return false
	if grip < tuning.piton_grip_cost + 3.0:
		piton_failed.emit("Too pumped to hammer one in")
		return false
	var hit := _wall(torso() + normal * 0.2, -normal * 1.0)
	if hit.is_empty():
		piton_failed.emit("No good rock here")
		return false
	inv.call(&"consume_carried", &"pitons")
	_piton_ready_msec = Time.get_ticks_msec() + 700
	_spend(tuning.piton_grip_cost)
	_sound(&"climbing_iceaxe_impact_rock", torso(), -2.0)
	get_tree().create_timer(0.22).timeout.connect(_sound.bind(&"climbing_iceaxe_impact_rock", torso(), -4.0))
	var pos: Vector3 = hit["position"] + Vector3.UP * 0.1
	var node := Piton.spawn(player.get_parent(), pos, normal)
	pitons.append({"pos": pos, "normal": normal, "node": node})
	piton_placed.emit(pos)
	return true


## True while you hang within reach of one of your pitons (you can rest on it).
func _near_piton() -> bool:
	var chest := torso()
	for p in pitons:
		if chest.distance_to(p.pos as Vector3) <= tuning.piton_reach:
			return true
	return false


## Pulls the nearest of your own pitons out if it is within reach and gives it back.
func _recover_piton() -> bool:
	var chest := torso()
	var best := -1
	var best_d := tuning.piton_reach
	for i in pitons.size():
		var d := chest.distance_to(pitons[i].pos as Vector3)
		if d < best_d:
			best_d = d
			best = i
	if best < 0:
		return false
	var found: Dictionary = pitons[best]
	if grip < 4.0:
		piton_failed.emit("Too pumped to work it loose")
		return true
	var inv := get_node_or_null(^"/root/Inventory")
	if inv != null and int(inv.call(&"room_for_add", &"pitons")) < 1:
		# Pack full: leave the piton in the wall instead of losing it.
		piton_failed.emit("Pack full. Make room to take the piton")
		_piton_ready_msec = Time.get_ticks_msec() + 700
		return true
	_spend(4.0)
	if inv != null:
		inv.call(&"add_item", &"pitons", 1)
	if is_instance_valid(found.get("node")):
		(found.node as Node).queue_free()
	pitons.remove_at(best)
	_piton_ready_msec = Time.get_ticks_msec() + 700
	_sound(&"climbing_iceaxe_impact_rock", chest, -6.0)
	piton_recovered.emit(found.pos)
	return true


func _sound(id: StringName, where: Vector3, db: float) -> void:
	var audio := get_node_or_null(^"/root/Audio")
	if audio != null:
		audio.call(&"play_sfx_at", id, where, db)


## At zero grip: if a piton is below you (and not too far), hang on it instead of
## falling. Returns true if it caught you.
func _catch_with_piton() -> bool:
	var chest := torso()
	var best := -1
	for i in pitons.size():
		var p: Vector3 = pitons[i].pos
		var drop := chest.y - p.y
		# Below you, or no higher than your reach: you slip off just under a piton you
		# hammered in at your hands, and it still holds you.
		if drop < -tuning.piton_reach or Vector2(p.x - chest.x, p.z - chest.z).length() > tuning.piton_max_side:
			continue
		if best < 0 or p.y > (pitons[best].pos as Vector3).y:
			best = i
	if best < 0:
		return false
	var found: Dictionary = pitons[best]
	var at: Vector3 = found.pos
	if chest.y - at.y > tuning.piton_max_fall:
		if is_instance_valid(found.get("node")):
			(found.node as Node).queue_free()
		pitons.remove_at(best)  # rips out
		piton_failed.emit("The piton ripped out")
		return false
	var n: Vector3 = found.normal
	_set_normal(n)
	_center = at - Vector3.UP * 0.1 + n * BODY_DIST - up * 0.2
	_offset = Vector3.ZERO
	_body_up = up
	velocity = Vector2.ZERO
	_leap_left = 0.0
	grip = tuning.piton_catch_grip
	for i in 4:
		_ends[i] = _ideal(i, Vector3.ZERO)
		_plant(i, Vector3.ZERO)
	player.global_position = torso() - _body_up * TORSO_HEIGHT
	_sound(&"climbing_rope_tension", at, 0.0)
	piton_caught.emit(at)
	return true


## Called by the Player while standing.
func rest(delta: float) -> void:
	grip = minf(grip + tuning.ledge_recover_per_sec * delta, tuning.max_grip)


func _move_sideways(dist: float) -> void:
	if absf(dist) < 0.00001:
		return
	var dir := right * signf(dist)
	var ahead := _ray(_center, dir * 0.4)
	if not ahead.is_empty():
		# An inside corner: carry on along the new wall if it's big enough.
		if _climbable(ahead) and normal.dot(ahead["normal"]) < 0.9 \
				and not _wall(_center + up * 0.5, dir * 0.8).is_empty() \
				and not _wall(_center - up * 0.5, dir * 0.8).is_empty():
			_attach(ahead, _center)
		else:
			velocity.x = 0.0
		return
	if not _follow_wall(_center + dir * absf(dist), dir):
		velocity.x = 0.0


func _move_vertically(dist: float) -> void:
	if absf(dist) < 0.00001:
		return
	if dist < 0.0:
		var floor_hit := _ray(_center, Vector3.DOWN * (TORSO_HEIGHT + 0.03))
		if not floor_hit.is_empty() and _standable(floor_hit):
			_step_off(floor_hit["position"])
		# At the foot of a slab or wall, with level ground just in front: stand on it.
		elif _foot_of_slope():
			pass
		elif not floor_hit.is_empty() and not _climbable(floor_hit):
			velocity.y = 0.0
		# On a slab the ray down finds the slab itself: keep climbing down it.
		elif not _follow_wall(_center + up * dist, -up):
			velocity.y = 0.0
		return
	var overhead := _ray(_center, up * 0.75)
	if not overhead.is_empty():
		# Something overhead, like the underside of a ledge: climb onto it.
		if _mantle_at(_center + Vector3.UP * 2.0, 1.9, 0.5):
			return
		# Or an inside corner, where a slab meets a steeper wall: carry on up the new surface.
		if _climbable(overhead) and normal.dot(overhead["normal"]) < 0.97 \
				and not _wall(_center + up * 0.5, -normal * 1.1).is_empty():
			_attach(overhead, _center)
			return
		velocity.y = 0.0
		return
	if _wall(_center + up * 0.6, -normal * 1.1).is_empty():
		# The wall ends just above the hands: pull up over the edge.
		if _mantle_at(_center + Vector3.UP * 1.5 - _flat(normal) * (BODY_DIST + 0.45), 1.6, 0.0):
			return
	if not _follow_wall(_center + up * dist, up):
		velocity.y = 0.0


## Level ground just in front of the body, under the feet: stands on it.
func _foot_of_slope() -> bool:
	for out in [0.5, 0.9]:
		var ground := _ray(_center + _flat(normal) * out, Vector3.DOWN * (TORSO_HEIGHT + 0.1))
		if not ground.is_empty() and _standable(ground):
			_step_off(ground["position"], true)
			return true
	return false


## Moves the body to `to` and keeps it hugging the rock. `dir` is the way we're
## going, for wrapping around outside corners.
func _follow_wall(to: Vector3, dir: Vector3) -> bool:
	var hit := _ray(to, -normal * 1.0)
	if not hit.is_empty() and _standable(hit):
		# The rock eases off into ground you can walk on: stand up on it.
		_step_off(hit["position"], true)
		return true
	if not hit.is_empty() and not _climbable(hit):
		hit = {}
	if hit.is_empty():
		hit = _wall(to - normal * (BODY_DIST + 0.25), -dir * 0.9)
		if hit.is_empty():
			return false
	_attach(hit, to)
	return true


## Hug the surface at this hit. `to` is where the body would be without it; the
## difference is smoothed out visually.
func _attach(hit: Dictionary, to: Vector3) -> void:
	_set_normal(hit["normal"])
	_center = (hit["position"] as Vector3) + normal * BODY_DIST
	_offset += to - _center


func _set_normal(n: Vector3) -> void:
	normal = n
	up = (Vector3.UP - n * n.y).normalized()
	right = up.cross(n)


## Stand up on the ground here: below the body, or `exact` at that point.
func _step_off(floor_point: Vector3, exact := false) -> void:
	var feet := floor_point if exact else Vector3(torso().x, floor_point.y, torso().z)
	player.move_smoothly(feet + Vector3.UP * 0.01)
	_finish()
	player.left_wall(Vector3.ZERO)


func _finish() -> void:
	active = false
	mantling = false
	velocity = Vector2.ZERO
	_leap_left = 0.0
	_set_highlight(null)
	for i in 4:
		_holds[i] = null


func _mark_started() -> void:
	if not _started:
		_started = true
		started_climbing.emit()


# --- Pulling up ----------------------------------------------------------------

func _mantle_at(from: Vector3, depth: float, out: float) -> bool:
	# Straight up if there's room, else a bit to one side or further out, so a
	# bulge in the rock or the end of a ledge doesn't leave you stuck below it.
	for aside: float in [0.0, 0.2, -0.2, 0.4, -0.4]:
		for away: float in [0.0, 0.12]:
			var top := _ray(from + right * aside + _flat(normal) * away, Vector3.DOWN * depth)
			if not top.is_empty() and _standable(top):
				_start_mantle(top["position"], out)
				return true
	return false


## out: how far to swing away from the wall to get around an overhanging ledge.
func _start_mantle(to: Vector3, out: float) -> void:
	mantling = true
	velocity = Vector2.ZERO
	_leap_left = 0.0
	_set_highlight(null)
	_mantle_t = 0.0
	_mantle_from = torso() - Vector3.UP * TORSO_HEIGHT
	player.move_smoothly(_mantle_from)
	_mantle_to = to + Vector3.UP * 0.01
	_mantle_out = out
	# Hands go to the edge of the ledge, feet push off the wall below.
	for i in 4:
		_holds[i] = null
		_step_from[i] = _ends[i]
		_anchors[i] = _mantle_to + _flat(normal) * 0.3 + right * ROOTS[i].x * 1.3


func _tick_mantle(delta: float) -> void:
	_mantle_t = minf(_mantle_t + delta / tuning.mantle_time, 1.0)
	var rise := smoothstep(0.0, 0.7, _mantle_t)
	var forward := smoothstep(0.4, 1.0, _mantle_t)
	var pos := _mantle_from.lerp(_mantle_to, forward)
	pos.y = lerpf(_mantle_from.y, _mantle_to.y, rise)
	pos += _flat(normal) * _mantle_out * sin(PI * minf(_mantle_t / 0.8, 1.0))
	player.global_position = pos
	_offset = Vector3.ZERO
	_center = pos + Vector3.UP * TORSO_HEIGHT
	for i in 4:
		if is_hand(i):
			_ends[i] = _step_from[i].lerp(_anchors[i], smoothstep(0.0, 0.25, _mantle_t))
		else:
			_ends[i] = _ends[i].lerp(_ideal(i, normal * 0.2), 1.0 - exp(-12.0 * delta))
	if _mantle_t >= 1.0:
		player.global_position = _mantle_to
		_finish()
		player.left_wall(Vector3.ZERO)


# --- Hands and feet ------------------------------------------------------------

func _ideal(limb: int, lead: Vector3) -> Vector3:
	return root_of(limb) + right * REST[limb].x + up * REST[limb].y - normal * BODY_DIST + lead


## Left hand and right foot step together, then right hand and left foot.
func _update_limbs(delta: float) -> void:
	if _leap_left > 0.0:
		var reach_dir := (right * _leap.x + up * _leap.y).normalized()
		for i in 4:
			var to := _ideal(i, reach_dir * (0.15 if is_hand(i) else -0.15)) + normal * 0.08
			_ends[i] = _ends[i].lerp(to, 1.0 - exp(-25.0 * delta))
		return
	var lead := (right * velocity.x + up * velocity.y).limit_length(1.0) * tuning.limb_stride * 0.6
	var moving_pair := -1
	var worst := -1
	var worst_error := tuning.limb_stride
	for i in 4:
		if _step_t[i] < 1.0:
			moving_pair = _pair(i)
			continue
		var error := _anchors[i].distance_to(_ideal(i, Vector3.ZERO))
		if _holds[i] != null:
			error -= 0.12  # a good hold is worth keeping a bit longer
		if _anchors[i].distance_to(root_of(i)) > _max_stretch(i):
			error += 1.0
		if error > worst_error:
			worst_error = error
			worst = i
	if worst >= 0 and (moving_pair < 0 or moving_pair == _pair(worst) or worst_error > 1.0):
		_plant(worst, lead)
	for i in 4:
		if _step_t[i] < 1.0:
			_step_t[i] = minf(_step_t[i] + delta / tuning.limb_step_time, 1.0)
			var t := smoothstep(0.0, 1.0, _step_t[i])
			_ends[i] = _step_from[i].lerp(_anchors[i], t) + normal * sin(PI * t) * 0.1
		else:
			_ends[i] = _anchors[i]


func _pair(limb: int) -> int:
	return 0 if limb == Limb.LEFT_HAND or limb == Limb.RIGHT_FOOT else 1


func _max_stretch(limb: int) -> float:
	return reach_of(limb) * 1.05


## Starts a step of this limb to the best hold near where it wants to be, or
## to bare rock.
func _plant(limb: int, lead: Vector3) -> void:
	var want := _ideal(limb, lead)
	_step_from[limb] = _ends[limb]
	_step_t[limb] = 0.0
	_holds[limb] = null
	var best_d := tuning.hold_magnet * (1.0 if is_hand(limb) else 0.8)
	var other := _holds[limb ^ 1]
	for h in Hold.near(want, best_d):
		if h == other or (is_hand(limb) and not h.for_hands()) or (not is_hand(limb) and h.type == Hold.Type.LOOSE):
			continue
		var pos := h.global_position
		var d := pos.distance_to(want)
		if d < best_d and pos.distance_to(root_of(limb)) < _max_stretch(limb):
			best_d = d
			_holds[limb] = h
	if _holds[limb] != null:
		_anchors[limb] = _holds[limb].global_position
		if is_hand(limb):
			_holds[limb].chalked = true
			_holds[limb].touched(tuning.loose_crumble_sec, tuning.loose_respawn_sec)
			grabbed.emit(limb, _holds[limb])
		return
	var rock := _ray(want + normal * 0.4, -normal * 1.0)
	_anchors[limb] = rock["position"] if not rock.is_empty() else want


# --- Leaping --------------------------------------------------------------------

## The hold a leap in this direction would go for, or null.
func _leap_target(dir: Vector2) -> Hold:
	var best: Hold = null
	var best_score := 0.0
	var reach_from := _center + up * (ROOTS[0].y + REST[0].y)
	for h in Hold.near(reach_from, tuning.leap_distance + 0.5):
		if not h.for_hands() or absf((h.global_position - _center).dot(normal) + BODY_DIST) > 0.3:
			continue
		var v := _leap_vector(h)
		var dist := v.length()
		if dist < tuning.leap_distance * 0.45 or dist > tuning.leap_distance:
			continue
		var aim := v.normalized().dot(dir)
		if aim < 0.8:
			continue
		# Straight ahead, far, and easy to hang on to.
		var score := aim * 2.0 + dist / tuning.leap_distance - tuning.drain_for(h.type) * 0.3
		if best == null or score > best_score:
			best = h
			best_score = score
	return best


## How far the body must move for the hands to reach this hold.
func _leap_vector(h: Hold) -> Vector2:
	var v := h.global_position - (_center + up * (ROOTS[0].y + REST[0].y))
	return Vector2(v.dot(right), v.dot(up))


func _set_highlight(h: Hold) -> void:
	if h == _highlight:
		return
	if is_instance_valid(_highlight):
		_highlight.highlighted = false
	if h != null:
		h.highlighted = true
	_highlight = h


# --- Helpers --------------------------------------------------------------------

var _loot_blocked_msec := 0


## Picks up loot close to the body. Called by the Player too, on foot.
func take_loot() -> void:
	for node in get_tree().get_nodes_in_group("loot"):
		var loot := node as LootCache
		if loot != null and not loot.is_queued_for_deletion() and _near_body(loot.global_position):
			var inv := get_node_or_null(^"/root/Inventory")
			if inv != null and not bool(inv.call(&"loot_fits", loot.item_name, loot.weight_kg, loot.value)):
				if Time.get_ticks_msec() >= _loot_blocked_msec:
					_loot_blocked_msec = Time.get_ticks_msec() + 2000
					loot_blocked.emit(loot.item_name)
				continue
			carried_weight += loot.weight_kg
			carried_value += loot.value
			loot_picked.emit(loot.item_name, loot.weight_kg, loot.value)
			loot.queue_free()


func _near_body(pos: Vector3) -> bool:
	var v := pos - player.body_center()
	if active:
		return v.length() < 0.85
	return absf(v.y) < 1.3 and Vector2(v.x, v.z).length() < 1.0


func _spend(amount: float) -> void:
	drain_grip(amount)


## Lose grip (hits, effort, crumbling holds). Spare grip pays first; `floor_grip` is
## the least the bar itself may drop to.
func drain_grip(amount: float, floor_grip := 0.0) -> void:
	if tuning.infinite_grip:
		return
	var from_reserve := minf(grip_reserve, amount)
	grip_reserve -= from_reserve
	amount -= from_reserve
	grip = maxf(grip - amount, minf(grip, floor_grip))


## Spare grip as a count of full bars (2.5 = two and a half spare bars).
func reserve_bars() -> float:
	return grip_reserve / tuning.max_grip


func _ray(from: Vector3, along: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, from + along, 1, [player.get_rid()])
	return player.get_world_3d().direct_space_state.intersect_ray(query)


## Like _ray, but only finds things you can climb.
func _wall(from: Vector3, along: Vector3) -> Dictionary:
	var hit := _ray(from, along)
	return hit if not hit.is_empty() and _climbable(hit) else {}


## Too steep to walk on, not too far overhanging, and not marked no_climb.
func _climbable(hit: Dictionary) -> bool:
	var n: Vector3 = hit["normal"]
	var body := hit["collider"] as Node
	# Smooth, polished rock can only be crossed in a leap.
	if body.is_in_group(SMOOTH_ROCK) and _leap_left <= 0.0:
		return false
	return n.y > -0.5 and n.y < tuning.walk_min_normal_y() and not body.is_in_group(NO_CLIMB)


## Reused by _standable so it does not allocate a shape and query every call.
var _stand_query: PhysicsShapeQueryParameters3D


## Flat enough to stand on, with room to stand.
func _standable(hit: Dictionary) -> bool:
	if (hit["normal"] as Vector3).y < tuning.walk_min_normal_y():
		return false
	if _stand_query == null:
		var capsule := CapsuleShape3D.new()
		capsule.radius = 0.25
		capsule.height = 1.5
		_stand_query = PhysicsShapeQueryParameters3D.new()
		_stand_query.shape = capsule
		_stand_query.collision_mask = 1
		_stand_query.exclude = [player.get_rid()]
	_stand_query.transform = Transform3D(Basis.IDENTITY, (hit["position"] as Vector3) + Vector3.UP)
	return player.get_world_3d().direct_space_state.intersect_shape(_stand_query, 1).is_empty()


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z).normalized()
