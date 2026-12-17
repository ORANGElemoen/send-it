extends Node
## Autoload "Quests": the quest list, what you've taken on, and progress.
##
## Quests come from NPCs in Base Camp. Gameplay reports what happened
## (a route sent, loot carried out) and quests that are met become "ready";
## you hand them in to the NPC who gave them for the reward.
## Progress is saved in user://quests.cfg (headless test runs use a test file), so
## a finished quest stays finished and its reward can't be collected twice.

signal quest_changed(id: StringName)
## You gave a quest up from the tracker. It is offered again by its NPC.
signal quest_abandoned(id: StringName)
## A route was topped out. `difficulty` is 0 (V0, green circle) and up.
signal route_sent(route_name: String, difficulty: int)

enum State { LOCKED, AVAILABLE, ACTIVE, READY, DONE }

## Every quest. type "event" counts things that happen in the canyon: `event` is the
## name gameplay reports (piton_placed, piton_caught, race_won, bag_recovered), `count`
## how many times. Type is "send" (top out a route of at least min_difficulty,
## optionally in one area), "fetch" (bring back an item) or "extract"
## (carry loot worth at least min_value out in one run).
## "place" (optional) is where the world map and compass put the quest's "?": a stage
## name, or "@bag" for your dropped pack. Quests without one (the Camp Boulder, which
## is in Base Camp) get no marker.
## Add new quests here; the NPC with that giver id offers them.
const QUESTS := {
	&"warm_up": {
		"title": "Warm-up",
		"giver": &"mags",
		"text": "Top out the Camp Boulder behind the fire. Feet on top counts.",
		"type": "send", "area": "camp", "min_difficulty": 0,
		"reward_money": 50,
	},
	&"first_send": {
		"title": "First Send",
		"giver": &"mags",
		"text": "Take the shuttle to the canyon and top out any wall.",
		"type": "send", "area": "canyon", "min_difficulty": 0,
		"place": "Practice Slab",
		"reward_money": 150, "reward_items": {&"chalk": 2},
		"requires": &"warm_up",
	},
	&"anchor_point": {
		"title": "Anchor Point",
		"giver": &"juniper",
		"text": "Never trust your hands alone. Hammer in 3 pitons on canyon walls (X while climbing). They're 60 Bolts a stack here.",
		"type": "event", "event": &"piton_placed", "count": 3,
		"place": "Practice Slab",
		"reward_money": 120, "reward_items": {&"pitons": 2},
		"requires": &"first_send",
	},
	&"saved_by_the_peg": {
		"title": "Saved by the Peg",
		"giver": &"juniper",
		"text": "Run out of grip above one of your pitons and let it catch you. Yes, on purpose.",
		"type": "event", "event": &"piton_caught", "count": 1,
		"place": "Red Spire",
		"reward_money": 200, "reward_items": {&"pitons": 3},
		"requires": &"anchor_point",
	},
	&"go_back_for_it": {
		"title": "Go Back for It",
		"giver": &"juniper",
		"text": "Went down with a loaded pack? It waits where you fell, marked by a beam. Walk back and get it.",
		"type": "event", "event": &"bag_recovered", "count": 1, "retro": true,
		"place": "@bag",
		"reward_money": 100, "reward_items": {&"energy_bar": 2},
		"requires": &"first_send",
	},
	&"rival_duel": {
		"title": "Prove It",
		"giver": &"mags",
		"text": "Rivals wait at the foot of the routes. Walk up to one, press E to challenge it to a race, and top out first.",
		"type": "event", "event": &"duel_won", "count": 1,
		"place": "Practice Slab",
		"reward_money": 200, "reward_items": {&"chalk": 2},
		"requires": &"first_send",
	},
	&"race_day": {
		"title": "Race Day",
		"giver": &"mags",
		"text": "A rival climbs the Extraction Tower. Top out before it does and extract.",
		"type": "event", "event": &"race_won", "count": 1,
		"place": "Extraction Tower",
		"reward_money": 300, "reward_items": {&"chalk": 3},
		"requires": &"first_send",
	},
	&"lost_axe": {
		"title": "The Lost Axe",
		"giver": &"juniper",
		"text": "My old ice axe is stuck somewhere on the canyon wall. Bring it back.",
		"type": "fetch", "item": &"ice_axe",
		"place": "Abandoned Camp",
		"reward_money": 250, "reward_items": {&"rope": 1},
	},
	&"pack_mule": {
		"title": "Pack Mule",
		"giver": &"mags",
		"text": "Carry out loot worth 300 Bolts or more in a single run.",
		"type": "extract", "min_value": 300,
		"place": "Extraction Tower",
		"reward_money": 200,
		"requires": &"first_send",
	},
	&"black_diamond": {
		"title": "Black Diamond",
		"giver": &"mags",
		"text": "Send a black diamond route (V5 or harder). The hard walls are V6.",
		"type": "send", "area": "", "min_difficulty": 5,
		"place": "Extraction Tower",
		"reward_money": 400,
		"requires": &"first_send",
	},
	&"project_v7": {
		"title": "The V7 Project",
		"giver": &"mags",
		"text": "Send a V7. Only the strongest in camp have done it: that is the Extraction Tower. Top it out.",
		"type": "send", "area": "", "min_difficulty": 7,
		"place": "Extraction Tower",
		"reward_money": 800, "reward_items": {&"chalk": 5},
		"requires": &"black_diamond",
	},
}

## Display names of quest givers.
const GIVERS := {&"mags": "Old Mags", &"juniper": "Juniper"}

const SAVE_PATH := "user://quests.cfg"
const TEST_SAVE_PATH := "user://test_quests.cfg"

## Where quest progress is saved. Tests can point this somewhere else.
var path := SAVE_PATH
var _state: Dictionary = {}
## How many times each "event" quest's event has happened since you took it.
var _progress: Dictionary = {}
## How many times each event has happened, ever (this save). Quests marked "retro" count
## what you did before you took them: picking your pack back up before talking to Juniper
## still counts.
var _seen: Dictionary = {}
## Loot names picked up on the current run (cleared when it ends).
var run_loot: Array[String] = []
var run_value := 0


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		path = TEST_SAVE_PATH  # test runs never touch the real save
	reset()
	load_progress()
	_hook_inventory.call_deferred()  # after every autoload is in the tree


func _hook_inventory() -> void:
	var inv := EconomyLink.inventory()
	if inv != null and inv.has_signal(&"item_added"):
		inv.connect(&"item_added", func(_id: StringName, _n: int) -> void: refresh())


func reset() -> void:
	_state.clear()
	for id: StringName in QUESTS:
		_state[id] = State.AVAILABLE if not QUESTS[id].has("requires") else State.LOCKED
	_progress.clear()
	_seen.clear()
	run_loot.clear()
	run_value = 0


## Reads saved progress over the fresh state. Unknown quests and odd values are ignored.
func load_progress() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	for id: StringName in QUESTS:
		# (get_value with a null default still logs an error for a missing key.)
		if cfg.has_section_key("quests", String(id)):
			var saved: Variant = cfg.get_value("quests", String(id))
			if saved is int and int(saved) >= State.AVAILABLE and int(saved) <= State.DONE:
				_state[id] = int(saved) as State
		if cfg.has_section_key("progress", String(id)):
			var done: Variant = cfg.get_value("progress", String(id))
			if done is int and int(done) > 0:
				_progress[id] = int(done)
	if cfg.has_section("seen"):
		for key in cfg.get_section_keys("seen"):
			var n: Variant = cfg.get_value("seen", key)
			if n is int and int(n) > 0:
				_seen[StringName(key)] = int(n)
	# Quests unlocked by finished ones are open even if the save predates them.
	for id: StringName in QUESTS:
		var req: StringName = QUESTS[id].get("requires", &"")
		if state(id) == State.LOCKED and req != &"" and state(req) == State.DONE:
			_state[id] = State.AVAILABLE


## Writes progress to disk (through a temp file, so a crash can't leave half a save).
func save_progress() -> void:
	var cfg := ConfigFile.new()
	for id: StringName in QUESTS:
		cfg.set_value("quests", String(id), int(state(id)))
		cfg.set_value("progress", String(id), progress(id))
	for event: StringName in _seen:
		cfg.set_value("seen", String(event), int(_seen[event]))
	var tmp := path + ".tmp"
	if cfg.save(tmp) != OK:
		return
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path))
	if err != OK:
		cfg.save(path)  # couldn't swap the files (some platforms): write it directly


func progress(id: StringName) -> int:
	return int(_progress.get(id, 0))


func state(id: StringName) -> State:
	return _state.get(id, State.LOCKED)


func info(id: StringName) -> Dictionary:
	return QUESTS.get(id, {})


## Quests this NPC has for you in a given state.
func quests_from(giver: StringName, s: State) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in QUESTS:
		if QUESTS[id]["giver"] == giver and state(id) == s:
			out.append(id)
	return out


## Active and ready quests, for the tracker on screen.
func tracked() -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in QUESTS:
		if state(id) == State.ACTIVE or state(id) == State.READY:
			out.append(id)
	return out


func accept(id: StringName) -> bool:
	if state(id) != State.AVAILABLE:
		return false
	_progress[id] = 0
	var q: Dictionary = QUESTS[id]
	if q.get("retro", false) and q["type"] == "event":
		_progress[id] = mini(int(_seen.get(q["event"], 0)), int(q["count"]))
	_set_state(id, State.ACTIVE)
	if q.get("retro", false) and progress(id) >= int(q.get("count", 1)):
		_set_state(id, State.READY)
	refresh()
	return true


## Give up an active (or ready) quest. Its progress resets and its NPC offers it again.
func abandon(id: StringName) -> bool:
	if state(id) != State.ACTIVE and state(id) != State.READY:
		return false
	_progress[id] = 0
	_set_state(id, State.AVAILABLE)
	quest_abandoned.emit(id)
	return true


## Hand in a ready quest: takes any fetched item and pays the reward.
## Returns a line describing the reward, or "" if it isn't ready.
func turn_in(id: StringName) -> String:
	refresh()
	if state(id) != State.READY:
		return ""
	var q: Dictionary = QUESTS[id]
	if q["type"] == "fetch":
		if not EconomyLink.remove_item(q["item"]):
			_set_state(id, State.ACTIVE)
			return ""
	var reward: int = q.get("reward_money", 0)
	EconomyLink.add_money(reward)
	var parts: PackedStringArray = ["%d Bolts" % reward]
	var items: Dictionary = q.get("reward_items", {})
	for item: StringName in items:
		EconomyLink.add_item(item, items[item])
		parts.append("%d x %s" % [items[item], EconomyLink.item_name(item)])
	_set_state(id, State.DONE)
	for other: StringName in QUESTS:
		if QUESTS[other].get("requires", &"") == id and state(other) == State.LOCKED:
			_set_state(other, State.AVAILABLE)
	return ", ".join(parts)


## One line for the tracker or dialogue: "Warm-up: top out ... (ready!)".
func describe(id: StringName) -> String:
	var q := info(id)
	var tail := "  [hand in to %s]" % GIVERS.get(q["giver"], "") if state(id) == State.READY else ""
	var count := ""
	if q["type"] == "event" and state(id) == State.ACTIVE and int(q["count"]) > 1:
		count = "  (%d/%d)" % [progress(id), int(q["count"])]
	return "%s%s%s" % [q["title"], count, tail]


# --- Reports from gameplay ------------------------------------------------------

## A route was topped out. area: "camp" or "canyon" for now.
func report_send(route_name: String, area: String, difficulty: int) -> void:
	route_sent.emit(route_name, difficulty)
	for id: StringName in QUESTS:
		var q: Dictionary = QUESTS[id]
		if state(id) != State.ACTIVE or q["type"] != "send":
			continue
		if difficulty >= int(q["min_difficulty"]) and (q["area"] == "" or q["area"] == area):
			_set_state(id, State.READY)


## Something happened in the canyon that "event" quests may be counting. amount -1
## takes one back (you pulled a piton out again), but never un-readies a quest.
func report_event(event: StringName, amount := 1) -> void:
	if amount > 0:
		_seen[event] = int(_seen.get(event, 0)) + amount
		# Only events a "retro" quest looks back on need saving here (others save on progress).
		for qid: StringName in QUESTS:
			if QUESTS[qid].get("retro", false) and QUESTS[qid].get("event", &"") == event:
				save_progress()
				break
	for id: StringName in QUESTS:
		var q: Dictionary = QUESTS[id]
		if state(id) != State.ACTIVE or q["type"] != "event" or q["event"] != event:
			continue
		_progress[id] = maxi(progress(id) + amount, 0)
		if progress(id) >= int(q["count"]):
			_set_state(id, State.READY)
		else:
			save_progress()
			quest_changed.emit(id)


func report_loot(item_name: String, value: int) -> void:
	run_loot.append(item_name)
	run_value += value


## You made it out of the canyon with your loot.
func report_extract() -> void:
	EconomyLink.bank_loot(run_loot)
	for id: StringName in QUESTS:
		var q: Dictionary = QUESTS[id]
		if state(id) == State.ACTIVE and q["type"] == "extract" and run_value >= int(q["min_value"]):
			_set_state(id, State.READY)
	run_loot.clear()
	run_value = 0
	refresh()


## The run ended without extracting (restart or ride back early).
func clear_run() -> void:
	run_loot.clear()
	run_value = 0


## Re-checks "fetch" quests against what you own.
func refresh() -> void:
	for id: StringName in QUESTS:
		var q: Dictionary = QUESTS[id]
		if q["type"] != "fetch":
			continue
		var has := EconomyLink.has_item(q["item"])
		if state(id) == State.ACTIVE and has:
			_set_state(id, State.READY)
		elif state(id) == State.READY and not has:
			_set_state(id, State.ACTIVE)


func _set_state(id: StringName, s: State) -> void:
	if _state.get(id) == s:
		return
	_state[id] = s
	quest_changed.emit(id)
	save_progress()


## Grade names for a difficulty: V-grade plus the trail-style mark.
static func grade_name(difficulty: int) -> String:
	var mark := "green circle"
	if difficulty >= 7:
		mark = "double black"
	elif difficulty >= 5:
		mark = "black diamond"
	elif difficulty >= 3:
		mark = "blue square"
	return "V%d (%s)" % [difficulty, mark]
