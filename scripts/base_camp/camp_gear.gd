class_name CampGear
extends RefCounted
## Modern camping gear built from simple shapes: folding tables and chairs,
## coolers, stoves, enamel mugs, lanterns, jugs, duffels and gear bins.
## Every builder returns a Node3D standing on y = 0, front facing +z.
## Used by CampBuilder so Base Camp reads as a climbers' camp, not a medieval market.

const TABLE_H := 0.74
const CHAIR_SEAT := 0.45
const ALU := Color("c9ccd1")
const DARK := Color("2b2f36")
const WHITE := Color("f2f1ec")
const STEEL := Color("8e959e")


## A folding camp table: thin top on aluminium legs. Things go on at TABLE_H.
static func folding_table(length: float, width: float, top_col := WHITE) -> Node3D:
	var p := Node3D.new()
	_box(p, Vector3(length, 0.04, width), Vector3(0, TABLE_H - 0.02, 0), top_col)
	_box(p, Vector3(length - 0.04, 0.06, width - 0.04), Vector3(0, TABLE_H - 0.07, 0), ALU, 0.6)
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			_cyl(p, 0.018, TABLE_H - 0.06, Vector3(x * (length * 0.5 - 0.08), (TABLE_H - 0.06) * 0.5, z * (width * 0.5 - 0.06)), ALU, Vector3.ZERO, 0.6)
		_cyl(p, 0.012, width - 0.12, Vector3(x * (length * 0.5 - 0.08), 0.18, 0), ALU, Vector3(PI * 0.5, 0, 0), 0.6)
	return p


## A folding camp chair: fabric seat and back on a dark frame, with a cup holder.
static func camp_chair(col: Color) -> Node3D:
	var p := Node3D.new()
	var seat := _box(p, Vector3(0.52, 0.05, 0.46), Vector3(0, CHAIR_SEAT, 0.02), col)
	seat.rotation.x = -0.08
	var back := _box(p, Vector3(0.52, 0.55, 0.05), Vector3(0, CHAIR_SEAT + 0.3, -0.22), col)
	back.rotation.x = -0.2
	for x in [-1.0, 1.0]:
		# Crossed legs on each side and an armrest.
		for k in [-1.0, 1.0]:
			_cyl(p, 0.014, 0.62, Vector3(x * 0.28, 0.27, 0.0), DARK, Vector3(k * 0.75, 0, 0))
		_box(p, Vector3(0.07, 0.03, 0.42), Vector3(x * 0.3, CHAIR_SEAT + 0.18, 0.0), col.darkened(0.3))
		_cyl(p, 0.014, 0.2, Vector3(x * 0.3, CHAIR_SEAT + 0.08, 0.18), DARK)
	_cyl(p, 0.045, 0.08, Vector3(0.36, CHAIR_SEAT + 0.18, 0.15), col.darkened(0.3))
	return p


## A hard cooler box: coloured body, white lid, handles at the ends.
static func cooler(col: Color, size := Vector3(0.7, 0.42, 0.42)) -> Node3D:
	var p := Node3D.new()
	_box(p, size - Vector3(0, 0.07, 0), Vector3(0, (size.y - 0.07) * 0.5, 0), col)
	_box(p, Vector3(size.x + 0.02, 0.07, size.z + 0.02), Vector3(0, size.y - 0.035, 0), WHITE)
	_box(p, Vector3(size.x * 0.5, 0.03, 0.04), Vector3(0, size.y - 0.09, size.z * 0.5 + 0.01), WHITE)  # latch strip
	for x in [-1.0, 1.0]:
		_box(p, Vector3(0.04, 0.05, size.z * 0.5), Vector3(x * (size.x * 0.5 + 0.02), size.y * 0.6, 0), DARK)
	return p


## A two-burner camp stove with its lid up as a windshield.
static func camp_stove() -> Node3D:
	var p := Node3D.new()
	var green := Color("3f6b4a")
	_box(p, Vector3(0.56, 0.1, 0.32), Vector3(0, 0.05, 0), green)
	_box(p, Vector3(0.54, 0.012, 0.3), Vector3(0, 0.106, 0), DARK, 0.4)
	var lid := _box(p, Vector3(0.56, 0.3, 0.02), Vector3(0, 0.25, -0.16), green)
	lid.rotation.x = -0.12
	for x in [-1.0, 1.0]:
		_box(p, Vector3(0.02, 0.18, 0.3), Vector3(x * 0.28, 0.18, 0), green)
		_cyl(p, 0.06, 0.02, Vector3(x * 0.13, 0.12, 0.0), STEEL, Vector3.ZERO, 0.7)
	_cyl(p, 0.05, 0.16, Vector3(0.38, 0.08, 0.0), Color("2f62b8"), Vector3.ZERO, 0.3)  # gas canister
	# A kettle on the left burner.
	_cyl(p, 0.07, 0.12, Vector3(-0.13, 0.19, 0.0), STEEL, Vector3.ZERO, 0.7)
	_cyl(p, 0.012, 0.09, Vector3(-0.05, 0.21, 0.0), STEEL, Vector3(0, 0, -1.0), 0.7)
	return p


## An enamel camp mug: coloured outside, white rim, little handle.
static func mug(col: Color) -> Node3D:
	var p := Node3D.new()
	_cyl(p, 0.045, 0.09, Vector3(0, 0.045, 0), col)
	_cyl(p, 0.047, 0.012, Vector3(0, 0.09, 0), WHITE)
	_cyl(p, 0.04, 0.005, Vector3(0, 0.094, 0), Color("4a2a1a"))  # coffee
	_box(p, Vector3(0.012, 0.055, 0.035), Vector3(0.055, 0.05, 0), col)
	return p


## A battery lantern: dark base and cap, glowing body, wire handle.
## light_energy > 0 adds a real light.
static func lantern(light_energy := 0.0) -> Node3D:
	var p := Node3D.new()
	_cyl(p, 0.075, 0.05, Vector3(0, 0.025, 0), DARK)
	_cyl(p, 0.06, 0.16, Vector3(0, 0.13, 0), Color("ffe6a8"), Vector3.ZERO, 0.0, 2.5)
	_cyl(p, 0.07, 0.04, Vector3(0, 0.23, 0), DARK)
	_cyl(p, 0.008, 0.12, Vector3(0, 0.29, 0), DARK, Vector3(0, 0, PI * 0.5))
	if light_energy > 0.0:
		var light := OmniLight3D.new()
		light.position = Vector3(0, 0.15, 0)
		light.light_color = Color("ffd59a")
		light.light_energy = light_energy
		light.omni_range = 5.0
		p.add_child(light)
	return p


## A square water jug with a spout.
static func water_jug(col := Color("3d8fd1")) -> Node3D:
	var p := Node3D.new()
	_box(p, Vector3(0.26, 0.36, 0.22), Vector3(0, 0.18, 0), col)
	_box(p, Vector3(0.18, 0.04, 0.05), Vector3(0, 0.38, -0.05), col.darkened(0.2))  # handle
	_cyl(p, 0.03, 0.06, Vector3(0.07, 0.39, 0.06), WHITE)
	return p


## A soft duffel bag lying on its side.
static func duffel(col: Color) -> Node3D:
	var p := Node3D.new()
	var mi := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.2
	cap.height = 0.8
	mi.mesh = cap
	_place(p, mi, Vector3(0, 0.19, 0), col, Vector3(0, 0, PI * 0.5))
	mi.scale = Vector3(1.0, 1.0, 0.85)
	_box(p, Vector3(0.5, 0.02, 0.06), Vector3(0, 0.39, 0), DARK)  # zip
	for x in [-0.12, 0.12]:
		_box(p, Vector3(0.03, 0.12, 0.03), Vector3(x, 0.42, 0), DARK)  # straps
	return p


## A plastic gear bin with a lid. size.y is its height.
static func gear_bin(col: Color, size := Vector3(0.7, 0.4, 0.45)) -> Node3D:
	var p := Node3D.new()
	_box(p, Vector3(size.x - 0.04, size.y - 0.05, size.z - 0.04), Vector3(0, (size.y - 0.05) * 0.5, 0), col)
	_box(p, Vector3(size.x, 0.05, size.z), Vector3(0, size.y - 0.025, 0), col.darkened(0.35))
	return p


## A steel thermos flask.
static func thermos() -> Node3D:
	var p := Node3D.new()
	_cyl(p, 0.045, 0.28, Vector3(0, 0.14, 0), Color("2f7d6d"), Vector3.ZERO, 0.4)
	_cyl(p, 0.047, 0.06, Vector3(0, 0.31, 0), STEEL, Vector3.ZERO, 0.7)
	return p


## A coil of climbing rope lying flat.
static func rope_coil(col: Color) -> Node3D:
	var p := Node3D.new()
	var mi := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.12
	torus.outer_radius = 0.2
	mi.mesh = torus
	_place(p, mi, Vector3(0, 0.04, 0), col, Vector3.ZERO)
	return p


## A topo map lying open, with a compass on it.
static func map_sheet() -> Node3D:
	var p := Node3D.new()
	_box(p, Vector3(0.5, 0.004, 0.36), Vector3(0, 0.002, 0), Color("e9e2cc"))
	for i in 4:
		_box(p, Vector3(0.36 - i * 0.07, 0.002, 0.012), Vector3(0.02, 0.005, -0.1 + i * 0.06), Color("b08a5a"))
	_cyl(p, 0.04, 0.012, Vector3(0.16, 0.01, 0.1), Color("d9473b"))
	return p


# --- Shape helpers ------------------------------------------------------------

static func _box(p: Node3D, size: Vector3, pos: Vector3, col: Color, metal := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	_place(p, mi, pos, col, Vector3.ZERO, metal)
	return mi


static func _cyl(p: Node3D, radius: float, height: float, pos: Vector3, col: Color, rot := Vector3.ZERO, metal := 0.0, glow := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = 12
	mi.mesh = m
	_place(p, mi, pos, col, rot, metal, glow)
	return mi


static func _place(p: Node3D, mi: MeshInstance3D, pos: Vector3, col: Color, rot: Vector3, metal := 0.0, glow := 0.0) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.metallic = metal
	mat.roughness = 0.45 if metal > 0.0 else 0.85
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = glow
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if pos.y < 0.02 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	p.add_child(mi)
