@tool
class_name Forest
extends Node3D
## Trees and undergrowth over the whole terrain. Thick along the foot of the
## ridge (so the edge of the map is a slog, not a running track), patchy round
## the mountain, sparse pines on the shelves, none on cliffs, trails or stages.
##
## Drawn with MultiMeshes in 100 m chunks. Close trees use the MegaKit models;
## far ones swap to cheap cone and ball stand-ins, so a 1 km view stays fast.
## Trunks are solid; undergrowth is not.

## Distance where detailed trees swap to stand-ins, and where undergrowth stops.
const DETAIL_RANGE := 110.0
const FAR_RANGE := 1400.0
const UNDERGROWTH_RANGE := 70.0
## Grid spacing trees are placed on (each cell gets at most one tree).
const SPACING := 4.5
const CHUNK_SIZE := 100.0
## Boulders for cover: grid spacing, chance per cell, and draw distance.
const ROCK_SPACING := 16.0
const ROCK_CHANCE := 0.4
const ROCK_RANGE := 200.0

const PINES: Array[String] = ["Pine_1", "Pine_2", "Pine_3", "Pine_4"]
const BROADLEAF: Array[String] = ["CommonTree_1", "CommonTree_2", "CommonTree_3", "CommonTree_4"]
const UNDERGROWTH: Array[String] = ["Fern_1", "Grass_Common_Tall", "Grass_Common_Short", "Bush_Common_Flowers", "Mushroom_Common", "Flower_3_Group", "Flower_4_Group"]

const DESERT: Array[String] = ["plant_flatShort", "log", "stump_old", "plant_flatShort"]
const DESERT_SPACING := 14.0
const DESERT_CHANCE := 0.5
const KENNEY := "res://assets/nature/kenney_nature_kit/"

@export var seed_value: int = 5

var tree_count := 0
var _terrain: WorldTerrain
var _rng := RandomNumberGenerator.new()
var _density := FastNoiseLite.new()
## Per chunk key: model name -> Array[Transform3D].
var _detail := {}
var _far := {}
var _trunks := {}
## Per chunk key: model -> Array[Transform3D] of boulders.
var _rocks := {}
var rock_count := 0


## Slice counter, for yielding every few columns when built behind a loading screen.
var _cols := 0
var _creep := 0.0


## Waits a frame (reporting progress) when `y`; p is how far through the forest we are.
func _slice(y: bool, p: float) -> void:
	if y:
		# Creeps towards the end: we don't know the slice count up front.
		_creep = minf(_creep + 0.01, 0.97)
		await _terrain._step(true, lerpf(0.62, 0.85, maxf(p, _creep)), "Planting trees")


func build(terrain: WorldTerrain, yielding: bool = false) -> void:
	for child in get_children():
		child.queue_free()
	_terrain = terrain
	_rng.seed = seed_value
	_density.seed = seed_value
	_density.frequency = 0.012
	_detail.clear()
	_far.clear()
	_trunks.clear()
	_rocks.clear()
	tree_count = 0
	rock_count = 0
	await _place_rocks(yielding)
	await _place_trees(yielding)
	await _place_undergrowth(yielding)
	await _place_desert_plants(yielding)
	await _flush(yielding)


## How thick the forest is here, 0..1.
func density_at(x: float, z: float) -> float:
	var e := _terrain.edge_distance(x, z)
	# The belt along the ridge foot.
	var d := smoothstep(WorldTerrain.RIDGE_FOOT - 10.0, WorldTerrain.RIDGE_FOOT + 10.0, e) \
		* smoothstep(WorldTerrain.RIDGE_FOOT + 110.0, WorldTerrain.RIDGE_FOOT + 60.0, e) * 0.9
	# Patches over the valley, thicker round the mountain's foot.
	var patch := clampf(_density.get_noise_2d(x, z) * 1.4 + 0.15, 0.0, 1.0)
	var mr := _terrain._mountain_r(x, z)
	var foot := smoothstep(330.0, 260.0, mr) * smoothstep(200.0, 240.0, mr)
	d = maxf(d, patch * (0.25 + 0.5 * foot))
	# On the shelves: thin stands of pine.
	var h := _terrain.height_at(x, z)
	if h > 20.0:
		d = patch * 0.35
	return d


func _place_trees(y: bool = false) -> void:
	var half := WorldTerrain.SIZE * 0.5 - 4.0
	var x := WorldTerrain.CENTER.x - half
	while x < WorldTerrain.CENTER.x + half:
		var z := WorldTerrain.CENTER.y - half
		while z < WorldTerrain.CENTER.y + half:
			var px := x + _rng.randf_range(0.0, SPACING * 0.8)
			var pz := z + _rng.randf_range(0.0, SPACING * 0.8)
			var roll := _rng.randf()
			if roll < density_at(px, pz) and _free(px, pz, 3.0):
				_add_tree(px, pz)
			z += SPACING
		x += SPACING
		_cols += 1
		if y and _cols % 6 == 0:
			await _slice(true, 0.0)


func _add_tree(x: float, z: float) -> void:
	var h := _terrain.height_at(x, z)
	if not _flat_enough(x, z, 0.8):
		return
	var pine := h > 20.0 or _rng.randf() < 0.55
	var model: String = (PINES if pine else BROADLEAF)[_rng.randi() % 4]
	var s := _rng.randf_range(0.9, 1.6)
	var xf := Transform3D(Basis(Vector3.UP, _rng.randf_range(0, TAU)).scaled(Vector3.ONE * s), Vector3(x, h - 0.2, z))
	var key := _chunk_key(x, z)
	_push(_detail, key, model, xf)
	_push(_far, key, "pine" if pine else "broadleaf", xf)
	if not _trunks.has(key):
		_trunks[key] = []
	(_trunks[key] as Array).append(Vector4(x, h, z, 0.35 * s))
	tree_count += 1


## Boulders and small clusters of them all over the valley and the shelves, so
## there's cover to duck behind when crossing open ground.
func _place_rocks(y: bool = false) -> void:
	var half := WorldTerrain.SIZE * 0.5 - 10.0
	var x := WorldTerrain.CENTER.x - half
	while x < WorldTerrain.CENTER.x + half:
		var z := WorldTerrain.CENTER.y - half
		while z < WorldTerrain.CENTER.y + half:
			if _rng.randf() < ROCK_CHANCE:
				var px := x + _rng.randf_range(0.0, ROCK_SPACING * 0.8)
				var pz := z + _rng.randf_range(0.0, ROCK_SPACING * 0.8)
				var n := 1 + int(_rng.randf() < 0.4) + int(_rng.randf() < 0.2)
				for i in n:
					var qx := px + _rng.randf_range(-3.0, 3.0) * float(i > 0)
					var qz := pz + _rng.randf_range(-3.0, 3.0) * float(i > 0)
					if _free(qx, qz, 3.0) and _flat_enough(qx, qz, 0.8):
						_add_rock(qx, qz, 1.0 if i == 0 else 0.6)
			z += ROCK_SPACING
		x += ROCK_SPACING
		_cols += 1
		if y and _cols % 6 == 0:
			await _slice(true, 0.0)


func _add_rock(x: float, z: float, size: float) -> void:
	var model: String = MapKit.ROCKS[_rng.randi() % MapKit.ROCKS.size()]
	var s := Vector3(_rng.randf_range(0.6, 1.2), _rng.randf_range(0.5, 1.0), _rng.randf_range(0.6, 1.2)) * size
	var b := Basis(Vector3.UP, _rng.randf_range(0, TAU)).scaled(s)
	var xf := Transform3D(b, Vector3(x, _terrain.height_at(x, z) - 0.4 * s.y, z))
	_push(_rocks, _chunk_key(x, z), model, xf)
	rock_count += 1


func _place_undergrowth(y: bool = false) -> void:
	# Near trees only, so it reads as forest floor.
	for key: Vector2i in _trunks:
		_cols += 1
		if y and _cols % 8 == 0:
			await _slice(true, 0.0)
		for t: Vector4 in _trunks[key]:
			for k in 3:
				var a := _rng.randf_range(0, TAU)
				var r := _rng.randf_range(1.5, 5.0)
				var x := t.x + sin(a) * r
				var z := t.z + cos(a) * r
				if not _free(x, z, 1.0) or not _flat_enough(x, z, 0.9) or not _level_round(x, z, 2.5, 1.0):
					continue
				var model := UNDERGROWTH[_rng.randi() % UNDERGROWTH.size()]
				var s := _rng.randf_range(0.7, 1.3)
				var xf := Transform3D(Basis(Vector3.UP, _rng.randf_range(0, TAU)).scaled(Vector3.ONE * s),
					Vector3(x, _terrain.height_at(x, z) - 0.05, z))
				_push(_detail, key, "u:" + model, xf)


## Cacti, dry plants and dead logs on the open valley floor, where the forest
## is thin, so the open ground isn't bare (Kenney Nature Kit, CC0).
func _place_desert_plants(y: bool = false) -> void:
	var half := WorldTerrain.SIZE * 0.5 - 8.0
	var x := WorldTerrain.CENTER.x - half
	while x < WorldTerrain.CENTER.x + half:
		var z := WorldTerrain.CENTER.y - half
		while z < WorldTerrain.CENTER.y + half:
			var px := x + _rng.randf_range(0.0, DESERT_SPACING * 0.9)
			var pz := z + _rng.randf_range(0.0, DESERT_SPACING * 0.9)
			var open := 1.0 - density_at(px, pz)
			if _terrain.height_at(px, pz) < 20.0 and _rng.randf() < open * DESERT_CHANCE \
					and _free(px, pz, 1.5) and _flat_enough(px, pz, 0.8):
				var n := 1 + int(_rng.randf() < 0.5) + int(_rng.randf() < 0.25)
				for i in n:
					var qx := px + _rng.randf_range(-3.0, 3.0) * float(i > 0)
					var qz := pz + _rng.randf_range(-3.0, 3.0) * float(i > 0)
					if i > 0 and not (_free(qx, qz, 1.0) and _flat_enough(qx, qz, 0.8)):
						continue
					var model: String = DESERT[_rng.randi() % DESERT.size()]
					var sc := _rng.randf_range(3.2, 5.0) if model.begins_with("cactus") else _rng.randf_range(2.5, 3.5)
					var xf := Transform3D(Basis(Vector3.UP, _rng.randf_range(0, TAU)).scaled(Vector3.ONE * sc),
						Vector3(qx, _terrain.height_at(qx, qz) - 0.05, qz))
					_push(_detail, _chunk_key(qx, qz), "u:k_" + model, xf)
			z += DESERT_SPACING
		x += DESERT_SPACING
		_cols += 1
		if y and _cols % 6 == 0:
			await _slice(true, 0.0)


## Not on trails, stages, cave mouths, the start clearing or the edge walls.
func _free(x: float, z: float, margin: float) -> bool:
	if _terrain.edge_distance(x, z) < 6.0:
		return false
	var c := WorldTerrain.CLEARING
	if Vector2(x - c.x, z - c.y).length() < c.z + 15.0:
		return false
	for p in _terrain._pads:
		if Vector2(x - p.x, z - p.y).length() < p.z + margin + 2.0:
			return false
	for i in _terrain.cave_mouths.size():
		var m: Array = _terrain.cave_mouths[i]
		var mouth: Vector3 = m[0]
		if Vector2(x - mouth.x, z - mouth.z).length() < 16.0 + margin:
			return false
		if i >= WorldTerrain.CAVE_NAMES.size():
			# Road tunnels: keep the whole ramp road clear.
			var out := Vector2(-(m[1] as Vector3).x, -(m[1] as Vector3).z)
			var rel := Vector2(x - mouth.x, z - mouth.z)
			var along := rel.dot(out)
			if along > 0.0 and along < WorldTerrain.ROAD_RAMP + 8.0 and absf(rel.dot(Vector2(-out.y, out.x))) < 6.0 + margin:
				return false
	if _terrain.on_trail(x, z, margin + 1.0):
		return false
	return true


func _flat_enough(x: float, z: float, min_up: float) -> bool:
	var dx := _terrain.height_at(x + 1.0, z) - _terrain.height_at(x - 1.0, z)
	var dz := _terrain.height_at(x, z + 1.0) - _terrain.height_at(x, z - 1.0)
	return Vector3(-dx, 2.0, -dz).normalized().y > min_up


## No step or drop of more than max_dy within reach of the point (a stump on a cliff foot
## would sink into one side and hang over the other).
func _level_round(x: float, z: float, reach: float, max_dy: float) -> bool:
	var h := _terrain.height_at(x, z)
	for d: Vector2 in [Vector2(reach, 0), Vector2(-reach, 0), Vector2(0, reach), Vector2(0, -reach)]:
		if absf(_terrain.height_at(x + d.x, z + d.y) - h) > max_dy:
			return false
	return true


func _chunk_key(x: float, z: float) -> Vector2i:
	return Vector2i(floori(x / CHUNK_SIZE), floori(z / CHUNK_SIZE))


func _push(store: Dictionary, key: Vector2i, model: String, xf: Transform3D) -> void:
	if not store.has(key):
		store[key] = {}
	var per: Dictionary = store[key]
	if not per.has(model):
		per[model] = []
	(per[model] as Array).append(xf)


func _flush(y: bool = false) -> void:
	var far_meshes := {"pine": _pine_standin(), "broadleaf": _broadleaf_standin()}
	for key: Vector2i in _detail:
		_cols += 1
		if y and _cols % 3 == 0:
			await _slice(true, 0.0)
		var per: Dictionary = _detail[key]
		for model: String in per:
			var under := model.begins_with("u:")
			var name := model.substr(2) if under else model
			var mesh := _model_mesh(name)
			if mesh == null:
				continue
			var mmi := _multimesh(mesh, per[model])
			mmi.visibility_range_end = UNDERGROWTH_RANGE if under else DETAIL_RANGE
			mmi.visibility_range_end_margin = 15.0
			mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
			# No tree shadows: they roughly doubled the cost of every tree in view.
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if _far.has(key):
			var far: Dictionary = _far[key]
			for kind: String in far:
				var mmi := _multimesh(far_meshes[kind], far[kind])
				mmi.visibility_range_begin = DETAIL_RANGE
				mmi.visibility_range_begin_margin = 15.0
				mmi.visibility_range_end = FAR_RANGE
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if _rocks.has(key):
			_flush_rocks(key)
		if not Engine.is_editor_hint() and _trunks.has(key):
			var body := StaticBody3D.new()
			body.name = "Trunks_%d_%d" % [key.x, key.y]
			for t: Vector4 in _trunks[key]:
				var shape := CollisionShape3D.new()
				var cyl := CylinderShape3D.new()
				cyl.radius = t.w
				cyl.height = 5.0
				shape.shape = cyl
				shape.position = Vector3(t.x, t.y + 2.0, t.z)
				body.add_child(shape)
			add_child(body)


func _flush_rocks(key: Vector2i) -> void:
	var per: Dictionary = _rocks[key]
	var body: StaticBody3D = null
	if not Engine.is_editor_hint():
		body = StaticBody3D.new()
		body.name = "Rocks_%d_%d" % [key.x, key.y]
		add_child(body)
	for model: String in per:
		var mesh := _model_mesh(model)
		if mesh == null:
			continue
		var mmi := _multimesh(mesh, per[model])
		mmi.name = "RockMM_%d_%d_%s" % [key.x, key.y, model]
		mmi.material_override = MapKit.boulder_material()
		mmi.visibility_range_end = ROCK_RANGE
		mmi.visibility_range_end_margin = 10.0
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if body == null:
			continue
		var points := (_rock_hull(model, mesh) as ConvexPolygonShape3D).points
		for xf: Transform3D in per[model]:
			# Bake the rock's scale into its own hull (shapes don't like scaled transforms).
			var pts := PackedVector3Array()
			pts.resize(points.size())
			for i in points.size():
				pts[i] = xf.basis * points[i]
			var hull := ConvexPolygonShape3D.new()
			hull.points = pts
			var shape := CollisionShape3D.new()
			shape.shape = hull
			shape.position = xf.origin
			body.add_child(shape)


var _hulls := {}


func _rock_hull(model: String, mesh: Mesh) -> Shape3D:
	if not _hulls.has(model):
		_hulls[model] = mesh.create_convex_shape(true, true)
	return _hulls[model]


func _multimesh(mesh: Mesh, xfs: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	add_child(mmi)
	return mmi


var _mesh_cache := {}


func _model_mesh(model: String) -> Mesh:
	if _mesh_cache.has(model):
		return _mesh_cache[model]
	var path := KENNEY + model.substr(2) + ".glb" if model.begins_with("k_") else MapKit.KIT + model + ".gltf"
	var packed := load(path) as PackedScene
	var mesh: Mesh = null
	if packed != null:
		var node := packed.instantiate()
		var mi := node.find_children("*", "MeshInstance3D", true, false)
		if not mi.is_empty():
			mesh = (mi[0] as MeshInstance3D).mesh
		node.free()
	if mesh != null:
		mesh = _desert_recolour(model, mesh)
	_mesh_cache[model] = mesh
	return mesh


## Same desert recolour as MapKit.desert_up, on the shared MultiMesh mesh.
func _desert_recolour(model: String, mesh: Mesh) -> Mesh:
	var pair := MapKit.plant_colours(model)
	if pair.is_empty():
		return mesh
	var out := mesh.duplicate() as Mesh
	for i in out.get_surface_count():
		var src := out.surface_get_material(i) as BaseMaterial3D
		if src == null or src.albedo_texture == null or src.albedo_texture.resource_path.contains("Flowers"):
			continue
		out.surface_set_material(i, MapKit.plant_material(src.albedo_texture, pair, MapKit.plant_height(model)))
	return out


## A far-away pine: a trunk and two cones, about 7 m tall like Pine_1.
func _pine_standin() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_cone(st, Vector3(0, 0, 0), 0.25, 0.2, 2.0, Color("5a3a26"))
	_cone(st, Vector3(0, 1.5, 0), 2.0, 0.0, 3.6, Color("3f6a3a"))
	_cone(st, Vector3(0, 3.6, 0), 1.4, 0.0, 3.4, Color("4b7a40"))
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, _standin_material())
	return mesh


## A far-away broadleaf tree: a trunk and a lumpy crown.
func _broadleaf_standin() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_cone(st, Vector3(0, 0, 0), 0.3, 0.25, 3.0, Color("6a4630"))
	_cone(st, Vector3(0, 2.5, 0), 2.0, 2.2, 1.6, Color("6f8f3a"))
	_cone(st, Vector3(0, 4.1, 0), 2.2, 0.6, 2.6, Color("7f9f42"))
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, _standin_material())
	return mesh


func _cone(st: SurfaceTool, base: Vector3, r0: float, r1: float, h: float, col: Color) -> void:
	const SIDES := 7
	st.set_color(col)
	for i in SIDES:
		var a0 := TAU * i / SIDES
		var a1 := TAU * (i + 1) / SIDES
		var b0 := base + Vector3(sin(a0) * r0, 0, cos(a0) * r0)
		var b1 := base + Vector3(sin(a1) * r0, 0, cos(a1) * r0)
		var t0 := base + Vector3(sin(a0) * r1, h, cos(a0) * r1)
		var t1 := base + Vector3(sin(a1) * r1, h, cos(a1) * r1)
		st.add_vertex(b0)
		st.add_vertex(t1)
		st.add_vertex(b1)
		st.add_vertex(b0)
		st.add_vertex(t0)
		st.add_vertex(t1)


func _standin_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat
