class_name CameraRig
extends Node3D
## Third-person camera. On the ground it orbits freely around the player; on
## the wall it sits behind the climber looking at the rock.
## Move the mouse (with no limb button held) to look around.

@export var climber_path: NodePath
@export var player_path: NodePath
@export var climb_distance := 3.6
@export var ground_distance := 4.2
@export var follow_speed := 6.0
@export var look_sensitivity := 0.003
## How far you can look sideways while climbing.
@export var climb_max_yaw := 0.7
@export var min_pitch := -1.1
@export var max_pitch := 0.45

var yaw := 0.0
var pitch := -0.15
var _climber: Climber
var _player: Player
var _camera: Camera3D
var _focus := Vector3.ZERO
var _distance := 4.0


func _ready() -> void:
	_climber = get_node(climber_path)
	_player = get_node_or_null(player_path)
	_camera = Camera3D.new()
	_camera.fov = 65.0
	add_child(_camera)
	_camera.make_current()
	_focus = _target_focus()
	_distance = _target_distance()


func is_climbing() -> bool:
	return _player == null or _player.climbing


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED \
			and not (is_climbing() and _climber.active_limb >= 0):
		var rel := (event as InputEventMouseMotion).relative
		yaw -= rel.x * look_sensitivity
		if is_climbing():
			yaw = clampf(yaw, -climb_max_yaw, climb_max_yaw)
		pitch = clampf(pitch - rel.y * look_sensitivity, min_pitch, max_pitch)


func _process(delta: float) -> void:
	if is_climbing():
		# Swing back behind the climber when on the wall.
		yaw = clampf(wrapf(yaw, -PI, PI), -climb_max_yaw, climb_max_yaw)
	var k := 1.0 - exp(-follow_speed * delta)
	_focus = _focus.lerp(_target_focus(), k)
	_distance = lerpf(_distance, _target_distance(), k)
	var offset := Vector3(0, 0, _distance).rotated(Vector3.RIGHT, pitch).rotated(Vector3.UP, yaw)
	var want := _focus + offset + Vector3(0, 0.4, 0)
	# Pull the camera in front of rock that would block the view.
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(_focus, want)
	if _player != null:
		query.exclude = [_player.get_rid()]
	var hit := space.intersect_ray(query)
	if not hit.is_empty():
		want = (hit["position"] as Vector3) + (_focus - want).normalized() * 0.2
	_camera.global_position = want
	_camera.look_at(_focus, Vector3.UP)


func _target_focus() -> Vector3:
	if is_climbing():
		return Vector3(_climber.torso.x, _climber.torso.y + 0.25, Climber.BODY_Z)
	return _player.global_position + Vector3(0, 1.5, 0)


func _target_distance() -> float:
	return climb_distance if is_climbing() else ground_distance
