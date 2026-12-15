class_name CameraRig
extends Node3D
## Third-person camera behind the climber, looking at the wall.
## Move the mouse with no limb button held to look around a little.

@export var climber_path: NodePath
@export var distance := 3.6
@export var height := 0.5
@export var follow_speed := 5.0
@export var look_sensitivity := 0.003
@export var max_yaw := 0.7
@export var min_pitch := -0.5
@export var max_pitch := 0.45

var yaw := 0.0
var pitch := -0.12
var _climber: Climber
var _camera: Camera3D
var _focus := Vector3.ZERO


func _ready() -> void:
	_climber = get_node(climber_path)
	_camera = Camera3D.new()
	_camera.fov = 65.0
	add_child(_camera)
	_camera.make_current()
	_focus = _target_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and _climber.active_limb < 0:
		var rel := (event as InputEventMouseMotion).relative
		yaw = clampf(yaw - rel.x * look_sensitivity, -max_yaw, max_yaw)
		pitch = clampf(pitch - rel.y * look_sensitivity, min_pitch, max_pitch)


func _process(delta: float) -> void:
	_focus = _focus.lerp(_target_focus(), 1.0 - exp(-follow_speed * delta))
	var offset := Vector3(0, 0, distance).rotated(Vector3.RIGHT, pitch).rotated(Vector3.UP, yaw)
	_camera.global_position = _focus + offset + Vector3(0, height, 0)
	_camera.look_at(_focus, Vector3.UP)


func _target_focus() -> Vector3:
	return Vector3(_climber.torso.x, _climber.torso.y + 0.25, Climber.BODY_Z)
