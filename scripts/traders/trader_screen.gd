class_name TraderScreen
extends CanvasLayer
## A trader out on the map. A titled window with two grids: YOUR PACK on the left
## and what you are SELLING on the right. Drag a stack across (or click it; right
## click moves one) and the price shows before you confirm with Sell. Out here a
## trader pays MORE than Base Camp does (see tuning "Roaming traders"), but the cash
## is Loose Bolts in your pack, lost if you go down before extracting. "Tuck Bolts in
## pouch" moves it to the always-safe chalk pouch. The world keeps running while you trade.

signal closed

const PACK_AREA := 0
const SELL_AREA := 10
const COLUMNS := 5

var is_open := false
var trader: WorldTrader
var tuning: Tuning = preload("res://tuning/tuning.tres")

## Pack slot -> {"id": item id, "count": how many are on the table}.
var staged: Dictionary = {}

var _root: PanelContainer
var _title: Label
var _sub: Label
var _pack_grid: GridContainer
var _sell_grid: GridContainer
var _empty_hint: Label
var _total: Label
var _cash: Label
var _status: Label
var _sell_btn: Button
var _all_btn: Button
var _clear_btn: Button
var _tuck: Button


func _ready() -> void:
	layer = 9
	_build()
	_root.visible = false
	Autoloads.inventory().changed.connect(_refresh)
	Autoloads.vitals().downed.connect(close)


func open(t: WorldTrader) -> void:
	trader = t
	is_open = true
	staged.clear()
	InventoryScreen.any_open = true
	_root.visible = true
	_set_status("Drag things from your pack to the table. Out here we pay more than Base Camp.", UiStyle.MUTED)
	_refresh()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	if not is_open:
		return
	is_open = false
	staged.clear()
	InventoryScreen.any_open = false
	_root.visible = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if is_open and (event.is_action_pressed(&"free_mouse") or event.is_action_pressed(&"interact")):
		close()
		get_viewport().set_input_as_handled()


# --- What the trader pays -----------------------------------------------------------

## What the trader would buy right now: [{slot, id, count, each, total}].
func offers() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if trader == null:
		return out
	var slots = Autoloads.inventory().slots(InvIds.PACK)
	for i in slots.size():
		var s: Dictionary = slots[i]
		if s.is_empty() or s.id == &"bolts" or s.id == InvIds.AXE:
			continue
		var each := trader.offer(s.id, tuning)
		if each <= 0:
			continue
		out.append({"slot": i, "id": s.id, "count": int(s.count), "each": each, "total": each * int(s.count)})
	return out


## Bolts for everything on the table.
func staged_total() -> int:
	var sum := 0
	for slot: int in staged:
		sum += trader.offer(staged[slot].id, tuning) * int(staged[slot].count)
	return sum


## What Base Camp would pay for the same things, to show the better price out here.
func staged_camp_total() -> int:
	var sum := 0
	for slot: int in staged:
		sum += ItemDB.sell_value(staged[slot].id) * int(staged[slot].count)
	return sum


# --- The table ------------------------------------------------------------------------

## Puts a pack stack (or `count` of it, -1 = all) on the table. Returns how many are on it.
func stage(slot: int, count: int = -1) -> int:
	var slots = Autoloads.inventory().slots(InvIds.PACK)
	if trader == null or slot < 0 or slot >= slots.size() or slots[slot].is_empty():
		return 0
	var id: StringName = slots[slot].id
	if trader.offer(id, tuning) <= 0 or id == &"bolts":
		_set_status("%s isn't interested in %s." % [trader.display_name(), ItemDB.display_name(id).to_lower()], UiStyle.ORANGE)
		return 0
	var have := int(slots[slot].count)
	var on_table := int(staged.get(slot, {}).get("count", 0))
	var want := have if count < 0 else mini(on_table + count, have)
	staged[slot] = {"id": id, "count": want}
	_refresh()
	return want


## Takes `count` of a staged stack back off the table (-1 = all of it).
func unstage(slot: int, count: int = -1) -> void:
	if not staged.has(slot):
		return
	var left: int = int(staged[slot].count) - (int(staged[slot].count) if count < 0 else count)
	if left <= 0:
		staged.erase(slot)
	else:
		staged[slot].count = left
	_refresh()


func clear_table() -> void:
	staged.clear()
	_refresh()


## Sells everything on the table. Returns Bolts paid.
func confirm() -> int:
	if staged.is_empty():
		return 0
	var total := 0
	var slots_desc: Array = staged.keys()
	slots_desc.sort()
	slots_desc.reverse()  # highest slot first: selling a stack doesn't shift the ones still to go
	var jobs := staged.duplicate(true)
	staged.clear()
	for slot: int in slots_desc:
		total += _sell_now(slot, int(jobs[slot].count))
	if total > 0:
		_set_status("Sold for %d Bolts. The cash is in your pack: tuck it in the pouch to keep it safe." % total, UiStyle.STAMINA)
	_refresh()
	return total


## Sells `count` of the stack in a pack slot straight away (-1 = all). Returns Bolts paid.
func sell(slot: int, count: int = -1) -> int:
	var slots = Autoloads.inventory().slots(InvIds.PACK)
	if trader == null or slot < 0 or slot >= slots.size() or slots[slot].is_empty():
		return 0
	var paid := _sell_now(slot, int(slots[slot].count) if count < 0 else count)
	if paid > 0:
		_set_status("Sold for %d Bolts. The cash is in your pack." % paid, UiStyle.STAMINA)
	return paid


## Sells everything the trader will take. Returns Bolts paid.
func sell_everything() -> int:
	staged.clear()
	var total := 0
	var list := offers()
	list.reverse()
	for o in list:
		total += _sell_now(int(o.slot), int(o.count))
	if total > 0:
		_set_status("Sold everything for %d Bolts. The cash is in your pack." % total, UiStyle.STAMINA)
	return total


func tuck() -> int:
	var n = Autoloads.inventory().secure_bolts()
	if n > 0:
		_set_status("%d Bolts tucked in the chalk pouch. Safe even if you go down." % n, UiStyle.GRIP)
	else:
		_set_status("The pouch has no room for Bolts.", UiStyle.ORANGE)
	return n


func _sell_now(slot: int, count: int) -> int:
	var slots = Autoloads.inventory().slots(InvIds.PACK)
	if slot >= slots.size() or slots[slot].is_empty():
		return 0
	var id: StringName = slots[slot].id
	var paid = Autoloads.inventory().sell_to_trader(slot, count, trader.offer(id, tuning))
	if paid <= 0:
		_set_status("No room in your pack for the cash. Make space first.", UiStyle.ORANGE)
	return paid


func _set_status(text: String, col: Color) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", col)


# --- Drawing ----------------------------------------------------------------------------

func _refresh() -> void:
	if not is_open or trader == null:
		return
	_prune_staged()
	_title.text = "%s  ·  %s" % [trader.display_name().to_upper(), trader.role()]
	_sub.text = "%s   Pays %d%% of Base Camp prices (+%d%% for %s)." % [trader.greeting(),
		roundi(trader.pay_rate(&"", tuning) * 100.0), roundi(tuning.trader_specialty_bonus * 100.0), trader.likes_text()]
	_fill_pack()
	_fill_table()
	var total := staged_total()
	var camp := staged_camp_total()
	_total.text = "On the table: +%d Bolts   (Base Camp would pay %d)" % [total, camp] if total > 0 else "On the table: nothing yet"
	_sell_btn.disabled = staged.is_empty()
	_clear_btn.disabled = staged.is_empty()
	_all_btn.disabled = offers().is_empty()
	var loose = Autoloads.inventory().count_in(InvIds.PACK, &"bolts")
	var pouched = Autoloads.inventory().count_in(InvIds.POUCH, &"bolts")
	_cash.text = "Loose Bolts in pack: %d (lost if you go down)    In pouch: %d (safe)" % [loose, pouched]
	_tuck.disabled = loose <= 0


## Forget table entries that no longer match the pack (something was used or moved).
func _prune_staged() -> void:
	var slots = Autoloads.inventory().slots(InvIds.PACK)
	for slot: int in staged.keys():
		if slot >= slots.size() or slots[slot].is_empty() or slots[slot].id != staged[slot].id:
			staged.erase(slot)
		elif int(staged[slot].count) > int(slots[slot].count):
			staged[slot].count = int(slots[slot].count)


func _fill_pack() -> void:
	for c in _pack_grid.get_children():
		_pack_grid.remove_child(c)
		c.queue_free()
	var slots = Autoloads.inventory().slots(InvIds.PACK)
	var shown := maxi(slots.size(), COLUMNS * 3)
	for i in shown:
		var s: Dictionary = slots[i] if i < slots.size() else {}
		var style := {}
		if not s.is_empty():
			var each := trader.offer(s.id, tuning)
			var on_table := int(staged.get(i, {}).get("count", 0))
			style["price"] = ("+%d" % (each * int(s.count))) if each > 0 else "—"
			style["price_col"] = Color("6ee07a") if each > 0 else UiStyle.MUTED
			style["dim"] = each <= 0 or on_table >= int(s.count)
			if on_table > 0:
				style["badge"] = "%d on table" % on_table if on_table < int(s.count) else "on table"
		var b := SlotButton.make(PACK_AREA, i, s, style)
		b.can_drop = func(d: Dictionary) -> bool: return int(d.area) == SELL_AREA
		b.on_drop = func(d: Dictionary, _o: SlotButton) -> void: unstage(int(d.index))
		if not s.is_empty():
			b.pressed.connect(stage.bind(i, -1))
			b.right_clicked.connect(stage.bind(i, 1))
		_pack_grid.add_child(b)


func _fill_table() -> void:
	for c in _sell_grid.get_children():
		_sell_grid.remove_child(c)
		c.queue_free()
	var slots: Array = staged.keys()
	slots.sort()
	for slot: int in slots:
		var e: Dictionary = staged[slot]
		var each := trader.offer(e.id, tuning)
		var style := {"price": "+%d" % (each * int(e.count)), "price_col": Color("6ee07a"), "ring": Color("6ee07a")}
		var b := SlotButton.make(SELL_AREA, slot, e, style)
		b.pressed.connect(unstage.bind(slot, -1))
		b.right_clicked.connect(unstage.bind(slot, 1))
		b.tooltip_text = "%s: click to take it back, right click for one" % ItemDB.display_name(e.id)
		_sell_grid.add_child(b)
	_empty_hint.visible = staged.is_empty()


func _build() -> void:
	_root = PanelContainer.new()
	var st := UiStyle.panel(Color(0.085, 0.075, 0.13, 0.92), 20, Color(1, 0.95, 0.88, 0.16))
	st.set_content_margin_all(18)
	_root.add_theme_stylebox_override("panel", st)
	_root.custom_minimum_size = Vector2(940, 0)
	_root.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_root.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_root.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_root)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_root.add_child(box)

	var head := HBoxContainer.new()
	box.add_child(head)
	_title = _label("", 24, UiStyle.CREAM)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	head.add_child(_button("Close  (E)", close))
	_sub = _label("", 13, UiStyle.MUTED)
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_sub)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 18)
	box.add_child(cols)

	# Left: your pack. Drop something from the table here to take it back.
	var left := DropZone.new()
	left.can = func(d: Dictionary) -> bool: return int(d.area) == SELL_AREA
	left.on = func(d: Dictionary) -> void: unstage(int(d.index))
	cols.add_child(left)
	var lbox := VBoxContainer.new()
	lbox.add_theme_constant_override("separation", 6)
	left.add_child(lbox)
	lbox.add_child(_section("ui_backpack", "YOUR PACK   ·   click or drag to sell, right click for one"))
	_pack_grid = _grid(lbox, COLUMNS)

	var sep := ColorRect.new()
	sep.color = UiStyle.LINE
	sep.custom_minimum_size = Vector2(1, 0)
	cols.add_child(sep)

	# Right: the table. Drop pack items here.
	var right := DropZone.new()
	right.can = func(d: Dictionary) -> bool: return int(d.area) == PACK_AREA
	right.on = func(d: Dictionary) -> void: stage(int(d.index))
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(right)
	var rbox := VBoxContainer.new()
	rbox.add_theme_constant_override("separation", 6)
	right.add_child(rbox)
	rbox.add_child(_section("ui_stash", "FOR SALE   ·   drag here, green is what you get"))
	_sell_grid = _grid(rbox, 3)
	_empty_hint = _label("Nothing on the table yet. Drag items here to see what they are worth.", 13, UiStyle.MUTED)
	_empty_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rbox.add_child(_empty_hint)

	box.add_child(HSeparator.new())
	_total = _label("", 17, Color("6ee07a"))
	box.add_child(_total)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	box.add_child(foot)
	_sell_btn = _button("Sell", func() -> void: confirm())
	_sell_btn.custom_minimum_size = Vector2(140, 38)
	foot.add_child(_sell_btn)
	_clear_btn = _button("Clear table", clear_table)
	foot.add_child(_clear_btn)
	_all_btn = _button("Sell everything", func() -> void: sell_everything())
	foot.add_child(_all_btn)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(spacer)
	_tuck = _button("Tuck Bolts in pouch", func() -> void: tuck())
	foot.add_child(_tuck)
	_cash = _label("", 13, UiStyle.STAMINA)
	box.add_child(_cash)
	_status = _label("", 13, UiStyle.MUTED)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_status)


## A scrolling grid of tiles, three rows tall, so a big pack never covers the screen.
func _grid(parent: Control, columns: int) -> GridContainer:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var tile := SlotButton.SIZE + 6.0
	sc.custom_minimum_size = Vector2(tile * columns + 12.0, tile * 3.0 + 2.0)
	var g := GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	sc.add_child(g)
	parent.add_child(sc)
	return g


func _section(icon_name: String, text: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.add_child(SlotButton.icon_rect(icon_name, 24))
	h.add_child(_label(text, 13, UiStyle.CREAM))
	return h


static func _label(text: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func _button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 38)
	b.add_theme_font_size_override("font_size", 14)
	var st := UiStyle.panel(Color(1, 1, 1, 0.08), 10)
	st.content_margin_left = 14
	st.content_margin_right = 14
	var hv := st.duplicate() as StyleBoxFlat
	hv.bg_color = Color(UiStyle.ORANGE, 0.35)
	var off := st.duplicate() as StyleBoxFlat
	off.bg_color = Color(1, 1, 1, 0.02)
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", hv)
	b.add_theme_stylebox_override("pressed", hv)
	b.add_theme_stylebox_override("disabled", off)
	b.pressed.connect(on_press)
	return b


class DropZone extends MarginContainer:
	## A column that accepts drops anywhere in it, not only on a tile.
	var can: Callable
	var on: Callable

	func _can_drop_data(_at: Vector2, data: Variant) -> bool:
		return data is Dictionary and bool(can.call(data))

	func _drop_data(_at: Vector2, data: Variant) -> void:
		on.call(data)
