class_name Player
extends CharacterBody3D
## Third-person character for moving around on the ground, animated with the
## Universal Animation Library mannequin (Quaternius, CC0).
##
## WASD moves relative to the camera, Shift sprints, Ctrl walks, C crouches,
## Space jumps. Walk up to the wall and press F (or click) to start climbing;
## the Climber takes over. Back on the ground with no hands on, press F or S to
## step off the wall and walk again.

signal climbing_changed(climbing: bool)

const MODEL_SCENE := preload("res://assets/characters/universal_animation_library/AnimationLibrary_Godot_Standard.glb")
const BLEND_TIME := 0.18
const LOOPING: Array[String] = ["Idle", "Walk", "Jog_Fwd", "Sprint", "Jump", "Crouch_Idle", "Crouch_Fwd"]

@export var tuning: Tuning
@export var climber_path: NodePath
@export var camera_rig_path: NodePath
## The wall's climbable span on x (the wall's front face is at z = 0).
@export var wall_half_width := 2.3

var climbing := false
var crouching := false
## Tests can set this to drive movement without real input.
var debug_move := Vector2.INF

var _climber: Climber
var _camera_rig: CameraRig
var _model: Node3D
var _anim: AnimationPlayer
var _current_anim := ""
var _was_on_floor := true
var _air_time := 0.0


func _ready() -> void:
	_climber = get_node(climber_path)
	if tuning == null:
		tuning = _climber.tuning
	_camera_rig = get_node_or_null(camera_rig_path)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.75
	shape.shape = capsule
	shape.position = Vector3(0, 0.875, 0)
	add_child(shape)
	_model = MODEL_SCENE.instantiate()
	add_child(_model)
	ClimberDresser.dress(_model)
	_model.rotation.y = PI  # face the wall at the start
	_anim = _model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	# Godot's importer strips the "_Loop" suffix from these clip names and
	# loops them; make sure the ones we rely on loop either way.
	if _anim != null:
		for anim_name in LOOPING:
			if _anim.has_animation(anim_name):
				_anim.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR
	_play("Idle")


func has_animation(anim_name: String) -> bool:
	return _anim != null and _anim.has_animation(anim_name)


func current_animation() -> String:
	return _current_anim


## True when close enough to the wall to start climbing.
func near_wall() -> bool:
	return not climbing and is_on_floor() and global_position.z < tuning.climb_start_distance \
		and absf(global_position.x) < wall_half_width


func start_climbing() -> void:
	if climbing:
		return
	climbing = true
	visible = false
	velocity = Vector3.ZERO
	_climber.activate(global_position.x, global_position.y)
	_climber.block_input_until_msec = Time.get_ticks_msec() + 250
	climbing_changed.emit(true)


func stop_climbing() -> void:
	if not climbing:
		return
	climbing = false
	visible = true
	global_position = Vector3(_climber.torso.x, 0.05, 0.6)
	_model.rotation.y = 0.0  # facing away from the wall
	_climber.deactivate()
	_play("Idle")
	climbing_changed.emit(false)


func _unhandled_input(event: InputEvent) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if not climbing:
		var click := event is InputEventMouseButton and (event as InputEventMouseButton).pressed
		if (event.is_action_pressed(&"climb") or click) and near_wall():
			start_climbing()
			get_viewport().set_input_as_handled()
	elif _climber.can_step_off() and (event.is_action_pressed(&"climb") or event.is_action_pressed(&"move_back")):
		stop_climbing()
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	if climbing:
		return
	var input := _move_input()
	crouching = Input.is_action_pressed(&"crouch") and debug_move == Vector2.INF
	var speed := tuning.ground_jog_speed
	if crouching:
		speed = tuning.ground_crouch_speed
	elif Input.is_action_pressed(&"walk_slow"):
		speed = tuning.ground_walk_speed
	elif Input.is_action_pressed(&"sprint"):
		speed = tuning.ground_sprint_speed
	var yaw := _camera_rig.yaw if _camera_rig != null else 0.0
	var dir := Vector3(input.x, 0, input.y).rotated(Vector3.UP, yaw)
	if dir.length() > 1.0:
		dir = dir.normalized()
	var target := dir * speed
	var horiz := Vector3(velocity.x, 0, velocity.z).move_toward(target, tuning.ground_accel * delta)
	velocity.x = horiz.x
	velocity.z = horiz.z
	if is_on_floor():
		if Input.is_action_just_pressed(&"jump") and not crouching and _can_control():
			velocity.y = tuning.jump_velocity
			_play("Jump_Start", 0.05)
	else:
		velocity.y -= tuning.gravity * delta
	move_and_slide()
	if dir.length() > 0.05:
		var want := atan2(dir.x, dir.z)
		_model.rotation.y = lerp_angle(_model.rotation.y, want, 1.0 - exp(-tuning.turn_speed * delta))
	_update_animation(horiz.length())
	_was_on_floor = is_on_floor()
	_air_time = 0.0 if is_on_floor() else _air_time + delta


func _move_input() -> Vector2:
	if debug_move != Vector2.INF:
		return debug_move
	if not _can_control():
		return Vector2.ZERO
	return Vector2(Input.get_axis(&"walk_left", &"walk_right"), Input.get_axis(&"move_forward", &"move_back"))


func _can_control() -> bool:
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or debug_move != Vector2.INF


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
	if crouching:
		_play("Crouch_Fwd" if speed > 0.2 else "Crouch_Idle")
		_anim.speed_scale = maxf(speed / tuning.ground_crouch_speed, 0.6) if speed > 0.2 else 1.0
	elif speed > (tuning.ground_jog_speed + tuning.ground_sprint_speed) * 0.5:
		_play("Sprint")
		_anim.speed_scale = speed / tuning.ground_sprint_speed
	elif speed > (tuning.ground_walk_speed + tuning.ground_jog_speed) * 0.5:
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
