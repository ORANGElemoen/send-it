class_name Climber
extends Node3D
## The player climber: four limbs, each on its own button.
##
## Hold a limb's button (left mouse = left hand, right mouse = right hand,
## Q = left foot, E = right foot) to lift it off its hold, move the mouse to
## steer it, and release over a hold to grab it. The body settles between the
## holds you're on, so to go up you walk your feet up as well as your hands.
##
## Each hand has its own grip stamina. It drains while the hand holds weight,
## faster on bad holds, with heavy loot, and with fewer feet on. A free hand
## recovers. If a hand runs out it slips off; with nothing left holding you, you
## fall. Hold a hand button while falling to try to catch a hold.
##
## Everything happens on the wall plane: positions are Vector2(x, y) in metres,
## y up. Holds sit at z = 0 and the body hangs in front of the wall.

signal grabbed(limb: int, hold: Hold)
signal hand_slipped(limb: int)
signal fell
signal landed(fall_m: float, hard: bool)
signal loot_picked(item_name: String, weight_kg: float, value: int)
signal started_climbing

enum Limb { LEFT_HAND, RIGHT_HAND, LEFT_FOOT, RIGHT_FOOT }
enum State { CLIMBING, FALLING, STUNNED }

const LIMB_ACTIONS: Array[StringName] = [&"left_hand", &"right_hand", &"left_foot", &"right_foot"]
const LIMB_NAMES: Array[String] = ["Left hand", "Right hand", "Left foot", "Right foot"]
## Shoulders and hips relative to the torso centre, matched to the Universal
## Animation Library mannequin (shoulders 1.44 m, hips 0.93 m above its feet).
const ROOTS: Array[Vector2] = [Vector2(-0.19, 0.255), Vector2(0.19, 0.255), Vector2(-0.09, -0.255), Vector2(0.09, -0.255)]
## Height of the torso centre above the mannequin's feet.
const MODEL_TORSO_HEIGHT := 1.185
const BODY_Z := 0.34
const LIMB_Z := 0.07

@export var tuning: Tuning
## Climbing starts switched off; the Player turns it on at the wall.
@export var start_active := false

var state: State = State.CLIMBING
var torso := Vector2.ZERO
var grip: Array[float] = [100.0, 100.0]
var carried_weight := 0.0
var carried_value := 0
## The limb being moved right now, or -1.
var active_limb := -1
## Where the active limb is being steered to.
var aim := Vector2.ZERO
## The hold the active limb would grab if released now.
var aim_hold: Hold = null
var input_enabled := true
## False while the player is walking around on the ground.
var active := false
## Limb buttons are ignored until this time (ms), e.g. right after the click
## that recaptures the mouse.
var block_input_until_msec := 0

var _holds: Array[Hold] = [null, null, null, null]
var _surfaces: Array[Ledge] = [null, null, null, null]
var _ends: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var _anchors: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var _vel_y := 0.0
var _fall_top := 0.0
var _stun_left := 0.0
var _started := false
var _anim_t := 0.0
var _last_highlight: Hold = null
var _rig: ClimberRig


func _ready() -> void:
	if tuning == null:
		tuning = Tuning.new()
	grip = [tuning.max_grip, tuning.max_grip]
	torso = Vector2(global_position.x, global_position.y)
	global_position = Vector3.ZERO
	for i in 4:
		_ends[i] = _rest_pos(i)
	_rig = ClimberRig.new()
	add_child(_rig)
	active = start_active
	visible = active
	if active:
		_stand_on_surface_below.call_deferred()


## Start climbing standing at the foot of the wall at x (called by Player).
func activate(start_x: float, ground_y: float) -> void:
	active = true
	visible = true
	state = State.CLIMBING
	active_limb = -1
	for i in 4:
		_holds[i] = null
		_surfaces[i] = null
	torso = Vector2(start_x, ground_y - _stand_offset() + 0.05)
	_vel_y = 0.0
	_stand_on_surface_below()
	for i in 4:
		_ends[i] = _rest_pos(i)
	_rig.update_pose(self)


## Stop climbing (called by Player when you step off the wall).
func deactivate() -> void:
	active = false
	visible = false
	active_limb = -1
	_set_highlight(null)
	for i in 4:
		_holds[i] = null
		_surfaces[i] = null


## True when standing on the ground with no hands on: you can walk away.
func can_step_off() -> bool:
	if not active or state != State.CLIMBING or hands_on() > 0 or active_limb >= 0:
		return false
	for i in [2, 3]:
		if _surfaces[i] != null and _surfaces[i].is_ground:
			return true
	return false


# --- Queries ------------------------------------------------------------------

func is_hand(limb: int) -> bool:
	return limb <= Limb.RIGHT_HAND


func hold_of(limb: int) -> Hold:
	return _holds[limb]


func is_attached(limb: int) -> bool:
	return _holds[limb] != null or _surfaces[limb] != null


func end_of(limb: int) -> Vector2:
	return _ends[limb]


func root_of(limb: int) -> Vector2:
	return torso + ROOTS[limb]


func reach_of(limb: int) -> float:
	return tuning.arm_length if is_hand(limb) else tuning.leg_length


func hands_on() -> int:
	return int(_holds[0] != null) + int(_holds[1] != null)


func feet_on_holds() -> int:
	return int(_holds[2] != null) + int(_holds[3] != null)


func is_standing() -> bool:
	return _surfaces[2] != null or _surfaces[3] != null


func is_supported() -> bool:
	return hands_on() > 0 or is_standing()


func grip_ratio(hand: int) -> float:
	return clampf(grip[hand] / tuning.max_grip, 0.0, 1.0)


func is_pumped(hand: int) -> bool:
	return grip_ratio(hand) < tuning.pump_warning


func weight_factor() -> float:
	return 1.0 + carried_weight * tuning.weight_drain_per_kg


## Grip drain per second on this hand right now (0 if it isn't loaded).
func drain_of(hand: int) -> float:
	if state != State.CLIMBING or _holds[hand] == null or is_standing():
		return 0.0
	var load := weight_factor() * maxf(0.1, 1.0 - tuning.foot_support * feet_on_holds()) / hands_on()
	return tuning.hang_drain_per_sec * tuning.drain_for(_holds[hand].type) * load


## Nearest hold this limb could grab at `point`, or null.
func find_hold_near(point: Vector2, limb: int, radius_scale: float = 1.0) -> Hold:
	var best: Hold = null
	var best_d := INF
	for node in get_tree().get_nodes_in_group("holds"):
		var h := node as Hold
		if h == null or (is_hand(limb) and not h.for_hands()):
			continue
		var d := point.distance_to(_xy(h.global_position))
		if d <= h.snap_radius(tuning) * radius_scale and d < best_d:
			best_d = d
			best = h
	return best


# --- Actions (called from input, and directly by tests) ----------------------

func lift_limb(limb: int) -> void:
	if state != State.CLIMBING:
		return
	if active_limb >= 0:
		place_limb(active_limb)
	_holds[limb] = null
	_surfaces[limb] = null
	active_limb = limb
	aim = _ends[limb]
	_mark_started()
	if not is_supported():
		_start_fall()


func place_limb(limb: int) -> void:
	if limb != active_limb:
		return
	active_limb = -1
	_set_highlight(null)
	var h := find_hold_near(aim, limb)
	if is_hand(limb):
		_try_take_loot(aim)
	if h != null:
		_attach(limb, h)
		if is_hand(limb):
			_spend(limb, tuning.grab_cost)
		grabbed.emit(limb, h)
		return
	if not is_hand(limb):
		for node in get_tree().get_nodes_in_group("surfaces"):
			var s := node as Ledge
			if s.contains_x(aim.x) and absf(aim.y - s.top_y()) < 0.18:
				_surfaces[limb] = s
				_anchors[limb] = Vector2(aim.x, s.top_y())
				return


func set_aim(point: Vector2) -> void:
	if active_limb < 0:
		return
	var root := root_of(active_limb)
	aim = root + (point - root).limit_length(reach_of(active_limb))


# --- Frame update -------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not active or not _can_control():
		return
	if event is InputEventMouseMotion and active_limb >= 0:
		var rel := (event as InputEventMouseMotion).relative
		set_aim(aim + Vector2(rel.x, -rel.y) * tuning.mouse_sensitivity)


func _physics_process(delta: float) -> void:
	if not active:
		return
	_anim_t += delta
	match state:
		State.CLIMBING:
			_read_limb_buttons()
			_walk(delta)
			if state == State.CLIMBING:
				_solve_body(delta)
			if state == State.CLIMBING:
				_update_grip(delta)
		State.FALLING:
			_fall(delta)
		State.STUNNED:
			_stun_left -= delta
			if _stun_left <= 0.0:
				state = State.CLIMBING
	_move_ends(delta)
	if active_limb >= 0:
		set_aim(aim)  # keep the aim inside reach as the body moves
		_set_highlight(find_hold_near(aim, active_limb))
	_rig.update_pose(self)


func _can_control() -> bool:
	return input_enabled and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED \
		and Time.get_ticks_msec() >= block_input_until_msec


func _read_limb_buttons() -> void:
	if not _can_control():
		return
	for i in 4:
		if Input.is_action_just_pressed(LIMB_ACTIONS[i]):
			lift_limb(i)
			if state != State.CLIMBING:
				return
		elif Input.is_action_just_released(LIMB_ACTIONS[i]) and active_limb == i:
			place_limb(i)


func _walk(delta: float) -> void:
	if not is_standing() or hands_on() > 0 or not _can_control():
		return
	var dir := Input.get_axis(&"walk_left", &"walk_right")
	if dir == 0.0:
		return
	var s: Ledge = _surfaces[2] if _surfaces[2] != null else _surfaces[3]
	var nx := clampf(torso.x + dir * tuning.walk_speed * delta, s.left_x() + 0.15, s.right_x() - 0.15)
	var dx := nx - torso.x
	torso.x = nx
	for i in [2, 3]:
		if _surfaces[i] != null:
			_anchors[i].x += dx


## Moves the body to where the attached limbs put it, then keeps every limb
## within reach. Feet that end up too stretched slip off.
func _solve_body(delta: float) -> void:
	var sum := Vector2.ZERO
	var weight := 0.0
	var feet_on := int(is_attached(2)) + int(is_attached(3))
	# With feet on, the legs hold the body up and the hands mostly steady it.
	# With no feet on, you hang straight from your hands.
	var hand_w := 1.0 if feet_on == 0 else tuning.hand_pull_with_feet
	for i in 4:
		if not is_attached(i):
			continue
		if is_hand(i):
			sum += (_anchors[i] - ROOTS[i] - Vector2(0, tuning.arm_length * 0.92)) * hand_w
			weight += hand_w
		else:
			sum += _anchors[i] - ROOTS[i] + Vector2(0, tuning.leg_length * 0.86)
			weight += tuning.foot_weight
	if weight == 0.0:
		return
	var target := sum / weight
	for _iter in 6:
		for i in 4:
			if not is_attached(i):
				continue
			var d := _anchors[i] - (target + ROOTS[i])
			var excess := d.length() - reach_of(i)
			if excess > 0.0:
				target += d.normalized() * excess
	torso = torso.lerp(target, 1.0 - exp(-tuning.body_follow * delta))
	for i in [2, 3]:
		if _holds[i] != null and _anchors[i].distance_to(root_of(i)) > tuning.leg_length * 1.2:
			_holds[i] = null  # foot slipped off
	if not is_supported():
		_start_fall()


func _update_grip(delta: float) -> void:
	for hand in 2:
		if is_standing():
			_gain(hand, tuning.ledge_recover_per_sec * delta)
		elif _holds[hand] == null:
			_gain(hand, tuning.free_hand_recover_per_sec * delta)
		else:
			_spend(hand, drain_of(hand) * delta)
	for hand in 2:
		if _holds[hand] != null and grip[hand] <= 0.0:
			_holds[hand] = null
			hand_slipped.emit(hand)
	if not is_supported():
		_start_fall()


func _fall(delta: float) -> void:
	_vel_y = maxf(_vel_y - tuning.gravity * delta, -tuning.max_fall_speed)
	var foot_before := torso.y + _stand_offset()
	torso.y += _vel_y * delta
	var foot_now := torso.y + _stand_offset()
	# Desperate catch: hold a hand button as you pass a hold.
	if _can_control():
		for hand in 2:
			if Input.is_action_pressed(LIMB_ACTIONS[hand]) and grip[hand] > 0.0:
				var reach_pt := root_of(hand) + Vector2(0, tuning.arm_length * 0.8)
				var h := find_hold_near(reach_pt, hand, tuning.catch_radius / tuning.snap_radius)
				if h != null:
					_spend(hand, tuning.catch_cost * clampf(-_vel_y / 8.0, 0.3, 1.5) * weight_factor())
					state = State.CLIMBING
					_vel_y = 0.0
					_attach(hand, h)
					grabbed.emit(hand, h)
					return
	for node in get_tree().get_nodes_in_group("surfaces"):
		var s := node as Ledge
		if s.contains_x(torso.x) and foot_before >= s.top_y() - 0.001 and foot_now <= s.top_y():
			_land_on(s)
			return


func _land_on(s: Ledge) -> void:
	var fall_m := _fall_top - torso.y
	torso.y = s.top_y() - _stand_offset()
	torso.x = clampf(torso.x, s.left_x() + 0.15, s.right_x() - 0.15)
	_vel_y = 0.0
	for i in [2, 3]:
		_surfaces[i] = s
		_anchors[i] = Vector2(torso.x + ROOTS[i].x, s.top_y())
	var hard := fall_m > tuning.hard_landing_m
	if hard:
		state = State.STUNNED
		_stun_left = tuning.stun_time
	else:
		state = State.CLIMBING
	landed.emit(fall_m, hard)


func _start_fall() -> void:
	if state == State.FALLING:
		return
	state = State.FALLING
	active_limb = -1
	_set_highlight(null)
	for i in 4:
		_holds[i] = null
		_surfaces[i] = null
	_vel_y = 0.0
	_fall_top = torso.y
	fell.emit()


func _stand_on_surface_below() -> void:
	var best: Ledge = null
	for node in get_tree().get_nodes_in_group("surfaces"):
		var s := node as Ledge
		if s.contains_x(torso.x) and s.top_y() <= torso.y and (best == null or s.top_y() > best.top_y()):
			best = s
	if best != null:
		_fall_top = torso.y
		_land_on(best)


func _move_ends(delta: float) -> void:
	var step := tuning.limb_speed * delta
	for i in 4:
		var target: Vector2
		var speed := step
		if i == active_limb:
			target = aim
		elif is_attached(i):
			target = _anchors[i]
		else:
			target = _rest_pos(i)
			speed = step * 2.0
		_ends[i] = _ends[i].move_toward(target, speed)


func _rest_pos(limb: int) -> Vector2:
	var side := -1.0 if limb % 2 == 0 else 1.0
	if is_hand(limb):
		if state == State.FALLING:
			return root_of(limb) + Vector2(side * 0.2, tuning.arm_length * 0.8)
		return root_of(limb) + Vector2(side * 0.12, -tuning.arm_length * 0.85)
	return root_of(limb) + Vector2(side * 0.05, -tuning.leg_length * 0.92)


func _stand_offset() -> float:
	return ROOTS[2].y - tuning.leg_length * 0.86


func _attach(limb: int, h: Hold) -> void:
	_holds[limb] = h
	_surfaces[limb] = null
	_anchors[limb] = _xy(h.global_position)
	h.chalked = true


func _try_take_loot(point: Vector2) -> void:
	for node in get_tree().get_nodes_in_group("loot"):
		var loot := node as LootCache
		if loot != null and not loot.is_queued_for_deletion() and point.distance_to(_xy(loot.global_position)) < 0.3:
			carried_weight += loot.weight_kg
			carried_value += loot.value
			loot_picked.emit(loot.item_name, loot.weight_kg, loot.value)
			loot.queue_free()


func _spend(hand: int, amount: float) -> void:
	if tuning.infinite_grip or hand > 1:
		return
	grip[hand] = maxf(grip[hand] - amount, 0.0)


func _gain(hand: int, amount: float) -> void:
	grip[hand] = minf(grip[hand] + amount, tuning.max_grip)


func _mark_started() -> void:
	if not _started:
		_started = true
		started_climbing.emit()


func _set_highlight(h: Hold) -> void:
	aim_hold = h
	if _last_highlight == h:
		return
	if is_instance_valid(_last_highlight):
		_last_highlight.highlighted = false
	if h != null:
		h.highlighted = true
	_last_highlight = h


static func _xy(v: Vector3) -> Vector2:
	return Vector2(v.x, v.y)


## Small shake offset for a pumped hand, used by the rig.
func pump_shake(hand: int) -> Vector2:
	if not is_pumped(hand) or _holds[hand] == null:
		return Vector2.ZERO
	var amp := 0.012 * (1.0 - grip_ratio(hand) / maxf(tuning.pump_warning, 0.01)) + 0.004
	return Vector2(sin(_anim_t * 70.0 + hand), cos(_anim_t * 53.0 + hand)) * amp
