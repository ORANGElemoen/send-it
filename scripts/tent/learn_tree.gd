class_name LearnTree
extends RefCounted
## What you can learn at the learning bench in your tent, in tiers.
##
## Two kinds of entry:
## - "blueprint": learning it unlocks an item in Juniper's shop (you still buy the item).
## - "skill": learning it makes you better straight away (see Learning.grip_drain_scale etc).
## Each entry needs one of the entries in `needs` first (an empty list needs nothing).
## Learn costs come from tuning (learn_cost_tier_2, learn_cost_tier_3).
## Shop prices are here, next to the item they unlock.

## Tier 1: known from the start. These are always in Juniper's shop.
const STARTER_ITEMS: Array[StringName] = [&"chalk", &"energy_bar", &"rope", &"bandage", &"rental_shoes", &"trail_runners"]

## Juniper's price for every shop item, starter or learned.
const PRICES: Dictionary[StringName, int] = {
	&"chalk": 40, &"energy_bar": 25, &"rope": 120, &"bandage": 35,
	&"rental_shoes": 90, &"trail_runners": 90,
	&"alpine_pack": 450, &"crag_shoes": 220, &"fell_runners": 220, &"approach_shoes": 260,
	&"comp_shoes": 480, &"peak_runners": 480, &"haul_boots": 520, &"send_kicks": 540,
	&"liquid_chalk": 70, &"trail_mix": 45, &"steel_axe": 260, &"first_aid": 120,
	&"chalk_bucket": 150, &"summit_ration": 110, &"titanium_axe": 600, &"big_pack": 900,
}

const TIER_2: Array[StringName] = [&"bp_liquid_chalk", &"bp_trail_mix", &"bp_steel_axe", &"bp_first_aid",
	&"strong_grip_1", &"deep_lungs_1", &"bp_alpine_pack", &"bp_crag_shoes", &"bp_fell_runners", &"bp_approach_shoes"]

const NODES: Dictionary[StringName, Dictionary] = {
	# --- Tier 2 ---
	&"bp_liquid_chalk": {"tier": 2, "kind": "blueprint", "item": &"liquid_chalk", "needs": [],
		"name": "Liquid chalk", "icon": "chalk", "desc": "Gives back more grip than a chalk ball."},
	&"bp_trail_mix": {"tier": 2, "kind": "blueprint", "item": &"trail_mix", "needs": [],
		"name": "Trail mix", "icon": "energy_bar", "desc": "Gives back more stamina than an energy bar."},
	&"bp_steel_axe": {"tier": 2, "kind": "blueprint", "item": &"steel_axe", "needs": [],
		"name": "Steel axe", "icon": "climbing_axe", "desc": "Hits drain more of a rival's grip."},
	&"bp_first_aid": {"tier": 2, "kind": "blueprint", "item": &"first_aid", "needs": [],
		"name": "First-aid kit", "icon": "first_aid", "desc": "Heals a lot more than a bandage."},
	&"strong_grip_1": {"tier": 2, "kind": "skill", "needs": [],
		"name": "Strong Grip I", "icon": "ui_grip", "desc": "Grip drains 10% slower."},
	&"deep_lungs_1": {"tier": 2, "kind": "skill", "needs": [],
		"name": "Deep Lungs I", "icon": "ui_stamina", "desc": "15% more stamina."},
	&"bp_alpine_pack": {"tier": 2, "kind": "blueprint", "item": &"alpine_pack", "needs": [],
		"name": "Alpine pack", "icon": "ui_backpack", "desc": "Tier 2 backpack: 15 slots, lighter feeling load."},
	&"bp_crag_shoes": {"tier": 2, "kind": "blueprint", "item": &"crag_shoes", "needs": [],
		"name": "Crag climbing shoes", "icon": "crag_shoes", "desc": "One extra ring of grip."},
	&"bp_fell_runners": {"tier": 2, "kind": "blueprint", "item": &"fell_runners", "needs": [],
		"name": "Fell runners", "icon": "fell_runners", "desc": "14% faster on the ground."},
	&"bp_approach_shoes": {"tier": 2, "kind": "blueprint", "item": &"approach_shoes", "needs": [],
		"name": "Approach shoes", "icon": "approach_shoes", "desc": "Speed and stamina in one pair."},
	# --- Tier 3 ---
	&"bp_comp_shoes": {"tier": 3, "kind": "blueprint", "item": &"comp_shoes", "needs": [&"bp_crag_shoes"],
		"name": "Comp climbing shoes", "icon": "comp_shoes", "desc": "One and a half extra rings of grip."},
	&"bp_peak_runners": {"tier": 3, "kind": "blueprint", "item": &"peak_runners", "needs": [&"bp_fell_runners"],
		"name": "Peak runners", "icon": "peak_runners", "desc": "20% faster on the ground."},
	&"bp_haul_boots": {"tier": 3, "kind": "blueprint", "item": &"haul_boots", "needs": [&"bp_approach_shoes"],
		"name": "Haul boots", "icon": "haul_boots", "desc": "Stamina and carrying power."},
	&"bp_send_kicks": {"tier": 3, "kind": "blueprint", "item": &"send_kicks", "needs": [&"bp_crag_shoes", &"bp_fell_runners"],
		"name": "Send kicks", "icon": "send_kicks", "desc": "Grip ring and speed in one pair."},
	&"bp_chalk_bucket": {"tier": 3, "kind": "blueprint", "item": &"chalk_bucket", "needs": [&"bp_liquid_chalk"],
		"name": "Chalk bucket", "icon": "chalk", "desc": "Refills your grip all the way."},
	&"bp_summit_ration": {"tier": 3, "kind": "blueprint", "item": &"summit_ration", "needs": [&"bp_trail_mix"],
		"name": "Summit ration", "icon": "energy_bar", "desc": "Bonus stamina and a second wind that regrows stamina on the wall."},
	&"bp_titanium_axe": {"tier": 3, "kind": "blueprint", "item": &"titanium_axe", "needs": [&"bp_steel_axe"],
		"name": "Titanium axe", "icon": "climbing_axe", "desc": "Light, hits hard and reaches further."},
	&"bp_big_pack": {"tier": 3, "kind": "blueprint", "item": &"big_pack", "needs": TIER_2,
		"name": "Expedition pack", "icon": "ui_backpack", "desc": "Tier 3 backpack: 18 slots, much lighter feeling load."},
	&"strong_grip_2": {"tier": 3, "kind": "skill", "needs": [&"strong_grip_1"],
		"name": "Strong Grip II", "icon": "ui_grip", "desc": "Grip drains another 10% slower."},
	&"deep_lungs_2": {"tier": 3, "kind": "skill", "needs": [&"deep_lungs_1"],
		"name": "Deep Lungs II", "icon": "ui_stamina", "desc": "Another 15% more stamina."},
	&"pack_mule": {"tier": 3, "kind": "skill", "needs": TIER_2,
		"name": "Pack Mule", "icon": "ui_backpack", "desc": "Carry 25% more before a heavy pack slows you."},
}


static func has(id: StringName) -> bool:
	return NODES.has(id)


static func info(id: StringName) -> Dictionary:
	return NODES.get(id, {})


static func tier(id: StringName) -> int:
	return int(info(id).get("tier", 1))


static func ids_in_tier(t: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in NODES:
		if int(NODES[id]["tier"]) == t:
			out.append(id)
	return out


## The blueprint that unlocks an item, or &"" if none does (starter items, loot).
static func blueprint_for(item_id: StringName) -> StringName:
	for id: StringName in NODES:
		if NODES[id].get("item", &"") == item_id:
			return id
	return &""


## Every item Juniper can ever sell, in shop order.
static func shop_items() -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in PRICES:
		out.append(id)
	return out


static func price(item_id: StringName) -> int:
	return PRICES.get(item_id, ItemDB.value(item_id))
