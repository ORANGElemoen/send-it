class_name RivalBag
extends DeathBag
## The pack of a rival you took down: loot it like your own death bag (E opens it
## next to your inventory, hold E takes it all). Unlike your own bag it is never
## remembered between runs and doesn't replace or get replaced by yours.


static func drop(parent: Node3D, bag_items: Array, at: Vector3) -> RivalBag:
	var bag := RivalBag.new()
	bag.name = "RivalBag"
	bag.items = bag_items
	parent.add_child(bag)
	bag.global_position = ItemPickup._ground_below(parent, at)
	return bag


func _ready() -> void:
	super._ready()
	remove_from_group(&"death_bags")
	add_to_group(&"rival_bags")


func interact_tap(_who: Node3D, screen: Node) -> void:
	if screen != null and screen.has_method(&"open_container"):
		screen.call(&"open_container", "RIVAL'S BACKPACK", items, sync, take_all)


## Doesn't touch Inventory.death_bag (that's only for your own pack).
func sync() -> void:
	if items.is_empty():
		remove_from_group(&"interactables")
		queue_free()
