@tool
class_name RoutePitches
extends RefCounted
## Route "pitches": a ClimbFace can be cut into stretches of different style, set
## by a plan like ["plain:5", "dyno:6", "roof:6", "slab:8"] (bottom to top, metres).
##   plain: the ordinary face, holds as the grade says.
##   dyno:  a rest on jugs, then a stretch of smooth, polished rock with no holds that
##          you can only cross by leaping (Space) to the catch hold above.
##   roof:  the face leans out over you (an overhang). Costs the full grip drain, and
##          ends on a deep ledge you pull over onto, which doubles as a rest.
##   slab:  the face leans back. Cheap on grip but sparse: small chips and crimps,
##          some crumbly, no rest jugs. Keep moving.
## The plan is turned into a profile (height -> how far the face sticks out), and the
## rock and the holds both follow it.

const KINDS := ["plain", "dyno", "roof", "slab"]
## Bodies in this group can only be climbed while leaping (see Climber).
const LEDGE_EVERY := 7.0
const SMOOTH_GROUP := &"smooth_rock"
const TINT_POLISH := Color("f7e3cf")
static var _tuning: Tuning


static func tuning() -> Tuning:
	if _tuning == null:
		_tuning = load("res://tuning/tuning.tres") as Tuning
	return _tuning


## The plan as pitches: {kind, y0, y1, z0 (face at the bottom), z1 (face at the top),
## cap (where the face continues above; differs from z1 only for roofs)}.
## Pitches that don't fit under `height` are cut short; the rest of the face is plain.
static func plan(entries: PackedStringArray, height: float) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var t := tuning()
	var y := 0.0
	var z := 0.0
	var all: Array[String] = []
	for e in entries:
		all.append(e)
	for e in all:
		if y >= height - 0.01:
			break
		var parts := e.split(":")
		var kind := parts[0].strip_edges()
		var length := float(parts[1]) if parts.size() > 1 else 6.0
		if not KINDS.has(kind):
			kind = "plain"
		var y1 := minf(y + length, height)
		var z1 := z
		var cap := z
		if kind == "roof":
			z1 = z + (y1 - y) * tan(deg_to_rad(t.roof_angle_deg))
		elif kind == "slab":
			z1 = z - (y1 - y) * tan(deg_to_rad(t.slab_angle_deg))
			cap = z1
		list.append({"kind": kind, "y0": y, "y1": y1, "z0": z, "z1": z1, "cap": cap})
		y = y1
		z = cap
	if y < height - 0.01:
		list.append({"kind": "plain", "y0": y, "y1": height, "z0": z, "z1": z, "cap": z})
	return list


static func _pitch_at(pitches: Array[Dictionary], y: float) -> Dictionary:
	for p in pitches:
		if y <= float(p.y1) + 0.0001:
			return p
	return pitches[-1]


## How far the face sticks out (local z) at height y.
static func z_at(pitches: Array[Dictionary], y: float) -> float:
	var p := _pitch_at(pitches, y)
	var span := float(p.y1) - float(p.y0)
	if span < 0.0001:
		return float(p.z0)
	return lerpf(float(p.z0), float(p.z1), clampf((y - float(p.y0)) / span, 0.0, 1.0))


## Tilt of the face at height y, as a rotation about x that leans a hold with it
## (positive = overhang).
static func tilt_at(pitches: Array[Dictionary], y: float) -> float:
	var p := _pitch_at(pitches, y)
	var span := float(p.y1) - float(p.y0)
	if span < 0.0001:
		return 0.0
	return atan((float(p.z1) - float(p.z0)) / span)


# --- Rock ----------------------------------------------------------------------

## Half the rock's width at height y: straight, or tapering in towards the top when `natural`.
static func half_width(width: float, height: float, natural: bool, y: float) -> float:
	if not natural:
		return width * 0.5
	return width * 0.5 * lerpf(1.0, tuning().rock_taper, clampf(y / maxf(height, 1.0), 0.0, 1.0))


## The rock behind the face: one solid block per pitch (each is convex, so it
## collides well), from the face back to `depth` metres behind the z = 0 plane.
## `natural` tapers it and wraps the sides, back, top and foot in boulders.
static func build_rock(parent: Node3D, pitches: Array[Dictionary], width: float, depth: float, tint: Color,
		natural := false, seed_value := 1) -> void:
	var height := float(pitches[-1].y1)
	for i in pitches.size():
		var p := pitches[i]
		# Double sided, so no face can ever be missing whichever way a quad is wound.
		# A faint change of tint from pitch to pitch reads as rock strata.
		var rock_mat := MapKit.rock_material(tint.darkened(0.03 * (i % 3) if natural else 0.0)).duplicate() as StandardMaterial3D
		rock_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var hw0 := half_width(width, height, natural, float(p.y0))
		var hw1 := half_width(width, height, natural, float(p.y1))
		_wedge(parent, p, hw0, hw1, depth, rock_mat)
		if p.kind == "dyno":
			_polished_band(parent, p, (hw0 + hw1) - 0.1)
	if natural:
		_boulders(parent, pitches, width, depth, height, seed_value)


static func _wedge(parent: Node3D, p: Dictionary, hw0: float, hw1: float, depth: float, mat: Material) -> Node3D:
	var y0 := float(p.y0) - (1.0 if float(p.y0) < 0.01 else 0.0)
	var y1 := float(p.y1)
	var zb := -depth
	# The block's corners (x = -hw..hw), as a face z0 -> z1 over y0 -> y1.
	var pts := PackedVector3Array()
	for x in [-1.0, 1.0]:
		pts.append(Vector3(x * hw0, y0, float(p.z0)))
		pts.append(Vector3(x * hw1, y1, float(p.z1)))
		pts.append(Vector3(x * hw0, y0, zb))
		pts.append(Vector3(x * hw1, y1, zb))
	var holder := Node3D.new()
	parent.add_child(holder)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var centre := Vector3(0, (y0 + y1) * 0.5, zb * 0.5)
	# front face, top, the two sides, back and underside
	_quad(st, pts[0], pts[1], pts[5], pts[4], centre)
	_quad(st, pts[1], pts[3], pts[7], pts[5], centre)
	_quad(st, pts[0], pts[2], pts[3], pts[1], centre)
	_quad(st, pts[4], pts[5], pts[7], pts[6], centre)
	_quad(st, pts[2], pts[3], pts[7], pts[6], centre)
	_quad(st, pts[0], pts[2], pts[6], pts[4], centre)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	holder.add_child(mi)
	if not Engine.is_editor_hint():
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var shape := ConvexPolygonShape3D.new()
		shape.points = pts
		cs.shape = shape
		body.add_child(cs)
		holder.add_child(body)
	return holder


## Boulders wrapped round the block so it reads as a rounded crag, not a box: up both
## flanks, along the back, on the top edge (clear of the front, where you top out and the
## flag stands) and as rubble round the foot. The climbing face itself stays flat.
static func _boulders(holder: Node3D, pitches: Array[Dictionary], width: float, depth: float, height: float, seed_value: int) -> void:
	# The boulders are part of the cliff (stacked on and into it), not loose props on the ground.
	var parent := Node3D.new()
	parent.name = "RockWrap"
	holder.add_child(parent)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 104729 + 17
	var rocks := MapKit.ROCKS
	for side: float in [-1.0, 1.0]:
		var h := 0.6
		while h < height - 0.5:
			var hw := half_width(width, height, true, h)
			var sc := rng.randf_range(1.0, 1.6)
			# Behind the climbing face (never in front of it), tucked into the flank.
			var z := z_at(pitches, h) - rng.randf_range(2.2, 5.5)
			MapKit.prop(parent, rocks[rng.randi() % 3], Vector3(side * (hw - 0.2 + rng.randf_range(0.0, 0.5)), h - 0.9, z),
				rng.randf_range(0, TAU), Vector3(sc, sc * rng.randf_range(1.0, 1.5), sc), "hull")
			h += rng.randf_range(2.4, 3.4)
	# The back: boulders poking out past the back plane, so its edges are never straight.
	var h := 0.4
	while h < height - 0.5:
		var hw := half_width(width, height, true, h)
		for x in [-hw * 0.55, hw * 0.55]:
			var sc := rng.randf_range(1.1, 1.7)
			MapKit.prop(parent, rocks[rng.randi() % 3], Vector3(x + rng.randf_range(-0.6, 0.6), h - 0.9, -depth + rng.randf_range(0.2, 1.0)),
				rng.randf_range(0, TAU), Vector3(sc, sc * rng.randf_range(1.0, 1.4), sc), "hull")
		h += rng.randf_range(2.8, 3.6)
	# The top edge: a ragged skyline along the sides and back, front left clear.
	var top_z := z_at(pitches, height)
	var hw_top := half_width(width, height, true, height)
	for k in 7:
		var t := float(k) / 6.0
		var x := rng.randf_range(-hw_top, hw_top) * 0.9
		var z := lerpf(top_z - 3.0, -depth + 0.5, t)
		var sc := rng.randf_range(0.8, 1.5)
		MapKit.prop(parent, rocks[rng.randi() % 3], Vector3(x, height - 1.1, z), rng.randf_range(0, TAU), Vector3(sc, sc * rng.randf_range(0.8, 1.3), sc), "hull")
	for side: float in [-1.0, 1.0]:
		var sc := rng.randf_range(1.2, 1.8)
		MapKit.prop(parent, rocks[rng.randi() % 3], Vector3(side * (hw_top - 0.3), height - 1.2, top_z - 4.0 - rng.randf_range(0.0, 3.0)), rng.randf_range(0, TAU), Vector3(sc, sc * 1.2, sc), "hull")
	# Rubble round the foot, half buried, so the rock comes out of the ground.
	var hw0 := half_width(width, height, true, 0.0)
	for k in 9:
		var side := -1.0 if k % 2 == 0 else 1.0
		var sc := rng.randf_range(0.5, 1.1)
		var z := lerpf(1.0, -depth, rng.randf())
		MapKit.prop(parent, rocks[rng.randi() % 3], Vector3(side * (hw0 + rng.randf_range(-0.2, 1.6)), -0.5, z), rng.randf_range(0, TAU), Vector3(sc, sc * 0.8, sc), "hull")


## Two triangles, wound so the front faces away from `inside`.
static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, inside: Vector3) -> void:
	var out := ((a + b + c + d) * 0.25 - inside)
	# Godot draws clockwise triangles as front faces.
	if (b - a).cross(c - a).dot(out) > 0.0:
		var t := b
		b = d
		d = t
	for v in [a, b, c, a, c, d]:
		st.add_vertex(v)


## A smooth, pale band of rock over a dyno's gap. The lower part can't be climbed, only
## leapt across (group smooth_rock), so the leap is the way over; it ends below the catch
## so you land on rock you can climb. The pale panel is a little taller than that.
static func _polished_band(parent: Node3D, p: Dictionary, width: float) -> void:
	var span := dyno_span(p)
	var visual_low := dyno_launch_y(p) + 0.25
	var visual_high := dyno_catch_y(p) - 0.2
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(width, visual_high - visual_low, 0.06)
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = TINT_POLISH
	mat.roughness = 0.25
	mat.metallic_specular = 0.7
	mi.material_override = mat
	mi.position = Vector3(0, (visual_low + visual_high) * 0.5, float(p.z0) + 0.03)
	parent.add_child(mi)
	if not Engine.is_editor_hint():
		var body := StaticBody3D.new()
		body.add_to_group(SMOOTH_GROUP)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(width, span.y - span.x, 0.06)
		cs.shape = bs
		body.add_child(cs)
		body.position = Vector3(0, (span.x + span.y) * 0.5, float(p.z0) + 0.03)
		parent.add_child(body)


## The physical band's heights: (bottom, top). The bottom is where your torso stops.
static func dyno_span(p: Dictionary) -> Vector2:
	return Vector2(dyno_torso_stop(p), dyno_catch_y(p) - 0.75)


static func dyno_reach(p: Dictionary) -> float:
	var t := tuning()
	return [t.dyno_reach_grade_1, t.dyno_reach_grade_2, t.dyno_reach_grade_3][clampi(int(p.get("grade", 2)) - 1, 0, 2)]


## Height of the catch hold.
static func dyno_catch_y(p: Dictionary) -> float:
	return float(p.y1) - 1.0


## Torso height when you are stopped at the foot of the band (the shoulder is 0.615 above it).
static func dyno_torso_stop(p: Dictionary) -> float:
	return dyno_catch_y(p) - 0.615 - dyno_reach(p)


## Height of the launch holds, which your hands are on at the foot of the band.
static func dyno_launch_y(p: Dictionary) -> float:
	return dyno_torso_stop(p) + 0.4


# --- Holds ---------------------------------------------------------------------

## Fills every pitch with holds. `face` makes them (face._hold) and says the grade.
static func add_holds(face: ClimbFace, pitches: Array[Dictionary], rng: RandomNumberGenerator) -> void:
	for i in pitches.size():
		var p := pitches[i]
		p["grade"] = face.grade
		# A standing rest ledge at the foot of each dyno and slab and wherever a slab tops out, and 1.9 m
		# under a roof (so there is head room on it; the roof starts leaning out at p.y0).
		if String(p.kind) == "dyno" or (String(p.kind) == "slab" and i > 0):
			face.rest_ledge(float(p.y0), float(p.z0))
			if String(p.kind) == "dyno" and float(p.y1) < face.height - 1.0:
				face.rest_ledge(float(p.y1), float(p.z0))  # pull onto it after the catch
		elif i > 0 and String(pitches[i - 1].kind) == "slab":
			# Deeper, because the slab below leans away from it: you come up at its front edge.
			# Solid underneath (the slab recedes below it), so it is a shelf and not a floating block.
			var slab_tan := tan(deg_to_rad(tuning().slab_angle_deg))
			face.rest_ledge(float(p.y0), float(p.z0), 1.4, 1.4 / slab_tan + 0.2)
		elif String(p.kind) == "roof" and i > 0 and String(pitches[i - 1].kind) != "dyno" \
				and float(p.y0) - 1.9 > float(pitches[i - 1].y0) + 2.5:
			face.rest_ledge(float(p.y0) - 1.9, float(p.z0))
		match String(p.kind):
			"dyno":
				_dyno_holds(face, p, pitches, rng)
			"roof":
				_zigzag(face, p, pitches, rng, 0.5, [0.55, 0.35, 0.05, 0.05], 0.0, 0.0)
				# A pair of jugs halfway where you can hang on both and shake out.
				var mid := (float(p.y0) + float(p.y1)) * 0.5
				face.hold_on(pitches, face.route_x(mid) - 0.28, mid, Hold.Type.JUG)
				face.hold_on(pitches, face.route_x(mid) + 0.28, mid, Hold.Type.JUG)
			"slab":
				_zigzag(face, p, pitches, rng, 0.85, [0.0, 0.4, 0.4, 0.2], 0.2, 0.0)
			_:
				face.plain_holds(p, pitches, rng)
				# A rest ledge every LEDGE_EVERY metres, like the plain cliff routes have.
				var ly := float(p.y0) + LEDGE_EVERY
				# Keep clear of the next pitch's own ledge: two ledges less than 2 m apart leave no head room.
				var cut := float(p.y1) - 0.3
				if i + 1 < pitches.size():
					match String(pitches[i + 1].kind):
						"dyno", "slab":
							cut = float(p.y1) - 2.3
						"roof":
							cut = float(p.y1) - 4.2
				while ly < minf(cut, face.height - 2.5):
					face.rest_ledge(ly, float(p.z0))
					ly += LEDGE_EVERY


## Two columns of hands and foot chips up one pitch. `mix` is the chance of a
## jug, edge, crimp and sloper; `loose` the chance a non-jug hold crumbles.
static func _zigzag(face: ClimbFace, p: Dictionary, pitches: Array[Dictionary], rng: RandomNumberGenerator,
		gap: float, mix: Array, loose: float, _unused: float) -> void:
	var y := float(p.y0) + 0.45
	var side := -1.0
	var y_end := float(p.y1) - 0.2
	while y < y_end:
		var wander := face.route_x(y)
		var x := wander + side * rng.randf_range(0.2, 0.32)
		var type := Hold.Type.JUG
		var r := rng.randf()
		var acc := 0.0
		for t in 4:
			acc += mix[t]
			if r <= acc:
				type = t
				break
		if type != Hold.Type.JUG and rng.randf() < loose:
			type = Hold.Type.LOOSE
		face.hold_on(pitches, x, y, type)
		face.hold_on(pitches, wander - side * rng.randf_range(0.05, 0.2), y - gap * 0.5, Hold.Type.FOOT)
		y += gap * rng.randf_range(0.9, 1.15)
		side = -side


static func _dyno_holds(face: ClimbFace, p: Dictionary, pitches: Array[Dictionary], rng: RandomNumberGenerator) -> void:
	var y0 := float(p.y0)
	var launch := dyno_launch_y(p)
	var catch_y := dyno_catch_y(p)
	# Easy holds up to the launch.
	var y := y0 + 0.45
	var side := -1.0
	while y < launch - 0.5:
		var wander := face.route_x(y)
		face.hold_on(pitches, wander + side * rng.randf_range(0.2, 0.3), y, Hold.Type.EDGE if rng.randf() < 0.6 else Hold.Type.JUG)
		face.hold_on(pitches, wander - side * 0.1, y - 0.25, Hold.Type.FOOT)
		y += 0.5
		side = -side
	# Launch: a pair of jugs to rest on (grip comes back while you hang on both), feet below.
	var cx := face.route_x(launch)
	face.hold_on(pitches, cx - 0.28, launch, Hold.Type.JUG)
	face.hold_on(pitches, cx + 0.28, launch, Hold.Type.JUG)
	face.hold_on(pitches, cx - 0.12, launch - 0.5, Hold.Type.FOOT)
	face.hold_on(pitches, cx + 0.14, launch - 0.55, Hold.Type.FOOT)
	# The catch: grade 3 lands on a worse hold, and the catch sits a little to the side.
	var shift := rng.randf_range(0.15, 0.3) * (1.0 if rng.randf() < 0.5 else -1.0)
	var catch_type := Hold.Type.JUG if face.grade <= 1 else (Hold.Type.EDGE if face.grade == 2 else Hold.Type.SLOPER)
	face.hold_on(pitches, cx + shift, catch_y, catch_type)
	face.hold_on(pitches, cx + shift * 0.3 + 0.22, catch_y + 0.35, Hold.Type.EDGE)
	face.hold_on(pitches, cx + shift * 0.3 - 0.2, catch_y + 0.4, Hold.Type.JUG)
	# Chalk marks beside the catch, so you can see where to go.
	face.chalk_mark(pitches, cx + shift, catch_y)
