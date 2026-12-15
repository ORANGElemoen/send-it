class_name ItemPickup
extends Node3D
## An item lying on the ground after someone dropped it. Walk over it to take it
## (it goes in your pack on an expedition, your stash at Base Camp). Whoever dropped
## it has to step away first, so it doesn't jump straight back. AI rivals or other
## players can call take() too.

const GROUP := &"item_pickups"
## How close you walk to pick it up, and how far the dropper must step away first.
const RADIUS := 0.9
const AWAY := 1.6

var item_id := StringName()
var count := 1
## Ignored until it has walked AWAY metres from the pickup.
var dropped_by: Node3D

var _model: Node3D
var _t := 0.0
var _players: Array[Node3D] = []
var _scan := 0.0


static func spawn(parent: Node, id: StringName, n: int, at: Vector3, by: Node3D = null) -> ItemPickup:
	var p := ItemPickup.new()
	p.item_id = id
	p.count = n
	p.dropped_by = by
	parent.add_child(p)
	p.global_position = _ground_below(parent, at)
	return p


func _ready() -> void:
	add_to_group(GROUP)
	_model = LootModel.build(item_id)
	_model.position.y = LootModel.SIZE * 0.6
	add_child(_model)
	# A soft ring on the ground so it reads as "something to pick up".
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.26
	torus.outer_radius = 0.32
	ring.mesh = torus
	ring.scale.y = 0.15
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(UiStyle.STAMINA, 0.8)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = mat
	ring.position.y = 0.02
	add_child(ring)


func _process(delta: float) -> void:
	_t += delta
	_model.rotation.y += delta * 0.8
	_model.position.y = LootModel.SIZE * 0.6 + sin(_t * 2.0) * 0.03
	_scan -= delta
	if _scan <= 0.0:
		_scan = 0.5
		_players.clear()
		for n in get_tree().root.find_children("*", "Player", true, false):
			if not bool(n.get("is_bot")):
				_players.append(n as Node3D)
	if is_instance_valid(dropped_by) and dropped_by.global_position.distance_to(global_position) > AWAY:
		dropped_by = null
	for p in _players:
		if is_instance_valid(p) and p != dropped_by and p.global_position.distance_to(global_position) < RADIUS:
			take()
			return


## Puts it into the player's inventory. Returns how many were taken (the rest stays).
func take() -> int:
	var inv := get_node_or_null(^"/root/Inventory")
	if inv == null:
		return 0
	var got: int = inv.call(&"add_item", item_id, count)
	count -= got
	if count <= 0:
		queue_free()
	return got


static func _ground_below(parent: Node, at: Vector3) -> Vector3:
	var space := (parent as Node3D).get_world_3d().direct_space_state if parent is Node3D else null
	if space == null:
		return at
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.5, at + Vector3.DOWN * 6.0, 1)
	var hit := space.intersect_ray(q)
	return hit.position if not hit.is_empty() else at
