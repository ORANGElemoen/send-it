extends Node
## Autoload "Learning": your tent and what you've learned at its learning bench.
##
## - Buy a tent from Juniper (buy_tent). The tent's chest is your stash; without a tent
##   you can't reach the stash (Inventory.stash_open is set by the scenes).
## - Learn blueprints and skills from LearnTree with Bolts (learn).
## - Juniper's shop asks is_unlocked(item_id) before listing an item.
## - Skills: other systems ask grip_drain_scale(), stamina_scale(), heavy_pack_scale()
##   and pack_bonus_slots().
## Saved to its own file so it never clashes with the inventory profile.
## Tests set save_path to their own file and call reset().

signal changed
signal learned(id: StringName)

const DEFAULT_SAVE := "user://learning.cfg"

var tuning: Tuning = preload("res://tuning/tuning.tres")
const SavePaths := preload("res://scripts/save_paths.gd")
var save_path := SavePaths.resolve(DEFAULT_SAVE)
var owns_tent := false
## Learned tree ids (LearnTree.NODES keys).
var _learned: Dictionary[StringName, bool] = {}
## One-off upgrades you bought (the big pack).
var _upgrades: Dictionary[StringName, bool] = {}


func _ready() -> void:
	load_state()


# --- Tent --------------------------------------------------------------------------

func tent_price() -> int:
	return tuning.tent_price


## The Bolts live in profile.cfg: save them with the purchase so a crash can't refund it.
func _save_wallet() -> void:
	var inv := get_node_or_null(^"/root/Inventory")
	if inv != null:
		inv.call(&"save_profile")


## Pays for the tent. False if you already own one or can't afford it.
func buy_tent() -> bool:
	if owns_tent or not Wallet.spend_money(tent_price()):
		return false
	owns_tent = true
	_save_wallet()
	_changed()
	return true


# --- Learning ------------------------------------------------------------------------

func is_learned(id: StringName) -> bool:
	return _learned.has(id)


func learned_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(_learned.keys())
	return out


func cost(id: StringName) -> int:
	return tuning.learn_cost_tier_3 if LearnTree.tier(id) >= 3 else tuning.learn_cost_tier_2


## Has the thing this entry needs from the tier before it.
func prerequisites_met(id: StringName) -> bool:
	var needs: Array = LearnTree.info(id).get("needs", [])
	if needs.is_empty():
		return true
	for n: StringName in needs:
		if is_learned(n):
			return true
	return false


## Why you can't learn it right now, or "" if you can.
func why_not(id: StringName) -> String:
	if not LearnTree.has(id):
		return "Unknown"
	if is_learned(id):
		return "Learned"
	if not owns_tent:
		return "Needs a tent"
	if not prerequisites_met(id):
		return "Learn one from the tier before first"
	if Wallet.get_money() < cost(id):
		return "Not enough Bolts"
	return ""


## Spends Bolts and learns it. False (nothing spent) if you can't.
func learn(id: StringName) -> bool:
	if why_not(id) != "" or not Wallet.spend_money(cost(id)):
		return false
	_learned[id] = true
	_save_wallet()
	learned.emit(id)
	_changed()
	return true


## Can Juniper sell this item? Starter items and items no blueprint covers are always
## unlocked; the rest need their blueprint learned.
func is_unlocked(item_id: StringName) -> bool:
	var bp := LearnTree.blueprint_for(item_id)
	return bp == &"" or is_learned(bp)


## Items Juniper can sell right now, in shop order.
func unlocked_items() -> Array[StringName]:
	var out: Array[StringName] = []
	for id in LearnTree.shop_items():
		if is_unlocked(id) and not (is_upgrade(id) and (has_upgrade(id) or is_pack_outgrown(id))):
			out.append(id)
	return out


# --- Upgrades (bought once, never carried) --------------------------------------------

func is_upgrade(item_id: StringName) -> bool:
	return bool(ItemDB.info(item_id).get("upgrade", false))


func has_upgrade(item_id: StringName) -> bool:
	return _upgrades.has(item_id)


func grant_upgrade(item_id: StringName) -> void:
	_upgrades[item_id] = true
	_changed()


# --- Skill effects ------------------------------------------------------------------

## Multiplies your grip drain on the wall (Strong Grip).
func grip_drain_scale() -> float:
	var levels := int(is_learned(&"strong_grip_1")) + int(is_learned(&"strong_grip_2"))
	return maxf(1.0 - tuning.strong_grip_per_level * levels, 0.1)


## Multiplies your max stamina (Deep Lungs).
func stamina_scale() -> float:
	var levels := int(is_learned(&"deep_lungs_1")) + int(is_learned(&"deep_lungs_2"))
	return 1.0 + tuning.deep_lungs_per_level * levels


## Multiplies the weight at which a pack counts as heavy (Pack Mule, and a better backpack).
func heavy_pack_scale() -> float:
	var scale := 1.0 + (tuning.pack_mule_bonus if is_learned(&"pack_mule") else 0.0)
	match pack_tier():
		2:
			scale *= tuning.alpine_pack_heavy_scale
		3:
			scale *= tuning.big_pack_heavy_scale
	return scale


## Backpack tier you carry: 1 (the pack you start with), 2 (Alpine) or 3 (Expedition).
func pack_tier() -> int:
	if has_upgrade(&"big_pack"):
		return 3
	if has_upgrade(&"alpine_pack"):
		return 2
	return 1


## How heavy a load feels (grip and stamina drain): 1.0 for the starter pack, less for better ones.
func pack_load_scale() -> float:
	match pack_tier():
		2:
			return tuning.alpine_pack_load
		3:
			return tuning.big_pack_load
	return 1.0


## Extra pack slots from the backpack you own (the best tier counts, they don't add up).
func pack_bonus_slots() -> int:
	match pack_tier():
		2:
			return tuning.alpine_pack_slots
		3:
			return tuning.big_pack_slots
	return 0


## Is this a backpack you no longer need, because you own one as good or better?
func is_pack_outgrown(item_id: StringName) -> bool:
	var t := int(ItemDB.info(item_id).get("pack_tier", 0))
	return t > 0 and pack_tier() >= t


# --- Saving --------------------------------------------------------------------------

func load_state() -> void:
	_learned.clear()
	_upgrades.clear()
	owns_tent = false
	var cfg := ConfigFile.new()
	if cfg.load(save_path) == OK:
		owns_tent = bool(cfg.get_value("tent", "owned", false))
		for id: String in cfg.get_value("learning", "learned", []):
			if LearnTree.has(StringName(id)):
				_learned[StringName(id)] = true
		for id: String in cfg.get_value("learning", "upgrades", []):
			_upgrades[StringName(id)] = true
	changed.emit()


func save_state() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("tent", "owned", owns_tent)
	cfg.set_value("learning", "learned", _learned.keys().map(func(k: StringName) -> String: return str(k)))
	cfg.set_value("learning", "upgrades", _upgrades.keys().map(func(k: StringName) -> String: return str(k)))
	cfg.save(save_path)


## Fresh start: no tent, nothing learned.
func reset() -> void:
	owns_tent = false
	_learned.clear()
	_upgrades.clear()
	_changed()


func _changed() -> void:
	changed.emit()
	save_state()
