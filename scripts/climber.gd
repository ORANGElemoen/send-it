class_name Climber
extends CharacterBody2D
## The player climber.
##
## Hold-to-hold climbing: press a direction and the climber reaches for the best
## hold in that direction (within max_reach). Keep holding to keep moving.
## Grip stamina drains while hanging, faster on bad holds and with more weight.
## Space dynos (jumps) from a hold; hold Space in the air to catch a hold.
## X lets go. Stand on ledges to recover grip.

signal grabbed(hold: Hold)
signal released(reason: String)
signal landed(fall_px: float, hard: bool)
signal loot_picked(item_name: String, weight_kg: float, value: int)
signal started_climbing

enum State { STANDING, HANGING, REACHING, AIRBORNE, STUNNED }

## Body centre sits this far below the hand while hanging.
const HANG_OFFSET := Vector2(0, 36)
## Where the hand reaches from while standing.
const STAND_HAND_OFFSET := Vector2(0, -38)

@export var tuning: Tuning

var state: State = State.AIRBORNE
var grip := 100.0
var carried_weight := 0.0
var carried_value := 0
var current_hold: Hold = null
var aim_hold: Hold = null
var hand_pos := Vector2.ZERO
var facing := 1.0
## Set false to freeze input (win screen, tests).
var input_enabled := true
## Tests can set this instead of reading the real input.
var debug_input_override := Vector2.INF

var _reach_from_hand := Vector2.ZERO
var _reach_from_body := Vector2.ZERO
var _reach_target: Hold = null
var _reach_t := 0.0
var _reach_time := 0.2
var _idle_on_hold := 0.0
var _move_cooldown := 0.0
var _last_hold: Hold = null
var _last_hold_block := 0.0
var _fall_top_y := 0.0
var _stun_left := 0.0
var _lag := Vector2.ZERO
var _lag_vel := Vector2.ZERO
var _started := false
var _anim_t := 0.0


func _ready() -> void:
	if tuning == null:
		tuning = Tuning.new()
	grip = tuning.max_grip
	hand_pos = global_position + STAND_HAND_OFFSET
	_fall_top_y = global_position.y


func _physics_process(delta: float) -> void:
	_anim_t += delta
	_move_cooldown = maxf(_move_cooldown - delta, 0.0)
	_last_hold_block = maxf(_last_hold_block - delta, 0.0)
	var dir := _read_dir()
	match state:
		State.STANDING:
			_process_standing(delta, dir)
		State.HANGING:
			_process_hanging(delta, dir)
		State.REACHING:
			_process_reaching(delta)
		State.AIRBORNE:
			_process_airborne(delta, dir)
		State.STUNNED:
			_process_stunned(delta)
	_update_aim_highlight()
	_update_lag(delta)
	queue_redraw()


# --- Public helpers -----------------------------------------------------------

func grip_ratio() -> float:
	return clampf(grip / tuning.max_grip, 0.0, 1.0)


func weight_factor() -> float:
	return 1.0 + carried_weight * tuning.weight_drain_per_kg


func is_pumped() -> bool:
	return grip_ratio() < tuning.pump_warning


func current_drain_per_sec() -> float:
	if state != State.HANGING or current_hold == null:
		return 0.0
	return tuning.hang_drain_per_sec * tuning.drain_for(current_hold.type) * weight_factor()


func add_loot(cache: LootCache) -> void:
	carried_weight += cache.weight_kg
	carried_value += cache.value
	loot_picked.emit(cache.item_name, cache.weight_kg, cache.value)


## Best hold to reach from `from` in direction `dir`, or null.
func find_hold(from: Vector2, dir: Vector2, max_dist: float, exclude: Hold = null) -> Hold:
	var best: Hold = null
	var best_score := INF
	var ndir := dir.normalized()
	for node in get_tree().get_nodes_in_group("holds"):
		var h := node as Hold
		if h == null or h == exclude or not h.is_inside_tree():
			continue
		var to := h.global_position - from
		var d := to.length()
		if d < 4.0 or d > max_dist:
			continue
		var score := d
		if ndir != Vector2.ZERO:
			var dot := to.normalized().dot(ndir)
			if dot < tuning.aim_cone_dot:
				continue
			score = d * (1.0 + (1.0 - dot) * tuning.aim_angle_weight)
		if score < best_score:
			best_score = score
			best = h
	return best


# --- States -------------------------------------------------------------------

func _process_standing(delta: float, dir: Vector2) -> void:
	velocity.x = dir.x * tuning.walk_speed if absf(dir.x) > 0.2 else 0.0
	velocity.y += tuning.gravity * delta
	move_and_slide()
	hand_pos = global_position + STAND_HAND_OFFSET
	if dir.x != 0.0:
		facing = signf(dir.x)
	if not is_on_floor():
		_enter_airborne()
		return
	_gain_grip(tuning.ledge_recover_per_sec * delta)
	aim_hold = null
	if dir.y < -0.4:
		aim_hold = find_hold(hand_pos, dir, tuning.max_reach)
		if aim_hold != null and _move_cooldown <= 0.0:
			_start_reach(aim_hold)
			return
	if _just_pressed("dyno"):
		velocity.y = -tuning.jump_speed
		_enter_airborne()


func _process_hanging(delta: float, dir: Vector2) -> void:
	global_position = hand_pos + HANG_OFFSET
	velocity = Vector2.ZERO
	if dir == Vector2.ZERO:
		_idle_on_hold += delta
	else:
		_idle_on_hold = 0.0
	if current_hold.is_rest() and _idle_on_hold >= tuning.shake_out_delay:
		_gain_grip(tuning.jug_recover_per_sec * delta)
	else:
		_spend_grip(current_drain_per_sec() * delta)
	if grip <= 0.0:
		_release("pumped")
		return
	if _just_pressed("let_go"):
		_release("let go")
		return
	if _just_pressed("dyno"):
		_dyno(dir)
		return
	aim_hold = find_hold(hand_pos, dir, tuning.max_reach, current_hold) if dir != Vector2.ZERO else null
	if aim_hold != null:
		if _move_cooldown <= 0.0:
			_start_reach(aim_hold)
	elif dir.y > 0.5 and _floor_below(70.0):
		_release("step down")


func _process_reaching(delta: float) -> void:
	_reach_t += delta / _reach_time
	var t := clampf(_reach_t, 0.0, 1.0)
	var e := 1.0 - pow(1.0 - t, 3.0)  # ease out cubic
	var target := _reach_target.global_position
	hand_pos = _reach_from_hand.lerp(target, e)
	global_position = _reach_from_body.lerp(target + HANG_OFFSET, e)
	if _reach_t >= 1.0:
		if grip <= 0.0:
			_release("pumped")
		else:
			_grab(_reach_target)


func _process_airborne(delta: float, dir: Vector2) -> void:
	velocity.y = minf(velocity.y + tuning.gravity * delta, tuning.max_fall_speed)
	if absf(dir.x) > 0.2:
		velocity.x = move_toward(velocity.x, dir.x * tuning.walk_speed, tuning.air_control * delta)
	_fall_top_y = minf(_fall_top_y, global_position.y)
	move_and_slide()
	hand_pos = global_position - HANG_OFFSET
	if is_on_floor():
		_land()
		return
	if _is_pressed("dyno") and grip > 0.0 and velocity.y > -tuning.catch_max_rise_speed:
		var excluded: Hold = _last_hold if _last_hold_block > 0.0 else null
		var h := find_hold(hand_pos, Vector2.ZERO, tuning.catch_radius, excluded)
		if h != null:
			var speed_scale := clampf(velocity.length() / tuning.dyno_speed, 0.3, 1.5)
			_spend_grip(tuning.catch_cost * speed_scale * weight_factor())
			_lag_vel += velocity * 0.35
			_grab(h)


func _process_stunned(delta: float) -> void:
	_stun_left -= delta
	velocity.x = move_toward(velocity.x, 0.0, 2000.0 * delta)
	velocity.y += tuning.gravity * delta
	move_and_slide()
	hand_pos = global_position + STAND_HAND_OFFSET
	if _stun_left <= 0.0:
		state = State.STANDING


# --- Transitions --------------------------------------------------------------

func _start_reach(h: Hold) -> void:
	var dist := hand_pos.distance_to(h.global_position)
	var dist_ratio := dist / tuning.max_reach
	_spend_grip(tuning.reach_cost * (0.5 + 0.5 * dist_ratio) * weight_factor())
	_reach_from_hand = hand_pos
	_reach_from_body = global_position
	_reach_target = h
	_reach_t = 0.0
	_reach_time = tuning.reach_time * (0.55 + 0.45 * dist_ratio)
	if absf(h.global_position.x - hand_pos.x) > 4.0:
		facing = signf(h.global_position.x - hand_pos.x)
	state = State.REACHING
	velocity = Vector2.ZERO
	_mark_started()


func _grab(h: Hold) -> void:
	var move_dir := (h.global_position - _reach_from_hand).normalized()
	state = State.HANGING
	current_hold = h
	hand_pos = h.global_position
	global_position = hand_pos + HANG_OFFSET
	velocity = Vector2.ZERO
	h.chalked = true
	_idle_on_hold = 0.0
	_move_cooldown = tuning.move_repeat_delay
	_lag_vel += move_dir * tuning.swing_kick
	_mark_started()
	grabbed.emit(h)


func _release(reason: String) -> void:
	_last_hold = current_hold
	_last_hold_block = 0.25
	current_hold = null
	_enter_airborne()
	released.emit(reason)


func _dyno(dir: Vector2) -> void:
	var d := dir.normalized() if dir != Vector2.ZERO else Vector2.UP
	if d.y > 0.0:
		d.y = 0.0  # no dynoing downwards, that's just letting go
		d = d.normalized() if d != Vector2.ZERO else Vector2.UP
	_spend_grip(tuning.dyno_cost * weight_factor())
	_last_hold = current_hold
	_last_hold_block = 0.3
	current_hold = null
	_enter_airborne()
	velocity = d * tuning.dyno_speed
	_mark_started()


func _enter_airborne() -> void:
	state = State.AIRBORNE
	aim_hold = null
	_fall_top_y = global_position.y


func _land() -> void:
	var fall := global_position.y - _fall_top_y
	var hard := fall > tuning.hard_landing_px
	velocity = Vector2.ZERO
	if hard:
		state = State.STUNNED
		_stun_left = tuning.stun_time
	else:
		state = State.STANDING
	landed.emit(fall, hard)


# --- Internals ----------------------------------------------------------------

func _read_dir() -> Vector2:
	if not input_enabled:
		return Vector2.ZERO
	if debug_input_override != Vector2.INF:
		return debug_input_override
	return Input.get_vector("climb_left", "climb_right", "climb_up", "climb_down")


func _just_pressed(action: StringName) -> bool:
	return input_enabled and Input.is_action_just_pressed(action)


func _is_pressed(action: StringName) -> bool:
	return input_enabled and Input.is_action_pressed(action)


func _spend_grip(amount: float) -> void:
	if tuning.infinite_grip:
		return
	grip = maxf(grip - amount, 0.0)


func _gain_grip(amount: float) -> void:
	grip = minf(grip + amount, tuning.max_grip)


func _floor_below(distance: float) -> bool:
	return test_move(global_transform, Vector2(0, distance))


func _mark_started() -> void:
	if not _started:
		_started = true
		started_climbing.emit()


var _last_highlight: Hold = null

func _update_aim_highlight() -> void:
	if _last_highlight == aim_hold:
		return
	if is_instance_valid(_last_highlight):
		_last_highlight.highlighted = false
	if aim_hold != null:
		aim_hold.highlighted = true
	_last_highlight = aim_hold


func _update_lag(delta: float) -> void:
	var accel := -_lag * tuning.body_spring - _lag_vel * tuning.body_damping
	_lag_vel += accel * delta
	_lag += _lag_vel * delta
	_lag = _lag.limit_length(28.0)


# --- Drawing (placeholder art, all shapes) ------------------------------------

func _draw() -> void:
	var jacket := Color("e4572e")
	var pants := Color("2e3a59")
	var skin := Color("f1c9a5")
	var helmet := Color("f2c14e")
	var shake := Vector2.ZERO
	if is_pumped() and (state == State.HANGING or state == State.REACHING):
		var amp := 2.5 * (1.0 - grip_ratio() / maxf(tuning.pump_warning, 0.01)) + 0.5
		shake = Vector2(sin(_anim_t * 70.0), cos(_anim_t * 53.0)) * amp
	var lag := _lag * 0.6 + shake
	var hand := to_local(hand_pos) + shake * 0.3
	var shoulder := Vector2(0, -14) + lag * 0.5
	var hip := Vector2(0, 8) + lag
	var head := Vector2(0, -25) + lag * 0.4

	# Backpack grows with weight.
	if carried_weight > 0.0:
		var s := 7.0 + minf(carried_weight, 25.0) * 0.6
		draw_rect(Rect2(shoulder.x - facing * (s + 4) - s * 0.5 * (1 - facing), shoulder.y, s, s * 1.6), Color("8a4f2a"))

	# Legs
	var foot_l: Vector2
	var foot_r: Vector2
	match state:
		State.STANDING, State.STUNNED:
			var stride := sin(_anim_t * 12.0) * 5.0 if absf(velocity.x) > 1.0 else 0.0
			foot_l = Vector2(-6 + stride, 24)
			foot_r = Vector2(6 - stride, 24)
		State.AIRBORNE:
			foot_l = hip + Vector2(-9, 16)
			foot_r = hip + Vector2(9, 12)
		_:
			var swing := sin(_anim_t * 2.0) * 2.0
			foot_l = hip + Vector2(-8 + lag.x * 0.5 + swing, 17)
			foot_r = hip + Vector2(8 + lag.x * 0.5 - swing, 14)
	draw_line(hip, foot_l, pants, 5.0)
	draw_line(hip, foot_r, pants, 5.0)

	# Torso and head
	draw_line(shoulder, hip, jacket, 11.0)
	draw_circle(head, 7.5, skin)
	draw_arc(head + Vector2(0, -1), 8.0, PI, TAU, 10, helmet, 5.0)

	# Arms
	var arm_col := jacket.darkened(0.15)
	match state:
		State.HANGING:
			draw_line(shoulder, hand + Vector2(-3, 0), arm_col, 4.0)
			draw_line(shoulder, hand + Vector2(3, 0), arm_col, 4.0)
		State.REACHING:
			draw_line(shoulder, to_local(_reach_from_hand), arm_col, 4.0)
			draw_line(shoulder, hand, arm_col, 4.0)
		State.AIRBORNE:
			draw_line(shoulder, hand + Vector2(-6, 6), arm_col, 4.0)
			draw_line(shoulder, hand + Vector2(6, 6), arm_col, 4.0)
		_:
			draw_line(shoulder, shoulder + Vector2(-8, 18), arm_col, 4.0)
			draw_line(shoulder, shoulder + Vector2(8, 18), arm_col, 4.0)
	if state == State.STUNNED:
		for i in 3:
			var a := _anim_t * 6.0 + i * TAU / 3.0
			draw_circle(head + Vector2(cos(a) * 12.0, -14 + sin(a) * 4.0), 2.0, helmet)
