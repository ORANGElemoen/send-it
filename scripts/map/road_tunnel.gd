@tool
class_name RoadTunnel
extends MapStage
## A road tunnel into the ridge with the Canyon Shuttle parked at its mouth and a driver
## beside it. Pay the driver Bolts to be driven back to Base Camp early (see ShuttleDriver).
## The tunnel is short and ends at a rockslide, so it is only a way out, not a place to
## explore. WorldTerrain puts one at each road mouth and cuts the ridge away in front of it.
##
## Local space like Cave: the mouth's floor is the origin, -z goes into the ridge.

const LENGTH := 24.0
const WALL := 1.5
const ROAD_WIDTH := 5.0
## How far the dirt road runs out of the mouth, over the levelled ground.
const ROAD_OUT := 24.0
const TRUCK := "res://assets/vehicles/kenney_racing/vehicle-truck-yellow.glb"
const TRUCK_SCALE := 1.9
## The tunnel is fully lit up to FADE_START metres in and black from DARK_FROM.
const FADE_START := 3.0
const DARK_FROM := 14.0
const ROCK := Color("8a5a44")

@export var driver_name := "Marlo"
@export var driver_tone := Color("2f7f86")

var driver: ShuttleDriver
var _mat: StandardMaterial3D


func _init() -> void:
	radius = 30.0


func terrain_pads() -> Array[Vector4]:
	return []


func spawn_local() -> Vector3:
	return Vector3(0, 0.1, 12.0)


func _build_stage() -> void:
	stage_name = "%s's Shuttle" % driver_name
	blurb = "A road tunnel. The Canyon Shuttle waits here to take you home, for a fare"
	_mat = MapKit.rock_material(ROCK)
	var w := Cave.MOUTH_WIDTH * 0.5
	var h := Cave.MOUTH_HEIGHT
	var t_len := LENGTH + Cave.PROTRUDE
	var t_mid := Cave.PROTRUDE - t_len * 0.5
	# Floor, roof and walls, poking out of the ridge face by Cave.PROTRUDE.
	_slab(Vector3(Cave.MOUTH_WIDTH + WALL * 2, WALL, t_len), Vector3(0, -WALL * 0.5, t_mid))
	_slab(Vector3(Cave.MOUTH_WIDTH + WALL * 2, WALL, t_len), Vector3(0, h + WALL * 0.5, t_mid))
	for sx: float in [-1.0, 1.0]:
		_slab(Vector3(WALL, h, t_len), Vector3(sx * (w + WALL * 0.5), h * 0.5, t_mid))
	# Back wall, with a rockslide piled against it: the old road is closed beyond here.
	_slab(Vector3(Cave.MOUTH_WIDTH + WALL * 2, h + WALL, WALL), Vector3(0, h * 0.5, -LENGTH - WALL * 0.5))
	for i in 7:
		var p := Vector3(rng.randf_range(-w + 1.0, w - 1.0), 0, -LENGTH + 1.5 + rng.randf_range(0.0, 3.0))
		MapKit.prop(self, "Rock_Medium_%d" % (1 + i % 3), p, rng.randf() * TAU,
			Vector3.ONE * rng.randf_range(1.0, 1.9), "hull")
	_road()
	_lining()
	# Two pairs of lanterns near the mouth light the truck, the driver and the first few
	# metres. Further in the lining fades to black (see _lining), so it reads as a dark road
	# tunnel you can't see the end of. (Compatibility renderer: at most 8 lights touch a mesh.)
	for z in [-3.0, -9.0]:
		for sx: float in [-1.0, 1.0]:
			_lamp(Vector3(sx * (w - 0.5), h - 1.2, z), Color("ffd9a0"), 3.0, 10.0)
	var fill := OmniLight3D.new()
	fill.light_color = Color("ffcf94")
	fill.light_energy = 1.4
	fill.omni_range = 12.0
	fill.position = Vector3(0, h - 1.5, 1.0)
	add_child(fill)
	_veil()
	# Orange timber frame at the mouth.
	for sx: float in [-1.0, 1.0]:
		MapKit.box(self, Vector3(0.5, h + 0.5, 0.5), Vector3(sx * (w + 0.1), (h + 0.5) * 0.5, Cave.PROTRUDE + 0.2), Color("a8714a"), 0.0, true)
	MapKit.box(self, Vector3(Cave.MOUTH_WIDTH + 1.2, 0.5, 0.5), Vector3(0, h + 0.3, Cave.PROTRUDE + 0.2), Color("a8714a"), 0.0, true)
	_shuttle()
	MapKit.flag(self, Vector3(-w - 1.2, 0, 7.0), Color("4fb2a8"), 4.5)


## The inside of the tunnel as one smooth rounded rock lining, so it reads as a bored road
## tunnel and not as a box of slabs with seams at every corner. It sits just inside the slabs
## (which stay as the collision and the outside of the mouth) and hides their inner faces.
func _lining() -> void:
	var w := Cave.MOUTH_WIDTH * 0.5 - 0.03
	var h := Cave.MOUTH_HEIGHT - 0.03
	var spring := 4.2  # where the walls start to curve into the roof
	var ring: Array[Vector2] = []
	ring.append(Vector2(w, 0.0))
	ring.append(Vector2(w, spring))
	var arc := 12
	for i in range(1, arc):
		var a := PI * float(i) / arc
		ring.append(Vector2(cos(a) * w, spring + sin(a) * (h - spring)))
	ring.append(Vector2(-w, spring))
	ring.append(Vector2(-w, 0.0))
	var n := ring.size()
	var z0 := Cave.PROTRUDE
	var z1 := -LENGTH + 0.03
	var steps := 14
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	for j in steps + 1:
		var z := lerpf(z0, z1, float(j) / steps)
		var lit := fade_light(z)
		for k in n:
			var p := ring[k]
			# Gentle lumps, only ever inward, so the lining never pokes through the slabs.
			var lump := 0.0
			if k > 0 and k < n - 1 and j > 0 and j < steps:
				lump = rng.randf_range(0.0, 0.18)
			var inward := Vector2(-p.x, spring - p.y).normalized() if p.y > 0.01 or absf(p.x) > 0.01 else Vector2.ZERO
			if p.y <= 0.0:
				inward = Vector2.ZERO
			verts.append(Vector3(p.x + inward.x * lump, p.y + inward.y * lump, z))
			cols.append(Color(lit, lit, lit))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in steps:
		for k in n - 1:
			var a := j * n + k
			var b := a + 1
			var c := a + n
			var d := c + 1
			for idx: int in [a, b, c, b, d, c]:
				st.set_color(cols[idx])
				st.add_vertex(verts[idx])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Lining"
	mi.mesh = st.commit()
	var lining := _mat.duplicate() as StandardMaterial3D
	lining.cull_mode = BaseMaterial3D.CULL_DISABLED
	lining.vertex_color_use_as_albedo = true
	mi.material_override = lining
	add_child(mi)


## How lit the tunnel is at local z: full at the mouth, fading to black by DARK_FROM.
static func fade_light(z: float) -> float:
	return 1.0 - smoothstep(FADE_START, DARK_FROM, -z)


## A black, unlit curtain across the tunnel where the fade reaches black, so the rockslide
## and the far end are never seen: the tunnel just goes dark.
func _veil() -> void:
	var w := Cave.MOUTH_WIDTH * 0.5
	var mi := MeshInstance3D.new()
	mi.name = "DarkVeil"
	var q := BoxMesh.new()
	q.size = Vector3(w * 2.0, Cave.MOUTH_HEIGHT, 0.1)
	mi.mesh = q
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color.BLACK
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	mi.position = Vector3(0, Cave.MOUTH_HEIGHT * 0.5, -DARK_FROM - 0.5)
	add_child(mi)


## The Canyon Shuttle, nose out, with the driver standing beside it.
func _shuttle() -> void:
	var packed := load(TRUCK) as PackedScene
	if packed != null:
		var pivot := Node3D.new()
		pivot.name = "Shuttle"
		pivot.position = Vector3(1.9, ground_y(1.9, 4.5), 4.5)
		pivot.scale = Vector3.ONE * TRUCK_SCALE
		add_child(pivot)
		pivot.add_child(packed.instantiate())
		for side in [-1.0, 1.0]:
			VertexLogo.stick(pivot, Vector3(1.14 * side, 1.4, -0.1) / TRUCK_SCALE, Vector3(side, 0, 0), 0.7 / TRUCK_SCALE)
		if not Engine.is_editor_hint():
			var body := StaticBody3D.new()
			body.add_to_group(Climber.NO_CLIMB)
			var shape := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = Vector3(2.3, 2.4, 5.3)
			shape.shape = bs
			shape.position = Vector3(0, 1.2, 0)
			body.add_child(shape)
			body.position = pivot.position
			add_child(body)
	if Engine.is_editor_hint():
		return
	driver = ShuttleDriver.new()
	driver.name = "Driver"
	driver.driver_name = driver_name
	driver.tone = driver_tone
	driver.position = Vector3(-1.3, ground_y(-1.3, 4.0), 4.0)
	add_child(driver)
	driver.build()
	driver.rotation.y = 0.5


## The dirt road as a ribbon that follows the ground, from inside the tunnel out along the
## ramp the terrain was graded to (WorldTerrain._grade_road), so it always meets the ground.
func _road() -> void:
	# Two meshes, so the lanterns in the tunnel light the tunnel's floor: the Compatibility
	# renderer only lets a few lights touch one mesh, and one long ribbon went black inside.
	_road_part("RoadInside", -LENGTH, 2.0)
	_road_part("Road", 2.0, WorldTerrain.ROAD_RAMP + 4.0)


func _road_part(node_name: String, z_from: float, z_to: float) -> void:
	var terrain := get_parent() as WorldTerrain
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var z := z_from
	var rows := 0
	while z <= z_to + 0.01:
		for sx: float in [-1.0, 1.0]:
			var y := 0.04
			if terrain != null and z > 1.0:
				var wp := to_global(Vector3(sx * ROAD_WIDTH * 0.5, 0, z))
				y = terrain.height_at(wp.x, wp.z) - global_position.y + 0.05
			verts.append(Vector3(sx * ROAD_WIDTH * 0.5, y, z))
			var lit := fade_light(z)
			cols.append(Color(lit, lit, lit))
		if rows > 0:
			var i := rows * 2
			idx.append_array([i - 2, i - 1, i, i - 1, i + 1, i])
		rows += 1
		z += 2.0
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	normals.fill(Vector3.UP)
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	var mat := MapKit.flat(Color("b98a63"))
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mi.material_override = mat
	add_child(mi)


## Local height of the ground at a local x,z (the terrain, or the tunnel floor if flat).
func ground_y(x: float, z: float) -> float:
	var terrain := get_parent() as WorldTerrain
	if terrain == null or z < 1.0:
		return 0.0
	var wp := to_global(Vector3(x, 0, z))
	return terrain.height_at(wp.x, wp.z) - global_position.y


func _slab(size: Vector3, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	mi.material_override = _mat
	mi.position = pos
	add_child(mi)
	if not Engine.is_editor_hint():
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		shape.shape = bs
		body.add_child(shape)
		body.position = pos
		add_child(body)


func _lamp(pos: Vector3, col: Color, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.light_color = col
	light.light_energy = energy
	light.omni_range = reach
	light.position = pos
	add_child(light)
	var bulb := MapKit.box(self, Vector3(0.25, 0.35, 0.25), pos, col, 0.0, false)
	var mat := bulb.material_override as StandardMaterial3D
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.0
