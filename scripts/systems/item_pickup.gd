class_name ItemPickup
extends Node3D
## An item lying on the ground after someone dropped it. Press E on it to take it
## (it goes in your pack on an expedition, your stash at Base Camp); walking over it
## does nothing. AI rivals or other players can call take() too. See Interactor.

const GROUP := &"item_pickups"

var item_id := StringName()
var count := 1
## Who dropped it (kept for AI rivals; walking over it no longer matters).
var dropped_by: Node3D

var _model: Node3D
var _t := 0.0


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
	add_to_group(&"interactables")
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


func interact_prompt() -> String:
	return "Pick up %s%s" % [ItemDB.display_name(item_id), "  x%d" % count if count > 1 else ""]


func interact_tap(_who: Node3D, _screen: Node) -> void:
	var got := take()
	var inv := get_node_or_null(^"/root/Inventory")
	if inv == null:
		return
	if got > 0:
		inv.use_feedback.emit("Picked up %s%s" % [ItemDB.display_name(item_id), "  x%d" % got if got > 1 else ""], true)
	else:
		inv.use_feedback.emit("No room for %s" % ItemDB.display_name(item_id).to_lower(), false)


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
