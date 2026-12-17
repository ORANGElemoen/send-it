class_name CameraRig
extends Node3D
## Third-person camera. On the ground it orbits freely around the player; on a
## wall it drifts round behind the climber. Move the mouse to look around.

const GROUP := &"camera_rig"

@export var climber_path: NodePath
@export var player_path: NodePath
@export var climb_distance := 3.6
@export var ground_distance := 4.2
@export var follow_speed := 6.0
@export var look_sensitivity := 0.003
## How far you can look sideways while climbing.
@export var climb_max_yaw := 1.2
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
	add_to_group(GROUP)
	_focus = _target_focus()
	_distance = _target_distance()


## Where the player this camera follows is standing right now.
func target_position() -> Vector3:
	return _player.global_position if _player != null else global_position


func is_climbing() -> bool:
	return _player.climbing


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var rel := (event as InputEventMouseMotion).relative * _look_scale()
		yaw -= rel.x * look_sensitivity
		pitch = clampf(pitch - rel.y * look_sensitivity, min_pitch, max_pitch)


## Mouse sensitivity and invert from the Settings autoload (looked up by
## path so test scripts compile before autoloads exist).
func _look_scale() -> Vector2:
	var s := get_node_or_null(^"/root/Settings")
	return s.look_scale() if s != null else Vector2.ONE


func _process(delta: float) -> void:
	if is_climbing():
		# Swing back behind the climber when on a wall.
		var behind := atan2(_climber.normal.x, _climber.normal.z)
		var off := wrapf(yaw - behind, -PI, PI)
		yaw += (clampf(off, -climb_max_yaw, climb_max_yaw) - off) * (1.0 - exp(-6.0 * delta))
	var k := 1.0 - exp(-follow_speed * delta)
	_focus = _focus.lerp(_target_focus(), k)
	_distance = lerpf(_distance, _target_distance(), k)
	var offset := Vector3(0, 0, _distance).rotated(Vector3.RIGHT, pitch).rotated(Vector3.UP, yaw)
	var want := _focus + offset + Vector3(0, 0.4, 0)
	# Pull the camera in front of rock that would block the view.
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(_focus, want, 1)
	if _player != null:
		query.exclude = [_player.get_rid()]
	var hit := space.intersect_ray(query)
	if not hit.is_empty():
		want = (hit["position"] as Vector3) + (_focus - want).normalized() * 0.2
	_camera.global_position = want
	_camera.look_at(_focus, Vector3.UP)


func _target_focus() -> Vector3:
	return _player.body_center() + Vector3(0, 0.3, 0)


func _target_distance() -> float:
	return climb_distance if is_climbing() else ground_distance
