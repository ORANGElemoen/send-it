class_name LostGear
extends Node3D
## Forgotten and lost things scattered over the world, each one a loot spot:
## an abandoned pack, a collapsed bivvy, a crashed camera drone, a dropped rope,
## an old stove, a crash pad someone left behind. Better finds higher up:
## valley tier 1, Lower Shelf 1-2, Middle Terraces 2, High Camp 2-3. The climbing
## routes and the caves still hold the best loot. Built by WorldTerrain.

## How many spots on each part of the map: valley, shelf, terraces, High Camp.
const COUNTS: Array[int] = [26, 16, 12, 8]
## Pieces of gear are only drawn this close (they are small).
const DRAW_RANGE := 120.0
const KINDS: Array[StringName] = [&"pack", &"bivvy", &"drone", &"rope", &"stove", &"pad"]

var spots: Array[Vector3] = []
var _terrain: WorldTerrain
var _rng := RandomNumberGenerator.new()


func build(terrain: WorldTerrain, forest: Forest) -> void:
	_terrain = terrain
	_rng.seed = terrain.seed_value + 99
	spots.clear()
	var want := COUNTS.duplicate()
	var tries := 0
	var half := WorldTerrain.SIZE * 0.5 - 30.0
	while tries < 20000 and (want[0] + want[1] + want[2] + want[3]) > 0:
		tries += 1
		var x := WorldTerrain.CENTER.x + _rng.randf_range(-half, half)
		var z := WorldTerrain.CENTER.y + _rng.randf_range(-half, half)
		var band := terrain.level_at(x, z) + 1  # 0 valley .. 4 summit
		if band > 3 or want[band] <= 0:
			continue
		if not forest._free(x, z, 3.0) or not forest._flat_enough(x, z, 0.85):
			continue
		var pos := Vector3(x, terrain.height_at(x, z), z)
		if _too_close(pos) or not _level_round(terrain, pos):
			continue
		want[band] -= 1
		spots.append(pos)
		_add_spot(pos, band)


## No cliff edge or drop within reach of the find (the gear and what lies beside it).
func _level_round(terrain: WorldTerrain, pos: Vector3) -> bool:
	for d: Vector2 in [Vector2(1.8, 0), Vector2(-1.8, 0), Vector2(0, 1.8), Vector2(0, -1.8),
			Vector2(1.3, 1.3), Vector2(-1.3, 1.3), Vector2(1.3, -1.3), Vector2(-1.3, -1.3)]:
		if absf(terrain.height_at(pos.x + d.x, pos.z + d.y) - pos.y) > 0.6:
			return false
	return true


func _too_close(pos: Vector3) -> bool:
	for p in spots:
		if p.distance_to(pos) < 35.0:
			return true
	return false


func _add_spot(pos: Vector3, band: int) -> void:
	var tier := 1
	match band:
		1: tier = 1 if _rng.randf() < 0.6 else 2
		2: tier = 2
		3: tier = 2 if _rng.randf() < 0.5 else 3
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = _rng.randf_range(0, TAU)
	add_child(root)
	var kind: StringName = KINDS[_rng.randi() % KINDS.size()]
	match kind:
		&"pack": _pack(root)
		&"bivvy": _bivvy(root)
		&"drone": _drone(root)
		&"rope": _rope(root)
		&"stove": _stove(root)
		&"pad": _pad(root)
	# (loot_spot picks the item from the spot's position, so vary it a little.)
	var offset := Vector3(_rng.randf_range(0.7, 1.1), 0, _rng.randf_range(0.4, 0.8))
	var spot := MapKit.loot_spot(root, offset, tier)
	# The find lies on the real ground beside the gear, however the slope falls away, whatever
	# item the shuffle puts in it: the lowest ground within a hand's reach.
	var at := Vector2(pos.x, pos.z) + Vector2(offset.x, offset.z).rotated(-root.rotation.y)
	var low := _terrain.height_at(at.x, at.y)
	for d: Vector2 in [Vector2(0.3, 0), Vector2(-0.3, 0), Vector2(0, 0.3), Vector2(0, -0.3)]:
		low = minf(low, _terrain.height_at(at.x + d.x, at.y + d.y))
	spot.position.y = low - pos.y


## A climber's stash: a small cairn of stacked stones with a pack leaned on it.
func _pack(p: Node3D) -> void:
	_kenney(p, "stone_tallA", Vector3(-0.9, 0, 0), 0.0, 1.6)
	_kenney(p, "stone_smallA", Vector3(-0.45, 0, 0.35), 1.0, 2.0)
	_kenney(p, "stone_smallFlatA", Vector3(-1.3, 0, 0.3), 2.0, 2.2)
	var pack := MapKit.camp_prop(p, "backpack", Vector3(-0.7, 0, 0.9), 0.9, 0.4)
	if pack != null:
		pack.rotation.z = -0.2


## A small tent left up beside a cold stone fire ring and a log to sit on.
func _bivvy(p: Node3D) -> void:
	var name := "tent_smallOpen" if _rng.randf() < 0.5 else "tent_smallClosed"
	_kenney(p, name, Vector3(-0.9, 0, 0), -PI * 0.5, 2.0)  # its door is on -Z: face the fire ring at +x
	_kenney(p, "campfire_stones", Vector3(0.7, 0, -0.3), 0.0, 2.0)
	_kenney(p, "log", Vector3(1.2, 0, 0.5), 1.2, 2.2)


## A camp fire pit with a pot and a pile of logs, left on flat ground.
func _stove(p: Node3D) -> void:
	_kenney(p, "campfire_logs", Vector3(-0.6, 0, 0), 0.0, 2.0)
	_kenney(p, "pot_large", Vector3(-0.1, 0, 0.5), 0.5, 2.0)
	_kenney(p, "log_stack", Vector3(0.6, 0, -0.5), 0.3, 1.8)


## A Kenney Nature Kit model (CC0) standing on the ground at pos.
func _kenney(parent: Node3D, model: String, pos: Vector3, rot_y: float, scl: float) -> void:
	var packed := load("res://assets/nature/kenney_nature_kit/" + model + ".glb") as PackedScene
	if packed == null:
		return
	var node := packed.instantiate() as Node3D
	node.position = pos
	node.rotation.y = rot_y
	node.scale = Vector3.ONE * scl
	parent.add_child(node)
	# Each model drops onto the ground under itself, so a fire ring or log on a slope doesn't hover.
	var at := node.global_position
	node.global_position.y = _terrain.height_at(at.x, at.z) - 0.04


## A camera drone that came down hard: body, four arms, a snapped rotor.
func _drone(p: Node3D) -> void:
	var tilt := Node3D.new()
	tilt.position = Vector3(-0.5, 0.12, 0)
	tilt.rotation = Vector3(0.35, 0.0, -0.2)
	p.add_child(tilt)
	_mesh(tilt, _box(Vector3(0.36, 0.12, 0.36)), Vector3.ZERO, Color("dcdcd8"))
	_mesh(tilt, _box(Vector3(0.12, 0.1, 0.1)), Vector3(0, -0.08, 0.17), Color("1f1d1c"))  # camera
	for i in 4:
		var a := PI * 0.25 + i * PI * 0.5
		var arm := _mesh(tilt, _box(Vector3(0.05, 0.04, 0.42)), Vector3(sin(a) * 0.3, 0, cos(a) * 0.3), Color("3a3a3a"))
		arm.rotation.y = a
		if i != 2:
			_mesh(tilt, _cyl(0.17, 0.01), Vector3(sin(a) * 0.48, 0.05, cos(a) * 0.48), Color("2a2a2a"))
	var snapped := _mesh(p, _cyl(0.17, 0.01), Vector3(0.6, 0.01, -0.5), Color("2a2a2a"))
	snapped.rotation.z = 0.1


## A rope coil someone dropped, with a carabiner.
func _rope(p: Node3D) -> void:
	var col: Color = [Color("e4572e"), Color("2fb89a"), Color("f2c14e")][_rng.randi() % 3]
	for i in 3:
		var torus := TorusMesh.new()
		torus.inner_radius = 0.26 - i * 0.02
		torus.outer_radius = 0.33 - i * 0.02
		_mesh(p, torus, Vector3(-0.4, 0.04 + i * 0.05, 0), col)
	var biner := TorusMesh.new()
	biner.inner_radius = 0.035
	biner.outer_radius = 0.05
	var b := _mesh(p, biner, Vector3(-0.05, 0.03, 0.3), Color("c8c8c0"), 0.7)
	b.rotation.x = PI * 0.5


## A crash pad someone left behind (it still works).
func _pad(p: Node3D) -> void:
	MapKit.crash_pad(p, Vector3(-1.0, 0, 0), 0.0, _rng.randi())


func _mesh(parent: Node3D, mesh: Mesh, pos: Vector3, col: Color, metal := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := MapKit.flat(col)
	mat.metallic = metal
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = DRAW_RANGE
	mi.visibility_range_end_margin = 10.0
	parent.add_child(mi)
	return mi


func _box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


func _cyl(radius: float, height: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = height
	return m
