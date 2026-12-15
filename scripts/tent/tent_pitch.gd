class_name TentPitch
extends Node3D
## Your spot at Base Camp. Before you buy a tent it's an empty pitch: a ground sheet,
## pegs and a rolled-up tent with an orange ribbon. After you buy one from Juniper
## a roomy teal expedition tent stands here; walk to its door and press E to go in.
## Built in code from primitives (camp palette) plus a CC0 lantern.

const SPOT := Vector3(-14, 0, 21)
const TALK_RADIUS := 2.6
## Door is on the tent's local +z side.
const DOOR_OFFSET := Vector3(0, 0, 2.6)

const CANVAS := Color("2ec4b6")
const CANVAS_DARK := Color("1f8f86")
const TRIM := Color("ff6b3d")
const TIMBER := Color("7a4e34")
const CREAM := Color("f3e9dc")
const PROPS := "res://assets/props/fantasy_props_megakit/"

## Set by the tent interior so Base Camp puts you back at your tent's door.
static var came_out := false

var _learning: Node
var _built_for := -1


func _ready() -> void:
	if position == Vector3.ZERO:
		position = SPOT
		rotation.y = atan2(-SPOT.x, -SPOT.z)  # door towards the campfire
	_learning = get_node_or_null(^"/root/Learning")
	if _learning != null:
		_learning.changed.connect(_rebuild)
	_rebuild()


func owned() -> bool:
	return _learning != null and bool(_learning.get(&"owns_tent"))


## Where you stand when you walk out of the tent.
func door_position() -> Vector3:
	return to_global(DOOR_OFFSET + Vector3(0, 0, 1.2))


func can_use_from(p: Vector3) -> bool:
	var door := to_global(DOOR_OFFSET)
	return Vector2(p.x - door.x, p.z - door.z).length() < TALK_RADIUS


func prompt() -> String:
	if owned():
		return "E  Go into your tent"
	return "E  Empty tent pitch (Juniper sells tents)"


func _rebuild() -> void:
	var want := int(owned())
	if want == _built_for:
		return
	_built_for = want
	for c in get_children():
		c.queue_free()
	if want == 1:
		_build_tent()
	else:
		_build_pitch()


# --- The empty pitch ---------------------------------------------------------------

func _build_pitch() -> void:
	_box(Vector3(3.2, 0.03, 3.8), Vector3(0, 0.015, 0), Color("c9b48a"))
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			_cyl(0.03, 0.3, Vector3(x * 1.7, 0.1, z * 2.0), TIMBER)
	var roll := _cyl(0.28, 1.1, Vector3(0.3, 0.28, 1.0), CANVAS)
	roll.rotation.z = PI * 0.5
	for x in [-0.25, 0.25]:
		var band := _cyl(0.29, 0.06, Vector3(0.3 + x, 0.28, 1.0), TRIM)
		band.rotation.z = PI * 0.5
	# A stake with an orange ribbon marks it as a free pitch.
	_cyl(0.04, 1.2, Vector3(-1.5, 0.6, 2.1), TIMBER)
	var ribbon := _box(Vector3(0.35, 0.18, 0.02), Vector3(-1.32, 1.08, 2.1), TRIM)
	ribbon.rotation.z = -0.15


# --- The tent --------------------------------------------------------------------

func _build_tent() -> void:
	var w := 3.6
	var h := 2.4
	var d := 4.4
	var half_angle := atan2(w * 0.5, h)
	var slant := sqrt(h * h + w * w * 0.25)
	for side in [-1.0, 1.0]:
		var panel := _box(Vector3(0.06, slant, d), Vector3(side * w * 0.25, h * 0.5, 0), CANVAS)
		panel.rotation.z = side * half_angle
		# Orange trim along the bottom edge of each side.
		var trim := _box(Vector3(0.08, 0.22, d + 0.02), Vector3(side * (w * 0.5 - 0.05), 0.11, 0), TRIM)
		trim.rotation.z = side * half_angle
	var back := _prism(Vector3(w, h, 0.05), Vector3(0, h * 0.5, -d * 0.5), CANVAS_DARK)
	back.name = "Back"
	_prism(Vector3(w * 0.62, h * 0.78, 0.03), Vector3(0, h * 0.39, d * 0.5 - 0.04), Color("2a2236"))
	for side in [-1.0, 1.0]:
		var flap := _box(Vector3(0.6, 1.5, 0.04), Vector3(side * 0.95, 0.8, d * 0.5 + 0.06), CANVAS.lightened(0.12))
		flap.rotation = Vector3(0, side * 0.55, side * 0.42)
		_cyl(0.025, 0.06, Vector3(side * 0.95, 1.2, d * 0.5 + 0.12), TRIM)
	for z in [-d * 0.5 - 0.03, d * 0.5 + 0.03]:
		_cyl(0.045, h + 0.35, Vector3(0, (h + 0.35) * 0.5, z), TIMBER)
	var ridge := _cyl(0.04, d + 0.1, Vector3(0, h + 0.02, 0), TIMBER)
	ridge.rotation.x = PI * 0.5
	# Pennant on the front pole: your tent's marker (no text).
	var pennant := _prism(Vector3(0.5, 0.32, 0.02), Vector3(0.27, h + 0.18, d * 0.5 + 0.03), TRIM)
	pennant.rotation.z = -PI * 0.5
	for z in [-1.0, 1.0]:
		_rope(Vector3(0, h + 0.3, z * (d * 0.5 + 0.03)), Vector3(0, 0.04, z * (d * 0.5 + 1.3)))
	for side in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			_rope(Vector3(side * w * 0.3, h * 0.45, z * d * 0.35), Vector3(side * (w * 0.5 + 0.8), 0.04, z * d * 0.45))
	# Doormat, a chest-high crate and a small glowing lantern on it by the door.
	_box(Vector3(1.2, 0.02, 0.8), Vector3(0, 0.01, d * 0.5 + 0.55), Color("8a5a2b"))
	_model(PROPS + "Crate_Wooden.gltf", Vector3(1.55, 0, d * 0.5 + 0.35), 0.2, 0.55)
	var glass := _cyl(0.09, 0.2, Vector3(1.55, 0.68, d * 0.5 + 0.35), Color("ffd28a"))
	var gm := glass.material_override as StandardMaterial3D
	gm.emission_enabled = true
	gm.emission = Color("ffb35c")
	gm.emission_energy_multiplier = 1.5
	_cyl(0.11, 0.03, Vector3(1.55, 0.79, d * 0.5 + 0.35), Color("3a2f45"))
	var light := OmniLight3D.new()
	light.light_color = Color("ffc27a")
	light.light_energy = 0.8
	light.omni_range = 4.0
	light.position = Vector3(1.55, 0.9, d * 0.5 + 0.5)
	add_child(light)
	if not Engine.is_editor_hint():
		var body := StaticBody3D.new()
		body.add_to_group(Climber.NO_CLIMB)
		var shape := CollisionShape3D.new()
		var cs := ConvexPolygonShape3D.new()
		cs.points = PackedVector3Array([
			Vector3(-w * 0.5, 0, -d * 0.5), Vector3(w * 0.5, 0, -d * 0.5), Vector3(-w * 0.5, 0, d * 0.5),
			Vector3(w * 0.5, 0, d * 0.5), Vector3(0, h, -d * 0.5), Vector3(0, h, d * 0.5)])
		shape.shape = cs
		body.add_child(shape)
		add_child(body)


# --- Helpers --------------------------------------------------------------------

func _mat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 1.0
	return m


func _box(size: Vector3, pos: Vector3, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	mi.material_override = _mat(col)
	mi.position = pos
	add_child(mi)
	return mi


func _cyl(radius: float, height: float, pos: Vector3, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = 12
	mi.mesh = m
	mi.material_override = _mat(col)
	mi.position = pos
	add_child(mi)
	return mi


func _prism(size: Vector3, pos: Vector3, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := PrismMesh.new()
	m.size = size
	mi.mesh = m
	mi.material_override = _mat(col)
	mi.position = pos
	add_child(mi)
	return mi


func _rope(a: Vector3, b: Vector3) -> void:
	var r := _cyl(0.012, a.distance_to(b), (a + b) * 0.5, CREAM)
	# Point the cylinder's local y along a -> b (local maths: we may not be in the tree yet).
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.99 else Vector3.RIGHT).normalized()
	r.basis = Basis(x, y, x.cross(y))


func _model(path: String, pos: Vector3, rot_y: float, scl: float) -> Node3D:
	var packed := load(path) as PackedScene
	if packed == null:
		return null
	var n := packed.instantiate() as Node3D
	n.position = pos
	n.rotation.y = rot_y
	n.scale = Vector3.ONE * scl
	add_child(n)
	return n
