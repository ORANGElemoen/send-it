class_name LootModel
extends RefCounted
## The 3D model for each item lying around in the world. Coins, rope, bottle and
## pouch come from the CC0 packs; things no pack has are built from simple shapes.
## Every model is centred on its origin and about SIZE metres across.

const SIZE := 0.34
const PROPS := "res://assets/props/fantasy_props_megakit/"
## Items with a ready-made model.
const MODELS: Dictionary[StringName, String] = {
	&"bolts": "res://assets/third_party/kaykit_dungeon_remastered/coin_stack_small.glb",
	&"rope": PROPS + "Rope_1.gltf",
	&"water": PROPS + "Bottle_1.gltf",
	&"chalk": PROPS + "Pouch_Large.gltf",
}

const WHITE := Color("f7f2e8")
const RED := Color("d8412f")
const DARK := Color("2b2d42")
const STEEL := Color("aeb8c2")
const GOLD := Color("f2c14e")


static func build(id: StringName) -> Node3D:
	var root := Node3D.new()
	var body := Node3D.new()
	root.add_child(body)
	if MODELS.has(id):
		body.add_child((load(MODELS[id]) as PackedScene).instantiate())
	else:
		match id:
			&"ice_axe", &"climbing_axe":
				body.add_child(IceAxeModel.new())
				body.position.y = -0.16
				body.rotation.z = 0.6
				body.scale = Vector3.ONE * 0.8
				return root  # builds itself once it's in the tree, so it can't be measured here
			&"bandage": _bandage(body)
			&"first_aid": _first_aid(body)
			&"energy_bar": _energy_bars(body)
			&"lost_camera": _camera(body)
			&"old_watch": _watch(body)
			&"geode": _geode(body)
			&"pitons": _pitons(body)
			_: body.add_child((load(PROPS + "Bag.gltf") as PackedScene).instantiate())
	_fit(body)
	return root


## Scales and centres whatever is in body.
static func _fit(body: Node3D) -> void:
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		var xf := Transform3D.IDENTITY
		var n: Node = mi
		while n != body:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		var b := xf * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first:
		return
	var s := SIZE / maxf(box.get_longest_axis_size(), 0.001)
	body.scale = Vector3.ONE * s
	body.position = -box.get_center() * s


# --- Built from shapes -------------------------------------------------------

static func _bandage(p: Node3D) -> void:
	_cyl(p, 0.12, 0.13, Vector3.ZERO, WHITE, Vector3(90, 0, 0))
	_cyl(p, 0.085, 0.134, Vector3.ZERO, Color("e3d9c6"), Vector3(90, 0, 0))
	_cyl(p, 0.035, 0.138, Vector3.ZERO, Color("a08c74"), Vector3(90, 0, 0))
	_box(p, Vector3(0.15, 0.012, 0.13), Vector3(0.07, -0.114, 0), WHITE)  # loose end


static func _first_aid(p: Node3D) -> void:
	_box(p, Vector3(0.36, 0.25, 0.13), Vector3.ZERO, RED)
	_box(p, Vector3(0.365, 0.012, 0.135), Vector3(0, 0.04, 0), Color("8f2419"))  # lid seam
	for side in [-1.0, 1.0]:
		_box(p, Vector3(0.14, 0.045, 0.01), Vector3(0, -0.04, 0.068 * side), WHITE)
		_box(p, Vector3(0.045, 0.14, 0.01), Vector3(0, -0.04, 0.068 * side), WHITE)
		_box(p, Vector3(0.02, 0.05, 0.025), Vector3(0.06 * side, 0.145, 0), DARK)
	_box(p, Vector3(0.14, 0.02, 0.025), Vector3(0, 0.17, 0), DARK)


static func _energy_bars(p: Node3D) -> void:
	for i in 2:
		var bar := Node3D.new()
		bar.position = Vector3(0.02 * i, 0.06 * i, -0.02 * i)
		bar.rotation_degrees = Vector3(0, 0, 14 - 22 * i)
		p.add_child(bar)
		var col := Color("e4572e") if i == 0 else Color("2fb89a")
		_box(bar, Vector3(0.3, 0.09, 0.045), Vector3.ZERO, col)
		_box(bar, Vector3(0.17, 0.093, 0.048), Vector3.ZERO, GOLD)
		for side in [-1.0, 1.0]:
			_box(bar, Vector3(0.035, 0.105, 0.012), Vector3(0.165 * side, 0, 0), STEEL)


static func _camera(p: Node3D) -> void:
	_box(p, Vector3(0.32, 0.17, 0.1), Vector3.ZERO, DARK)
	_box(p, Vector3(0.324, 0.05, 0.104), Vector3(0, 0.075, 0), STEEL)
	_box(p, Vector3(0.1, 0.05, 0.09), Vector3(0, 0.12, 0), STEEL)
	_cyl(p, 0.075, 0.08, Vector3(0, -0.01, 0.08), Color("3d4058"), Vector3(90, 0, 0))
	_cyl(p, 0.08, 0.02, Vector3(0, -0.01, 0.115), STEEL, Vector3(90, 0, 0))
	_cyl(p, 0.055, 0.006, Vector3(0, -0.01, 0.126), Color("5fb4d9"), Vector3(90, 0, 0))
	_cyl(p, 0.02, 0.025, Vector3(0.11, 0.11, 0), RED)
	_box(p, Vector3(0.045, 0.03, 0.01), Vector3(0.12, 0.07, 0.052), GOLD)


static func _watch(p: Node3D) -> void:
	_cyl(p, 0.13, 0.04, Vector3.ZERO, GOLD, Vector3(90, 0, 0), 0.6)
	_cyl(p, 0.108, 0.044, Vector3.ZERO, WHITE, Vector3(90, 0, 0))
	_box(p, Vector3(0.012, 0.075, 0.006), Vector3(0, 0.032, 0.024), DARK)
	_box(p, Vector3(0.055, 0.012, 0.006), Vector3(0.024, 0, 0.024), DARK)
	_cyl(p, 0.018, 0.035, Vector3(0, 0.145, 0), GOLD, Vector3.ZERO, 0.6)
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.026
	t.outer_radius = 0.038
	ring.mesh = t
	_place(p, ring, Vector3(0, 0.19, 0), GOLD, Vector3(90, 0, 0), 0.6)


static func _geode(p: Node3D) -> void:
	# Half a rough stone, cut face towards the viewer, with crystals inside.
	var shell := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.16
	s.height = 0.16
	s.is_hemisphere = true
	s.radial_segments = 9
	s.rings = 4
	shell.mesh = s
	_place(p, shell, Vector3.ZERO, Color("8a7565"), Vector3(-90, 0, 0))
	_cyl(p, 0.16, 0.012, Vector3(0, 0, 0.004), Color("e9dcf5"), Vector3(90, 0, 0))
	_cyl(p, 0.13, 0.014, Vector3(0, 0, 0.006), Color("6a3fb0"), Vector3(90, 0, 0))
	for i in 9:
		var a := i * 2.4
		var r := 0.03 * sqrt(float(i)) + 0.005
		var m := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = 0.026
		c.height = 0.1 - i * 0.005
		c.radial_segments = 6
		m.mesh = c
		var col := Color("b98cff") if i % 2 == 0 else Color("8a5be0")
		_place(p, m, Vector3(cos(a) * r, sin(a) * r, 0.05), col, Vector3(90 - sin(a) * 18, cos(a) * 18, 0), 0.2, 0.5)


static func _pitons(p: Node3D) -> void:
	for i in 3:
		var one := Node3D.new()
		one.rotation_degrees = Vector3(0, 0, -20 + 20 * i)
		one.position.z = 0.02 * i
		p.add_child(one)
		_box(one, Vector3(0.03, 0.26, 0.012), Vector3.ZERO, STEEL)
		_box(one, Vector3(0.075, 0.05, 0.016), Vector3(0.015, 0.14, 0), Color("6c7a89"))


static func _box(p: Node3D, size: Vector3, pos: Vector3, col: Color) -> void:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	_place(p, mi, pos, col, Vector3.ZERO)


static func _cyl(p: Node3D, radius: float, height: float, pos: Vector3, col: Color, rot := Vector3.ZERO, metal := 0.0) -> void:
	var mi := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = 24
	mi.mesh = m
	_place(p, mi, pos, col, rot, metal)


static func _place(p: Node3D, mi: MeshInstance3D, pos: Vector3, col: Color, rot: Vector3, metal := 0.0, glow := 0.0) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.metallic = metal
	mat.roughness = 0.8 - metal * 0.5
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = glow
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	p.add_child(mi)
