class_name CampDialogue
extends RefCounted
## What every Base Camp NPC says, and what their choices do.
##
## A dialogue node is {"text": String, "choices": [choice, ...]}.
## A choice is {"text": String, "next": node id ("" ends the talk),
## "action": optional action string run before moving on}.
## Actions: "accept:<quest>", "turn_in:<quest>", "buy:<item>:<price>",
## "sell:<item>", "bet:<amount>", "travel", "buy_tent".
## Juniper only sells what the learning bench has unlocked (Learning.unlocked_items).
## Quest lists and the shop are built on the fly from the quest log and stash.

const SHOP := [
	[&"chalk", 40],
	[&"energy_bar", 25],
	[&"rope", 120],
]
const SELLABLE: Array[StringName] = [&"lost_camera", &"energy_bar", &"ice_axe", &"chalk", &"rope"]


static func node(npc_id: StringName, id: String) -> Dictionary:
	match npc_id:
		&"mags":
			return _mags(id)
		&"juniper":
			return _juniper(id)
		&"ray":
			return _ray(id)
		&"dusty":
			return _dusty(id)
		&"marlo", &"juno", &"nia", &"dax":
			return _driver(npc_id, id)
	if WorldTalk.knows(npc_id):
		return WorldTalk.node(npc_id, id)
	return {"text": "...", "choices": [_bye()]}


## The Learning autoload (tent and learning bench), or null if it isn't loaded.
static func learning() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node_or_null(^"Learning")


## What Juniper sells right now: [[item id, price], ...].
static func shop() -> Array:
	var l := learning()
	if l == null:
		return SHOP
	var out: Array = []
	for id: StringName in l.call(&"unlocked_items"):
		out.append([id, LearnTree.price(id)])
	return out


## Runs an action and returns a line to show the player ("" for none).
## `quests` is the Quests autoload.
static func act(action: String, quests: Node) -> String:
	var parts := action.split(":")
	match parts[0]:
		"accept":
			var id := StringName(parts[1])
			if quests.accept(id):
				return "Quest taken: %s" % quests.info(id)["title"]
		"turn_in":
			var id := StringName(parts[1])
			var reward: String = quests.turn_in(id)
			if reward != "":
				return "Quest done! Reward: %s" % reward
			return "You don't have what it takes yet."
		"buy":
			var item := StringName(parts[1])
			var price := int(parts[2])
			var l := learning()
			if l != null and bool(l.call(&"is_upgrade", item)):
				if not EconomyLink.spend_money(price):
					return "Not enough money for that."
				l.call(&"grant_upgrade", item)
				return "Bought the %s. It's yours for good." % EconomyLink.item_name(item)
			if EconomyLink.buy_item(item, price):
				return "Bought %s for %d Bolts." % [EconomyLink.item_name(item), price]
			return "Not enough money for that."
		"sell":
			var item := StringName(parts[1])
			var paid := EconomyLink.sell_item(item)
			if paid > 0:
				return "Sold %s for %d Bolts." % [EconomyLink.item_name(item), paid]
			return "You don't have that."
		"bet":
			return _roll(int(parts[1]))
		"buy_tent":
			var l := learning()
			if l == null:
				return ""
			if bool(l.get(&"owns_tent")):
				return "You've already got a tent."
			if l.call(&"buy_tent"):
				return "Bought a tent! It's pitched among the south-west tents. Your stash is in its chest."
			return "Not enough money for a tent."
	return ""


## True if an action's result line says it didn't work (for the "no" sound).
static func is_failure(result: String) -> bool:
	for start in ["Not enough", "You don't", "You can't", "You've already"]:
		if result.begins_with(start):
			return true
	return false


# --- Old Mags: retired guide, runs the route board (quests) ---------------------

static func _mags(id: String) -> Dictionary:
	match id:
		"start":
			return {"text": "Welcome to Base Camp, kid. Everyone starts here: no fights, no falls that matter. "
				+ "Check the route board if you want work.",
				"choices": [
					{"text": "Got any work for me?", "next": "quests"},
					{"text": "What is this place?", "next": "lore"},
					{"text": "See you.", "next": ""},
				]}
		"lore":
			return {"text": "Last flat ground before the canyon. Climbers rest, trade and brag here. "
				+ "Juniper sells gear, Ray takes bets, Dusty drives the shuttle out to the walls. "
				+ "Out there, what you carry down is yours. What you drop is someone else's.",
				"choices": [{"text": "Back", "next": "start"}]}
		"quests":
			return _quest_menu(&"mags", "Here's what's on the board.", "start")
	return _mags("start")


# --- Canyon Shuttle drivers at the road tunnels: a paid early ride home -----------------

static func shuttle_fare() -> int:
	var tuning := load("res://tuning/tuning.tres") as Tuning
	return tuning.shuttle_fare if tuning != null else 120


static func _driver(who: StringName, id: String) -> Dictionary:
	var name := String(who).capitalize()
	var fare := shuttle_fare()
	match id:
		"lore":
			return {"text": "Old mining road. The ridge closed it off years back, so the rockslide at the end stays. "
				+ "I park here for climbers who've had enough of the canyon.",
				"choices": [{"text": "Back", "next": "start"}]}
		"extract":
			return {"text": ("Proper way out is the big extraction tower: finish the route, and the run counts "
				+ "(quests, records, all of it). But if you'd rather not, I'll drive you home for %d Bolts. "
				+ "You keep your pack, it just doesn't count as an extraction.") % fare,
				"choices": [{"text": "Back", "next": "start"}]}
	return {"text": "Welcome aboard, climber. %s, Canyon Shuttle. Need a ride back to Base Camp?" % name,
		"choices": [
			{"text": "Ride to Base Camp  (%d Bolts)" % fare, "next": "start", "action": "shuttle_ride"},
			{"text": "What is this place?", "next": "lore"},
			{"text": "How do I extract?", "next": "extract"},
			{"text": "See you.", "next": ""},
		]}


# --- Juniper: gear loft, buys and sells, has one quest ----------------------------

static func _juniper(id: String) -> Dictionary:
	match id:
		"start":
			return {"text": "Gear Loft's open. Chalk, rope, food. I'll buy what you haul back too, fair prices.",
				"choices": [
					{"text": "Let me see your gear.", "next": "", "action": "shop"},
					{"text": "I've got stuff to sell.", "next": "", "action": "shop"},
					{"text": "Need a hand with anything?", "next": "quests"},
					_tent_choice(),
					{"text": "Bye.", "next": ""},
				]}
		"buy":
			var choices: Array = []
			for entry: Array in shop():
				var item: StringName = entry[0]
				choices.append({"text": "Buy %s  (%d Bolts)" % [EconomyLink.item_name(item), entry[1]],
					"next": "buy", "action": "buy:%s:%d" % [item, entry[1]]})
			choices.append({"text": "Back", "next": "start"})
			var intro := "You have %d Bolts. What'll it be?" % EconomyLink.money()
			if learning() != null:
				intro += "\nLearn blueprints at the bench in your tent and I'll stock better gear."
			return {"text": intro, "choices": choices}
		"sell":
			var choices: Array = []
			for item in SELLABLE:
				if EconomyLink.has_item(item):
					choices.append({"text": "Sell %s  (%d Bolts)" % [EconomyLink.item_name(item), EconomyLink.item_value(item)],
						"next": "sell", "action": "sell:%s" % item})
			choices.append({"text": "Back", "next": "start"})
			var text := "Let's see what you've got." if choices.size() > 1 \
				else "Your stash is empty. Go find something in the canyon."
			return {"text": text, "choices": choices}
		"quests":
			return _quest_menu(&"juniper", "Just the one thing.", "start")
		"tent_owned":
			return {"text": "Pitched it myself. The chest holds your stash, the cot fixes you up, "
				+ "and the bench is where you learn the good stuff.",
				"choices": [{"text": "Back", "next": "start"}]}
	return _juniper("start")


## Juniper's tent offer, or a harmless line once you own one.
static func _tent_choice() -> Dictionary:
	var l := learning()
	if l == null or bool(l.get(&"owns_tent")):
		return {"text": "How's my tent holding up?", "next": "tent_owned"}
	return {"text": "Buy a tent  (%d Bolts)" % int(l.call(&"tent_price")), "next": "start", "action": "buy_tent"}


# --- Lucky Ray: dice stall ------------------------------------------------------

static func _ray(id: String) -> Dictionary:
	if id == "rules":
		return {"text": "Two dice each. Beat my total and I pay double your bet. Tie, you get it back. "
			+ "Lose, I keep it. Simple as gravity.",
			"choices": [{"text": "Back", "next": "start"}]}
	return {"text": "Feeling lucky? You've got %d Bolts." % EconomyLink.money(),
		"choices": [
			{"text": "Bet 20 Bolts", "next": "start", "action": "bet:20"},
			{"text": "Bet 50 Bolts", "next": "start", "action": "bet:50"},
			{"text": "Bet 100 Bolts", "next": "start", "action": "bet:100"},
			{"text": "How does it work?", "next": "rules"},
			{"text": "Not today.", "next": ""},
		]}


static func _roll(bet: int) -> String:
	if not EconomyLink.spend_money(bet):
		return "You can't cover that bet."
	var you := randi_range(1, 6) + randi_range(1, 6)
	var ray := randi_range(1, 6) + randi_range(1, 6)
	if you > ray:
		EconomyLink.add_money(bet * 2)
		return "You rolled %d, Ray rolled %d. You win %d Bolts!" % [you, ray, bet]
	if you == ray:
		EconomyLink.add_money(bet)
		return "You rolled %d, Ray rolled %d. A tie: bet returned." % [you, ray]
	return "You rolled %d, Ray rolled %d. Ray keeps your %d Bolts." % [you, ray, bet]


# --- Dusty: shuttle driver ------------------------------------------------------

static func _dusty(id: String) -> Dictionary:
	if id == "route":
		return {"text": "It drops you on the canyon floor. Climb what you like, but only the top "
			+ "of the Extraction Tower gets you home with your pack. Press B up there and I'll fetch you.",
			"choices": [{"text": "Back", "next": "start"}]}
	return {"text": "Shuttle's warm. Ready to head out to the canyon?",
		"choices": [
			{"text": "Let's go. (Ride to the canyon)", "next": "", "action": "travel"},
			{"text": "How does the ride work?", "next": "route"},
			{"text": "Not yet.", "next": ""},
		]}


# --- Shared ---------------------------------------------------------------------

## Lists a giver's quests: take new ones, hand in ready ones.
static func _quest_menu(giver: StringName, intro: String, back: String) -> Dictionary:
	var quests := (Engine.get_main_loop() as SceneTree).root.get_node(^"Quests")
	quests.refresh()
	var lines: PackedStringArray = [intro]
	var choices: Array = []
	for id: StringName in quests.quests_from(giver, quests.State.READY):
		choices.append({"text": "Hand in: %s" % quests.info(id)["title"], "next": "quests", "action": "turn_in:%s" % id})
	for id: StringName in quests.quests_from(giver, quests.State.AVAILABLE):
		var q: Dictionary = quests.info(id)
		lines.append("- %s: %s (reward %s)" % [q["title"], q["text"], _reward_text(q)])
		choices.append({"text": "Take: %s" % q["title"], "next": "quests", "action": "accept:%s" % id})
	for id: StringName in quests.quests_from(giver, quests.State.ACTIVE):
		var q: Dictionary = quests.info(id)
		lines.append("- In progress: %s. %s" % [q["title"], q["text"]])
	if lines.size() == 1 and choices.is_empty():
		lines.append("Nothing new right now. Come back after your next climb.")
	choices.append({"text": "Back", "next": back})
	return {"text": "\n".join(lines), "choices": choices}


## "120 Bolts and 2 Pitons".
static func _reward_text(q: Dictionary) -> String:
	var parts: PackedStringArray = ["%d Bolts" % int(q.get("reward_money", 0))]
	var items: Dictionary = q.get("reward_items", {})
	for id: StringName in items:
		parts.append("%d %s" % [int(items[id]), String(ItemDB.display_name(id))])
	return " and ".join(parts)


static func _bye() -> Dictionary:
	return {"text": "Bye.", "next": ""}
