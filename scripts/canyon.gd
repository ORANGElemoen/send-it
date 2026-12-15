@tool
class_name Canyon
extends Node3D
## Builds the placeholder world in code: a warm sandstone wall, distant canyon
## mesas, sky, sun and haze. Swap pieces for free assets later.

@export var wall_height: float = 13.0:
	set(value):
		wall_height = value
		if is_inside_tree():
			_build()
@export var wall_width: float = 6.0:
	set(value):
		wall_width = value
		if is_inside_tree():
			_build()
@export var seed_value: int = 7:
	set(value):
		seed_value = value
		if is_inside_tree():
			_build()

const KIT := "res://assets/nature/stylized_nature_megakit/"
const ROCKS: Array[String] = ["Rock_Medium_1", "Rock_Medium_2", "Rock_Medium_3"]
const PEBBLES: Array[String] = ["Pebble_Round_1", "Pebble_Round_2", "Pebble_Round_3", "Pebble_Square_1", "Pebble_Square_2", "Pebble_Square_3"]
const ROCK := [Color("d9844a"), Color("cf6f45"), Color("e8946a"), Color("c25b3c"), Color("e5a07a")]


func _ready() -> void:
	_build()


func _build() -> void:
	for child in get_children():
		child.queue_free()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value

	_environment()

	# Main wall slab; its front face is the climbing plane z = 0. Textured with
	# the MegaKit desert rock texture (triplanar, so no UVs needed).
	var slab := _box(Vector3(wall_width + 4.0, wall_height + 2.0, 3.0), Vector3(0, wall_height * 0.5, -1.5), ROCK[0], true)
	slab.material_override = _rock_material(Color("ffc9a0"), 0.18)
	# Summit cap and a flat top to stand on.
	_box(Vector3(wall_width + 4.0, 0.6, 4.0), Vector3(0, wall_height + 0.3, -1.0), ROCK[3]).material_override = _rock_material(Color("f5b98a"), 0.5)

	# Boulders stacked along both sides of the wall, framing the route.
	for i in 26:
		var side := -1.0 if i % 2 == 0 else 1.0
		var sc := rng.randf_range(1.0, 2.4)
		var x := side * (wall_width * 0.5 + 0.4 + sc * 1.3 + rng.randf_range(0.0, 1.5))
		var y := rng.randf_range(-0.5, wall_height + 0.5)
		var z := rng.randf_range(-1.2, 0.2)
		_prop(_pick(rng, ROCKS), Vector3(x, y, z), rng.randf_range(0, TAU), Vector3.ONE * sc, "rock" if y < 4.0 else "")

	# Canyon side walls: big boulders forming a corridor in front of the wall.
	for i in 40:
		var side := -1.0 if i % 2 == 0 else 1.0
		var sc := rng.randf_range(4.0, 9.0)
		# Rock_Medium is about 3.2 m across, so keep its inner edge 10 m+ from the wall.
		var x := side * (10.0 + sc * 1.6 + rng.randf_range(0.0, 8.0))
		var z := rng.randf_range(-15.0, 45.0)
		_prop(_pick(rng, ROCKS), Vector3(x, -1.0, z), rng.randf_range(0, TAU),
			Vector3(sc, sc * rng.randf_range(1.0, 2.2), sc), "rock")

	# Distant mesas: tall stretched boulders far away.
	# Kept behind the wall and far out to the sides so they never block the play area.
	for i in 24:
		var sc := rng.randf_range(8.0, 18.0)
		var pos := Vector3(rng.randf_range(-140.0, 140.0), -3.0, rng.randf_range(-140.0, 60.0))
		if absf(pos.x) < 45.0 + sc * 1.7 and pos.z > -25.0 - sc * 1.7:
			pos.z = -40.0 - sc * 1.7 - rng.randf_range(0.0, 60.0)
		_prop(_pick(rng, ROCKS), pos, rng.randf_range(0, TAU),
			Vector3(sc, sc * rng.randf_range(1.2, 2.5), sc), "")

	# Floor dressing. Keep the wall base and the walk from the start clear.
	_scatter(rng, PEBBLES, 70, 0.8, 1.6, "")
	_scatter(rng, ["Grass_Wispy_Short", "Grass_Wispy_Tall"], 90, 0.6, 1.2, "")
	_scatter(rng, ["Plant_1", "Plant_7", "Plant_1_Big"], 30, 0.6, 1.0, "")
	_scatter(rng, ["Bush_Common"], 14, 0.6, 1.0, "")
	_scatter(rng, ["DeadTree_1", "DeadTree_2", "DeadTree_3"], 7, 0.5, 0.8, "trunk")
	_scatter(rng, ["TwistedTree_1", "TwistedTree_3"], 3, 0.4, 0.55, "trunk")
	# A path of flat stones from the start to the foot of the wall.
	for i in 6:
		_prop(_pick(rng, ["RockPath_Round_Wide", "RockPath_Round_Thin"]),
			Vector3(-1.2 + i * 0.25 + rng.randf_range(-0.2, 0.2), 0.0, 5.5 - i * 1.0), rng.randf_range(0, TAU), Vector3.ONE * 0.8, "")

	# Canyon floor.
	_box(Vector3(400, 1, 400), Vector3(0, -2.5, 0), Color("b8754a"), true)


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
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.85
	env.fog_enabled = true
	env.fog_light_color = Color("f2c9a0")
	env.fog_density = 0.006
	env.fog_aerial_perspective = 0.4
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("ffe2b8")
	sun.light_energy = 0.7
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-35, 55, 0)
	add_child(sun)


## Places a MegaKit model. collide: "rock" (box), "trunk" (thin cylinder) or "".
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
		if collide == "rock":
			var bs := BoxShape3D.new()
			bs.size = Vector3(2.4, 1.8, 2.4) * scl
			shape.shape = bs
			shape.position = Vector3(0, 0.9 * scl.y, 0)
		else:
			var cs := CylinderShape3D.new()
			cs.radius = 0.6 * scl.x
			cs.height = 4.0 * scl.y
			shape.shape = cs
			shape.position = Vector3(0, 2.0 * scl.y, 0)
		body.add_child(shape)
		body.position = pos
		body.rotation.y = rot_y
		add_child(body)
	return node


func _scatter(rng: RandomNumberGenerator, models: Array, count: int, min_s: float, max_s: float, collide: String) -> void:
	var placed := 0
	var tries := 0
	while placed < count and tries < count * 10:
		tries += 1
		var pos := Vector3(rng.randf_range(-15.0, 15.0), 0.0, rng.randf_range(1.0, 40.0))
		if absf(pos.x) < wall_width * 0.5 + 1.5 and pos.z < 4.0:
			continue  # foot of the wall
		if absf(pos.x) < 6.0 and pos.z < 14.0:
			continue  # start spot and the camera's view of the wall
		if collide == "trunk" and pos.z < 12.0:
			continue  # big trees further out
		var sc := rng.randf_range(min_s, max_s)
		_prop(models[rng.randi() % models.size()], pos, rng.randf_range(0, TAU), Vector3.ONE * sc, collide)
		placed += 1


func _pick(rng: RandomNumberGenerator, list: Array) -> String:
	return list[rng.randi() % list.size()]


func _rock_material(tint: Color, uv_scale: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(KIT + "Rocks_Desert_Diffuse.png")
	mat.albedo_color = tint
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3.ONE * uv_scale
	mat.roughness = 1.0
	return mat


func _box(size: Vector3, pos: Vector3, col: Color, solid := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 1.0
	mi.material_override = mat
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
