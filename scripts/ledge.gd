@tool
class_name Ledge
extends Node3D
## A flat surface you can stand on to rest: a ledge, or the ground.
## Its position is the middle of the top edge against the wall.

@export_range(0.4, 200, 0.1) var width: float = 2.0:
	set(value):
		width = value
		if is_inside_tree():
			_build()
@export var is_ground := false:
	set(value):
		is_ground = value
		if is_inside_tree():
			_build()

var _mesh: MeshInstance3D
var _body: StaticBody3D


func _ready() -> void:
	add_to_group("surfaces")
	_build()


func left_x() -> float:
	return global_position.x - width * 0.5


func right_x() -> float:
	return global_position.x + width * 0.5


func top_y() -> float:
	return global_position.y


func contains_x(x: float) -> bool:
	return x >= left_x() and x <= right_x()


func _build() -> void:
	if _mesh != null:
		_mesh.queue_free()
	if _body != null:
		_body.queue_free()
		_body = null
	_mesh = MeshInstance3D.new()
	var box := BoxMesh.new()
	var mat := StandardMaterial3D.new()
	if is_ground:
		box.size = Vector3(width, 2.0, 30.0)
		_mesh.position = Vector3(0, -1.0, 13.0)
		mat.albedo_color = Color("b98466")
	else:
		box.size = Vector3(width, 0.25, 0.7)
		_mesh.position = Vector3(0, -0.125, 0.3)
		mat.albedo_color = Color("a8553a")
	mat.roughness = 1.0
	_mesh.mesh = box
	_mesh.material_override = mat
	add_child(_mesh)
	if is_ground and not Engine.is_editor_hint():
		# Solid floor for walking around on.
		_body = StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = box.size
		shape.shape = bs
		shape.position = _mesh.position
		_body.add_child(shape)
		add_child(_body)
