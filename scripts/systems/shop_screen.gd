class_name ShopScreen
extends CanvasLayer
## A trader's window: your things on the left, theirs on the right, see-through
## so the camp shows behind. Drag from their side to yours to buy (red price),
## from yours to theirs to sell (green price). Clicking an item shows Buy / Sell
## buttons too. Higher-tier gear only shows up for sale once it's learned at the
## learning bench (Inventory.is_unlocked).

signal closed

## Area id for the trader's own tiles (player containers use Inventory.PACK etc.).
const TRADER := 10

## What each trader sells, and for how much. Tier comes from ItemDB.
const STOCKS: Dictionary[StringName, Array] = {
	&"juniper": [
		[&"chalk", 40], [&"energy_bar", 25], [&"water", 20], [&"bandage", 40],
		[&"headlamp", 90], [&"battery", 25], [&"flare_pistol", 220],
		[&"first_aid", 120], [&"rope", 120], [&"pitons", 60],
		# Learning bench gear (tent thread); shown once ItemDB knows the item.
		[&"liquid_chalk", 70], [&"trail_mix", 45], [&"steel_axe", 260],
		[&"chalk_bucket", 150], [&"summit_ration", 110], [&"titanium_axe", 600],
		# Backpack tiers (bought once) and shoes (wear one pair).
		[&"alpine_pack", 450], [&"big_pack", 900],
		[&"rental_shoes", 90], [&"trail_runners", 90],
		[&"crag_shoes", 220], [&"fell_runners", 220], [&"approach_shoes", 260],
		[&"comp_shoes", 480], [&"peak_runners", 480], [&"haul_boots", 520], [&"send_kicks", 540],
	],
}
const TITLES: Dictionary[StringName, String] = {&"juniper": "JUNIPER'S GEAR LOFT"}

var is_open := false
var trader := &"juniper"

var _root: PanelContainer
var _title: Label
var _money: Label
var _delta: Label
var _mine: Array[GridContainer] = []
var _theirs: GridContainer
var _heads: Array[Label] = []
var _stash_box: Control
var _detail_icon: TextureRect
var _detail_name: Label
var _detail_text: Label
var _buttons: HBoxContainer
var _selected := Vector2i(-1, -1)  # (area, index)
var _delta_tween: Tween


func _ready() -> void:
	layer = 9
	_build()
	_root.visible = false
	Autoloads.inventory().changed.connect(_refresh)
	Autoloads.inventory().unlocks_changed.connect(_refresh)
	var learning := get_node_or_null(^"/root/Learning")
	if learning != null and learning.has_signal(&"changed"):
		learning.connect(&"changed", func(_a: Variant = null, _b: Variant = null) -> void: _refresh())


func open(trader_id: StringName = &"juniper") -> void:
	trader = trader_id
	is_open = true
	InventoryScreen.any_open = true
	_root.visible = true
	_selected = Vector2i(-1, -1)
	_refresh()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	if not is_open:
		return
	is_open = false
	InventoryScreen.any_open = false
	_root.visible = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if is_open and (event.is_action_pressed(&"free_mouse") or event.is_action_pressed(&"inventory")):
		close()
		get_viewport().set_input_as_handled()


## What the trader sells right now: [{id, price, locked}], locked items included
## so you can see what learning would open up.
func stock() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry: Array in STOCKS.get(trader, []):
		var id: StringName = entry[0]
		if not ItemDB.has(id):
			continue
		var l := get_node_or_null(^"/root/Learning")
		# A backpack you already own, or have outgrown, is no longer for sale.
		if l != null and bool(ItemDB.info(id).get("upgrade", false)) \
				and (bool(l.call(&"has_upgrade", id)) or bool(l.call(&"is_pack_outgrown", id))):
			continue
		out.append({"id": id, "price": int(entry[1]), "locked": not Autoloads.inventory().is_unlocked(id)})
	return out


## Buys one of stock item i. Returns true if it went through.
func buy(i: int) -> bool:
	var list := stock()
	if i < 0 or i >= list.size() or list[i].locked:
		return false
	var price: int = list[i].price
	var id: StringName = list[i].id
	if price > Autoloads.wallet().get_money():
		_show_delta("Can't afford that", UiStyle.HEALTH)
		return false
	# Upgrades (the big pack) are learned, not carried.
	var learning := get_node_or_null(^"/root/Learning")
	if ItemDB.info(id).get("upgrade", false) and learning != null and learning.has_method(&"grant_upgrade"):
		Autoloads.inventory().spend_money(price)
		learning.call(&"grant_upgrade", id)
		_show_delta("-%d" % price, UiStyle.HEALTH)
		_refresh()
		return true
	if not Autoloads.inventory().buy_item(id, 1, price):
		_show_delta("No room for it", UiStyle.HEALTH)
		return false
	_show_delta("-%d" % price, UiStyle.HEALTH)
	return true


## Sells a whole stack (or count) from one of your containers. Returns money earned.
func sell(c: int, slot: int, count: int = -1) -> int:
	var got = Autoloads.inventory().sell_slot(c, slot, count)
	if got > 0:
		_show_delta("+%d" % got, Color("6ee07a"))
	return got


# --- Layout ------------------------------------------------------------------------

func _build() -> void:
	_root = PanelContainer.new()
	var st := UiStyle.panel(Color(0.085, 0.075, 0.13, 0.82), 20, Color(1, 0.95, 0.88, 0.16))
	st.set_content_margin_all(22)
	_root.add_theme_stylebox_override("panel", st)
	_root.custom_minimum_size = Vector2(1100, 0)
	_root.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_root.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_root.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_root)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 12)
	_root.add_child(outer)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	outer.add_child(head)
	_title = _label("", 24, UiStyle.CREAM)
	head.add_child(_title)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	_delta = _label("", 18, UiStyle.CREAM)
	head.add_child(_delta)
	head.add_child(SlotButton.icon_rect("bolts", 28))
	_money = _label("", 22, UiStyle.STAMINA)
	head.add_child(_money)
	var close_b := _small_button("Close  (Esc)", close)
	head.add_child(close_b)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 22)
	outer.add_child(cols)

	# Your side: drop here to buy.
	var left := _zone(func(d: Dictionary) -> bool: return int(d.area) == TRADER,
		func(d: Dictionary) -> void: buy(int(d.index)))
	cols.add_child(left)
	var lbox := VBoxContainer.new()
	lbox.add_theme_constant_override("separation", 6)
	left.add_child(lbox)
	lbox.add_child(_section_head("ui_backpack", "YOU   ·   drag here to buy"))
	for c in [InvIds.PACK, InvIds.STASH]:
		var area_head := _label("Pack" if c == InvIds.PACK else "Stash (purchases land here)", 12, UiStyle.MUTED)
		lbox.add_child(area_head)
		_heads.append(area_head)
		var grid := GridContainer.new()
		grid.columns = 6
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
		if c == InvIds.STASH:
			var sc := ScrollContainer.new()
			sc.custom_minimum_size = Vector2((SlotButton.SIZE + 6) * 6 + 14, (SlotButton.SIZE + 6) * 2.6)
			sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			sc.add_child(grid)
			lbox.add_child(sc)
			_stash_box = sc
		else:
			lbox.add_child(grid)
		_mine.append(grid)

	var sep := ColorRect.new()
	sep.color = UiStyle.LINE
	sep.custom_minimum_size = Vector2(1, 0)
	cols.add_child(sep)

	# Their side: drop here to sell.
	var right := _zone(func(d: Dictionary) -> bool: return int(d.area) != TRADER,
		func(d: Dictionary) -> void: sell(int(d.area), int(d.index)))
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(right)
	var rbox := VBoxContainer.new()
	rbox.add_theme_constant_override("separation", 6)
	right.add_child(rbox)
	rbox.add_child(_section_head("ui_stash", "JUNIPER   ·   drag here to sell"))
	rbox.add_child(_label("Red: what you pay.  Green: what you get.  Locked gear is learned at your tent's bench.", 12, UiStyle.MUTED))
	_theirs = GridContainer.new()
	_theirs.columns = 5
	_theirs.add_theme_constant_override("h_separation", 6)
	_theirs.add_theme_constant_override("v_separation", 6)
	rbox.add_child(_theirs)

	var detail := PanelContainer.new()
	detail.add_theme_stylebox_override("panel", UiStyle.panel(Color(1, 1, 1, 0.05), 14))
	outer.add_child(detail)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	detail.add_child(row)
	_detail_icon = SlotButton.icon_rect("unknown", 60)
	row.add_child(_detail_icon)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	_detail_name = _label("", 18, UiStyle.CREAM)
	text.add_child(_detail_name)
	_detail_text = _label("", 13, UiStyle.MUTED)
	_detail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_text.custom_minimum_size = Vector2(480, 0)
	text.add_child(_detail_text)
	_buttons = HBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 8)
	row.add_child(_buttons)


func _refresh() -> void:
	if not is_open:
		return
	_title.text = TITLES.get(trader, str(trader).to_upper())
	_money.text = str(Autoloads.wallet().get_money())
	# Away from your tent the stash isn't here: buys land in the pack.
	var home = Autoloads.inventory().stash_reachable()
	_heads[0].text = "Pack" if home else "Pack (purchases land here)"
	_heads[1].visible = home
	_stash_box.visible = home
	var areas := [InvIds.PACK, InvIds.STASH]
	for k in 2:
		var c: int = areas[k]
		for child in _mine[k].get_children():
			child.queue_free()
		var list = Autoloads.inventory().slots(c)
		var shown := maxi(list.size() + (0 if c == InvIds.PACK else 6), 6 if c == InvIds.PACK else 12)
		shown = mini(shown, Autoloads.inventory().capacity(c))
		for i in shown:
			var s: Dictionary = list[i] if i < list.size() else {}
			var style := {"picked": _selected == Vector2i(c, i)}
			if not s.is_empty():
				var v := ItemDB.sell_value(s.id) * int(s.count)
				style["price"] = "+%d" % v if v > 0 else "—"
				style["price_col"] = Color("6ee07a") if v > 0 else UiStyle.MUTED
			var b := SlotButton.make(c, i, s, style)
			b.can_drop = func(d: Dictionary) -> bool: return int(d.area) == TRADER
			b.on_drop = func(d: Dictionary, _o: SlotButton) -> void: buy(int(d.index))
			if not s.is_empty():
				b.pressed.connect(_pick.bind(c, i))
			_mine[k].add_child(b)
	for child in _theirs.get_children():
		child.queue_free()
	var list := stock()
	for i in list.size():
		var e: Dictionary = list[i]
		var style := {"picked": _selected == Vector2i(TRADER, i), "dim": e.locked,
			"price": "locked" if e.locked else "-%d" % e.price,
			"price_col": UiStyle.MUTED if e.locked else UiStyle.HEALTH}
		if ItemDB.tier(e.id) > 1:
			style["badge"] = "T%d" % ItemDB.tier(e.id)
		var b := SlotButton.make(TRADER, i, {"id": e.id, "count": 1}, style)
		b.disabled = e.locked
		b.can_drop = func(d: Dictionary) -> bool: return int(d.area) != TRADER
		b.on_drop = func(d: Dictionary, _o: SlotButton) -> void: sell(int(d.area), int(d.index))
		b.pressed.connect(_pick.bind(TRADER, i))
		if e.locked:
			b.mouse_filter = Control.MOUSE_FILTER_PASS
			b.tooltip_text = "%s: learn it at the learning bench first" % ItemDB.display_name(e.id)
		_theirs.add_child(b)
	_refresh_detail()


func _pick(area: int, i: int) -> void:
	_selected = Vector2i(area, i)
	_refresh()


func _refresh_detail() -> void:
	for child in _buttons.get_children():
		child.queue_free()
	var area := _selected.x
	var id := StringName()
	if area == TRADER and _selected.y < stock().size():
		id = stock()[_selected.y].id
	elif area >= 0 and area != TRADER and _selected.y < Autoloads.inventory().slots(area).size():
		id = Autoloads.inventory().slots(area)[_selected.y].get("id", StringName())
	if id == StringName():
		_detail_icon.texture = UiStyle.icon("ui_stash")
		_detail_name.text = "Drag to trade"
		_detail_text.text = "Drag Juniper's gear onto your side to buy it, or your things onto Juniper's side to sell them. " \
			+ "You can also click an item."
		return
	_detail_icon.texture = UiStyle.item_icon(id)
	_detail_name.text = ItemDB.display_name(id)
	_detail_text.text = "%s  ·  tier %d  ·  %.1f kg\n%s" % [ItemDB.kind_name(ItemDB.kind(id)), ItemDB.tier(id),
		ItemDB.weight(id), ItemDB.info(id).get("desc", "")]
	if area == TRADER:
		var e: Dictionary = stock()[_selected.y]
		if e.locked:
			_detail_text.text += "\nLocked: learn it at the learning bench in your tent."
		else:
			var b := _small_button("Buy for %d" % e.price, func() -> void: buy(_selected.y))
			b.add_theme_color_override("font_color", UiStyle.HEALTH)
			b.disabled = e.price > Autoloads.wallet().get_money()
			_buttons.add_child(b)
	else:
		var s: Dictionary = Autoloads.inventory().slots(area)[_selected.y]
		var each := ItemDB.sell_value(id)
		if each > 0:
			var one := _small_button("Sell 1 for %d" % each, func() -> void: sell(area, _selected.y, 1))
			one.add_theme_color_override("font_color", Color("6ee07a"))
			_buttons.add_child(one)
			if int(s.count) > 1:
				var all := _small_button("Sell all for %d" % (each * int(s.count)), func() -> void:
					sell(area, _selected.y)
					_selected = Vector2i(-1, -1)
					_refresh())
				all.add_theme_color_override("font_color", Color("6ee07a"))
				_buttons.add_child(all)
		else:
			_detail_text.text += "\nJuniper won't buy this."


func _show_delta(text: String, col: Color) -> void:
	if col == UiStyle.HEALTH and not text.begins_with("-"):
		var audio := get_node_or_null(^"/root/Audio")
		if audio != null:
			audio.call(&"play_sfx", &"ui_deny", -4.0, 0.2)
	_delta.text = text
	_delta.add_theme_color_override("font_color", col)
	if _delta_tween:
		_delta_tween.kill()
	_delta.modulate.a = 1.0
	_delta_tween = create_tween()
	_delta_tween.tween_interval(0.8)
	_delta_tween.tween_property(_delta, "modulate:a", 0.0, 0.6)


func _zone(can: Callable, on: Callable) -> DropZone:
	var z := DropZone.new()
	z.can = can
	z.on = on
	return z


func _section_head(icon_name: String, text: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.add_child(SlotButton.icon_rect(icon_name, 26))
	h.add_child(_label(text, 14, UiStyle.CREAM))
	return h


func _small_button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 36)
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
	b.pressed.connect(action)
	return b


func _label(text: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


class DropZone extends MarginContainer:
	## A column that accepts drops anywhere in it, not only on a tile.
	var can: Callable
	var on: Callable

	func _can_drop_data(_at: Vector2, data: Variant) -> bool:
		return data is Dictionary and bool(can.call(data))

	func _drop_data(_at: Vector2, data: Variant) -> void:
		on.call(data)
