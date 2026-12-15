@tool
class_name Hold
extends Node3D
## A hold on the wall. Drag instances around in the editor to build routes.
## Place holds on the wall plane (z = 0); they stick out towards the camera.
## JUG: big, easy to grab, drains slowly. EDGE: normal. CRIMP: tiny, needs a
## precise release and drains fast. SLOPER: round, drains fairly fast.
## FOOT: a small chip only feet can use.

enum Type { JUG, EDGE, CRIMP, SLOPER, FOOT }

const COLORS := {
	Type.JUG: Color("2fb89a"),
	Type.EDGE: Color("dfe6ee"),
	Type.CRIMP: Color("e0457b"),
	Type.SLOPER: Color("8a7be0"),
	Type.FOOT: Color("5e5a57"),
}
## How forgiving a hold is to grab: multiplies Tuning.snap_radius.
const SNAP_SCALE := {
	Type.JUG: 1.4,
	Type.EDGE: 1.0,
	Type.CRIMP: 0.6,
	Type.SLOPER: 1.0,
	Type.FOOT: 0.9,
}

@export var type: Type = Type.EDGE:
	set(value):
		type = value
		if is_inside_tree():
			_build()

var highlighted := false:
	set(value):
		if value != highlighted:
			highlighted = value
			_update_material()

var chalked := false:
	set(value):
		if value != chalked:
			chalked = value
			_update_material()

var _mesh: MeshInstance3D
var _mat: StandardMaterial3D


func _ready() -> void:
	add_to_group("holds")
	_build()


func for_hands() -> bool:
	return type != Type.FOOT


func snap_radius(t: Tuning) -> float:
	return t.snap_radius * float(SNAP_SCALE[type])


func _build() -> void:
	if _mesh != null:
		_mesh.queue_free()
	_mesh = MeshInstance3D.new()
	_mat = StandardMaterial3D.new()
	_mat.roughness = 0.8
	match type:
		Type.JUG:
			var m := SphereMesh.new()
			m.radius = 0.075
			m.height = 0.11
			_mesh.mesh = m
			_mesh.position = Vector3(0, 0, 0.04)
		Type.EDGE:
			var m := BoxMesh.new()
			m.size = Vector3(0.18, 0.04, 0.09)
			_mesh.mesh = m
			_mesh.position = Vector3(0, 0, 0.045)
		Type.CRIMP:
			var m := BoxMesh.new()
			m.size = Vector3(0.1, 0.025, 0.05)
			_mesh.mesh = m
			_mesh.position = Vector3(0, 0, 0.025)
		Type.SLOPER:
			var m := SphereMesh.new()
			m.radius = 0.1
			m.height = 0.1
			_mesh.mesh = m
			_mesh.scale = Vector3(1, 0.8, 0.7)
			_mesh.position = Vector3(0, 0, 0.02)
		Type.FOOT:
			var m := BoxMesh.new()
			m.size = Vector3(0.08, 0.035, 0.06)
			_mesh.mesh = m
			_mesh.position = Vector3(0, 0, 0.03)
	_mesh.scale *= 1.35
	_mesh.position.z *= 1.35
	_mesh.material_override = _mat
	add_child(_mesh)
	_update_material()


func _update_material() -> void:
	if _mat == null:
		return
	var col: Color = COLORS[type]
	if chalked:
		col = col.lerp(Color.WHITE, 0.3)
	_mat.albedo_color = col
	# A little self-glow keeps holds readable against bright rock.
	_mat.emission_enabled = true
	_mat.emission = Color(1, 1, 1) if highlighted else col
	_mat.emission_energy_multiplier = 0.9 if highlighted else 0.25
