@tool
class_name CampBuilder
extends Node3D
## Builds the Base Camp village in code: plaza and campfire, the Gear Loft,
## the route board, Lucky Ray's dice stall, tents, prayer flags, the Camp
## Boulder, the shuttle van and its road, and a ring of big boulders.
## The NPCs are nodes in base_camp.tscn so they can be moved in the editor.
## About 90 m across: roomy for 20 climbers at once.

const KIT := "res://assets/nature/stylized_nature_megakit/"
const ROCKS: Array[String] = ["Rock_Medium_1", "Rock_Medium_2", "Rock_Medium_3"]

## Where things are. base_camp.gd reads these too.
const BOULDER_POS := Vector3(0, 0, -24)
const BOULDER_SIZE := Vector3(8, 4, 5)
const VAN_POS := Vector3(21, 0, 15)
const PLAZA_RADIUS := 15.0
const RING_RADIUS := 44.0

const TIMBER := Color("a8714a")
const TIMBER_DARK := Color("7a4e34")
const CANVAS := Color("f08a3c")
const CREAM := Color("f3e9dc")
const TEAL := Color("4fb2a8")
const CORAL := Color("e4572e")
const LAVENDER := Color("a98bc9")
const PEACH := Color("f2b48c")
const YELLOW := Color("f2c14e")

@export var seed_value: int = 11:
	set(value):
		seed_value = value
		if is_inside_tree():
			_build()


func _ready() -> void:
	_build()


func _build() -> void:
	for child in get_children():
		child.queue_free()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	_environment()
	_plaza()
	_campfire()
	_gear_loft(Vector3(-16, 0, -3))
	_route_board(Vector3(-4, 0, -10.5))
	_dice_stall(Vector3(16, 0, -3))
	_camp_boulder()
	_van_and_road()
	_tents(rng)
	_flags()
	_ring(rng)
	_greenery(rng)


# --- Pieces -------------------------------------------------------------------

func _plaza() -> void:
	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = PLAZA_RADIUS
	cyl.bottom_radius = PLAZA_RADIUS
	cyl.height = 0.02
	cyl.radial_segments = 48
	disc.mesh = cyl
	disc.position = Vector3(0, 0.01, 0)
	disc.material_override = _mat(Color("b07655"))
	add_child(disc)
	# Paths of flat stones out to the boulder and the van.
	for i in 7:
		_prop("RockPath_Round_Wide", Vector3(0.4 * sin(i), 0.02, -PLAZA_RADIUS - 0.5 - i * 1.0), i * 1.3, Vector3.ONE * 0.9, "")
	for i in 5:
		_prop("RockPath_Round_Thin", Vector3(PLAZA_RADIUS * 0.7 + i * 1.1, 0.02, PLAZA_RADIUS * 0.7 + i * 0.6), i * 0.9, Vector3.ONE * 0.9, "")


func _campfire() -> void:
	for i in 9:
		var a := TAU * i / 9.0
		_prop("Pebble_Round_%d" % (1 + i % 3), Vector3(sin(a), 0, cos(a)) * 1.1, a, Vector3.ONE * 0.7, "")
	for i in 3:
		var log := _box(Vector3(1.4, 0.18, 0.18), Vector3(0, 0.12, 0), TIMBER_DARK)
		log.rotation.y = i * PI / 3.0
	# Log benches round the fire.
	for i in 5:
		var a := TAU * i / 5.0 + 0.3
		var bench := _box(Vector3(2.2, 0.45, 0.5), Vector3(sin(a), 0, cos(a)) * 3.4 + Vector3(0, 0.22, 0), TIMBER, true)
		bench.rotation.y = a + PI * 0.5
		if bench.has_meta("body"):
			(bench.get_meta("body") as Node3D).rotation.y = bench.rotation.y
	var light := OmniLight3D.new()
	light.position = Vector3(0, 1.0, 0)
	light.light_color = Color("ff9a4a")
	light.light_energy = 2.2
	light.omni_range = 9.0
	add_child(light)
	var fire := CPUParticles3D.new()
	fire.position = Vector3(0, 0.25, 0)
	fire.amount = 40
	fire.lifetime = 0.9
	fire.direction = Vector3.UP
	fire.spread = 12.0
	fire.gravity = Vector3(0, 1.5, 0)
	fire.initial_velocity_min = 0.4
	fire.initial_velocity_max = 0.9
	fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fire.emission_sphere_radius = 0.3
	fire.scale_amount_min = 0.6
	fire.scale_amount_max = 1.4
	var ramp := Gradient.new()
	ramp.set_color(0, Color("ffd36a"))
	ramp.set_color(1, Color(0.9, 0.25, 0.1, 0.0))
	fire.color_ramp = ramp
	var flame := SphereMesh.new()
	flame.radius = 0.14
	flame.height = 0.28
	fire.mesh = flame
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.vertex_color_use_as_albedo = true
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fire.material_override = fm
	add_child(fire)


## A timber hut with an orange awning and a counter, open towards the plaza (+x).
func _gear_loft(at: Vector3) -> void:
	_box(Vector3(5, 3.2, 6), at + Vector3(-1.5, 1.6, 0), TIMBER, true)
	_roof(Vector3(5.8, 1.6, 6.8), at + Vector3(-1.5, 4.0, 0), CORAL)
	var awning := _box(Vector3(2.6, 0.08, 6.2), at + Vector3(2.1, 2.9, 0), CANVAS)
	awning.rotation.z = -0.25
	for z in [-2.9, 2.9]:
		_box(Vector3(0.14, 2.6, 0.14), at + Vector3(3.2, 1.3, z), TIMBER_DARK, true)
	_box(Vector3(0.8, 1.05, 4.5), at + Vector3(2.4, 0.52, 0), TIMBER_DARK, true)
	# Gear on the counter: rope coils and chalk bags.
	for i in 3:
		var coil := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.12
		torus.outer_radius = 0.24
		coil.mesh = torus
		coil.position = at + Vector3(2.4, 1.1, -1.4 + i * 0.5)
		coil.material_override = _mat([TEAL, YELLOW, LAVENDER][i])
		add_child(coil)
	for i in 2:
		_box(Vector3(0.22, 0.26, 0.22), at + Vector3(2.4, 1.18, 0.8 + i * 0.5), CREAM)
	for i in 4:
		_box(Vector3(0.7, 0.7, 0.7), at + Vector3(1.0 + (i % 2) * 0.8, 0.35 + (i / 2) * 0.7, 3.6 + (i % 2) * 0.3), Color("c58b5a"), i < 2)
	_sign("JUNIPER'S GEAR LOFT", at + Vector3(1.1, 3.75, 0), PI * 0.5, 64)
	_lamp(at + Vector3(3.0, 2.4, 0))


func _route_board(at: Vector3) -> void:
	for x in [-1.6, 1.6]:
		_box(Vector3(0.18, 3.0, 0.18), at + Vector3(x, 1.5, 0), TIMBER_DARK, true)
	_box(Vector3(3.4, 2.0, 0.12), at + Vector3(0, 1.8, 0), TIMBER)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 9:
		var note := _box(Vector3(0.5, 0.6, 0.02), at + Vector3(-1.2 + (i % 5) * 0.6, 2.3 - (i / 5) * 0.8, 0.08), [CREAM, PEACH, YELLOW][i % 3])
		note.rotation.z = rng.randf_range(-0.15, 0.15)
	_box(Vector3(3.8, 0.12, 0.5), at + Vector3(0, 3.0, 0.05), CORAL)
	_sign("ROUTE BOARD", at + Vector3(0, 3.35, 0.1), 0.0, 56)
	_lamp(at + Vector3(0, 3.2, 0.6))


## Striped canopy, a table with dice, and lanterns. Open towards the plaza (-x).
func _dice_stall(at: Vector3) -> void:
	for x in [-1.8, 1.8]:
		for z in [-2.0, 2.0]:
			_box(Vector3(0.14, 2.7, 0.14), at + Vector3(x, 1.35, z), TIMBER_DARK, true)
	for i in 6:
		_box(Vector3(4.0, 0.1, 0.72), at + Vector3(0, 2.75, -1.8 + i * 0.72), TEAL if i % 2 == 0 else CREAM)
	_box(Vector3(1.0, 0.9, 2.6), at + Vector3(-0.6, 0.45, 0), Color("6b4a8a"), true)
	for i in 2:
		var die := _box(Vector3(0.16, 0.16, 0.16), at + Vector3(-0.6, 0.98, -0.2 + i * 0.35), Color.WHITE)
		die.rotation = Vector3(0.3 * i, 0.7 + i, 0.2)
	_sign("LUCKY RAY'S DICE", at + Vector3(-1.9, 3.15, 0), -PI * 0.5, 56)
	_lamp(at + Vector3(-1.6, 2.3, 1.6))
	_lamp(at + Vector3(-1.6, 2.3, -1.6))


## A practice block to climb in camp: bare rock, about 4 m.
func _camp_boulder() -> void:
	var rock := _box(BOULDER_SIZE, BOULDER_POS + Vector3(0, BOULDER_SIZE.y * 0.5, 0), PEACH, true)
	rock.material_override = _rock_material(Color("ffc9a0"), 0.25)
	for side in [-1.0, 1.0]:
		_prop(ROCKS[0 if side < 0 else 2], BOULDER_POS + Vector3(side * (BOULDER_SIZE.x * 0.5 + 1.2), 0, -0.5), side, Vector3.ONE * 1.8, "hull")
	# Crash pads in front (flat, no collision).
	for i in 3:
		_box(Vector3(1.8, 0.12, 1.3), BOULDER_POS + Vector3(-2.2 + i * 2.2, 0.06, BOULDER_SIZE.z * 0.5 + 0.9), [TEAL, CORAL, LAVENDER][i])
	_sign("CAMP BOULDER  V0", BOULDER_POS + Vector3(0, 0.9, BOULDER_SIZE.z * 0.5 + 0.03), 0.0, 64)


func _van_and_road() -> void:
	var road := _box(Vector3(46, 0.02, 5), Vector3(VAN_POS.x + 20, 0.015, VAN_POS.z), Color("b98a63"))
	road.material_override.roughness = 1.0
	var v := VAN_POS
	_box(Vector3(5.0, 1.7, 2.2), v + Vector3(0, 1.3, 0), CREAM, true)  # body
	_box(Vector3(5.02, 0.35, 2.22), v + Vector3(0, 1.0, 0), CORAL)  # stripe
	_box(Vector3(1.2, 0.6, 2.0), v + Vector3(2.0, 1.85, 0), Color("2f3550"))  # windscreen
	for i in 3:
		_box(Vector3(0.8, 0.5, 2.24), v + Vector3(-1.6 + i * 1.1, 1.75, 0), Color("2f3550"))  # side windows
	for x in [-1.6, 1.6]:
		for z in [-1.05, 1.05]:
			var wheel := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.42
			cyl.bottom_radius = 0.42
			cyl.height = 0.3
			wheel.mesh = cyl
			wheel.rotation.x = PI * 0.5
			wheel.position = v + Vector3(x, 0.42, z)
			wheel.material_override = _mat(Color("2a2a30"))
			add_child(wheel)
	_box(Vector3(3.6, 0.08, 1.8), v + Vector3(-0.4, 2.25, 0), TIMBER_DARK)  # roof rack
	_box(Vector3(1.4, 0.4, 0.9), v + Vector3(-1.0, 2.5, 0.2), TEAL)  # dry bag
	_box(Vector3(0.9, 0.3, 0.7), v + Vector3(0.4, 2.45, -0.3), YELLOW)
	_sign("CANYON SHUTTLE", v + Vector3(0, 3.2, 0), 0.0, 64)
	# A gate where the road leaves camp, so you go by van.
	for z in [-2.8, 2.8]:
		_box(Vector3(0.3, 1.4, 0.3), Vector3(RING_RADIUS - 2, 0.7, VAN_POS.z + z), TIMBER_DARK, true)
	_box(Vector3(0.25, 0.25, 6.0), Vector3(RING_RADIUS - 2, 1.2, VAN_POS.z), CORAL)
	var wall := _box(Vector3(0.5, 4.0, 12.0), Vector3(RING_RADIUS - 2, 2.0, VAN_POS.z), CORAL, true)
	wall.visible = false
	if wall.has_meta("body"):
		(wall.get_meta("body") as Node).add_to_group(Climber.NO_CLIMB)


func _tents(rng: RandomNumberGenerator) -> void:
	var spots := [
		Vector3(-24, 0, 8), Vector3(-27, 0, 14), Vector3(-21, 0, 18), Vector3(-30, 0, 2),
		Vector3(-28, 0, -10), Vector3(-22, 0, -18), Vector3(-14, 0, -24), Vector3(12, 0, -24),
		Vector3(20, 0, -18), Vector3(27, 0, -10), Vector3(29, 0, 2), Vector3(-8, 0, 26),
		Vector3(2, 0, 30), Vector3(10, 0, 27),
	]
	var cols := [TEAL, CANVAS, CORAL, LAVENDER, YELLOW, PEACH]
	for i in spots.size():
		var p: Vector3 = spots[i]
		var face := atan2(-p.x, -p.z)  # door towards the fire
		_tent(p, face + rng.randf_range(-0.3, 0.3), cols[i % cols.size()])


func _tent(at: Vector3, rot_y: float, col: Color) -> void:
	var tent := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(2.6, 1.7, 3.2)
	tent.mesh = prism
	tent.position = at + Vector3(0, 0.85, 0)
	tent.rotation.y = rot_y
	tent.material_override = _mat(col)
	add_child(tent)
	var door := _box(Vector3(0.7, 0.9, 0.02), at + Vector3(0, 0.45, 0).rotated(Vector3.UP, rot_y) + Vector3(0, 0, 1.61).rotated(Vector3.UP, rot_y), Color("3a2f45"))
	door.rotation.y = rot_y
	if not Engine.is_editor_hint():
		var body := StaticBody3D.new()
		body.add_to_group(Climber.NO_CLIMB)
		var shape := CollisionShape3D.new()
		var cs := ConvexPolygonShape3D.new()
		cs.points = prism.get_faces()
		shape.shape = cs
		body.add_child(shape)
		body.position = tent.position
		body.rotation.y = rot_y
		add_child(body)


## Strings of little coloured flags over the plaza.
func _flags() -> void:
	var poles := [Vector3(-11, 0, -9), Vector3(11, 0, -9), Vector3(11, 0, 9), Vector3(-11, 0, 9)]
	for p: Vector3 in poles:
		_box(Vector3(0.16, 5.2, 0.16), p + Vector3(0, 2.6, 0), TIMBER_DARK, true)
	var cols := [TEAL, YELLOW, CORAL, CREAM, LAVENDER]
	for i in poles.size():
		var a: Vector3 = poles[i] + Vector3(0, 5.0, 0)
		var b: Vector3 = poles[(i + 1) % poles.size()] + Vector3(0, 5.0, 0)
		var n := 18
		for k in n:
			var t := (k + 0.5) / n
			var pos := a.lerp(b, t) + Vector3(0, -1.2 * 4.0 * t * (1.0 - t), 0)
			var flag := _box(Vector3(0.45, 0.5, 0.02), pos + Vector3(0, -0.25, 0), cols[k % cols.size()])
			flag.look_at_from_position(flag.position, flag.position + (b - a).cross(Vector3.UP), Vector3.UP)
			flag.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED


## Big boulders round the edge of camp. You can't climb out over them.
func _ring(rng: RandomNumberGenerator) -> void:
	var n := 46
	for i in n:
		var a := TAU * i / n
		var dir := Vector3(sin(a), 0, cos(a))
		var road_gap := absf(dir.z * RING_RADIUS - VAN_POS.z) < 5.0 and dir.x > 0.8
		if road_gap:
			continue
		var sc := rng.randf_range(4.0, 7.5)
		var r := RING_RADIUS + sc * 1.2 + rng.randf_range(0.0, 4.0)
		var body := _prop(ROCKS[rng.randi() % ROCKS.size()], dir * r + Vector3(0, -0.5, 0), rng.randf_range(0, TAU),
			Vector3(sc, sc * rng.randf_range(1.0, 1.6), sc), "hull")
		if body != null and body.has_meta("body"):
			(body.get_meta("body") as Node).add_to_group(Climber.NO_CLIMB)
	# Invisible fence just inside the rocks, in case of gaps.
	if not Engine.is_editor_hint():
		var fence := StaticBody3D.new()
		fence.add_to_group(Climber.NO_CLIMB)
		for i in 64:
			var a := TAU * i / 64.0
			var shape := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = Vector3(5.0, 30.0, 1.0)
			shape.shape = bs
			shape.position = Vector3(sin(a), 0, cos(a)) * (RING_RADIUS + 3.0) + Vector3(0, 15, 0)
			shape.rotation.y = a
			fence.add_child(shape)
		add_child(fence)


func _greenery(rng: RandomNumberGenerator) -> void:
	var placed := 0
	var tries := 0
	while placed < 70 and tries < 700:
		tries += 1
		var a := rng.randf_range(0, TAU)
		var r := rng.randf_range(PLAZA_RADIUS + 3.0, RING_RADIUS - 1.0)
		var p := Vector3(sin(a), 0, cos(a)) * r
		if _blocked(p):
			continue
		var big := placed < 10
		var model: String = ["TwistedTree_1", "TwistedTree_3", "DeadTree_1", "DeadTree_2"][placed % 4] if big \
			else ["Bush_Common", "Grass_Wispy_Tall", "Grass_Wispy_Short", "Plant_1", "Plant_7"][placed % 5]
		var sc := rng.randf_range(0.4, 0.6) if big else rng.randf_range(0.8, 1.4)
		if big and r < 30.0:
			continue
		_prop(model, p, rng.randf_range(0, TAU), Vector3.ONE * sc, "trunk" if big else "")
		placed += 1


## Keeps scattered plants off tents, buildings, the boulder and the road.
func _blocked(p: Vector3) -> bool:
	if p.x > 10.0 and absf(p.z - VAN_POS.z) < 5.0:
		return true
	if absf(p.x) < 9.0 and p.z < -18.0:
		return true
	if absf(p.x) > 12.0 and absf(p.x) < 21.0 and absf(p.z + 3.0) < 6.0:
		return true
	return false


func _environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("7fa6d6")
	sky_mat.sky_horizon_color = Color("f6c79a")
	sky_mat.ground_horizon_color = Color("e0a070")
	sky_mat.ground_bottom_color = Color("a0603a")
	sky_mat.sun_angle_max = 20.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.8
	env.fog_enabled = true
	env.fog_light_color = Color("f2c9a0")
	env.fog_density = 0.005
	env.fog_aerial_perspective = 0.4
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("ffe2b8")
	sun.light_energy = 0.7
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	sun.rotation_degrees = Vector3(-38, 40, 0)
	add_child(sun)


# --- Helpers --------------------------------------------------------------------

func _sign(text: String, pos: Vector3, rot_y: float, font_size: int) -> void:
	var l := Label3D.new()
	l.text = text
	l.position = pos
	l.rotation.y = rot_y
	l.font_size = font_size
	l.pixel_size = 0.01
	l.outline_size = 14
	l.modulate = CREAM
	l.outline_modulate = Color("3a2030")
	add_child(l)


func _lamp(pos: Vector3) -> void:
	var bulb := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.12
	s.height = 0.24
	bulb.mesh = s
	var m := StandardMaterial3D.new()
	m.albedo_color = YELLOW
	m.emission_enabled = true
	m.emission = Color("ffcf70")
	m.emission_energy_multiplier = 2.0
	bulb.material_override = m
	bulb.position = pos
	add_child(bulb)
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = Color("ffc070")
	light.light_energy = 0.8
	light.omni_range = 5.0
	add_child(light)


func _roof(size: Vector3, pos: Vector3, col: Color) -> void:
	var roof := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(size.z, size.y, size.x)
	roof.mesh = prism
	roof.rotation.y = PI * 0.5
	roof.position = pos
	roof.material_override = _mat(col)
	add_child(roof)


## Places a MegaKit model. collide: "hull", "trunk" or "". The physics body,
## if any, is kept in the node's "body" meta.
func _prop(model: String, pos: Vector3, rot_y: float, scl: Vector3, collide: String) -> Node3D:
	var packed := load(KIT + model + ".gltf") as PackedScene
	if packed == null:
		return null
	var node := packed.instantiate() as Node3D
	node.position = pos
	node.rotation.y = rot_y
	node.scale = scl
	add_child(node)
	if collide != "" and not Engine.is_editor_hint():
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		if collide == "hull":
			var points := PackedVector3Array()
			var to_model := node.global_transform.affine_inverse()
			for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
				var xf := to_model * mi.global_transform
				for p in mi.mesh.create_convex_shape().points:
					points.append((xf * p) * scl)
			var hull := ConvexPolygonShape3D.new()
			hull.points = points
			shape.shape = hull
		else:
			var cs := CylinderShape3D.new()
			cs.radius = 0.6 * scl.x
			cs.height = 4.0 * scl.y
			shape.shape = cs
			shape.position = Vector3(0, 2.0 * scl.y, 0)
			body.add_to_group(Climber.NO_CLIMB)
		body.add_child(shape)
		body.position = pos
		body.rotation.y = rot_y
		add_child(body)
		node.set_meta("body", body)
	return node


func _box(size: Vector3, pos: Vector3, col: Color, solid := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	mi.material_override = _mat(col)
	mi.position = pos
	add_child(mi)
	if solid and not Engine.is_editor_hint():
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		shape.shape = bs
		body.add_child(shape)
		body.position = pos
		add_child(body)
		mi.set_meta("body", body)
	return mi


func _mat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 1.0
	return m


func _rock_material(tint: Color, uv_scale: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(KIT + "Rocks_Desert_Diffuse.png")
	mat.albedo_color = tint
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3.ONE * uv_scale
	mat.roughness = 1.0
	return mat
