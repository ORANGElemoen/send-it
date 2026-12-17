class_name MapKit
extends RefCounted
## Building blocks shared by the map stages: rock blocks you can stand on,
## MegaKit props, flags and loot spots. Everything is built in code so
## the stage scenes stay tiny and text-friendly.

const KIT := "res://assets/nature/stylized_nature_megakit/"
const ROCKS: Array[String] = ["Rock_Medium_1", "Rock_Medium_2", "Rock_Medium_3"]
const PEBBLES: Array[String] = ["Pebble_Round_1", "Pebble_Round_2", "Pebble_Round_3", "Pebble_Square_1", "Pebble_Square_2", "Pebble_Square_3"]
## Sandstone tints, same family as the canyon.
const SAND := [Color("ffc9a0"), Color("f5b98a"), Color("ffd2ae"), Color("e8a57a"), Color("f0b48e")]
const WOOD := Color("8a5a3c")
const CANVAS := [Color("e4572e"), Color("2fb89a"), Color("8a7be0"), Color("f2c14e")]
## Route tape colour per grade (1 easy, 2 medium, 3 hard).
const GRADE_COLORS := {1: Color("2fb89a"), 2: Color("8a7be0"), 3: Color("e0457b")}
const GRADE_NAMES := {1: "Easy", 2: "Medium", 3: "Hard"}

static var _materials := {}


## A sandstone block with a solid collider. Its top is at pos.y + size.y / 2.
## tilt is in degrees around the block's own x axis (leans the top back).
static func block(parent: Node3D, size: Vector3, pos: Vector3, rot_y: float = 0.0, tint: Color = SAND[0], tilt: float = 0.0) -> MeshInstance3D:
	var basis := Basis(Vector3.UP, rot_y) * Basis(Vector3.RIGHT, deg_to_rad(tilt))
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	mi.material_override = rock_material(tint)
	mi.transform = Transform3D(basis, pos)
	parent.add_child(mi)
	if not Engine.is_editor_hint():
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		shape.shape = bs
		body.add_child(shape)
		body.transform = mi.transform
		parent.add_child(body)
	return mi


## A walkable sandstone ramp whose top surface runs straight from top to bottom.
## Keep it under 40 degrees (the player can't walk up steeper than 45).
## The low end is pushed 1 m into the floor so there is no lip to trip on.
static func ramp(parent: Node3D, top: Vector3, bottom: Vector3, width: float, tint: Color = SAND[1]) -> void:
	const THICK := 1.0
	var dir := (bottom - top).normalized()
	var low := bottom + dir * 1.0
	var length := top.distance_to(low)
	var basis := Basis.looking_at(dir, Vector3.UP)
	var center := (top + low) * 0.5 - basis.y * THICK * 0.5
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = Vector3(width, THICK, length)
	mi.mesh = m
	mi.material_override = rock_material(tint)
	mi.transform = Transform3D(basis, center)
	parent.add_child(mi)
	if not Engine.is_editor_hint():
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = m.size
		shape.shape = bs
		body.add_child(shape)
		body.transform = mi.transform
		parent.add_child(body)


## A plain coloured box (wood, canvas, crates). Solid unless told otherwise.
## climbable = false puts its body in the climber's "no_climb" group (posts, poles).
static func box(parent: Node3D, size: Vector3, pos: Vector3, col: Color, rot_y: float = 0.0, solid: bool = true, climbable: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	mi.material_override = flat(col)
	mi.position = pos
	mi.rotation.y = rot_y
	parent.add_child(mi)
	if solid and not Engine.is_editor_hint():
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		shape.shape = bs
		body.add_child(shape)
		body.transform = mi.transform
		if not climbable:
			body.add_to_group(Climber.NO_CLIMB)
		parent.add_child(body)
	return mi


## Meta key on props that follow the terrain: their height above the ground (m).
const SETTLE_Y := &"settle_y"


## Places a MegaKit model. collide: "hull" (follows the model's shape),
## "trunk" (thin cylinder) or "" (walk through it: grass, pebbles).
static func prop(parent: Node3D, model: String, pos: Vector3, rot_y: float, scl: Vector3, collide: String = "", settle: bool = false) -> Node3D:
	var packed := load(KIT + model + ".gltf") as PackedScene
	if packed == null:
		return null
	var node := packed.instantiate() as Node3D
	node.position = pos
	node.rotation.y = rot_y
	node.scale = scl
	parent.add_child(node)
	if model.begins_with("Rock_"):
		stone_up(node)
	else:
		desert_up(node, model)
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
		parent.add_child(body)
		if settle:
			mark_settle(body, pos.y, model, scl)
	if settle:
		mark_settle(node, pos.y, model, scl)
	return node


## Tags a ground-dressing prop so MapStage.settle() drops it onto the real terrain
## (or removes it where the ground is too steep): rocks sink a little into the ground.
static func mark_settle(node: Node3D, local_y: float, model: String, scl: Vector3) -> void:
	var sink := 0.0
	if model.begins_with("Rock_"):
		sink = 0.25 * scl.y
	elif model.contains("Tree") or model.begins_with("Pine"):
		sink = 0.3  # roots go into the slope
	node.set_meta(SETTLE_Y, local_y - sink)


## Grass becomes golden dry tufts and bushes/plants silvery sage (assets/nature/vertex_plant.gdshader),
## like the canyon plants in Orange's references. Other models keep their own colours.
static func plant_colours(model: String) -> Array:
	if model.begins_with("Grass_"):
		return [Color("8c5a22"), Color("f2c261")]
	if model.begins_with("Bush_Common") or model.begins_with("Plant_") or model == "Fern_1":
		return [Color("5c6b54"), Color("b8c7a8")]
	return []


static var _plant_mats := {}


static func plant_material(tex: Texture2D, pair: Array, height: float) -> ShaderMaterial:
	var key := "%s|%s|%s" % [tex.resource_path, pair[0].to_html(), height]
	if not _plant_mats.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = load("res://assets/nature/vertex_plant.gdshader")
		mat.set_shader_parameter(&"albedo_tex", tex)
		mat.set_shader_parameter(&"dark", pair[0])
		mat.set_shader_parameter(&"tip", pair[1])
		mat.set_shader_parameter(&"height", height)
		_plant_mats[key] = mat
	return _plant_mats[key]


static func plant_height(model: String) -> float:
	return 0.9 if model.begins_with("Grass") else 1.2


static func desert_up(node: Node, model: String) -> void:
	var pair := plant_colours(model)
	if pair.is_empty():
		return
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if src == null or src.albedo_texture == null or src.albedo_texture.resource_path.contains("Flowers"):
				continue
			mi.set_surface_override_material(i, plant_material(src.albedo_texture, pair, plant_height(model)))


## Boulders from the MegaKit are bright yellow; give them the same dusty stone as the cliffs.
static func boulder_material() -> ShaderMaterial:
	return rock_material(Color("e6d2bd"))


static func stone_up(node: Node) -> void:
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = boulder_material()


## Convex shape around a model with the scale baked in.
static func _hull(node: Node3D, scl: Vector3) -> ConvexPolygonShape3D:
	var points := PackedVector3Array()
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var xf := Transform3D.IDENTITY
		var n: Node = mi
		while n != node:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		for p in mi.mesh.create_convex_shape().points:
			points.append((xf * p) * scl)
	var hull := ConvexPolygonShape3D.new()
	hull.points = points
	return hull


## Scatter MegaKit models in a ring between r_min and r_max around centre.
static func scatter(parent: Node3D, rng: RandomNumberGenerator, models: Array, count: int, center: Vector3,
		r_min: float, r_max: float, min_s: float, max_s: float, collide: String = "") -> void:
	for i in count:
		var a := rng.randf_range(0, TAU)
		var r := sqrt(rng.randf_range(r_min * r_min, r_max * r_max))
		var pos := center + Vector3(sin(a) * r, 0, cos(a) * r)
		var sc := rng.randf_range(min_s, max_s)
		prop(parent, models[rng.randi() % models.size()], pos, rng.randf_range(0, TAU), Vector3.ONE * sc, collide, true)


## A pole with a banner. Visible from far away: use it on every top.
static func flag(parent: Node3D, pos: Vector3, col: Color, height: float = 3.0) -> void:
	var pole := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.05
	cyl.bottom_radius = 0.05
	cyl.height = height
	pole.mesh = cyl
	pole.material_override = flat(Color("f3e9dc"))
	pole.position = pos + Vector3(0, height * 0.5, 0)
	parent.add_child(pole)
	var banner := box(parent, Vector3(1.0, 0.65, 0.04), pos + Vector3(0.55, height - 0.4, 0), col, 0.0, false)
	(banner.material_override as StandardMaterial3D).emission_enabled = true
	(banner.material_override as StandardMaterial3D).emission = col
	(banner.material_override as StandardMaterial3D).emission_energy_multiplier = 0.3


## Loot by tier: [item id in ItemDB, how many].
const LOOT := {
	1: [[&"energy_bar", 2], [&"chalk", 2], [&"water", 1], [&"bandage", 2], [&"bolts", 40], [&"battery", 2], [&"pitons", 1]],
	2: [[&"rope", 1], [&"first_aid", 1], [&"old_watch", 1], [&"bolts", 120], [&"trail_mix", 2], [&"lost_camera", 1]],
	3: [[&"geode", 1], [&"bolts", 350], [&"ice_axe", 1], [&"old_watch", 2]],
}

## Draws what each loot spot holds. Every spot is always there, but what lies in
## it is drawn fresh each time the world is built (every run), so finds differ.
## Tests can call seed_loot(n) to get the same draw twice.
static var _loot_rng: RandomNumberGenerator


## Made on first use: static initialisers may not have run when @tool stages
## build in the editor.
static func _rng() -> RandomNumberGenerator:
	if _loot_rng == null:
		_loot_rng = RandomNumberGenerator.new()
		_loot_rng.randomize()
	return _loot_rng


## Fixes the loot draw (tests). Without it every world is a new draw.
static func seed_loot(value: int) -> void:
	_rng().seed = value


## Stops everything drawable under this node from drawing beyond a distance
## (metres from the camera), so far-off stages and props cost nothing.
static func limit_range(node: Node, metres: float) -> void:
	for g in node.find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		if gi.visibility_range_end == 0.0:  # keep tighter limits somebody already set
			gi.visibility_range_end = metres
			gi.visibility_range_end_margin = 15.0


## Crash pad colours: cover, then the darker sides and straps.
const PAD_COLORS: Array[Color] = [Color("2f8f9d"), Color("e07a3a"), Color("6a8f3a"), Color("c94f4f")]

## A climbing crash pad (about 2 x 1.4 m, 0.25 m thick, bevelled so you walk
## onto it). Landing on one takes no fall damage: it's in the "crash_pads" group.
## Its long side runs along x.
static func crash_pad(parent: Node3D, pos: Vector3, rot_y: float, colour: int = 0) -> StaticBody3D:
	var size := Vector3(2.0, 0.25, 1.4)
	var body := StaticBody3D.new()
	body.name = "CrashPad"
	body.add_to_group(&"crash_pads")
	body.add_to_group(&"no_climb")
	body.position = pos
	body.rotation.y = rot_y
	parent.add_child(body)
	var cover: Color = PAD_COLORS[colour % PAD_COLORS.size()]
	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(size.x, size.y * 0.55, size.z)
	base.mesh = bm
	base.material_override = flat(Color("3a3532"))
	base.position = Vector3(0, size.y * 0.275, 0)
	body.add_child(base)
	var top := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(size.x - 0.06, size.y * 0.45, size.z - 0.06)
	top.mesh = tm
	top.material_override = flat(cover)
	top.position = Vector3(0, size.y * 0.775, 0)
	body.add_child(top)
	# Two straps and a carry handle, so it reads as a pad and not a box.
	for sx: float in [-0.5, 0.5]:
		var strap := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.08, size.y + 0.01, size.z + 0.01)
		strap.mesh = sm
		strap.material_override = flat(Color("1f1d1c"))
		strap.position = Vector3(sx * size.x * 0.6, size.y * 0.5, 0)
		body.add_child(strap)
	# Bevelled collision: a low wedge-sided slab you can walk up onto.
	var shape := CollisionShape3D.new()
	var hull := ConvexPolygonShape3D.new()
	var b := 0.3
	var pts := PackedVector3Array()
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			pts.append(Vector3(sx * size.x * 0.5, 0.0, sz * size.z * 0.5))
			pts.append(Vector3(sx * (size.x * 0.5 - b), size.y, sz * (size.z * 0.5 - b)))
	hull.points = pts
	shape.shape = hull
	body.add_child(shape)
	return body


## A field of crash pads in front of a wall (local z > 0 is out from the face), so you can
## jump down from the top and land soft. `rows` of 4 pads from 2.5 m out, 3 m apart; the
## farther rows catch the forward drift of a long fall.
static func landing_field(parent: Node3D, rows: int, centre_x := 0.0) -> void:
	for r in rows:
		for c in 4:
			var x := centre_x + (c - 1.5) * 2.3 + (0.6 if r % 2 == 1 else 0.0)
			crash_pad(parent, Vector3(x, 0.0, 2.5 + r * 3.0), 0.0, (r + c) % 3)


## A spot with loot to pick up, in the "loot_spots" group.
## tier: 1 common, 2 good, 3 rare.
static func loot_spot(parent: Node3D, pos: Vector3, tier: int) -> Marker3D:
	var items: Array = LOOT[tier]
	var item: Array = items[_rng().randi() % items.size()]
	return _spot(parent, pos, tier, item[0], item[1])


## A place for a loot container (CombatWorld puts a chest, crate or backpack here): kind is a
## LootContainer.Kind (0 chest, 1 crate, 2 pack). Roaming rivals can't climb, so it is marked
## climb_only and they skip it.
static func container_spot(parent: Node3D, pos: Vector3, container_kind: int, tier: int) -> Marker3D:
	var spot := Marker3D.new()
	spot.position = pos
	spot.set_meta("container_kind", container_kind)
	spot.set_meta("tier", tier)
	spot.add_to_group("container_spots")
	parent.add_child(spot)
	return spot


## A loot spot with one particular item (tier 1), like the headlamp in each cave.
static func item_spot(parent: Node3D, pos: Vector3, id: StringName, count: int) -> Marker3D:
	return _spot(parent, pos, 1, id, count)


static func _spot(parent: Node3D, pos: Vector3, tier: int, id: StringName, count: int) -> Marker3D:
	var spot := Marker3D.new()
	spot.position = pos
	spot.set_meta("tier", tier)
	spot.add_to_group("loot_spots")
	parent.add_child(spot)
	if Engine.is_editor_hint():
		return spot
	var loot := LootCache.new()
	loot.item_name = "Cash tin" if id == &"bolts" else ItemDB.display_name(id)
	loot.weight_kg = ItemDB.weight(id) * count
	loot.value = ItemDB.value(id) * count
	loot.position = Vector3(0, 0.3, 0)
	loot.scale = Vector3.ONE * 1.4
	spot.add_child(loot)
	return spot


## A 3-sided tent. Its door faces +z.
static func tent(parent: Node3D, pos: Vector3, rot_y: float, col: Color, length: float = 2.4) -> void:
	var mi := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(2.0, 1.4, length)
	mi.mesh = prism
	mi.material_override = flat(col)
	mi.position = pos + Vector3(0, 0.7, 0)
	mi.rotation.y = rot_y
	parent.add_child(mi)
	# Dark doorway on the front.
	var door := MeshInstance3D.new()
	var dp := PrismMesh.new()
	dp.size = Vector3(0.8, 0.9, 0.02)
	door.mesh = dp
	door.material_override = flat(Color("3a2418"))
	door.position = Vector3(0, -0.25, length * 0.5 + 0.005)
	mi.add_child(door)
	if not Engine.is_editor_hint():
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = prism.create_convex_shape()
		body.add_child(shape)
		body.add_to_group(Climber.NO_CLIMB)  # canvas, not rock
		body.transform = mi.transform
		parent.add_child(body)


const DUSTY_ROCK := "res://assets/terrain/rock_dusty.png"
const CAMP := "res://assets/props/saraskau_camping/"


## A camp prop from the Saraskau pack (CC0): model is "tent", "backpack",
## "sleeping_bag", "chair", "Cauldron", "camp_fire" or "sign". Sits on the ground at
## pos (its own bottom and centre are measured, the files have odd origins).
## Returns null if the model is missing.
static func camp_prop(parent: Node3D, model: String, pos: Vector3, rot_y: float, scl: float, collide: bool = false, tint: Color = Color(0, 0, 0, 0)) -> Node3D:
	var packed := load(CAMP + model + ".obj") as Mesh
	if packed == null:
		return null
	var mi := MeshInstance3D.new()
	mi.mesh = packed
	if tint.a > 0.0:
		# The pack paints every tent the same hot red. Recolour its saturated material
		# (the canvas) with the given palette colour so a camp is not four clones.
		for s in packed.get_surface_count():
			var src := packed.surface_get_material(s) as StandardMaterial3D
			if src != null and src.albedo_color.s > 0.45 and src.albedo_color.v > 0.3:
				var mat := src.duplicate() as StandardMaterial3D
				mat.albedo_color = tint
				mat.roughness = 0.9
				mat.metallic_specular = 0.2
				mi.set_surface_override_material(s, mat)
	var box := packed.get_aabb()
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	root.scale = Vector3.ONE * scl
	mi.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z)
	root.add_child(mi)
	parent.add_child(root)
	if collide and not Engine.is_editor_hint():
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = packed.create_convex_shape(true, true)
		body.add_child(shape)
		body.add_to_group(Climber.NO_CLIMB)  # canvas, not rock
		body.position = mi.position
		root.add_child(body)
	return root


static func rock_material(tint: Color) -> ShaderMaterial:
	var key := "rock" + tint.to_html()
	if not _materials.has(key):
		# The rock texture is already saturated orange: pull the tint towards a dusty
		# sandstone so walls read as stone, not neon.
		_materials[key] = rock_shader(tint.lerp(Color(0.8, 0.68, 0.6), 0.25), 0.25, true)
	return _materials[key]


## The VERTEX rock shader (assets/terrain/vertex_rock.gdshader): rock texture, bumps and the
## signature look. world: texture follows the world (cliffs, boulders) or the mesh itself.
static func rock_shader(tint: Color, uv_scale: float, world: bool, texture: Texture2D = null) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/terrain/vertex_rock.gdshader")
	mat.set_shader_parameter(&"albedo_tex", texture if texture != null else load(DUSTY_ROCK))
	mat.set_shader_parameter(&"normal_tex", rock_normal())
	mat.set_shader_parameter(&"tint", tint)
	mat.set_shader_parameter(&"uv_scale", uv_scale)
	mat.set_shader_parameter(&"world_space", world)
	return mat


static var _rock_normal: Texture2D


## Gives a triplanar rock material real bumps: a normal map made once from the
## rock texture's own light and dark patches, so cliffs catch the sun instead of
## reading as painted flat.
static func add_rock_relief(mat: StandardMaterial3D) -> void:
	mat.normal_enabled = true
	mat.normal_texture = rock_normal()
	mat.normal_scale = 1.2


static func rock_normal() -> Texture2D:
	if _rock_normal == null:
		var tex := load(DUSTY_ROCK) as Texture2D
		var img := tex.get_image()
		if img.is_compressed():
			img.decompress()
		img.bump_map_to_normal_map(6.0)
		img.generate_mipmaps()
		_rock_normal = ImageTexture.create_from_image(img)
	return _rock_normal


static func flat(col: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.9
	return mat
