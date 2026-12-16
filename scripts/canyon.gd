@tool
class_name Canyon
extends Node3D
## Builds the placeholder world in code: a warm sandstone wall, distant canyon
## mesas, a ring of giant cliffs that closes off the map, sky, sun and haze.
## The floor itself is the Ground node in main.tscn. Swap pieces for free assets later.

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

## True when a WorldTerrain builds the rest of the map: skip the old ring of
## cliffs and the mesas, and thin the haze so you can see across 1 km.
@export var open_world := false:
	set(value):
		open_world = value
		if is_inside_tree():
			_build()

@export_group("Cliffs")
## Average distance from the middle of the map to the cliffs, in metres.
@export_range(80, 400, 5) var cliff_radius: float = 110.0:
	set(value):
		cliff_radius = value
		if is_inside_tree():
			_build()
@export_range(20, 200, 5) var cliff_height: float = 65.0:
	set(value):
		cliff_height = value
		if is_inside_tree():
			_build()

## Middle of the map: a little in front of the climbing wall.
const CLIFF_CENTER := Vector3(0, 0, 20)
## The cliffs are also on this physics layer, so they can be found on their own.
const CLIFF_LAYER := 2
const SKY_PANORAMA := "res://assets/sky/cloudy_skyboxes/canyon_haze.png"
const KIT := "res://assets/nature/stylized_nature_megakit/"
const ROCKS: Array[String] = ["Rock_Medium_1", "Rock_Medium_2", "Rock_Medium_3"]
const PEBBLES: Array[String] = ["Pebble_Round_1", "Pebble_Round_2", "Pebble_Round_3", "Pebble_Square_1", "Pebble_Square_2", "Pebble_Square_3"]
const ROCK := [Color("d9844a"), Color("cf6f45"), Color("e8946a"), Color("c25b3c"), Color("e5a07a")]


## True while the start wall and its rocks wait to be built (only behind a loading screen).
var building := false
signal built


func _ready() -> void:
	var loading := get_node_or_null(^"/root/Loading")
	if loading != null and bool(loading.get("active")) and not Engine.is_editor_hint():
		building = true
		await get_tree().process_frame
		_build()
		building = false
		built.emit()
	else:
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
	_box(Vector3(wall_width + 4.1, 0.6, 3.1), Vector3(0, wall_height + 0.71, -1.5), ROCK[3]).material_override = _rock_material(Color("f5b98a"), 0.5)

	# Crash pads at the foot of the wall, to either side of the line in.
	if not Engine.is_editor_hint():
		MapKit.crash_pad(self, Vector3(-2.2, 0, 1.3), 0.08, 0)
		MapKit.crash_pad(self, Vector3(2.2, 0, 1.4), -0.1, 1)

	# Boulders stacked along both sides of the wall, framing the route.
	for i in 26:
		var side := -1.0 if i % 2 == 0 else 1.0
		var sc := rng.randf_range(1.0, 2.4)
		var x := side * (wall_width * 0.5 + 0.4 + sc * 1.3 + rng.randf_range(0.0, 1.5))
		var y := rng.randf_range(-0.5, wall_height + 0.5)
		var z := rng.randf_range(-1.2, 0.2)
		_prop(_pick(rng, ROCKS), Vector3(x, y, z), rng.randf_range(0, TAU), Vector3.ONE * sc, "hull")

	# Canyon side walls: big boulders forming a corridor in front of the wall.
	for i in 40:
		var side := -1.0 if i % 2 == 0 else 1.0
		var sc := rng.randf_range(4.0, 9.0)
		# Rock_Medium is about 3.2 m across, so keep its inner edge 10 m+ from the wall.
		var x := side * (10.0 + sc * 1.6 + rng.randf_range(0.0, 8.0))
		var z := rng.randf_range(-15.0, 45.0)
		var model := _pick(rng, ROCKS)
		var turn := rng.randf_range(0, TAU)
		var tall := rng.randf_range(1.0, 2.2)
		if _is_free(x, z, sc * 1.8):
			_prop(model, Vector3(x, -1.0, z), turn, Vector3(sc, sc * tall, sc), "hull")

	if open_world:
		_dress_start(rng)
		if not Engine.is_editor_hint():
			MapKit.limit_range(self, 220.0)  # the start area is small; nothing here shows from afar
			add_child(AmbientRockfall.new())
		return

	# Distant mesas: tall stretched boulders far away.
	# Kept behind the wall and far out to the sides so they never block the play area.
	for i in 24:
		var sc := rng.randf_range(8.0, 18.0)
		var pos := Vector3(rng.randf_range(-140.0, 140.0), -3.0, rng.randf_range(-140.0, 60.0))
		if absf(pos.x) < 45.0 + sc * 1.7 and pos.z > -25.0 - sc * 1.7:
			pos.z = -40.0 - sc * 1.7 - rng.randf_range(0.0, 60.0)
		var model := _pick(rng, ROCKS)
		var turn := rng.randf_range(0, TAU)
		var tall := rng.randf_range(1.2, 2.5)
		if _is_free(pos.x, pos.z, sc * 1.8):
			_prop(model, pos, turn, Vector3(sc, sc * tall, sc), "hull")

	_dress_start(rng)
	_cliffs()


## Grass, plants, trees and a stone path round the start.
func _dress_start(rng: RandomNumberGenerator) -> void:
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


## A closed ring of terraced canyon cliffs around the whole map.
func _cliffs() -> void:
	const SEGMENTS := 220
	const ROWS := 18
	const TERRACES := 4.0
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.012
	var detail := FastNoiseLite.new()
	detail.seed = seed_value + 1
	detail.frequency = 0.05

	var grid: Array[PackedVector3Array] = []
	for row in ROWS + 1:
		var t := float(row) / ROWS
		# Steep faces with a step back at each terrace.
		var step := t * TERRACES
		var setback := (floorf(step) + smoothstep(0.75, 1.0, step - floorf(step))) * 5.0
		var ring := PackedVector3Array()
		for i in SEGMENTS:
			var a := TAU * i / SEGMENTS
			var dir := Vector3(sin(a), 0, cos(a))
			var base := dir * cliff_radius
			var height := cliff_height * (1.0 + 0.5 * noise.get_noise_2d(base.x + 500.0, base.z))
			var y := height * t - 2.0  # foot sunk below the floor
			var r := cliff_radius + setback + noise.get_noise_2d(base.x, base.z) * 22.0 \
				+ detail.get_noise_3d(base.x, y * 0.5, base.z) * 9.0
			ring.append(CLIFF_CENTER + dir * r + Vector3(0, y, 0))
		grid.append(ring)

	var bands: Array[Color] = [Color("e39a68"), Color("f0b88c"), Color("d98256"), Color("eba878"), Color("cf7a55")]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)  # faceted, like the rest of the rocks
	for row in ROWS:
		st.set_color(bands[(row / 2) % bands.size()])
		for i in SEGMENTS:
			var j := (i + 1) % SEGMENTS
			var a := grid[row][i]
			var b := grid[row][j]
			var c := grid[row + 1][i]
			var d := grid[row + 1][j]
			for v: Vector3 in [a, b, c, b, d, c]:
				st.add_vertex(v)
	st.generate_normals()
	var mesh := st.commit()

	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := _rock_material(Color.WHITE, 0.05)
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mi.material_override = mat
	# The sun is low: shadows this long would put the whole map in the dark.
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	if not Engine.is_editor_hint():
		var body := StaticBody3D.new()
		body.collision_layer = 1 | CLIFF_LAYER
		body.add_to_group(Climber.NO_CLIMB)  # they're the edge of the map
		var shape := CollisionShape3D.new()
		var trimesh := mesh.create_trimesh_shape()
		trimesh.backface_collision = true
		shape.shape = trimesh
		body.add_child(shape)
		add_child(body)


func _environment() -> void:
	# Cloudy Skyboxes (Screaming Brain Studios, CC0): a warm, hazy sunset panorama.
	# Falls back to the procedural sky if the image is missing.
	var sky := Sky.new()
	var pano := load(SKY_PANORAMA) as Texture2D
	var night_sky: ShaderMaterial = null
	if pano != null and not Engine.is_editor_hint():
		# Day-night sky: the same panorama by day, stars and a moon at night.
		night_sky = ShaderMaterial.new()
		night_sky.shader = load("res://scripts/daynight/night_sky.gdshader")
		night_sky.set_shader_parameter(&"pano", pano)
		sky.sky_material = night_sky
		sky.radiance_size = Sky.RADIANCE_SIZE_64  # ambient light only needs a blurry copy
	elif pano != null:
		var pano_mat := PanoramaSkyMaterial.new()
		pano_mat.panorama = pano
		pano_mat.energy_multiplier = 0.9
		sky.sky_material = pano_mat
	else:
		var sky_mat := ProceduralSkyMaterial.new()
		sky_mat.sky_top_color = Color("7fa6d6")
		sky_mat.sky_horizon_color = Color("f6c79a")
		sky_mat.ground_horizon_color = Color("e0a070")
		sky_mat.ground_bottom_color = Color("a0603a")
		sky_mat.sun_angle_max = 20.0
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
	env.fog_density = 0.0009 if open_world else 0.006
	env.fog_aerial_perspective = 0.4
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("ffe2b8")
	sun.light_energy = 0.7
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0  # shadows only close up: far ones cost a lot and nobody sees them
	sun.rotation_degrees = Vector3(-35, 55, 0)
	add_child(sun)
	if night_sky != null:
		var cycle := DayNight.new()
		cycle.name = "DayNight"
		cycle.env = env
		cycle.sun = sun
		cycle.sky_material = night_sky
		add_child(cycle)


## Places a MegaKit model. collide: "hull" (follows the model's shape,
## for rocks), "trunk" (thin cylinder) or "".
func _prop(model: String, pos: Vector3, rot_y: float, scl: Vector3, collide: String) -> Node3D:
	var packed := load(KIT + model + ".gltf") as PackedScene
	if packed == null:
		return null
	var node := packed.instantiate() as Node3D
	node.position = pos
	node.rotation.y = rot_y
	node.scale = scl
	add_child(node)
	if model.begins_with("Rock_"):
		MapKit.stone_up(node)
	if collide != "" and not Engine.is_editor_hint():
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		if collide == "hull":
			shape.shape = _hull(node, scl)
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
	return node


## Convex shape around a model, with the scale baked into its points
## (physics bodies can't be stretched).
func _hull(node: Node3D, scl: Vector3) -> ConvexPolygonShape3D:
	var points := PackedVector3Array()
	var to_model := node.global_transform.affine_inverse()
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var xf := to_model * mi.global_transform
		for p in mi.mesh.create_convex_shape().points:
			points.append((xf * p) * scl)
	var hull := ConvexPolygonShape3D.new()
	hull.points = points
	return hull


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


## False where a big rock this wide would stand in a map stage.
func _is_free(x: float, z: float, half_width: float) -> bool:
	var map := get_node_or_null("../MapStages")
	if map == null:
		return true
	for child in map.get_children():
		var stage := child as MapStage
		if stage != null and Vector2(x - stage.global_position.x, z - stage.global_position.z).length() < stage.radius + half_width:
			return false
	return true


func _pick(rng: RandomNumberGenerator, list: Array) -> String:
	return list[rng.randi() % list.size()]


func _rock_material(tint: Color, uv_scale: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(MapKit.DUSTY_ROCK)
	mat.albedo_color = tint
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3.ONE * uv_scale
	mat.roughness = 1.0
	MapKit.add_rock_relief(mat)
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
