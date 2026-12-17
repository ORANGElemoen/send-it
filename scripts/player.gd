class_name Player
extends CharacterBody3D
## The player character, on foot and on the wall, animated with the Universal
## Animation Library mannequin (Quaternius, CC0).
##
## WASD moves relative to the camera, Shift sprints, Ctrl walks, C crouches,
## Space jumps. Run or jump at a wall to climb it, or at a ledge to pull up onto
## it. On the wall WASD climbs, Space leaps (S + Space jumps off) and C lets go.
## The Climber does the climbing itself.

signal climbing_changed(climbing: bool)
signal landed(fall_m: float, hard: bool)
## Landed on a crash pad (group "crash_pads"): no fall damage.
signal landed_on_pad(fall_m: float)
signal jumped
## Fly mode (tuning, Debug group) turned on or off.
signal flying_changed(on: bool)

const MODEL_SCENE := preload("res://assets/characters/universal_animation_library/AnimationLibrary_Godot_Standard.glb")
const BLEND_TIME := 0.18
const LOOPING: Array[String] = ["Idle", "Walk", "Jog_Fwd", "Sprint", "Jump", "Crouch_Idle", "Crouch_Fwd"]

@export var tuning: Tuning
@export var climber_path: NodePath
@export var camera_rig_path: NodePath
## An AI rival: ignores the keyboard and goes where debug_move says.
@export var is_bot := false
## Outfit. Empty means the player's current one.
@export var look: ClimberLook

## Characters live on their own physics layer, so nobody climbs on anybody.
const BODY_LAYER := 4

## True while on a wall or pulling up onto a ledge.
var climbing: bool:
	get:
		return _climber != null and _climber.active
var input_enabled := true
## Hooks for Vitals (stamina): exhausted or overloaded climbers can't sprint or jump.
var can_sprint := true
var can_jump := true
## Ground speed multiplier (speed shoes set this through Vitals).
var speed_scale := 1.0
var crouching := false
## Roaming AI rivals walk past walls instead of starting to climb them.
var walk_only := false
## Tests can set this to drive movement without real input.
var debug_move := Vector2.INF

var _climber: Climber
var _camera_rig: CameraRig
var _model: Node3D
var _anim: AnimationPlayer
var _current_anim := ""
var _was_on_floor := true
var _air_time := 0.0
var _rig: ClimberRig
var _push_time := 0.0
var _regrab_left := 0.0
var _stun_left := 0.0
var _fall_top := 0.0
var _was_climbing := false
var _last_jump_tap_ms := -100000
## Creative-style flight: double-tap Space (tuning fly_enabled). Not for bots.
var flying := false


func _ready() -> void:
	_climber = get_node(climber_path)
	_climber.player = self
	if tuning == null:
		tuning = _climber.tuning
	if not DebugPanel.cheats_allowed():
		# A build without cheats ignores whatever the tuning file says.
		tuning.god_mode = false
		tuning.infinite_grip = false
		tuning.fly_enabled = false
		tuning.noclip = false
	if not camera_rig_path.is_empty():
		_camera_rig = get_node_or_null(camera_rig_path)
	collision_layer = BODY_LAYER
	collision_mask = 1
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.75
	shape.shape = capsule
	shape.position = Vector3(0, 0.875, 0)
	add_child(shape)
	_model = MODEL_SCENE.instantiate()
	add_child(_model)
	ClimberDresser.dress(_model, look)
	_model.rotation.y = PI  # face the wall at the start
	_anim = _model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	# Godot's importer strips the "_Loop" suffix from these clip names and
	# loops them; make sure the ones we rely on loop either way.
	if _anim != null:
		for anim_name in LOOPING:
			if _anim.has_animation(anim_name):
				_anim.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR
	_play("Idle")
	_rig = ClimberRig.new()
	add_child(_rig)
	_rig.setup(_model)
	_fall_top = global_position.y


func has_animation(anim_name: String) -> bool:
	return _anim != null and _anim.has_animation(anim_name)


func current_animation() -> String:
	return _current_anim


## Middle of the body: what the camera looks at.
func body_center() -> Vector3:
	return _climber.torso() if climbing else global_position + Vector3.UP * Climber.TORSO_HEIGHT


## Jump or, on a wall, leap.
func jump() -> void:
	if climbing:
		_climber.leap(_climb_input())
	elif is_on_floor() and not crouching and _stun_left <= 0.0 and can_jump:
		velocity.y = tuning.jump_velocity
		_play("Jump_Start", 0.05)
		jumped.emit()


## Knocked back by a hit while on foot.
func stagger(push: Vector3) -> void:
	push.y = 0.0
	velocity += push.normalized() * tuning.stagger_push + Vector3.UP * 1.5
	_stun_left = maxf(_stun_left, tuning.stagger_time)


## True while standing on a crash pad.
func on_crash_pad() -> bool:
	for i in get_slide_collision_count():
		var col := get_slide_collision(i).get_collider() as Node
		if col != null and col.is_in_group(&"crash_pads"):
			return true
	return false


## Puts the player somewhere else. Not a fall, however high they were.
func teleport(to: Vector3) -> void:
	# Still on the wall? Let go first, or the climber drags you back next tick.
	if _climber != null and _climber.active:
		_climber.let_go()
	global_position = to
	velocity = Vector3.ZERO
	_fall_top = to.y


## Moves the body at once, while the model catches up over a few frames.
func move_smoothly(to: Vector3) -> void:
	var drawn := _model.global_position
	global_position = to
	_model.global_position = drawn


## Called by the Climber when it's done: let go, stepped off or pulled up.
func left_wall(launch: Vector3) -> void:
	velocity = launch
	_regrab_left = tuning.regrab_delay
	_push_time = 0.0
	_fall_top = global_position.y
	_air_time = 0.0
	_was_on_floor = true
	var facing := -_climber.normal if launch == Vector3.ZERO else launch
	_model.rotation = Vector3(0, atan2(facing.x, facing.z), 0)


func _unhandled_input(event: InputEvent) -> void:
	if is_bot or not _can_control():
		return
	if event.is_action_pressed(&"jump"):
		if _fly_tap():
			return
		jump()
	elif climbing and not _climber.mantling and event.is_action_pressed(&"crouch"):
		_climber.let_go()
	elif climbing and event.is_action_pressed(&"place_piton"):
		_climber.place_piton()


func _physics_process(delta: float) -> void:
	_tick(delta)
	if climbing != _was_climbing:
		_was_climbing = climbing
		climbing_changed.emit(climbing)
	_rig.update(_climber, delta)


func _tick(delta: float) -> void:
	_regrab_left -= delta
	_stun_left -= delta
	if flying:
		if _fly_tick(delta):
			return
	if climbing:
		_climber.tick(delta, _climb_input())
		if climbing:
			_pose_on_wall(delta)
			return
	# Settle the model back over the feet after climbing.
	_model.position = _model.position.lerp(Vector3.ZERO, 1.0 - exp(-12.0 * delta))
	var input := _move_input() if _stun_left <= 0.0 else Vector2.ZERO
	crouching = _held(&"crouch") and is_on_floor()
	var speed := tuning.ground_jog_speed
	if crouching:
		speed = tuning.ground_crouch_speed
	elif _held(&"walk_slow"):
		speed = tuning.ground_walk_speed
	elif _held(&"sprint") and can_sprint:
		speed = tuning.ground_sprint_speed
	var yaw := _camera_rig.yaw if _camera_rig != null else 0.0
	var dir := Vector3(input.x, 0, input.y).rotated(Vector3.UP, yaw)
	if dir.length() > 1.0:
		dir = dir.normalized()
	var target := dir * speed * speed_scale
	var horiz := Vector3(velocity.x, 0, velocity.z).move_toward(target, tuning.ground_accel * delta)
	velocity.x = horiz.x
	velocity.z = horiz.z
	if not is_on_floor():
		velocity.y = maxf(velocity.y - tuning.gravity * delta, -tuning.max_fall_speed)
	if _try_climb(dir, delta):
		_pose_on_wall(delta)
		return
	move_and_slide()
	_catch_slope(delta)
	if is_on_floor():
		_climber.rest(delta)
		_climber.take_loot()
		_check_landing()
		_fall_top = global_position.y
	else:
		_fall_top = maxf(_fall_top, global_position.y)
	if dir.length() > 0.05:
		var want := atan2(dir.x, dir.z)
		_model.rotation.y = lerp_angle(_model.rotation.y, want, 1.0 - exp(-tuning.turn_speed * delta))
	_update_animation(horiz.length())
	_was_on_floor = is_on_floor()
	_air_time = 0.0 if is_on_floor() else _air_time + delta


## Counts Space taps. Returns true when this tap switched flying on or off.
func _fly_tap() -> bool:
	if not tuning.fly_enabled or climbing or _fly_blocked():
		return false
	var now := Time.get_ticks_msec()
	var double := now - _last_jump_tap_ms <= int(tuning.fly_double_tap_sec * 1000.0)
	_last_jump_tap_ms = now
	if not double:
		return false
	_last_jump_tap_ms = -100000
	set_flying(not flying)
	return true


func _fly_blocked() -> bool:
	return is_bot or _stun_left > 0.0


func set_flying(on: bool) -> void:
	if on == flying:
		return
	flying = on
	if on:
		velocity.y = maxf(velocity.y, 0.0)
	else:
		collision_mask = 1
		_fall_top = global_position.y
		_was_on_floor = false
		_air_time = 0.0
	flying_changed.emit(on)


## One physics step of flying. Returns false when flight just ended.
func _fly_tick(delta: float) -> bool:
	if not tuning.fly_enabled or climbing:
		set_flying(false)
		return false
	collision_mask = 0 if tuning.noclip else 1
	var input := _move_input()
	var yaw := _camera_rig.yaw if _camera_rig != null else 0.0
	var dir := Vector3(input.x, 0, input.y).rotated(Vector3.UP, yaw)
	if dir.length() > 1.0:
		dir = dir.normalized()
	var lift := 0.0
	if debug_move == Vector2.INF and _can_control():
		lift = float(Input.is_action_pressed(&"jump")) - float(Input.is_action_pressed(&"walk_slow"))
	var speed := tuning.fly_speed
	if _held(&"sprint"):
		speed *= tuning.fly_fast_multiplier
	var target := (dir + Vector3.UP * lift) * speed
	velocity = velocity.move_toward(target, speed * 8.0 * delta)
	move_and_slide()
	_fall_top = global_position.y
	_air_time = 0.0
	_was_on_floor = true
	_push_time = 0.0
	if dir.length() > 0.05:
		var want := atan2(dir.x, dir.z)
		_model.rotation.y = lerp_angle(_model.rotation.y, want, 1.0 - exp(-tuning.turn_speed * delta))
	_model.position = _model.position.lerp(Vector3.ZERO, 1.0 - exp(-12.0 * delta))
	# Sinking onto the ground ends the flight, as in Minecraft (not with noclip).
	if not tuning.noclip and lift < 0.0 and is_on_floor():
		set_flying(false)
		return false
	_play("Jump")
	_anim.speed_scale = 1.0
	return true


## In the air, moving at a wall or ledge grabs it. On foot you push into a wall
## for a moment first, so brushing past one does nothing.
func _try_climb(dir: Vector3, delta: float) -> bool:
	if walk_only or dir.length() < 0.3 or crouching or _regrab_left > 0.0:
		_push_time = 0.0
		return false
	var toward := dir.normalized()
	if not is_on_floor():
		return _climber.try_mantle(toward) or _climber.try_grab(toward, false)
	# Moving much slower than asked means something is in the way.
	var blocked := is_on_wall() and get_real_velocity().dot(toward) < tuning.ground_walk_speed * 0.5
	_push_time = _push_time + delta if blocked else 0.0
	return _push_time > tuning.climb_push_time and _climber.try_grab(toward, true)


## Standing on rock too steep to walk on you'd slide off it: grab on instead.
func _catch_slope(_delta: float) -> void:
	if walk_only or is_on_floor() or _regrab_left > 0.0 or crouching or _stun_left > 0.0:
		return
	var steepest_ok := cos(deg_to_rad(tuning.slab_catch_max_deg))
	for i in get_slide_collision_count():
		var n := get_slide_collision(i).get_normal()
		if n.y > steepest_ok and n.y < tuning.walk_min_normal_y() and velocity.y < 0.5:
			var away := Vector3(n.x, 0, n.z)
			if away.length() > 0.05 and _climber.try_grab(-away.normalized(), false):
				return


func _pose_on_wall(delta: float) -> void:
	_was_on_floor = false
	var up := _climber.up
	var out := _climber.normal
	if _climber.mantling:
		up = Vector3.UP
		out = Vector3(out.x, 0, out.z).normalized()
	# The model faces +Z; turn it to face the wall.
	var want := Basis(up.cross(-out), up, -out).orthonormalized()
	var k := 1.0 - exp(-14.0 * delta)
	_model.global_basis = _model.global_basis.orthonormalized().slerp(want, k)
	_model.position = _model.position.lerp(Vector3.ZERO, k)
	_play("Jump" if _climber.is_leaping() else "Idle")
	_anim.speed_scale = 1.0


func _check_landing() -> void:
	var fall_m := _fall_top - global_position.y
	if _was_on_floor or fall_m < 0.5:
		return
	if on_crash_pad():
		landed_on_pad.emit(fall_m)
		return  # a soft landing: no damage, no stumble
	var hard := fall_m > tuning.hard_landing_m
	if hard:
		_stun_left = tuning.stun_time
	landed.emit(fall_m, hard)


## x right, y up along the wall.
func _climb_input() -> Vector2:
	var input := _move_input()
	return Vector2(input.x, -input.y)


func _move_input() -> Vector2:
	if debug_move != Vector2.INF:
		return debug_move
	if not _can_control():
		return Vector2.ZERO
	return Vector2(Input.get_axis(&"walk_left", &"walk_right"), Input.get_axis(&"move_forward", &"move_back"))


func _held(action: StringName) -> bool:
	return debug_move == Vector2.INF and _can_control() and Input.is_action_pressed(action)


func _can_control() -> bool:
	return input_enabled and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or debug_move != Vector2.INF)


func _update_animation(speed: float) -> void:
	if not is_on_floor():
		if _current_anim != "Jump_Start" or not _anim.is_playing():
			_play("Jump")
		return
	# Land animation only after a real jump or drop, and moving cuts it short.
	if not _was_on_floor and _air_time > 0.35 and speed < 0.5:
		_play("Jump_Land", 0.05)
		return
	if _current_anim == "Jump_Land" and _anim.is_playing() and speed < 0.5:
		return
	# Pick the gait as if the shoes weren't there, then play it faster to match.
	var base := speed / maxf(speed_scale, 0.1)
	if crouching:
		_play("Crouch_Fwd" if speed > 0.2 else "Crouch_Idle")
		_anim.speed_scale = maxf(speed / tuning.ground_crouch_speed, 0.6) if speed > 0.2 else 1.0
	elif base > (tuning.ground_jog_speed + tuning.ground_sprint_speed) * 0.5:
		_play("Sprint")
		_anim.speed_scale = speed / tuning.ground_sprint_speed
	elif base > (tuning.ground_walk_speed + tuning.ground_jog_speed) * 0.5:
		_play("Jog_Fwd")
		_anim.speed_scale = speed / tuning.ground_jog_speed
	elif speed > 0.2:
		_play("Walk")
		_anim.speed_scale = maxf(speed / tuning.ground_walk_speed, 0.5)
	else:
		_play("Idle")
		_anim.speed_scale = 1.0


func _play(anim_name: String, blend: float = BLEND_TIME) -> void:
	if _anim == null or _current_anim == anim_name or not _anim.has_animation(anim_name):
		return
	_current_anim = anim_name
	_anim.play(anim_name, blend)
