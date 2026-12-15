class_name FlarePistolModel
extends Node3D
## A chunky orange flare pistol built from simple meshes (no imported asset):
## wide short barrel, break-action hinge, dark grip. The origin is where the
## hand holds the grip; the barrel points along -Z, the grip runs down -Y.

const BODY := Color("ff7a1a")
const DARK := Color("2b2d42")
const METAL := Color("aeb8c2")

## Muzzle position in this node's space (for tracers and flashes).
const MUZZLE := Vector3(0, 0.075, -0.2)


func _ready() -> void:
	var body := _mat(BODY, 0.1, 0.45)
	var dark := _mat(DARK, 0.0, 0.8)
	var metal := _mat(METAL, 0.5, 0.35)
	# Grip, tilted back like a pistol grip.
	var grip := _box(Vector3(0.032, 0.11, 0.045), Vector3(0, 0.0, 0.012), dark)
	grip.rotation.x = -0.25
	# Frame above the grip.
	_box(Vector3(0.036, 0.04, 0.09), Vector3(0, 0.065, -0.01), body)
	# The fat barrel, a bright ring at the muzzle.
	var barrel := _cyl(0.03, 0.03, 0.16, Vector3(0, 0.075, -0.1), body)
	barrel.rotation.x = PI * 0.5
	var ring := _cyl(0.034, 0.034, 0.02, Vector3(0, 0.075, -0.18), metal)
	ring.rotation.x = PI * 0.5
	var bore := _cyl(0.02, 0.02, 0.005, Vector3(0, 0.075, -0.1905), dark)
	bore.rotation.x = PI * 0.5
	# Hinge pin and hammer.
	var pin := _cyl(0.008, 0.008, 0.045, Vector3(0, 0.05, -0.045), metal)
	pin.rotation.z = PI * 0.5
	var hammer := _box(Vector3(0.012, 0.03, 0.015), Vector3(0, 0.095, 0.035), metal)
	hammer.rotation.x = 0.5
	# Trigger and guard.
	_box(Vector3(0.008, 0.025, 0.008), Vector3(0, 0.03, -0.02), metal)
	var guard := TorusMesh.new()
	guard.inner_radius = 0.016
	guard.outer_radius = 0.022
	var g := MeshInstance3D.new()
	g.mesh = guard
	g.material_override = dark
	g.position = Vector3(0, 0.03, -0.022)
	g.rotation.z = PI * 0.5
	add_child(g)


func _mat(col: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metal
	m.roughness = rough
	return m


func _cyl(r_top: float, r_bottom: float, h: float, at: Vector3, mat: Material) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r_top
	c.bottom_radius = r_bottom
	c.height = h
	c.radial_segments = 14
	return _add(c, at, mat)


func _box(size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _add(b, at, mat)


func _add(mesh: Mesh, at: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	add_child(mi)
	return mi
