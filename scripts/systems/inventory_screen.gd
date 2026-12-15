class_name InventoryScreen
extends CanvasLayer
## I: the inventory screen. Pack, chalk pouch and stash side by side.
## Click an item to see it, then Use it or move it. The stash can only be
## reached at Base Camp (between expeditions).
## Also handles the quick-use keys: Q chalk, H heal (bandage, then first aid).

const KIND_COLS: Array[Color] = [Color("c98a3c"), Color("4f8fb2"), Color("4fb286"), Color("b25fa0")]
const PANEL_COL := Color(0.1, 0.11, 0.19, 0.95)
const SLOT_SIZE := Vector2(104, 62)
const NAMES: Array[String] = ["PACK", "CHALK POUCH", "STASH"]

var is_open := false
## True while any inventory screen is open, so clicks don't grab the mouse.
static var any_open := false

var _root: PanelContainer
var _title: Label
var _grids: Array[GridContainer] = []
var _headers: Array[Label] = []
var _detail: Label
var _buttons: HBoxContainer
var _selected := Vector2i(-1, -1)  # (container, slot)


func _ready() -> void:
	layer = 8
	_build()
	_root.visible = false
	any_open = false
	Inventory.changed.connect(_refresh)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"inventory"):
		toggle()
		get_viewport().set_input_as_handled()
	elif is_open and event.is_action_pressed(&"free_mouse"):
		toggle()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"quick_chalk"):
		Inventory.use_item(&"chalk")
	elif event.is_action_pressed(&"quick_heal"):
		if not Inventory.use_item(&"bandage"):
			Inventory.use_item(&"first_aid")


func toggle() -> void:
	is_open = not is_open
	any_open = is_open
	_root.visible = is_open
	_selected = Vector2i(-1, -1)
	_refresh()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if is_open else Input.MOUSE_MODE_CAPTURED


func _build() -> void:
	_root = PanelContainer.new()
	_root.set_anchors_preset(Control.PRESET_CENTER)
	_root.custom_minimum_size = Vector2(1000, 560)
	_root.position = Vector2(-500, -280)
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_COL
	style.set_corner_radius_all(14)
	style.set_content_margin_all(18)
	style.border_color = Color("e4572e")
	style.set_border_width_all(2)
	_root.add_theme_stylebox_override("panel", style)
	add_child(_root)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	_root.add_child(outer)
	_title = _label(22)
	outer.add_child(_title)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 22)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(cols)
	var widths := [4, 1, 4]
	for c in 3:
		var col := VBoxContainer.new()
		cols.add_child(col)
		var head := _label(16)
		head.add_theme_color_override("font_color", Color("ffb35c"))
		col.add_child(head)
		_headers.append(head)
		var grid := GridContainer.new()
		grid.columns = widths[c]
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
		if c == Inventory.STASH:
			var scroll := ScrollContainer.new()
			scroll.custom_minimum_size = Vector2(SLOT_SIZE.x * 4 + 30, SLOT_SIZE.y * 5 + 30)
			scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			scroll.add_child(grid)
			col.add_child(scroll)
		else:
			col.add_child(grid)
		_grids.append(grid)

	_detail = _label(15)
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.custom_minimum_size = Vector2(0, 44)
	outer.add_child(_detail)
	_buttons = HBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 8)
	outer.add_child(_buttons)


func _refresh() -> void:
	if not is_open:
		return
	var away := Inventory.in_expedition
	_title.text = "INVENTORY      %s      %s" % [Wallet.format(Wallet.get_money()),
		"On expedition: stash is back at Base Camp" if away else "At Base Camp: pack up for the next run"]
	for c in 3:
		var kg := Inventory.weight(c)
		var extra := ""
		if c == Inventory.PACK:
			extra = "\n%.1f kg on you   grip drain +%d%%" % [Inventory.carried_weight(),
				roundi(Inventory.carried_weight() * Inventory.tuning.weight_drain_per_kg * 100.0)]
		elif c == Inventory.POUCH:
			extra = "\nnever lost"
		else:
			extra = "\n%.1f kg   worth %s" % [kg, Wallet.format(Inventory.value(c))]
		_headers[c].text = "%s  %d/%d%s" % [NAMES[c], Inventory.slots(c).size(), Inventory.capacity(c), extra]
		for child in _grids[c].get_children():
			child.queue_free()
		var list := Inventory.slots(c)
		for i in Inventory.capacity(c):
			_grids[c].add_child(_slot_button(c, i, list[i] if i < list.size() else {}, away and c == Inventory.STASH))
	_refresh_detail()


func _slot_button(c: int, i: int, s: Dictionary, locked: bool) -> Button:
	var b := Button.new()
	b.custom_minimum_size = SLOT_SIZE
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 13)
	b.clip_text = true
	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(6)
	style.set_content_margin_all(4)
	if s.is_empty():
		style.bg_color = Color(1, 1, 1, 0.05)
		b.disabled = true
	else:
		var col := KIND_COLS[ItemDB.kind(s.id)]
		style.bg_color = col.darkened(0.45 if locked else 0.15)
		style.border_color = Color.WHITE if _selected == Vector2i(c, i) else col.lightened(0.3)
		style.set_border_width_all(3 if _selected == Vector2i(c, i) else 1)
		var n := int(s.count)
		b.text = "%s\n%s" % [ItemDB.display_name(s.id), ("x%d" % n) if n > 1 else "%.1f kg" % ItemDB.weight(s.id)]
		b.pressed.connect(func() -> void:
			_selected = Vector2i(c, i)
			_refresh())
	for st in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, style)
	return b


func _refresh_detail() -> void:
	for child in _buttons.get_children():
		child.queue_free()
	var c := _selected.x
	if c < 0 or _selected.y >= Inventory.slots(c).size():
		_detail.text = "Click an item. Pack weight makes every hold drain grip faster. " \
			+ "Going down loses the pack; the chalk pouch is always safe. Loose Bolts are paid into your wallet when you extract."
		return
	var s: Dictionary = Inventory.slots(c)[_selected.y]
	var info := ItemDB.info(s.id)
	_detail.text = "%s  (%s)   %.2f kg each   worth %s each   x%d\n%s" % [ItemDB.display_name(s.id),
		ItemDB.kind_name(ItemDB.kind(s.id)), ItemDB.weight(s.id), Wallet.format(ItemDB.value(s.id)),
		int(s.count), info.get("desc", "")]
	var slot := _selected.y
	if str(info.get("use", "")) != "" and c != Inventory.STASH:
		_button("Use", func() -> void: Inventory.use_slot(c, slot))
	for to in 3:
		if to == c:
			continue
		var ok := Inventory.room_for(to, s.id) > 0 and not (Inventory.in_expedition and (to == Inventory.STASH or c == Inventory.STASH))
		_button("Move to %s" % NAMES[to].to_lower(), _move.bind(c, slot, to), not ok)


func _move(from: int, slot: int, to: int) -> void:
	_selected = Vector2i(-1, -1)
	Inventory.move(from, slot, to)
	_refresh()


func _button(text: String, action: Callable, disabled := false) -> void:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = disabled
	b.pressed.connect(action)
	_buttons.add_child(b)


func _label(font_size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color("fff3e0"))
	return l
