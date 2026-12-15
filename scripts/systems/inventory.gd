extends Node
## Autoload "Inventory": what you carry and what you own.
##
## Three containers. PACK is on your back during an expedition and is lost if you
## go down. POUCH is the secure chalk pouch: a couple of small items that always
## come home. STASH lives at Base Camp and is never lost.
## Each container is a list of slots; a slot is {"id": StringName, "count": int}.
##
## Base Camp traders and quests use the short API at the top (add_item, has_item,
## remove_item, add_money, spend_money, get_money, sell_item, buy_item).
## Money itself lives in the Wallet autoload; it's forwarded here for convenience.

signal changed
signal item_added(item_id: StringName, count: int)
signal item_used(item_id: StringName)
signal expedition_started
signal expedition_ended(extracted: bool, summary: Dictionary)
signal money_changed(total: int)
## Going down drops the pack as a bag others could loot (AI rivals, later players).
## items: [{id, count}], where: world position.
signal pack_dropped(items: Array, where: Vector3)

enum { PACK, POUCH, STASH }

const DEFAULT_PROFILE := "user://profile.cfg"
const STARTER_PACK: Dictionary[StringName, int] = {&"chalk": 2, &"energy_bar": 1, &"bandage": 1}
const STARTER_STASH: Dictionary[StringName, int] = {&"chalk": 3, &"energy_bar": 2, &"water": 1, &"first_aid": 1}

var tuning: Tuning = preload("res://tuning/tuning.tres")
var profile_path := DEFAULT_PROFILE
## True between leaving Base Camp (or starting the test wall) and extracting or going down.
var in_expedition := false

var _slots: Array[Array] = [[], [], []]


func _ready() -> void:
	Wallet.money_changed.connect(func(total: int) -> void: money_changed.emit(total))
	load_profile()


# --- Base Camp API --------------------------------------------------------------

func get_money() -> int:
	return Wallet.get_money()


func add_money(amount: int) -> void:
	Wallet.add_money(amount)
	save_profile()


func spend_money(amount: int) -> bool:
	var ok := Wallet.spend_money(amount)
	if ok:
		save_profile()
	return ok


## Adds to the pack during an expedition, otherwise to the stash. If that's
## full, the rest goes to the other one. Returns how many were added.
func add_item(item_id: StringName, count: int = 1) -> int:
	if not ItemDB.has(item_id) or count <= 0:
		return 0
	var first := PACK if in_expedition else STASH
	var added := _add(first, item_id, count)
	if added < count:
		added += _add(STASH if first == PACK else PACK, item_id, count - added)
	if added > 0:
		item_added.emit(item_id, added)
		_changed()
	return added


## Counts everything you own: stash, pack and pouch.
func has_item(item_id: StringName, count: int = 1) -> bool:
	return count_of(item_id) >= count


## Takes from the stash first, then the pouch, then the pack. All or nothing.
func remove_item(item_id: StringName, count: int = 1) -> bool:
	if not has_item(item_id, count):
		return false
	var left := count
	for c in [STASH, POUCH, PACK]:
		left -= _remove(c, item_id, left)
		if left <= 0:
			break
	_changed()
	return true


## Sells from your things (stash first) at the item's value. Returns money earned.
func sell_item(item_id: StringName, count: int = 1, price_each: int = -1) -> int:
	if not remove_item(item_id, count):
		return 0
	var earned := (ItemDB.value(item_id) if price_each < 0 else price_each) * count
	add_money(earned)
	return earned


## Buys into the stash (or pack on an expedition). False if you can't afford it or there's no room.
func buy_item(item_id: StringName, count: int = 1, price_each: int = -1) -> bool:
	var cost := (ItemDB.value(item_id) if price_each < 0 else price_each) * count
	var dest := PACK if in_expedition else STASH
	if cost > get_money() or room_for(dest, item_id) + room_for(STASH if dest == PACK else PACK, item_id) < count:
		return false
	spend_money(cost)
	add_item(item_id, count)
	return true


## Loot box picked up on a wall (Climber.loot_picked). Goes in the pack.
func add_loot(item_name: String, weight_kg: float, loot_value: int) -> Dictionary:
	var loot := ItemDB.from_loot(item_name, weight_kg, loot_value)
	var added := _add(PACK, loot.id, int(loot.count))
	if added > 0:
		item_added.emit(loot.id, added)
		_changed()
	loot["added"] = added
	return loot


func item_info(item_id: StringName) -> Dictionary:
	var d := ItemDB.info(item_id).duplicate()
	if not d.is_empty():
		d["kind"] = ItemDB.kind_name(ItemDB.kind(item_id))
	return d


# --- Containers ------------------------------------------------------------------

func slots(c: int) -> Array:
	return _slots[c]


func capacity(c: int) -> int:
	match c:
		PACK:
			return tuning.pack_slots
		POUCH:
			return tuning.pouch_slots
		_:
			return tuning.stash_slots


func count_in(c: int, item_id: StringName) -> int:
	var n := 0
	for s: Dictionary in _slots[c]:
		if s.id == item_id:
			n += int(s.count)
	return n


func count_of(item_id: StringName) -> int:
	return count_in(PACK, item_id) + count_in(POUCH, item_id) + count_in(STASH, item_id)


func weight(c: int) -> float:
	var kg := 0.0
	for s: Dictionary in _slots[c]:
		kg += ItemDB.weight(s.id) * int(s.count)
	return kg


func value(c: int) -> int:
	var v := 0
	for s: Dictionary in _slots[c]:
		v += ItemDB.value(s.id) * int(s.count)
	return v


## What you have on your body: pack plus pouch. This is the climber's carried weight.
func carried_weight() -> float:
	return weight(PACK) + weight(POUCH)


func carried_value() -> int:
	return value(PACK) + value(POUCH)


## Most of this item one slot of a container can hold. Pouch slots hold one
## small stack each, at most pouch_max_kg per slot.
func stack_limit(c: int, item_id: StringName) -> int:
	var stack := ItemDB.stack_size(item_id)
	if c == POUCH:
		stack = mini(stack, floori(tuning.pouch_max_kg / maxf(ItemDB.weight(item_id), 0.0001)))
	return stack


## How many of this item would still fit in a container.
func room_for(c: int, item_id: StringName) -> int:
	var stack := stack_limit(c, item_id)
	if stack <= 0:
		return 0
	var room := (capacity(c) - _slots[c].size()) * stack
	for s: Dictionary in _slots[c]:
		if s.id == item_id:
			room += stack - int(s.count)
	return room


func pack_has_room_for(item_id: StringName, count: int = 1) -> bool:
	return room_for(PACK, item_id) >= count


## Moves the stack in a slot (or as much as fits) to another container.
## The stash can only be reached at Base Camp, not on an expedition.
func move(from: int, slot_index: int, to: int) -> bool:
	if from == to or slot_index < 0 or slot_index >= _slots[from].size():
		return false
	if in_expedition and (from == STASH or to == STASH):
		return false
	var s: Dictionary = _slots[from][slot_index]
	var moved := _add(to, s.id, int(s.count))
	if moved <= 0:
		return false
	s.count = int(s.count) - moved
	if int(s.count) <= 0:
		_slots[from].remove_at(slot_index)
	_changed()
	return true


## Uses one item from a slot: eat, bandage up, chalk up. Returns true if it did something.
func use_slot(c: int, slot_index: int) -> bool:
	if slot_index < 0 or slot_index >= _slots[c].size():
		return false
	var id: StringName = _slots[c][slot_index].id
	if not Vitals.apply_item(str(ItemDB.info(id).get("use", ""))):
		return false
	_remove(c, id, 1)
	item_used.emit(id)
	_changed()
	return true


## Uses the first item of this id found on your body (pouch, then pack).
func use_item(item_id: StringName) -> bool:
	for c in [POUCH, PACK]:
		for i in _slots[c].size():
			if _slots[c][i].id == item_id:
				return use_slot(c, i)
	return false


# --- Expedition ---------------------------------------------------------------------

## Leaving Base Camp. Starting again without extracting abandons the old pack.
func begin_expedition() -> void:
	if in_expedition:
		lose_pack()
	in_expedition = true
	expedition_started.emit()
	_changed()


## Made it out (topped out the extraction route, or rode the van back):
## everything in the pack goes to the stash. Returns {value, weight, items}.
func end_expedition() -> Dictionary:
	if not in_expedition:
		return {}
	var summary := {"value": carried_value(), "weight": carried_weight(), "items": _summary(PACK)}
	in_expedition = false
	# Cash you carried out goes into the wallet.
	var cash := count_in(PACK, &"bolts") + count_in(POUCH, &"bolts")
	_remove(PACK, &"bolts", cash)
	_remove(POUCH, &"bolts", cash)
	summary["bolts"] = cash
	Wallet.add_money(cash)
	var left: Array = []
	for s: Dictionary in _slots[PACK]:
		var n := _add(STASH, s.id, int(s.count))
		if n < int(s.count):
			left.append({"id": s.id, "count": int(s.count) - n})
	_slots[PACK] = left  # whatever doesn't fit in the stash stays packed
	expedition_ended.emit(true, summary)
	_changed()
	return summary


func extract() -> Dictionary:
	return end_expedition()


## Went down: the pack is gone, the pouch and stash are safe. Returns what was lost.
## Pass where it happened to drop the pack as a lootable bag (pack_dropped).
func lose_pack(where: Variant = null) -> Array:
	var lost := _summary(PACK)
	if where is Vector3 and not lost.is_empty():
		pack_dropped.emit(lost, where)
	var summary := {"value": value(PACK), "weight": weight(PACK), "items": lost}
	_slots[PACK] = []
	in_expedition = false
	expedition_ended.emit(false, summary)
	_changed()
	return lost


# --- Saving ----------------------------------------------------------------------

func load_profile() -> void:
	var cfg := ConfigFile.new()
	_slots = [[], [], []]
	if cfg.load(profile_path) != OK:
		_new_profile()
		return
	Wallet.money = int(cfg.get_value("wallet", "money", tuning.starting_bolts))
	for c in 3:
		for s: Dictionary in cfg.get_value("inventory", ["pack", "pouch", "stash"][c], []):
			if ItemDB.has(StringName(s.get("id", ""))):
				_slots[c].append({"id": StringName(s.id), "count": int(s.count)})
	# Quitting the game mid-expedition counts as not making it out.
	if bool(cfg.get_value("inventory", "in_expedition", false)):
		_slots[PACK] = []
		save_profile()
	changed.emit()


func save_profile() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("wallet", "money", Wallet.money)
	cfg.set_value("inventory", "in_expedition", in_expedition)
	for c in 3:
		cfg.set_value("inventory", ["pack", "pouch", "stash"][c], _slots[c].map(
			func(s: Dictionary) -> Dictionary: return {"id": str(s.id), "count": s.count}))
	cfg.save(profile_path)


## Fresh start: starting money and a starter kit. Tests use this with their own profile_path.
func reset_profile() -> void:
	_new_profile()


func _new_profile() -> void:
	_slots = [[], [], []]
	in_expedition = false
	Wallet.money = tuning.starting_bolts
	for id in STARTER_PACK:
		_add(PACK, id, STARTER_PACK[id])
	for id in STARTER_STASH:
		_add(STASH, id, STARTER_STASH[id])
	_changed()


# --- Internals ---------------------------------------------------------------------

func _add(c: int, item_id: StringName, count: int) -> int:
	var n := mini(count, room_for(c, item_id))
	if n <= 0:
		return 0
	var left := n
	var stack := stack_limit(c, item_id)
	for s: Dictionary in _slots[c]:
		if s.id == item_id and int(s.count) < stack:
			var put := mini(stack - int(s.count), left)
			s.count = int(s.count) + put
			left -= put
	while left > 0:
		var put := mini(stack, left)
		_slots[c].append({"id": item_id, "count": put})
		left -= put
	return n


func _remove(c: int, item_id: StringName, count: int) -> int:
	var taken := 0
	for i in range(_slots[c].size() - 1, -1, -1):
		if taken >= count:
			break
		var s: Dictionary = _slots[c][i]
		if s.id != item_id:
			continue
		var t := mini(int(s.count), count - taken)
		s.count = int(s.count) - t
		taken += t
		if int(s.count) <= 0:
			_slots[c].remove_at(i)
	return taken


func _summary(c: int) -> Array:
	return _slots[c].map(func(s: Dictionary) -> Dictionary: return s.duplicate())


func _changed() -> void:
	changed.emit()
	save_profile()
