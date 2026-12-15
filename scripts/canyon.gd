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

const ROCK := [Color("d9844a"), Color("cf6f45"), Color("e8946a"), Color("c25b3c"), Color("e5a07a")]


func _ready() -> void:
	_build()


func _build() -> void:
	for child in get_children():
		child.queue_free()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value

	_environment()

	# Main wall slab; its front face is the climbing plane z = 0.
	_box(Vector3(wall_width + 4.0, wall_height + 2.0, 3.0), Vector3(0, wall_height * 0.5, -1.5), ROCK[0], true)
	# Chunky sandstone bulges around the edges and behind the route, kept just
	# behind the climbing plane so holds stay readable.
	for i in 70:
		var size := Vector3(rng.randf_range(0.6, 2.2), rng.randf_range(0.5, 2.0), rng.randf_range(0.3, 1.2))
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var x := side * rng.randf_range(wall_width * 0.38, wall_width * 0.5 + 2.5)
		var y := rng.randf_range(0.0, wall_height + 0.5)
		var z := rng.randf_range(-size.z * 0.5, 0.25 - size.z * 0.5)
		var b := _box(size, Vector3(x, y, z), ROCK[rng.randi() % ROCK.size()], y < 4.0)
		b.rotation = Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.3, 0.3), rng.randf_range(-0.4, 0.4))
		if b.has_meta("body"):
			(b.get_meta("body") as Node3D).rotation = b.rotation
	for i in 45:
		var size := Vector3(rng.randf_range(0.4, 1.4), rng.randf_range(0.3, 1.0), 0.3)
		var pos := Vector3(rng.randf_range(-wall_width * 0.35, wall_width * 0.35), rng.randf_range(0.3, wall_height), -0.16)
		var b := _box(size, pos, ROCK[rng.randi() % ROCK.size()])
		b.rotation = Vector3(0, 0, rng.randf_range(-0.5, 0.5))
	# Summit cap and a flat top to stand on.
	_box(Vector3(wall_width + 4.0, 0.6, 4.0), Vector3(0, wall_height + 0.3, -1.0), ROCK[3])

	# Distant mesas.
	for i in 26:
		var side := -1.0 if i % 2 == 0 else 1.0
		var pos := Vector3(side * rng.randf_range(12.0, 120.0), 0, rng.randf_range(-130.0, 30.0))
		var h := rng.randf_range(8.0, 30.0)
		var w := rng.randf_range(6.0, 20.0)
		var m := _box(Vector3(w, h, w * rng.randf_range(0.6, 1.2)), Vector3(pos.x, h * 0.5 - 2.0, pos.z), ROCK[rng.randi() % ROCK.size()].darkened(0.1))
		m.rotation.y = rng.randf_range(0, PI)
		_box(Vector3(w * 1.05, 1.0, w * 0.9), Vector3(pos.x, h - 2.0, pos.z), ROCK[2].darkened(0.15)).rotation.y = m.rotation.y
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
