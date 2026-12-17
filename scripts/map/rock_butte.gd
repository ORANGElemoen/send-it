@tool
class_name RockButte
extends MapStage
## A raised ledge camp (later: cave) sculpted into the ground itself: a steep, rounded rock face
## with a wandering outline rises from the valley to a flat top, set against a big cliff so the top
## merges into it. There are no blocks: the ground is the rock. A TerrainFace route runs up the
## front, rest ledges every 8 m, and a camp, chest and flag wait on top.
## Origin: the plateau's front edge at ground level, +z out of the rock, the rock behind.

enum Kind { PERCH, CAVE }

@export var site_name: String = "Ledge Camp"
@export var kind: Kind = Kind.PERCH
@export_range(1, 3) var grade: int = 1
## How far the top is above the ground at the foot.
@export_range(8, 50, 0.5) var height: float = 22.0
## Half size of the top (across, deep). The deep end is buried in the cliff.
@export var half: Vector2 = Vector2(9.0, 8.0)
## Width of the steep skirt (metres of ground it takes up).
@export_range(2.0, 12.0, 0.5) var edge: float = 5.0
@export_range(1, 3) var loot_tier: int = 1

var _settled := false


func _init() -> void:
	radius = 12.0


func terrain_buttes() -> Array[Dictionary]:
	# The rectangle's middle is `half.y` behind the origin; yaw turns local into world axes.
	var centre := global_transform * Vector3(0, 0, -half.y)
	var yaw := global_rotation.y
	return [{"pos": Vector2(centre.x, centre.z), "yaw": yaw, "half": half, "corner": 4.0, "y0": global_position.y,
			"height": height, "edge": edge, "wobble": 2.2}]


func terrain_pads() -> Array[Vector4]:
	return []


func spawn_local() -> Vector3:
	return Vector3(0, 0.1, edge + 5.0)


func _dress_ground() -> void:
	pass


func _build_stage() -> void:
	stage_name = site_name
	blurb = "%s, %d m up" % [MapKit.GRADE_NAMES[grade], roundi(height)]
	_settled = false


func face() -> TerrainFace:
	return get_node_or_null("Route") as TerrainFace


## Where you stand on top (world space).
func shelf_point() -> Vector3:
	return global_transform * Vector3(0, height + 0.1, -half.y * 0.6)


## Builds everything that sits on the ground once the terrain exists.
func settle(terrain: WorldTerrain) -> void:
	super.settle(terrain)
	if _settled:
		return
	_settled = true
	var tint: Color = [Color("f0b88c"), Color("e8946a"), Color("d98256")][grade - 1]
	var route := TerrainFace.new()
	route.name = "Route"
	route.route_name = site_name
	route.grade = grade
	route.width = 4.0
	route.rock_tint = tint
	route.seed_value = seed_value
	route.terrain = terrain
	# The foot: where the skirt meets the ground, in front of the face.
	var foot := global_transform * Vector3(0, 0, edge * 0.9)
	var ground := terrain.height_at(foot.x, foot.z)
	route.position = to_local(Vector3(foot.x, ground, foot.z))
	route.height = global_position.y + height - ground
	add_child(route)
	route.place(terrain)
	_top_dressing(terrain)


## A point on the top plateau (local x, z), standing on the real ground.
func _on_top(terrain: WorldTerrain, x: float, z: float) -> Vector3:
	var w := global_transform * Vector3(x, 0, z)
	return to_local(Vector3(w.x, terrain.height_at(w.x, w.z), w.z))


## How deep the flat top is: metres inward from the front edge until the cliff behind rises past it.
func _flat_depth(terrain: WorldTerrain) -> float:
	var top := global_position.y + height
	var d := 1.0
	while d < half.y * 2.0:
		var w := global_transform * Vector3(0, 0, -d)
		if terrain.height_at(w.x, w.z) > top + 1.0:
			break
		d += 0.5
	return maxf(d - 1.0, 2.5)


func _top_dressing(terrain: WorldTerrain) -> void:
	var d := _flat_depth(terrain)
	MapKit.flag(self, _on_top(terrain, half.x * 0.55, -d * 0.3), MapKit.GRADE_COLORS[grade], 3.2)
	MapKit.container_spot(self, _on_top(terrain, half.x * 0.35, -d * 0.75), 0, loot_tier)
	MapKit.loot_spot(self, _on_top(terrain, -half.x * 0.2, -d * 0.45), loot_tier)
	MapKit.loot_spot(self, _on_top(terrain, half.x * 0.7, -d * 0.55), 1)
	if kind == Kind.PERCH:
		MapKit.camp_prop(self, "tent", _on_top(terrain, -half.x * 0.45, -d * 0.6), 0.3, 1.0, true)
		NightLight.lantern(self, _on_top(terrain, 0.0, -d * 0.5), 1.8, 10.0)
