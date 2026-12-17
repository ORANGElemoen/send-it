@tool
class_name TrailheadBuilder
extends Node3D
## Builds the Getting Started area in code: a narrow sandstone gully you walk
## up, one station at a time. Start camp, a fallen log to jump, a low practice
## wall to climb, a weapons range with a training dummy, and Dusty's van at the
## far end. No signs: the props and the tutorial card do the talking.
##
## The gully runs from the start (+z) towards -z. getting_started.gd reads the
## constants below to know where each station is.

const PROPS := "res://assets/props/fantasy_props_megakit/"
const VILLAGE := "res://assets/props/medieval_village_megakit/"
const DUNGEON := "res://assets/third_party/kaykit_dungeon_remastered/"
const FURNITURE := "res://assets/third_party/kaykit_furniture_bits/"

## Half the width of the gully floor.
const HALF_WIDTH := 7.0
const START_Z := 11.0
const END_Z := -80.0
const SPAWN := Vector3(0, 0.05, 6)
## The fallen log you jump over.
const LOG_Z := -10.0
const LOG_HEIGHT := 0.55
## The practice wall: its face is at WALL_Z, its flat top is WALL_HEIGHT up and
## runs back to WALL_BACK_Z, then a ramp leads down to RAMP_END_Z.
const WALL_Z := -20.0
const WALL_HEIGHT := 4.5
const WALL_BACK_Z := -29.0
const RAMP_END_Z := -37.5
## Where you stand to throw and shoot, and the dummy.
const RANGE_Z := -44.0
const DUMMY_POS := Vector3(0, 0, -55.0)
## Rocks to pick up (press E on them) and the flare pistol, at the range.
const ROCK_SPOTS: Array[Vector3] = [Vector3(-3.2, 0, RANGE_Z + 1.6), Vector3(-2.2, 0, RANGE_Z + 2.4),
	Vector3(1.9, 0, RANGE_Z + 2.4), Vector3(2.5, 0, RANGE_Z + 1.6)]
const FLARE_PISTOL_SPOT := Vector3(3.6, 0, RANGE_Z + 0.5)
const VAN_POS := Vector3(0, 0, -68.0)

const TIMBER := Color("a8714a")
const TIMBER_DARK := Color("7a4e34")
const CREAM := Color("f3e9dc")
const TEAL := Color("4fb2a8")
const CORAL := Color("e4572e")
const LAVENDER := Color("a98bc9")
const YELLOW := Color("f2c14e")

@export var seed_value: int = 7:
	set(value):
		seed_value = value
		if is_inside_tree():
			_build()

var rng := RandomNumberGenerator.new()


func _ready() -> void:
	_build()


func _build() -> void:
	for child in get_children():
		child.queue_free()
	rng.seed = seed_value
	_environment()
	_gully()
	_start_camp()
	_fallen_log()
	_practice_wall()
	_weapons_range()
	_van_stop()
	_greenery()


# --- Stations -------------------------------------------------------------------

## Tall sandstone sides you can't climb out of, broken into uneven blocks.
func _gully() -> void:
	var z := START_Z + 2.0
	var i := 0
	while z > END_Z - 4.0:
		var length := rng.randf_range(7.0, 11.0)
		for side: float in [-1.0, 1.0]:
			var height := rng.randf_range(9.0, 14.0)
			var depth := rng.randf_range(4.0, 6.0)
			var x := side * (HALF_WIDTH + depth * 0.5 + rng.randf_range(-0.4, 0.6))
			var tint: Color = MapKit.SAND[(i + (1 if side > 0 else 0)) % MapKit.SAND.size()]
			_no_climb(MapKit.block(self, Vector3(depth, height, length + 0.6), Vector3(x, height * 0.5, z - length * 0.5), rng.randf_range(-0.06, 0.06), tint))
			# A darker band of strata near the top.
			MapKit.block(self, Vector3(depth + 0.1, 0.9, length + 0.7), Vector3(x, height - 1.6, z - length * 0.5), 0.0, MapKit.SAND[3])
		z -= length
		i += 1
	# Close the two ends.
	_no_climb(MapKit.block(self, Vector3(HALF_WIDTH * 2 + 8, 12, 4), Vector3(0, 6, START_Z + 2.0), 0.0, MapKit.SAND[1]))
	_no_climb(MapKit.block(self, Vector3(HALF_WIDTH * 2 + 8, 12, 4), Vector3(0, 6, END_Z - 2.0), 0.0, MapKit.SAND[4]))
	# A path of flat stones up the middle.
	var pz := SPAWN.z - 1.5
	while pz > END_Z + 6:
		if pz > WALL_Z + 1.0 or pz < RAMP_END_Z - 1.0:
			MapKit.prop(self, "RockPath_Round_Wide", Vector3(rng.randf_range(-0.5, 0.5), 0.02, pz), rng.randf_range(0, TAU), Vector3.ONE * 0.9)
		pz -= rng.randf_range(1.4, 2.0)


## Where you wake up: a tent, a cold fire ring, kit stacked by the door.
func _start_camp() -> void:
	MapKit.tent(self, Vector3(-4.4, 0, 6.5), 0.5, TEAL, 2.6)
	# Fire ring.
	var fire := Vector3(2.6, 0, 5.0)
	for i in 9:
		var a := TAU * i / 9.0
		MapKit.prop(self, "Pebble_Round_%d" % (1 + i % 3), fire + Vector3(sin(a), 0, cos(a)) * 0.8, a, Vector3.ONE * 0.7)
	for i in 3:
		var log := _cylinder(0.08, 1.0, fire + Vector3(0, 0.1, 0), TIMBER_DARK)
		log.rotation = Vector3(PI * 0.5, i * PI / 3.0, 0)
	_asset(PROPS + "Stool.gltf", fire + Vector3(1.4, 0, 0.6), 0.6, Vector3.ONE, "box")
	_asset(PROPS + "Bucket_Wooden_1.gltf", fire + Vector3(-1.3, 0, -0.9), 0.0, Vector3.ONE)
	# Crates by the tent, properly stacked: the crate is 0.88 m tall.
	_crate_stack(Vector3(-5.6, 0, 3.6), 0.3, [1.0, 0.8])
	_asset(PROPS + "Barrel.gltf", Vector3(-6.0, 0, 2.2), 0.0, Vector3.ONE, "hull")
	_asset(PROPS + "Bag.gltf", Vector3(-3.4, 0, 4.4), 1.2, Vector3.ONE * 0.8)
	_asset(PROPS + "Rope_2.gltf", Vector3(-3.1, 0.02, 5.0), 0.0, Vector3.ONE * 0.8)
	_lantern(Vector3(-2.8, 0, 7.4))


## A fallen tree trunk across the whole gully: jump it (or climb on).
func _fallen_log() -> void:
	var length := HALF_WIDTH * 2.0 + 1.0
	var r := LOG_HEIGHT * 0.5
	var trunk := _cylinder(r, length, Vector3(0, r, LOG_Z), TIMBER)
	trunk.rotation.z = PI * 0.5
	# Bark rings and a broken stump at one end.
	for x: float in [-4.5, -1.2, 2.6, 5.4]:
		var ring := _cylinder(r + 0.02, 0.12, Vector3(x, r, LOG_Z), TIMBER_DARK)
		ring.rotation.z = PI * 0.5
	if not Engine.is_editor_hint():
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(length, LOG_HEIGHT, LOG_HEIGHT)
		shape.shape = bs
		body.add_child(shape)
		body.position = Vector3(0, r, LOG_Z)
		body.add_to_group(Climber.NO_CLIMB)
		add_child(body)
	MapKit.prop(self, "DeadTree_2", Vector3(HALF_WIDTH - 0.6, 0, LOG_Z - 0.8), 2.2, Vector3.ONE * 0.9)
	MapKit.prop(self, "Bush_Common", Vector3(-HALF_WIDTH + 0.9, 0, LOG_Z + 0.9), 0.0, Vector3.ONE * 0.9)


## A low wall across the gully with an easy route (big teal jugs), a flat top
## and a ramp down the far side. Rest of the face is bare rock.
func _practice_wall() -> void:
	var depth := WALL_Z - WALL_BACK_Z
	var width := HALF_WIDTH * 2.0 + 2.0
	MapKit.block(self, Vector3(width, WALL_HEIGHT + 0.5, depth), Vector3(0, (WALL_HEIGHT - 0.5) * 0.5, WALL_Z - depth * 0.5), 0.0, MapKit.SAND[0])
	MapKit.block(self, Vector3(width + 0.04, 0.8, depth + 0.04), Vector3(0, WALL_HEIGHT - 0.4, WALL_Z - depth * 0.5), 0.0, MapKit.SAND[3])
	var face := ClimbFace.new()
	face.route_name = "First Steps"
	face.grade = 1
	face.width = 5.0
	face.height = WALL_HEIGHT
	face.seed_value = 3
	face.position = Vector3(0, 0, WALL_Z + 0.02)
	add_child(face)
	# A notice board beside the route with the logo pinned to it, standing just in
	# front of the wall on two posts under a little roof.
	_notice_board(Vector3(-4.6, 0, WALL_Z + 0.7))
	# Crash pads at the foot of the route.
	for i in 3:
		_box(Vector3(1.7, 0.12, 1.2), Vector3(-1.9 + i * 1.9, 0.06, WALL_Z + 0.9), [TEAL, CORAL, LAVENDER][i], false)
	# Chalk bucket and a coil of rope beside the pads.
	_asset(PROPS + "Bucket_Metal.gltf", Vector3(3.6, 0, WALL_Z + 1.0), 0.0, Vector3.ONE * 0.9)
	_asset(PROPS + "Rope_3.gltf", Vector3(-3.8, 0.02, WALL_Z + 1.2), 0.7, Vector3.ONE * 0.9)
	# The ramp down the far side, and a flag on top so you know where you're going.
	MapKit.ramp(self, Vector3(0, WALL_HEIGHT, WALL_BACK_Z), Vector3(0, 0, RAMP_END_Z), 5.0, MapKit.SAND[1])
	MapKit.flag(self, Vector3(4.2, WALL_HEIGHT, WALL_Z - 2.0), MapKit.GRADE_COLORS[1], 2.6)
	for x: float in [-5.5, 5.6]:
		MapKit.prop(self, MapKit.ROCKS[rng.randi() % 3], Vector3(x, WALL_HEIGHT - 0.3, WALL_BACK_Z + 1.4), rng.randf_range(0, TAU), Vector3.ONE * rng.randf_range(0.9, 1.3), "hull")


## A freestanding wooden notice board (posts, frame, roof) with the VERTEX logo on its
## front, facing +z. `at` is on the ground in front of its posts.
func _notice_board(at: Vector3) -> void:
	for x: float in [-0.85, 0.85]:
		MapKit.box(self, Vector3(0.12, 2.3, 0.12), at + Vector3(x, 1.15, 0), TIMBER_DARK, 0.0, true, false)
	MapKit.box(self, Vector3(1.9, 1.35, 0.06), at + Vector3(0, 1.45, 0), TIMBER, 0.0, false, false)
	for y: float in [-1.0, 1.0]:
		MapKit.box(self, Vector3(2.0, 0.07, 0.1), at + Vector3(0, 1.45 + y * 0.69, 0.01), TIMBER_DARK, 0.0, false, false)
	var roof := MapKit.box(self, Vector3(2.3, 0.06, 0.6), at + Vector3(0, 2.38, 0.05), Color("e4572e"), 0.0, false, false)
	roof.rotation.x = 0.3
	VertexLogo.stick(self, at + Vector3(0, 1.45, 0.03), Vector3.BACK, 1.15)


## The range: a weapon rack and table where you stand (the rocks and the flare
## pistol to pick up lie on the floor between them), a training dummy on a
## sand patch at the far end, with a backstop of crates and barrels.
func _weapons_range() -> void:
	# Your end: rack with spare axes, table with rocks and the flare box.
	_asset(PROPS + "WeaponStand.gltf", Vector3(-5.0, 0, RANGE_Z + 1.0), PI * 0.5, Vector3.ONE, "box")
	# The same ice axe model as the one in your hand, not the pack's bronze pickaxe.
	var spare_axe := LootModel.build(&"climbing_axe")
	spare_axe.position = Vector3(-5.0, 0.9, RANGE_Z + 1.6)
	spare_axe.rotation = Vector3(PI * 0.5, 0.4, 0.0)
	spare_axe.scale = Vector3.ONE * 1.8
	add_child(spare_axe)
	_asset(PROPS + "Table_Large.gltf", Vector3(5.0, 0, RANGE_Z + 1.0), PI * 0.5, Vector3.ONE * 0.8, "box")
	_asset(DUNGEON + "box_small_decorated.glb", Vector3(5.0, 0.66, RANGE_Z + 2.0), 0.2, Vector3.ONE * 0.4)
	# A line of stones on the floor: stand here.
	for i in 7:
		MapKit.prop(self, "Pebble_Square_%d" % (1 + i % 3), Vector3(-3.0 + i * 1.0, 0, RANGE_Z - 0.5), rng.randf_range(0, TAU), Vector3(1.2, 0.5, 1.2))
	# Sand patch the dummy stands on.
	var patch := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 2.6
	disc.bottom_radius = 2.6
	disc.height = 0.03
	patch.mesh = disc
	patch.position = DUMMY_POS + Vector3(0, 0.015, 0)
	patch.material_override = MapKit.flat(Color("c99a70"))
	add_child(patch)
	# Backstop behind the dummy: stacked crates and barrels, all resting on
	# the ground or on each other.
	var back := DUMMY_POS.z - 3.6
	_crate_stack(Vector3(-3.0, 0, back), 0.1, [1.0, 1.0, 0.85])
	_crate_stack(Vector3(-1.9, 0, back - 0.2), -0.2, [1.0])
	_crate_stack(Vector3(2.2, 0, back), 0.25, [1.0, 0.9])
	_asset(DUNGEON + "crates_stacked.glb", Vector3(-5.2, 0, back + 0.6), 0.4, Vector3.ONE * 0.9, "box")
	_asset(DUNGEON + "barrel_small_stack.glb", Vector3(4.6, 0, back + 0.4), -0.3, Vector3.ONE, "box")
	_asset(PROPS + "Barrel.gltf", Vector3(0.2, 0, back - 0.1), 0.0, Vector3.ONE, "hull")
	_asset(PROPS + "Barrel.gltf", Vector3(1.0, 0, back + 0.2), 0.9, Vector3.ONE, "hull")
	for i in 4:
		_asset(VILLAGE + "Prop_WoodenFence_Single.gltf", Vector3(-5.0 + i * 2.1, 0, back - 1.6), 0.0, Vector3.ONE)
	_lantern(Vector3(-HALF_WIDTH + 0.8, 0, RANGE_Z - 4.0))
	_lantern(Vector3(HALF_WIDTH - 0.8, 0, DUMMY_POS.z + 2.0))


## Dusty's van at the end of the gully (same paint as the one in Base Camp),
## nose pointing down the track, with gear waiting to be loaded.
func _van_stop() -> void:
	var v := VAN_POS
	var van := Node3D.new()
	van.name = "Van"
	van.position = v
	add_child(van)
	var dark := Color("2f3550")
	_part(van, Vector3(2.2, 1.7, 5.0), Vector3(0, 1.3, 0), CREAM, true)  # body
	_part(van, Vector3(2.22, 0.35, 5.02), Vector3(0, 1.0, 0), CORAL)  # stripe
	_part(van, Vector3(2.0, 0.6, 1.2), Vector3(0, 1.85, -2.0), dark)  # windscreen
	for i in 3:
		_part(van, Vector3(2.24, 0.5, 0.8), Vector3(0, 1.75, 1.6 - i * 1.1), dark)  # side windows
	for z: float in [-1.6, 1.6]:
		for x: float in [-1.05, 1.05]:
			var wheel := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.42
			cyl.bottom_radius = 0.42
			cyl.height = 0.3
			wheel.mesh = cyl
			wheel.rotation.z = PI * 0.5
			wheel.position = Vector3(x, 0.42, z)
			wheel.material_override = MapKit.flat(Color("2a2a30"))
			van.add_child(wheel)
	# Logo on the rear doors, the first thing you see walking up the gully.
	VertexLogo.stick(van, Vector3(0, 1.45, 2.5), Vector3.BACK, 0.9)
	_part(van, Vector3(1.8, 0.08, 3.6), Vector3(0, 2.25, 0.4), TIMBER_DARK)  # roof rack
	_part(van, Vector3(0.9, 0.4, 1.4), Vector3(0.2, 2.5, 1.0), TEAL)  # dry bag
	for z: float in [-2.52, 2.52]:
		_part(van, Vector3(2.0, 0.3, 0.06), Vector3(0, 0.75, z), Color("2a2a30"))  # bumpers
	for x: float in [-0.7, 0.7]:
		var lamp := MeshInstance3D.new()
		var lc := CylinderMesh.new()
		lc.top_radius = 0.12
		lc.bottom_radius = 0.12
		lc.height = 0.04
		lamp.mesh = lc
		lamp.rotation.x = PI * 0.5
		lamp.position = Vector3(x, 1.1, -2.53)
		var lm := MapKit.flat(Color("fff2c0"))
		lm.emission_enabled = true
		lm.emission = Color("fff2c0")
		lamp.material_override = lm
		van.add_child(lamp)
	_asset(PROPS + "Rope_2.gltf", v + Vector3(-0.2, 2.3, -0.5), 0.0, Vector3.ONE * 0.9)
	_asset(PROPS + "Bag.gltf", v + Vector3(-0.4, 2.29, 1.8), 0.5, Vector3.ONE * 0.7)
	# Packed kit beside the van: crates on the ground and one on top.
	_crate_stack(v + Vector3(-2.8, 0, 2.4), 0.2, [0.9, 0.75])
	_asset(PROPS + "Bag.gltf", v + Vector3(-2.6, 0, 0.9), 2.2, Vector3.ONE * 0.8)
	_asset(PROPS + "Barrel.gltf", v + Vector3(2.7, 0, 2.2), 0.0, Vector3.ONE, "hull")
	# A dirt track out through a gap in the far wall.
	var track := _box(Vector3(4.0, 0.02, 12.0), v + Vector3(0, 0.01, -4.0), Color("b98a63"), false)
	(track.material_override as StandardMaterial3D).roughness = 1.0
	_lantern(v + Vector3(-3.8, 0, -1.0))
	_lantern(v + Vector3(3.8, 0, -1.0))


## A box on the van; solid parts block you but can't be climbed.
func _part(parent: Node3D, size: Vector3, pos: Vector3, col: Color, solid := false) -> void:
	var mi := MapKit.box(parent, size, pos, col, 0.0, solid, false)
	mi.name = "Part"


func _greenery() -> void:
	# Kept against the walls and small, so the canopies don't hide the route.
	var spots: Array[Vector3] = [Vector3(-6.2, 0, -3.0), Vector3(6.3, 0, -6.0), Vector3(-6.4, 0, -33.0),
		Vector3(6.4, 0, -73.0), Vector3(6.0, 0, 9.0)]
	for i in spots.size():
		var tree := "TwistedTree_1" if i % 2 == 0 else "TwistedTree_3"
		MapKit.prop(self, tree, spots[i], rng.randf_range(0, TAU), Vector3.ONE * rng.randf_range(0.55, 0.7), "trunk")
	for z: float in [4.0, -4.0, -14.0, -42.0, -50.0, -64.0]:
		for side: float in [-1.0, 1.0]:
			MapKit.scatter(self, rng, ["Grass_Wispy_Short", "Grass_Wispy_Tall", "Plant_1", "Bush_Common"], 4,
				Vector3(side * (HALF_WIDTH - 1.2), 0, z), 0.0, 1.4, 0.6, 1.0)
			MapKit.scatter(self, rng, MapKit.PEBBLES, 3, Vector3(side * (HALF_WIDTH - 1.0), 0, z - 2.0), 0.0, 1.5, 0.7, 1.2)
	for p: Vector3 in [Vector3(-6.0, 0, -45.5), Vector3(6.1, 0, -52.0), Vector3(-6.2, 0, -16.0)]:
		_asset(FURNITURE + "cactus_medium_a.gltf", p, rng.randf_range(0, TAU), Vector3.ONE * 1.4)
	for p: Vector3 in [Vector3(6.2, 0, -15.0), Vector3(-6.2, 0, -66.0)]:
		_asset(FURNITURE + "cactus_medium_b.gltf", p, rng.randf_range(0, TAU), Vector3.ONE * 1.3)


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
	sun.light_energy = 0.8
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	# Low and from the side, so the gully floor gets light and the walls cast shade.
	sun.rotation_degrees = Vector3(-50, 25, 0)
	add_child(sun)


# --- Helpers --------------------------------------------------------------------

## Wooden crates stacked straight up, each one sitting on the one below.
## scales: one per crate, bottom first.
func _crate_stack(at: Vector3, rot_y: float, scales: Array) -> void:
	const CRATE_H := 0.88  # Crate_Wooden.gltf: top of the lid at scale 1
	var y := 0.0
	for i in scales.size():
		var s: float = scales[i]
		_asset(PROPS + "Crate_Wooden.gltf", at + Vector3(0, y + 0.05 * s, 0), rot_y + i * 0.12, Vector3.ONE * s, "box")
		y += CRATE_H * s


func _lantern(pos: Vector3) -> void:
	_cylinder(0.05, 1.8, pos + Vector3(0, 0.9, 0), TIMBER_DARK)
	_box(Vector3(0.5, 0.05, 0.05), pos + Vector3(0.22, 1.78, 0), TIMBER_DARK, false)
	_asset(PROPS + "Lantern_Wall.gltf", pos + Vector3(0.42, 1.25, 0), 0.0, Vector3.ONE * 0.8)
	var light := OmniLight3D.new()
	light.position = pos + Vector3(0.42, 1.45, 0)
	light.light_color = Color("ffb36b")
	light.light_energy = 0.8
	light.omni_range = 4.5
	add_child(light)


func _no_climb(mesh: MeshInstance3D) -> void:
	# MapKit.block adds the body right after the mesh.
	var idx := mesh.get_index() + 1
	if idx < get_child_count() and get_child(idx) is StaticBody3D:
		get_child(idx).add_to_group(Climber.NO_CLIMB)


func _asset(path: String, pos: Vector3, rot_y: float, scl: Vector3, collide: String = "") -> Node3D:
	var packed := load(path) as PackedScene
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
		var points := PackedVector3Array()
		for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
			var xf := Transform3D.IDENTITY
			var n: Node = mi
			while n != node:
				xf = (n as Node3D).transform * xf
				n = n.get_parent()
			if collide == "box":
				var b := mi.get_aabb()
				for c in 8:
					points.append((xf * b.get_endpoint(c)) * scl)
			else:
				for p in mi.mesh.create_convex_shape().points:
					points.append((xf * p) * scl)
		var hull := ConvexPolygonShape3D.new()
		hull.points = points
		shape.shape = hull
		body.add_child(shape)
		body.position = pos
		body.rotation.y = rot_y
		body.add_to_group(Climber.NO_CLIMB)
		add_child(body)
	return node


func _cylinder(radius: float, height: float, pos: Vector3, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = height
	mi.mesh = cyl
	mi.position = pos
	mi.material_override = MapKit.flat(col)
	add_child(mi)
	return mi


func _box(size: Vector3, pos: Vector3, col: Color, solid := true) -> MeshInstance3D:
	return MapKit.box(self, size, pos, col, 0.0, solid, false)
