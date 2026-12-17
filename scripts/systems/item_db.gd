class_name ItemDB
extends RefCounted
## Every item in the game, in one table. Add a line here to add an item.
## kind: what the item is for. stack: how many fit in one slot.
## use: what happens when you use it (see Inventory.use_slot), or "" if it can't be used.

enum Kind { VALUABLE, GEAR, CONSUMABLE, QUEST }

const ITEMS: Dictionary[StringName, Dictionary] = {
	# Money found on an expedition. It's an item until you get it home: lost with the
	# pack if you go down, safe in the chalk pouch. Paid into the Wallet when you extract.
	&"bolts": {"name": "Loose Bolts", "kind": Kind.VALUABLE, "weight_kg": 0.001, "value": 1, "stack": 99999,
		"use": "", "desc": "Cash found out there. Put it in your pouch to keep it safe."},
	# Consumables
	&"chalk": {"name": "Chalk ball", "kind": Kind.CONSUMABLE, "weight_kg": 0.3, "value": 20, "stack": 5,
		"use": "grip", "desc": "Dry hands on the wall: refills grip."},
	&"energy_bar": {"name": "Energy bar", "kind": Kind.CONSUMABLE, "weight_kg": 0.4, "value": 15, "stack": 5,
		"use": "stamina", "desc": "Refills stamina."},
	&"water": {"name": "Water bottle", "kind": Kind.CONSUMABLE, "weight_kg": 1.0, "value": 10, "stack": 3,
		"use": "stamina_small", "desc": "Refills a little stamina."},
	&"bandage": {"name": "Bandage", "kind": Kind.CONSUMABLE, "weight_kg": 0.2, "value": 25, "stack": 5,
		"use": "heal_small", "desc": "Heals a little."},
	&"first_aid": {"tier": 2, "name": "First-aid kit", "kind": Kind.CONSUMABLE, "weight_kg": 1.0, "value": 80, "stack": 2,
		"use": "heal_big", "desc": "Heals a lot."},
	# Weapons and tools for the hotbar. "hud_count" shows a live count from combat.
	# The ice axe always lives in belt slot 1 (Inventory.ensure_axe): it can't be lost or sold.
	&"climbing_axe": {"name": "Ice axe", "kind": Kind.GEAR, "weight_kg": 1.2, "value": 0, "stack": 1,
		"use": "", "icon": "climbing_axe", "hint": "Left click to swing", "desc": "Your axe, always on your belt. Swing it at rivals within reach."},
	&"rocks": {"name": "Throwing rocks", "kind": Kind.GEAR, "weight_kg": 0.5, "value": 0, "stack": 5,
		"use": "", "icon": "ui_rock", "hud_count": "rocks", "hint": "F to throw",
		"desc": "Picked up off the ground. F throws one; on a wall you can always break one off the rock."},
	&"flare_pistol": {"name": "Flare pistol", "kind": Kind.GEAR, "weight_kg": 1.0, "value": 120, "stack": 1,
		"use": "", "icon": "ui_flare_gun", "hud_count": "ammo", "hint": "Right click aim, left click fire, R reload",
		"desc": "Found out there. Aim with right click, fire with left, both feet planted."},
	&"flares": {"name": "Flares", "kind": Kind.GEAR, "weight_kg": 0.1, "value": 10, "stack": 12,
		"use": "", "icon": "ui_flare_gun", "desc": "Ammo for the flare pistol. Each pistol you find has a few."},
	&"pistol": {"name": "Pistol", "kind": Kind.GEAR, "weight_kg": 1.0, "value": 300, "stack": 1,
		"use": "", "icon": "ui_pistol", "hud_count": "pistol_rounds", "hint": "Right click aim, left click fire, R reload",
		"desc": "Quick and light. Aim with right click, fire with left, both feet planted."},
	&"rifle": {"name": "Rifle", "kind": Kind.GEAR, "weight_kg": 3.5, "value": 600, "stack": 1,
		"use": "", "icon": "ui_rifle", "hud_count": "rifle_rounds", "hint": "Right click aim, hold left click to fire, R reload",
		"desc": "Automatic. Aim with right click, hold left to fire, both feet planted."},
	&"pistol_ammo": {"name": "Pistol rounds", "kind": Kind.GEAR, "weight_kg": 0.02, "value": 4, "stack": 48,
		"use": "", "icon": "ui_ammo", "desc": "Ammo for the pistol."},
	&"rifle_ammo": {"name": "Rifle rounds", "kind": Kind.GEAR, "weight_kg": 0.03, "value": 5, "stack": 60,
		"use": "", "icon": "ui_ammo", "desc": "Ammo for the rifle."},
	# Gear
	&"ice_axe": {"name": "Old ice axe", "kind": Kind.GEAR, "weight_kg": 6.0, "value": 200, "stack": 1,
		"use": "", "desc": "Heavy, old, still sharp. Traders love it."},
	&"rope": {"name": "Climbing rope", "kind": Kind.GEAR, "weight_kg": 4.0, "value": 60, "stack": 1,
		"use": "", "desc": "For anchors, later."},
	&"pitons": {"name": "Pitons", "kind": Kind.GEAR, "weight_kg": 0.5, "value": 30, "stack": 6,
		"use": "", "desc": "X on a wall hammers one in. If you slip, the highest piton below you catches you."},
	&"headlamp": {"name": "Headlamp", "kind": Kind.GEAR, "weight_kg": 0.3, "value": 60, "stack": 1,
		"use": "", "icon": "headlamp", "desc": "L turns it on. Needs batteries; underground it's pitch black without it."},
	&"battery": {"name": "Battery", "kind": Kind.CONSUMABLE, "weight_kg": 0.1, "value": 15, "stack": 6,
		"use": "", "icon": "battery", "desc": "About three minutes of headlamp light. Swapped in by itself when the last one runs flat."},
	# Valuables
	&"lost_camera": {"name": "Lost camera", "kind": Kind.VALUABLE, "weight_kg": 4.0, "value": 120, "stack": 1,
		"use": "", "desc": "Someone's holiday photos. Worth something."},
	&"old_watch": {"name": "Old watch", "kind": Kind.VALUABLE, "weight_kg": 0.3, "value": 140, "stack": 1,
		"use": "", "desc": "Small, light, valuable."},
	&"geode": {"name": "Geode", "kind": Kind.VALUABLE, "weight_kg": 3.0, "value": 220, "stack": 1,
		"use": "", "desc": "Crack it and it sparkles."},
	# Learned at the tent's learning bench, then bought from Juniper (see LearnTree).
	&"liquid_chalk": {"tier": 2, "name": "Liquid chalk", "kind": Kind.CONSUMABLE, "weight_kg": 0.3, "value": 35, "stack": 5,
		"use": "grip_big", "icon": "chalk", "desc": "Refills grip and adds a second full bar on top."},
	&"trail_mix": {"tier": 2, "name": "Trail mix", "kind": Kind.CONSUMABLE, "weight_kg": 0.3, "value": 22, "stack": 5,
		"use": "stamina_big", "icon": "energy_bar", "desc": "Refills stamina and adds bonus stamina on top of your max."},
	&"summit_ration": {"tier": 3, "name": "Summit ration", "kind": Kind.CONSUMABLE, "weight_kg": 0.5, "value": 55, "stack": 3,
		"use": "stamina_ration", "icon": "energy_bar",
		"desc": "Refills stamina, adds bonus stamina and a 30 s second wind: stamina regrows even on the wall."},
	&"chalk_bucket": {"tier": 3, "name": "Chalk bucket", "kind": Kind.CONSUMABLE, "weight_kg": 0.8, "value": 75, "stack": 2,
		"use": "grip_full", "icon": "chalk", "desc": "Refills grip and adds three more full bars on top: four in all."},
	&"steel_axe": {"tier": 2, "name": "Steel axe", "kind": Kind.GEAR, "weight_kg": 1.3, "value": 130, "stack": 1,
		"use": "", "icon": "climbing_axe", "axe": true, "hint": "Right click to swing",
		"desc": "Hits drain more of a rival's grip."},
	&"titanium_axe": {"tier": 3, "name": "Titanium axe", "kind": Kind.GEAR, "weight_kg": 0.8, "value": 300, "stack": 1,
		"use": "", "icon": "climbing_axe", "axe": true, "hint": "Right click to swing",
		"desc": "Light, hits hard and reaches further."},
	# Backpack tiers (bought once at Juniper's, kept forever, the best one you own is used).
	# Tier 1 is the pack you start with. Slots and weight numbers are in tuning.
	&"alpine_pack": {"tier": 2, "name": "Alpine pack", "kind": Kind.GEAR, "weight_kg": 0.0, "value": 0, "stack": 1,
		"use": "", "icon": "ui_backpack", "upgrade": true, "pack_tier": 2,
		"desc": "Tier 2 pack: 3 more slots, and your load feels 15% lighter. Bought once, kept forever."},
	&"big_pack": {"tier": 3, "name": "Expedition pack", "kind": Kind.GEAR, "weight_kg": 0.0, "value": 0, "stack": 1,
		"use": "", "icon": "ui_backpack", "upgrade": true, "pack_tier": 3,
		"desc": "Tier 3 pack: 6 more slots, and your load feels 30% lighter. Bought once, kept forever."},
	# Shoes: wear one pair (right-click it, or Wear in its menu). They are on your feet, so you
	# keep them if you go down. "shoe" holds what they give: grip = extra grip rings (refilled
	# whenever you stand on the ground), speed / stamina / carry = share more.
	&"rental_shoes": {"tier": 1, "name": "Rental climbing shoes", "kind": Kind.GEAR, "weight_kg": 0.6, "value": 60, "stack": 1,
		"use": "", "shoe": {"grip": 0.5}, "desc": "Sticky rubber. Half an extra ring of grip."},
	&"crag_shoes": {"tier": 2, "name": "Crag climbing shoes", "kind": Kind.GEAR, "weight_kg": 0.6, "value": 140, "stack": 1,
		"use": "", "shoe": {"grip": 1.0}, "desc": "Stiff edge and a sticky toe. One extra ring of grip."},
	&"comp_shoes": {"tier": 3, "name": "Comp climbing shoes", "kind": Kind.GEAR, "weight_kg": 0.5, "value": 300, "stack": 1,
		"use": "", "shoe": {"grip": 1.5}, "desc": "Race-fit, razor edge. One and a half extra rings of grip."},
	&"trail_runners": {"tier": 1, "name": "Trail runners", "kind": Kind.GEAR, "weight_kg": 0.7, "value": 60, "stack": 1,
		"use": "", "shoe": {"speed": 0.08}, "desc": "Light and quick. 8% faster on the ground."},
	&"fell_runners": {"tier": 2, "name": "Fell runners", "kind": Kind.GEAR, "weight_kg": 0.7, "value": 140, "stack": 1,
		"use": "", "shoe": {"speed": 0.14}, "desc": "Lugged for loose scree. 14% faster on the ground."},
	&"peak_runners": {"tier": 3, "name": "Peak runners", "kind": Kind.GEAR, "weight_kg": 0.6, "value": 300, "stack": 1,
		"use": "", "shoe": {"speed": 0.2}, "desc": "Carbon plate, all bounce. 20% faster on the ground."},
	&"approach_shoes": {"tier": 2, "name": "Approach shoes", "kind": Kind.GEAR, "weight_kg": 0.8, "value": 170, "stack": 1,
		"use": "", "shoe": {"speed": 0.08, "stamina": 0.1}, "desc": "The walk-in classic. 8% faster and 10% more stamina."},
	&"haul_boots": {"tier": 3, "name": "Haul boots", "kind": Kind.GEAR, "weight_kg": 1.2, "value": 320, "stack": 1,
		"use": "", "shoe": {"stamina": 0.15, "carry": 0.25}, "desc": "Built for the long carry. 15% more stamina and 25% more before the pack is heavy."},
	&"send_kicks": {"tier": 3, "name": "Send kicks", "kind": Kind.GEAR, "weight_kg": 0.6, "value": 340, "stack": 1,
		"use": "", "shoe": {"grip": 1.0, "speed": 0.1}, "desc": "Grip on the wall, legs on the ground. One extra grip ring and 10% faster."},
}

## Names that loot boxes on the walls use, mapped to item ids.
const LOOT_NAMES: Dictionary[String, StringName] = {
	"Energy bars": &"energy_bar",
	"Old ice axe": &"ice_axe",
	"Lost camera": &"lost_camera",
	"Cash tin": &"bolts",
	"Bolts": &"bolts",
}

## Items made up at runtime for loot boxes nobody added to the table.
static var _extra: Dictionary[StringName, Dictionary] = {}


static func has(id: StringName) -> bool:
	return ITEMS.has(id) or _extra.has(id)


## Full info for an item, or an empty Dictionary for unknown ids.
static func info(id: StringName) -> Dictionary:
	if ITEMS.has(id):
		return ITEMS[id]
	return _extra.get(id, {})


## Picture for the item: its own picture rendered from its 3D model
## (assets/ui/item_icons/<id>.png) if there is one, else the "icon" it names in
## assets/ui/icons/.
static func icon_name(id: StringName) -> String:
	if ResourceLoader.exists("res://assets/ui/item_icons/%s.png" % id):
		return str(id)
	return str(info(id).get("icon", id))


## Gear tier: 1 is always for sale, higher tiers need learning at the learning bench
## (Inventory.is_unlocked).
static func tier(id: StringName) -> int:
	return int(info(id).get("tier", 1))


static func display_name(id: StringName) -> String:
	return str(info(id).get("name", id))


static func weight(id: StringName) -> float:
	return float(info(id).get("weight_kg", 0.0))


## What a pair of shoes gives ({} if the item isn't a shoe): grip, speed, stamina, carry.
static func shoe(id: StringName) -> Dictionary:
	return info(id).get("shoe", {})


static func is_shoe(id: StringName) -> bool:
	return info(id).has("shoe")


static func value(id: StringName) -> int:
	return int(info(id).get("value", 0))


## What a stash or camp sale pays for one of this item: value times tuning.sell_ratio
## (at least 1 for anything worth something). Loose Bolts always pay face value.
static func sell_value(id: StringName) -> int:
	var v := value(id)
	if v <= 0 or id == &"bolts":
		return v
	var t := load("res://tuning/tuning.tres") as Tuning
	return maxi(1, roundi(v * (t.sell_ratio if t != null else 1.0)))


static func stack_size(id: StringName) -> int:
	return maxi(int(info(id).get("stack", 1)), 1)


static func kind(id: StringName) -> Kind:
	return int(info(id).get("kind", Kind.VALUABLE)) as Kind


static func kind_name(k: Kind) -> String:
	return ["Valuable", "Gear", "Consumable", "Quest"][k]


## Turns a loot box on a wall into (item id, count). A box of energy bars
## weighing 2 kg holds five 0.4 kg bars. Unknown names become a new valuable.
static func from_loot(item_name: String, weight_kg: float, loot_value: int) -> Dictionary:
	var id: StringName = LOOT_NAMES.get(item_name, StringName())
	if id == StringName():
		for known in ITEMS:
			if ITEMS[known]["name"] == item_name:
				id = known
	if id == StringName():
		id = StringName(item_name.to_snake_case())
		if not has(id):
			_extra[id] = {"name": item_name, "kind": Kind.VALUABLE, "weight_kg": weight_kg,
				"value": loot_value, "stack": 1, "use": "", "desc": "Found on a wall."}
	if id == &"bolts":
		return {"id": id, "count": maxi(loot_value, 1)}
	var count := maxi(roundi(weight_kg / maxf(weight(id), 0.01)), 1)
	return {"id": id, "count": count}
