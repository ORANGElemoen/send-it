@tool
class_name WorldTerrain
extends Node3D
## The 1 km x 1 km world: a valley ringed by a high ridge, with a big terraced
## mountain in the middle. Each terrace is a level you climb (or take a trail)
## up to. Built in code from one height function, in 100 m chunks, with holes
## where the caves go into the ridge.
##
## Everything else asks this node for the ground height (height_at) instead
## of assuming the floor is flat. Map stages flatten the ground under them:
## move a stage in map_stages.tscn and the terrain follows.

## Size of the playable square, in metres.
const SIZE := 1000.0
## Grid spacing of the height map, in metres.
const CELL := 2.0
const CELLS := 500
## Beyond this many metres a chunk without cave holes uses its half-resolution mesh.
const LOD_DISTANCE := 300.0
## Cells per chunk side (100 m chunks).
const CHUNK := 50
## Middle of the map. The start wall (at the origin) is near the south edge.
const CENTER := Vector2(0, -350)
## Middle of the mountain (x, z).
const MOUNTAIN := Vector2(0, -420)
## Each level's middle, from MOUNTAIN: the upper levels lean north-east, so
## the mountain is gentle on one side and steep on the other.
const LEVEL_OFFSET: Array[Vector2] = [Vector2(0, 0), Vector2(22, -25), Vector2(40, -45), Vector2(55, -62)]
## Squash east-west so the mountain is longer than it is wide.
const STRETCH := Vector2(1.18, 0.9)
## Each level of the mountain: x = outer radius (m), y = height of the top (m).
const LEVELS: Array[Vector2] = [Vector2(240, 30), Vector2(165, 75), Vector2(100, 125), Vector2(44, 170)]
const LEVEL_NAMES: Array[String] = ["Lower Shelf", "Middle Terraces", "High Camp", "Summit"]
## Half the width of a cliff band between two levels.
const CLIFF_HALF := 3.0
## How much each level's edge wanders in and out (share of its radius).
const LEVEL_WOBBLE := 0.2
## The ridge around the map: height, and how far in from the map edge its foot is.
const RIDGE_HEIGHT := 190.0
const RIDGE_FOOT := 80.0
const RIDGE_FACE := 45.0
## The start clearing around the test wall: flat at y = 0 out to this radius.
const CLEARING := Vector3(0, 15, 75)  # x, z, radius
## The start crag: the start wall is the front face of a rock hill this high,
## with a flat top running back this far, steep rock sides you can climb and a
## gentle back slope you can walk up.
const CRAG_TOP := 14.0
const CRAG_HALF_WIDTH := 5.0
const CRAG_TOP_DEPTH := 35.0
const CRAG_SIDE_SLOPE := 1.4
const CRAG_BACK_SLOPE := 0.42
## Walking trails up the mountain, as ramps along a level's cliff line:
## [level, angle from, angle to, height from, height to, half width].
## Angles are radians round that level's middle, 0 = towards the start (south).
## Nothing goes up to the Summit: the extraction is climb-only.
const TRAILS: Array = [
	[0, 0.6, 0.1, 0.0, 30.0, 4.0],
	[1, 2.3, 2.95, 30.0, 75.0, 4.0],
	# Scrambles: steeper, narrower ways up, so the routes aren't the only way.
	[0, -2.2, -1.8, 0.0, 30.0, 3.0],
	[0, 2.2, 2.6, 0.0, 30.0, 3.0],
	[1, -1.3, -0.8, 30.0, 75.0, 3.0],
	[1, 1.2, 1.7, 30.0, 75.0, 3.0],
	[2, 0.4, 1.2, 75.0, 125.0, 3.0],
	[2, 2.9, 3.6, 75.0, 125.0, 3.0],
]
## Cave mouths in the ridge: [x, z of a point in the valley in front of it,
## direction into the ridge (x, z)]. The real mouth is found by walking in.
const CAVES: Array = [
	[-380.0, -300.0, -1.0, 0.0],
	[380.0, -520.0, 1.0, 0.0],
	[90.0, -720.0, 0.0, -1.0],
	# Road tunnels with a Canyon Shuttle (RoadTunnel): the entries after the caves.
	[-420.0, -620.0, -1.0, 0.0],
	[430.0, -250.0, 1.0, 0.0],
	# North and south ridges, so there is a shuttle on all four sides of the map.
	[-190.0, -700.0, 0.0, -1.0],
	[170.0, 20.0, 0.0, 1.0],
]
const CAVE_NAMES: Array[String] = ["Echo Cave", "Ember Grotto", "Deep Hollow"]
## The drivers at the road tunnels, in the order of the CAVES entries after the caves.
const SHUTTLE_DRIVERS: Array[Dictionary] = [
	{"name": "Marlo", "tone": Color("2f7f86")},
	{"name": "Juno", "tone": Color("e4572e")},
	{"name": "Nia", "tone": Color("8a6bb5")},
	{"name": "Dax", "tone": Color("d8a23a")},
]
## Physics layer that also marks the edge of the world.
const EDGE_LAYER := 2
## How far a road tunnel's road runs out, ramping down to the valley (metres).
const ROAD_RAMP := 70.0

@export var seed_value: int = 11
@export var stages_path: NodePath = ^"../MapStages"
@export var ground_path: NodePath = ^"../Ground"
## Rebuild in the editor (it takes a few seconds).
@export var rebuild_now := false:
	set(value):
		if value and is_inside_tree():
			build()

var heights := PackedFloat32Array()
## Cells cut out of the terrain for cave mouths.
var holes := PackedByteArray()
## Where each cave goes in: Array of [mouth position (Vector3), direction (Vector3)].
var cave_mouths: Array = []
var forest: Forest
var caves: Array[Cave] = []
## Where each raised cave (a RockButte of kind CAVE) goes into its cliff: RockButte ->
## {"pos": Vector3 (the mouth, on the plateau), "dir": Vector3 (into the rock), "length": tunnel metres}.
var raised_mouths: Dictionary = {}
## The road tunnels with a Canyon Shuttle (RoadTunnel).
var shuttles: Array[RoadTunnel] = []
## Forgotten packs, bivvies, drones... each one a loot spot.
var lost_gear: LostGear
## Traders and resting climbers (WorldTraders).
var traders: WorldTraders

var _noise := FastNoiseLite.new()
var _detail := FastNoiseLite.new()
var _wobble: Array[PackedFloat32Array] = []
var _pads: Array[Vector4] = []
## Rock buttes sculpted into the ground by stages (MapStage.terrain_buttes).
var _buttes: Array[Dictionary] = []
var _built := false
## Group of the one terrain in a scene, so stages can find it.
const GROUP := &"world_terrain"


## Emitted as the world is built behind a loading screen (fraction 0..1).
signal progress(fraction: float, text: String)
signal built
## True while the world is still being made in slices (only behind a loading screen).
var building := false


func _ready() -> void:
	add_to_group(GROUP)
	var loading := get_node_or_null(^"/root/Loading")
	if loading != null and bool(loading.get("active")) and not Engine.is_editor_hint():
		# Build a slice per frame so the loading bar can move and the screen never freezes.
		building = true
		build(true)
	else:
		build()


func _step(yielding: bool, fraction: float, text: String) -> void:
	if not yielding:
		return
	progress.emit(fraction, text)
	await get_tree().process_frame


## Ground height at a world position (bilinear between grid points).
func height_at(x: float, z: float) -> float:
	if heights.is_empty():
		return _raw(x, z)
	var gx := clampf((x - CENTER.x + SIZE * 0.5) / CELL, 0.0, CELLS - 0.001)
	var gz := clampf((z - CENTER.y + SIZE * 0.5) / CELL, 0.0, CELLS - 0.001)
	var ix := int(gx)
	var iz := int(gz)
	var fx := gx - ix
	var fz := gz - iz
	var a := heights[iz * (CELLS + 1) + ix]
	var b := heights[iz * (CELLS + 1) + ix + 1]
	var c := heights[(iz + 1) * (CELLS + 1) + ix]
	var d := heights[(iz + 1) * (CELLS + 1) + ix + 1]
	return lerpf(lerpf(a, b, fx), lerpf(c, d, fx), fz)


## Which mountain level a point is on: -1 = valley or ridge, 0..3 = LEVELS.
func level_at(x: float, z: float) -> int:
	var h := height_at(x, z)
	var best := -1
	for i in LEVELS.size():
		if h > LEVELS[i].y - 6.0 and _mountain_r(x, z) < LEVELS[i].x + 20.0:
			best = i
	return best


## Distance in from the map edge (0 at the edge, 500 in the middle).
func edge_distance(x: float, z: float) -> float:
	var p := Vector2(x, z) - CENTER
	var n := pow(pow(absf(p.x), 6.0) + pow(absf(p.y), 6.0), 1.0 / 6.0)
	return SIZE * 0.5 - n


## The point at the foot of a level's cliff in this direction (angle round
## the mountain), on the lower side. For placing climbing routes.
func cliff_foot(level: int, angle: float) -> Vector3:
	var low := 0.0 if level == 0 else LEVELS[level - 1].y
	var r := LEVELS[level].x * 1.4
	while r > 0.0:
		var p := _level_point(level, angle, r)
		if height_at(p.x, p.y) > low + (LEVELS[level].y - low) * 0.3:
			break
		r -= 0.25
	var foot := _level_point(level, angle, r + 3.0)
	return Vector3(foot.x, height_at(foot.x, foot.y), foot.y)


## True within margin of a walking trail.
func on_trail(x: float, z: float, margin: float) -> bool:
	return trail_at(x, z, margin) >= 0


## Which trail (index into TRAILS) is within margin of this point, or -1.
func trail_at(x: float, z: float, margin: float) -> int:
	for i in TRAILS.size():
		var t: Array = TRAILS[i]
		var rel := _level_rel(t[0], x, z)
		var k := _angle_diff(atan2(rel.x, rel.y), t[1]) / ((t[2] as float) - (t[1] as float))
		if k < -0.05 or k > 1.05:
			continue
		var d := absf(rel.length() - _edge_radius(t[0], atan2(rel.x, rel.y))) * minf(STRETCH.x, STRETCH.y)
		if d < (t[5] as float) + margin:
			return i
	return -1


## Points along a trail's middle line, bottom to top (x, z), for the world map.
func trail_points(index: int, steps := 24) -> PackedVector2Array:
	var t: Array = TRAILS[index]
	var pts := PackedVector2Array()
	for s in steps + 1:
		var a := lerpf(t[1], t[2], float(s) / steps)
		pts.append(_level_point(t[0], a, _edge_radius(t[0], a)))
	return pts


## Builds the whole world. With yielding = true (behind a loading screen) it waits a
## frame between slices and reports progress; otherwise it finishes at once.
func build(yielding: bool = false) -> void:
	collision_verified = false
	if not Engine.is_editor_hint():
		# A scene saved while the editor had retired the old floor must not start without one:
		# put it back (flat at y = 0, level with the start clearing) until the terrain is proven.
		var floor_node := get_node_or_null(ground_path) as Node3D
		if floor_node != null:
			floor_node.position.y = 0.0
			floor_node.visible = true
	for child in get_children():
		child.queue_free()
	_setup_noise()
	_collect_pads()
	var t0 := Time.get_ticks_msec()
	await _compute_heights(yielding)
	await _step(yielding, 0.3, "Finding the caves")
	_find_caves()
	_find_raised_mouths()
	var t1 := Time.get_ticks_msec()
	await _build_chunks(yielding)
	_build_edge_walls()
	var t2 := Time.get_ticks_msec()
	await _step(yielding, 0.62, "Planting trees")
	forest = Forest.new()
	forest.name = "Forest"
	add_child(forest)
	await forest.build(self, yielding)
	await _step(yielding, 0.85, "Hiding things in the rocks")
	_build_caves()
	lost_gear = LostGear.new()
	lost_gear.name = "LostGear"
	add_child(lost_gear)
	if not Engine.is_editor_hint():
		lost_gear.build(self, forest)
	traders = WorldTraders.new()
	traders.name = "Traders"
	add_child(traders)
	if not Engine.is_editor_hint():
		traders.build(self, forest, lost_gear)
	await _step(yielding, 0.95, "Camp gear and traders")
	_built = true
	_settle_stage_props()
	var ground := get_node_or_null(ground_path) as Node3D
	if yielding and ground != null:
		# Keep the old floor under the player until a ray proves the new ground is solid.
		# Never swap on a timeout: if it takes long, the loading screen lifts after a while
		# (so you are not stuck) and the old floor simply stays until the proof arrives.
		if await _wait_for_solid_ground(ground, 480):
			_retire_old_floor(ground)
		else:
			_watch_for_solid_ground(ground)
	elif ground != null:
		_retire_old_floor(ground)
		collision_verified = true
	print_verbose("WorldTerrain: heights %d ms, meshes %d ms, forest %d ms (%d trees)" % [t1 - t0, t2 - t1, Time.get_ticks_msec() - t2, forest.tree_count])
	building = false
	if yielding:
		progress.emit(1.0, "Ready")
	built.emit()


func is_built() -> bool:
	return _built


## Up-component of the ground normal at a point (1 = flat, 0 = vertical).
func slope_up(x: float, z: float) -> float:
	var dx := height_at(x + 1.0, z) - height_at(x - 1.0, z)
	var dz := height_at(x, z + 1.0) - height_at(x, z - 1.0)
	return Vector3(-dx, 2.0, -dz).normalized().y


## Stages that were built before the ground existed drop their dressing onto it now.
func _settle_stage_props() -> void:
	if Engine.is_editor_hint():
		return
	var stages := get_node_or_null(stages_path)
	if stages == null:
		return
	for child in stages.get_children():
		if child is MapStage and not (child as MapStage).building:
			(child as MapStage).settle(self)


## True once a ray has found this terrain's own collision at the start.
var collision_verified := false


func _retire_old_floor(ground: Node3D) -> void:
	if Engine.is_editor_hint():
		return  # never change the scene's Ground in the editor: saving would keep it
	ground.visible = false  # the terrain is the floor now
	ground.position.y = -300.0  # and its endless plane mustn't cap the caves' dark pitches
	collision_verified = true


func _spawn_xz() -> Vector2:
	var player := get_parent().get_node_or_null(^"Player") as Node3D if get_parent() != null else null
	if player != null:
		return Vector2(player.global_position.x, player.global_position.z)
	return Vector2(-1.5, 5.0)


## Casts down onto this terrain's own ground chunks at a point (not the old floor,
## trees or props). Returns the collider, or null.
func _ground_hit(xz: Vector2) -> Node:
	var h := height_at(xz.x, xz.y)
	var q := PhysicsRayQueryParameters3D.create(Vector3(xz.x, h + 30.0, xz.y), Vector3(xz.x, h - 30.0, xz.y))
	q.collision_mask = 1
	# The old floor is level with the start clearing: leave it out, or it hides the proof.
	var skip: Array[RID] = []
	var ground := get_node_or_null(ground_path) as Node3D
	if ground != null:
		for n in ground.find_children("*", "CollisionObject3D", true, false):
			skip.append((n as CollisionObject3D).get_rid())
	# Props, trees or other scenes' floors may sit in front of the ground: skip past them.
	for _i in 8:
		q.exclude = skip
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			return null
		var c := hit["collider"] as Node
		if c != null and c.get_parent() == self and String(c.name).begins_with("Collision_"):
			return c
		skip.append(hit["rid"])
	return null


## Waits for up to `max_ticks` physics frames until the ground chunk at the player is
## really there. Returns true when it is. Reports what it sees if it takes long.
func _wait_for_solid_ground(_ground: Node3D, max_ticks: int) -> bool:
	var xz := _spawn_xz()
	for i in max_ticks:
		if _ground_hit(xz) != null:
			return true
		if i == 90:
			_report_ground_problem(xz, "no ground yet after %d physics frames, rebuilding that chunk's collision" % i)
			_rebuild_collision_at(xz)
		await get_tree().physics_frame
	_report_ground_problem(xz, "still no ground after %d physics frames, keeping the old floor" % max_ticks)
	return false


## Keeps looking (twice a second) and retires the old floor the moment the proof arrives.
func _watch_for_solid_ground(ground: Node3D) -> void:
	var xz := _spawn_xz()
	var n := 0
	while is_inside_tree() and not collision_verified:
		for i in 60:
			await get_tree().physics_frame
		if not is_inside_tree():
			return
		if _ground_hit(xz) != null:
			_retire_old_floor(ground)
			return
		n += 1
		if n % 4 == 0:
			_rebuild_collision_at(xz)
		if n % 20 == 1:
			_report_ground_problem(xz, "still waiting for ground collision")


func _chunk_at(xz: Vector2) -> Vector2i:
	var gx := int((xz.x - (CENTER.x - SIZE * 0.5)) / CELL / CHUNK)
	var gz := int((xz.y - (CENTER.y - SIZE * 0.5)) / CELL / CHUNK)
	return Vector2i(clampi(gx, 0, CELLS / CHUNK - 1), clampi(gz, 0, CELLS / CHUNK - 1))


## Throws away and recreates the collision of the chunk at a point and its neighbours.
func _rebuild_collision_at(xz: Vector2) -> void:
	var c := _chunk_at(xz)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var cx := c.x + dx
			var cz := c.y + dz
			if cx < 0 or cz < 0 or cx >= CELLS / CHUNK or cz >= CELLS / CHUNK:
				continue
			var old := get_node_or_null("Collision_%d_%d" % [cx, cz])
			if old != null:
				old.free()
			_add_collision(cx, cz, _chunk_arrays(cx, cz, 1)[1])


func _report_ground_problem(xz: Vector2, what: String) -> void:
	var c := _chunk_at(xz)
	var body := get_node_or_null("Collision_%d_%d" % [c.x, c.y]) as StaticBody3D
	var info := "WorldTerrain: %s | os=%s %s physics=%s tick=%d paused=%s at=%s h=%.2f chunk=%s body=%s" % [
		what, OS.get_name(), Engine.get_version_info().string,
		ProjectSettings.get_setting("physics/3d/physics_engine", "default"),
		Engine.physics_ticks_per_second, get_tree().paused, xz, height_at(xz.x, xz.y), c,
		"none" if body == null else "in_tree=%s layer=%d shapes=%d" % [body.is_inside_tree(), body.collision_layer, body.get_child_count()]]
	if body != null and body.get_child_count() > 0:
		var sh := (body.get_child(0) as CollisionShape3D).shape as ConcavePolygonShape3D
		info += " faces=%d" % (sh.get_faces().size() if sh != null else -1)
	push_warning(info)


func _setup_noise() -> void:
	_noise.seed = seed_value
	_noise.frequency = 0.004
	_noise.fractal_octaves = 3
	_detail.seed = seed_value + 1
	_detail.frequency = 0.03
	_detail.fractal_octaves = 2
	# Each level's edge wobble, sampled round a circle so it joins up.
	_wobble.clear()
	var wob := FastNoiseLite.new()
	wob.frequency = 1.0
	wob.fractal_octaves = 3
	for i in LEVELS.size():
		wob.seed = seed_value + 10 + i
		var table := PackedFloat32Array()
		table.resize(721)
		for a in 721:
			var ang := TAU * a / 720.0
			table[a] = wob.get_noise_2d(cos(ang) * 1.3, sin(ang) * 1.3)
		_wobble.append(table)


## Flat pads under map stages: x, z, radius, height.
func _collect_pads() -> void:
	_pads.clear()
	_buttes.clear()
	var stages := get_node_or_null(stages_path)
	if stages == null:
		return
	for child in stages.get_children():
		if child is MapStage:
			_pads.append_array((child as MapStage).terrain_pads())
			_buttes.append_array((child as MapStage).terrain_buttes())


func _compute_heights(yielding: bool = false) -> void:
	heights.resize((CELLS + 1) * (CELLS + 1))
	var x0 := CENTER.x - SIZE * 0.5
	var z0 := CENTER.y - SIZE * 0.5
	for iz in CELLS + 1:
		var z := z0 + iz * CELL
		for ix in CELLS + 1:
			heights[iz * (CELLS + 1) + ix] = _raw(x0 + ix * CELL, z)
		if yielding and iz % 40 == 39:
			await _step(true, 0.3 * float(iz) / CELLS, "Shaping the mountain")


func _mountain_r(x: float, z: float) -> float:
	return _level_rel(0, x, z).length()


## Where a level's cliff edge is at this angle (unstretched radius).
func _edge_radius(level: int, angle: float) -> float:
	var a_idx := int(fposmod(angle, TAU) / TAU * 720.0)
	return LEVELS[level].x * (1.0 + LEVEL_WOBBLE * _wobble[level][a_idx])


## Position relative to a level's middle, with the stretch taken out.
func _level_rel(level: int, x: float, z: float) -> Vector2:
	var c := MOUNTAIN + LEVEL_OFFSET[level]
	return Vector2((x - c.x) / STRETCH.x, (z - c.y) / STRETCH.y)


## World position at this angle and (unstretched) radius round a level.
func _level_point(level: int, angle: float, r: float) -> Vector2:
	var c := MOUNTAIN + LEVEL_OFFSET[level]
	return c + Vector2(sin(angle) * r * STRETCH.x, cos(angle) * r * STRETCH.y)


## The height function: valley, mountain levels, ridge, trails, then pads.
func _raw(x: float, z: float) -> float:
	# Valley floor: gentle rolls, flat around the start.
	var h := 2.0 + _noise.get_noise_2d(x, z) * 4.0
	var dc := Vector2(x - CLEARING.x, z - CLEARING.y).length()
	h = maxf(h, 0.3) * smoothstep(CLEARING.z, CLEARING.z + 40.0, dc)
	h = maxf(h, crag_height(x, z))

	# Mountain: one step up per level, each with a wobbly edge.
	var m := 0.0
	var below := 0.0
	var rels: Array[Vector2] = []
	for i in LEVELS.size():
		var rel := _level_rel(i, x, z)
		rels.append(rel)
		var edge := _edge_radius(i, atan2(rel.x, rel.y))
		m += (LEVELS[i].y - below) * smoothstep(edge + CLIFF_HALF, edge - CLIFF_HALF, rel.length())
		below = LEVELS[i].y
	if m > 0.5:
		# Rough plateau tops.
		m += _detail.get_noise_2d(x, z) * 1.2
	h = maxf(h, m)

	# Ridge round the edge: a steep jagged face up to a high crest.
	var e := edge_distance(x, z) + _noise.get_noise_2d(x * 2.0, z * 2.0) * 18.0
	var ridge := RIDGE_HEIGHT * smoothstep(RIDGE_FOOT, RIDGE_FOOT - RIDGE_FACE, e)
	if ridge > 1.0:
		ridge += _detail.get_noise_2d(x * 0.5, z * 0.5) * 25.0 * smoothstep(RIDGE_FOOT - 10.0, 0.0, e)
	h = maxf(h, ridge)

	# Trails: a ramp following a cliff line.
	for t: Array in TRAILS:
		var rel: Vector2 = rels[t[0]]
		var ang := atan2(rel.x, rel.y)
		var a0: float = t[1]
		var a1: float = t[2]
		var k := _angle_diff(ang, a0) / (a1 - a0)
		if k < -0.05 or k > 1.05:
			continue
		var kk := clampf(k, 0.0, 1.0)
		var d := absf(rel.length() - _edge_radius(t[0], ang)) * minf(STRETCH.x, STRETCH.y)
		var w: float = t[5]
		if d < w + 3.0:
			var th := lerpf(t[3], t[4], kk)
			var blend := smoothstep(w + 3.0, w, d)
			if k < 0.0 or k > 1.0:
				blend *= smoothstep(0.05, 0.0, absf(k - kk))
			h = lerpf(h, th, blend)

	# Rock buttes: crags and stepped cliffs that stages sculpt into the ground.
	for b in _buttes:
		h = maxf(h, _butte_height(b, x, z))

	# Pads under stages.
	for p in _pads:
		var dp := Vector2(x - p.x, z - p.y).length()
		if dp < p.z + 4.0:
			h = lerpf(h, p.w, smoothstep(p.z + 4.0, p.z, dp))
	return h


## Height a butte gives the ground at (x, z): a flat, slightly bumpy top inside its outline and
## a steep, rounded skirt of width `edge` down to nothing outside it. The outline is a rounded
## rectangle whose edge wanders (noise), so nothing reads as a box.
func _butte_height(b: Dictionary, x: float, z: float) -> float:
	var pos: Vector2 = b.pos
	var dx := x - pos.x
	var dz := z - pos.y
	var reach: float = maxf((b.half as Vector2).x, (b.half as Vector2).y) + float(b.edge) + float(b.wobble) + 2.0
	if dx * dx + dz * dz > reach * reach * 2.0:
		return -1.0e9
	var c := cos(float(b.yaw))
	var s := sin(float(b.yaw))
	var u := dx * c - dz * s
	var v := dx * s + dz * c
	var half: Vector2 = b.half
	var r: float = b.corner
	var qx := absf(u) - (half.x - r)
	var qy := absf(v) - (half.y - r)
	var sdf := Vector2(maxf(qx, 0.0), maxf(qy, 0.0)).length() + minf(maxf(qx, qy), 0.0) - r
	sdf += _detail.get_noise_2d(x * 0.9, z * 0.9) * float(b.wobble)
	if sdf >= float(b.edge):
		return -1.0e9
	var t := clampf(sdf / float(b.edge), 0.0, 1.0)
	# Steep mid-face, a slab apron at the foot, a rounded shoulder at the top.
	var k := 1.0 - smoothstep(0.0, 1.0, pow(t, 0.8))
	return float(b.y0) + float(b.height) * k + _detail.get_noise_2d(x * 2.3, z * 2.3) * 0.25 * k * k


## The start crag behind the start wall (the wall slab runs from z = -3 to 0,
## so the crag's front edge is hidden inside it).
func crag_height(x: float, z: float) -> float:
	if z > -2.0:
		return 0.0
	var dx := maxf(absf(x) - CRAG_HALF_WIDTH, 0.0)
	var dz := maxf(-z - CRAG_TOP_DEPTH, 0.0)
	var c := CRAG_TOP - dx * CRAG_SIDE_SLOPE - dz * CRAG_BACK_SLOPE
	if dx > 0.0 or dz > 0.0 or z < -8.0:
		c += _detail.get_noise_2d(x * 1.5, z * 1.5) * 1.5 * smoothstep(-3.0, -10.0, z)
	return maxf(c, 0.0)


## Nearest grid point to a world position (x, z), clamped to the map.
func _grid_index(p: Vector2) -> Vector2i:
	return Vector2i(clampi(roundi((p.x - CENTER.x + SIZE * 0.5) / CELL), 0, CELLS),
		clampi(roundi((p.y - CENTER.y + SIZE * 0.5) / CELL), 0, CELLS))


## Angle a measured from a0 in the direction of the trail, unwrapped.
static func _angle_diff(a: float, a0: float) -> float:
	return wrapf(a - a0, -PI, PI)


## Walk from each cave's valley point into the ridge to find the mouth, and
## cut the terrain away there.
func _find_caves() -> void:
	cave_mouths.clear()
	holes.resize(CELLS * CELLS)
	holes.fill(0)
	for c: Array in CAVES:
		var p := Vector2(c[0], c[1])
		var dir := Vector2(c[2], c[3]).normalized()
		var start_h := height_at(p.x, p.y)
		var steps := 0
		while height_at(p.x, p.y) < start_h + 2.0 and steps < 400:
			p += dir
			steps += 1
		var floor_h := height_at(p.x - dir.x * 2.0, p.y - dir.y * 2.0)
		var mouth := Vector3(p.x, floor_h, p.y)
		cave_mouths.append([mouth, Vector3(dir.x, 0, dir.y)])
		# Level the ground in front of the mouth with the tunnel floor.
		var front := p - dir * 6.0
		var lo := _grid_index(front - Vector2(18, 18))
		var hi := _grid_index(front + Vector2(18, 18))
		for iz in range(lo.y, hi.y + 1):
			for ix in range(lo.x, hi.x + 1):
				var gx := CENTER.x - SIZE * 0.5 + ix * CELL
				var gz := CENTER.y - SIZE * 0.5 + iz * CELL
				var dist := Vector2(gx, gz).distance_to(front)
				if dist < 16.0 and (Vector2(gx, gz) - p).dot(dir) < 1.0:
					var k := iz * (CELLS + 1) + ix
					heights[k] = lerpf(heights[k], floor_h, smoothstep(16.0, 10.0, dist))
		# A road tunnel's mouth sits on a shelf; grade a road ramp from it down to the
		# valley so the Shuttle is on a road that reaches the ground.
		if cave_mouths.size() > CAVE_NAMES.size():
			_grade_road(p, dir, floor_h)
		# Cut every cell in front of the tunnel that is lower than its roof.
		var side := Vector2(-dir.y, dir.x)
		var lo2 := _grid_index(p - Vector2(45, 45))
		var hi2 := _grid_index(p + Vector2(45, 45))
		for iz in range(lo2.y, mini(hi2.y + 1, CELLS)):
			for ix in range(lo2.x, mini(hi2.x + 1, CELLS)):
				var cx := CENTER.x - SIZE * 0.5 + (ix + 0.5) * CELL
				var cz := CENTER.y - SIZE * 0.5 + (iz + 0.5) * CELL
				var rel := Vector2(cx, cz) - p
				var along := rel.dot(dir)
				var across := absf(rel.dot(side))
				if along < -4.0 or along > 40.0 or across > Cave.MOUTH_WIDTH * 0.5 + 1.0:
					continue
				var top := maxf(maxf(heights[iz * (CELLS + 1) + ix], heights[iz * (CELLS + 1) + ix + 1]),
					maxf(heights[(iz + 1) * (CELLS + 1) + ix], heights[(iz + 1) * (CELLS + 1) + ix + 1]))
				if top < floor_h + Cave.MOUTH_HEIGHT + 2.0 and along > -1.0:
					holes[iz * CELLS + ix] = 1


## For each RockButte cave: walk in from its plateau until the cliff rises past the tunnel, work out
## how long the tunnel must be so the chamber is buried, and cut the terrain away over the tunnel.
func _find_raised_mouths() -> void:
	raised_mouths.clear()
	var stages := get_node_or_null(stages_path)
	if stages == null:
		return
	for child in stages.get_children():
		var rb := child as RockButte
		if rb == null or rb.kind != RockButte.Kind.CAVE:
			continue
		var w := rb.global_transform * Vector3(0, 0, -1.5)
		var dir3 := -rb.global_basis.z
		var dir := Vector2(dir3.x, dir3.z).normalized()
		var side := Vector2(-dir.y, dir.x)
		var p := Vector2(w.x, w.z)
		var floor_h := height_at(p.x, p.y)
		var steps := 0
		while height_at(p.x, p.y) < floor_h + 2.0 and steps < 200:
			p += dir * 0.5
			steps += 1
		# The tunnel runs on until the ground over the whole chamber is above its roof.
		var length := 10.0
		while length < 34.0:
			var low := 1.0e9
			for k in [-RockButte.CHAMBER_HALF - 1.0, 0.0, RockButte.CHAMBER_HALF + 1.0]:
				for a in [0.0, RockButte.CHAMBER_DEPTH]:
					var q: Vector2 = p + dir * (length + a) + side * k
					low = minf(low, height_at(q.x, q.y))
			if low >= floor_h + RockButte.CHAMBER_HEIGHT + 2.5:
				break
			length += 1.0
		raised_mouths[rb] = {"pos": Vector3(p.x, floor_h, p.y), "dir": Vector3(dir.x, 0, dir.y), "length": length}
		_cut_tunnel_holes(p, dir, floor_h, RockButte.TUNNEL_HALF, RockButte.TUNNEL_HEIGHT, length + 1.0)


## Cuts the terrain away over a tunnel: every cell in front of the mouth and along its length that is
## lower than the tunnel's roof.
func _cut_tunnel_holes(p: Vector2, dir: Vector2, floor_h: float, half_width: float, tunnel_h: float, length: float) -> void:
	var side := Vector2(-dir.y, dir.x)
	var lo := _grid_index(p - Vector2(length + 10.0, length + 10.0))
	var hi := _grid_index(p + Vector2(length + 10.0, length + 10.0))
	for iz in range(lo.y, mini(hi.y + 1, CELLS)):
		for ix in range(lo.x, mini(hi.x + 1, CELLS)):
			var cx := CENTER.x - SIZE * 0.5 + (ix + 0.5) * CELL
			var cz := CENTER.y - SIZE * 0.5 + (iz + 0.5) * CELL
			var rel := Vector2(cx, cz) - p
			var along := rel.dot(dir)
			var across := absf(rel.dot(side))
			if along < -1.0 or along > length or across > half_width + 1.0:
				continue
			var top := maxf(maxf(heights[iz * (CELLS + 1) + ix], heights[iz * (CELLS + 1) + ix + 1]),
				maxf(heights[(iz + 1) * (CELLS + 1) + ix], heights[(iz + 1) * (CELLS + 1) + ix + 1]))
			if top < floor_h + tunnel_h + 2.0:
				holes[iz * CELLS + ix] = 1


## Shapes the ground along the road out of a road tunnel at p (out = -dir) into a ramp
## that slopes from the tunnel floor down (or up) to the natural ground ROAD_RAMP m away.
func _grade_road(p: Vector2, dir: Vector2, floor_h: float) -> void:
	var out := -dir
	var side := Vector2(-dir.y, dir.x)
	var h_end := height_at(p.x + out.x * ROAD_RAMP, p.y + out.y * ROAD_RAMP)
	var lo := _grid_index(Vector2(minf(p.x, p.x + out.x * ROAD_RAMP), minf(p.y, p.y + out.y * ROAD_RAMP)) - Vector2(14, 14))
	var hi := _grid_index(Vector2(maxf(p.x, p.x + out.x * ROAD_RAMP), maxf(p.y, p.y + out.y * ROAD_RAMP)) + Vector2(14, 14))
	for iz in range(lo.y, hi.y + 1):
		for ix in range(lo.x, hi.x + 1):
			var gx := CENTER.x - SIZE * 0.5 + ix * CELL
			var gz := CENTER.y - SIZE * 0.5 + iz * CELL
			var rel := Vector2(gx, gz) - p
			var along := rel.dot(out)
			if along < 6.0 or along > ROAD_RAMP + 10.0:
				continue
			var w := 1.0 - smoothstep(5.0, 12.0, absf(rel.dot(side)))
			if w <= 0.0:
				continue
			var target := lerpf(floor_h, h_end, smoothstep(8.0, ROAD_RAMP, along))
			var k := iz * (CELLS + 1) + ix
			heights[k] = lerpf(heights[k], target, w)


func _build_chunks(yielding: bool = false) -> void:
	var mat := _terrain_material()
	var per_side := CELLS / CHUNK
	for cz in per_side:
		for cx in per_side:
			_build_chunk(cx, cz, mat)
		if yielding and cz % 2 == 1:
			await _step(true, 0.3 + 0.32 * float(cz) / per_side, "Laying the ground")


## Vertices and triangles for one chunk, sampling every `step`th grid point.
## Returns [arrays, collision faces].
func _chunk_arrays(cx: int, cz: int, step: int) -> Array:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var x0 := CENTER.x - SIZE * 0.5
	var z0 := CENTER.y - SIZE * 0.5
	var n_cells := CHUNK / step
	var side := n_cells + 1
	var row := CELLS + 1
	for j in side:
		for i in side:
			var ix := cx * CHUNK + i * step
			var iz := cz * CHUNK + j * step
			var h := heights[iz * row + ix]
			var hl := heights[iz * row + maxi(ix - step, 0)]
			var hr := heights[iz * row + mini(ix + step, CELLS)]
			var hd := heights[maxi(iz - step, 0) * row + ix]
			var hu := heights[mini(iz + step, CELLS) * row + ix]
			var n := Vector3(hl - hr, 2.0 * CELL * step, hd - hu).normalized()
			var x := x0 + ix * CELL
			var z := z0 + iz * CELL
			verts.append(Vector3(x, h, z))
			normals.append(n)
			colors.append(_ground_color(x, z, h, n.y))
	var indices := PackedInt32Array()
	var faces := PackedVector3Array()
	for j in n_cells:
		for i in n_cells:
			if step == 1 and holes[(cz * CHUNK + j) * CELLS + cx * CHUNK + i] == 1:
				continue
			var a := j * side + i
			var b := a + 1
			var c := a + side
			var d := c + 1
			# Split each cell along the diagonal that follows the slope better.
			if absf(verts[a].y - verts[d].y) < absf(verts[b].y - verts[c].y):
				indices.append_array([a, b, d, a, d, c])
			else:
				indices.append_array([a, b, c, b, d, c])
	for k in indices:
		faces.append(verts[k])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	return [arrays, faces]


func _chunk_has_holes(cx: int, cz: int) -> bool:
	for j in CHUNK:
		for i in CHUNK:
			if holes[(cz * CHUNK + j) * CELLS + cx * CHUNK + i] == 1:
				return true
	return false


func _build_chunk(cx: int, cz: int, mat: Material) -> void:
	var full := _chunk_arrays(cx, cz, 1)
	var indices: PackedInt32Array = full[0][Mesh.ARRAY_INDEX]
	if indices.is_empty():
		return
	var faces: PackedVector3Array = full[1]
	var has_holes := _chunk_has_holes(cx, cz)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, full[0])
	var mi := MeshInstance3D.new()
	mi.name = "Chunk_%d_%d" % [cx, cz]
	mi.mesh = mesh
	mi.material_override = mat
	if not has_holes:
		# Far away the chunk is drawn with a quarter of the triangles (see LOD_DISTANCE).
		mi.visibility_range_end = LOD_DISTANCE
		var lo := MeshInstance3D.new()
		lo.name = "ChunkFar_%d_%d" % [cx, cz]
		var lo_mesh := ArrayMesh.new()
		lo_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _chunk_arrays(cx, cz, 2)[0])
		lo.mesh = lo_mesh
		lo.material_override = mat
		lo.visibility_range_begin = LOD_DISTANCE
		add_child(lo)
	add_child(mi)
	if not Engine.is_editor_hint():
		_add_collision(cx, cz, faces)


func _add_collision(cx: int, cz: int, faces: PackedVector3Array) -> void:
	var body := StaticBody3D.new()
	body.name = "Collision_%d_%d" % [cx, cz]
	body.collision_layer = 1 | EDGE_LAYER
	var shape := CollisionShape3D.new()
	var tri := ConcavePolygonShape3D.new()
	# Triangles are wound clockwise from above (Godot's front faces).
	tri.set_faces(faces)
	tri.backface_collision = true
	shape.shape = tri
	body.add_child(shape)
	add_child(body)


func _build_caves() -> void:
	caves.clear()
	shuttles.clear()
	for i in cave_mouths.size():
		if i >= CAVE_NAMES.size():
			var tunnel := RoadTunnel.new()
			var def := SHUTTLE_DRIVERS[(i - CAVE_NAMES.size()) % SHUTTLE_DRIVERS.size()]
			tunnel.name = "ShuttleTunnel%d" % (i - CAVE_NAMES.size() + 1)
			tunnel.driver_name = def.name
			tunnel.driver_tone = def.tone
			tunnel.seed_value = seed_value + i
			var m: Vector3 = cave_mouths[i][0]
			var d: Vector3 = cave_mouths[i][1]
			tunnel.transform = Transform3D(Basis.looking_at(d, Vector3.UP), m)
			add_child(tunnel)
			shuttles.append(tunnel)
			continue
		var cave := Cave.new()
		cave.name = "Cave%d" % (i + 1)
		cave.cave_name = CAVE_NAMES[i]
		cave.seed_value = seed_value + i
		var mouth: Vector3 = cave_mouths[i][0]
		var dir: Vector3 = cave_mouths[i][1]
		# Local -z goes into the ridge; the mouth faces back out (+z).
		cave.transform = Transform3D(Basis.looking_at(dir, Vector3.UP), mouth)
		add_child(cave)
		caves.append(cave)


## Invisible walls at the very edge, behind the ridge crest. Not climbable.
func _build_edge_walls() -> void:
	if Engine.is_editor_hint():
		return
	var half := SIZE * 0.5
	for k in 4:
		var body := StaticBody3D.new()
		body.collision_layer = 1 | EDGE_LAYER
		body.add_to_group(Climber.NO_CLIMB)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(SIZE + 20.0, 800.0, 10.0) if k < 2 else Vector3(10.0, 800.0, SIZE + 20.0)
		shape.shape = box
		body.add_child(shape)
		var off := [Vector3(0, 0, -half - 5.0), Vector3(0, 0, half + 5.0), Vector3(-half - 5.0, 0, 0), Vector3(half + 5.0, 0, 0)][k] as Vector3
		body.position = Vector3(CENTER.x, 300.0, CENTER.y) + off
		add_child(body)


## Warm canyon colours: grassy valley, sandy plateaus, banded sandstone cliffs.
func _ground_color(x: float, z: float, h: float, up: float) -> Color:
	var flatness := smoothstep(0.55, 0.85, up)
	# Rock bands by height on steep ground.
	var bands: Array[Color] = [Color("e39a68"), Color("f0b88c"), Color("d98256"), Color("eba878"), Color("cf7a55")]
	var band := bands[int(h / 7.0) % bands.size()]
	var rock := band.lerp(Color("c96f4a"), clampf(_detail.get_noise_2d(x * 3.0, h) * 0.5 + 0.2, 0.0, 0.6))
	var grass := Color("b9a35a").lerp(Color("8f9a4c"), clampf(_noise.get_noise_2d(x * 3.0, z * 3.0) + 0.5, 0.0, 1.0))
	var sand := Color("e2b47e")
	var ground := grass.lerp(sand, smoothstep(20.0, 60.0, h))
	return rock.lerp(ground, flatness)


func _terrain_material() -> Material:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/terrain/terrain.gdshader") as Shader
	mat.set_shader_parameter("ground_tex", load("res://assets/terrain/arid_red_earth/red_earth_01_1024.jpg"))
	mat.set_shader_parameter("ground_nrm", load("res://assets/terrain/arid_red_earth/red_earth_01_1024_n.jpg"))
	mat.set_shader_parameter("rock_tex", load(MapKit.DUSTY_ROCK))
	return mat
