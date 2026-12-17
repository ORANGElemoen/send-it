extends SceneTree
## Headless audit and test: props must sit on the ground, not float or sink.
##   godot --headless --path . --script res://tests/prop_ground_test.gd
## Loads each world scene, casts a ray down from under every small mesh (and every
## forest MultiMesh instance) and measures the gap between its lowest point and the
## surface below. Writes a full report to user://prop_audit.txt and fails on the
## limits at the bottom of this file.

const SCENES: Array[String] = [
	"res://scenes/main.tscn",
	"res://scenes/base_camp.tscn",
	"res://scenes/getting_started.tscn",
	"res://scenes/tent_interior.tscn",
]
## Gap above the ground (m) that counts as floating, and depth below that counts as sunk.
const FLOAT_GAP := 0.35
const SINK_DEPTH := 0.9
## Only meshes this small are props; bigger ones are terrain, walls and buildings.
const FOREST_GAP := 0.6
const MAX_PROP := 12.0
const MAX_SAMPLES := 6000

var _failures: PackedStringArray = []
var _report: PackedStringArray = []
var _bad := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var inv: Node = root.get_node("Inventory")
	inv.profile_path = "user://test_profile.cfg"
	inv.reset_profile()
	root.get_node("MapData").set("path", "user://test_map.cfg")
	# `-- 7` fixes the loot shuffle (MapKit.seed_loot) so a failure can be repeated; run several
	# seeds to cover the different items a loot spot can hold.
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		MapKit.seed_loot(int(args[0]))
		print("loot seed ", int(args[0]))
	for path in SCENES:
		var packed := load(path) as PackedScene
		if packed == null:
			_failures.append("cannot load " + path)
			continue
		var scene := packed.instantiate()
		root.add_child(scene)
		current_scene = scene
		for i in 90:
			await physics_frame
		await _audit(scene, path)
		if path.ends_with("main.tscn"):
			_audit_loot(scene)
		scene.queue_free()
		current_scene = null
		for i in 5:
			await process_frame
	var f := FileAccess.open("user://prop_audit.txt", FileAccess.WRITE)
	f.store_string("\n".join(_report))
	f.close()
	print("\n".join(_report))
	_finish()


func _audit(scene: Node, path: String) -> void:
	var space := (scene as Node3D).get_world_3d().direct_space_state if scene is Node3D \
		else root.world_3d.direct_space_state
	var groups := {}  # label -> [count, floating, sunk, worst_gap, worst_pos]
	var meshes := scene.find_children("*", "MeshInstance3D", true, false)
	for mi: MeshInstance3D in meshes:
		if mi.mesh == null or not mi.is_visible_in_tree() or mi.top_level:
			continue
		var box := mi.global_transform * mi.get_aabb()
		if box.size.x > MAX_PROP or box.size.z > MAX_PROP or box.size.y > MAX_PROP:
			continue
		if _skip(mi) or String(mi.name).begins_with("@MeshInstance3D"):
			continue
		var c := box.get_center()
		_record(groups, space, _label(mi, scene), Vector3(c.x, box.position.y, c.z), mi, c, maxf(box.size.x, box.size.z) * 0.5 + 1.0)
	var forests: Array[Forest] = []
	for n in scene.find_children("*", "Node3D", true, false):
		if n is Forest:
			forests.append(n as Forest)
	if path.ends_with("main.tscn"):
		if forests.is_empty():
			_failures.append("main.tscn has no Forest to audit")
		if meshes.size() < 1000:
			_failures.append("only %d meshes found in main.tscn: the audit is not looking" % meshes.size())
	for f in forests:
		_audit_forest(f, groups)
	_report.append("== %s ==" % path)
	var keys := groups.keys()
	keys.sort()
	for k: String in keys:
		var g: Array = groups[k]
		_report.append("%-48s n=%-5d floating=%-4d sunk=%-4d worst_gap=%.2f at %s" % [k, g[0], g[1], g[2], g[3], g[4]])
		if g[1] > 0 or g[2] > 0:
			_bad[path + ":" + k] = g


func _record(groups: Dictionary, space: PhysicsDirectSpaceState3D, label: String, low: Vector3, node: Node,
		mid: Vector3 = Vector3.INF, reach: float = 1.5) -> void:
	var skip: Array[RID] = []
	var anc: Node = node.get_parent()
	for up in 2:
		if anc == null:
			break
		for sib in anc.get_children():
			# A prop's own collision (hull or trunk), not the ground it stands on.
			if sib is CollisionObject3D and _is_prop_body(sib as CollisionObject3D, low):
				skip.append((sib as CollisionObject3D).get_rid())
		anc = anc.get_parent()
	var q := PhysicsRayQueryParameters3D.create(low + Vector3(0, 1.0, 0), low + Vector3(0, -8.0, 0))
	q.exclude = skip
	var hit := space.intersect_ray(q)
	if not groups.has(label):
		groups[label] = [0, 0, 0, 0.0, Vector3.ZERO]
	var g: Array = groups[label]
	g[0] += 1
	if hit.is_empty():
		# Nothing within 8 m below. Either buried inside rock (the ground is above it)
		# or really floating over a hole.
		var from_high := PhysicsRayQueryParameters3D.create(low + Vector3(0, 60.0, 0), low + Vector3(0, -8.0, 0))
		from_high.exclude = skip
		var high := space.intersect_ray(from_high)
		if not high.is_empty():
			g[2] += 1
			if g[3] == 0.0:
				g[3] = -99.0
				g[4] = low.snappedf(0.1)
		else:
			g[1] += 1
			g[3] = 99.0
			g[4] = low.snappedf(0.1)
		return
	var gap := low.y - (hit.position as Vector3).y
	# Propped against something solid (a rock buttress on a tower, a log against a wall) is fine.
	if gap > FLOAT_GAP and _touches_side(space, mid if mid != Vector3.INF else low + Vector3(0, 0.6, 0), reach, skip):
		return
	_note(g, gap, low)


## True if a ray from the prop's middle, in any of four directions, meets something just past its edge.
func _touches_side(space: PhysicsDirectSpaceState3D, from: Vector3, reach: float, skip: Array[RID]) -> bool:
	for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		var q := PhysicsRayQueryParameters3D.create(from, from + d * reach)
		q.exclude = skip
		var hit := space.intersect_ray(q)
		# Uphill ground does not count as support: only rock, walls and other props.
		if not hit.is_empty() and not ((hit.collider as Node).get_parent() is WorldTerrain):
			return true
	return false


func _is_prop_body(body: CollisionObject3D, near: Vector3) -> bool:
	# Its own body starts at the prop's base; a crate's body below it is something it stands on.
	var d := body.global_position - near
	if Vector2(d.x, d.z).length() > 1.5 or absf(d.y) > 0.4:
		return false
	for c in body.get_children():
		if c is CollisionShape3D:
			var sh := (c as CollisionShape3D).shape
			return sh is ConvexPolygonShape3D or sh is CylinderShape3D
	return false


func _note(g: Array, gap: float, low: Vector3) -> void:
	if gap > FLOAT_GAP:
		g[1] += 1
	elif gap < -SINK_DEPTH:
		g[2] += 1
	else:
		return
	if absf(gap) > absf(g[3]):
		g[3] = gap
		g[4] = low.snappedf(0.1)


## Forest instances are checked against the terrain function: origin vs the lowest
## ground within a trunk's reach.
func _audit_forest(f: Forest, groups: Dictionary) -> void:
	var t: WorldTerrain = f._terrain
	for store: Dictionary in [f._detail, f._rocks]:
		for key: Vector2i in store:
			var per: Dictionary = store[key]
			for model: String in per:
				var label := "forest:" + model
				if not groups.has(label):
					groups[label] = [0, 0, 0, 0.0, Vector3.ZERO]
				for xf: Transform3D in per[model]:
					var o := xf.origin
					var reach := 0.35 * xf.basis.get_scale().x
					var lo := INF
					var hi := -INF
					for d: Vector2 in [Vector2.ZERO, Vector2(reach, 0), Vector2(-reach, 0), Vector2(0, reach), Vector2(0, -reach)]:
						var h := t.height_at(o.x + d.x, o.z + d.y)
						lo = minf(lo, h)
						hi = maxf(hi, h)
					groups[label][0] += 1
					# Gap between the model's base and the lowest ground under it (small plants
					# on a bumpy slope may hover a little: the grid is coarser than the mesh).
					if o.y - lo > FOREST_GAP:
						_note(groups[label], o.y - lo, o)
					# Buried: base far below the highest ground under it.
					if hi - o.y > 1.2:
						_note(groups[label], o.y - hi, o)


func _label(mi: Node, scene: Node) -> String:
	var parts: PackedStringArray = []
	var n: Node = mi.get_parent()
	var depth := 0
	while n != null and n != scene and depth < 2:
		parts.insert(0, String(n.name).rstrip("0123456789@"))
		n = n.get_parent()
		depth += 1
	return "/".join(parts) + ">" + String(mi.name).rstrip("0123456789@")


## Things that are meant to be up in the air: climbing holds, pickups, lamps, signs on poles, rigs.
func _skip(mi: Node) -> bool:
	var n: Node = mi
	while n != null:
		# The start wall's hand-stacked flanking pillars (canyon.gd) rest on each other.
		if n.name == &"Canyon" and mi.name.begins_with("Rock_"):
			return true
		if n is Hold or n is Climber or n is Player or n is Skeleton3D or n is CampNpc:
			return true
		var nm := String(n.name)
		for bad in ["RoutePlate", "RockWrap", "VertexLogo", "Shuttle", "Ammo", "Pistol", "Rifle", "Mannequin", "Gear_", "Beacon", "Lantern", "vehicle-truck", "Van"]:
			if nm.contains(bad):
				return true
		for g in ["holds", "pickups", "npc", "rivals"]:
			if n.is_in_group(g):
				return true
		n = n.get_parent()
	return false


## Loot spots lie on the ground whatever item the shuffle put in them: a spot may hang above
## the terrain only on a wall (loot on a spur), never in the open. This looks at the spots, not
## the models, so it gives the same answer for every loot seed.
func _audit_loot(scene: Node) -> void:
	var space := (scene as Node3D).get_world_3d().direct_space_state
	var spots := 0
	for spot in get_nodes_in_group("loot_spots"):
		if spot.get_child_count() == 0 or not spot.is_inside_tree():
			continue
		spots += 1
		var p: Vector3 = (spot.get_child(0) as Node3D).global_position
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.5, 0), p + Vector3(0, -12.0, 0)))
		var gap := 99.0 if hit.is_empty() else p.y - (hit.position as Vector3).y
		if gap <= 0.45:
			continue
		# Lost gear lies on the open ground: never excused by a wall nearby.
		var wall := false
		var on_ground := spot.get_parent().get_parent() is LostGear
		for d: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
			if not space.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + d * 1.5, 1)).is_empty():
				wall = true
		if not wall or on_ground:
			_failures.append("loot spot hovers %.2f m above the ground at %s" % [gap, p.snappedf(0.1)])
	if spots < 50:
		_failures.append("only %d loot spots found: the loot audit is not looking" % spots)
	print("loot spots checked: ", spots)


func _finish() -> void:
	for k: String in _bad:
		# Only the open world fails the test; the other scenes are listed in the report.
		if not k.begins_with("res://scenes/main.tscn"):
			continue
		var g: Array = _bad[k]
		if g[2] > 0 and g[3] < -1.6 and g[3] > -90.0:
			_failures.append("%s: %d buried (worst %.2f m)" % [k, g[2], g[3]])
		if g[1] > 0:
			_failures.append("%s: %d floating (worst %.2f m)" % [k, g[1], g[3]])
	if _failures.is_empty():
		print("PROP GROUND TEST PASSED")
		quit(0)
	else:
		for m in _failures:
			printerr("FAIL: ", m)
		quit(1)
