class_name TraderScreen
extends CanvasLayer
## A trader out on the map: sell what is in your pack for Loose Bolts. The cash
## goes into your pack too, and is lost if you go down before you extract. The
## "Tuck Bolts in pouch" button moves it to the chalk pouch, which is always safe.
## The world keeps running while you trade, so a rival can still get you.

signal closed

var is_open := false
var trader: WorldTrader
var tuning: Tuning = preload("res://tuning/tuning.tres")

var _root: PanelContainer
var _title: Label
var _sub: Label
var _list: VBoxContainer
var _cash: Label
var _status: Label
var _sell_all: Button
var _tuck: Button


func _ready() -> void:
	layer = 9
	_build()
	_root.visible = false
	Inventory.changed.connect(_refresh)
	Vitals.downed.connect(close)


func open(t: WorldTrader) -> void:
	trader = t
	is_open = true
	InventoryScreen.any_open = true
	_root.visible = true
	_status.text = ""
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
	if is_open and (event.is_action_pressed(&"free_mouse") or event.is_action_pressed(&"interact")):
		close()
		get_viewport().set_input_as_handled()


## What the trader would buy right now: [{slot, id, count, each, total}].
func offers() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if trader == null:
		return out
	var slots := Inventory.slots(Inventory.PACK)
	for i in slots.size():
		var s: Dictionary = slots[i]
		if s.is_empty() or s.id == &"bolts" or s.id == Inventory.AXE:
			continue
		var each := trader.offer(s.id, tuning)
		if each <= 0:
			continue
		out.append({"slot": i, "id": s.id, "count": int(s.count), "each": each, "total": each * int(s.count)})
	return out


## Sells `count` of the stack in a pack slot (-1 = all of it). Returns Bolts paid.
func sell(slot: int, count: int = -1) -> int:
	var slots := Inventory.slots(Inventory.PACK)
	if trader == null or slot < 0 or slot >= slots.size() or slots[slot].is_empty():
		return 0
	var id: StringName = slots[slot].id
	var n: int = int(slots[slot].count) if count < 0 else count
	var paid := Inventory.sell_to_trader(slot, n, trader.offer(id, tuning))
	if paid > 0:
		_status.text = "Sold for %d Bolts. The cash is in your pack." % paid
		_status.add_theme_color_override("font_color", UiStyle.STAMINA)
	else:
		_status.text = "No room in your pack for the cash. Make space first."
		_status.add_theme_color_override("font_color", UiStyle.ORANGE)
	return paid


## Sells everything the trader will take. Returns Bolts paid.
func sell_everything() -> int:
	var total := 0
	# Highest slot first, so selling a stack doesn't shift the ones still to go.
	var list := offers()
	list.reverse()
	for o in list:
		total += sell(int(o.slot))
	if total > 0:
		_status.text = "Sold everything for %d Bolts. The cash is in your pack." % total
	return total


func tuck() -> int:
	var n := Inventory.secure_bolts()
	if n > 0:
		_status.text = "%d Bolts tucked in the chalk pouch. Safe even if you go down." % n
		_status.add_theme_color_override("font_color", UiStyle.GRIP)
	else:
		_status.text = "The pouch has no room for Bolts."
		_status.add_theme_color_override("font_color", UiStyle.ORANGE)
	return n


func _refresh() -> void:
	if not is_open or trader == null:
		return
	_title.text = "%s  ·  %s" % [trader.display_name().to_upper(), trader.role()]
	_sub.text = trader.greeting()
	for c in _list.get_children():
		c.queue_free()
	var list := offers()
	if list.is_empty():
		_list.add_child(_label("Nothing in your pack I'd buy. Loot first, then come back.", 15, UiStyle.MUTED))
	for o in list:
		_list.add_child(_row(o))
	var loose := Inventory.count_in(Inventory.PACK, &"bolts")
	var pouched := Inventory.count_in(Inventory.POUCH, &"bolts")
	_cash.text = "Loose Bolts in pack: %d  (lost if you go down)    In pouch: %d  (safe)" % [loose, pouched]
	_sell_all.disabled = list.is_empty()
	_tuck.disabled = loose <= 0


func _row(o: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var icon := TextureRect.new()
	icon.texture = UiStyle.item_icon(o.id)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(40, 40)
	row.add_child(icon)
	var name_l := _label("%s  x%d" % [ItemDB.display_name(o.id), o.count], 17, UiStyle.CREAM)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_l)
	var pct := trader.pay_rate(o.id, tuning)
	row.add_child(_label("%d each  (%d%%)" % [o.each, roundi(pct * 100.0)], 14, UiStyle.MUTED))
	var slot: int = o.slot
	if int(o.count) > 1:
		row.add_child(_button("Sell 1", func() -> void: sell(slot, 1)))
	row.add_child(_button("Sell all  +%d" % o.total, func() -> void: sell(slot)))
	return row


func _build() -> void:
	_root = PanelContainer.new()
	var st := UiStyle.panel(Color(0.085, 0.075, 0.13, 0.9), 20, Color(1, 0.95, 0.88, 0.16))
	st.set_content_margin_all(22)
	_root.add_theme_stylebox_override("panel", st)
	_root.custom_minimum_size = Vector2(700, 0)
	_root.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_root.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_root.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_root)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_root.add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	_title = _label("", 24, UiStyle.CREAM)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	head.add_child(_button("Close  (E)", close))
	_sub = _label("", 14, UiStyle.MUTED)
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_sub)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	box.add_child(_list)
	box.add_child(HSeparator.new())
	_cash = _label("", 14, UiStyle.STAMINA)
	box.add_child(_cash)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	box.add_child(foot)
	_sell_all = _button("Sell everything", func() -> void: sell_everything())
	foot.add_child(_sell_all)
	_tuck = _button("Tuck Bolts in pouch", func() -> void: tuck())
	foot.add_child(_tuck)
	_status = _label("You can still be hit while you trade.", 14, UiStyle.MUTED)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_status)


static func _label(text: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l


static func _button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(on_press)
	return b
