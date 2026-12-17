extends Node
## Autoload "Inventory": what you carry and what you own.
##
## Four containers. PACK is on your back during an expedition and is lost if you
## go down. BELT is the 5-slot hotbar on your harness (keys 1-5): weapons, tools and
## quick items; it comes home with you when you extract, but is lost with the pack
## if you go down. POUCH is the secure chalk pouch: a couple of small items that
## always come home. STASH lives at Base Camp and is never lost.
## Each container is a list of slots; a slot is {"id": StringName, "count": int}.
## The belt keeps its 5 positions, so an empty belt slot is an empty Dictionary.
##
## Base Camp traders and quests use the short API at the top (add_item, has_item,
## remove_item, add_money, spend_money, get_money, sell_item, buy_item).
## Money itself lives in the Wallet autoload; it's forwarded here for convenience.

signal changed
signal item_added(item_id: StringName, count: int)
signal item_used(item_id: StringName)
## After trying to use an item: what happened, or why nothing did ("Already at full health").
signal use_feedback(text: String, ok: bool)
signal expedition_started
signal expedition_ended(extracted: bool, summary: Dictionary)
signal money_changed(total: int)
## Going down drops the pack as a bag others could loot (AI rivals, later players).
## items: [{id, count}], where: world position.
signal pack_dropped(items: Array, where: Vector3)
## You got the free retry kit after going down (items: [{id, count}]).
signal retry_kit_given(items: Array)
## The hotbar selection changed: the item now in your hands (or &"" for empty hands).
## Combat listens to this to show and use the right weapon.
signal equipped_changed(item_id: StringName)
## Something was dropped out of the inventory: the screen spawns it as an ItemPickup.
signal item_dropped(item_id: StringName, count: int)
## The learning bench unlocked (or re-locked) gear tiers: shops refresh their stock.
signal unlocks_changed

enum { PACK, POUCH, STASH, BELT }

const BELT_SLOTS := 5
const NAMES: Array[String] = ["pack", "pouch", "stash", "belt"]

const DEFAULT_PROFILE := "user://profile.cfg"
const STARTER_PACK: Dictionary[StringName, int] = {&"energy_bar": 1, &"headlamp": 1, &"battery": 2}
## The ice axe is always in belt slot 1 (see ensure_axe). Rocks and the flare
## pistol are found out in the world.
const AXE := &"climbing_axe"
const STARTER_BELT: Array[StringName] = [AXE, &"chalk", &"bandage"]
## Handed out once when you head out again after going down with nothing, so a
## retry is never empty-handed. Worth about 60 Bolts, never more than once per death.
const RETRY_KIT: Dictionary[StringName, int] = {&"chalk": 1, &"energy_bar": 1, &"bandage": 1}
const STARTER_STASH: Dictionary[StringName, int] = {&"chalk": 3, &"energy_bar": 2, &"water": 1, &"first_aid": 1}

var tuning: Tuning = preload("res://tuning/tuning.tres")
const SavePaths := preload("res://scripts/save_paths.gd")
var profile_path := SavePaths.resolve(DEFAULT_PROFILE)
## True between leaving Base Camp (or starting the test wall) and extracting or going down.
var in_expedition := false
## The pack you dropped when you last went down: {items: [{id, count}], where: Vector3},
## or empty. Going down again with a full pack replaces it (the old bag is lost for good).
## Kept in memory only, so it survives pressing / but not quitting the game.
var death_bag: Dictionary = {}
## What you already carried when this trip began (see begin_expedition).
var _trip_start_value := 0
var _trip_start_weight := 0.0
## Set when you go down; the next expedition starts with the retry kit.
var retry_kit_pending := false
## True from getting the kit until you extract or reach Base Camp, so dying over and
## over in one canyon trip can't hand out kits again and again.
var kit_outstanding := false

## False while you can't reach the stash: at Base Camp it lives in your tent's chest,
## so the camp sets this false and the tent interior sets it true.
var stash_open := true

## Which belt slot (0-4) is in your hands.
var selected := 0
## Item ids learned at the learning bench. Tier 1 items never need learning.
var unlocked: Dictionary[StringName, bool] = {}

var _slots: Array[Array] = [[], [], [], _empty_belt()]
## The pair of shoes on your feet, or &"" for none. Worn shoes aren't in any container, so
## going down doesn't lose them. What they give: shoe_stat().
var shoes: StringName = &""


func _ready() -> void:
	Wallet.money_changed.connect(func(total: int) -> void: money_changed.emit(total))
	load_profile()


# --- Shoes -----------------------------------------------------------------------

## Puts on the pair in slot `slot_index` of container c. The pair you were wearing goes
## into the slot they came from. False if it isn't a pair of shoes or the stash is out of reach.
func wear_from(c: int, slot_index: int) -> bool:
	if slot_index < 0 or slot_index >= _slots[c].size() or _slots[c][slot_index].is_empty():
		return false
	if c == STASH and not stash_reachable():
		return false
	var id: StringName = _slots[c][slot_index].id
	if not ItemDB.is_shoe(id):
		return false
	var old := shoes
	var left := int(_slots[c][slot_index].count) - 1
	if left > 0:
		_slots[c][slot_index].count = left
	else:
		_clear_slot(c, slot_index)
	shoes = id
	if old != &"":
		if _add(c, old, 1) < 1 and _add(PACK, old, 1) < 1:
			# No room anywhere: don't lose the old pair, undo.
			shoes = old
			_add(c, id, 1)
			return false
	_changed()
	return true


## Takes the shoes off into the pack (or the stash if you're at your tent). False if there's no room.
func take_off_shoes() -> bool:
	if shoes == &"":
		return false
	for c in _drop_targets():
		if _add(c, shoes, 1) > 0:
			shoes = &""
			_changed()
			return true
	return false


## One number from your worn shoes (see ItemDB "shoe"): grip, speed, stamina or carry. 0 if none.
func shoe_stat(key: StringName) -> float:
	return float(ItemDB.shoe(shoes).get(key, 0.0))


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


## Adds to the stash when it's in reach (between expeditions, in the tent), otherwise to the pack. If that's
## full, the rest goes to the other one. Returns how many were added.
func add_item(item_id: StringName, count: int = 1) -> int:
	if not ItemDB.has(item_id) or count <= 0:
		return 0
	# At your tent: stash first, then pack. Away from it: only what you carry.
	var added := 0
	for c in _drop_targets():
		if added < count:
			added += _add(c, item_id, count - added)
	if added > 0:
		item_added.emit(item_id, added)
		_changed()
	return added


## Where new items go: the stash when you're at your tent, then the pack.
func _drop_targets() -> Array[int]:
	return [STASH, PACK] if stash_reachable() else [PACK]


## A reward: into the pack (or stash where reachable); whatever doesn't fit goes
## to the stash chest anyway, so a full pack never loses a quest reward.
func give_item(item_id: StringName, count: int = 1) -> int:
	if not ItemDB.has(item_id) or count <= 0:
		return 0
	var added := add_item(item_id, count)
	if added < count:
		var extra := _add(STASH, item_id, count - added)
		if extra > 0:
			added += extra
			item_added.emit(item_id, extra)
			_changed()
	return added


## Room for an item wherever add_item would put it (stash at camp, then the pack).
func room_for_add(item_id: StringName) -> int:
	var room := 0
	for c in _drop_targets():
		room += room_for(c, item_id)
	return room


## Counts everything you own: stash, pack and pouch.
func has_item(item_id: StringName, count: int = 1) -> bool:
	return count_of(item_id) >= count


## Takes from the stash first, then the pouch, then the pack. All or nothing.
func remove_item(item_id: StringName, count: int = 1) -> bool:
	if item_id == AXE or not has_item(item_id, count):
		return false
	var left := count
	for c in [STASH, POUCH, PACK, BELT]:
		left -= _remove(c, item_id, left)
		if left <= 0:
			break
	_changed()
	return true


## Puts up to `count` of an item straight into one container (say, a rock
## picked up off the ground into your pack). Returns how many fit.
func add_to(c: int, item_id: StringName, count: int = 1) -> int:
	if not ItemDB.has(item_id) or count <= 0:
		return 0
	var added := _add(c, item_id, count)
	if added > 0:
		item_added.emit(item_id, added)
		_changed()
	return added


## Takes up to `count` of an item from one container (say, rocks from your pack).
## Returns how many it took. The ice axe can't be taken.
func remove_from(c: int, item_id: StringName, count: int = 1) -> int:
	if item_id == AXE:
		return 0
	var took := _remove(c, item_id, count)
	if took > 0:
		_changed()
	return took


## How many of an item you carry on this trip (belt, pouch and pack, not the stash).
func carried_count(item_id: StringName) -> int:
	return count_in(BELT, item_id) + count_in(POUCH, item_id) + count_in(PACK, item_id)


## Uses up one carried item (pack first, then belt, then pouch) without its "use"
## effect, like a battery going into the headlamp. False if you carry none.
func consume_carried(item_id: StringName) -> bool:
	for c in [PACK, BELT, POUCH]:
		if _remove(c, item_id, 1) > 0:
			item_used.emit(item_id)
			_changed()
			return true
	return false


## Sells from your things (stash first) at the item's value. Returns money earned.
func sell_item(item_id: StringName, count: int = 1, price_each: int = -1) -> int:
	if not remove_item(item_id, count):
		return 0
	var earned := (ItemDB.sell_value(item_id) if price_each < 0 else price_each) * count
	add_money(earned)
	return earned


## Sells from one slot (the shop's drag and drop). count -1 = the whole stack.
## Returns money earned.
func sell_slot(c: int, slot_index: int, count: int = -1, price_each: int = -1) -> int:
	if slot_index < 0 or slot_index >= _slots[c].size() or _slots[c][slot_index].is_empty():
		return 0
	var id: StringName = _slots[c][slot_index].id
	var each := ItemDB.sell_value(id) if price_each < 0 else price_each
	if each <= 0:
		return 0
	var n := _take_from(c, slot_index, int(_slots[c][slot_index].count) if count < 0 else count)
	if c == BELT:
		equipped_changed.emit(equipped_item())
	Wallet.add_money(each * n)
	_changed()
	return each * n


## Sells a stack (or part of one) from your pack to a trader out on the map, who
## pays in Loose Bolts that go into the PACK. Cash on you is lost with the pack if
## you go down; put it in the chalk pouch (secure_bolts) to keep it. `each` is the
## price per item. Returns the Bolts paid, 0 if nothing was sold (not sellable, or
## the pack has no room for the cash).
func sell_to_trader(slot_index: int, count: int, each: int) -> int:
	if slot_index < 0 or slot_index >= _slots[PACK].size() or _slots[PACK][slot_index].is_empty() or each <= 0:
		return 0
	var id: StringName = _slots[PACK][slot_index].id
	if id == &"bolts" or id == AXE:
		return 0
	var n := mini(count, int(_slots[PACK][slot_index].count))
	if n <= 0:
		return 0
	var pay := each * n
	var took := _take_from(PACK, slot_index, n)
	if _add(PACK, &"bolts", pay) < pay:
		# No room for the cash: put the goods back as they were.
		_remove(PACK, &"bolts", pay)
		_add(PACK, id, took)
		return 0
	_changed()
	return pay


## Moves the Loose Bolts in your pack into the chalk pouch, as many as fit.
## Returns how many moved.
func secure_bolts() -> int:
	var moved := 0
	var want := count_in(PACK, &"bolts")
	var room := room_for(POUCH, &"bolts")
	var n := mini(want, room)
	if n <= 0:
		return 0
	moved = _remove(PACK, &"bolts", n)
	_add(POUCH, &"bolts", moved)
	_changed()
	return moved


## Buys into the stash (or pack on an expedition). False if you can't afford it or there's no room.
func buy_item(item_id: StringName, count: int = 1, price_each: int = -1) -> bool:
	var cost := (ItemDB.value(item_id) if price_each < 0 else price_each) * count
	var room := 0
	for c in _drop_targets():
		room += room_for(c, item_id)
	if cost > get_money() or room < count:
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


## True when a loot box would fit in the pack (so the climber doesn't destroy it).
func loot_fits(item_name: String, weight_kg: float, loot_value: int) -> bool:
	var loot := ItemDB.from_loot(item_name, weight_kg, loot_value)
	return room_for(PACK, loot.id) >= int(loot.count)


func item_info(item_id: StringName) -> Dictionary:
	var d := ItemDB.info(item_id).duplicate()
	if not d.is_empty():
		d["kind"] = ItemDB.kind_name(ItemDB.kind(item_id))
	return d


# --- Containers ------------------------------------------------------------------

## The slots of a container. The belt always has 5 entries; empty ones are {}.
func slots(c: int) -> Array:
	return _slots[c]


## Filled slots only.
func items_in(c: int) -> Array:
	return _slots[c].filter(func(s: Dictionary) -> bool: return not s.is_empty())


func capacity(c: int) -> int:
	match c:
		PACK:
			var l := get_node_or_null(^"/root/Learning")
			return tuning.pack_slots + (int(l.call(&"pack_bonus_slots")) if l != null else 0)
		POUCH:
			return tuning.pouch_slots
		BELT:
			return BELT_SLOTS
		_:
			return tuning.stash_slots


func used_slots(c: int) -> int:
	return items_in(c).size()


func count_in(c: int, item_id: StringName) -> int:
	var n := 0
	for s: Dictionary in items_in(c):
		if s.id == item_id:
			n += int(s.count)
	return n


func count_of(item_id: StringName) -> int:
	return count_in(PACK, item_id) + count_in(POUCH, item_id) + count_in(STASH, item_id) + count_in(BELT, item_id)


func weight(c: int) -> float:
	var kg := 0.0
	for s: Dictionary in items_in(c):
		kg += ItemDB.weight(s.id) * int(s.count)
	return kg


func value(c: int) -> int:
	var v := 0
	for s: Dictionary in items_in(c):
		v += ItemDB.value(s.id) * int(s.count)
	return v


## What you have on your body: pack, belt and pouch. This is the climber's carried weight.
func carried_weight() -> float:
	return weight(PACK) + weight(POUCH) + weight(BELT)


func carried_value() -> int:
	return value(PACK) + value(POUCH) + value(BELT)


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
	var room := (capacity(c) - used_slots(c)) * stack
	for s: Dictionary in items_in(c):
		if s.id == item_id:
			room += stack - int(s.count)
	return room


func pack_has_room_for(item_id: StringName, count: int = 1) -> bool:
	return room_for(PACK, item_id) >= count


## Moves the stack in a slot (or as much as fits) to another container.
## The stash can only be reached at Base Camp, not on an expedition.
func move(from: int, slot_index: int, to: int) -> bool:
	if from == BELT and slot_index == 0 and to != BELT:
		return false  # the ice axe stays on the belt
	if from == to or slot_index < 0 or slot_index >= _slots[from].size() or _slots[from][slot_index].is_empty():
		return false
	if not stash_reachable() and (from == STASH or to == STASH):
		return false
	var s: Dictionary = _slots[from][slot_index]
	var id: StringName = s.id
	var moved := _add(to, id, int(s.count))
	if moved <= 0:
		return false
	s.count = int(s.count) - moved
	if int(s.count) <= 0:
		_clear_slot(from, slot_index)
	if from == BELT or to == BELT:
		equipped_changed.emit(equipped_item())
	_changed()
	return true


## Drag and drop onto a particular slot. On the belt the item lands in that slot
## (swapping with what's there); other containers just take it like move().
func move_to_slot(from: int, slot_index: int, to: int, to_index: int) -> bool:
	if slot_index < 0 or slot_index >= _slots[from].size() or _slots[from][slot_index].is_empty():
		return false
	# The ice axe never leaves belt slot 1, whether dragged or swapped out.
	if from == BELT and slot_index == 0 and _slots[from][slot_index].id == AXE:
		return false
	if to == BELT and to_index >= 0 and to_index < BELT_SLOTS and not _slots[BELT][to_index].is_empty() \
			and _slots[BELT][to_index].id == AXE:
		return false
	if to != BELT:
		if to_index < 0 or to_index >= capacity(to):
			return move(from, slot_index, to)
		return _place(from, slot_index, to, to_index)
	if to_index < 0 or to_index >= BELT_SLOTS:
		return move(from, slot_index, to)
	if from == BELT:
		# Reordering the belt.
		if slot_index == to_index:
			return false
		var a: Dictionary = _slots[BELT][slot_index]
		_slots[BELT][slot_index] = _slots[BELT][to_index]
		_slots[BELT][to_index] = a
		equipped_changed.emit(equipped_item())
		_changed()
		return true
	if not stash_reachable() and from == STASH:
		return false
	var target: Dictionary = _slots[BELT][to_index]
	var moving: StringName = _slots[from][slot_index].id
	var back := {}
	if not target.is_empty() and target.id != moving:
		# Swap: what's in that belt slot goes back where the dragged item came from.
		back = target.duplicate()
		_slots[BELT][to_index] = {}
	var was_empty: Array = _slots[BELT].map(func(x: Dictionary) -> bool: return x.is_empty())
	if not move(from, slot_index, BELT):
		if not back.is_empty():
			_slots[BELT][to_index] = back
		return false
	# move() used the first free slot: shift the new stack into to_index.
	for k in BELT_SLOTS:
		if k != to_index and was_empty[k] and not _slots[BELT][k].is_empty() and _slots[BELT][to_index].is_empty():
			_slots[BELT][to_index] = _slots[BELT][k]
			_slots[BELT][k] = {}
	if not back.is_empty() and _add(from, back.id, int(back.count)) < int(back.count):
		_add(PACK if from != PACK else STASH, back.id, int(back.count))
	equipped_changed.emit(equipped_item())
	_changed()
	return true


## Moves only `count` of the stack in a slot to another container (the Split menu).
## Returns how many moved (0 if none fit or the move isn't allowed).
func move_amount(from: int, slot_index: int, to: int, count: int) -> int:
	if from == to or count <= 0 or slot_index < 0 or slot_index >= _slots[from].size() or _slots[from][slot_index].is_empty():
		return 0
	if from == BELT and slot_index == 0:
		return 0  # the ice axe stays on the belt
	if not stash_reachable() and (from == STASH or to == STASH):
		return 0
	var id: StringName = _slots[from][slot_index].id
	var n := mini(mini(count, int(_slots[from][slot_index].count)), room_for(to, id))
	if n <= 0:
		return 0
	_add(to, id, n)
	_take_from(from, slot_index, n)
	if from == BELT or to == BELT:
		equipped_changed.emit(equipped_item())
	_changed()
	return n


## Splits `count` off a stack into a new slot in the same container. False if the
## stack is too small or there's no free slot.
func split_stack(c: int, slot_index: int, count: int) -> bool:
	if slot_index < 0 or slot_index >= _slots[c].size() or _slots[c][slot_index].is_empty():
		return false
	if not stash_reachable() and c == STASH:
		return false
	var s: Dictionary = _slots[c][slot_index]
	if count <= 0 or count >= int(s.count) or used_slots(c) >= capacity(c):
		return false
	s.count = int(s.count) - count
	var piece := {"id": s.id, "count": count}
	_put_new_stack(c, piece)
	_changed()
	return true


## Items that go in your hands from the belt: weapons and tools, not ammo or loot.
static func beltable(item_id: StringName) -> bool:
	var info := ItemDB.info(item_id)
	return ItemDB.kind(item_id) == ItemDB.Kind.GEAR and (info.has("hint") or info.has("axe"))


## Where a right-click sends this stack: a container in order of preference, or -1.
## Weapons and tools go to the belt; the stash and pack swap with each other; on the
## trail a pack stack that can't go on the belt goes to the stash if you're at camp.
func quick_target(from: int, slot_index: int) -> int:
	if slot_index < 0 or slot_index >= _slots[from].size() or _slots[from][slot_index].is_empty():
		return -1
	if from == BELT and slot_index == 0:
		return -1
	var id: StringName = _slots[from][slot_index].id
	var order: Array = []
	match from:
		STASH:
			order = [BELT, PACK] if beltable(id) else [PACK]
		PACK:
			order = [BELT, STASH, POUCH] if (beltable(id) or ItemDB.kind(id) == ItemDB.Kind.CONSUMABLE) else [STASH, POUCH]
		POUCH:
			order = [PACK, BELT]
		BELT:
			order = [PACK, STASH]
	for to: int in order:
		if not stash_reachable() and (to == STASH or from == STASH):
			continue
		if room_for(to, id) > 0:
			return to
	return -1


## Takes items from the world (a backpack, a pickup) into what you carry: weapons and tools
## to the belt first, everything else to the pack (then the belt if the pack is full).
## Never the stash. Returns how many were taken.
func receive(item_id: StringName, count: int) -> int:
	if not ItemDB.has(item_id) or count <= 0:
		return 0
	var order: Array = [BELT, PACK] if beltable(item_id) else [PACK, BELT]
	var left := count
	for c: int in order:
		if left > 0:
			left -= _add_carried(c, item_id, left)
	var taken := count - left
	if taken > 0:
		item_added.emit(item_id, taken)
		_changed()
	return taken


func _add_carried(c: int, item_id: StringName, count: int) -> int:
	# Don't push loot onto the belt just because the pack is full: only tools and quick items.
	if c == BELT and not (beltable(item_id) or ItemDB.kind(item_id) == ItemDB.Kind.CONSUMABLE):
		return 0
	var n := _add(c, item_id, count)
	if n > 0 and c == BELT:
		equipped_changed.emit(equipped_item())
	return n


## Right-click: sends the whole stack where quick_target says. Returns the container, or -1.
func quick_move(from: int, slot_index: int) -> int:
	var to := quick_target(from, slot_index)
	if to >= 0 and not move(from, slot_index, to):
		return -1
	return to


## Drag onto a particular slot of the pack, pouch or stash: an empty slot takes the stack
## right there, the same item merges, a different item swaps places with it.
func _place(from: int, si: int, to: int, ti: int) -> bool:
	if from == BELT and si == 0:
		return false  # the ice axe stays on the belt
	if not stash_reachable() and (from == STASH or to == STASH):
		return false
	if from == to and si == ti:
		return false
	var src: Dictionary = _slots[from][si]
	var id: StringName = src.id
	var cnt := int(src.count)
	_ensure_size(to, ti + 1)
	var tgt: Dictionary = _slots[to][ti]
	if tgt.is_empty():
		var n := mini(cnt, stack_limit(to, id))
		if n <= 0:
			_trim(to)
			return false
		_slots[to][ti] = {"id": id, "count": n}
		_take_from(from, si, n)
	elif tgt.id == id:
		var n := mini(stack_limit(to, id) - int(tgt.count), cnt)
		if n <= 0:
			return false
		tgt.count = int(tgt.count) + n
		_take_from(from, si, n)
	else:
		# Swap: each stack must fit where it is going.
		if stack_limit(to, id) < cnt or stack_limit(from, tgt.id) < int(tgt.count):
			return false
		_slots[from][si] = tgt.duplicate()
		_slots[to][ti] = src.duplicate()
	_trim(from)
	_trim(to)
	if from == BELT or to == BELT:
		equipped_changed.emit(equipped_item())
	_changed()
	return true


## Takes a stack (or part of it) out of the inventory. It's gone from here;
## item_dropped asks the world to put it on the ground. Returns {id, count}.
func drop_slot(c: int, slot_index: int, count: int = -1) -> Dictionary:
	if slot_index < 0 or slot_index >= _slots[c].size() or _slots[c][slot_index].is_empty():
		return {}
	if not stash_reachable() and c == STASH:
		return {}
	var id: StringName = _slots[c][slot_index].id
	var n := _take_from(c, slot_index, int(_slots[c][slot_index].count) if count < 0 else count)
	if c == BELT:
		equipped_changed.emit(equipped_item())
	item_dropped.emit(id, n)
	_changed()
	return {"id": id, "count": n}


# --- Unlocks (learning bench) -----------------------------------------------------

## True if the shop may sell this item: tier 1 always, higher tiers once learned.
## The tent's learning bench (autoload Learning) decides when it's loaded.
func is_unlocked(item_id: StringName) -> bool:
	if ItemDB.tier(item_id) <= 1:
		return true
	var learning := get_node_or_null(^"/root/Learning")
	if learning != null and learning.has_method(&"is_unlocked"):
		return bool(learning.call(&"is_unlocked", item_id))
	return unlocked.get(item_id, false)


## The stash lives in your tent's chest: reachable only between expeditions and,
## at Base Camp, while you're in the tent (stash_open, set by the tent).
func stash_reachable() -> bool:
	return stash_open and not in_expedition


func unlock(item_id: StringName) -> void:
	if not unlocked.get(item_id, false):
		unlocked[item_id] = true
		unlocks_changed.emit()
		save_profile()


# --- Belt / hotbar -----------------------------------------------------------------

## The item in your hands: the selected belt slot, or &"" for empty hands.
func equipped_item() -> StringName:
	if selected < 0:
		return StringName()
	var s: Dictionary = _slots[BELT][selected]
	return StringName() if s.is_empty() else s.id


## Z: put everything away, empty hands (no belt slot selected).
func holster() -> void:
	if selected == -1:
		return
	selected = -1
	equipped_changed.emit(StringName())
	changed.emit()


## Keys 1-5. Tapping a consumable (chalk, bandage, food) does not use it: hold the key
## (see UseHold) so a stray tap never wastes a medkit. Anything else is taken in hand.
func select_slot(i: int) -> void:
	if i < 0 or i >= BELT_SLOTS:
		return
	var s: Dictionary = _slots[BELT][i]
	if not s.is_empty() and ItemDB.kind(s.id) == ItemDB.Kind.CONSUMABLE:
		if ItemDB.info(s.id).get("use", "") != "":
			use_feedback.emit("Hold %d to use %s" % [i + 1, ItemDB.display_name(s.id).to_lower()], true)
		return
	if i != selected:
		selected = i
		equipped_changed.emit(equipped_item())
		changed.emit()


## Seconds it takes to use an item (the centre-screen bar), from the Inventory tuning group.
func use_seconds(item_id: StringName) -> float:
	match str(ItemDB.info(item_id).get("use", "")):
		"grip", "grip_big", "grip_full":
			return tuning.use_time_chalk
		"stamina", "stamina_small", "stamina_big", "stamina_ration":
			return tuning.use_time_food
		"heal_small":
			return tuning.use_time_bandage
		"heal_big":
			return tuning.use_time_first_aid
	return 1.0


## First slot on your body (belt, pouch, pack) holding this item, as Vector2i(container, slot),
## or (-1, -1).
func find_on_body(item_id: StringName) -> Vector2i:
	for c in [BELT, POUCH, PACK]:
		for i in _slots[c].size():
			if not _slots[c][i].is_empty() and _slots[c][i].id == item_id:
				return Vector2i(c, i)
	return Vector2i(-1, -1)


## Mouse wheel: next or previous belt slot that holds something you can hold.
func cycle_slot(dir: int) -> void:
	for step in range(1, BELT_SLOTS + 1):
		var i := posmod(selected + dir * step, BELT_SLOTS)
		var s: Dictionary = _slots[BELT][i]
		if not s.is_empty() and ItemDB.kind(s.id) != ItemDB.Kind.CONSUMABLE:
			select_slot(i)
			return


## Uses one item from a slot: eat, bandage up, chalk up. Returns true if it did something.
func use_slot(c: int, slot_index: int) -> bool:
	if slot_index < 0 or slot_index >= _slots[c].size() or _slots[c][slot_index].is_empty():
		return false
	if c == STASH and not stash_reachable():
		return false
	var id: StringName = _slots[c][slot_index].id
	var vitals: Node = get_node(^"/root/Vitals")
	if not vitals.call(&"apply_item", str(ItemDB.info(id).get("use", ""))):
		use_feedback.emit(str(vitals.get(&"use_message")), false)
		return false
	use_feedback.emit("%s  %s" % [ItemDB.display_name(id), vitals.get(&"use_message")], true)
	_take_from(c, slot_index, 1)
	item_used.emit(id)
	_changed()
	return true


## Uses the first item of this id found on your body (belt, pouch, then pack).
func use_item(item_id: StringName) -> bool:
	for c in [BELT, POUCH, PACK]:
		for i in _slots[c].size():
			if not _slots[c][i].is_empty() and _slots[c][i].id == item_id:
				return use_slot(c, i)
	use_feedback.emit("No %s on you" % ItemDB.display_name(item_id).to_lower(), false)
	return false


# --- Expedition ---------------------------------------------------------------------

## Leaving Base Camp. Starting again without extracting abandons the old pack.
func begin_expedition() -> void:
	if in_expedition:
		lose_pack()
	# Loot you brought home last time is still in the pack: only count what this trip adds.
	_trip_start_value = carried_value()
	_trip_start_weight = carried_weight()
	in_expedition = true
	expedition_started.emit()
	_changed()
	if retry_kit_pending:
		retry_kit_pending = false
		kit_outstanding = true
		var given: Array = []
		for id: StringName in RETRY_KIT:
			if items_in(PACK).size() >= 3:
				break  # you came back with a stocked pack: no charity
			var n := add_item(id, RETRY_KIT[id])
			if n > 0:
				given.append({"id": id, "count": n})
		if not given.is_empty():
			retry_kit_given.emit(given)


## Made it out (topped out the extraction route, or rode the van back). Your pack, pouch
## and belt stay as they are: sell, trade or stash them yourself at Base Camp. Only cash
## (found Bolts) goes into the wallet. Returns {value, weight, items, bolts}.
func end_expedition() -> Dictionary:
	if not in_expedition:
		return {}
	var summary := {"value": maxi(carried_value() - _trip_start_value, 0),
			"weight": maxf(carried_weight() - _trip_start_weight, 0.0), "items": _summary(PACK)}
	in_expedition = false
	kit_outstanding = false
	retry_kit_pending = false
	# Cash you carried out goes into the wallet.
	var cash := 0
	for c in [PACK, POUCH, BELT]:
		var n := count_in(c, &"bolts")
		_remove(c, &"bolts", n)
		cash += n
	summary["bolts"] = cash
	Wallet.add_money(cash)
	expedition_ended.emit(true, summary)
	_changed()
	return summary


## Arrived at Base Camp: the starter kit can be handed out again after the next death.
func back_at_camp() -> void:
	kit_outstanding = false
	retry_kit_pending = false


## The bag was (partly) picked up: remember what is left in it, or forget it.
func set_death_bag(left: Array, where: Vector3) -> void:
	death_bag = {} if left.is_empty() else {"items": left, "where": where}
	save_profile()  # the bag survives quitting the game


func extract() -> Dictionary:
	return end_expedition()


## Went down: the pack and belt are gone, the pouch and stash are safe. Returns what was lost.
## Pass where it happened to drop the pack as a lootable bag (pack_dropped, death_bag).
func lose_pack(where: Variant = null) -> Array:
	# The ice axe is always yours, so it never goes in the bag.
	var lost := _summary(PACK) + _summary(BELT).filter(func(s: Dictionary) -> bool: return s.id != AXE)
	if where is Vector3:
		retry_kit_pending = not kit_outstanding
		if not lost.is_empty():
			death_bag = {"items": lost, "where": where}
			pack_dropped.emit(lost, where)
	var summary := {"value": value(PACK) + value(BELT), "weight": weight(PACK) + weight(BELT), "items": lost}
	_slots[PACK] = []
	_slots[BELT] = _empty_belt()
	ensure_axe()
	equipped_changed.emit(equipped_item())
	in_expedition = false
	expedition_ended.emit(false, summary)
	_changed()
	return lost


# --- Saving ----------------------------------------------------------------------

func load_profile() -> void:
	var cfg := ConfigFile.new()
	_slots = [[], [], [], _empty_belt()]
	_forget_trip()
	var err := cfg.load(profile_path)
	if err != OK and FileAccess.file_exists(profile_path + ".bak"):
		# Unreadable save (crash mid-write, hand edit): fall back to the last good copy.
		push_warning("Profile unreadable (%d), restoring backup" % err)
		err = cfg.load(profile_path + ".bak")
	if err != OK:
		if FileAccess.file_exists(profile_path):
			DirAccess.copy_absolute(profile_path, profile_path + ".corrupt")
		_new_profile()
		return
	Wallet.money = int(cfg.get_value("wallet", "money", tuning.starting_bolts))
	unlocked.clear()
	for k: String in cfg.get_value("inventory", "unlocked", []):
		unlocked[StringName(k)] = true
	for c in 3:
		for s: Dictionary in cfg.get_value("inventory", NAMES[c], []):
			# Empty slots are kept so items stay where you put them.
			if ItemDB.has(StringName(s.get("id", ""))):
				_slots[c].append({"id": StringName(s.id), "count": maxi(1, int(s.get("count", 1)))})
			else:
				_slots[c].append({})
		_trim(c)
	var belt: Array = cfg.get_value("inventory", "belt", [])
	for i in mini(belt.size(), BELT_SLOTS):
		var b: Dictionary = belt[i]
		if ItemDB.has(StringName(b.get("id", ""))):
			_slots[BELT][i] = {"id": StringName(b.id), "count": maxi(1, int(b.get("count", 1)))}
	selected = clampi(int(cfg.get_value("inventory", "selected", 0)), -1, BELT_SLOTS - 1)
	shoes = StringName(str(cfg.get_value("inventory", "shoes", "")))
	if not ItemDB.is_shoe(shoes):
		shoes = &""
	_load_death_bag(cfg)
	# Quitting the game mid-expedition counts as not making it out.
	if bool(cfg.get_value("inventory", "in_expedition", false)):
		_slots[PACK] = []
		_slots[BELT] = _empty_belt()
		save_profile()
	ensure_axe()
	changed.emit()


## The dropped bag, remembered across quits (section "death_bag" of the profile).
func _load_death_bag(cfg: ConfigFile) -> void:
	death_bag = {}
	if not cfg.has_section_key("death_bag", "where"):
		return
	var at: Variant = cfg.get_value("death_bag", "where")
	if not (at is Array) or (at as Array).size() != 3:
		return
	var items: Array = []
	for s: Dictionary in cfg.get_value("death_bag", "items", []):
		if ItemDB.has(StringName(s.get("id", ""))):
			items.append({"id": StringName(s.id), "count": maxi(1, int(s.get("count", 1)))})
	if not items.is_empty():
		death_bag = {"items": items, "where": Vector3(float(at[0]), float(at[1]), float(at[2]))}


func save_profile() -> void:
	var cfg := ConfigFile.new()
	if not death_bag.is_empty():
		var w: Vector3 = death_bag.where
		cfg.set_value("death_bag", "where", [w.x, w.y, w.z])
		cfg.set_value("death_bag", "items", death_bag.items.map(func(s: Dictionary) -> Dictionary:
			return {"id": str(s.id), "count": int(s.count)}))
	cfg.set_value("wallet", "money", Wallet.money)
	cfg.set_value("inventory", "in_expedition", in_expedition)
	cfg.set_value("inventory", "selected", selected)
	cfg.set_value("inventory", "shoes", str(shoes))
	cfg.set_value("inventory", "unlocked", unlocked.keys().map(func(k: StringName) -> String: return str(k)))
	for c in 4:
		cfg.set_value("inventory", NAMES[c], _slots[c].map(func(s: Dictionary) -> Dictionary:
			return {} if s.is_empty() else {"id": str(s.id), "count": s.count}))
	# Write to a temp file, keep the previous save as .bak, then swap, so a crash
	# mid-save can never leave a half-written profile.
	var tmp := profile_path + ".tmp"
	if cfg.save(tmp) != OK:
		push_warning("Could not save profile")
		return
	if FileAccess.file_exists(profile_path):
		DirAccess.copy_absolute(profile_path, profile_path + ".bak")
	DirAccess.rename_absolute(tmp, profile_path)


## Empties every container (tests and debugging). Money is untouched.
func clear_all() -> void:
	_slots = [[], [], [], _empty_belt()]
	_changed()


## Fresh start: starting money and a starter kit. Tests use this with their own profile_path.
func reset_profile() -> void:
	_new_profile()


## A different run is starting: the old run's dropped bag and retry kit don't follow it.
func _forget_trip() -> void:
	death_bag = {}
	retry_kit_pending = false
	kit_outstanding = false


func _new_profile() -> void:
	_slots = [[], [], [], _empty_belt()]
	_forget_trip()
	shoes = &""
	in_expedition = false
	selected = 0
	unlocked.clear()
	Wallet.money = tuning.starting_bolts
	for i in STARTER_BELT.size():
		_slots[BELT][i] = {"id": STARTER_BELT[i], "count": 2 if STARTER_BELT[i] == &"chalk" else 1}
	for id in STARTER_PACK:
		_add(PACK, id, STARTER_PACK[id])
	for id in STARTER_STASH:
		_add(STASH, id, STARTER_STASH[id])
	_changed()


## The ice axe is always yours, in belt slot 1. Puts it back there if it's
## missing or somewhere else; whatever was in slot 1 moves to the pack or stash.
func ensure_axe() -> void:
	var first: Dictionary = _slots[BELT][0]
	if not first.is_empty() and first.id == AXE:
		return
	for c in [PACK, POUCH, STASH, BELT]:
		_remove(c, AXE, count_in(c, AXE))
	first = _slots[BELT][0]
	if not first.is_empty():
		_slots[BELT][0] = {}
		var dest := PACK if in_expedition else STASH
		var moved := _add(dest, first.id, int(first.count))
		if moved < int(first.count):
			_add(STASH if dest == PACK else PACK, first.id, int(first.count) - moved)
	_slots[BELT][0] = {"id": AXE, "count": 1}


# --- Internals ---------------------------------------------------------------------

func _add(c: int, item_id: StringName, count: int) -> int:
	var n := mini(count, room_for(c, item_id))
	if n <= 0:
		return 0
	var left := n
	var stack := stack_limit(c, item_id)
	for s: Dictionary in items_in(c):
		if s.id == item_id and int(s.count) < stack:
			var put := mini(stack - int(s.count), left)
			s.count = int(s.count) + put
			left -= put
	while left > 0:
		var put := mini(stack, left)
		_put_new_stack(c, {"id": item_id, "count": put})
		left -= put
	return n


## Puts a new stack in the first empty slot of a container (or after the last item).
func _put_new_stack(c: int, stack: Dictionary) -> void:
	var free := _slots[c].find({})
	if free >= 0:
		_slots[c][free] = stack
	else:
		_slots[c].append(stack)


func _remove(c: int, item_id: StringName, count: int) -> int:
	var taken := 0
	for i in range(_slots[c].size() - 1, -1, -1):
		if taken >= count:
			break
		var s: Dictionary = _slots[c][i]
		if s.is_empty() or s.id != item_id:
			continue
		taken += _take_from(c, i, count - taken)
	return taken


## Takes up to count from one slot, emptying it if it runs out.
func _take_from(c: int, i: int, count: int) -> int:
	var s: Dictionary = _slots[c][i]
	var t := mini(int(s.count), count)
	s.count = int(s.count) - t
	if int(s.count) <= 0:
		_clear_slot(c, i)
	return t


func _clear_slot(c: int, i: int) -> void:
	_slots[c][i] = {}
	_trim(c)


## Non-belt containers keep items where you put them: empty slots in the middle stay
## empty. Only empty slots after the last item are dropped from the list.
func _trim(c: int) -> void:
	if c == BELT:
		return
	while not _slots[c].is_empty() and _slots[c][-1].is_empty():
		_slots[c].pop_back()


func _ensure_size(c: int, n: int) -> void:
	while _slots[c].size() < n:
		_slots[c].append({})


static func _empty_belt() -> Array:
	var a: Array = []
	for i in BELT_SLOTS:
		a.append({})
	return a


func _summary(c: int) -> Array:
	return items_in(c).map(func(s: Dictionary) -> Dictionary: return s.duplicate())


func _changed() -> void:
	changed.emit()
	save_profile()
