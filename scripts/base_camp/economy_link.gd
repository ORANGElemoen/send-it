class_name EconomyLink
extends RefCounted
## The one place Base Camp talks to money and items.
##
## If the "Inventory" autoload from the economy system is loaded, every call
## goes to it. If not, a small stand-in wallet and stash here keep the hub
## playable on its own. Item ids: &"ice_axe", &"chalk", &"rope",
## &"energy_bar", &"lost_camera".

const START_MONEY := 150

## Fallback item table, used only when Inventory is missing.
const ITEMS := {
	&"chalk": {"name": "Chalk bag", "value": 25},
	&"rope": {"name": "Rope", "value": 80},
	&"energy_bar": {"name": "Energy bars", "value": 30},
	&"lost_camera": {"name": "Lost camera", "value": 120},
	&"ice_axe": {"name": "Old ice axe", "value": 200},
}

## Loot names on the canyon wall mapped to item ids.
const LOOT_IDS := {
	"Energy bars": &"energy_bar",
	"Lost camera": &"lost_camera",
	"Old ice axe": &"ice_axe",
}

static var _money := START_MONEY
static var _items: Dictionary = {}


static func inventory() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	return tree.root.get_node_or_null(^"Inventory")


static func has_real_inventory() -> bool:
	return inventory() != null


static func money() -> int:
	var inv := inventory()
	return int(inv.call(&"get_money")) if inv != null else _money


static func add_money(amount: int) -> void:
	var inv := inventory()
	if inv != null:
		inv.call(&"add_money", amount)
	else:
		_money += amount


static func spend_money(amount: int) -> bool:
	var inv := inventory()
	if inv != null:
		return bool(inv.call(&"spend_money", amount))
	if _money < amount:
		return false
	_money -= amount
	return true


static func add_item(id: StringName, count: int = 1) -> void:
	var inv := inventory()
	if inv != null:
		inv.call(&"add_item", id, count)
	else:
		_items[id] = int(_items.get(id, 0)) + count


static func has_item(id: StringName, count: int = 1) -> bool:
	var inv := inventory()
	if inv != null:
		return bool(inv.call(&"has_item", id, count))
	return int(_items.get(id, 0)) >= count


static func remove_item(id: StringName, count: int = 1) -> bool:
	var inv := inventory()
	if inv != null:
		return bool(inv.call(&"remove_item", id, count))
	if not has_item(id, count):
		return false
	_items[id] = int(_items[id]) - count
	return true


static func item_name(id: StringName) -> String:
	var inv := inventory()
	if inv != null and inv.has_method(&"item_info"):
		var info: Dictionary = inv.call(&"item_info", id)
		if info.has("name"):
			return str(info["name"])
	return str(ITEMS.get(id, {}).get("name", String(id).capitalize()))


static func item_value(id: StringName) -> int:
	var inv := inventory()
	if inv != null and inv.has_method(&"item_info"):
		var info: Dictionary = inv.call(&"item_info", id)
		if info.has("value"):
			return int(info["value"])
	return int(ITEMS.get(id, {}).get("value", 0))


## Sells one item for its value. Returns the money paid (0 if not owned).
static func sell_item(id: StringName) -> int:
	var inv := inventory()
	if inv != null and inv.has_method(&"sell_item"):
		return int(inv.call(&"sell_item", id, 1))
	if not remove_item(id):
		return 0
	var paid := item_value(id)
	add_money(paid)
	return paid


static func buy_item(id: StringName, price: int) -> bool:
	var inv := inventory()
	if inv != null and inv.has_method(&"buy_item"):
		return bool(inv.call(&"buy_item", id, 1, price))
	if not spend_money(price):
		return false
	add_item(id)
	return true


## Called by the van as you leave camp and when you ride back.
static func begin_expedition() -> void:
	var inv := inventory()
	if inv != null and inv.has_method(&"begin_expedition"):
		inv.call(&"begin_expedition")


static func end_expedition() -> void:
	var inv := inventory()
	if inv != null and inv.has_method(&"end_expedition"):
		inv.call(&"end_expedition")


## Fallback only: puts the loot you carried out of the canyon in the stash.
## With the real Inventory, it handles loot itself.
static func bank_loot(loot_names: Array[String]) -> void:
	if has_real_inventory():
		return
	for loot_name in loot_names:
		var id: StringName = LOOT_IDS.get(loot_name, &"")
		if id != &"":
			add_item(id)


## Tests use this to start from a clean slate.
static func reset_fallback() -> void:
	_money = START_MONEY
	_items.clear()
